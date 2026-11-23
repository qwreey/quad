--!strict
--[[
	Observer - the leaf subscriber a `State` fires, and the owner of the two
	global subscription registries (`Subscribed` strong / `WeakSubscribed`
	weak-key) that `Effect.luau` shares.

	Assembly: `Observer.Init(module)` builds one implementation (and
	one registry pair) per quad instance; the lifetime gates are read as
	`module.Backend.canExecute(self)` / `module.Backend.canBound(self)` AT CALL TIME - never
	captured at init, the backend overwrites those fields after `New()`.
	`State.luau` reaches the constructor through `implFor(module)`.
	Ref: H-99 H-174

	The design:
	  - the propagation loop: `Observer:_receive(from)` (`canExecute` -> `fn(self._state, self, from)`,
	    else hold `_rerunRequired = true` - the install window too),
	    `Observer:_catchUp()` (the ONLY place a held change is replayed - with
	    `from = nil`), `State:Observer(fn)` constructor ORDER (join `_subs` ->
	    one install run, no install re-run loop), `observer._state`
	    strong ref (`_hold` equivalent); `state:Observer(fn)` fires once on
	    registration, `fn(targetState, self, emitFrom?)` - `nil` means
	    "no source: install or catch-up, read the value"; no-arg
	    `state:Observer()` = always-observe utility.
	    Ref: 2026-10-01 H-110 H-159 H-164 Q73 round13 3', source-state-plan.md (propagation loop, state:Observer)
	  - the global path: the four entry
	    points - `WeakSubscribe` is the primitive (sets `.Subscribed = true`
	    too), `Subscribe` is INLINED (no delegation),
	    `WeakUnsubscribe` is lenient except when a strong keep
	    exists, `Unsubscribe` is strict and clears both tables. The two
	    Subscribe entries each run their own `canBound` gate once; every entry
	    raises through the error namespace (`errorBeforeNearest`) so the blame
	    lands on the user's call.
	    Ref: H-104 H-111 H-133 H-149 H-231 lifecycle-pattern.md (2)

	An Observer is NOT an `Epoch`; it forwards the source it received. Its one
	piece of bookkeeping is `_seenRevision` - the same
	"revision this handle last ran on" record Effect keeps per dep in its
	`_epochs` map, as one number because an Observer watches one node, and
	compared only for a Source (a derived target is outside it - see `run`).
	`Effect` does NOT reuse these bodies (heterogeneous types share no body) -
	the two follow one protocol with their own bodies.
	Ref: Q109 round13 3', conventions.md design principles
]]

local Brand = require("./Brand")
local DebugKeyFilter = require("./DebugKeyFilter")
local ImplRegistry = require("./ImplRegistry")
local Err = require("./ErrorNamespace")
local Relate = require("./Relate")
local Void = require("./Void")
local InitDispatch = require("./Dispatch")
local ModuleIdentity = require("./ModuleIdentity")
local QuadTypes = require("../luau_packages/quad_types")
local debugPrint = require("./DebugPrint") -- `q.debug` diagnostics (prefix + one channel)
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

local ObserverBrand = Brand.ObserverBrand
local BindableBrand = Brand.BindableBrand

local WEAK_KEY_MT = { __mode = "k" }

-- debug-only checks (the debug layer; kept out of the logic below)
-- An Observer is a final consumer - setting OTHER targets is normal, but
-- feeding its own upstream (the State it watches, or anything upstream of it) directly or indirectly is
-- undefined; only an Effect's own-dep Set
-- is defined (its deferred re-run untangles the wave). The visible symptom: a delivery this handle can
-- run arrives while its own fn is still running - the run would nest. With `q.debug` on, that prints
-- one line per Observer (weak) and the run goes on unchanged. `_running` alone is not the signal: an fn
-- that THREW leaves it up for good (no pcall - the exception-safety contract), so the probe also asks
-- whether `fn` really has a frame on the call stack (the stack unwinds by itself). Handles quad creates
-- for its own bookkeeping (Slot position math, `:List`'s data Observer, the per-position length
-- Observers) are born with `_internal = true` through `State:_internalObserver` - set BEFORE the install
-- run, so the install window is skipped too - and are not user code.
-- StateHandler's Observer (a State placed in props) is NOT internal: its fn is quad's dispatch of the
-- State's value, but under it run Ref/Tween callbacks, hooks and the engine's synchronous signals - a
-- write back to that State from there is the same feedback, so the message names that case too (the
-- defined paths among them are the registered re-entry frames below).
-- Ref: 2026-10-01 2026-10-06 Q174 round14, architecture.md debug layer, source-state-plan.md (Compute purity)
--
-- A nested delivery that came THROUGH the Slot bookkeeping is skipped too (a callback watching a
-- Slot's `Offset`/`Length` that CRUDs a Slot so the value moves again is not State
-- feedback - the loop goes through the position math, which re-runs until it settles; the user cannot see
-- it as feedback without knowing Slot internals). Walking out from the innermost frame, meeting the
-- bookkeeping's `recompute` before this handle's `fn` means the change was routed by the bookkeeping; so does
-- `setOffsetSource` (the mount/re-seat write - an Extract + Add of the watched Slot reaches
-- the Offset Source there, not through `recompute`), for the nearest Observer outside it (see below).
-- Ref: 2026-10-01 H-886 round14
--
-- A provider's DEFINED re-entry frame stops the walk the
-- same way: base cannot name a provider's functions, so a provider puts the one function that calls such a
-- callback into the module's private `_reentryFrames` set (made in `Init` below; debug-only - read nowhere
-- else, no public surface). Registered by quad-roblox: the Property handler's function that calls
-- a Tween's `Completed` (the next tween is chained from `Completed`, synchronously on a snap)
-- - `Started`/`Cancelled` are called from other frames, so a write back from them is still reported;
-- and the OnChange handler's function the engine's changed
-- signal calls the `OnChange`/`q.Out` callback through - the engine round trip `docs/reference/core/05` defines
-- as normal (under Immediate signals it comes back synchronously inside the dispatch). A registered function is
-- called through a table field so `-O2` cannot inline it away (the frame would vanish from the stack).
-- Ref: 2026-10-06 Q163 Q164 (a') Q174 (b) round14
--
-- What a registered frame (or `setOffsetSource`) exempts is the ONE
-- handle that called it - the NEAREST Observer fn outside it (for a
-- Tween's `Completed` / an OnChange round trip, the StateHandler Observer dispatching that value; for a re-seat,
-- the Offset callback doing the Extract + Add). The walk does not end there, so a user Observer whose fn sits
-- further out (O sets S2 -> S2's snap Tween `Completed` writes O's upstream S) is still reported: the walk
-- goes on past that nearest Observer: if it is this handle the change is the defined one (false); if not, this
-- handle's fn further out is a real loop. `recompute` still ends the walk: the position math runs inside quad's
-- own per-position length Observers, so "the nearest Observer" there is internal, not the CRUDing callback.
-- An Observer fn frame is recognised the way this walk finds this handle's own: by the frame that called it -
-- one of `runners` (the private `run` below, or the three Impl entries that call it, should `-O2` inline it).
-- Ref: 2026-10-06 round14 code-review 1
local function fedBackDirectly(
	fn: any,
	recompute: any,
	setOffsetSource: any,
	frames: { [any]: true },
	runners: { [any]: true }
): boolean
	local exempt = false -- a defined re-entry frame was passed; the nearest Observer fn outside it is exempt
	local level = 1
	while true do
		local f = debug.info(level, "f")
		if f == nil or f == recompute then
			return false
		end
		if f == fn then
			return not exempt -- exempt: this handle is the one that called the defined frame
		end
		if f == setOffsetSource or frames[f] then
			exempt = true
		elseif exempt and runners[debug.info(level + 1, "f")] then
			exempt = false -- another Observer's fn: the exemption was its own; keep looking for this handle's fn
		end
		level += 1
	end
end

-- Asked on BOTH delivery branches: the run branch (the delivery would nest) and the held
-- branch (the handle cannot execute yet - the install window: an install fn that writes its
-- own upstream once and stops would otherwise print nothing).
-- Ref: 2026-10-06 round14 debug detector 1
local function checkUpstreamFeedback(observer: any, warned: { [any]: true }, module: any, runners: { [any]: true })
	local bookkeeping = module.Bookkeeping
	if
		observer._running
		and not observer._internal
		and warned[observer] == nil
		and fedBackDirectly(
			observer.fn,
			bookkeeping._recompute,
			bookkeeping.setOffsetSource,
			module._reentryFrames,
			runners
		)
	then
		warned[observer] = true
		debugPrint(
			"Observer: a change reached this Observer while its own fn was running - the fn (for a State placed in props: quad's dispatch of its value, with the callbacks and engine signals it set off) fed its own upstream, directly or through other handles (undefined; set other targets, or use an Effect for a self-correcting write)"
		)
	end
end

-- One implementation (and registry pair) per quad instance;
-- storage scheme in `ImplRegistry.luau`.
-- Ref: H-174
local implsOf = ImplRegistry.implsOf

local function createImpl(module: any)
	local Impl = {}
	Impl.__index = Impl
	-- `ObserverMarker` (quad-types) - the type promises the marker, so the value carries it;
	-- read through `__index`, zero per-instance slots. Identity stays the brand - the field is
	-- the input-position type's evidence (Tag/Attr/Observer/Effect use markers like State/Slot).
	-- Ref: 2026-09-07 H-300 typing-limits 8.11
	Impl.__quadObserver = true
	Impl._moduleIdentity = module.moduleIdentity -- cross-instance guard token (`ModuleIdentity.luau`), read via `__index`

	-- Registries - owned here, shared with `Effect.luau`. Per quad
	-- instance because the gates that read `.Subscribed` are per instance.
	-- Ref: H-99
	local Subscribed = {} :: { [any]: true } -- strong: keeps the handle alive
	local WeakSubscribed = setmetatable({}, WEAK_KEY_MT) :: { [any]: true } -- membership only
	Impl._Subscribed = Subscribed
	Impl._WeakSubscribed = WeakSubscribed
	-- `__tostring`: strong / weak / none, from the registries
	-- Ref: 2026-09-08 advisory recommendation 1
	local function subscriptionOf(self: any): string
		return if Subscribed[self] then "subscribed" elseif WeakSubscribed[self] then "weak" else "unsubscribed"
	end
	Impl._subscriptionOf = subscriptionOf
	function Impl.__tostring(self: any): string
		return `Observer({subscriptionOf(self)})`
	end

	-- EmitReceive
	-- A delivery runs fn in place when the handle can execute, and is HELD otherwise
	-- (`_rerunRequired` - replayed once on the next bind/subscribe). The install window is such
	-- a state (a new handle is neither bound nor subscribed): a change arriving while the install
	-- fn runs is held, not re-run there - the install run need not keep receiving changes, a
	-- pending hold is enough. Only the fn itself (or what it sets off) can cause such a change -
	-- feeding its own upstream, undefined for an Observer.
	--
	-- `_seenRevision`: the Source revision this handle last ran on -
	-- the SAME record Effect keeps per dep in its `_epochs` map (`Sync` before fn, `Update` on delivery),
	-- specialised to one number because an Observer watches exactly one node. Stamped at every fn start
	-- (`rawget` - nil for a derived State). A derived target is outside this record: a handle revived
	-- mid-wave or a nested wave (C6 shape) can run twice with the same value - its emit map
	-- filters at the node's entry, not the outer snapshot walk (measured on the mock; Effect's map
	-- keys the source and so filters the nested case, both double on revive).
	-- Ref: 2026-09-30 2026-10-01 H-159 Q109 round13 3'
	local function run(self: any, from: any)
		-- fn may not change its own lifecycle (symmetric with Effect). An fn that throws leaves the
		-- flag set - NOT "dead": `_receive` does not read it, so the Observer keeps firing (self-healing);
		-- what the stuck flag blocks is (re)subscribing and (re)binding (`_assertBindable`).
		-- Save/restore, not true/false: only a NESTED run (the fn fed its own upstream -
		-- undefined) can tell the two apart; kept because it costs nothing, it does not defend that UB
		-- input and is no contract.
		-- Ref: H-147 H-183 H-332 H-445 H-545 Q63 round11
		local outer = self._running
		self._running = true
		self._seenRevision = rawget(self._state, "Revision") -- nil for a derived State
		self.fn(self._state, self, from)
		self._running = outer
	end

	-- The frames that call an Observer's fn (debug feedback check, `fedBackDirectly`): `run`, and the three
	-- entries that call it, standing in for it should `-O2` inline it (Impl fields are called through the
	-- table, so they keep their frames). Filled below once the entries exist; read only under `q.debug`.
	local runners: { [any]: true } = { [run] = true }
	local debugWarned: { [any]: true } = setmetatable({}, WEAK_KEY_MT) :: any
	function Impl._receive(self: any, from: any)
		-- a direct Source delivery whose revision this handle already ran on (a catch-up or a nested
		-- run in the same wave read it) is not a new change - skip (Effect: `_epochs:Update` false). Only
		-- `from == _state` (a Source) - see the derived-target limit at `run`; a gate batch (an
		-- EpochSet) is never skipped.
		-- Ref: Q109
		if from == self._state and self._seenRevision == from.Revision then -- only a Source emits itself as `from`
			return
		end
		if module.debug then
			checkUpstreamFeedback(self, debugWarned, module, runners)
		end
		if module.Backend.canExecute(self) then -- read at fire time
			run(self, from)
		else
			self._rerunRequired = true -- change before binding (or in the install window) is held - replayed once when bound
		end
	end

	-- Catch-up: bind/subscribe replays a held change once, with no source.
	-- The only caller set: `bindLifetime` (through `_afterBind`), `Subscribe`, `WeakSubscribe`.
	function Impl._catchUp(self: any)
		if self._rerunRequired then
			self._rerunRequired = false
			run(self, nil)
		end
	end

	-- `bindLifetime` asks this BEFORE committing the binding - a refusal
	-- must not leave a half-bound handle. Blame: OUTERMOST - the
	-- only in-tree chain is leaf `process` (tagged) -> `bindLifetime` (tagged by the
	-- backend) -> here, so "nearest" would stop at `bindLifetime` and blame
	-- `Observer.luau`; outermost reaches the user's entry (the user's call site),
	-- the lesson for a tagged intermediate frame.
	-- Ref: H-184 H-378 H-384 effect-plan.md (pseudocode)
	function Impl._assertBindable(self: any)
		if self._running then
			Err.errorBefore(
				"Quad0087 Observer: cannot bind an Observer from inside its own fn (or after its fn threw - a throw leaves the in-run flag up)", -- error-code: shared
				SURFACE
			)
		end
	end

	-- lifetime hooks (`BindableBrand`)
	-- `bindLifetime` knows no Observer: it calls `_assertBindable` (above, before the commit) and this
	-- one (after the commit) on any `BindableBrand` member. Observer's own body - Effect has its own
	-- (heterogeneous types share no body). No `_beforeUnbind`: unbinding an
	-- Observer has nothing of its own to tear down, so `unbindLifetime` skips it.
	-- Ref: 2026-10-01 H-144 backlog/bindable-brand-publication.md
	function Impl._afterBind(self: any, _inst: any)
		self:_catchUp() -- one catch-up for emits held before binding
	end

	-- four entry points (lifecycle-pattern (2))
	-- Ref: H-111 H-147 H-159 H-183
	function Impl.WeakSubscribe(self: any): any
		if self._running then
			Err.errorBeforeNearest(
				"Quad0088 Observer: cannot change subscription from inside its own fn (or after its fn threw - a throw leaves the in-run flag up)", -- error-code: shared
				SURFACE
			)
		end
		if not module.Backend.canBound(self) then -- same gate as bindLifetime (shared isBoundAlive)
			Err.errorBeforeNearest( -- error-code: inline if
				if self.Subscribed
					then "Quad0089 Observer: already subscribed" -- error-code: shared
					else "Quad0230 Observer: already bound to an Instance", -- error-code: shared
				SURFACE
			)
		end
		self.Subscribed = true -- the weak path raises the flag too
		WeakSubscribed[self] = true
		self:_catchUp() -- held change once, symmetric with bind
		return self
	end

	-- the two UNsubscribe entries are not gated on `_running` - an fn that threw leaves the
	-- flag up forever, and a strongly subscribed handle could then never be released
	-- (module-lifetime keep of the handle and its `_state`). Releasing runs no fn, so the
	-- reentrancy the gate exists for stays closed.
	-- Ref: 2026-09-18 H-183 Q63 (b) round11
	function Impl.WeakUnsubscribe(self: any): any
		-- A strong keep left behind would make a half-released, never-GC'd handle: fail fast.
		if Subscribed[self] ~= nil then
			Err.errorBeforeNearest("Quad0092 Observer: subscribed strongly; use :Unsubscribe()", SURFACE) -- error-code: shared
		end
		-- that is the whole guard - never subscribed / already weakly released pass silently.
		-- Ref: H-133
		WeakSubscribed[self] = nil
		self.Subscribed = false
		return self
	end

	function Impl.Subscribe(self: any): any
		if self._running then
			Err.errorBeforeNearest(
				"Quad0088 Observer: cannot change subscription from inside its own fn (or after its fn threw - a throw leaves the in-run flag up)", -- error-code: shared
				SURFACE
			)
		end
		-- NOT delegated to WeakSubscribe - level 2 must point at the user's call,
		-- and colon delegation would resolve to a subtype's override.
		-- Ref: H-149
		if not module.Backend.canBound(self) then
			Err.errorBeforeNearest( -- error-code: inline if
				if self.Subscribed
					then "Quad0089 Observer: already subscribed" -- error-code: shared
					else "Quad0230 Observer: already bound to an Instance", -- error-code: shared
				SURFACE
			)
		end
		self.Subscribed = true
		WeakSubscribed[self] = true
		Subscribed[self] = true -- just one more layer: the strong keep
		self:_catchUp()
		return self
	end

	function Impl.Unsubscribe(self: any): any -- no `_running` gate - see WeakUnsubscribe
		-- Symmetric with WeakUnsubscribe's guard: release through the path you subscribed by.
		if Subscribed[self] == nil then
			Err.errorBeforeNearest(
				"Quad0093 Observer: only a strongly subscribed Observer can be released with :Unsubscribe() - a weakly subscribed one must be released with :WeakUnsubscribe(), and one held only by a seat must be released by clearing that seat", -- error-code: shared
				SURFACE
			)
		end
		Subscribed[self] = nil
		WeakSubscribed[self] = nil -- both tables, directly (no delegation)
		self.Subscribed = false
		return self
	end

	-- constructor - called by `State:Observer(fn)`; ORDER IS THE CONTRACT
	local function alwaysObserve(targetState: any)
		targetState:Get() -- no-arg `state:Observer()` = "always observe" utility
	end

	-- `internal` (private - only `State:_internalObserver`): quad's own bookkeeping handle, marked before
	-- the install run so the upstream-feedback debug check skips its install window too.
	-- Ref: round14
	function Impl.new(state: any, fn: any, internal: true?): any
		local o: any = setmetatable({
			fn = fn or alwaysObserve,
			_internal = internal, -- nil for every user handle (no slot)
			_state = state, -- strong: the handle holds its upstream (`_hold` equivalent)
			_rerunRequired = false, -- one meaning: "a change arrived while unexecutable" (held; not seeded)
			_seenRevision = false, -- the Source revision at this handle's last fn start (Effect's `_epochs` entry)
			_running = false, -- raised around every fn run; the subscribe entries + `_assertBindable` refuse while up (releasing passes)
			Subscribed = false, -- the shared flag both handle types carry
		}, Impl)
		ObserverBrand:Register(o)
		BindableBrand:Register(o) -- lifetime hooks + `Subscribed` (`LifetimeHandle.luau`)
		-- join FIRST, then the install run - an emit inside
		-- the install window (fn's own Set, or anyone else's) lands in `_receive` and is held
		-- (`_rerunRequired`) for the first bind/subscribe; firing before joining would lose it (a set of
		-- its own state, at the first run or any other, may run fn again). No re-run inside the
		-- install itself. An install fn that throws leaves the handle in
		-- `_subs` (weak-keyed - it goes with the handle) with `_running` up, so (re)subscribe/bind are
		-- refused and later deliveries are only held: it never runs.
		-- Ref: 2026-09-30 2026-10-01 H-110 H-111 H-183 Q63 (b) Q73 (a) Q109 round13 3'
		state._subs[o] = true
		run(o, nil)
		return o
	end

	runners[Impl._receive] = true
	runners[Impl._catchUp] = true
	runners[Impl.new] = true

	-- public surface joins the shared error-namespace tag layer
	-- Ref: H-231
	Err.setFuncLevel(SURFACE, Impl.WeakSubscribe, Impl.WeakUnsubscribe, Impl.Subscribe, Impl.Unsubscribe)

	return Impl
end

-- Dispatch-side registrations for the Observer VALUE: each object is known where it is declared
-- (None.luau/State.luau register NoneHandler/StateHandler the same way; Dispatch keeps only
-- NilHandler and the Processed* terminals). Two handlers:
--   - ObserverLeafHandler (HIGH - dispatch skeleton band): children-array
--     leaf binding. Body 1:1 with the Observer/Effect leaf dedup (array
--     position registration, `old ~= v` dedup via a weak Relate, load-bearing).
--     One handler per owning module - the two value spaces are disjoint, so the
--     per-module dedup relate is equivalent.
--   - ObserverStringKeyDebugFilter (`debugOnly`, NORMAL + 2 - `DebugKeyFilter.luau`): with `q.debug`
--     on, warns when an Observer sits at a string key naming a property (the Property handler takes
--     it before the FALLBACK guard below can); answers false, so dispatch is unchanged.
--   - ObserverDynamicPathGuard (FALLBACK - override-able): a named-slot
--     Observer is a type-bypass mistake; the message is
--     raised via the outermost scan (`errorBefore` -
--     same reasoning as match failure).
-- Ref: 2026-08-18 2026-10-01 H-39 H-71 H-219 H-266 H-278 source-state-plan.md (Observer/Effect leaf dedup)
local function registerDispatchHandlers(module: any)
	module:RunInit(InitDispatch) -- idempotent pull
	local dispatch: QuadTypes.Dispatch = module.Dispatch
	-- (inst, k) -> last bound observer. Weak value: the observer's fn
	-- may capture inst; v is strongly held by gchold while bound, so the entry
	-- cannot fall out early during the window dedup matters in.
	-- Ref: H-71 H-174
	local relate = Relate()

	dispatch.addHandler({
		name = "ObserverLeafHandler",
		keyType = "number", -- only number keys can match (isHandlable checks it too)
		isHandlable = function(_inst: any, k: any, v: any): boolean
			-- k type check is mandatory - without it this handler outmatches
			-- the named-slot guard below and it becomes dead code
			return type(k) == "number" and Brand.isObserver(v)
		end,
		priority = dispatch.HANDLER_PRIORITY_HIGH,
		process = function(inst: any, k: any, v: any, _index: number): (any?, boolean) -> ()
			-- terminal handlers register their array position - this
			-- leaf contributes no physical element, so the pair is None/0.
			-- Ref: H-39 H-484
			module.Bookkeeping.setEmpty(inst, k) -- one shared body: Bookkeeping `setEmpty`

			ModuleIdentity.assertOwnAtDispatch(module, v, "Observer") -- another instance's handle would never run here
			local old = relate:GetWeak(inst, k) -- read Weak to match the SetWeak write
			if old ~= v then
				module.Backend.bindLifetime(inst, v)
			end
			relate:SetWeak(inst, k, v)
			return function(nextValue: any?, _retracting: boolean)
				if nextValue ~= v then
					module.Backend.unbindLifetime(v)
					-- Clear only when we actually stand down - unconditional
					-- clearing would kill the dedup on spurious re-emits
					-- (nextValue == v), the exact RefLeafHandler bug.
					if relate:GetWeak(inst, k) == v then
						relate:SetWeak(inst, k, nil)
					end
				end
			end
		end,
	})
	dispatch.addHandler({
		name = "ObserverDynamicPathGuard",
		isHandlable = function(_inst: any, _k: any, v: any): boolean
			return Brand.isObserver(v)
		end,
		priority = dispatch.HANDLER_PRIORITY_FALLBACK,
		process = function(_inst: any, k: any, _v: any, _index: number): (any?, boolean) -> ()
			Err.errorBefore(`Quad0068 Observer: must be an array item, not the value of a {typeof(k)} key`, SURFACE) -- error-code: shared
			return Void -- unreachable; keeps the contract type
		end,
	})
	DebugKeyFilter.register(dispatch, "ObserverStringKeyDebugFilter", function(v: any): string?
		return if Brand.isObserver(v) then "Observer" else nil
	end)
end

local function Init(module: any)
	-- the defined re-entry frame set the debug feedback check reads (`fedBackDirectly` above) - private,
	-- per module instance; a provider adds `module._reentryFrames[fn] = true` at install
	module._reentryFrames = {} :: { [any]: true }
	implsOf(module).Observer = createImpl(module)
	registerDispatchHandlers(module)
end

local function implFor(module: any)
	local impl = implsOf(module).Observer
	if impl == nil then
		error("Quad0117 Observer: Observer.Init(module) has not run for this quad instance", 1) -- invariant; callers pull it in first
	end
	return impl
end

return {
	Init = Init,
	implFor = implFor,
}
