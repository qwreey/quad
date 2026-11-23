--!strict
--[[
	InitDispatch(module) - the dispatch engine, installed on the module
	instance as `module.Dispatch` (the InitXxx factory shape; Dispatch is not
	a primitive). The handler registry and `chains` are
	per-instance state - two `New()` modules never share them.
	Ref: module-lifecycle-plan.md dispatch-core-plan.md

	What it implements:
	  - the Dispatch chain -`chains` (per-(inst,k) index
	    array, each slot {handler, retractor}), descending-diff `process`
	    (A)/(B) branches, 3-arg `retractFrom` (tail-first), and the caveat
	    that a throwing h.process leaves the NOOP marker permanently (no pcall,
	    the exception-safety contract).
	  - the handler contract and tie/match-failure handling - priority scan,
	    first match wins; match failure errors immediately (message built only
	    on failure, with brand if known + typeof + provider guidance); named
	    priority bands; optional diagnostics-only `name` field;
	    tie warning printed only when `module.debug`; `listHandlers` is a pure
	    query (returns, never prints).
	  - the `New(name)(props)` pipeline -`drive`
	    runs every stage: 0) + (b) + 0) ', the (a) PreRef/PostRef pre-pass and the
	    (c) postRefList (`Dispatch/RefPrePass.luau`).
	  - Length/Offset bookkeeping: NOT implemented here - the
	    whole subsystem is `src/Bookkeeping.luau`; the functions live on
	    `module.Bookkeeping` and are not re-exported on the Dispatch table.
	Ref: H-25 H-39 H-103 H-214 H-277 D-8 dispatch-core-plan.md bind-system-plan.md architecture.md

	Errors follow the error contract via the shared error
	namespace: match failure climbs to the user's entry
	(`errorBefore` - outermost surface scan, so the drive path reaches the
	user), the provider-contract violation (no retractor) blames the nearest
	surface's caller (`errorBeforeNearest`), broken internal
	bookkeeping stays a plain level-1 `error`. Messages in English. All public
	functions and every received handler function join the SURFACE tag layer.
	Ref: H-219 H-222 H-231 architecture.md error contract
]]

local Relate = require("./Relate")
local Void = require("./Void")
local Err = require("./ErrorNamespace")
local InitBookkeeping = require("./Bookkeeping")
-- `isPlainBranded` - the props gate's O(1) half
-- Ref: H-470
local Brand = require("./Brand")
-- Match-failure message builders
-- Ref: H-902 round15
local DiagnosticsModule = require("@self/Diagnostics")
local ModifierModule = require("@self/Modifier")
-- drive's first pre-pass after Spread
-- Ref: M7 2) Q4 round17
local flatten = ModifierModule.flatten
local expandSpreads = require("@self/Spread").expand -- the pre-pass before flatten
local ProcessedModifier = ModifierModule.ProcessedModifier -- flatten's consumed-slot sentinel
local RefPrePass = require("@self/RefPrePass") -- (a) PreRef/PostRef pre-pass + (c) postRefList

local QuadTypes = require("../luau_packages/quad_types")
local HandlerModule = require("@self/Handler")
local debugPrint = require("./DebugPrint") -- `q.debug` diagnostics (prefix + one channel)

export type Handler = HandlerModule.Handler
export type Dispatch = QuadTypes.Dispatch

type Slot = { handler: Handler, retractor: (nextValue: any?, retracting: boolean) -> () }

-- Band constants live in quad-types (backends reach them
-- without quad-base; single source, re-exported on `module.Dispatch` below).
-- Ordering/band semantics are the contract, the literal values are not.
-- Ref: H-213 H-230
local HANDLER_PRIORITY_HIGH = QuadTypes.HANDLER_PRIORITY_HIGH
local HANDLER_PRIORITY_NORMAL = QuadTypes.HANDLER_PRIORITY_NORMAL
local HANDLER_PRIORITY_LOW = QuadTypes.HANDLER_PRIORITY_LOW
local HANDLER_PRIORITY_FALLBACK = QuadTypes.HANDLER_PRIORITY_FALLBACK
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

-- Brand names for the match-failure message and the props gate in `drive` (its full scan only
-- with `q.debug` on; on every call it would be ~12% of drive). There is
-- deliberately no reverse lookup on Brand, so we ask the
-- module's own public predicates. A brand predicate is found by CONTRACT (no op on Dispatch - for a
-- provider or plugin a plain field is the right contract):
-- a top-level module field named `is<Brand>` whose function is registered in the module's
-- `BrandPredicates` set (only registered `is*` fields count). Base brands take the same path:
-- `init.luau` / `Slot/init.luau` register every base `is*` field where they set it, so Dispatch
-- names no core object. A value answers EVERY predicate it satisfies, so the names are all
-- reported, sorted (`PreRef, Ref`) - a value is a T that implements A, B and C, so no
-- most-specific-first order is needed.
-- Ref: 2026-09-08 2026-09-28 2026-10-01 H-220 H-278 H-470 Q27 Q106 round3 4 round11 L 7 round13
-- Ref: archive/brand-shared-registry-reversed.md

-- Diagnostics label for a handler in error/warning messages - uses the
-- optional `name` contract field; when absent, only the priority shows.
-- Ref: H-214 H-228
local function describeHandler(h: Handler): string
	return if h.name ~= nil then `"{h.name}" (priority {h.priority})` else `(priority {h.priority})`
end

-- Provider contract: `process` returns a retractor FUNCTION. The one Quad0077 message - both
-- `process` arms check nil inline (every call, hot path); the full shape is a debug-only check below.
-- Ref: H-222
local function noRetractorMessage(h: Handler, k: any, index: number, retractor: any): string
	return `Quad0077 Dispatch: handler {describeHandler(h)} must return a retractor function at key {tostring(k)}, index {index} (got {typeof(
		retractor
	)})` .. " - return Void when there is nothing to undo"
end

-- Debug-only checks (the debug layer; kept out of the logic below).
-- Debug layer, not every call: this is a hot path (a spring runs it 60 times a second). A non-function
-- retractor (`true`, `5`, `{}`, a `__call` table -`Quad0079`'s rule for `process` itself) would be
-- stored and blow up later at retract time, inside quad. Outermost blame, same as the nil check.
-- Ref: 2026-10-01 Q148 round13 architecture.md debug layer
local function checkRetractorShape(h: Handler, k: any, index: number, retractor: any)
	if type(retractor) ~= "function" then
		Err.errorBefore(noRetractorMessage(h, k, index, retractor), SURFACE) -- error-code: via noRetractorMessage
	end
end

-- Debug detector 3:
-- `process` on an instance the backend does not hold as claimed - destroyed (by `q.dispose` or outside
-- quad) or never made by quad - is undefined: handlers may still run on the corpse (a Tween's `Started`
-- whose `Completed`/`Cancelled` never comes). With `q.debug` on, one line per key - asked only at chain index 1
-- (a top-level call: `drive`, a direct `process`, a delegate starting a fresh chain); the call goes on unchanged.
-- `drive` reaches every key through `process`, so this one place covers both. Why index 1:
-- a delegating handler (StateHandler, NoneHandler) re-dispatches the same key at `index + 1`,
-- so `Source(Source(None))` would print the same line four times. A deeper index on a dead instance is only ever
-- that synchronous recursion under a call that already printed - a later State emission cannot reach a dead
-- instance (the handle bound to it fails `canExecute` once the instance dies, so its change is held).
-- Ref: 2026-10-06 H-877 Q166 round14 code-review 2
local function checkClaimedTarget(inst: any, k: any, isClaimed: (any) -> boolean)
	if inst ~= nil and not isClaimed(inst) then
		debugPrint(
			`Dispatch: process on an instance that is not claimed by quad (destroyed - by q.dispose or outside quad - or not made by quad) at key {tostring(
				k
			)} - what the handlers do there is undefined; build a new instance`
		)
	end
end

-- Props gate: the one Quad0083 literal -`drive`'s O(1) check and the debug scan below both raise it.
-- Ref: H-470
local function propsNotPlainMessage(what: string): string
	return `Quad0083 Dispatch.drive: props must be a plain \{ ... \} table - a quad value needs the braces (got {what})`
end

-- The braces-forgotten gate's FULL brand scan
-- (`brandNameOf`: every registered `is<Brand>` field of the module, each pcall'd - ~12% of drive)
-- runs only with `q.debug` on. The every-call half in `drive` is O(1): a metatable or a
-- metatable-less base brand (`Brand.isPlainBranded`). What only this scan catches: a value branded by a
-- PROVIDER predicate that carries no metatable - with debug off its fields are dispatched like props and
-- fail (or land) wherever their keys lead.
-- Ref: 2026-10-01 round11 L 7
local function checkPropsBrand(flattened: any, brandNameOf: (any) -> string?)
	local brand = brandNameOf(flattened)
	if brand ~= nil then
		Err.errorBefore(propsNotPlainMessage(brand), SURFACE) -- error-code: via propsNotPlainMessage
	end
end

-- The `Processed*` nop terminal (ProcessedModifier / ProcessedPreRef / ProcessedPostRef):
-- matches the sentinel by identity anywhere
-- (it only ever sits at array positions), registers the position out of the order math and retracts
-- with `Void` - flatten / the pre-pass fire already happened, nothing to undo. One factory for the
-- three; these are the drive's own sentinels, so Dispatch registers them itself.
-- Ref: 2026-10-01 H-35 Q3 5) modifier-plan.md ref-plan.md
local function addProcessedHandler(dispatch: Dispatch, bookkeeping: QuadTypes.Bookkeeping, name: string, sent: any)
	dispatch.addHandler({
		name = name,
		isHandlable = function(_inst: any, _k: any, v: any): boolean
			return v == sent
		end,
		priority = HANDLER_PRIORITY_HIGH, -- very high, the same band as NoneHandler
		process = function(inst: any, k: any, _v: any, _index: number): (any?, boolean) -> ()
			-- Register offsetSource first, then length 0
			-- Ref: H-35
			bookkeeping.setEmpty(inst, k, inst)
			return Void
		end,
	})
end

local function Init(module: any)
	-- {[inst(weak)] = {[k] = {[index] = {handler, retractor}}(weak value)}}
	-- The lists hold retractor closures that (transitively) capture
	-- `inst`, so holding them strongly here would make the bucket value
	-- back-reference its own weak key - a pattern that leaks 100% (no
	-- ephemerons in Luau), and Destroy calls no retract by contract. So the
	-- strong anchor is NOT chains but the instance's own gchold:
	-- `module.Backend.bindLifetime(inst, list)` on list creation ties the list's
	-- lifetime to the bind lifetime - Destroy collapses the gchold island and
	-- the whole chain graph (lists, retractors, observers, the inst userdata)
	-- becomes collectable, with retractors never called (contract kept; this
	-- is memory release, not teardown). Same medicine as the two-Relate cycle
	-- fix in `slot-plan.md` (everything weak + one anchor via bindLifetime).
	-- Consequence: any inst entering Dispatch must be claimable by the
	-- installed lifetime backend (nativeClaim'd real Instance, or the mock).
	-- Ref: H-71 H-229 slot-plan.md
	local chains = Relate()
	local handlers: { Handler } = {} -- kept sorted, higher priority first
	-- `debugOnly` handlers live in their own
	-- sorted array, never in `handlers`: `table.sort` is unstable, so inserting them there would reshuffle
	-- equal-priority PRODUCTION handlers (measured: `[AttrKey] = q.Effect(...)`
	-- flipped from the raw attribute error to `Quad0068` with debug OFF). Kept apart, `handlers` sees
	-- exactly the same insert/sort sequence as without them, so production order is unchanged.
	-- Ref: 2026-10-01 Q135 round13
	local debugHandlers: { Handler } = {}
	-- Per-key-type scan lists,
	-- each = the handlers DECLARING that `keyType` plus the undeclared ones, in the
	-- same priority order as `handlers`. Rebuilt on every addHandler (cold path).
	-- Measured without them: a 10-string-prop `Frame` element asked 22 handlers 150 times;
	-- 12 of them can only ever match number keys.
	-- Ref: 2026-09-08 H-484 Q37 round7
	-- `debugOnly`: two sets of the same three buckets: `buckets` without the `debugOnly`
	-- handlers (what production scans), `debugBuckets` with them. `getHandler` picks one by reading
	-- `module.debug` at call time (the flag is a plain field - toggling it takes effect on the next scan).
	-- Both are rebuilt here, on the cold path; the hot path pays one field read + one branch.
	type Buckets = { number: { Handler }, string: { Handler }, other: { Handler } }
	local buckets: Buckets = { number = {}, string = {}, other = {} }
	local debugBuckets: Buckets = { number = {}, string = {}, other = {} }
	local function fill(into: Buckets, list: { Handler })
		for _, h in list do
			local kt = h.keyType
			if kt == nil or kt == "number" then
				table.insert(into.number, h)
			end
			if kt == nil or kt == "string" then
				table.insert(into.string, h)
			end
			if kt == nil then
				table.insert(into.other, h)
			end
		end
	end
	-- production order merged with the debug handlers: a stable merge, so the relative order of the
	-- production handlers in debug mode is the SAME as with debug off (a debug toggle never changes
	-- which of two tied production handlers wins). On a priority tie the debug handler goes first.
	local function merged(): { Handler }
		if #debugHandlers == 0 then
			return handlers
		end
		local out: { Handler } = {}
		local i, j = 1, 1
		while i <= #handlers or j <= #debugHandlers do
			local p, d = handlers[i], debugHandlers[j]
			if d ~= nil and (p == nil or d.priority >= p.priority) then
				table.insert(out, d)
				j += 1
			else
				table.insert(out, p)
				i += 1
			end
		end
		return out
	end
	local function rebuildBuckets()
		buckets = { number = {}, string = {}, other = {} }
		debugBuckets = { number = {}, string = {}, other = {} }
		fill(buckets, handlers)
		fill(debugBuckets, merged())
	end
	-- The single exported no-op, never a fresh closure
	-- Ref: H-162
	local NOOP = Void

	-- The match-failure diagnostics (cold path) -`Dispatch/Diagnostics.luau`, pure pieces kept out of this closure
	-- Ref: H-902 round15
	local diagnostics = DiagnosticsModule(module)
	local brandNameOf, noMatchMessage = diagnostics.brandNameOf, diagnostics.noMatchMessage

	-- `release`: a PURE retract that empties
	-- the chain also drops the list from `chains` and from the inst's gchold -
	-- otherwise every fresh key (the per-object group keys `State<Attr>`
	-- emits) leaves an empty list + its key alive for the instance's lifetime
	-- (~500 B per emit). The (B) branch of `process` passes
	-- false: it reinstalls into the SAME list right after, so releasing there
	-- would cut the chain it is about to fill.
	-- Ref: 2026-09-06 H-329 X-1
	local function retractRange(inst: any, k: any, index: number, release: boolean)
		-- From index (inclusive) to the tail, retracted tail-first (deepest
		-- index first - LIFO: the shallower slot created the deeper one).
		-- Arguments are always (nil, true) here: plain retract with no
		-- follow-up - the `retracting` flag is the signal that lets
		-- nil-accepting handlers tell teardown apart from a nil VALUE.
		-- Ref: H-258
		local list: { Slot }? = chains:GetWeak(inst, k) :: any
		if list == nil then
			return
		end
		for i = #list, index, -1 do
			local slot = list[i]
			if slot == nil then
				error(
					`Quad0071 Dispatch.retractFrom: no slot at index {i} - the chain array has a hole, bookkeeping is broken`,
					1
				)
			end
			slot.retractor(nil, true)
			list[i] = nil
		end
		if release and #list == 0 then
			module.Backend.unbindLifetime(list) -- the anchor - pure GC relation, symmetric release
			chains:SetWeak(inst, k, nil)
		end
	end

	-- Public `process`/`retractFrom` with a nil inst would die in Relate
	-- (`Relate:GetWeak: inst must not be nil`) - a leaf
	-- module's name in a user message. Same gate as `drive`, nearest (direct call).
	-- Ref: 2026-09-08 H-442 H-504 K-2 round8
	local function checkInst(fnName: string, inst: any)
		if inst == nil then
			Err.errorBeforeNearest(`Quad0072 Dispatch.{fnName}: inst must not be nil`, SURFACE)
		end
	end

	-- Chain depth is a positive-integer domain like the array positions
	-- `Bookkeeping.checkPosition` guards: a fractional index would park a retractor at
	-- `list[1.5]` that no unwind ever visits, 0/negative would surface as "bookkeeping is broken",
	-- a string as a raw VM error.
	-- Ref: 2026-09-16 H-256
	local function checkIndex(fnName: string, index: any)
		if type(index) ~= "number" or index % 1 ~= 0 or index < 1 then
			Err.errorBeforeNearest(
				`Quad0073 Dispatch.{fnName}: index must be a positive integer (got {tostring(index)})`,
				SURFACE
			)
		end
	end

	-- The key half of the nil gates
	-- Ref: H-504 H-565 round11 G 3
	local function checkKey(fnName: string, k: any)
		if k == nil then
			Err.errorBeforeNearest(`Quad0074 Dispatch.{fnName}: key must not be nil`, SURFACE)
		end
	end

	-- Pure scan: first handler (in priority order) whose isHandlable accepts.
	-- Returns nil on no match - the immediate error is `process`'s job, so the
	-- failure message is only ever built there (the handler contract builds the
	-- message on match failure only). This is
	-- also the PUBLIC `getHandler`, called directly with no `process`/`retractFrom`
	-- in front of it - without its own gate, `inst`/`key = nil` would fall straight into
	-- `h.isHandlable`, and the resulting VM error would name a leaf module (e.g.
	-- `Handlers/Property.luau`) instead of quad. Same gate, same blame posture
	-- (nearest) as its siblings - no new error id, `checkInst`/`checkKey` already
	-- carry `Quad0072`/`Quad0074`. NOT covered: a non-nil `inst` shaped unlike an
	-- Instance (e.g. `{}`) still reaches `isHandlable` and can still surface a
	-- leaf-module error (e.g. `Reflection.luau`) -`process` dodges this only
	-- incidentally, via its own `bindLifetime` claim-check, which `getHandler` (a
	-- pure scan with no side effects) must not replicate; closing that gap needs a
	-- new inst-shape check, which is not added.
	-- Ref: H-603 E2 round13
	-- The one exception to "no side effects": with `module.debug` on, the scan also asks the
	-- `debugOnly` handlers, whose `isHandlable` may print a diagnostic (`DebugKeyFilter.luau`).
	-- The scan body without the gates -`process` already
	-- ran `checkInst`/`checkKey` on the same arguments, so it calls this directly; the public
	-- `getHandler` below keeps its own gates. Untagged local (no blame role).
	-- Ref: 2026-10-06 H-603 Q168 round14
	local function scanHandler(inst: any, k: any, v: any): Handler?
		local kt = type(k)
		local set = if module.debug then debugBuckets else buckets -- the one `debugOnly` branch on the hot path
		local list = if kt == "number" then set.number elseif kt == "string" then set.string else set.other
		for _, h in list do
			if h.isHandlable(inst, k, v) then
				return h
			end
		end
		return nil
	end
	local function getHandler(inst: any, k: any, v: any): Handler?
		checkInst("getHandler", inst)
		checkKey("getHandler", k)
		return scanHandler(inst, k, v)
	end

	local function retractFrom(inst: any, k: any, index: number)
		checkInst("retractFrom", inst)
		checkKey("retractFrom", k)
		checkIndex("retractFrom", index)
		retractRange(inst, k, index, true)
	end

	local function process(inst: any, k: any, v: any, index: number)
		if module.debug and index == 1 then
			checkClaimedTarget(inst, k, module.Backend.isClaimed)
		end -- debug detector 3 (file head; once per key)
		checkInst("process", inst)
		checkKey("process", k)
		checkIndex("process", index)
		-- Order matters: get the list and register it in chains BEFORE calling
		-- h.process. h.process recursing into Dispatch.process(inst,k,...,index+1)
		-- is the normal path (StateHandler/NoneHandler); if chains did not hold this
		-- list yet, the recursive call would create and store its own table, the
		-- outer call would overwrite it, and every delegated retractor below would be
		-- lost (on every first mount).
		local list: { Slot } = chains:GetWeak(inst, k) :: any
		if list == nil then
			list = {}
			-- Anchor first: the list lives exactly as long as the
			-- inst's bind lifetime (gchold), chains only holds it weakly.
			-- bindLifetime treats a value matching no known type as a pure GC
			-- relation (a confirmed contract).
			-- Ref: H-229 lifecycle-pattern.md
			module.Backend.bindLifetime(inst, list)
			chains:SetWeak(inst, k, list)
		end
		if index > #list + 1 then
			-- A gap index would park a slot no unwind ever visits (`retractRange` starts at #list)
			-- and `release and #list == 0` would then drop the list with a live retractor in it -
			-- the list must be a hole-free sequence
			-- Ref: H-256 H-564 round11 G 2 dispatch-core-plan.md
			Err.errorBeforeNearest(
				`Quad0075 Dispatch.process: index {index} would leave a gap in the chain (the chain has {#list} slots - a delegating handler passes index + 1)`,
				SURFACE
			)
		end

		local slot = list[index]
		local matched = scanHandler(inst, k, v) -- gates already ran above
		if matched == nil then
			-- Outermost scan - climbs every wrapper (drive, a
			-- delegating handler, the element pipeline) to the user's entry.
			-- Ref: H-219 H-231
			Err.errorBefore(noMatchMessage(k, v), SURFACE) -- error-code: via noMatchMessage
		end
		-- errorBefore never returns; the cast just tells the checker (field
		-- calls typed `-> never` don't narrow like the `error` builtin does)
		local h: Handler = matched :: any

		if slot ~= nil and slot.handler == h then
			-- (A) same handler - leave everything below untouched; hand the new
			-- value to the sitting retractor so it does its own transition, then
			-- replace this one slot with the fresh retractor.
			-- v is guaranteed to satisfy h.isHandlable - getHandler picked h on v.
			-- retracting=false: the same handler re-processes next,
			-- so even a nil v is a VALUE here, never a teardown signal.
			-- Ref: H-258
			slot.retractor(v, false)
			slot.retractor = NOOP -- consumed; no double call while h.process recurses
			local retractor = h.process(inst, k, v, index)
			if retractor == nil then
				-- Provider-contract violation - OUTERMOST: this fires at
				-- dispatch depth so nearest would blame `init.luau` itself (the
				-- sibling `noMatchMessage` uses errorBefore too)
				-- Ref: H-222 H-409
				Err.errorBefore(noRetractorMessage(h, k, index, retractor), SURFACE) -- error-code: via noRetractorMessage
			end
			if module.debug then
				checkRetractorShape(h, k, index, retractor)
			end
			slot.retractor = retractor
		else
			-- (B) different handler (or empty slot) - retract this slot and below,
			-- then install fresh (no release - same list).
			-- Ref: H-329
			retractRange(inst, k, index, false)
			-- Occupancy marker first: while h.process recurses, `list` must stay a
			-- hole-free sequence for `#list` to be defined (`#` on holey tables is
			-- unspecified).
			list[index] = { handler = h, retractor = NOOP }
			local retractor = h.process(inst, k, v, index)
			if retractor == nil then
				-- Outermost, as in the (A) branch
				-- Ref: H-409
				Err.errorBefore(noRetractorMessage(h, k, index, retractor), SURFACE) -- error-code: via noRetractorMessage
			end
			if module.debug then
				checkRetractorShape(h, k, index, retractor)
			end
			list[index] = { handler = h, retractor = retractor }
		end
	end
	-- NOTE: if h.process throws, the NOOP marker above stays permanently -
	-- that slot's cleanup is gone and even an explicit retract recovers nothing.
	-- Deliberately NOT wrapped in pcall (the exception-safety contract:
	-- hot path, and quad does not guarantee bookkeeping integrity after a throw).
	-- The (A)/(B) tails are intentionally left duplicated, 1:1 with the
	-- confirmed pseudocode - merging them was reviewed and
	-- declined (no measured bottleneck, and structural divergence from
	-- the confirmed shape costs more than it saves).
	-- Ref: H-103 H-226 architecture.md exception-safety contract dispatch-core-plan.md Dispatch chain

	local function addHandler(handler: Handler)
		-- Shape gate BEFORE anything reads the table -
		-- a non-table would die indexing `keyType` with a VM error, and a missing `process`
		-- would reach the setFuncLevel tagging below, whose "renamed or missing method?"
		-- diagnostic is about quad's own tables, not a provider's input.
		-- Ref: 2026-09-08 H-493 I-3
		if
			type(handler) ~= "table"
			or type(handler.isHandlable) ~= "function"
			or type(handler.process) ~= "function"
			or type(handler.priority) ~= "number"
		then
			Err.errorBeforeNearest(
				`Quad0079 Dispatch.addHandler: handler must be a table with isHandlable/process functions and a numeric priority (got {typeof(
					handler
				)})`,
				SURFACE
			)
		end
		-- Tie detection is free at registration time (the registry is sorted
		-- here, statically). No tiebreak rule is enforced - ties are usually a
		-- handler-design mistake, surfaced via debug visibility only.
		local pr = handler.priority
		if pr ~= pr or pr == math.huge or pr == -math.huge then
			-- NaN would sort anywhere and defeat the tie print (`==` false)
			-- Ref: H-568 round11 G 7
			Err.errorBeforeNearest(
				`Quad0080 Dispatch.addHandler: priority must be a finite number (got {tostring(pr)})`,
				SURFACE
			)
		end
		-- Identity dedup, like RunInit/AddPlugin/UseProvider
		-- Ref: H-568 round11 G 8
		for _, existing in handlers do
			if existing == handler then
				return
			end
		end
		for _, existing in debugHandlers do
			if existing == handler then
				return -- same identity dedup over the `debugOnly` array
			end
		end
		local kt = handler.keyType
		if kt ~= nil and kt ~= "number" and kt ~= "string" then
			-- registration gate: a typo here would silently drop the handler
			-- from every bucket - say so where the provider registered it (and before
			-- the tie print below, so a rejected handler leaves no misleading line)
			-- Ref: H-484
			Err.errorBeforeNearest(
				`Quad0081 Dispatch.addHandler: keyType must be "number", "string" or nil (got {tostring(kt)})`,
				SURFACE
			)
		end
		local fd = handler.debugOnly
		if fd ~= nil and type(fd) ~= "boolean" then
			-- same posture as Quad0081: a truthy non-boolean (`"yes"`, `1`) would
			-- otherwise silently land in the production buckets (only `== true` moves a handler out)
			Err.errorBeforeNearest(
				`Quad0266 Dispatch.addHandler: debugOnly must be a boolean or nil (got {typeof(fd)})`,
				SURFACE
			)
		end
		if module.debug then
			for _, existing in merged() do -- `debugOnly` handlers compete only in debug, and this print is debug-only too
				-- two handlers declaring DIFFERENT key types never share a bucket, so
				-- their equal priority is not a tie
				-- Ref: H-484
				local ekt = existing.keyType
				local canCompete = kt == nil or ekt == nil or kt == ekt
				if canCompete and existing.priority == handler.priority then
					debugPrint(
						`Dispatch.addHandler: handler priority tie between {describeHandler(existing)}`
							.. ` and {describeHandler(handler)}`
							.. " - ties have no defined order; offset from a HANDLER_PRIORITY_* band"
					)
					break
				end
			end
		end
		local into = if fd == true then debugHandlers else handlers
		table.insert(into, handler)
		table.sort(into, function(a: Handler, b: Handler)
			return a.priority > b.priority
		end)
		rebuildBuckets()
		-- Received closures join the surface layer at receipt time
		-- (the receiving side sets the level) so the walker sees
		-- provider frames as quad machinery, not as user code.
		-- Ref: H-231
		Err.setFuncLevel(SURFACE, handler.isHandlable)
		Err.setFuncLevel(SURFACE, handler.process)
	end

	local function listHandlers(): { Handler }
		-- Pure query - returns every registered handler in priority order (the
		-- union of the three per-key-type scan lists - a given key only
		-- ever asks the list for its `type(k)`), prints nothing; whether to
		-- display them is the caller's business.
		-- `table.clone` is shallow: only this array is a copy - the Handler tables inside
		-- it are the live registry entries, not copies (mutating a
		-- returned handler's `isHandlable` changes real dispatch behavior). Callers may
		-- read but must not write. Each handler carries the doc'd name/priority via the
		-- optional `name` contract field (absent name just shows as nil).
		-- Ref: H-214 H-484 H-602 D-8 E2 round13
		return table.clone(merged()) -- every registered handler, `debugOnly` ones included (each carries its field)
	end

	-- Length/Offset bookkeeping lives in `src/Bookkeeping.luau` (dependency {Slot, Dispatch} ->
	-- Bookkeeping); its public surface is its own namespace `module.Bookkeeping`, not re-exported here.
	-- Ref: 2026-09-15 H-277 public surface (30)
	module:RunInit(InitBookkeeping)
	local bookkeeping = module.Bookkeeping

	local function drive(inst: any, flattened: { [any]: any })
		-- A non-table props value would die inside
		-- `flatten` (`#input` / `next` - VM error blaming Dispatch/Modifier/init.luau); strict
		-- typing is the first defense, this is the untyped-caller one
		-- Ref: H-419 G-07
		if type(flattened) ~= "table" then
			Err.errorBefore(`Quad0082 Dispatch.drive: props must be a table (got {typeof(flattened)})`, SURFACE)
		end
		-- The braces-forgotten form `q.Elem "Frame" (q.Source(1))` - every sibling
		-- constructor refuses a quad value where a plain table is due, and `flattened` is always a
		-- plain Luau table. Without this the
		-- value's own fields would be dispatched: a frozen `AttrKey("x")` is `{ Name = "x" }`,
		-- which quad-roblox's Property handler would write - a silent rename.
		-- Every call pays O(1) only (a metatable, or a metatable-less base
		-- brand); the full `brandNameOf` scan is debug-only (`checkPropsBrand` above). The name in the
		-- message is still looked up here - that is the failure path.
		-- Ref: 2026-10-01 H-204 H-377 H-386 H-389 H-470 dispatch-core-plan.md
		if getmetatable(flattened) ~= nil or Brand.isPlainBranded(flattened) then
			Err.errorBefore(propsNotPlainMessage(brandNameOf(flattened) or "a table with a metatable"), SURFACE) -- error-code: via propsNotPlainMessage
		end
		if module.debug then
			checkPropsBrand(flattened, brandNameOf)
		end
		if inst == nil then
			-- Otherwise it dies in Relate with a leaf message
			-- Ref: H-442 G-12 round3
			Err.errorBefore("Quad0084 Dispatch.drive: inst must not be nil", SURFACE)
		end
		-- Pipeline stages 0) + (b) + 0) '; the (a) PreRef/PostRef pre-pass runs
		-- between the gate opening and this loop, the (c) postRefList after it.
		-- 0) batch Blocker - only when there IS an array part (otherwise
		-- every childless `Frame { Size = ... }` eagerly grows a
		-- Blocker + bk). Single generalized `for` gives array part before hash
		-- part (a language behavior base leans on by contract;
		-- spec.drive.luau measures it). Chain entry is always index 1.
		-- Ref: H-17 F-4-1
		-- 3) flatten - Modifier slots consumed in place (`ProcessedModifier`),
		-- fields merged into the hash part. Owned HERE, not by `New`: one call
		-- site serves `New` and `Claim` alike.
		-- Ref: 2026-09-04 Q4 round17
		-- Spreads are expanded FIRST (order: Spread -> Modifier -> PreRef -> body):
		-- their array values take the Spread's slot (the array
		-- length can change - so this, too, runs before the batching test), their keys fill keys still
		-- empty, and Modifier flatten then fills what remains.
		-- Ref: 2026-10-20 3.4.0 component-flatten-sugar-plan 5 (3)
		-- flatten's hash-part walk also carries the array-key domain check
		-- (`Quad0085`) - no separate full pass here.
		-- Ref: 2026-10-02 H-495
		expandSpreads(flattened, module.debug)
		flatten(flattened)
		local batching = flattened[1] ~= nil
		local blocker = if batching then bookkeeping._getBlocker(inst) else nil
		if blocker then
			blocker:On()
		end
		-- (a): PreRef fires here (hoisted, index order), PostRef is
		-- collected; both slots become `Processed*Ref` so the array stays
		-- hole-free for the body loop (Dispatch/RefPrePass.luau). AFTER the gate opens
		-- (canon 0) -> (a)): a PreRef callback that touches this inst's
		-- bookkeeping must be absorbed like everything else in the batch
		-- (before the gate it would crash in recompute).
		-- Ref: M8 2)
		local postRefList = RefPrePass.prePass(inst, flattened)
		for k, v in flattened do
			process(inst, k, v, 1)
		end
		-- (c): PostRef fires after the body loop, BEFORE the batch
		-- closes - the gate is still on, so a callback's `slot:Add`-style
		-- mutation is absorbed and the single recompute below catches up
		-- (OffWithoutEmit comes after the post-pass; pipeline (c) precedes 0) ').
		-- Every child of this instance is already placed physically by its handler.
		-- Ref: H-17 M8 2) bind-system-plan.md ref-plan.md PostRef
		if postRefList then
			RefPrePass.firePostRefs(inst, postRefList)
		end
		-- 0) ' close the batch once, after everything - then exactly one
		-- recompute, itself gated against reentry.
		-- Ref: H-119
		if blocker then
			blocker:OffWithoutEmit()
			local bk = bookkeeping.getBookkeeping(inst)
			if not bk.recomputeBlocker.Blocking then
				bookkeeping._recompute(inst, bk)
			end
		end
	end

	-- Assembled with the declared type so luau-analyze checks this producer
	-- surface against `quad-types` (a bare `:: any` table would leave the
	-- producing side unchecked against drift).
	-- Ref: H-25 H-227
	local Dispatch: Dispatch = {
		getHandler = getHandler,
		process = process,
		retractFrom = retractFrom,
		addHandler = addHandler,
		listHandlers = listHandlers,
		drive = drive,
		HANDLER_PRIORITY_HIGH = HANDLER_PRIORITY_HIGH,
		HANDLER_PRIORITY_NORMAL = HANDLER_PRIORITY_NORMAL,
		HANDLER_PRIORITY_LOW = HANDLER_PRIORITY_LOW,
		HANDLER_PRIORITY_FALLBACK = HANDLER_PRIORITY_FALLBACK,
	}

	-- The public surface joins the tag layer - the walker's boundary.
	-- Tag by iterating the assembled surface itself - a hand-written
	-- list here would duplicate the table above and could silently drift
	-- (a missed entry degrades blame with nothing failing).
	-- Ref: H-231 H-242
	for _, v in Dispatch :: { [string]: any } do
		if type(v) == "function" then
			Err.setFuncLevel(SURFACE, v)
		end
	end

	-- Dispatch's own terminals only - nothing here knows a core value type, so Dispatch never
	-- depends on the core objects.
	-- Ref: 2026-10-01
	-- NilHandler - the one place a real `nil` at an array position (an empty seat, not an
	-- object: `State<Slot|nil>` must work without forcing `None`; hash-key `nil` belongs to that key's
	-- own handler) is registered out of the order math. Mounts nothing: `setEmpty(inst, k)` =
	-- offsetSource None -> length 0 (release-order contract). Terminal handlers register
	-- without exception - this one IS that registration. Constant length -> no `element` argument.
	-- Ref: H-39 M3 3
	Dispatch.addHandler({
		name = "NilHandler",
		-- Only number keys can match (isHandlable checks it too)
		-- Ref: H-484
		keyType = "number",
		isHandlable = function(_inst: any, k: any, v: any): boolean
			return type(k) == "number" and v == nil
		end,
		priority = HANDLER_PRIORITY_HIGH,
		process = function(inst: any, k: any, _v: any, _index: number): (any?, boolean) -> ()
			-- no recursion - already nil, nothing further to hand down
			bookkeeping.setEmpty(inst, k)
			return Void
		end,
	})
	-- The nop terminals of drive's own pre-passes
	-- Ref: H-35 M7 2) M8 2) ref-plan.md
	addProcessedHandler(Dispatch, bookkeeping, "ProcessedModifierHandler", ProcessedModifier)
	addProcessedHandler(Dispatch, bookkeeping, "ProcessedPreRefHandler", RefPrePass.ProcessedPreRef)
	addProcessedHandler(Dispatch, bookkeeping, "ProcessedPostRefHandler", RefPrePass.ProcessedPostRef)
	-- Everything else is registered by the module that OWNS the value type -
	-- each pulls InitDispatch via RunInit and calls addHandler in its own Init (what knows an object
	-- is where that object is declared): NoneHandler by `None.luau`, StateHandler by `State.luau`,
	-- leaf handlers and guards by Observer/Effect/Ref/Slot/Tag/Attr.
	-- Ref: 2026-10-01 H-278

	module.Dispatch = Dispatch
end

return Init
