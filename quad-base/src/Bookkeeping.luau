--!strict
--[[
	InitBookkeeping(module) - the Length/Offset bookkeeping subsystem,
	installed as the `module.Bookkeeping` namespace (split from Dispatch:
	Dispatch's mandate is process/handler matching, and
	this half - prefix sums, cursors, batch Blockers - is a separate concern
	that Slot must reach WITHOUT going through Dispatch). Dependency direction
	is {Slot, Dispatch} -> Bookkeeping: this module requires neither. It does
	know the Slot owner's shape - a Slot keeps its bk as `ownerKey._bk`
	(getBookkeeping) and its Offset/Length are Sources read and set here
	(getOffsetAt, recompute) - and Slot in turn installs two functions on this
	namespace after the fact (`claimOwnerAt`/`releaseOwner`, Slot/init.luau),
	so `QuadTypes.Bookkeeping` is filled from both files.

	The public calling surface is this namespace itself -
	`quad.Bookkeeping.setLength` etc., typed `QuadTypes.Bookkeeping`. Slot
	captures it directly; `_recompute` stays internal (`_` prefix).

	The one user-code window the
	pass defends is the Offset `:Set` (a subscriber's CRUD lowers the cursor and
	the pass rewinds - a defined path, capped by `Quad0267`). The `:Get()` read
	windows (a Compute length's fn) are not defended: a fn that lowers a cursor
	breaks Compute purity (undefined), so nothing checks it there.
	Ref: 2026-09-15 2026-10-06 H-240 H-277 H6-2 Q171 round14 public surface (30) dispatch-core-plan.md
]]

local Relate = require("./Relate")
local Brand = require("./Brand")
local Blocker = require("./Blocker")
local Err = require("./ErrorNamespace")
local QuadTypes = require("../luau_packages/quad_types")

local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

-- Rewind limit (always on - not a debug-layer check).
-- `recompute`'s rewinds are capped like `Effect.luau`'s deferred re-run loop, with the same limit
-- (`RERUN_LIMIT`, `Quad0263`). The Slot `Offset`/`Length` CRUD loop is a defined path because the
-- rewind converges it; a subscriber that flips a length before the cursor on every value it sees
-- never converges, and the rewind is a `continue` in one `while` - no stack overflow would ever stop
-- it. The pass counts REWINDS, not iterations: an ordinary pass over a long list (any N) rewinds 0
-- times. Its own constant with the same number (two different loops, no shared body): keep the
-- two in step by hand.
-- Ref: 2026-10-02 B2
local REWIND_LIMIT = 10000

-- One rewind more; raises past `REWIND_LIMIT`. Outermost blame: the user's line that started the pass
-- (the CRUD / `:Set` / `setLength` that reached `recompute`). Raised inside the
-- `recomputeBlocker:On`/`Off` window, so the owner stays frozen afterwards - like any throw there
-- (the exception-safety contract: no integrity after a throw).
-- Ref: architecture.md exception-safety contract
local function countRewind(rewinds: number): number
	rewinds += 1
	if rewinds > REWIND_LIMIT then
		Err.errorBefore(
			`Quad0267 Bookkeeping.recompute: rewound {REWIND_LIMIT} times in one pass - a subscriber keeps changing a length before the position it is told about (a Slot Offset callback that adds and removes on every value never settles)`,
			SURFACE
		)
	end
	return rewinds
end

local function Init(module: any)
	local None = module.None -- sentinel set by the top-level entry before Inits run

	-- ownerKey(weak) -> bk. Weak VALUE + gchold anchor: the
	-- observers stored in bk hold gatedRecompute closures that capture
	-- ownerKey, so a strong Relate value would back-reference its own weak key
	-- and leak like the exact chains would.
	-- Only claimable insts use this weak map: a Slot ownerKey keeps its bk
	-- strongly as `slot._bk` (getBookkeeping's SlotBrand branch).
	-- Ref: H-71 H-229 H-232
	local bookkeeping = Relate()
	-- ownerKey(weak) -> batch Blocker. Strong is fine here: a Blocker holds no
	-- reference back to the ownerKey, so the weak key still collects.
	local blockers = Relate()

	-- The one validation gate for array positions entering the
	-- bookkeeping arithmetic - a fractional/negative/zero/NaN position poisons
	-- the prefix sums and can freeze recomputeBlocker permanently (silent
	-- worst-case UB), so both entry points reject it up front. Sparse positive
	-- integers stay legal here; recompute's existing sourceList nil error owns
	-- contiguity. User-input class -> nearest blame (the handler that called).
	-- Ref: H-256
	local function checkPosition(fnName: string, i: any)
		if type(i) ~= "number" or i % 1 ~= 0 or i <= 0 then
			Err.errorBeforeNearest(
				`Quad0019 Bookkeeping.{fnName}: position must be a positive integer (got {tostring(i)})`,
				SURFACE
			)
		end
	end
	-- A nil owner on any public bookkeeping entry would otherwise die in Relate
	-- (`Relate:GetWeak: inst must not be nil` on a Bookkeeping.luau line) - the leaf
	-- module's name, not the surface the user called. Nearest: these are direct-call surfaces.
	-- Ref: 2026-09-08 H-447 H-504 K-2 round8
	local function checkOwner(fnName: string, ownerKey: any)
		if ownerKey == nil then
			Err.errorBeforeNearest(`Quad0020 Bookkeeping.{fnName}: ownerKey must not be nil`, SURFACE) -- error-code: shared
		end
	end

	local function getBlocker(ownerKey: any): any
		-- A nil owner fails here with the surface name, not in Relate
		-- Ref: H-499 H-504
		checkOwner("getBlocker", ownerKey)
		local blocker = blockers:GetStrong(ownerKey, "blocker")
		if blocker == nil then
			blocker = Blocker()
			blockers:SetStrong(ownerKey, "blocker", blocker)
		end
		return blocker
	end

	-- Never returns nil - lazy creation (`getBookkeeping(ownerKey)` never returns
	-- `nil`; callers must not re-guard). Initial values are
	-- contract: the two cursors start at 0, only `N` stays nil ("no position
	-- registered yet" and "valid up to 0" mean different things).
	-- Ref: H-4
	local function newBk(): any
		return {
			lengthList = {},
			sourceList = {},
			observers = {},
			N = nil,
			offsetCache = {},
			offsetCacheValidUpTo = 0,
			offsetSetUpTo = 0,
			recomputeBlocker = Blocker(),
			-- element(inst|slot) -> position. Weak keys: the
			-- top-level release setLength(..., 0) carries no element arg, so
			-- stale keys must fall out on their own. Alive-while-mounted is
			-- guaranteed elsewhere (slot._elements / gatedRecompute capture).
			-- Ref: H-145
			indexOfElement = setmetatable({}, { __mode = "k" }),
		}
	end

	-- A Slot ownerKey cannot be bindLifetime'd
	-- (not claimable - mock's isMockInstance / the roblox fail-fast both
	-- reject it) and its bk must survive unmounts, so the Slot owns its bk
	-- STRONGLY as `slot._bk` (Slot constructor seeds it nil; this fills it
	-- lazily). Physical-inst owners keep the weak Relate + gchold anchor path.
	-- Ref: H6-1 H-232 H-290
	local function getBookkeeping(ownerKey: any): any
		checkOwner("getBookkeeping", ownerKey)
		if Brand.isSlot(ownerKey) then
			local bk = ownerKey._bk
			if bk == nil then
				bk = newBk()
				ownerKey._bk = bk -- strong; lives exactly as long as the Slot
			end
			return bk
		end
		local bk = bookkeeping:GetWeak(ownerKey, "bk")
		if bk == nil then
			bk = newBk()
			module.Backend.bindLifetime(ownerKey, bk)
			bookkeeping:SetWeak(ownerKey, "bk", bk)
		end
		return bk
	end

	-- The length domain is the non-negative integers - a negative/fractional length would flow
	-- into `nativeInsert(target, negative)` silently and a non-number State value would die in
	-- recompute's arithmetic with the blocker locked.
	-- Constants are checked at registration; a State's value is checked in ITS OBSERVER, which
	-- runs before gatedRecompute: checking inside `contribution` would throw inside
	-- the recomputeBlocker On/Off window and leave the owner frozen for good (the very failure
	-- `checkPosition`'s header says to keep out of the window).
	-- Ref: 2026-09-07 H-394 H-445 Q15 round3
	local function checkLengthValue(fnName: string, n: any)
		if type(n) ~= "number" or n % 1 ~= 0 or n < 0 then
			Err.errorBeforeNearest(
				`Quad0021 Bookkeeping.{fnName}: length must be a non-negative integer (got {tostring(n)})`,
				SURFACE
			)
		end
	end

	local function contribution(bk: any, i: number): number
		local v = bk.lengthList[i]
		-- Validated by the observer, never here
		-- Ref: H-445
		return if Brand.isState(v) then v:Get() else v
	end

	-- Absolute offset (0-based count) of position `at` - single function with
	-- a prefix-sum cache. A length's `:Get()` may run a Compute fn (pure by
	-- contract, C2); user code there that changes this owner's bookkeeping is
	-- undefined - not detected, not restarted; the cursor is written once after
	-- the fill. A fn touching its own owner raises State's re-entry
	-- error first and, unwinding through recompute's On/Off
	-- window, leaves the owner frozen like any throw there (spec.lengthoffset 10).
	-- Ref: 2026-10-06 H-240 Q50 Q171 round10 round14
	-- Bootstrap: position 1's offset is this owner's base itself - a Slot's own
	-- .Offset, or 0 for a physical inst (no base concept). A base change lowers
	-- both cursors to 0 (Slot `_baseObserver`), so the next query
	-- re-reads it here. Init-scope like `contribution` so no per-call closure
	-- is allocated N times per recompute.
	-- Ref: H-350 H-365
	local function ensureBase(bk: any, ownerKey: any)
		if bk.offsetCacheValidUpTo == 0 then
			bk.offsetCache[1] = if Brand.isSlot(ownerKey) then ownerKey.Offset:Get() else 0
			bk.offsetCacheValidUpTo = 1
		end
	end

	local function getOffsetAt(ownerKey: any, at: number): number
		checkOwner("getOffsetAt", ownerKey)
		-- One of the three public surfaces that take a position
		-- Ref: H-256 H-280
		checkPosition("getOffsetAt", at)
		local bk = getBookkeeping(ownerKey)
		ensureBase(bk, ownerKey)
		if at <= bk.offsetCacheValidUpTo then
			return bk.offsetCache[at]
		end
		local i = bk.offsetCacheValidUpTo
		local cur = bk.offsetCache[i]
		while i < at do
			if bk.lengthList[i] == nil then
				-- A missing position has TWO causes and
				-- this line cannot tell them apart - a query past N+1 (user input) or
				-- a leaf handler that skipped its position registration (a hole that,
				-- because registration is ascending, also looks like a tail). Say
				-- both. Outermost blame: this runs under the sibling surface
				-- `setOffsetSource` and at dispatch depth (materialize), where
				-- nearest would land on `Bookkeeping.luau` itself.
				-- `bk.N` is the max registered position by contract (grows in
				-- setLength, shifts in splice, reset with the list).
				-- Ref: H-39 H-378 H-397 H-408
				local last = bk.N or 0
				-- Name the range cause only when the query IS past N+1 -
				-- with a hole below N the range clause would call a legal query illegal
				-- Ref: H-427
				Err.errorBefore( -- error-code: inline if
					if at > last + 1
						then `Quad0022 Bookkeeping.getOffsetAt: position {at} is past N+1 (N = {last}, at most {last + 1} may be queried) - or a leaf handler skipped its position registration: position {i} is not registered`
						else `Quad0229 Bookkeeping.getOffsetAt: position {at} needs positions 1..{at - 1} registered but {i} is not - a leaf handler skipped its position registration`,
					SURFACE
				)
			end
			cur += contribution(bk, i) -- a Compute length's fn runs here (pure by contract)
			bk.offsetCache[i + 1] = cur -- this slot's length decides the NEXT slot's offset
			i += 1
		end
		bk.offsetCacheValidUpTo = at
		return cur
	end

	-- Full pass: reentry blocked by bk.recomputeBlocker, upper bound re-read
	-- every iteration, rewind when a subscriber of an Offset `:Set` lowered
	-- offsetSetUpTo mid-pass (at most `REWIND_LIMIT`
	-- rewinds per pass -`Quad0267`). The `:Get()` read windows
	-- (getOffsetAt above, contribution below) are not checked: a Compute length's
	-- fn that lowers a cursor is undefined, so the Set window is the one rewind
	-- point and the one place `countRewind` runs.
	-- Ref: 2026-10-02 2026-10-06 H-101 H-113 H-124 H-240 Q171 round14
	local function recompute(ownerKey: any, bk: any)
		local sum = 0
		bk.recomputeBlocker:On()
		local prefix, i = {} :: { number }, 1
		local rewinds = 0 -- this pass's rewind count (`REWIND_LIMIT`)
		while i <= (bk.N or 0) do
			prefix[i] = sum
			local offset = bk.sourceList[i]
			-- None is truthy - must be excluded explicitly; nil means broken
			-- bookkeeping (the contract says None), never skip quietly.
			-- Ref: C-6
			if offset == nil then
				-- Blame the outermost user frame (like Quad0022 above): the common cause is a nil hole the user wrote in props,
				-- and this runs at dispatch depth where a level-1 error named this file. The handler-author cause shares the
				-- check (same message).
				-- Ref: H-472 H-972
				Err.errorBefore(
					`Quad0023 Bookkeeping.recompute: sourceList[{i}] is nil - a nil hole in the numeric-key part of props (\{ a, nil, b })? fill the optional slot with q.None (the children placed before this raise stay seated in the half-built Instance, reachable as child.Parent - q.dispose that Instance to clean up; it takes those children with it, so build the retry with new ones); if you are writing a handler, bookkeeping is broken (setLength without setOffsetSource? the contract says None)`,
					SURFACE
				)
			end
			if offset == None then
				-- No publish channel (a leaf) - nothing to Set, so no `abs` is needed and
				-- no user code ran since the entry snapshot: advance the cursor directly
				-- The prefix cache is NOT warmed here -`getOffsetAt` fills it on demand where
				-- a number is actually pulled (`nativeInsert` offsets, List's physIndex), so a
				-- flat list does not pay for this pass twice.
				-- Ref: 2026-09-08 H-483
				bk.offsetSetUpTo = i
			else
				local abs = getOffsetAt(ownerKey, i)
				bk.offsetSetUpTo = i -- Set done up to here
				if offset:Get() ~= abs then
					offset:Set(abs) -- <- user code can run here
				end
			end
			-- Rewind check BEFORE reading lengthList[i] - user code in
			-- the Get/Set above may have removed slots past the cursor, and dying
			-- between recomputeBlocker:On/Off would freeze this owner forever.
			-- Ref: H-124
			if bk.offsetSetUpTo < i then
				-- Resume AT the lowered slot (not `+1`: prefix[j+1] was
				-- accumulated with the OLD lengthList[j]); clamp to 1 -
				-- offsetSetUpTo can legally be 0 (redo everything from 1).
				rewinds = countRewind(rewinds)
				i = math.max(bk.offsetSetUpTo, 1)
				sum = prefix[i]
				continue
			end
			-- Same single coercion as getOffsetAt's cache fill - two
			-- inline copies would drift when the coercion gains a case.
			-- A `lengthList` hole (a provider that called setOffsetSource without
			-- setLength) would otherwise die as an anonymous arithmetic error
			-- inside recomputeBlocker:On, freezing the owner. Internal invariant.
			-- Ref: H-244 H-427 C-6
			if bk.lengthList[i] == nil then
				error(
					`Quad0024 Bookkeeping.recompute: lengthList[{i}] is nil - bookkeeping is broken (setOffsetSource without setLength?)`,
					1
				)
			end
			sum += contribution(bk, i)
			i += 1
		end
		bk.offsetSetUpTo = bk.N or 0
		bk.recomputeBlocker:OffWithoutEmit()
		if Brand.isSlot(ownerKey) and ownerKey.Length:Get() ~= sum then
			ownerKey.Length:Set(sum) -- Length carries no base - length is position-free
		end
	end

	-- `setLength(ownerKey, i, len, anchor?, element?)` - the one place that
	-- owns calling recompute for length changes. `anchor` is the
	-- lifetime anchor (physical Instance; defaults to ownerKey - only Slot
	-- owners pass it explicitly). `element` is the registered occupant
	-- for the position: the persistent closure captures it and
	-- looks the current index up in bk.indexOfElement instead of freezing `i`;
	-- constant-length slots omit it.
	-- Init-scope so no per-call closure is built for every constant-length element
	-- (N per mount) and thrown away after one call. Current position by element
	-- lookup, not captured index.
	-- Ref: H-19 H-102 H-141 H-365 H-390 C-4 Q3
	local function gatedRecompute(bk: any, blocker: any, ownerKey: any, element: any, i: number)
		local cur = if element ~= nil then bk.indexOfElement[element] else i
		bk.offsetCacheValidUpTo = math.min(bk.offsetCacheValidUpTo, cur)
		bk.offsetSetUpTo = math.min(bk.offsetSetUpTo, cur)
		if blocker.Blocking then
			return -- batch registration in progress
		end
		if bk.recomputeBlocker.Blocking then
			return -- recompute reentry - the outer pass's rewind picks it up
		end
		recompute(ownerKey, bk)
	end

	local function setLength(ownerKey: any, i: number, len: any, anchor: any?, element: any?)
		checkOwner("setLength", ownerKey)
		checkPosition("setLength", i)
		if not Brand.isState(len) then
			-- A State's value is checked in its Observer callback below, outside the blocker
			-- window - never in `contribution`
			-- Ref: H-445
			checkLengthValue("setLength", len)
		else
			-- The State's CURRENT value too, BEFORE any bookkeeping write - an invalid initial
			-- value raised only in the observer's install run would come after `lengthList[i]`/`N`
			-- were written: offsets silently wrong and that position never moved again. A Compute
			-- is computed here (one read earlier than the install run, which follows
			-- synchronously). Later values: the observer below.
			-- Ref: 2026-10-01 H-256 Q151 round13
			checkLengthValue("setLength", len:Get())
		end
		anchor = anchor or ownerKey
		local bk = getBookkeeping(ownerKey)
		local blocker = getBlocker(ownerKey)

		local oldObserver = bk.observers[i]
		if oldObserver then
			module.Backend.unbindLifetime(oldObserver) -- no need to know gchold internals or which inst
			bk.observers[i] = nil
		end

		bk.lengthList[i] = len
		-- N lifecycle: grows here only
		-- Ref: dispatch-core-plan.md storage location
		bk.N = math.max(bk.N or 0, i)
		if element ~= nil then
			bk.indexOfElement[element] = i -- splice-time rewrites are the Slot layer's job (reindexFrom)
		end
		-- invalidation pulls BOTH cursors to `i` - position i's own offset is
		-- the sum of 1..i-1 and does not change; everything AFTER it does.
		bk.offsetCacheValidUpTo = math.min(bk.offsetCacheValidUpTo, i)
		bk.offsetSetUpTo = math.min(bk.offsetSetUpTo, i)

		if Brand.isState(len) then
			local observer = len:_internalObserver(
				function() -- quad's own: `_internal` from birth (Observer debug check skips it)
					-- Outside the blocker window; nearest = the `:Set` line
					-- Ref: H-445
					checkLengthValue("setLength", len:Get())
					gatedRecompute(bk, blocker, ownerKey, element, i)
				end
			) -- immediate first run is gated too
			module.Backend.bindLifetime(anchor, observer) -- physical target's lifetime, not :Subscribe()
			bk.observers[i] = observer
		else
			-- Constants go through the same gate, no closure
			-- Ref: H-390
			gatedRecompute(bk, blocker, ownerKey, element, i)
		end
	end

	-- Registration + (if there is a publish channel) one immediate Set - the
	-- batch is processed in order so 1..i-1 are always already registered.
	-- None means "no publish channel", NOT "not participating" (that is
	-- lengthList's answer); pull the number via getOffsetAt when needed.
	local function setOffsetSource(ownerKey: any, i: number, source: any)
		checkOwner("setOffsetSource", ownerKey)
		checkPosition("setOffsetSource", i)
		if source ~= None and not Brand.isSource(source) then
			-- `checkPosition`'s sibling - a wrong `source` would otherwise die at `:Get()` with a
			-- Bookkeeping.luau line
			-- Ref: 2026-09-07 Q13
			Err.errorBeforeNearest(
				`Quad0025 Bookkeeping.setOffsetSource: source must be a Source<number> or None (got {typeof(source)})`,
				SURFACE
			)
		end
		local bk = getBookkeeping(ownerKey)
		if source == None then
			bk.sourceList[i] = None
			return
		end
		-- Read the source BEFORE writing bookkeeping - if `:Get()` raised with
		-- `sourceList[i]` already written, the next unrelated `setLength`
		-- would die inside `recomputeBlocker:On()`, freezing this owner's offset
		-- arithmetic for good (check before touching any bookkeeping). The type
		-- gate on `source` itself is above.
		-- Ref: H-256 H-392 Q13 dispatch-core-plan.md
		local offset = getOffsetAt(ownerKey, i)
		local current = source:Get()
		bk.sourceList[i] = source
		if current ~= offset then
			source:Set(offset)
		end
	end

	-- The terminal "empty slot" registration every nop/leaf handler does:
	-- offsetSource FIRST, then length 0 - the release-order contract
	-- (setLength ends in gatedRecompute). One body so the order cannot drift
	-- between the terminal sites; on `module.Bookkeeping` (not a private
	-- helper) so handlers outside this file (Tag, Observer, quad-roblox's)
	-- reach it too. `anchor`
	-- is setLength's 4th argument (`inst`); NilHandler passes none.
	-- Ref: 2026-09-07 H-35 H-39 Q3 3) post-implementation-review-round1
	local function setEmpty(ownerKey: any, i: number, anchor: any?)
		checkOwner("setEmpty", ownerKey)
		-- Validate HERE: the tag loop at the end of this Init tags every public
		-- `module.Bookkeeping` function SURFACE - if the inner (also tagged) setOffsetSource raised,
		-- nearest+1 would be this body, not the handler that called setEmpty.
		-- Ref: H-434 round3
		checkPosition("setEmpty", i)
		setOffsetSource(ownerKey, i, None)
		setLength(ownerKey, i, 0, anchor)
	end

	module.Bookkeeping = {
		-- The batch Blocker is internal -`drive` and the Slot layer own its On/close-with-recompute;
		-- a public `getBlocker` would let a handler open a batch it could not close correctly (the
		-- closing recompute is private). Diagnostics read `getBookkeeping`.
		-- Ref: 2026-10-01 Q152 round13
		_getBlocker = getBlocker, -- internal (Slot/Dispatch only)
		getBookkeeping = getBookkeeping,
		getOffsetAt = getOffsetAt,
		_recompute = recompute, -- internal (Slot/Dispatch only)
		setLength = setLength,
		setOffsetSource = setOffsetSource,
		setEmpty = setEmpty,
	}
	-- The public functions (five - the `_`-prefixed internals are skipped below) join the error tag
	-- layer here, since they are not on the Dispatch table - handler-depth raises keep blaming the
	-- handler author's call
	-- Ref: H-242
	for key, v in module.Bookkeeping :: { [string]: any } do
		if type(v) == "function" and string.sub(key, 1, 1) ~= "_" then
			Err.setFuncLevel(SURFACE, v)
		end
	end
end

return Init
