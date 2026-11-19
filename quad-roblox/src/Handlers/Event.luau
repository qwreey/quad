--!strict
--[[
	EventHandler - the string-key terminal handler for engine signals
	(`Frame { MouseButton1Click = fn }`). Backend-owned: Reflection and the
	signal itself are the logic. Plain string key + reflection, no `On.X`
	dot-access.
	Ref: architecture.md (package boundary), dispatch-core-plan.md (base-owned handlers and engine ops), event-plan.md, bind-system-plan.md (instance creation / event naming)

	Match rule: string key and the key is an event of `inst.ClassName` per
	`ReflectionService:GetEventsOfClass` (descriptor array with `.Name`,
	inherited included - Studio-measured; events are NOT in
	`GetPropertiesOfClass`, so this set and PropertyHandler's are disjoint;
	this handler sits one band step below Property -`NORMAL - 1`). The match
	is KEY-based on purpose: it must also fire for `v == nil` (events can be
	store-bound - `= None` reaches here as `nil` through NoneHandler's
	recursion; NilHandler is number-key only, so no overlap).
	Ref: 2026-09-03 (Studio measurement), 2026-09-17 round10 Q58 (나), event-plan.md (store-bound events)

	process:
	  v == nil  -> no Connect, `Void` retractor (the previous binding's own
	              retractor already disconnected - descending-diff order).
	  otherwise -> `inst[k]:Connect(v)` - the user's function goes to the
	              engine AS-IS (no self/Instance wrapper), and
	              the retractor closes over the Connection and disconnects it
	              (no per-instance store).
	Ref: event-plan.md 1, dispatch-core-plan.md (handler-internal state)
	No same-value dedup (that dedup is about physical detach/attach, which
	emits engine events; `Connect` is not idempotent, so a one-sided retractor
	skip would double-connect). Re-emitting the same function costs one
	Disconnect+Connect - the churn caveat event-plan documents as accepted.
	Ref: H-154
	Value-type guard: "a non-function reaches `Connect` and the engine raises"
	is FALSE on the current engine -`signal:Connect(5)` returns an
	RBXScriptConnection and only prints "Attempt to connect failed: Passed
	value is not a function" to the output (pcall sees no error), blaming
	`Handlers/Event.luau`. So `process` gates it: outermost (dispatch depth).
	The surface types (`Props<C>`) still pin the callback signature
	statically; this is the runtime seam for `:: any` and State-carried values
	(StateHandler unwraps before we see them).
	Ref: 2026-09-08 H-507 (Studio measurement)

	`game` is read lazily inside the cache-miss path so the CLI spec can
	substitute a Reflection shim via `getfenv` (Property.luau seam).
]]

local QuadTypes = require("../../luau_packages/quad_types")
local Reflection = require("../Reflection")

local function install(quad: any)
	local dispatch = quad.Dispatch
	local Void = quad.Void
	local Err = quad.errorNamespace
	local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

	-- className -> { [eventName]: true } (inherited included - one Reflection
	-- call per class, cached for the module's lifetime; `Reflection.luau`
	-- memoizer). `game` is read HERE (the getfenv shim seam, header).
	-- Ref: post-implementation review Q3 4)
	local isEventOf = Reflection.memberSet(function(className: string): { any }
		return game:GetService("ReflectionService"):GetEventsOfClass(className)
	end)

	dispatch.addHandler({
		name = "Event",
		-- only string keys can match (isHandlable checks it too)
		-- Ref: H-484
		keyType = "string",
		isHandlable = function(inst: any, k: any, _v: any): boolean
			-- v deliberately not inspected - nil must match too (header)
			return type(k) == "string" and isEventOf(inst.ClassName, k)
		end,
		-- One band step below Property - the two predicates are disjoint (reflection: a member
		-- is a property OR an event) so the order never matters, but equal priorities are an
		-- undefined order (`table.sort` is unstable) and print a `q.debug` tie line; a band
		-- offset is the documented way to say "no tie".
		-- Ref: 2026-09-17 round10 Q58 (나)
		priority = dispatch.HANDLER_PRIORITY_NORMAL - 1,
		process = function(inst: any, k: any, v: any, _index: number): (any?, boolean) -> ()
			if v == nil then
				return Void -- `None`/`nil`: disconnect-only (event-plan) - nothing to connect
			end
			if type(v) ~= "function" then
				-- the engine only prints a warning for a non-function (header)
				-- Ref: H-507
				Err.errorBefore(`Quad0218 Event: handler for "{k}" must be a function (got {typeof(v)})`, SURFACE)
			end
			local connection = inst[k]:Connect(v)
			return function(_nextValue: any?, _retracting: boolean)
				connection:Disconnect()
			end
		end,
	} :: QuadTypes.Handler)
end

return install
