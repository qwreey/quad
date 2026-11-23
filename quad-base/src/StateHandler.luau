--!strict
--[[
	StateHandler - the recursive re-execution handler for State and Source
	values.

	Store binding is not a special case: this is an ordinary handler under the
	same `isHandlable`/`priority`/`process` contract whose process subscribes
	(`state:Observer(fn)` reuse - no store-bind-only primitive) and, on every
	emission, hands the real value down with `Dispatch.process(inst, k, realv,
	index + 1)` - NO preceding retractFrom (descending diff decides what to
	retract). A realv that is itself a State/Source lands on this
	same handler at `index + 1` - a separate slot, so no identity collision
	(`State<State<T>>`); a non-reactive realv fails `isHandlable` and falls to
	the next-priority handler - no infinite recursion. `Observer` fires once at
	registration, so first apply and re-runs share one code path.

	Lifetime: the observer is born inside `process` and bound with
	`bindLifetime(inst, observer)` - inst-scoped plumbing, never `:Subscribe()`
	(the global path). Liveness needs no handler code: `_receive` gates each
	fire with `canExecute(observer)`, whose verdict comes from the gcconn
	reference `bindLifetime` copied onto the observer, so the handler does not
	reimplement `canExecute` or liveness. The retractor does exactly
	one thing -`unbindLifetime(observer)`: the observer is an upvalue (no
	Relate lookup), delegated cleanup below is `retractFrom`'s job, and the
	`retracting` flag can be ignored here (own-resource release only; this
	handler never receives nil as a value).

	A top-level module, registered per module instance by `State.luau`'s
	`Init`: the State value's handler lives with the State definition (the
	Effect/Observer shape: pull `InitDispatch` via `RunInit`, then `register`),
	so Dispatch never has to know the core objects.
	Priority HIGH - the skeleton band (not every base-owned handler sits there,
	but StateHandler must outmatch property setters); predicates in
	the band are disjoint, so the tie carries no ordering dependence.
	Lifetime fields are read off `module` at call time - the backend
	overwrites them after `New()`.
	Ref: 2026-10-02 H-174 H-278 Q175 round13 Q3 round14 dispatch-core-plan.md m4-implementation-round13-brief 1
]]

local Brand = require("./Brand")
local QuadTypes = require("../luau_packages/quad_types")
local ModuleIdentity = require("./ModuleIdentity")
local Err = require("./ErrorNamespace")
-- Level for the circular-chain raise below.
-- Ref: H-573 round11
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

-- `isState` composes `isSource` (Source structurally satisfies State,
-- `Brand.luau`) - exactly the "v is a State or Source" case this handler takes.
local isState = Brand.isState

local StateHandler = {}

-- A State whose value chain loops back on itself (`a:Set(b); b:Set(a)`, or `s:Set(s)`) would recurse
-- through `index + 1` (here) or wrap itself forever (the Slot element path) until a stack overflow in
-- Brand/Relate - walk the chain once with a visited set. The one Quad0070 literal (one id, one raise site),
-- shared by the StateHandler observer below and the Slot element path (`Slot/Elements.luau` wrapElement,
-- `Slot/List.luau`'s identity reconcile). `first` is the value to walk from; `seed` (optional) is a State
-- already on the chain (StateHandler's own); `raise` is the caller's depth. Subject `State:` everywhere.
-- This is the debug layer: every caller runs it only under `q.debug` - the first `isState` included - as
-- one line `if module.debug then ... end`. With debug off a circular chain ends in a stack overflow
-- (undefined, no raise).
-- Ref: 2026-10-06 H-573 Q90 Q113 Q173 round11 round13 round14 architecture.md debug layer
function StateHandler.assertAcyclicChain(first: any, seed: any?, raise: (string, any) -> ())
	if not isState(first) then
		return
	end
	local visited = {}
	if seed ~= nil then
		visited[seed] = true
	end
	local cur = first
	while isState(cur) do
		if visited[cur] then
			raise(
				"Quad0070 State: the value chain is circular (a State that eventually holds itself) - a State may hold another State, but not a cycle",
				SURFACE
			)
		end
		visited[cur] = true
		cur = cur:Get()
	end
end

-- Called by `State.luau`'s Init once per module instance, after it has pulled
-- InitDispatch (the factory pattern). addHandler tags the received
-- functions into the shared error namespace itself.
-- Typed against the shared contract.
-- Ref: H-174 H-259
function StateHandler.register(dispatch: QuadTypes.Dispatch, module: any)
	dispatch.addHandler({
		name = "StateHandler",
		isHandlable = function(_inst: any, _k: any, v: any): boolean
			-- k is anything (array position or hash key) - only v matters
			return isState(v)
		end,
		priority = dispatch.HANDLER_PRIORITY_HIGH,
		process = function(inst: any, k: any, state: any, index: number): (any?, boolean) -> ()
			-- Fires once right here (registration fire) - the initial mount IS
			-- the first re-run. The (B)-branch occupancy marker is already in
			-- place, so the recursion below finds a hole-free chain list.
			ModuleIdentity.assertOwnAtDispatch(module, state, "State") -- before the registration fire subscribes here
			local observer = state:Observer(function()
				local realv = state:Get()
				if module.debug then
					StateHandler.assertAcyclicChain(realv, state, Err.errorBefore)
				end -- error-code: via assertAcyclicChain
				dispatch.process(inst, k, realv, index + 1)
			end) -- NOT `_internal`: user callbacks and engine signals run under this fn, so a write back to
			-- `state` from there is reported by the Observer debug check
			-- Ref: 2026-10-06 Q174 round14
			module.Backend.bindLifetime(inst, observer)
			return function(_nextValue: any?, _retracting: boolean)
				-- Own resource only - the descending diff (or retractFrom)
				-- handles everything delegated below this slot.
				module.Backend.unbindLifetime(observer)
			end
		end,
	})
end

return StateHandler
