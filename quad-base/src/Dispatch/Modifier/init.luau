--!strict
--[[
	Modifier - the immutable, clone-chained property bag. Luau mechanics
	measured by `luau-test/done/17` (generic `__index` + `table.clone`,
	private `FieldsKey` store, sibling branches never cross-contaminate).
	Ref: 2026-09-04 H-310 M7 modifier-plan 2-1 3 4 4-1 8 9

	  Modifier(...) -> mod                    -- each arg: a Modifier or a plain
	                                          --   { field = value } table; later
	                                          --   args override field-wise
	                                          --   (Overridden semantics); no args
	                                          --   = empty (Modifier() == Modifier({}))
	  mod:AnyField(value) -> mod'             -- literal: clone + overwrite
	  mod:AnyField(function(old) ... end)       -- transform: plain -> old raw;
	                                          --   State -> old:Compute(fn) (4-1)
	  mod:AnyField(nil)                       -- field ABSENT in mod' (2-1)
	  mod:AnyField(None)                      -- field = None (the only unsetter)
	  mod:Peek(key) -> FieldOut<T>?                -- raw, never :Get() (quad-types: T | State<T> | None | nil - T is the
	                                          --   field's whole value algebra; quad-roblox puts X | Tween<X> there)
	  mod:Apply(factory) -> factory(mod)      -- pure call sugar, no contract
	  Modifier.Overridden(a, b, ...) / a:Overridden(b, ...)
	                                          -- field-wise, later wins, no
	                                          --   State/function branching
	                                          --   (values are already baked)

	Class tags + casts (one job per function):
	Ref: 2026-09-04 M-5 M7 modifier-plan 11
	  Modifier.TypedFactory(name) -> ctor     -- name a modifier CLASS (any engine
	                                          --   class, component, or virtual
	                                          --   object - base owns the registry,
	                                          --   the provider is just its first
	                                          --   client) and get its tagged
	                                          --   constructor (same shape as
	                                          --   Modifier(...), tag = name). Knows
	                                          --   nothing about relations. Dedup:
	                                          --   same name -> same ctor
	  Modifier.DefineSubtype(parent, subtype) -- register ONE edge subtype < parent
	                                          --   (both names become known). A
	                                          --   subtype may get several parents
	                                          --   (interfaces / multiple parents -
	                                          --   fields are just present-or-absent,
	                                          --   so nothing can conflict). Dedup:
	                                          --   same edge -> no-op. Only a cycle
	                                          --   is refused
	  mod:As<Name>() -> mod'                  -- CHECKED downcast: Name must be
	                                          --   known and mod's tag must be
	                                          --   untyped (true), Name itself, or
	                                          --   an ancestor of Name (union over
	                                          --   every parent path); else error
	  mod:As() / mod:As(name) -> mod'         -- UNCHECKED: no arg = self as-is
	                                          --   (type-only cast); name = retag
	                                          --   with existence check only
	Every `As%u` key is reserved for casts - it can never become a field setter
	(a typo `AsTextLabl` errors instead of silently minting a field). Tags live
	in the `__quadModifier` literal (the marker): `true` for untyped, the
	class name for tagged values - the backend's per-class types (quad-roblox `Modifier<C>`) declare the
	same literal, so the tag the type promises IS the tag the value carries.
	Ref: H-300

	Runtime is ONE generic `__index` (no per-class code): reserved methods
	(`Apply`/`Peek`/`Overridden`/`As`) -> cast prefix -> any other key yields a
	setter closure. Field values live in a private table under the `FieldsKey`
	identity - NEVER as literal keys of self (a stored raw value would shadow
	`__index` on the next `mod:X(fn)` call and blow up with "attempt to call a
	number value"). Every setter clones BOTH the outer
	table and the fields table (shallow `table.clone`).

	Handler-layer values (Ref/PreRef/PostRef/Observer/Effect/Slot/Modifier, a
	mapper descriptor) reaching a field - literal or
	returned by a transform - raise immediately; so does a
	FUNCTION returned by a transform (`Quad0063`). State/Source pass (4-1). `State<Ref>`-style inner
	contents are documented UB, not inspected. The mirror guard (a Modifier as
	a State/Source VALUE) lives in Source.luau/State.luau.
	Ref: 2026-08-09 Q79 Q85 round13 modifier-plan 4 4-1 7

	flatten (a Modifier at a
	hash key is rejected first): in-place, reverse
	`for` over the array part (later modifier wins because "already set ->
	skip" is first-writer-wins), inline hash keys - including inline `None` -
	always win, each consumed slot becomes the `ProcessedModifier` sentinel
	(no holes -> array order kept). `Dispatch.drive` owns the call as its
	first pre-pass -`New` 3) and `Claim` both get it
	through drive. `ProcessedModifierHandler` (registered by `Dispatch/init.luau`)
	catches the sentinel and registers None/0 bookkeeping. flatten never
	looks at tags - a tag only ever gates `As<Name>()`.
	Ref: H-312 Q4 round17 modifier-plan.md exact form of flatten
]]

local Brand = require("../Brand")
local QuadTypes = require("../../luau_packages/quad_types")
local Err = require("../ErrorNamespace")
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

local ModifierBrand = Brand.ModifierBrand
local isModifier = Brand.isModifier
local isSpread = Brand.isSpread
local isState = Brand.isState
local isRef = Brand.isRef -- covers PreRef/PostRef (Brand.luau predicate)
local isObserver = Brand.isObserver
local isEffect = Brand.isEffect
-- AttrKey/MapperDescriptor carry no metatable
-- Ref: H-377
local isPlainBranded = Brand.isPlainBranded

-- private field store key - a unique table identity, can never collide with a
-- user field name (spike 17 / spike 11 idiom)
local FieldsKey = table.freeze({})

-- A mapper descriptor in a field is always misuse (a cheap check) - a field lands at a STRING key after
-- flatten, and a descriptor resolves only at a numeric key of mapper props (Claim), so it would die in the
-- drive with `Quad0076 ... brand: MapperDescriptor` after the Claim root was claimed. Refused at Modifier
-- creation instead (the Slot `Quad0240` shape); Claim's pass 1 still skips fields. A State that HOLDS a
-- descriptor is not read here (no `:Get` at creation).
-- `type` first - every handler-layer value is a table, so the six
-- brand lookups run only for tables; numbers/strings/booleans/userdata (most field values) skip them.
-- Both callers (the setter and the initial-field table) go through here.
-- A Spread is on the list too: a field lands at a string key, and a Spread at a string key is always an
-- error (Quad0068, at creation and in drive) - but drive's check runs before the Modifier fields are
-- merged in, so a Spread reaching a field would slip past it into the Property handler.
-- Ref: 2026-10-01 2026-10-02 H-303 Q85 round13 round14 3.4.0 review
local function isHandlerLayerValue(v: any): boolean
	return type(v) == "table"
		and (
			isRef(v)
			or isObserver(v)
			or isEffect(v)
			or Brand.isSlot(v)
			or isModifier(v)
			or Brand.isMapperDescriptor(v)
			or Brand.isSpread(v)
		)
end

local ModifierMT = {}
-- `__tostring`: class tag + field count. `rawget` - ModifierMT.__index
-- is the setter/gate metamethod, and a print must not go through it.
-- Ref: 2026-09-08 advisory 1
function ModifierMT.__tostring(self: any): string
	local tag = rawget(self, "__quadModifier")
	local n = 0
	for _ in rawget(self, FieldsKey) do
		n += 1
	end
	return `Modifier{if tag == true then "" else `<{tostring(tag)}>`}({n} fields)`
end

-- `tag`: `true` (untyped) or a Defined class name. Fields may arrive already
-- frozen (retag path) -`table.freeze` raises on a frozen table.
local function newModifier(fields: { [any]: any }, tag: any): any
	if not table.isfrozen(fields) then
		table.freeze(fields)
	end
	-- `__quadModifier`: type MARKER - the backend children union
	-- admits a class-tagged marker `{ read __quadModifier: "<Class>" | ... }` per
	-- class; the recursive per-class table types themselves blow the
	-- solver. A literal key, so it never reaches `__index`.
	-- Ref: H-300 M7 3) 4
	local mod = setmetatable({ [FieldsKey] = fields, __quadModifier = tag }, ModifierMT)
	ModifierBrand:Register(mod)
	return table.freeze(mod)
end

-- Class registry (TypedFactory / DefineSubtype / As)
-- known names + parent SETS (a subtype may have several parents). Module-level
-- like Brand/None: two coexisting quad-base copies get separate registries
-- (documented copy-split).
local known: { [string]: true } = {}
local parents: { [string]: { [string]: true } } = {}
local constructors: { [string]: any } = {}

-- A POSITIVE-result cache for the walk below -`name -> { ancestor }`.
-- `DefineSubtype` only ever adds edges, so "ancestor is reachable from name" once true stays true; a
-- negative answer is not cached (a later DefineSubtype may make it true). Module-level like the registry
-- it summarizes. The checked cast `mod:As<Class>()` asks the same pair on every call (per component).
-- Ref: 2026-10-02 round14
local ancestorHits: { [string]: { [string]: true } } = {}
local NO_PARENTS: { [string]: true } = table.freeze({} :: { [string]: true }) -- shared empty set (no per-node allocation)

-- is `ancestor` reachable from `name` upward (or equal)? Union over every
-- parent path; `seen` guards the walk (cycles are refused at registration,
-- but a bounded walk costs nothing).
local function isAncestorOrSelf(ancestor: string, name: string): boolean
	if ancestor == name then
		return true
	end
	local hits = ancestorHits[name]
	if hits ~= nil and hits[ancestor] then
		return true
	end
	local seen: { [string]: true } = {}
	local stack = { name }
	while #stack > 0 do
		local node = table.remove(stack) :: string
		for parent in parents[node] or NO_PARENTS do
			if parent == ancestor then
				if hits == nil then
					hits = {}
					ancestorHits[name] = hits
				end
				(hits :: { [string]: true })[ancestor] = true
				return true
			end
			if not seen[parent] then
				seen[parent] = true
				table.insert(stack, parent)
			end
		end
	end
	return false
end

local function retag(mod: any, tag: any): any
	return newModifier(mod[FieldsKey], tag)
end

-- reserved methods (checked before the cast prefix and the generic setter)
-- Ref: modifier-plan 8
local methods = {}

function methods.Peek(self: any, key: any): any
	if type(key) ~= "string" or key == "" then
		-- The setter path refuses these keys, so Peek must not answer nil for them as if the
		-- field were absent
		-- Ref: H-448 H-469 G-21 Q32
		Err.errorBeforeNearest(
			`Quad0049 Modifier:Peek: key must be a non-empty string (got {if key == "" then '""' else typeof(key)})`,
			SURFACE
		)
	end
	return self[FieldsKey][key] -- raw: State handle stays a handle, None stays None
end

function methods.Apply(self: any, factory: (any) -> any): any
	-- The sibling `State:Apply`/`Tag:Apply` gate a non-function too; without it a non-function
	-- dies at the call with this file on the blame line
	-- Ref: 2026-09-16 H-497
	if type(factory) ~= "function" then
		Err.errorBeforeNearest(`Quad0050 Modifier:Apply: factory must be a function (got {typeof(factory)})`, SURFACE)
	end
	return factory(self) -- nothing more, nothing less (modifier-plan 8)
end

-- mod:As() - unchecked cast (modifier-plan 11): the "go somewhere the backend's class map does not know" path.
-- No name: the value itself (a type-level cast only, tag untouched - nothing
-- to retag to). A name: retag after an EXISTENCE check (typo guard), no
-- ancestry check - that is what the checked `As<Name>()` is for.
function methods.As(self: any, name: any): any
	if name == nil then
		return self
	end
	if type(name) ~= "string" then
		Err.errorBeforeNearest(`Quad0051 Modifier:As: name must be a class name string (got {typeof(name)})`, SURFACE)
	end
	if not known[name] then
		Err.errorBeforeNearest(
			`Quad0052 Modifier: unknown modifier class "{name}" - Modifier.TypedFactory/DefineSubtype it first`,
			SURFACE
		)
	end
	return retag(self, name)
end

-- Modifier.Overridden(a, b, ...) - later argument wins field by field. Colon
-- form `a:Overridden(b)` is the same function (self becomes the first arg).
-- The result is untyped (tag `true`): the inputs may carry different tags and
-- the merge does not pick one - retag with `As<Name>()` if a class is wanted.
local function Overridden(...: any): any
	local n = select("#", ...)
	if n == 0 then
		Err.errorBeforeNearest("Quad0053 Modifier.Overridden: must be given at least one Modifier", SURFACE)
	end
	local merged: { [any]: any } = {}
	for i = 1, n do
		local arg = select(i, ...)
		if not isModifier(arg) then
			Err.errorBeforeNearest(
				`Quad0054 Modifier.Overridden: argument #{i} is not a Modifier (got {typeof(arg)})`,
				SURFACE
			)
		end
		for k, v in arg[FieldsKey] do
			merged[k] = v -- baked values only - no State/function branching (modifier-plan 9)
		end
	end
	return newModifier(merged, true)
end
methods.Overridden = Overridden

-- checked downcast -`mod:As<Name>()`. Cast closures are CACHED per target name
-- (the setters are too - see `setterClosure` below) and, unlike the
-- setters, tagged SURFACE, so the error contract is the stack worker (`errorBeforeNearest` -
-- the destination, not a hand-counted level). The
-- cache is bounded by the distinct `As<Name>` keys the code base spells - UNLESS the name is
-- computed (`mod["As"..x]`): then it grows forever, and a cast that raises (unknown class)
-- is cached too (20,000 failing casts -> +5.9MB). ROADMAP backlog.
-- Ref: H-231 H-250 H-482 round11 L 4
local castClosures: { [string]: (any) -> any } = {}

local function castClosure(target: string): (any) -> any
	local cached = castClosures[target]
	if cached ~= nil then
		return cached
	end
	local closure = function(selfArg: any): any
		if not known[target] then
			-- Do not send the user to :As(name): it raises Quad0052 for the same class
			-- Ref: H-954
			Err.errorBeforeNearest(
				`Quad0055 Modifier: unknown modifier class "{target}" - Modifier.TypedFactory/DefineSubtype it first - :As(name) needs the same registration`,
				SURFACE
			)
		end
		local tag = selfArg.__quadModifier
		if tag ~= true and tag ~= target and not isAncestorOrSelf(tag, target) then
			Err.errorBeforeNearest(
				`Quad0056 Modifier: cannot cast a "{tag}" modifier to "{target}" - not an ancestor (use :As(name) to force)`,
				SURFACE
			)
		end
		return retag(selfArg, target)
	end
	Err.setFuncLevel(SURFACE, closure)
	castClosures[target] = closure
	return closure
end

-- generic setter synthesis - the whole per-field runtime (modifier-plan 4). Setter closures
-- are CACHED per field name like the cast closures above: the only thing a setter captures
-- is `key`, so one closure per distinct name serves every Modifier, and a chain
-- `mod:Size(a):Position(b)` does not allocate and drop one closure per step. Bounded by the
-- field names the (static) code spells - a computed name (`m["Prop"..i]`) grows it without
-- bound (ROADMAP backlog). They stay untagged: `error(..., 2)` inside blames the
-- user's `mod:Field(...)` line directly (not table-reached).
-- Ref: 2026-09-08 H-250 H-331 H-482 round11 L 4 advisory RFC
local setterClosures: { [string]: (any, any) -> any } = {}

local function setterClosure(key: string): (any, any) -> any
	local cached = setterClosures[key]
	if cached ~= nil then
		return cached
	end
	local closure = function(selfArg: any, arg: any): any
		local oldFields = selfArg[FieldsKey]
		local old = oldFields[key]
		local value: any
		if type(arg) == "function" then
			local transform = arg :: (any) -> any
			if isState(old) then
				value = old:Compute(transform) -- 4-1: derived State, reactivity kept
			else
				value = transform(old) -- plain: current raw value, called now
			end
		else
			value = arg -- literal (a State literal replaces the whole field; nil = absent)
		end
		if isHandlerLayerValue(value) then
			-- level 2 = the user's `mod:Field(...)` line (the closure is not
			-- table-reached, so no tag)
			-- Ref: H-250
			error(
				`Quad0057 Modifier: field "{key}" cannot hold a handler-layer value (Ref/Observer/Effect/Slot/Modifier/Spread/mapper descriptor)`, -- error-code: shared
				2
			)
		end
		if type(value) == "function" then
			-- A transform that RETURNS a function would store a raw function in the field, which the
			-- Event handler would then connect - the initial-field table refuses the same value
			-- (`Quad0063`), and functions are refused so the two construction paths agree. Only the
			-- plain-field branch can get here (a State field's transform makes a State; a literal
			-- function is always a transform).
			-- Ref: 2026-10-01 Q79 round13 modifier-plan 3
			error(
				`Quad0063 Modifier: the transform for field "{key}" returned a function - a field cannot hold a function (an event handler does not belong in a Modifier; put it as an inline key on the element, or wrap it in a State)`, -- error-code: shared
				2
			)
		end
		local newFields = table.clone(oldFields)
		newFields[key] = value
		return newModifier(newFields, selfArg.__quadModifier) -- setters keep the tag
	end
	setterClosures[key] = closure
	return closure
end

function ModifierMT.__index(_self: any, key: any): any
	local method = methods[key]
	if method ~= nil then
		return method
	end
	if type(key) == "string" and string.match(key, "^As%u") ~= nil then
		-- reserved cast prefix (modifier-plan 11): `As` + UpperCamel is never a field.
		-- `AspectRatio`-style names (lowercase after `As`) stay setters; the
		-- generator refuses to emit a property that matches the prefix.
		return castClosure(string.sub(key, 3))
	end
	if type(key) == "string" and string.sub(key, 1, 2) == "__" then
		-- A `__`-prefixed name is never a property - serving a setter
		-- for `__apply` would make `state:Apply(modifier)` pass State's duck-typed factory check and mint
		-- a Modifier with an `__apply = <State>` field that dies much later in Dispatch with
		-- "no handler matched key __apply". nil here -> Apply's own "must be a function or an
		-- object with an __apply method" raise, like every other non-factory value.
		-- Ref: H-552 round11 C 1
		return nil
	end
	if type(key) ~= "string" then
		-- The generic setter mirrors `construct`'s key rule
		-- (the two creation paths must not drift): only string keys become setters;
		-- `construct` in turn refuses the keys this path can never make into setters.
		-- Non-string keys (AttrKey/MapperDescriptor) go in the props table directly.
		-- Ref: 2026-09-07 H-310 H-448 Q11
		Err.errorBeforeNearest(
			"Quad0058 Modifier: setter keys must be strings (got "
				.. typeof(key)
				.. ") - put a non-string key in the props table itself (Frame { [key] = value })",
			SURFACE
		)
	end
	return setterClosure(key)
end

-- Modifier(a, b, ...) - the SHAPE: each argument is a
-- Modifier or a plain `{ field = value }` table, fields merge in order, later
-- wins like Overridden, `Modifier()` == `Modifier({})`. The validation
-- rules below are implementation choices (vetoable):
--   - a "field table" is a metatable-less plain table - any other quad
--     object (Source/State/Ref/None ...) is rejected instead of having its
--     internals merged as fields; brands are
--     not metatables, so the plain-branded values (AttrKey - its `Name`
--     would merge as a field and silently RENAME the instance; MapperDescriptor)
--     are excluded by `Brand.isPlainBranded` (shared with Attr/Tag);
--   - keys must be field names (strings);
--   - values take the setter's handler-layer check, and a FUNCTION value is
--     rejected: the setter reads a function as a transform (modifier-plan 4), and
--     storing it raw here would make the two construction paths diverge
--     silently - use `mod:Field(fn)` for transforms.
-- Ref: H-310 H-377 round17
local function isPlainFieldTable(arg: any): boolean
	-- No `not isState / not isHandlerLayerValue` here: they would be dead after the
	-- metatable check (every one of those values carries a metatable) - the same
	-- shape as Attr's gate
	-- Ref: H-390
	return type(arg) == "table" and getmetatable(arg) == nil and not isPlainBranded(arg)
end

-- shared by `Modifier(...)` (tag true) and every TypedFactory constructor (tag =
-- class name) - one merge body, the tag is the only difference
local function construct(tag: any, ...: any): any
	local merged: { [any]: any } = {}
	for i = 1, select("#", ...) do
		local arg = select(i, ...)
		if isModifier(arg) then
			for k, v in arg[FieldsKey] do
				merged[k] = v
			end
		elseif isPlainFieldTable(arg) then
			for k, v in arg :: { [any]: any } do
				if type(k) ~= "string" or k == "" then
					Err.errorBeforeNearest(
						`Quad0059 Modifier: initial-field table keys must be non-empty field names (got {if k == ""
							then '""'
							else typeof(k)} at argument #{i})`,
						SURFACE
					)
				end
				-- The same keys the setter path can never produce - a cast-prefix
				-- name (`AsTextLabl` - the header's typo case) or a reserved method name would land
				-- as a field here and be unreachable through `mod:X(...)`
				-- Ref: H-448 round3
				if methods[k] ~= nil then
					Err.errorBeforeNearest(
						`Quad0060 Modifier: field "{k}" collides with a reserved Modifier method`,
						SURFACE
					)
				end
				if string.match(k, "^As%u") ~= nil then
					Err.errorBeforeNearest(
						`Quad0061 Modifier: field "{k}" matches the reserved cast prefix As<Class> - casts are methods, not fields`,
						SURFACE
					)
				end
				if string.sub(k, 1, 2) == "__" then
					-- The `__index` twin of this gate - both creation paths must refuse the same keys;
					-- a `__apply` field here would die much later in Dispatch with "no handler matched
					-- key __apply"
					-- Ref: H-310 H-552 H-561 round11
					Err.errorBeforeNearest(
						`Quad0062 Modifier: field "{k}" starts with "__" - metamethod-looking names are never properties`,
						SURFACE
					)
				end
				if type(v) == "function" then
					-- A bare "use mod:{k}(fn)" hint would point an EVENT handler at the transform-function
					-- arm (the setter would call it once with old=nil and store nil), so the message says
					-- Modifiers carry no events (the backend's `Modifier<C>` type omits them).
					-- Ref: 2026-09-16 modifier-plan.md
					Err.errorBeforeNearest(
						`Quad0063 Modifier: field "{k}" in an initial-field table cannot be a function - a transform goes through mod:{k}(fn); an event handler does not belong in a Modifier (put it as an inline key on the element, or wrap it in a State)`, -- error-code: shared
						SURFACE
					)
				end
				if isHandlerLayerValue(v) then
					Err.errorBeforeNearest(
						`Quad0057 Modifier: field "{k}" cannot hold a handler-layer value (Ref/Observer/Effect/Slot/Modifier/Spread/mapper descriptor)`, -- error-code: shared
						SURFACE
					)
				end
				merged[k] = v
			end
		else
			Err.errorBeforeNearest(
				`Quad0065 Modifier: argument #{i} must be a Modifier or a plain field table (got {typeof(arg)})`,
				SURFACE
			)
		end
	end
	return newModifier(merged, tag)
end

local function checkName(fn: string, what: string, name: any)
	if type(name) ~= "string" or name == "" then
		Err.errorBeforeNearest(
			`Quad0066 Modifier.{fn}: {what} must be a non-empty class name string (got {typeof(name)})`,
			SURFACE
		)
	end
end

-- Modifier.TypedFactory(name) -> ctor (modifier-plan 11): ONE job -
-- make `name` known and return its tagged constructor. A PUBLIC base API: the
-- provider registers its engine classes through it at UseProvider and
-- component authors register theirs the same way (a `MaterialButtonModifier`
-- with custom fields is as first-class as `FrameModifier`). Dedup: the same
-- name always returns the same constructor (two modules may both ask).
-- Ref: 2026-09-04
local function TypedFactory(name: any): any
	checkName("TypedFactory", "name", name)
	local existing = constructors[name]
	if existing ~= nil then
		return existing
	end
	known[name] = true
	local ctor = function(...: any): any
		return construct(name, ...)
	end
	-- The user's `q.Modifier "Frame" (...)` line is blamed
	-- Ref: H-238
	Err.setFuncLevel(SURFACE, ctor)
	constructors[name] = ctor
	return ctor
end

-- Modifier.DefineSubtype(parent, subtype) (modifier-plan 11): ONE job - register the edge
-- `subtype < parent`. Both names become known (so order of registration is
-- free), a subtype may collect several parents (interfaces / multiple
-- inheritance - modifier fields are present-or-absent, nothing conflicts),
-- the same edge twice is a no-op, and only a cycle is refused.
local function DefineSubtype(parent: any, subtype: any)
	checkName("DefineSubtype", "parent", parent)
	checkName("DefineSubtype", "subtype", subtype)
	if parent == subtype or isAncestorOrSelf(subtype, parent) then
		Err.errorBeforeNearest(
			`Quad0067 Modifier.DefineSubtype: cannot make "{subtype}" a subtype of "{parent}" - that would make a cycle`,
			SURFACE
		)
	end
	known[parent] = true
	known[subtype] = true
	local set = parents[subtype]
	if set == nil then
		set = {}
		parents[subtype] = set
	end
	set[parent] = true
end

local Modifier = setmetatable({ Overridden = Overridden, TypedFactory = TypedFactory, DefineSubtype = DefineSubtype }, {
	__call = function(_self: any, ...: any): any
		return construct(true, ...)
	end,
})
table.freeze(Modifier)

-- Public surface tagged (Overridden is reached both as
-- Modifier.Overridden and as the colon method - same function object)
-- Ref: H-238
Err.setFuncLevel(
	SURFACE,
	getmetatable(Modifier).__call,
	Overridden,
	TypedFactory,
	DefineSubtype,
	methods.As,
	-- Every public method, so the list does not drift
	-- Ref: H-410
	methods.Apply,
	methods.Peek,
	-- The non-string-key error is raised from the metamethod itself
	-- Ref: Q11
	ModifierMT.__index
)

-- internal sentinel that fills a consumed array slot (never user-facing -
-- `Processed*` idiom, same frozen+named shape as `None` - one constructor in `Dispatch/Handler.luau`)
local ProcessedModifier = require("./Handler").sentinel("ProcessedModifier")

-- flatten(input) -> input - the plan's pseudocode 1:1. Mutates and returns the same table.
-- Ref: modifier-plan.md exact form of flatten
local function flatten(input: { [any]: any }): { [any]: any }
	-- A Modifier at a HASH key is a misuse -
	-- there is nothing to merge it into, and letting it through hands the
	-- key's handler a raw table (engine error blamed inside quad). Reject
	-- here, before any slot is consumed. errorBefore: flatten runs inside
	-- the tagged `drive`, so the OUTERMOST tagged frame's caller (the
	-- user's `q.Elem "Frame" {}` / `drive` line) is charged.
	-- Ref: 2026-09-04 H-272 H-312
	-- Walk the HASH part only (a full pass would visit the array part
	-- twice on every drive): `next` continued from the last array key skips
	-- the hole-free array part; sparse numeric keys live in the hash part and
	-- are caught too (a Modifier at `[5]` beyond `#input` is not consumed).
	-- The same walk carries `drive`'s array-key domain check (`Quad0085`), so it costs no
	-- separate `pairs` pass: array-part keys
	-- are positive integers by definition, so a `[0]`/`[-1]`/`[1.5]` key can only
	-- sit in the hash part. It must fire BEFORE any handler touches bookkeeping
	-- - such keys would otherwise die in the leaf handler's
	-- `setOffsetSource`/`setEmpty` with an internal line. Positive integer keys
	-- past a hole are not checked (sparse holes are UB; no `Quad0085`). The
	-- message keeps its `Dispatch.drive:` prefix - flatten has one caller, `drive`.
	-- Ref: 2026-10-02 H-256 H-495
	local n = #input
	local k: any = if n > 0 then n else nil
	while true do
		local v: any
		k, v = next(input, k)
		if k == nil then
			break
		end
		if type(k) == "number" and (k < 1 or k % 1 ~= 0) then
			Err.errorBefore(`Quad0085 Dispatch.drive: array keys must be positive integers (got {k})`, SURFACE)
		end
		-- Normal path, `type` first - a Modifier is a table,
		-- so most prop values (numbers, strings, userdata) skip the brand lookup
		-- Ref: 2026-10-06 Q167 round14
		if type(v) == "table" and isModifier(v) then
			Err.errorBefore(
				`Quad0068 Modifier: a Modifier cannot be a value of key "{tostring(k)}" - place it in the array part`, -- error-code: shared
				SURFACE
			)
		end
		-- The Spread twin of Quad0068 (the array-part Spreads were expanded just before - Dispatch drive)
		-- Ref: 2026-10-20 3.4.0
		if type(v) == "table" and isSpread(v) then
			Err.errorBefore(
				`Quad0068 Dispatch.drive: a Spread cannot be the value of key "{tostring(k)}" - place it in the array part`, -- error-code: shared
				SURFACE
			)
		end
	end
	for i = n, 1, -1 do -- NOTE: reverse - the LAST modifier must write first
		local value = input[i]
		if not isModifier(value) then
			continue
		end
		input[i] = ProcessedModifier -- consume the slot, keep the array hole-free
		for key, modValue in value[FieldsKey] do
			if input[key] ~= nil then
				-- already taken - an inline key (present before this loop, `None`
				-- included) or a later modifier (visited earlier) wins
				continue
			end
			input[key] = modValue
		end
	end
	return input
end

return {
	Modifier = Modifier,
	flatten = flatten,
	ProcessedModifier = ProcessedModifier,
	_FieldsKey = FieldsKey, -- specs only (private)
}
