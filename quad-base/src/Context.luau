--!strict
--[[
	Context - an EXPLICIT, typed value container passed down props. NOT an ambient
	tree-wide context: nothing is looked up through the tree; a
	component receives the bag as a named parameter and reads its own keys.
	The point is the intermediate layer - a shell that does not know the app's
	store schema can forward one `Context` without typing every store.

	Ownership: `_values` is a plain table - the bag holds its Providers and
	values STRONGLY (a Context's lifetime is a lower bound on the Stores in it;
	no weak variant). There is no enumeration surface on purpose: the bag is
	one source of truth, never forked or extended per subtree. Provider identity
	is per quad-base COPY - a Provider from
	another copy is not `isProvider` here (same as brands, `Brand.luau`).

	  Context()                         -> ctx                (empty bag)
	  Context.Provider<<T>>(name?)      -> Provider<T>        (unique table key; `T` is phantom)
	  ctx:Set(provider, value)          -> ctx                (nil value is an error - absence = not set)
	  ctx:Get(provider)                 -> T                  (ERROR if not set - a needed provider that
	                                                           nobody supplied is an error)
	  ctx:Peek(provider)                -> T?                 (nil if not set - the "has it?" probe)

	Keys are table identities (no string collisions across modules); the value
	map is keyed by the Provider table. `Set` MUTATES the bag it is called on
	(chaining returns self) - extending a parent's bag for a subtree is the
	creator's business (copy first). There is deliberately no immutable-clone
	`With`: one bag is the single source of truth, so debugging reads one place
	Dependency-free leaf, shared across quad instances.
	Ref: 2026-09-08 context-plan.md (surface, no immutable extension), archive/context-rejected.md
]]

local Brand = require("./Brand")
local Void = require("./Void")
local QuadTypes = require("../luau_packages/quad_types")
local Err = require("./ErrorNamespace")

local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE
local ContextBrand = Brand.ContextBrand
local ProviderBrand = Brand.ProviderBrand
local isProvider = Brand.isProvider
local DispatchHintBrand = Brand.DispatchHintBrand -- `q.Protocols.DispatchHint`

local ProviderImpl = {}
ProviderImpl.__index = ProviderImpl
-- the contravariant phantom that makes `Provider<T>` invariant - type-only, the value is
-- `Void` read through `__index` (zero per-instance slots, like `RefImpl.__quadRefIn`); nothing reads it
-- Ref: 2026-09-15 public surface (25)
ProviderImpl.__quadProviderAccepts = Void
function ProviderImpl.__tostring(self: any): string
	return if self.Name ~= nil then `Provider({self.Name})` else "Provider"
end
-- the `q.Protocols.DispatchHint` hook: the hint lives on the value, not in a name branch of Dispatch
-- (a hint that sent it to a numeric slot would raise `Quad0076` again)
-- Ref: 2026-10-06 Q161 Q182 round14, E80 round13
function ProviderImpl.__dispatchHint(_self: any, _key: any): string?
	return "a Provider is not a value for any key: read the value you need out of the Context first"
end

local function Provider(name: string?): any
	if name ~= nil and type(name) ~= "string" then
		Err.errorBeforeNearest(`Quad0035 Context.Provider: name must be a string (got {typeof(name)})`, SURFACE)
	end
	local self = setmetatable({ __quadProvider = true, Name = name }, ProviderImpl)
	ProviderBrand:Register(self)
	DispatchHintBrand:Register(self)
	return table.freeze(self)
end

local ContextImpl = {}
ContextImpl.__index = ContextImpl
ContextImpl.__quadContext = true
function ContextImpl.__tostring(self: any): string
	local n = 0
	for _ in self._values do
		n += 1
	end
	return `Context({n})`
end
-- the `q.Protocols.DispatchHint` hook (see ProviderImpl's)
-- Ref: Q161 Q182 round14
function ContextImpl.__dispatchHint(_self: any, _key: any): string?
	return "a Context is not a value for any key: read the value you need out of it first"
end

local function checkProvider(fnName: string, provider: any)
	if not isProvider(provider) then
		Err.errorBeforeNearest(
			`Quad0036 Context:{fnName}: key must be a Provider from Context.Provider() (got {typeof(provider)})`,
			SURFACE
		)
	end
end

function ContextImpl.Set(self: any, provider: any, value: any): any
	checkProvider("Set", provider)
	if value == nil then
		Err.errorBeforeNearest(
			`Quad0037 Context:Set: value for {tostring(provider)} must not be nil (absence is "not set")`,
			SURFACE
		)
	end
	self._values[provider] = value
	return self
end

function ContextImpl.Get(self: any, provider: any): any
	checkProvider("Get", provider)
	local value = self._values[provider]
	if value == nil then
		Err.errorBeforeNearest(
			`Quad0038 Context:Get: no value for {tostring(provider)} - the creator of this Context did not :Set it (use :Peek to test)`,
			SURFACE
		)
	end
	return value
end

function ContextImpl.Peek(self: any, provider: any): any
	checkProvider("Peek", provider)
	return self._values[provider]
end

local function Context(): any
	local self = setmetatable({ _values = {} }, ContextImpl)
	ContextBrand:Register(self)
	DispatchHintBrand:Register(self)
	return self
end

-- Tag the methods and Provider as public surface functions. The local `Context()` builder is a direct call
-- inside `__call` (quad-error tags only table-field calls), so the gate (`Quad0255`) and the SURFACE tag sit
-- on `__call` itself, below.
-- Ref: H-231 Q102 round13
Err.setFuncLevel(SURFACE, ContextImpl.Set, ContextImpl.Get, ContextImpl.Peek, Provider)

-- callable namespace (the `Tag`/`Attr` idiom -`setmetatable<A, B>` in the types)
local ContextConstructor = setmetatable({ Provider = Provider }, {
	__call = function(_self: any, ...: any)
		-- `Tag(...)`/`Attr{...}`/`Store{...}` take initial values, so `q.Context({ [P] = v })` reads
		-- naturally, but a silently dropped table would fail later at `:Get(P)` (Quad0038), far from the
		-- cause. The bag is mutable, so values are `:Set` from outside, not through an initializer (an
		-- initial-table arm is hard to type).
		-- Ref: 2026-09-28 Q102 (a) round13
		local n = select("#", ...)
		if n > 0 then
			Err.errorBeforeNearest(
				`Quad0255 Context: takes no arguments (got {n} argument{if n == 1 then "" else "s"}) - create an empty Context and fill it with ctx:Set(provider, value)`,
				SURFACE
			)
		end
		return Context()
	end,
})
-- The Tag/Attr `__call` idiom: tag `__call` itself so errors blame the user's call line
-- Ref: Q102
Err.setFuncLevel(SURFACE, getmetatable(ContextConstructor :: any).__call)

return { Context = ContextConstructor }
