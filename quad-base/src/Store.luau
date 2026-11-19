--!strict
--[[
	Store - a named bag of Sources, explicitly initialised.
	`.claude/base/store-plan.md` "Store = Source들의 이름 붙은 모음 (명시적
	초기화)" and "타입 추론 문제 -`store.key`(dot-access)를 1급 경로로
	확정" (`store:Of<<T>>(name)`), as-is.

	  local store = quad.Store<<{ hp: Source<number> }>>({ hp = Source(100) })
	  store.hp:Get()          -- plain record field -> the Source itself
	  store:Of<<T>>(name)     -- the ONLY dynamic-key door; creates on first use
	  store:Names()           -- keys at this moment (declared + created by Of)

	- The shadow table IS the store (`H-153`): `table.clone(defaults or {})`
	  becomes the object; methods live in `__index`, so `Names()` does not
	  count them and `store.key` stays a plain field.
	- Constructor validation, one pass over `defaults` (`H-122` + `H-153`):
	  every value must pass `isSource` (whitelist - raw values would be
	  accepted silently and die at the first `:Get()`), and no key may be a
	  reserved name. Both are user input -> `Err.errorBeforeNearest(…, SURFACE)` (`H-231` walker), English.
	- `RESERVED` here is the runtime single source of the reserved names;
	  the type function `CheckReservedKeys` in quad-types carries a copy -
	  rename both together. `__reservedCheck` is a phantom (type-only) field.
	- `isModifier` is NOT checked here - the `Source` constructor does it,
	  which covers the `Of` path too (`modifier-plan.md` 7번).
	- No METHOD lets an externally made Source be inserted later (a raw field write
	  `store.x = Source(...)` is not blocked at runtime - the type surface is the gate); `Of` is the
	  one lazy spot left, and it is explicit about giving up type safety.

	Assembly (`H-174`): `InitStore(module)` -`Of` creates values through
	`module.Source`, read at call time; the init pulls `InitSource` in itself
	(`RunInit` is idempotent), so `New()` order is irrelevant.
]]

local Brand = require("./Brand")
local InitSource = require("./Source")
local QuadTypes = require("../luau_packages/quad_types")
local Err = require("./ErrorNamespace")
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

export type Store<T> = QuadTypes.Store<T>

local StoreBrand = Brand.StoreBrand
local DispatchHintBrand = Brand.DispatchHintBrand -- `q.Protocols.DispatchHint` (round14 Q161)
local isSource = Brand.isSource

-- Runtime single source of the reserved names (`H-153`). Mirror: quad-types
-- `CheckReservedKeys`. `__reservedCheck` cannot be derived from `__index`
-- because it is a phantom field.
local RESERVED = { Of = true, Names = true, __reservedCheck = true }
-- [2026-09-15 사용자 결정 - 공개 표면 (6)] every key starting with "__" is reserved too: Store's public
-- methods stay frozen at Of/Names (new features ship as free functions/sugar), and the double-underscore
-- space is kept for phantom/marker fields that the type side may add later. Mirror in `CheckReservedKeys`.
local function isReserved(name: string): boolean
	return RESERVED[name] == true or string.sub(name, 1, 2) == "__"
end

-- One predicate for both doors (`Of` `H-201`, constructor `H-347`) - 0순회 `H-367`:
-- they had drifted apart once already (the constructor let `Store({ Source(1) })` in).
local function checkKey(name: any, what: string)
	if type(name) ~= "string" or name == "" then
		-- `H-201`: nil died at `self[name] =` with an internal frame after already
		-- allocating a Source; a number silently broke `Names(): { string }`.
		-- round3 `H-443` (외부 리뷰 G-13): "" rode `Attr(store)` to `setAttr("")`
		Err.errorBeforeNearest(`Quad0193 Store: {what} must be a non-empty string (got {if name == "" then '""' else typeof(name)})`, SURFACE)
	end
	if isReserved(name) then
		Err.errorBeforeNearest(`Quad0194 Store: "{name}" is a reserved store key`, SURFACE)
	end
end

local function Init(module: any)
	module:RunInit(InitSource) -- `Of` needs `module.Source`; pull it in ourselves (idempotent)
	local Impl = {}
	Impl.__index = Impl
	-- `__tostring` (2026-09-08, advisory 권고 1): the declared key set, sorted for determinism
	function Impl.__tostring(self: any): string
		local names = Impl.Names(self)
		-- [2026-09-27 round13 E13] a `rawset(store, 1, …)` key (the docs say direct assignment is not
		-- blocked) made this sort throw "attempt to compare string < number" - a debugging path must
		-- not die on what the user was told is merely unsupported. Compare as strings.
		table.sort(names, function(a: any, b: any)
			return tostring(a) < tostring(b)
		end)
		local shown = table.create(#names)
		for i, n in names do
			shown[i] = tostring(n)
		end
		return `Store\{{table.concat(shown, ", ")}}`
	end

	-- round14 Q161, Q182 (user decision 2026-10-06): the `q.Protocols.DispatchHint` hook - the cause
	-- sentence for a Store left at a key no handler takes (`Quad0076`). Moved here from Dispatch's name branch.
	function Impl.__dispatchHint(_self: any, _key: any): string?
		return "a Store is not a value for any key: use one of its fields (store.Name) or wrap it (q.Attr(store))"
	end

	-- Dynamic keys only: the type cannot stop a computed name, so the runtime does.
	-- round14 `H-894` (user note 2026-10-06): `rawget` FIRST - a hit already proves the key valid (a
	-- reserved name can never be a raw field: `Of`/`Names` live on Impl, `__*` is refused at every door,
	-- and a non-string key's rawget is nil unless `rawset` put it there - unsupported, the docs say so),
	-- so `checkKey` runs only on the creating path.
	function Impl.Of(self: any, name: string): any
		local src = rawget(self, name) -- shadow = the store itself; never go through `__index`
		if src == nil then
			checkKey(name, "Of name") -- `H-201`
			src = module.Source(nil) -- == Source() - read lazily, not captured
			self[name] = src
		end
		return src
	end

	function Impl.Names(self: any): { string }
		local names = {}
		for name in self do
			names[#names + 1] = name
		end
		return names
	end

	local function Store(defaults: any?): any
		-- `H-204`: validate the bag itself before cloning it - a non-table died
		-- inside `table.clone`, and a bare Source (forgot the wrapping table) got
		-- pairs-walked into an error naming a Source-internal field.
		if defaults ~= nil then
			if type(defaults) ~= "table" then
				Err.errorBeforeNearest(`Quad0195 Store: defaults must be a table of Sources (got {typeof(defaults)})`, SURFACE)
			end
			if getmetatable(defaults) ~= nil then
				Err.errorBeforeNearest("Quad0196 Store: defaults must be a plain table without a metatable (a bare Source instead of { name = Source }?)", SURFACE)
			end
			if Brand.isPlainBranded(defaults) then -- `H-377` gate, fourth door (4순회 `H-390`; own message - 5순회)
				Err.errorBeforeNearest("Quad0197 Store: defaults must be a plain { name = Source } table (got an AttrKey/Mapper descriptor)", SURFACE)
			end
		end
		local self = table.clone(defaults or {}) -- `or {}`: `Store<<{}>>()` is valid (`H-83`)
		for name, value in self do
			checkKey(name, "key") -- `H-347`: same door as `Of` (`H-201`), one predicate (0순회 `H-367`)
			if not isSource(value) then
				Err.errorBeforeNearest(`Quad0198 Store: default for "{tostring(name)}" is not a Source (got {typeof(value)})`, SURFACE)
			end
		end
		setmetatable(self, Impl)
		StoreBrand:Register(self)
		DispatchHintBrand:Register(self)
		return self
	end

	-- `H-231`: public surface joins the shared error-namespace tag layer
	Err.setFuncLevel(SURFACE, Impl.Of, Impl.Names, Store)

	module.Store = Store
end

return Init
