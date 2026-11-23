--!strict
--[[
	Slot.Init(module) - the top-level Slot value type. A mutable child array
	whose bound children track its CRUD.

	The subsystem
	factory pattern: `module.Backend.bindLifetime`/`isState`/`Dispatch.*` are
	read late off `module` (backends overwrite them after New()). elementOwner
	and the Detach/KeyGone sentinels live here (re-exported at top level like
	None), so the top-level SlotHandler and this file share one registry.

	Bookkeeping (setLength/setOffsetSource/
	getOffsetAt/_recompute/_getBlocker/getBookkeeping) is `module.Bookkeeping.*`.
	Ref: 2026-09-03 H-174 H6 slot-plan.md

	The Slot is this init plus five
	siblings, installed from here as `require("@self/X")(S, module)` in this order:
	  Owner.luau - claimOwner / claimOwnerAt / releaseOwner (the elementOwner ops)
	  Elements.luau - destroyElement / wrapElement / unwrapElement / collectLeaves / leavesOf
	  Raw.luau - the raw* mutation layer + its bookkeeping helpers (vacate etc.)
	  Tree.luau - materialize/mount/attach + teardown/unmount/destroy tree walks
	  List.luau - identityUpdateFn / _activateList / checkListInstall / :List / :Single / :Lazy
	`S` is the internal table every sibling receives - typed `Types.SlotInternal`
	(`Slot/types.luau`: internal types stay in
	quad-base, quad-types carries only the public contract): init puts the prelude
	values on it BEFORE installing anything, each sibling publishes its own functions
	back onto it (`S.name = name`), cross-file calls are late `S.name(...)` lookups -
	Luau forward declarations cannot cross files - and siblings read `S.x` directly
	everywhere (no per-file re-captures, no wrapper functions). Backend-injected
	primitives are not on `S`: every use is an inline `module.Backend.bindLifetime(...)`/
	`module.Backend.isInst(...)` read (no wrappers - a hashed field read is cheap).
	This init keeps the public Slot_mt CRUD,
	the gates (assertLive/assertManual/assertMutable/checkIndex/
	prepareElements), the `Slot(initial)` constructor, `dispose`, the module exposure
	+ `_slotInternal`, the handler registration and the setFuncLevel tagging call.
	`Handler.luau` is the top-level SlotHandler.
	Ref: 2026-09-07 H-174 Q29 round3 9
]]

local Brand = require("./Brand")
local Err = require("./ErrorNamespace")
local InitDispatch = require("./Dispatch")
local Types = require("@self/types")
local QuadTypes = require("../luau_packages/quad_types")
-- Element doors + dispose are cross-instance doors too
-- Ref: H-4 round10
local ModuleIdentity = require("./ModuleIdentity")
local sentinel = require("./Dispatch/Handler").sentinel
local debugPrint = require("./DebugPrint") -- `q.debug` diagnostics (prefix + one channel)

local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

-- Sentinels - identity is the judgement (like None); the marker field is the
-- TYPE-narrowing aid only (same shape as None's `__quadNone`). Re-exported at top level.
-- Ref: 2026-09-03 H6-16 H-300
local Detach = sentinel("Detach")
local KeyGone = sentinel("KeyGone")

-- Debug-only checks (the debug layer; kept out of the logic below).
-- A Slot inside itself or inside one of its own descendants -
-- `s:Add(s)`, `a:Add(b); b:Add(a)` - passes every other pre-pass gate (the ancestor is a root, so it
-- is "not mounted"). Walk this Slot's owner chain: the candidate must not be on it - O(depth) per
-- added Slot. Like the other cycle guards it runs only with `q.debug` on. With it off nothing stops
-- the cycle at the Add line: the next CRUD / teardown on that tree recurses until a stack overflow or
-- trips `releaseOwner`'s invariant - a program error with no integrity promise after it (the
-- exception-safety contract).
-- Ref: 2026-09-08 2026-10-01 H-500 G-1 Q18 round3 architecture.md debug layer, exception-safety contract
local function checkNotOwnAncestor(self: any, occupant: any, surface: string, elementOwner: any, OWNER: string)
	local cursor = self
	while Brand.isSlot(cursor) do
		if cursor == occupant then
			Err.errorBeforeNearest(
				"Quad0173 "
					.. surface
					.. ": cannot add a Slot to itself or to one of its own descendants (that would be a cycle)",
				SURFACE
			)
		end
		cursor = elementOwner:GetWeak(cursor, OWNER)
	end
end

-- The in-call duplicate check (`Slot{ A, A }`,
-- `Splice(i, 0, A, A)`, the same State twice) on the values AS GIVEN - no `:Get()`, so a State
-- element's lazy value is not read even here (debug mode must not make it eager). Debug
-- layer: with it off the second copy meets `claimOwner` mid-batch (`Quad0170`; the state after that
-- raise is observed, not a contract) - or, for a State given twice, the mount-time `Quad0156`.
-- Also runs the cycle walk on each raw Slot element.
-- Ref: 2026-10-06 H-500 Q170 round14
local function checkBatchDebug(
	self: any,
	surface: string,
	count: number,
	items: { any },
	elementOwner: any,
	OWNER: string
)
	local seen = {}
	for i = 1, count do
		local v = items[i]
		if v ~= nil then
			if seen[v] then
				Err.errorBeforeNearest("Quad0170 " .. surface .. ": the same element appears twice", SURFACE) -- error-code: shared
			end
			seen[v] = true
			if Brand.isSlot(v) then
				checkNotOwnAncestor(self, v, surface, elementOwner, OWNER)
			end
		end
	end
end

-- A CRUD on a Slot whose mount host is no longer claimed by quad (`q.dispose(host)`, or destroyed
-- outside quad) goes through silently and the change lands on a dead Instance - undefined (same as an
-- Instance). With `q.debug` on, every public CRUD entry asks the backend once and prints one line; the
-- call goes on unchanged. No public "host alive" query.
-- Ref: 2026-10-06 C0 Q9 round3 consumer kits debug detectors (3)
local function checkHostClaimed(self: any, isClaimed: (any) -> boolean)
	local host = self._mountedInst
	if host ~= nil and not isClaimed(host) then
		debugPrint(
			"Slot: CRUD on a Slot whose host Instance is no longer claimed by quad (destroyed - by q.dispose or outside quad - or not made by quad) - the change goes to a dead Instance (undefined); stop using this Slot, or build a new one"
		)
	end
end

local function Init(module: any)
	-- NOTE: Slot_mt is created PER module instance, NOT at file scope. Its
	-- methods are closures capturing `module`; a file-level metatable would pin
	-- the most-recent quad module globally and break the New()-instance GC
	-- contract (spec.init test 2).
	-- Ref: H6-3 H-181
	local Slot_mt = {}
	Slot_mt.__index = Slot_mt
	Slot_mt._moduleIdentity = module.moduleIdentity -- cross-instance guard token (`ModuleIdentity.luau`)
	-- `SlotMarker<T>` brand field; the check itself is `Brand.isSlot`
	-- Ref: H-300
	Slot_mt.__quadSlot = true
	-- `__tostring`: element count + mount/destroy state, read-only
	-- Ref: 2026-09-08 advisory 1
	function Slot_mt.__tostring(self: any): string
		if self._destroyed then
			return "Slot(destroyed)"
		end
		return `Slot(len={#self._elements}{if self._mounted then ", mounted" else ""})`
	end

	-- Idempotent pull, so this Init does not rely on init.luau's order
	-- Ref: H-174 H-358
	module:RunInit(InitDispatch)
	local Dispatch = module.Dispatch
	-- Slot must reach the bookkeeping
	-- subsystem directly (not through Dispatch) - and the internal `_recompute`
	-- is only there. Route all prefix-sum ops through BK (`module.Bookkeeping`,
	-- a public namespace).
	-- Ref: 2026-09-15 H6-2
	local BK = module.Bookkeeping
	local None = module.None
	local isState = module.isState
	-- NOTE: lifetime primitives + native ops + isInst are backend-injected
	-- AFTER New(), so they must be read LATE off module - capturing them as
	-- Init-time locals would freeze the base error stubs forever.
	-- Ref: H-174

	-- element(Slot | mountable value) -> ownerKey(inst | Slot). All weak - the
	-- real strong ref is slot._elements / SlotHandler's bindLifetime. Shared by
	-- top-level SlotHandler and nested rawAdd, so both see one registry.
	local elementOwner = module.Relate()
	local OWNER, OWNER_POS = "__owner", "__ownerPos"

	-- A Slot whose mount target was destroyed outside quad
	-- (`inst:Destroy()`) is dead for good - same as an Instance whose owner disposed it. No
	-- liveness bookkeeping; the two "mounted" messages just say so (UB in slot-plan).
	-- Ref: 2026-09-07 Q9 slot-plan.md side effects
	local ZOMBIE_NOTE =
		" (if its owner was destroyed outside quad - `inst:Destroy()` - the value went with it and cannot be reused after its parent is destroyed; extract it before destroying, as with an Instance)"

	-- The predicate lives in Brand.luau with its siblings
	-- Ref: H-403
	local isSlot = Brand.isSlot

	-- NOTE: `S` - the module-instance-internal table the five sibling
	-- files receive. The prelude values below are the ones that are stable for this
	-- module instance; anything that must be read LATE off `module` stays an inline
	-- `module.xxx` at its use site (Backend primitives included).
	-- Ref: 2026-09-07 H-174
	local S = {
		Slot_mt = Slot_mt,
		BK = BK,
		None = None,
		isState = isState,
		elementOwner = elementOwner,
		OWNER = OWNER,
		OWNER_POS = OWNER_POS,
		ZOMBIE_NOTE = ZOMBIE_NOTE,
		isSlot = isSlot,
		Err = Err,
		SURFACE = SURFACE,
		Detach = Detach,
		KeyGone = KeyGone,
	} :: Types.SlotInternal

	-- Published names are exactly the ones another file reads, so a dead publish or a typo'd
	-- read stands out. Two entries are published AFTER the
	-- installs below -`S.assertLive` and `S.Slot` - so siblings must read those inside a
	-- function body, never at their file top (`Slot/List.luau`-`Slot/Elements.luau` do).
	-- Ref: H-461 round3 9
	require("@self/Owner")(S, module)
	require("@self/Elements")(S, module)
	require("@self/Raw")(S, module)
	require("@self/Tree")(S, module)
	require("@self/List")(S, module)

	-- Public CRUD (guard + raw* delegation)
	local function assertLive(self: any)
		if self._destroyed then
			Err.errorBeforeNearest("Quad0140 Slot: destroyed Slot cannot be reused", SURFACE) -- error-code: shared
		end
	end
	-- `_crudUsed` is set by `markManual` at each CRUD's mutation point, not
	-- here - otherwise a CRUD call rejected by its own validation (`Add(nil)`, out-of-range `Remove`)
	-- would lock the Slot as manual, and a later `:List` would blame "CRUD was used".
	-- Ref: 2026-09-16 H-386
	local function assertManual(self: any)
		if self._listed then
			Err.errorBeforeNearest("Quad0166 Slot: manual CRUD is not allowed after :List/:Single/:Lazy", SURFACE)
		end
	end
	local function markManual(self: any)
		self._crudUsed = true
	end
	-- No CRUD on a Slot whose mount walk is on the stack - the `:List` updateFn is a pure
	-- item->element function, and an ancestor CRUD from inside it would break the walk (the
	-- exception to slot-plan's reentrancy rule). Like Compute, the purity contract stays strict,
	-- so touching an ancestor throws.
	-- A runtime attach raises the flag on the whole owner chain
	-- (`Slot/Raw.luau` raiseChain), so "an ancestor" means every Slot above the one being attached.
	-- The same flag also covers the BACKEND CALL of an
	-- operation - the physical insert of a subtree (every Slot of it, `Slot/Tree.luau` raiseTree), the
	-- insert/remove of a raw CRUD (that Slot, `Slot/Raw.luau`) and a destroy (that Slot). A backend
	-- signal delivered synchronously from inside that call (Roblox Immediate SignalBehavior: an
	-- element's `Parent` changed) would otherwise CRUD a Slot whose records are half-written - wrong
	-- Length, the wrong element vacated, an element in the records but never attached, all silent.
	-- Same rule as the mount walk, one window wider; unmount needs no
	-- flag (its logical half runs first). With deferred signals the callback runs after the
	-- operation and is never refused.
	-- Ref: 2026-09-17 2026-10-01 2026-10-12 Q52 Q74 Q185 round10 round13 round14 slot-plan.md reentrancy
	-- Ref: audit/q185-guard-window-2026-10-12
	local function assertNotMounting(self: any)
		if self._materializing then
			Err.errorBeforeNearest(
				"Quad0167 Slot: cannot mutate a Slot while it is being mounted or while one of its elements is being inserted/removed (it, or a Slot inside it, is mid-operation) - a :List/:Single updateFn, an Observer that fires during that mount, or a backend signal callback that runs synchronously inside the insert/remove (an element's parent changed) must not CRUD this Slot or an ancestor Slot; run it through slot:WhenIdle(fn) - fn runs as soon as the operation has finished (or an earlier operation on this Slot or a Slot inside it threw mid-way - then this Slot stays unusable: dispose its host Instance)",
				SURFACE
			)
		end
	end
	-- Every public CRUD entry: live AND manual AND not mid-mount, in one body
	-- Ref: Q3 6)
	local function assertMutable(self: any)
		assertLive(self)
		assertManual(self)
		assertNotMounting(self)
		if module.debug then
			checkHostClaimed(self, module.Backend.isClaimed)
		end -- debug-only, file head
	end

	S.assertLive = assertLive -- `checkListInstall` (Slot/List.luau) gates through this
	S.assertNotMounting = assertNotMounting -- and this

	-- checkIndex: fail-fast, no clamping (slot-plan CRUD table, error conditions). `allowEnd`
	-- admits n+1 (an insertion position - Add/Splice); otherwise 1..n.
	local function checkIndex(self: any, index: any, surface: string, allowEnd: boolean?)
		local n = #self._elements
		local limit = if allowEnd then n + 1 else n
		if type(index) ~= "number" or index < 1 or index > limit or index % 1 ~= 0 then
			-- Two faults, two messages (a fractional index is not "out of range")
			Err.errorBeforeNearest( -- error-code: inline if
				if type(index) ~= "number"
						or index % 1 ~= 0
						or index < 1
					then `Quad0168 {surface}: index must be a positive integer (got {tostring(index)})`
					else `Quad0236 {surface}: index out of range (got {index}, limit {limit})`,
				SURFACE
			)
		end
	end

	-- prepareElements: the PRE-PASS for CRUD that takes new elements - the
	-- `wrapElement` type gate (nil/None/handler-layer/isInst/isClaimed, destroyed or foreign Slot,
	-- State -> wrapper Slot), BEFORE any raw* mutates. The wrapped results are what raw* receives
	-- (never wrapped twice).
	-- That is ALL it does on the normal path: no scan of this Slot's existing elements (O(length)
	-- per Add, O(N^2) for N Adds), no `:Get()` of a State element at the CRUD line (it would run a
	-- lazy Compute early), no in-call duplicate table. A State element is checked like
	-- `:List`/`:Single` items - when the Slot mounts or the value changes (lazy model). A raw element
	-- already held is caught by `rawAdd`/`rawReplace`'s `claimOwner` (it claims even before mount), so
	-- `Add(A); Add(A)` and `Slot{ A, A }` raise at the same place with the same message. No `:Get()`
	-- in debug either - the debug layer adds only the in-call duplicate check on the values
	-- as given (`checkBatchDebug`, file head) and the cycle walk on raw Slots.
	-- Ref: 2026-09-16 2026-10-06 H-30 H-31 H-500 H-517 H6-24 Q170 round14
	local function prepareElements(self: any, surface: string, count: number, items: { any }): { any }
		local prepared = table.create(count)
		for i = 1, count do
			prepared[i] = S.wrapElement(items[i], Err.errorBeforeNearest) -- type gate; direct surface -> nearest
		end
		if module.debug then
			-- Quad0170 and the cycle walk (debug-only, file head)
			-- Ref: H-500
			checkBatchDebug(self, surface, count, items, elementOwner, OWNER)
		end
		return prepared
	end

	-- WhenIdle
	-- The way out of `Quad0167`: `slot:WhenIdle(fn)` runs `fn(slot)` NOW when this Slot is idle, and
	-- otherwise right after the operation it is in the middle of has finished - in every signal mode
	-- and in the mock, with no engine scheduler (the problem is not the engine's, so the fix must not
	-- lean on the engine; and users need some way around the refusal). quad does NOT queue the refused CRUD
	-- itself: the API is index-based, so an index taken at the call is wrong by the time it would be
	-- applied -`fn` takes its indices again when it runs.
	--   * idle = not `_materializing`, or destroyed (a destroyed Slot never becomes "not mid-operation";
	--     fn just runs - a CRUD inside it meets the usual destroyed-Slot error).
	--   * waiting requests live in ONE module-level list (`S.pending`, nil when empty - the hot-path
	--     cost of an operation is that nil check). No per-Slot field.
	--   * `settle` runs at the END of every entry that can raise the flag - the public CRUD below,
	--     `:List`/`:Single` install and each reconcile, the dispatch handler's mount
	--     (`Slot/Handler.luau`) and `dispose` - never where the flag comes down: the tail of an
	--     operation (`vacate`, `setLength`) still uses an index captured before the backend call.
	--     (`rawUnmount` raises the chain too and settles at the end of the entry that
	--     called it: `Extract`, a `:List` reconcile, `Splice`/`ExtractAll`.)
	--   * no pcall (contract): a raise from `fn` propagates to the caller of the operation that
	--     settled it (the request is already off the list); an operation that raised mid-way leaves
	--     its Slot flagged, and requests on that Slot wait until it is destroyed.
	-- Ref: 2026-10-12 Q185 Q186 round14
	local function settle()
		local i = 1
		while true do
			local pending = S.pending -- re-read every turn: fn may run operations, and each settles at its own end
			if pending == nil then
				return
			end
			local item = pending[i]
			if item == nil then
				return
			end
			local slot = item.slot
			if slot._materializing and not slot._destroyed then
				i += 1 -- still mid-operation (an outer frame): that operation's own end comes back here
			else
				-- (same `i` next turn: the list closed up. Everything left of `i` is a skipped,
				-- still-flagged request, so nothing runnable can end up behind the cursor.)
				table.remove(pending, i)
				if #pending == 0 then
					S.pending = nil
				end
				item.fn(slot)
			end
		end
	end
	S.settle = settle

	function Slot_mt.WhenIdle(self: any, fn: (slot: any) -> ())
		if type(fn) ~= "function" then
			Err.errorBeforeNearest(`Quad0268 Slot:WhenIdle: fn must be a function (got {typeof(fn)})`, SURFACE)
		end
		if self._materializing and not self._destroyed then
			local request = { slot = self, fn = fn }
			local pending = S.pending
			if pending == nil then
				S.pending = { request }
			else
				table.insert(pending, request)
			end
			return
		end
		fn(self)
	end

	function Slot_mt.Add(self: any, element: any, index: number?): number
		assertMutable(self)
		if index ~= nil then
			checkIndex(self, index, "Slot:Add", true)
		end
		local prepared = prepareElements(self, "Slot:Add", 1, { element })
		markManual(self)
		local added = S.rawAdd(self, prepared[1], index)
		if S.pending ~= nil then
			settle()
		end
		return added
	end

	function Slot_mt.Remove(self: any, index: number)
		assertMutable(self)
		checkIndex(self, index, "Slot:Remove")
		markManual(self)
		S.rawRemove(self, index)
		if S.pending ~= nil then
			settle()
		end
	end

	-- Replace: same position, new occupant, old one DESTROYED - Extract's
	-- destroy twin. Public Replace always destroys (`destroyOld = true`).
	-- Ref: B-5
	function Slot_mt.Replace(self: any, index: number, newElement: any)
		assertMutable(self)
		checkIndex(self, index, "Slot:Replace")
		local prepared = prepareElements(self, "Slot:Replace", 1, { newElement })
		markManual(self)
		S.rawReplace(self, index, prepared[1], true)
		if S.pending ~= nil then
			settle()
		end
	end

	-- Extract(index, newElement?): alive removal. Without `newElement` the
	-- tail is pulled in (O(n)); with it the position is swapped in place
	-- (O(1)). Returns the previous element, unwrapped.
	function Slot_mt.Extract(self: any, index: number, newElement: any?): any
		assertMutable(self)
		checkIndex(self, index, "Slot:Extract")
		local old = self._elements[index]
		if newElement ~= nil then
			local prepared = prepareElements(self, "Slot:Extract", 1, { newElement })
			markManual(self)
			S.rawReplace(self, index, prepared[1], false)
		else
			markManual(self)
			S.rawUnmount(self, index)
		end
		if S.pending ~= nil then
			settle()
		end
		return S.unwrapElement(old)
	end

	-- Splice(index, removeCount, ...newElements): alive removal of a span +
	-- insertion in its place, one recompute. `index` ranges like Add (1..n+1);
	-- `removeCount` must fit what is actually there - no clamping.
	function Slot_mt.Splice(self: any, index: number, removeCount: number, ...: any): { any }
		assertMutable(self)
		checkIndex(self, index, "Slot:Splice", true)
		if
			type(removeCount) ~= "number"
			or removeCount < 0
			or removeCount % 1 ~= 0
			or index + removeCount - 1 > #self._elements
		then
			Err.errorBeforeNearest("Quad0174 Slot:Splice: removeCount out of range", SURFACE)
		end
		local items = table.pack(...)
		local prepared = prepareElements(self, "Slot:Splice", items.n, items)
		markManual(self)
		local removed = S.rawSplice(self, index, removeCount, prepared)
		for i, element in ipairs(removed) do
			removed[i] = S.unwrapElement(element)
		end
		if S.pending ~= nil then
			settle()
		end
		return removed
	end

	-- Move/Swap: reposition only - no ownership change, no Parent op on
	-- Roblox (`nativeMove`/`nativeSwap` are no-ops there). void by design:
	-- the caller already knows the positions.
	function Slot_mt.Move(self: any, oldIndex: number, newIndex: number)
		assertMutable(self)
		checkIndex(self, oldIndex, "Slot:Move")
		checkIndex(self, newIndex, "Slot:Move")
		markManual(self)
		S.rawMove(self, oldIndex, newIndex)
	end

	function Slot_mt.Swap(self: any, indexA: number, indexB: number)
		assertMutable(self)
		checkIndex(self, indexA, "Slot:Swap")
		checkIndex(self, indexB, "Slot:Swap")
		markManual(self)
		S.rawSwap(self, indexA, indexB) -- Swap(i, i) is a no-op inside
	end

	function Slot_mt.Get(self: any, index: number): any
		if type(index) ~= "number" then
			-- A nil index is not allowed: a nil/non-number index would read `_elements[nil]` and
			-- answer nil as if the slot were empty. Out-of-range stays nil
			-- (`SlotItem<T>?` - spec.slot "arrays still construct" relies on it).
			-- Ref: H-468 G-20 Q32
			Err.errorBeforeNearest(`Quad0175 Slot:Get: index must be a number (got {typeof(index)})`, SURFACE)
		end
		return S.unwrapElement(self._elements[index])
	end

	function Slot_mt.IndexOf(self: any, element: any): number?
		-- O(1) through the reverse map every raw* mutation maintains - a raw element is its
		-- own key there. A State element is held
		-- by a sugar wrapper (`_wrapped`), so the map misses it: unwrap-and-scan below.
		-- Ref: 2026-09-08 H-481 advisory RFC
		local direct = S.indexOfRaw(self, element)
		if direct ~= nil then
			return direct
		end
		for i, el in ipairs(self._elements) do
			if S.unwrapElement(el) == element then
				return i
			end
		end
		return nil
	end

	-- Clear/ExtractAll - the whole-Slot forms of Remove/Extract, ONE recompute
	-- (measured: a per-element `rawRemove` tail
	-- runs `recompute` N times, O(N^2) - 1000 elements took ~130 ms in the CLI mock
	-- against ~1 ms for `Splice(1, N)`). Same batch-gate idiom as `rawSplice`;
	-- the closer analogue is List's KeyGone pass, which also DESTROYS elements
	-- (user cleanup code) inside the gate - a raise in there leaves the gate On
	-- and this Slot's layout frozen, the same accepted outcome as a throwing
	-- `updateFn`.
	-- Ref: 2026-09-08 H-38 H-479 H-485 A-2 round7 advisory RFC
	function Slot_mt.Clear(self: any)
		assertMutable(self)
		markManual(self)
		local gate = if self._physicalTarget ~= nil then S.BK._getBlocker(self) else nil
		local ownsGate = gate ~= nil and not gate.Blocking
		if ownsGate then
			gate:On()
		end
		for i = #self._elements, 1, -1 do
			S.rawRemove(self, i)
		end
		if ownsGate then
			gate:OffWithoutEmit()
			S.maybeRecompute(self, S.BK.getBookkeeping(self))
		end
		if S.pending ~= nil then
			settle()
		end
	end

	function Slot_mt.ExtractAll(self: any): { any }
		assertMutable(self)
		markManual(self)
		-- `rawSplice` directly, not `self:Splice(1, n)` - a tagged public method calling
		-- another would make a raise inside it blame this delegation line.
		-- Ref: H-385
		local removed = S.rawSplice(self, 1, #self._elements, {})
		for i, element in ipairs(removed) do
			removed[i] = S.unwrapElement(element)
		end
		if S.pending ~= nil then
			settle()
		end
		return removed
	end

	-- Forward decl -`function Slot(...)` below is a GLOBAL assignment without a
	-- prior `local` (the full rule sits at the top of `Slot/Tree.luau`)
	-- Ref: H-404
	local Slot

	-- Constructor
	function Slot(initial: { any }?): any
		local self = setmetatable({
			_elements = {},
			_bk = nil,
			Length = module.Source(0),
			Offset = module.Source(0),
			_mounted = false,
			-- Mount walk on the stack, or a backend call of an operation on it
			-- Ref: Q52 Q185 round10 round14
			_materializing = false,
		}, Slot_mt)
		Brand.SlotBrand:Register(self)
		self._baseObserver = S.makeBaseObserver(self)
		if initial ~= nil then
			-- Container gate: `Slot(frame)` /
			-- `Slot(tag)` / `Slot(source)` / `Slot({ k = v })` - a forgotten `{}` or a
			-- quad value - would pass `ipairs` as ZERO elements, then `_crudUsed` would lock
			-- the Slot so the first symptom would be a later "cannot install :List after
			-- manual CRUD was used" naming a feature never used. Container shape
			-- only - a nil hole stays UB per slot-plan (`ipairs` stops, rest ignored).
			-- Ref: H-380 H-386
			if type(initial) ~= "table" or getmetatable(initial) ~= nil or Brand.isPlainBranded(initial) then
				Err.errorBeforeNearest(
					`Quad0176 Slot: initial elements must be a plain \{ element, ... \} array (got {typeof(initial)} - a bare element or quad value needs the braces)`,
					SURFACE
				)
			end
			local count, highest = 0, 0
			for k in pairs(initial :: { [any]: any }) do
				-- `[0]`/`[-1]`/`[1.5]` live in the hash part too (Tag's
				-- `flattenInto` mirror)
				-- Ref: H-396
				if type(k) ~= "number" or k % 1 ~= 0 or k < 1 then
					Err.errorBeforeNearest(
						`Quad0177 Slot: initial elements must be an array - key "{tostring(k)}" is not an array position`,
						SURFACE
					)
				end
				count += 1
				if k > highest then
					highest = k
				end
			end
			-- A nil hole (`Slot{ a, nil, c }`) stays undefined with
			-- debug off (the `ipairs` below stops there, the rest is ignored); `q.debug` reports it - the
			-- same check, off the same pass, as `:List`'s data (`Slot/List.luau` checkDataKeys).
			-- Ref: 2026-10-12 Q125 round14
			if module.debug and count ~= highest then
				local hole = 1
				while (initial :: { [any]: any })[hole] ~= nil do
					hole += 1
				end
				Err.errorBeforeNearest(
					`Quad0270 Slot: initial elements have a nil hole at index {hole} (the array goes on to index {highest}) - the elements behind it would be ignored; build the array without the nil (a Slot element cannot be nil or None)`,
					SURFACE
				)
			end
			self._crudUsed = true
			-- Not `self:Add(v)` - the tagged Add would then be the nearest tagged
			-- frame and blame THIS line instead of the user's `Slot{...}`. Same pre-pass +
			-- raw* as Add, called directly.
			-- ONE pre-pass over the whole list (with `q.debug` it also catches
			-- `Slot{ a, a }` - the in-call duplicate check; off, the second rawAdd's claimOwner
			-- raises `Quad0170`), then raw adds. `ipairs` first, so a nil hole
			-- still just stops the list (documented UB, spec 22b) instead of raising.
			-- Ref: H-506 H6-19 round15
			local list = {}
			for _, v in ipairs(initial) do
				table.insert(list, v)
			end
			for _, element in ipairs(prepareElements(self, "Slot", #list, list)) do
				S.rawAdd(self, element)
			end
		end
		return self
	end

	S.Slot = Slot -- `wrapElement` (Slot/Elements.luau) mints wrapper Slots through this

	-- dispose(value) - the one safe path to destroy a quad-managed value. The body is an UNTAGGED
	-- local (`disposeValue`) so another tagged surface can run it and keep the blame on ITS caller:
	-- `Source:SetAndDispose` reaches it through `_slotInternal.disposeValue` - calling the
	-- tagged `dispose` from there would make `dispose` the nearest tagged frame and blame Source.luau.
	-- Ref: 2026-10-01
	local function disposeValue(value: any)
		if value == nil then
			-- Say nil, not "cannot dispose this value"
			-- Ref: H-474 Q31
			Err.errorBeforeNearest("Quad0178 dispose: value must not be nil", SURFACE)
		end
		if elementOwner:GetWeak(value, OWNER) ~= nil then
			-- Name a remedy that exists for each holder kind (a :List Slot's
			-- detached element cannot be Remove/Extract-ed - it goes with its owner);
			-- same note as the "already mounted" sites (one constant)
			-- Ref: H-451 Q9 round3
			Err.errorBeforeNearest(
				"Quad0179 dispose: this value is still held by a Slot or a mounted position - Remove/Extract it from a manual Slot, drop its key from a :List Slot's data, destroy the owner Slot (a detached element goes with its owner), or take it off its numeric-key seat first (Set(nil) the State holding it; a shorthand-managed child goes with its key)"
					.. ZOMBIE_NOTE,
				SURFACE
			)
		end
		-- `elementOwner` is per module instance, so another instance's Slot would pass this
		-- check and be destroyed under a live tree - a quad value from another instance is refused
		-- (the cross-instance door). An Instance is NOT gated on ownership: the contract is "can
		-- this be removed without breaking our bookkeeping", not "did we make it" (an Instance we
		-- do not own may be removed if our bookkeeping does not hold it), so
		-- `q.dispose(Instance.new(...))` stays allowed; another instance's seated Instance is UB.
		-- Ref: 2026-09-17 H-186 H-537 Q58 round10
		if isSlot(value) or module.isState(value) then
			ModuleIdentity.assertOwnAtCall(module, value, "dispose")
		end
		if isSlot(value) then
			S.destroySlotTree(value)
			if S.pending ~= nil then
				settle()
			end -- `slot:WhenIdle` requests made while it was being destroyed
		elseif module.Backend.isInst(value) then
			module.Backend.nativeDispose(value)
		else
			Err.errorBeforeNearest("Quad0180 dispose: this backend cannot dispose this value", SURFACE)
		end
	end
	local function dispose(value: any)
		disposeValue(value) -- the tagged public door (a statement call - the tag is on THIS frame)
	end

	-- Expose to module + the SlotHandler (Slot/Handler.luau reaches these
	-- through module).
	module.Slot = Slot
	module.Detach = Detach
	module.KeyGone = KeyGone
	module.dispose = dispose
	module.isSlot = isSlot
	-- A public `is*` field is a registered brand predicate (same function as init.luau's - idempotent)
	-- Ref: 2026-10-01
	module.BrandPredicates:Register(isSlot)
	-- internal surface the SlotHandler needs
	module._slotInternal = {
		claimOwnerAt = S.claimOwnerAt,
		releaseOwner = S.releaseOwner,
		attachSlot = S.attachSlot,
		unmountSlotTree = S.unmountSlotTree,
		isSlot = isSlot,
		disposeValue = disposeValue, -- Source:SetAndDispose's untagged route (see `dispose` above)
		settleIdle = function() -- `slot:WhenIdle`: the handler's mount is an operation entry too
			if S.pending ~= nil then
				settle()
			end
		end,
	}
	-- The seat ops are public on the bookkeeping
	-- namespace: a provider's numeric-key handler that parents a value (quad-roblox's
	-- `InstanceChild`) or makes a managed child (`InstanceShorthand`) registers the seat in
	-- THIS registry - one `elementOwner` for every mount site, no second registry. Tagged
	-- SURFACE here (Bookkeeping's own tagging loop ran before this Init).
	-- Ref: 2026-09-17 Q48 round10
	module.Bookkeeping.claimOwnerAt = S.claimOwnerAt
	module.Bookkeeping.releaseOwner = S.releaseOwner
	Err.setFuncLevel(SURFACE, S.claimOwnerAt, S.releaseOwner)

	-- Register the top-level SlotHandler here (the owning module
	-- registers its own handler). Dispatch is installed (pulled at the top of
	-- Init), and _slotInternal above is ready.
	-- Ref: H-278 H-358
	require("@self/Handler").register(Dispatch, module)

	-- Public surface tagged so argument-validation raises (Nearest)
	-- blame the user's line, not this file. All are table-stored (module field
	-- / metatable methods) - the spike-27 inlining rule holds. Every public
	-- method is listed, as for Tag/Attr.
	-- Ref: H-238 H6-10 H10-7 round15
	Err.setFuncLevel(
		SURFACE,
		Slot,
		dispose,
		Slot_mt.Add,
		Slot_mt.Remove,
		Slot_mt.Replace,
		Slot_mt.Extract,
		Slot_mt.ExtractAll,
		Slot_mt.Splice,
		Slot_mt.Clear,
		Slot_mt.Move,
		Slot_mt.Swap,
		S.List, -- Slot_mt fields defined in Slot/List.luau, taken via S
		S.Single,
		S.Lazy,
		-- Read methods too - a raise inside them blames the caller
		-- Ref: H-410
		Slot_mt.Get,
		Slot_mt.IndexOf,
		Slot_mt.WhenIdle
	)
end

return Init
