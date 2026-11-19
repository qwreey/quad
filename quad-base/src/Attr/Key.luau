--!strict
--[[
	AttrKey - the single-key attribute primitive + its name-claim handler.

	  AttrKey(name) -> key            -- per-name weak cache: same name =
	                                       -- same object while anything holds it

	AttrKey is the UNTYPED primitive (`[AttrKey "x"] = v` - the value's type
	is not checked; it exists so the type need not be known);
	the typed scalar family `StringAttr(name, value)` etc. is array-part
	SUGAR over the group (`Attr({ [name] = value })`) and lives in
	Attr/init.luau. Use AttrKey directly for value types the family does not cover
	(engine-specific: Color3, UDim2, Instance ...); the backend's setAttr is
	what validates the value then.

	Handler ("AttrKeyFallbackHandler", FALLBACK priority, registered by
	InitAttrKey - the module that declares the value owns the handler, see
	Tag.luau header): matches on the KEY
	being an AttrKey object (hash part; v may be anything including nil).
	process = unconditional `setAttr(inst, key.Name, v)` + the name claim
	(`nameClaims`: (inst, name) -> owning key object; a different key claiming
	the same name is an immediate error). The retractor NEVER calls
	setAttr - it only returns the claim, and only when this key still
	owns it (only when it really steps back).

	`_newUncachedKey(name)` is the group delegation's private key factory
	(group keys must be DISTINCT objects from the public cached key so
	cross-owner retraction is structurally impossible). Internal only -
	never exposed on the module surface.
	Ref: 2026-09-03 2026-09-08 H-278 round16 attribute-plan.md
]]

local Brand = require("../Brand")
local Relate = require("../Relate")
local QuadTypes = require("../../luau_packages/quad_types")
local Err = require("../ErrorNamespace")
local NotInstalled = require("../NotInstalled")
local InitDispatch = require("../Dispatch")
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

local AttrKeyBrand = Brand.AttrKeyBrand
local DispatchHintBrand = Brand.DispatchHintBrand -- `q.Protocols.DispatchHint`

-- The `q.Protocols.DispatchHint` hook. An AttrKey is a frozen PLAIN table (no metatable
-- -`Brand.isPlainBranded`), so the hook is a field on the key itself (one shared function);
-- it is the KEY of an attribute entry, never a value.
-- Ref: 2026-10-06 Q161 Q182 round14
local function attrKeyDispatchHint(_self: any, _key: any): string?
	return "an AttrKey is a key, not a value: use it as the key ([q.AttrKey(name)] = value)"
end
local isAttrKey = Brand.isAttrKey

local function newKeyObject(name: string): any
	local key = table.freeze({ Name = name, __dispatchHint = attrKeyDispatchHint })
	AttrKeyBrand:Register(key)
	DispatchHintBrand:Register(key)
	return key
end

-- Public path: per-name weak cache (values weak - alive while anything holds
-- the key; a fully retracted name falls out and a later call mints a fresh
-- object nobody can compare against, which is fine).
-- Ref: attribute-plan.md
local cache = setmetatable({} :: { [string]: any }, { __mode = "v" })

local function AttrKey(name: string): any
	-- An empty name is not an attribute name either
	-- Ref: H-417
	if type(name) ~= "string" or name == "" then
		Err.errorBeforeNearest("Quad0001 AttrKey: name must be a non-empty string", SURFACE) -- error-code: shared
	end
	local cached = cache[name]
	if cached ~= nil then
		return cached
	end
	local key = newKeyObject(name)
	cache[name] = key
	return key
end
-- Public constructor tagged so validation blames the caller (the scalar sugar
-- family lives in Attr/init.luau and tags itself there)
-- Ref: H-238
Err.setFuncLevel(SURFACE, AttrKey)

local module = {
	AttrKey = AttrKey,
	_newUncachedKey = newKeyObject, -- group delegation only (private)
}

-- The loud stub factory (`NotInstalled.luau` - one body for the three modules)
-- Ref: Q3 2)
local function notInstalled(name: string): (...any) -> ...any
	return NotInstalled(name, "the attribute op")
end

function module.Init(quad: any)
	quad.AttrKey = AttrKey
	if quad.Backend.setAttr == nil then
		quad.Backend.setAttr = notInstalled("setAttr")
	end

	quad:RunInit(InitDispatch)
	local dispatch: QuadTypes.Dispatch = quad.Dispatch

	-- (inst(weak), name) -> the key object currently claiming that name.
	-- Strong values: the claim must outlive GC pressure while bound; released
	-- explicitly by the retractor.
	-- Ref: attribute-plan.md
	local nameClaims = Relate()

	dispatch.addHandler({
		name = "AttrKeyFallbackHandler",
		isHandlable = function(_inst: any, k: any, _v: any): boolean
			-- KEY-matched: hash-part nil belongs to the key's own handler
			-- (None.luau header) - v is deliberately not inspected
			return isAttrKey(k)
		end,
		priority = dispatch.HANDLER_PRIORITY_FALLBACK,
		process = function(inst: any, k: any, v: any, _index: number): (any?, boolean) -> ()
			local cur = nameClaims:GetStrong(inst, k.Name)
			if cur ~= nil and cur ~= k then
				-- Domain-language error; outermost blame so the user's line is
				-- charged even through group delegation
				-- Ref: H-272 attribute-plan.md
				Err.errorBefore(`Quad0002 AttrKey: attribute "{k.Name}" is already bound by another owner`, SURFACE)
			end
			nameClaims:SetStrong(inst, k.Name, k)

			-- Unconditional, nil included; the op is read late because the backend may replace it
			-- Ref: H-174
			quad.Backend.setAttr(inst, k.Name, v)

			return function(_nextValue: any?, _retracting: boolean)
				-- No engine side effect - claim return only, and only while we
				-- still own it (step back only when really leaving)
				-- Ref: dispatch-core-plan.md handler checklist 4
				if nameClaims:GetStrong(inst, k.Name) == k then
					nameClaims:SetStrong(inst, k.Name, nil)
				end
			end
		end,
	} :: QuadTypes.Handler)
end

return module
