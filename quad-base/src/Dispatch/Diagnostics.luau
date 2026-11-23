--!strict
--[[
	Dispatch diagnostics - the match-failure message builders, cold path only (they run while building an
	error or under `q.debug`). Split out of `Dispatch/init.luau`'s `Init` closure because they read nothing of
	the dispatch state: only the module's registered brand predicates (`module.BrandPredicates`) and the
	`DispatchHint` capability brand. `install(module)` returns the three functions for that module instance.
	Ref: H-902
]]

local Brand = require("../Brand")

local DispatchHintBrand = Brand.DispatchHintBrand -- the brand object itself, not the public `q.Protocols` table

local function install(module: any)
	-- Diagnostics only (cold path): every registered `is<Brand>` field of the module, base and provider
	-- alike, each `pcall`ed - a buggy predicate must not turn a match-failure diagnostic into its own raise.
	-- A module-level `is*` helper that is NOT a brand predicate (`q.isEmpty`, a plugin's `isMobile`
	-- ignoring its argument) can answer `true` for a plain props table and would make the gate kill
	-- EVERY `D.<Class>{}`, and probing (`{}`/`0` must be false) still lets `isNonEmptyList`-style
	-- helpers through. So a brand predicate is one
	-- REGISTERED in the module instance's `BrandPredicates` (a provider registers its own at install -
	-- quad-roblox `RobloxFactory.luau`; base ones at `init.luau` / `Slot/init.luau`); every
	-- other `is*` field is ignored, no probing. Returns every brand the value carries, sorted by name.
	-- Ref: 2026-09-28 2026-10-01 H-470 H-563 H-698 Q106 round11 round13
	local BrandPredicates = module.BrandPredicates
	local function brandNamesOf(v: any): { string }
		local names = {} :: { string }
		for name, predicate in module do
			if
				type(name) == "string"
				and string.sub(name, 1, 2) == "is"
				and type(predicate) == "function"
				and BrandPredicates:Is(predicate)
			then
				local ok, hit = pcall(predicate, v)
				if ok and hit == true then
					table.insert(names, string.sub(name, 3)) -- "isTween" -> "Tween"
				end
			end
		end
		table.sort(names)
		return names
	end
	-- The same names as one message fragment (`"PreRef, Ref"`), nil when the value carries no registered brand.
	local function brandNameOf(v: any): string?
		local names = brandNamesOf(v)
		return if #names > 0 then table.concat(names, ", ") else nil
	end

	-- Subject `Dispatch:` (namespace, no function): both raises are OUTERMOST
	-- and reach the user through any entry (`q.Elem "Frame" {...}`, `Dispatch.drive`, a direct
	-- `Dispatch.process`, a delegating handler), so naming one function (`drive:` or
	-- `process:`) would be wrong for the others. The blame line already says
	-- where the user entered.
	-- Ref: H-494 K-3 O-1 round8
	-- The cause sentence: a value that belongs to the
	-- `q.Protocols.DispatchHint` capability brand is asked once (`v:__dispatchHint(k)` - each brand says
	-- what it is for: Store / Context / Provider / Blocker / AttrKey in quad-base, Tween in quad-roblox);
	-- nil -> the generic tail. Not wrapped (a throwing hook is undefined, like the Bindable hooks); runs only
	-- while building this error (zero cost on the normal path). Per-type wording lives in those
	-- brands - Dispatch names no core object.
	-- Ref: 2026-10-06 H-278 Q161 Q182 round14
	local function noMatchMessage(k: any, v: any): string
		local names = brandNamesOf(v)
		local brand = if #names > 0 then table.concat(names, ", ") else nil
		local hint: any = nil
		-- The brand object itself (`Brand.luau`), not the public `q.Protocols` table
		-- Ref: round14 code-review 3
		if DispatchHintBrand:Is(v) then
			hint = v:__dispatchHint(k)
		end
		-- The generic tail. A hit on ANY registered predicate means the brand's
		-- owner is installed (base always; a provider registers at install), so "provider not initialized"
		-- can only fit a value that carries no registered brand. At a string key an unbranded value misses
		-- for two reasons we cannot tell apart here without asking the handler list - name both, neutral
		-- wording (base knows no engine terms). A provider IS installed in the common case, so a
		-- provider-only hint would point the wrong way for `size` / `AbsoluteSize`.
		-- Ref: 2026-09-28 2026-10-01 H-567 H-613 Q90 10) round11 round13
		-- stylua 2.5.2 merges comment lines inside an if-expression on a second pass, which comments out code
		-- stylua: ignore start
		local tail = if hint ~= nil then " - " .. hint
			elseif brand == nil and type(k) == "string"
			then " - this key may not be a field of this element (a typo, a read-only field, or one from another class), or the provider that handles it (e.g. quad-roblox) is not initialized"
			-- No handler takes a bare function at an array position, so it is almost always
			-- a constructor or component left uncalled (`{ Elem }` for `{ Elem {} }`) - the provider tail
			-- below would send the user to check their setup instead.
			-- Ref: H-916 round15
			elseif brand == nil and type(v) == "function"
			then " - a function in an array slot: a constructor or component that was not called? (a missing {} or ())"
			elseif brand == nil
			then " - check that the provider for this value (e.g. quad-roblox) is initialized"
			elseif type(k) == "string" then " - a quad value at a string key: it belongs in a numeric (array) slot"
			else " - this quad value has no handler at an array position"
		return `Quad0076 Dispatch: no handler matched key {tostring(k)} (value: {typeof(v)}{if brand then `, brand: {brand}` else ""})` .. tail
			-- A nil here often started life as the None sentinel (NoneHandler
			-- recursion erases the provenance) - say so, or the user is told they
			-- passed the one value None exists to be distinguishable from
			-- Ref: H-257
			.. (if v == nil then " (a nil at this depth may be an unwrapped None or a reactive nil - the key's own handler must accept nil)" else "")
		-- stylua: ignore end
	end

	return {
		brandNamesOf = brandNamesOf,
		brandNameOf = brandNameOf,
		noMatchMessage = noMatchMessage,
	}
end

return install
