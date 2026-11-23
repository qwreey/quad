--!strict
--[[
	OnChange - the `GetPropertyChangedSignal` binding as an ARRAY-PART VALUE:
	`q.OnChange "Frame" "Text" (fn)` (3.4.0 class-first stages in `Surface/Runtime.luau`; 3.3 wrote
	`q.OnChange("Text", fn)`) returns a descriptor the children array
	carries, like `Tag(...)` and the lifecycle hooks (not the hash-key form
	`[OnChange "x"] = fn`). quad-roblox-owned because the signal lookup itself
	is the logic.
	Ref: 2026-09-03 onchange-plan.md (decision section), archive/onchange-hash-key-reversed.md, architecture.md (package boundary)

	  Frame {
	      Text = "a",
	      q.OnChange "TextLabel" "Text" (function(v: string) ... end),
	      q.OnChange "TextLabel" "Text" (function(v) ... end),   -- same name twice is fine
	      State<descriptor>,                        -- reactive via StateHandler
	  }

	Descriptor = frozen `{ Name, Callback }`, branded in a module-local
	weak-key set (Brand.luau's shape - quad-roblox never requires quad-base).
	No cache, no equality contract: every call is a fresh value, so the same
	name in two array slots binds twice instead of the hash-key form's silent
	last-wins.
	Ref: round14 Q3 (a)

	Handler ("OnChange", `NORMAL - 1` - one step below InstanceChild): number key and descriptor value
	(key guard). Terminal => registers its array position as None/0 like
	TagFallbackHandler - no physical element. process connects
	`inst:GetPropertyChangedSignal(name):Connect(function() fn(inst[name]) end)`
	and the retractor closes over the Connection and disconnects it. The
	array part is driven BEFORE the hash part, so the binding is live when the
	same props' property writes land - the initial-value firing contract
	(onchange-plan; under Deferred signals that is one delivery per write,
	reading the value at delivery time).
	Ref: round10 Q58 (나), H-52 (key guard), H-39 (array position), F-4-1 (array part first)

	No `v == nil` case here (a `None`/`nil` array element goes to
	NoneHandler/NilHandler, never to this handler), no same-value dedup
	(`Connect` is not idempotent - Handlers/Event.luau reasoning), no
	property-membership check (an unknown name raises the engine's own error
	inside process - the surface type catches it statically first).
	Ref: H-27 (moot in this shape)

	Typing lives in `Surface/init.luau`: the curried `q.OnChange "Class" "Name" (fn)` takes the name from
	the class's READ surface and types the callback parameter from it -`RobloxExtension.OnChange` carries
	that type over the untyped runtime (`Surface/Runtime.luau` -> `makeOnChange` here).
	Ref: 2026-09-07 Q19 (READ surface), 3.4.0 (replaced the generated `OnChangeFn`)
]]

local QuadTypes = require("../../luau_packages/quad_types")
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

-- the RUNTIME shape: frozen `{ Name, Callback }` (the checked curried factory is in quad_roblox_types `Surface/init.luau`)
export type OnChangeDescriptor = { read Name: string, read Callback: (any) -> () }

-- The factories below take `ctx` (`{ errNS, isSource, isState }` of the calling quad-base copy) from the curried stages in
-- `Surface/Runtime.luau`, which are built once per copy: brand predicates and the blame namespace differ between copies.

local descriptors = setmetatable({} :: { [any]: true }, { __mode = "k" })

local function isOnChange(x: any): boolean
	return descriptors[x] == true
end

-- untagged bodies: the 3.4.0 curried stages (`Surface/Runtime.luau` - tagged) call these; a tagged stage calling a
-- tagged factory would blame the stage's line, not the user's
local function makeOnChange(name: string, fn: (any) -> (), ctx: any): OnChangeDescriptor
	if type(name) ~= "string" or name == "" then
		-- without this, "" reaches `GetPropertyChangedSignal` at dispatch depth
		-- Ref: round3 H-440 (external review G-10, pairs with H-417)
		ctx.errNS.errorBeforeNearest("Quad0221 OnChange: property name must be a non-empty string", SURFACE)
	end
	if type(fn) ~= "function" then
		ctx.errNS.errorBeforeNearest(
			`Quad0222 OnChange: callback for "{name}" must be a function (got {typeof(fn)})`,
			SURFACE
		)
	end
	local d = table.freeze({ Name = name, Callback = fn })
	descriptors[d] = true
	return (d :: any) :: OnChangeDescriptor
end

-- `Out(name, src)`: the write-back sugar. A pure
-- factory over `OnChange` - no brand, no handler, nothing here changes. The downward direction stays the
-- ordinary property key (`Text = src`); this is the explicit "out" placed next to it:
--     TextBox { Text = textSrc, Out("Text", textSrc) }
-- `src` must be WRITABLE (a Source - a `:Compute` State has no `__quadSource` brand, so the `SourceMarker` type
-- rejects it first). Same-value skip is not loop protection (the engine does not fire the changed signal
-- on a same-value re-assignment) but ECHO protection: the array
-- part connects before the hash part writes, so the initial `Text = src` write reaches this callback with
-- the value `src` already holds, and `Source:Set` emits even for an equal value - every subscriber
-- of `src` would re-run once per bind. Hence `Source:SetIfChanged` (no write, no emit when `==`).
-- Ref: 2026-09-21 archive/surveys/2026-09-21-upward-flow-plan.md 8, audit/studio/studio-docs-2026-09-10.md A (engine skip), H-68
local function makeOut(name: string, src: any, ctx: any): OnChangeDescriptor
	if type(name) ~= "string" or name == "" then
		ctx.errNS.errorBeforeNearest("Quad0223 Out: property name must be a non-empty string", SURFACE)
	end
	if not ctx.isSource(src) then
		local got = if ctx.isState(src) then "a read-only State (a :Compute result?)" else typeof(src)
		ctx.errNS.errorBeforeNearest(`Quad0224 Out: "{name}" needs a Source to write back into (got {got})`, SURFACE)
	end
	return makeOnChange(name, function(v: any)
		src:SetIfChanged(v) -- the echo skip above (the opt-in comparing write, same `==`)
	end)
end

-- The ONE function the engine's changed signal reaches quad
-- through: it calls the `OnChange` callback (an `Out` callback is one). A write back from there is the engine
-- round trip `docs/reference/core/05` defines as normal (`Text = src` + `Out("Text", src)`; under Immediate
-- signals - and the mock - it runs synchronously inside the property's dispatch), so `install` registers this
-- function as a defined re-entry frame for quad-base's debug feedback check (`Observer.luau` `fedBackDirectly`;
-- read only under `q.debug`). Held in a table field and always called through it: `-O2`
-- inlines a small local function at its direct call sites, and the frame the check looks for would be gone.
-- The field call costs one call level even with debug off - kept on purpose: the
-- frame must be the same path always, or `q.debug` turned on after the connection is made would not find it.
-- Ref: 2026-10-06 round14 Q174 follow-up 2 (1) (3), round14 check pass code-review 6
local Frames = {}
function Frames.fireOnChange(callback: (any) -> (), inst: any, name: string)
	callback(inst[name])
end

local function install(quad: any)
	local dispatch = quad.Dispatch
	quad._reentryFrames[Frames.fireOnChange] = true

	dispatch.addHandler({
		name = "OnChange",
		-- only number keys can match (isHandlable checks it too)
		-- Ref: H-484
		keyType = "number",
		isHandlable = function(_inst: any, k: any, v: any): boolean
			return type(k) == "number" and isOnChange(v)
		end,
		-- One band step below InstanceChild - disjoint
		-- predicates (Instance value vs OnChange marker), offset only to give each its own slot
		-- instead of an undefined-order tie (and the `q.debug` tie line it would print).
		-- Ref: 2026-09-17 round10 Q58 (나)
		priority = dispatch.HANDLER_PRIORITY_NORMAL - 1,
		process = function(inst: any, k: any, v: any, _index: number): (any?, boolean) -> ()
			-- terminal - no physical element, so the pair is None/0
			-- Ref: H-39
			quad.Bookkeeping.setEmpty(inst, k, inst)

			local name = v.Name
			local callback = v.Callback :: (any) -> ()
			local connection = inst:GetPropertyChangedSignal(name):Connect(function()
				Frames.fireOnChange(callback, inst, name)
			end)
			return function(_nextValue: any?, _retracting: boolean)
				connection:Disconnect() -- bookkeeping stays None/0 (Tag idiom)
			end
		end,
	} :: QuadTypes.Handler)
end

return {
	makeOnChange = makeOnChange, -- untagged - the tagged stages are `Surface/Runtime.luau`'s `q.OnChange "C" "Name" (fn)`
	makeOut = makeOut,
	isOnChange = isOnChange,
	install = install,
}
