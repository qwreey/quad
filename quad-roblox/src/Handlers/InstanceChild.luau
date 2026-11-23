--!strict
--[[
	InstanceChildHandler - static child Instance at a NUMBER key
	(`Frame { Frame {} }`). The handler had no pseudocode in the canon; its
	later rules (the ownership seat, refusing an Instance that already has a
	parent) are below.
	Ref: dispatch-core-plan.md (the H-134 block, fifth item), ROADMAP.md M5

	Terminal handler => registers its array position without exception:
	constant length 1, no offset source, no 5th `element` argument
	(no persistent closure ever needs the lookup).
	Ref: H-39, H-145

	process order (physical first, `setLength` after):
	  setOffsetSource(inst, k, None) -> v.Parent = inst -> setLength(inst, k, 1, inst)
	retractor (release-order contract - offsetSource first so the recompute
	setLength's tail triggers cannot reach a dying source):
	  dedup guard -> v.Parent = nil -> setEmpty(inst, k)
	  (= setOffsetSource(inst, k, None) -> setLength(inst, k, 0), one body)
	The dedup guard (`if nextValue == v then return end`) folds
	`store.child:Set(store.child:Get())` from two physical detach/attach
	rounds into one engine no-op write - same shape as SlotHandler's
	early-return. The old child is DEMOTED, not destroyed (replacing a
	`State<Slot>` unmounts, it does not destroy).
	Ref: H-134 correction (2), H-154 (dedup guard), slot-plan.md (State<Slot> replacement)

	`isClaimed` gate before the bookkeeping - same rule as the Slot element
	gate: a static child must already be quad-owned.
	Ref: 2026-09-16 claim-plan.md 14
	Ownership seat in the SAME registry the
	Slot paths use: `Bookkeeping.claimOwnerAt(v, inst, k)` before the bookkeeping,
	`releaseOwner(v, inst)` in the retractor. A child already held elsewhere (another
	static seat, a Slot, `q.Elem "Frame" { c, c }`) is refused instead of silently re-parented,
	and `q.dispose(c)` refuses it while it sits here. `claimOwnerAt` returning false means
	exactly this seat already holds it - only reachable through the dedup path,
	which returns before releasing, so the physical attach is skipped too.
	Ref: 2026-09-17 round10 Q48 (a), H-154

	`isInst` is an injected predicate (whitelisted) - quad-roblox's real one is
	`typeof == "Instance"`, and specs in the mock environment swap that predicate
	(which is exactly why it is injected).
	Ref: H-40
]]

local QuadTypes = require("../../luau_packages/quad_types")

local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

-- debug-only checks (kept out of the logic below)
-- The static seat's twin of Slot's cycle guard -`src:Set(host)`
-- would make `host.Parent == host`. Walk the ancestor chain: O(1) on the element-constructor path (Parent is
-- nil at creation), O(D) on a State swap with `inst` at depth D (+17us at D=256, measured).
-- The walk runs only with `q.debug` on, like the other cycle guards.
-- With it off the engine's own "circular reference" raise at `v.Parent = inst`
-- stops the cycle, AFTER the seat / offset commit - bookkeeping integrity after a throw is not
-- promised (architecture.md, exception-safety contract). errorBefore blames the user's line.
-- Ref: architecture.md (debug layer), round11 H-545 (explorer A'), H-500, round11 L' 5, 2026-10-01, round3 Q18 (c)
local function checkNotOwnAncestor(Err: any, inst: any, v: any)
	local ancestor = inst
	while ancestor ~= nil do
		if ancestor == v then
			Err.errorBefore(
				"Quad0220 Dispatch: cannot place an Instance inside itself or one of its own descendants (that would be a cycle)",
				SURFACE
			)
		end
		ancestor = ancestor.Parent
	end
end

local function install(quad: any)
	local dispatch = quad.Dispatch
	local None = quad.None
	local Err = quad.errorNamespace

	dispatch.addHandler({
		name = "InstanceChild",
		-- only number keys can match (isHandlable checks it too)
		-- Ref: H-484
		keyType = "number",
		isHandlable = function(_inst: any, k: any, v: any): boolean
			-- positive integer only: `drive` already rejects
			-- other keys, but the public `Dispatch.process(inst, 0, v, 1)` does not - the seat
			-- (`claimOwnerAt`) would commit before `checkPosition` throws and stay for good.
			-- `isInst` is read late: the predicate is an injected, replaceable surface.
			-- Ref: checkpoint code-review (H-52 family), H-174
			return type(k) == "number" and k >= 1 and k % 1 == 0 and quad.Backend.isInst(v)
		end,
		priority = dispatch.HANDLER_PRIORITY_NORMAL,
		process = function(inst: any, k: any, v: any, _index: number): (any?, boolean) -> ()
			-- A child quad does not own
			-- (never claimed: `Instance.new`, another library's tree) is rejected before any
			-- bookkeeping - otherwise its death outside quad leaves a length-1 entry pointing at a
			-- corpse. Ownership starts explicitly: `Claim` or `q.Elem`. errorBefore so the
			-- blame lands on the user's `q.Elem "<Class>" { ... }` line (dispatch depth).
			-- Subject `Dispatch:` for 0219/0220, as `Quad0076` -
			-- the handler name is not a user surface and the entry (`q.Elem "<Class>" {...}`, `drive`, `Claim`, a seat
			-- State) is unknown here; the blame line says where the user entered.
			-- Ref: 2026-09-16 question.md 2 (symmetric with the Slot gate), H-330, 2026-09-28 round13 Q90 1), round8 O-1
			if not quad.Backend.isClaimed(v) then
				Err.errorBefore(
					"Quad0219 Dispatch: this Instance is not claimed by quad - build it with q.Elem or take it over with Claim first (an Instance made by another quad module instance also counts as not claimed here, and so does a destroyed one - a destroyed Instance cannot be reused)", -- error-code: shared
					SURFACE
				)
			end
			if quad.debug then
				checkNotOwnAncestor(Err, inst, v) -- cycle guard (debug-only, see above)
			end
			-- one seat per value - raises if held elsewhere
			-- Ref: Q48 (a)
			if quad.Bookkeeping.claimOwnerAt(v, inst, k) then
				quad.Bookkeeping.setOffsetSource(inst, k, None)
				-- physical first - so the recompute in setLength's tail runs after the attach
				-- Ref: H-134 correction (2)
				v.Parent = inst
				quad.Bookkeeping.setLength(inst, k, 1, inst)
			end
			return function(nextValue: any?, _retracting: boolean)
				if nextValue == v then
					-- same-value re-emit dedup - folds the physical detach/attach and one recompute
					-- Ref: H-154
					return
				end
				v.Parent = nil -- demote (not destroy)
				quad.Bookkeeping.setEmpty(inst, k)
				-- seat freed last (SlotHandler order)
				-- Ref: Q48 (a)
				quad.Bookkeeping.releaseOwner(v, inst)
			end
		end,
	} :: QuadTypes.Handler)
end

return install
