--!strict
--[[
	Tag - array-part value object + its reference-counted handler.

	Value API (immutable clone chaining - every operation returns a clone).
	`names` everywhere below is `string | Tag | { names }` - a name, another
	Tag (its whole set), or a plain list of those, nested to any depth - the
	same `flattenInto` door takes all three, like `Attr(store, attr,
	{ plain })` does:
	  Tag(...names) -> tag                 -- vararg constructor; Tag() is valid
	  tag:Added(names) -> Tag              -- clone + add name(s)
	  tag:Removed(names) -> Tag
	  tag:Contains(...names) -> boolean     -- all present (vararg; nil is an error)
	  for name in tag do             -- generalized iteration (`__iter`)
	  tag:Apply(factory) -> U              -- factory(self) sugar (Modifier pattern)
	  Tag.Merged(tag1, tag2, ...) -> Tag   -- lossless set union (Tags only - the
	                                          strict spelling of Tag(tag1, tag2, ...))

	Handler (registered by InitTag on each module instance - the module that
	declares the value owns its handler registration): the entity actually
	registered is "TagFallbackHandler" at HANDLER_PRIORITY_FALLBACK, wrapping the reference
	count algorithm - addTag wholly in process, removeTag wholly in the
	retractor, per-name holder POSITION sets (`tagNameMap`), batched engine
	calls. Engine ops `addTag`/`removeTag` are backend-injected; quad-base
	installs loud error stubs so the guidance path works before any backend
	loads.
	Ref: 2026-09-07 2026-09-15 H-278 H10-1 H-380 H-389 round16 tag-plan.md
	Ref: archive/surveys/2026-09-07-source-layout-plan.md 3 (b)
]]

local Brand = require("./Brand")
local DebugKeyFilter = require("./DebugKeyFilter")
local Relate = require("./Relate")
local QuadTypes = require("../luau_packages/quad_types")
local Err = require("./ErrorNamespace")
local NotInstalled = require("./NotInstalled")
local InitDispatch = require("./Dispatch")
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

local TagBrand = Brand.TagBrand
local isTag = Brand.isTag

local TagImpl = {}
TagImpl.__index = TagImpl
-- `TagMarker` (quad-types) - the type promises the marker, so the value carries
-- it; read through `__index`, zero per-instance slots. Identity is
-- still the brand (`isTag`) - this field is the input-position type's evidence
-- (Tag/Attr/Observer/Effect use markers like State/Slot).
-- Ref: 2026-09-07 H-300 typing-limits 8.11
TagImpl.__quadTag = true
-- `__tostring`: the name set, sorted (it is a hash set)
-- Ref: 2026-09-08 advisory 1
function TagImpl.__tostring(self: any): string
	local names = {}
	for name in self._names do
		names[#names + 1] = `"{name}"`
	end
	table.sort(names)
	return `Tag({table.concat(names, ", ")})`
end

-- names are stored as a set ({[name]: true}) plus nothing else - order is
-- irrelevant to the union semantics and the engine batch call takes a list
local function newTag(names: { [string]: true }): any
	local self = setmetatable({ _names = table.freeze(names) }, TagImpl)
	TagBrand:Register(self)
	return table.freeze(self)
end

-- The one gate a name passes on its way into a set; every door reaches it through
-- `flattenInto`, so the empty-name check has one copy
local function addName(target: { [string]: true }, name: string)
	-- An empty name would otherwise reach the engine op at dispatch depth
	-- Ref: H-417 G-01
	if name == "" then
		Err.errorBeforeNearest("Quad0199 Tag: names must be strings - an empty string is not a tag name", SURFACE)
	end
	target[name] = true
end

-- One door for every name-bearing argument:
-- a string, a Tag value (its whole name set -`Tag.Merged` is the Tags-only
-- spelling of the same union), or a plain array whose elements are again any
-- of the three (nested lists flatten). Everything else is a validation error
-- with the shape named - a hash key, a nil hole, a non-Tag metatable
-- table, a plain-branded quad value.
-- The type side is `TagNames = string | { read [number]: TagNames } | TagMarker`
-- (quad-types; `read` indexer because a mutable `{T}` is invariant and would
-- reject a `{Tag | string}` literal). Hash tables slip past
-- the type (a table without an indexer satisfies an indexer type), so this
-- runtime gate is the one that names them.
-- Ref: 2026-09-07 H-380 H-389 archive/surveys/2026-09-07-source-layout-plan.md 3 (b)
local function flattenInto(target: { [string]: true }, v: any)
	if type(v) == "string" then
		addName(target, v)
	elseif isTag(v) then
		for name in pairs((v :: any)._names :: { [string]: true }) do
			target[name] = true
		end
	elseif type(v) == "table" then
		if getmetatable(v) ~= nil or Brand.isPlainBranded(v) then
			Err.errorBeforeNearest( -- error-code: inline if
				if Brand.isPlainBranded(v)
					then "Quad0200 Tag: names must be strings, Tags, or a plain {...} list of those (got an AttrKey/Mapper descriptor)" -- error-code: shared
					else "Quad0200 Tag: names must be strings, Tags, or a plain {...} list of those (got a table with a metatable)", -- error-code: shared
				SURFACE
			)
		end
		-- A list that contains itself (`t[1] = t`) is undefined: it recurses until a stack overflow.
		-- No depth guard (`Quad0201` is retired): stack overflow is not defended anywhere else either,
		-- so a recursive cycle gets no limit.
		-- Ref: 2026-10-06 Q28 Q172 Q176 round3 round14
		local count, maxIndex = 0, 0
		for k, item in pairs(v :: { [any]: any }) do
			if type(k) ~= "number" or k % 1 ~= 0 or k < 1 then
				Err.errorBeforeNearest(
					"Quad0202 Tag: names must be strings, Tags, or a plain {...} list of those - a name list is an array, not a hash table",
					SURFACE
				)
			end
			count += 1
			if k > maxIndex then
				maxIndex = k
			end
			flattenInto(target, item)
		end
		if count ~= maxIndex then
			Err.errorBeforeNearest(
				"Quad0203 Tag: names must be strings, Tags, or a plain {...} list of those - a name list cannot have nil holes",
				SURFACE
			)
		end
	else
		Err.errorBeforeNearest(
			`Quad0200 Tag: names must be strings, Tags, or a plain \{...} list of those (got {typeof(v)})`, -- error-code: shared
			SURFACE
		)
	end
end

-- A nil ARGUMENT means "nothing to add/remove" - for the constructor's vararg slots, `Added`/`Removed`'s
-- one argument and `Merged`'s slots. A nil HOLE inside a list stays an error: a table cannot hold nil, so
-- `{ cond and "a" or nil, "b" }` silently truncates, while an argument's presence is exact (`select("#")`).
-- This is what makes the immutable idiom `tag:Added(if cond then "Even" else nil)` an EXPRESSION that must
-- be assigned - the alternative, a statement `if cond then tag:Added("Even") end`, drops the returned Tag
-- silently and no type checker catches it. The idiom teaches that the base is not changed and the result
-- must be assigned with `=`. `Contains` keeps rejecting nil: asking "is nil a member" is a bug, not an
-- empty choice.
-- Ref: 2026-09-21 H-380 H-468 tag-plan.md getting-started 05
function TagImpl.Added(self: any, nameOrList: any): any
	local names = table.clone(self._names)
	if nameOrList ~= nil then
		flattenInto(names, nameOrList)
	end
	return newTag(names)
end

function TagImpl.Removed(self: any, nameOrList: any): any
	-- Same validation as `Added`, so a non-string is not a silent no-op
	-- Ref: H-344
	local toRemove: { [string]: true } = {}
	if nameOrList ~= nil then
		flattenInto(toRemove, nameOrList)
	end
	local names = table.clone(self._names)
	for name in pairs(toRemove) do
		names[name] = nil
	end
	return newTag(names)
end

-- Variadic - every name must be present; a nil (or non-string) argument is an error,
-- never a silent false. Zero names (a dynamic unpack) is allowed and vacuously true.
-- Ref: H-468 G-20 Q32
function TagImpl.Contains(self: any, ...: string): boolean
	local n = select("#", ...)
	for i = 1, n do
		local name = select(i, ...)
		if type(name) ~= "string" then
			Err.errorBeforeNearest(
				`Quad0205 Tag:Contains: names must be strings (got {typeof(name)} at argument {i})`,
				SURFACE
			)
		end
		if self._names[name] ~= true then
			return false
		end
	end
	return true
end

-- Generalized iteration instead of a `:Names()` method - `for name in tag do`. Hands out the frozen
-- set itself (no allocation); `pairs(tag)` bypasses `__iter` and walks the wrapper (Luau superseded
-- `__pairs` with `__iter`) - documented caveat, not supported.
-- Ref: 2026-09-15 public surface (26)
function TagImpl.__iter(self: any)
	return next, self._names
end

function TagImpl.Apply(self: any, factory: any): any
	if type(factory) ~= "function" then
		-- Sibling `State:Apply` gates too; without it a non-function dies at the call with
		-- `Tag.luau` on the blame line
		-- Ref: 2026-09-08 H-497 I-4
		Err.errorBeforeNearest(`Quad0206 Tag: Apply factory must be a function (got {typeof(factory)})`, SURFACE)
	end
	return factory(self)
end

-- Callable namespace: Tag(...names) constructs, Tag.Merged composes Tags.
local Tag = setmetatable({}, {
	__call = function(_self, ...: any)
		-- Vararg for static literal call sites; every slot
		-- goes through the one door, so `Tag(otherTag, "x", { "y", "z" })` works
		local names: { [string]: true } = {}
		-- Visit every vararg slot (select, not `{...}`+ipairs - a nil hole would
		-- silently drop everything after it; Attr's __call does the same).
		-- A nil SLOT is "nothing here" (see `Added`) - the slot count
		-- is exact, so nothing after it is lost; every non-nil slot is validated.
		for i = 1, select("#", ...) do
			local v = select(i, ...)
			if v ~= nil then
				flattenInto(names, v)
			end
		end
		return newTag(names)
	end,
})

function Tag.Merged(...: any): any
	local names: { [string]: true } = {}
	for i = 1, select("#", ...) do
		local tag = select(i, ...)
		if tag == nil then
			continue -- nil slot = nothing (see `Added`)
		end
		if not isTag(tag) then
			Err.errorBeforeNearest("Quad0207 Tag.Merged: arguments must be Tag values", SURFACE)
		end
		-- The Tag arm of the one door, so there is no second spelling of the union
		-- Ref: H-461 round3 9
		flattenInto(names, tag)
	end
	return newTag(names)
end

table.freeze(Tag)

-- Public constructors/methods are tagged so argument-validation
-- raises (Nearest - quad-error header: validation blames the caller even
-- when nested in a callback) land on the user's line, not this file. Tagged
-- once at file scope - the tag map lives in the shared namespace.
-- Ref: H-231 H-238
Err.setFuncLevel(
	SURFACE,
	getmetatable(Tag).__call,
	Tag.Merged,
	TagImpl.Added,
	TagImpl.Removed,
	TagImpl.Contains,
	TagImpl.Apply
)

--[[
	InitTag(module) - installs the value namespace, the op stubs (when no
	backend filled them yet) and registers TagFallbackHandler on this module
	instance's dispatch. Registries are per module instance.
	Ref: H-174 H-194
]]
-- The loud stub factory (`NotInstalled.luau` - one body for the three modules)
-- Ref: Q3 2)
local function notInstalled(name: string): (...any) -> ...any
	return NotInstalled(name, "the tag ops")
end

local function Init(module: any)
	module.Tag = Tag
	if module.Backend.addTag == nil then
		module.Backend.addTag = notInstalled("addTag")
	end
	if module.Backend.removeTag == nil then
		module.Backend.removeTag = notInstalled("removeTag")
	end

	-- Idempotent pull of the dispatch module
	-- Ref: H-174
	module:RunInit(InitDispatch)
	local dispatch: QuadTypes.Dispatch = module.Dispatch

	-- {[inst(weak)] = {[tagName] = {[k]: true}}} - per-name POSITION sets
	-- (tag-plan: holders keyed by position, not Tag identity - the same
	-- immutable Tag object reused at two positions must count twice)
	local tagNameMap = Relate()

	DebugKeyFilter.register(dispatch, "TagStringKeyDebugFilter", function(v: any): string?
		return if isTag(v) then "Tag" else nil
	end)

	dispatch.addHandler({
		name = "TagFallbackHandler",
		-- Only number keys can match (isHandlable checks it too)
		-- Ref: H-484
		keyType = "number",
		isHandlable = function(_inst: any, k: any, v: any): boolean
			-- The k type check is mandatory, or this FALLBACK guard
			-- against named-slot leakage becomes dead code
			-- Ref: H-52
			return type(k) == "number" and isTag(v)
		end,
		priority = dispatch.HANDLER_PRIORITY_FALLBACK,
		process = function(inst: any, k: any, v: any, _index: number): (any?, boolean) -> ()
			-- Terminal handlers register their array position - a Tag
			-- contributes no physical element, so the pair is None/0
			-- (one body, Bookkeeping `setEmpty`)
			-- Ref: H-39
			module.Bookkeeping.setEmpty(inst, k, inst)

			local added: { string } = {}
			for name in v do
				local holders = tagNameMap:GetStrong(inst, name)
				if holders == nil then
					holders = {}
					tagNameMap:SetStrong(inst, name, holders)
				end
				if next(holders) == nil then
					table.insert(added, name) -- first position to hold this name
				end
				holders[k] = true
			end
			if #added > 0 then
				-- Batched (web className contract); the op is read late because the backend may replace it
				-- Ref: H-174
				module.Backend.addTag(inst, added)
			end
			return function(nextValue: any?, _retracting: boolean)
				-- nextValue is nil (plain retract) or a Tag this same handler
				-- is about to reprocess - type guaranteed by the chain contract
				if v == nextValue then
					return -- immutable: same object = same name set, pure skip
				end
				local removed: { string } = {}
				for name in v do
					if nextValue ~= nil and nextValue:Contains(name) then
						-- Survivor: KEEP the holder registration - dropping it would make
						-- the following process re-addTag an unchanged name
						-- Ref: 2026-08-14
						continue
					end
					-- always present (our own process registered it) - cast for the solver
					local holders = tagNameMap:GetStrong(inst, name) :: { [any]: any }
					holders[k] = nil
					if next(holders) == nil then
						table.insert(removed, name)
						-- Drop the empty holder set - dynamic names (`Tag("item-" .. id)`)
						-- otherwise accumulate one table per name for the instance's lifetime
						-- Ref: 2026-09-06 H-331
						tagNameMap:SetStrong(inst, name, nil)
					end
				end
				if #removed > 0 then
					module.Backend.removeTag(inst, removed) -- batched
				end
			end
		end,
	} :: QuadTypes.Handler)
end

return { Tag = Tag, Init = Init }
