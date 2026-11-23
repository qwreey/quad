--!strict
--[[
	Slot/Elements.luau - per-element helpers: destroyElement (the one "this
	element dies" body), wrapElement (the element-type whitelist gate +
	State->wrapper-Slot), unwrapElement, and the collectLeaves/leavesOf flatteners.

	Installed by `Slot/init.luau` with `(S, module)` (see its header for the split
	and the `S` protocol).
]]

local Types = require("./types")
-- Cross-instance door for Slot/State elements
-- Ref: H-537 round10
local ModuleIdentity = require("../ModuleIdentity")

return function(S: Types.SlotInternal, module: any)
	-- One body for "this element dies": a nested Slot goes through destroySlotTree (recursion),
	-- anything else through the backend's dispose - one body instead of hand copies in
	-- destroySlotTree loops, releaseElement and detach cleanup, which drifted one at a time.
	-- Ref: H-393 H-451 Q14 round3
	local function destroyElement(element: any)
		if S.isSlot(element) then
			S.destroySlotTree(element)
		else
			module.Backend.nativeDispose(element)
		end
	end

	-- wrap: element-type whitelist gate + State->wrapper-Slot. raw* only
	-- ever see already-wrapped physical elements. `raise` is the error depth
	-- the CALLER picks: `prepareElements` (direct
	-- public CRUD / `Slot{}`) passes `errorBeforeNearest` so a CRUD call made
	-- inside a reactive callback blames its own line, not the `:Set` that ran
	-- the callback; `settle` (reconcile depth) passes `errorBefore`.
	-- Ref: H-40 H-375
	-- The raw-value gate (wrapElement's raw arm). A State element's CURRENT value is gated by the
	-- same body when the wrapper Slot settles it - at mount or when the value changes (lazy model,
	-- the same timing as `:List`/`:Single` items; the pre-pass does not `:Get()` a State element).
	-- Ref: 2026-09-16 2026-10-06 Q170 round14
	local function checkRawElement(v: any, raise: (string, any) -> ())
		if v == nil or v == S.None then
			raise("Quad0239 Slot: nil/None cannot be an element - only actually mountable values", S.SURFACE)
		end
		-- The handler-layer brand lookups (six) only when the backend does not take the value - an
		-- Instance is never one of them, so the result and the message are the same and a plain
		-- Instance skips them (`Slot{200}` - 17%, measured)
		-- Ref: 2026-10-06 Q169 round14
		if not module.Backend.isInst(v) then
			if
				module.isRef(v)
				or module.isPreRef(v)
				or module.isPostRef(v)
				or module.isObserver(v)
				or module.isEffect(v)
				or module.isModifier(v)
			then
				raise(
					"Quad0238 Slot: handler-layer values (Ref/PreRef/PostRef/Observer/Effect/Modifier) cannot be elements",
					S.SURFACE
				)
			end
			raise("Quad0240 Slot: this backend cannot mount this value", S.SURFACE)
		end
		-- A foreign element (made outside quad, never claimed) is rejected here rather than silently
		-- accepted: Add only does elementOwner bookkeeping, so an unclaimed element would have no
		-- death tracking and any leaf binding on it would die later at bindLifetime. No
		-- auto-claiming on Add (too magic) - the user takes ownership first with `Claim` (or builds
		-- it with `q.Elem`).
		-- Ref: 2026-09-16 H-290 question.md 2
		if not module.Backend.isClaimed(v) then
			raise(
				"Quad0219 Slot: this element is not claimed by quad - build it with q.Elem or take it over with Claim first (an Instance made by another quad module instance also counts as not claimed here, and so does a destroyed one - a destroyed Instance cannot be reused)", -- error-code: shared
				S.SURFACE
			)
		end
	end

	local function wrapElement(v: any, raise: (string, any) -> ()): any
		-- The cross-instance door for Slot/State elements lives HERE so all
		-- three arrivals (CRUD pre-pass, :List reconcile, wrapper Single) pass it once
		-- Ref: H-537 round10
		if S.isSlot(v) or S.isState(v) then
			ModuleIdentity.assertOwnAtCall(module, v, "Slot")
		end
		if S.isSlot(v) then
			-- A destroyed Slot must fail HERE (pre-pass), not
			-- inside attachSlot after the array/ownership mutation - otherwise
			-- Splice's batch gate is left On by the raise.
			-- Ref: H6-19 round15
			if v._destroyed then
				raise("Quad0140 Slot: destroyed Slot cannot be an element", S.SURFACE) -- error-code: shared
			end
			return v
		end
		if not S.isState(v) then
			checkRawElement(v, raise)
			return v
		end
		-- A State whose value chain loops (`st:Set(st)`, `a`->`b`->`a`) wraps itself forever at mount. The
		-- `Quad0070` walk (debug layer) is NOT run here: it reads the chain with `:Get()`, and this line is
		-- also the CRUD pre-pass, where a State element's value is not read yet (lazy, and debug mode must
		-- not make it eager). The wrapper's identity `:Single` checks it when it mounts or the value
		-- changes - the time the value is read anyway (`Slot/List.luau` `checkItemChains`, outermost blame).
		-- Ref: Q113 Q170 Q173 round13 round14
		local sub = S.Slot()
		sub:Single(v, nil, { OwnsElements = false })
		sub._wrapped = v
		return sub
	end

	local function unwrapElement(el: any): any
		if el == nil then
			return nil
		end
		if S.isSlot(el) then
			return el._wrapped or el
		end
		return el
	end

	-- collectLeaves(slot, out?) - flatten the physical leaves a nested Slot
	-- occupies, in order. The native* layer requires "the elements
	-- that leave/move are passed as an array"; a nested-Slot element has no
	-- such array of its own, so reposition/extract paths build it here.
	-- Ref: H-29
	local function collectLeaves(slot: any, out: { any }?): { any }
		local acc: { any } = out or {}
		for _, element in ipairs(slot._elements) do
			if S.isSlot(element) then
				collectLeaves(element, acc)
			else
				table.insert(acc, element)
			end
		end
		return acc
	end

	-- leavesOf(element): the array a native* op receives for ONE _elements
	-- entry - the element itself, or its flattened leaves if it is a Slot.
	local function leavesOf(element: any): { any }
		return if S.isSlot(element) then collectLeaves(element) else { element }
	end

	S.destroyElement = destroyElement
	S.wrapElement = wrapElement
	S.unwrapElement = unwrapElement
	S.collectLeaves = collectLeaves
	S.leavesOf = leavesOf
end
