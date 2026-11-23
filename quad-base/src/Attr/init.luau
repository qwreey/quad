--!strict
--[[
	Attr - the GROUP value object + its delegating handler. The name is
	`Attr`, not `Attribute` (also `AttrKey`, `StringAttr`..., engine op
	`setAttr`): quad's Attr is engine-agnostic on its face, and the fact that it
	binds to a Roblox Attribute is the backend's implementation detail.
	Ref: 2026-09-08 round16 attribute-plan.md archive/surveys/2026-09-07-source-layout-plan.md 8

	  Attr(store1, store2, ..., {plain = tbl})  -- flatten to one name map;
	                                                 -- overlapping names: LAST
	                                                 -- argument wins (constructor
	                                                 -- policy == Overridden)
	  Attr.Merged(a, b, ...)     -- compose Attr values; overlap = error
	  Attr.Overridden(a, b, ...) -- compose; overlap = last silently wins
	  attr:NameMap() -> {[string]: any}  -- flattened name -> Source/State/raw
	  StringAttr(name, value) / NumberAttr / BooleanAttr
	                                  -- typed scalar
	                                  -- SUGAR: a single-entry group
	                                  -- (`Attr({ [name] = value })`) -
	                                  -- no handler of its own; raw values are
	                                  -- type-checked here (the family knows
	                                  -- its type - AttrKey does not),
	                                  -- State/None pass through untouched

	plain-table values may be raw T or State<T>/Source<T> - they all flow down
	the single-key path where StateHandler unwraps. Store args are
	flattened via `store:Names()` (explicit initialization makes the
	declared key set knowable).

	Handler ("AttrGroupFallbackHandler", FALLBACK, registered by
	InitAttr - the declaring module owns it): per-name PRIVATE keys (`groupKey(v, name)`,
	memoized per group value object x name, minted through AttrKey's
	`_newUncachedKey` so they are distinct from the public cached key -
	cross-owner retraction structurally impossible), `groupClaimKeys` position
	claim BEFORE any name claim, delegation via
	`Dispatch.process(inst, key, source, 1)`, retractor = retractFrom on every
	delegated key + position claim return. The retractor never calls
	setAttr (values persist until an explicit None/nil).
	Ref: 2026-09-03 H-41 H-79 H-278 round4

	GC contract: the group value object is an
	INTERNAL KEY of `groupClaimKeys` and of the `groupKeys` memo - internal
	Relate keys are always strong, so a group value must never back-reference
	an inst.
	Ref: 2026-08-25 attribute-plan.md
]]

local Brand = require("./Brand")
local DebugKeyFilter = require("./DebugKeyFilter")
local Relate = require("./Relate")
local AttrKeyModule = require("@self/Key")
local QuadTypes = require("../luau_packages/quad_types")
local Err = require("./ErrorNamespace")
local InitDispatch = require("./Dispatch")
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

local AttrBrand = Brand.AttrBrand
local isAttr = Brand.isAttr
local isStore = Brand.isStore
local isState = Brand.isState
-- AttrKey/MapperDescriptor are plain tables carrying a brand, no metatable
-- Ref: H-377
local isPlainBranded = Brand.isPlainBranded
local None = require("./None").None -- `isNone` is `v == None` (None.luau header)
local newUncachedKey = AttrKeyModule._newUncachedKey

local AttrImpl = {}
AttrImpl.__index = AttrImpl
-- `AttrMarker` (quad-types) - the type promises the marker, so the value carries it;
-- read through `__index`, zero per-instance slots. Identity stays the brand -
-- the field is the input-position type's evidence (Tag/Attr/Observer/Effect use
-- markers like State/Slot).
-- Ref: 2026-09-07 H-300 typing-limits 8.11
AttrImpl.__quadAttr = true
-- `__tostring`: the attribute names, sorted. (`AttrKey` stays without one on purpose - it is a
-- metatable-less plain branded table, `Brand.isPlainBranded`.)
-- Ref: 2026-09-08 advisory 1
function AttrImpl.__tostring(self: any): string
	local names = {}
	for name in self._nameMap do
		names[#names + 1] = name
	end
	table.sort(names)
	return `Attr\{{table.concat(names, ", ")}}`
end

local function newAttr(nameMap: { [string]: any }): any
	local self = setmetatable({ _nameMap = table.freeze(nameMap) }, AttrImpl)
	AttrBrand:Register(self)
	return table.freeze(self)
end

function AttrImpl.NameMap(self: any): { [string]: any }
	return self._nameMap
end

-- Flatten one constructor argument into the map. Later writes win at the
-- CALLER's discretion (constructor/Overridden pass overwrite=true; Merged
-- passes false and errors on overlap).
-- The value check both the plain-table path and the Store path run - a function/table assigned
-- straight into a Store field would otherwise pass `q.Attr(store)` and die at dispatch depth
-- without an id (`Attr/Key.luau`)
-- Ref: 2026-09-30 Q147 3) round13
local function checkAttrValue(ctx: string, name: string, v: any)
	if type(v) == "function" then
		Err.errorBeforeNearest(
			`Quad0007 {ctx}: attribute "{name}" cannot be a function - attribute values are raw values or State`,
			SURFACE
		)
	end
	if type(v) == "table" and v ~= None and not Brand.isState(v) then
		-- The engine stores no table at all - a Slot/Ref/Tween/Modifier or any metatable'd
		-- table would reach `setAttr` at dispatch depth (brands are not metatables, so
		-- nothing else catches them)
		-- Ref: 2026-09-08 H-368 H-498 I-5
		Err.errorBeforeNearest(
			`Quad0008 {ctx}: attribute "{name}" cannot be a table - attribute values are raw values, None or State (got {typeof(
				v
			)})`,
			SURFACE
		)
	end
end

local function flattenArg(map: { [string]: any }, arg: any, overwrite: boolean, ctx: string)
	if isStore(arg) then
		for _, name in ipairs(arg:Names()) do
			if name == "" then
				-- Twin of the Store gate's empty-name check
				-- Ref: H-443 G-13 round3
				Err.errorBeforeNearest(`Quad0001 {ctx}: attribute name cannot be empty`, SURFACE) -- error-code: shared
			end
			if not overwrite and map[name] ~= nil then
				Err.errorBeforeNearest(`Quad0004 {ctx}: attribute name "{name}" appears more than once`, SURFACE) -- error-code: shared
			end
			-- The declared Source slot, or a value assigned straight into the field
			-- Ref: H-79
			local v = arg[name]
			checkAttrValue(ctx, name, v) -- error-code: via checkAttrValue
			map[name] = v
		end
	elseif isAttr(arg) then
		for name, v in pairs(arg:NameMap()) do
			if not overwrite and map[name] ~= nil then
				Err.errorBeforeNearest(`Quad0004 {ctx}: attribute name "{name}" appears more than once`, SURFACE) -- error-code: shared
			end
			map[name] = v
		end
	elseif type(arg) == "table" and getmetatable(arg) == nil and not isPlainBranded(arg) then
		-- "plain" is enforced - a Source/Ref/Tag/... (any quad value
		-- carrying a metatable) would otherwise be flattened field by field
		-- (`_value`, `Revision`, ...), an accident Modifier also guards against.
		-- Brands are weak-key registries, not metatables, so the
		-- metatable-LESS quad values (`Brand.isPlainBranded`) are
		-- excluded by brand; quad-roblox's metatable-less descriptors (OnChange
		-- `{ Name, Callback }`) fall to the function-value check below - an
		-- attribute value is raw T or State<T>, never a function (the engine
		-- cannot store one, and through THIS group path it would raise inside
		-- `setAttr` at dispatch depth).
		-- Scope: the group constructor only - the raw `[AttrKey] = v` key
		-- path stays untyped by design (`Attr/Key.luau` header).
		-- Ref: H-310 H-345 H-368 H-377 Q4 attribute-plan.md
		for rawName, v in pairs(arg :: { [any]: any }) do
			-- `""` would otherwise reach setAttr at dispatch depth
			-- Ref: H-421
			if type(rawName) ~= "string" or rawName == "" then
				Err.errorBeforeNearest(`Quad0001 {ctx}: plain-table keys must be non-empty strings`, SURFACE) -- error-code: shared
			end
			local name = rawName :: string
			checkAttrValue(ctx, name, v) -- error-code: via checkAttrValue
			if not overwrite and map[name] ~= nil then
				Err.errorBeforeNearest(`Quad0004 {ctx}: attribute name "{name}" appears more than once`, SURFACE) -- error-code: shared
			end
			map[name] = v
		end
	else
		Err.errorBeforeNearest(`Quad0010 {ctx}: arguments must be Stores, Attr values or plain tables`, SURFACE)
	end
end

local Attr = setmetatable({}, {
	__call = function(_self, ...: any)
		local map: { [string]: any } = {}
		for i = 1, select("#", ...) do
			-- Constructor overlap policy: last argument wins (== Overridden;
			-- use Attr.Merged to make overlap an error)
			-- Ref: round4
			flattenArg(map, select(i, ...), true, "Attr")
		end
		return newAttr(map)
	end,
})

function Attr.Merged(...: any): any
	local map: { [string]: any } = {}
	for i = 1, select("#", ...) do
		local arg = select(i, ...)
		if not isAttr(arg) then
			Err.errorBeforeNearest("Quad0011 Attr.Merged: arguments must be Attr values", SURFACE)
		end
		flattenArg(map, arg, false, "Attr.Merged")
	end
	return newAttr(map)
end

function Attr.Overridden(...: any): any
	local map: { [string]: any } = {}
	for i = 1, select("#", ...) do
		local arg = select(i, ...)
		if not isAttr(arg) then
			Err.errorBeforeNearest("Quad0012 Attr.Overridden: arguments must be Attr values", SURFACE)
		end
		flattenArg(map, arg, true, "Attr.Overridden")
	end
	return newAttr(map)
end

table.freeze(Attr)

-- Typed scalar sugar family - one-entry groups. `luaType` is the raw-value
-- check; a State/Source (StateHandler unwraps it downstream) or `None` (delete)
-- passes through. `nil` is rejected here: a plain table cannot hold it, so
-- the entry would silently vanish - the user must say `None`.
local function scalarSugar(fnName: string, luaType: string): (string, any) -> any
	local function sugar(name: string, value: any): any
		-- Same empty-name gate as the plain-table path
		-- Ref: H-421
		if type(name) ~= "string" or name == "" then
			Err.errorBeforeNearest(`Quad0001 {fnName}: name must be a non-empty string`, SURFACE) -- error-code: shared
		end
		if value == nil then
			Err.errorBeforeNearest(`Quad0014 {fnName}: value of "{name}" must not be nil - use None to delete`, SURFACE)
		end
		if not isState(value) and value ~= None and type(value) ~= luaType then
			Err.errorBeforeNearest(
				`Quad0015 {fnName}: value of "{name}" must be a {luaType}, State or None (got {typeof(value)})`,
				SURFACE
			)
		end
		return newAttr({ [name] = value })
	end
	Err.setFuncLevel(SURFACE, sugar)
	return sugar
end

local StringAttr = scalarSugar("StringAttr", "string")
local NumberAttr = scalarSugar("NumberAttr", "number")
local BooleanAttr = scalarSugar("BooleanAttr", "boolean")

-- Tag the public surface (see Tag.luau - same reasoning; the
-- handler-process raises below stay errorBefore, at dispatch depth)
-- Ref: H-238 H-410 H10-2
Err.setFuncLevel(SURFACE, getmetatable(Attr).__call, Attr.Merged, Attr.Overridden, AttrImpl.NameMap)

local function Init(quad: any)
	quad.Attr = Attr
	quad.StringAttr = StringAttr
	quad.NumberAttr = NumberAttr
	quad.BooleanAttr = BooleanAttr

	quad:RunInit(InitDispatch)
	quad:RunInit(AttrKeyModule.Init) -- delegation target must exist (idempotent)
	local dispatch: QuadTypes.Dispatch = quad.Dispatch

	-- group value object(weak) -> {[name] = private key} - memoized so a
	-- reprocessed group delegates through the SAME key objects and the name
	-- claim never collides with itself
	local groupKeys = Relate()
	-- (inst(weak), groupValue) -> k - position claim: the same group object at
	-- two positions of one instance is an immediate error
	-- Ref: AT-1 H-41
	local groupClaimKeys = Relate()

	DebugKeyFilter.register(dispatch, "AttrStringKeyDebugFilter", function(v: any): string?
		return if isAttr(v) then "Attr" else nil
	end)

	local function groupKey(v: any, name: string): any
		local key = groupKeys:GetStrong(v, name)
		if key == nil then
			key = newUncachedKey(name)
			groupKeys:SetStrong(v, name, key)
		end
		return key
	end

	dispatch.addHandler({
		name = "AttrGroupFallbackHandler",
		-- Only number keys can match (isHandlable checks it too)
		-- Ref: H-484
		keyType = "number",
		isHandlable = function(_inst: any, k: any, v: any): boolean
			-- k type check mandatory (array-part only)
			-- Ref: H-52
			return type(k) == "number" and isAttr(v)
		end,
		priority = dispatch.HANDLER_PRIORITY_FALLBACK,
		process = function(inst: any, k: any, v: any, _index: number): (any?, boolean) -> ()
			-- Terminal bookkeeping - the group contributes no element (one body,
			-- Bookkeeping `setEmpty`)
			-- Ref: H-39
			quad.Bookkeeping.setEmpty(inst, k, inst)

			-- Position claim FIRST - the same group's second position
			-- must be rejected before any name claim is half-recorded
			-- Ref: H-41
			local claimed = groupClaimKeys:GetStrong(inst, v)
			if claimed ~= nil and claimed ~= k then
				Err.errorBefore(
					"Quad0016 Attr: the same group value is placed at two positions of this instance",
					SURFACE
				)
			end
			-- Dedup: the retractor below skips
			-- teardown when the SAME immutable group is re-emitted, and it also
			-- leaves our position claim in place - so "already claimed by this
			-- very position" at entry means exactly that re-emission. Skip the
			-- delegation loop then: the per-name chains are still live, and
			-- re-delegating would re-run K unconditional setAttr calls
			-- (TagFallbackHandler's holder check is the same idea).
			-- Ref: H-154 H10-8
			local reemit = claimed == k
			groupClaimKeys:SetStrong(inst, v, k)

			if not reemit then
				for name, source in pairs(v:NameMap()) do
					dispatch.process(inst, groupKey(v, name), source, 1) -- delegate: fresh chain, index 1
				end
			end
			return function(nextValue: any?, _retracting: boolean)
				if v == nextValue then
					return -- immutable: same object = same name map, pure skip
				end
				-- uniform teardown - survivors are re-registered by the next
				-- process (Dispatch guarantees retractor -> process order);
				-- never calls setAttr, never calls Dispatch.process.
				-- Keys are recomputed from the memoized groupKey (no captured
				-- table - the re-emit path returns an equivalent retractor).
				for name in pairs(v:NameMap()) do
					dispatch.retractFrom(inst, groupKey(v, name), 1)
				end
				-- position claim return - only while it is still ours
				if groupClaimKeys:GetStrong(inst, v) == k then
					groupClaimKeys:SetStrong(inst, v, nil)
				end
			end
		end,
	} :: QuadTypes.Handler)
end

return {
	Attr = Attr,
	StringAttr = StringAttr,
	NumberAttr = NumberAttr,
	BooleanAttr = BooleanAttr,
	Init = Init,
}
