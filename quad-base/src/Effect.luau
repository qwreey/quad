--!strict
--[[
	Effect - a leaf consumer with several dependencies (`State`/`Source`/`Ref`)
	and a cleanup contract. `Effect(fn, ...deps)`; `fn(self) -> ...cleanup`.
	The design (effect-plan):
	  - Structure: the strong owner is ALWAYS the Effect (`_deps` map);
	    registrations at the deps are weak (`ref:WeakCallback`, the dep's
	    weak-keyed `_subs`); the single fire gate is `canExecute`.
	  - Constructor: deps validated once (`select("#")`, nil -> error,
	    non State/Source/Ref -> error, duplicates ignored); a State/Source
	    dep's `_subs` holds the Effect itself (`_receive` - no internal Observer),
	    a Ref dep keeps `onRefFire(_, ref)`; `_receive`: `_epochs:Update(from)` ->
	    `Rerun` (the one other writer is the pre-fn `Sync` of direct
	    Epoch deps in `rawRerun`; no `_blocker`); `_epochs`
	    NOT seeded (see the constructor); install = `_rerunRequired = true` +
	    `rawRerun(self, true)`.
	  - `_bindDestroying(inst)` (no guard of its own - the `isRunning` check is
	    `_assertBindable`, asked by `bindLifetime` before it commits; `_unbindDestroying` first;
	    injected `onDestroying(inst, fn)`; replay once if `_rerunRequired`),
	    `_unbindDestroying()` (idempotent), `_consumeCleanup()` (read -> clear ->
	    `_rerunRequired = true` -> run under `_cleanupRunning`).
	    `bindLifetime`/`unbindLifetime` reach the first two through the
	    `BindableBrand` hooks `_afterBind(inst)`/`_beforeUnbind()`.
	  - `rawRerun(self, force)` + public `Rerun()`: re-entrancy is deferred
	    (`_pending`), an unexecutable state HOLDS the request, the
	    loop has no death judgement; errors leave `_running` /
	    `_cleanupRunning` set - that Effect is dead, by contract.
	  - `Effect:Subscribe()`: four entry points of its OWN (not
	    Observer's bodies), first line `isRunning` guard,
	    `resubscribeTail` replays a held change after registration,
	    `Unsubscribe` consumes the cleanup.
	Ref: 2026-09-30 2026-10-01 H-70 H-107 H-144 H-147 H-150 H-151 H-159 H-160 Q109 round13 3', effect-plan.md (structure, constructor pseudocode, Effect:Subscribe)

	State table - the five flags read together (the bodies below carry the why, line by line).
	R `_running`, P `_pending`, C `_cleanupRunning`, D `_dying`, H `_rerunRequired` (the hold);
	"executable" is `module.Backend.canExecute(self)`, skipped only by the constructor's forced install.

	  event                       | when                          | does
	  ----------------------------+-------------------------------+------------------------------------------------
	  rawRerun (Rerun, _receive)  | R up                          | P = true - the running loop goes round again
	                              | C up, D up, or not executable | H = true - held, replayed once by bind/subscribe
	                              | otherwise                     | R up; repeat { consume cleanup; lost executability?
	                              |                               |   -> P down, stop; P down, H down; fn; store its
	                              |                               |   cleanup; lost executability? -> consume it, P down,
	                              |                               |   stop } while P; R down
	  fn or cleanup throws        |                               | R (or C) stays up: dead by contract - bind/subscribe
	                              |                               |   refuse (Quad0087/0088), unsubscribe still passes
	  _consumeCleanup             |                               | H = true; run the cleanup (if any) under C, arg = D
	  Destroying callback         | its binding is still current  | D = true; drop the connection; consume the cleanup
	  bind (_bindDestroying)      |                               | D = false; reconnect; H up -> Rerun
	  WeakSubscribe / Subscribe   | R or C up -> error             | D = false; drop a stale connection; H up -> Rerun
	  Unsubscribe                 | strong keep present           | consume the cleanup (the last one, exactly once)
	  constructor                 |                               | H = true; rawRerun(force = true)
	H goes down in one place only: right before fn runs.
	Ref: H-911

	Assembly: `Effect.Init(module)` - gates (`module.Backend.canExecute` /
	`module.Backend.canBound`) and the injected `module.Backend.onDestroying` are read at call
	time; the registries come from `Observer.luau`, pulled in with
	`module:RunInit(Observer.Init)` (idempotent).
	Ref: H-99 H-174
]]

local Brand = require("./Brand")
local DebugKeyFilter = require("./DebugKeyFilter")
local EpochMap = require("./EpochMap")
local Err = require("./ErrorNamespace")
local QuadTypes = require("../luau_packages/quad_types")
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE
local ImplRegistry = require("./ImplRegistry")
local Observer = require("./Observer")
local Relate = require("./Relate")
local Void = require("./Void")
local InitDispatch = require("./Dispatch")
local ModuleIdentity = require("./ModuleIdentity")

local EffectBrand = Brand.EffectBrand
local BindableBrand = Brand.BindableBrand
local isState = Brand.isState
local isSource = Brand.isSource
local isRef = Brand.isRef
local isEpoch = Brand.isEpoch

-- One implementation per quad instance; storage scheme in `ImplRegistry.luau`.
local implsOf = ImplRegistry.implsOf

-- re-run loop limit (always on - not a debug-layer check)
-- `rawRerun`'s deferred re-run loop is capped. An fn that keeps setting
-- one of its own deps never settles, and since a Source propagates even an equal value an
-- unconditional `Set` is enough (install or not - the re-run is deferred, never nested, so no stack
-- overflow would ever stop it). Like React/Vue/Svelte's effect re-run limits, the loop counts in a
-- local and raises past this generous limit; below it the deferred re-run is the defined behaviour.
-- Ref: 2026-10-01 H-68
local RERUN_LIMIT = 10000

local function createImpl(module: any)
	module:RunInit(Observer.Init) -- registries live there
	local ObserverImpl = Observer.implFor(module)
	local Subscribed = ObserverImpl._Subscribed
	local WeakSubscribed = ObserverImpl._WeakSubscribed

	local Impl = {}
	Impl.__index = Impl
	-- `EffectMarker` (quad-types) - the type promises the marker, so the value carries it;
	-- read through `__index`, zero per-instance slots. Identity stays the brand - the field is
	-- the input-position type's evidence (Tag/Attr/Observer/Effect use markers like State/Slot).
	-- Ref: 2026-09-07 H-300 typing-limits 8.11
	Impl.__quadEffect = true
	Impl._moduleIdentity = module.moduleIdentity -- cross-instance guard token (`ModuleIdentity.luau`)
	-- `__tostring` for diagnostics
	-- Ref: 2026-09-08 advisory recommendation 1
	function Impl.__tostring(self: any): string
		return `Effect({ObserverImpl._subscriptionOf(self)})`
	end

	-- local helpers, declared before their callers
	local function isRunning(
		self: any
	): boolean -- predicate only; the raise stays in each body (nearest-SURFACE walker)
		return self._running == true or self._cleanupRunning == true
	end

	-- The body. `force` means exactly one thing: "may be called ignoring
	-- canExecute" - the install from the constructor, not yet bound.
	-- Observer.luau shares only `_rerunRequired` (the hold) with its own body: it has no
	-- `_pending`/`force` - a change in its install window is held, not re-run there - and an executable
	-- delivery nests instead of deferring (a nested Observer run is usually own-upstream feedback - undefined - except a loop
	-- routed through the Slot bookkeeping recompute, which is defined: the bookkeeping settles it).
	-- Ref: 2026-10-01 H-159 H-160 H-182
	local function rawRerun(self: any, force: boolean)
		if self._running then
			self._pending = true -- re-entered while running -> deferred re-run
			return
		end
		if self._cleanupRunning or self._dying or (not force and not module.Backend.canExecute(self)) then
			self._rerunRequired = true -- unexecutable (cleanup running / dying / unbound / dead)
			return --   -> HOLD, replayed once on the next bind/subscribe
		end
		self._running = true
		local count = 0 -- this loop's fn-run count (`RERUN_LIMIT`)
		repeat
			self:_consumeCleanup() -- sets `_rerunRequired = true`
			-- the cleanup just run may have UNSUBSCRIBED this handle (the gate is gone) - then fn must
			-- not run on a dead handle. Hold instead (`_rerunRequired` is already up); the forced install
			-- never gets here with a cleanup.
			-- Ref: 2026-09-18 Q63 (b) round11
			if not force and (self._dying or not module.Backend.canExecute(self)) then
				self._pending = false
				break
			end
			-- `_pending` goes down AFTER the cleanup, right before fn - a `Set` made inside the cleanup
			-- is consumed by the fn that follows (it reads the new value), so it must not queue one more
			-- (cleanup, fn) cycle with the same input (lowering it before the cleanup would give
			-- "cl fn cl fn" for one Set). Requests that arrive DURING fn still re-run (`_pending` = a
			-- request while running).
			-- Ref: 2026-09-17 Q51 (a) round10
			self._pending = false
			self._rerunRequired = false -- the ONLY place the flag goes down: fn really runs
			count += 1
			if count > RERUN_LIMIT then
				Err.errorBefore(
					`Quad0263 Effect: fn re-ran {RERUN_LIMIT} times in one loop - the fn keeps setting one of its own deps (Source:Set propagates even an equal value; write with Source:SetIfChanged to skip it)`,
					SURFACE
				)
			end
			-- fn is about to read every dep live (every run); a direct Epoch dep's (Source/Ref) live
			-- revision is exactly what its next delivery would carry - mark it seen, so a same-wave
			-- delivery that reaches us after this run is not a new change. State deps are not touched:
			-- a Gate below them may be withholding.
			-- Ref: 2026-09-30 H-151 Q109 round13 3'
			for d in self._deps do
				if isEpoch(d) then
					self._epochs:Sync(d)
				end
			end
			-- the cleanup is ONE function - wrap several teardowns in one closure
			-- (`function() a() b() end`); extra returns are deliberately not collected (a list would
			-- widen the re-entry surface).
			-- Ref: 2026-08-31 H-185
			local cleanup = self.fn(self)
			if cleanup ~= nil and type(cleanup) ~= "function" then
				-- a non-function return (a number, a connection object out of React/Fusion habit) stored
				-- here would blow up later inside `_consumeCleanup` blaming this file, leaving the Effect
				-- silently dead. Raise HERE - the Effect dies exactly as when fn throws (`_running` stays),
				-- but at the cause with a clear message. Outermost blame: the user's `q.Effect` line at
				-- install, the `:Set` line at emit depth.
				-- Ref: 2026-09-15 public surface (18)
				Err.errorBefore(
					`Quad0086 Effect: fn must return a cleanup function or nothing (got {typeof(cleanup)})`,
					SURFACE
				)
			end
			self._cleanup = cleanup
			-- the handle may have lost its executability WHILE fn ran - it unsubscribed itself, or it
			-- yielded and the leaf died / the position was retracted meanwhile (`_dying` +
			-- `_consumeCleanup` ran on an empty slot before fn returned). A cleanup stored now would sit
			-- on a handle nothing will ever consume - so consume it at once (`dying` = whether the leaf's
			-- death is the cause) and hold. Not on the forced install: the constructor runs fn before any
			-- bind on purpose.
			-- Checked REGARDLESS of whether a cleanup came back: with `_pending` up
			-- (fn Set a dep, then unsubscribed itself) the loop would otherwise run fn again on the
			-- dead handle and die in its second Unsubscribe with `_running` stuck.
			-- Ref: 2026-09-18 Q63 (b) Q68 (b) round11
			if not force and (self._dying or not module.Backend.canExecute(self)) then
				self:_consumeCleanup() -- nil-safe; sets `_rerunRequired` - replayed if the handle is re-armed
				self._pending = false
				break
			end
		until not self._pending
		self._running = false
	end

	-- After registration: replay a held change once.
	-- Ref: H-144 H-151
	local function resubscribeTail(self: any)
		if self._rerunRequired then
			self:Rerun() -- registered now, so the public gate passes
		end
	end

	-- hooks called by `bindLifetime` / `unbindLifetime`

	-- `bindLifetime` asks this BEFORE committing the binding, so a refusal
	-- cannot leave a half-bound handle (bound, `canExecute` true, no Destroying
	-- connection). Blame: OUTERMOST (same as Observer) - the in-tree
	-- chain `process` -> `bindLifetime` (both tagged) -> here would make "nearest" stop
	-- at `bindLifetime` and blame `Effect.luau`.
	-- Ref: H-147 (A) H-184 H-384
	function Impl._assertBindable(self: any)
		if isRunning(self) then
			Err.errorBefore("Quad0087 Effect: cannot bind an Effect from inside its own fn or cleanup", SURFACE) -- error-code: shared
		end
	end

	-- lifetime hooks (`BindableBrand`)
	-- `bindLifetime`/`unbindLifetime` know no Effect: they call these on any `BindableBrand` member
	-- (`_assertBindable` above runs before the commit). Effect's own bodies - not Observer's
	-- (heterogeneous types share no body); thin, so the named bodies below
	-- keep their other callers (`WeakSubscribe`/`Subscribe` drop the connection through
	-- `_unbindDestroying` directly).
	-- Ref: 2026-10-01 H-144 backlog/bindable-brand-publication.md, conventions.md design principles
	function Impl._afterBind(self: any, inst: any)
		self:_bindDestroying(inst) -- Destroying hookup + held-change catch-up
	end

	function Impl._beforeUnbind(self: any)
		self:_unbindDestroying() -- the Destroying connection only - never the cleanup (lifecycle-pattern (1))
	end

	function Impl._bindDestroying(self: any, inst: any)
		-- the `isRunning` guard lives in `_assertBindable` - `bindLifetime` (through `_afterBind`)
		-- is the only caller and has already asked it before committing the binding.
		-- Ref: H-147 H-184
		self:_unbindDestroying() -- rebind (portal remount): drop the old connection first - idempotent
		self._dying = false -- rebinding a survivor of a Destroy wave re-arms it
		-- (1) leaf dies -> cleanup exactly once. The one hook point (LP-2).
		local conn
		conn = module.Backend.onDestroying(inst, function() -- injected op, read at call time
			-- Roblox's default SignalBehavior (Deferred) queues `Destroying` while Destroy cuts
			-- gcconn synchronously - a handle rebound to a NEW instance inside that same chunk gets
			-- this OLD callback at the resume point, which would disconnect the new binding, raise
			-- `_dying` and consume the cleanup on a living host (fn would never run again; the new
			-- host's death would run no cleanup). "Either order is the same" assumes no rebind in
			-- the window. A callback that no longer owns the binding is stale - ignore it.
			-- Ref: H-182 H-574 round11 (probe H' 1, measured under Deferred)
			if self._destroyConn ~= conn then
				return
			end
			-- `canExecute` stays true for the rest of the Destroy wave (gcconn
			-- is cut last) - the flag closes that window so a dep change later in the
			-- wave HOLDS instead of re-running fn on the dying leaf. NOT `_destroyed`
			-- (Slot's word): a Slot never rebinds, this handle may - the bind above re-arms.
			-- Ref: H-182
			self._dying = true
			self:_unbindDestroying()
			self:_consumeCleanup()
		end)
		self._destroyConn = conn
		-- (2) catch-up: a change held while unexecutable is replayed once. gcconn is
		--     connected by now, so the public Rerun's gate passes.
		if self._rerunRequired then
			self:Rerun()
		end
	end

	function Impl._unbindDestroying(self: any)
		if self._destroyConn then
			self._destroyConn:Disconnect()
			self._destroyConn = nil
		end
		-- Ref callbacks and the `_subs` memberships stay (weakly registered; the gate
		-- silences them). `_cleanup` is NOT run here.
	end

	-- read -> clear -> run. `_cleanup`'s presence is not "installed" - the flag is.
	-- the cleanup receives `dying` - true only when the
	-- consumption is the leaf's death (`_bindDestroying`'s Destroying callback sets `_dying`
	-- one line before calling here); false at the other three sites (rerun before fn,
	-- `Unsubscribe`, the numeric-key value-swap retract). Pure addition - a `() -> ()`
	-- cleanup ignores it (arity subtyping, typing-limits 8.23). `OnDestroyed` keys on it.
	-- Only the onDestroying callback raises `_dying`; the argument just exposes that internal
	-- value. Not a public `Dying` field: such a field is true only at the moment it is set,
	-- and the lifetime contract does not get more useful by reading it from outside.
	-- Ref: 2026-09-17 Q57 round10
	function Impl._consumeCleanup(self: any)
		local c: any = self._cleanup
		self._cleanup = nil
		self._rerunRequired = true -- consumed = must install again at the next chance
		if c ~= nil then
			-- save/restore, not true/false: a cleanup may call `Unsubscribe`,
			-- which re-enters here with an empty slot - it must not lower the flag for the outer cleanup's tail
			-- Ref: H-160 H-332 Q63 (b)
			local outer = self._cleanupRunning
			self._cleanupRunning = true -- cleanup runs outside `_running` in two of its three sites
			(c :: (boolean) -> ())(self._dying == true)
			self._cleanupRunning = outer
		end
	end

	-- The EmitReceive every dep delivers to (State/Source through `_subs`, Ref through its
	-- callback). `Update` first, always - written here (and by the pre-fn `Sync`).
	-- Observer keeps the same record as one number (`_seenRevision`); the two must mean the same.
	-- Ref: H-151 H-159 Q109 round13 3'
	function Impl._receive(self: any, from: any)
		if self._epochs:Update(from) then
			self:Rerun() -- unexecutable -> rawRerun holds it
		end
	end

	function Impl.Rerun(self: any): any -- public, no args - always gated
		rawRerun(self, false)
		return self
	end

	-- four entry points - Effect's OWN bodies
	-- Ref: H-144 (b) H-147
	function Impl.WeakSubscribe(self: any): any
		if isRunning(self) then
			Err.errorBeforeNearest(
				"Quad0088 Effect: cannot change subscription from inside fn or cleanup, or after this Effect's fn or cleanup has thrown - a thrown Effect stays dead; create a new one", -- error-code: shared
				SURFACE
			)
		end
		if not module.Backend.canBound(self) then
			Err.errorBeforeNearest( -- error-code: inline if
				if self.Subscribed
					then "Quad0089 Effect: already subscribed" -- error-code: shared
					else "Quad0230 Effect: already bound to an Instance", -- error-code: shared
				SURFACE
			)
		end
		self.Subscribed = true
		self._dying = false -- every path that re-arms executability lowers it
		-- the host died (gcconn cut) but its Deferred `Destroying` callback may still be queued -
		-- drop that connection so the late callback sees `_destroyConn ~= conn` (the staleness
		-- guard) instead of raising `_dying` on this revived handle.
		-- Ref: H-182 H-574 H-707 E20 round13
		self:_unbindDestroying()
		WeakSubscribed[self] = true
		resubscribeTail(self)
		return self
	end

	function Impl.Subscribe(self: any): any
		if isRunning(self) then
			Err.errorBeforeNearest(
				"Quad0088 Effect: cannot change subscription from inside fn or cleanup, or after this Effect's fn or cleanup has thrown - a thrown Effect stays dead; create a new one", -- error-code: shared
				SURFACE
			)
		end
		if not module.Backend.canBound(self) then
			Err.errorBeforeNearest( -- error-code: inline if
				if self.Subscribed
					then "Quad0089 Effect: already subscribed" -- error-code: shared
					else "Quad0230 Effect: already bound to an Instance", -- error-code: shared
				SURFACE
			)
		end
		self.Subscribed = true
		self._dying = false -- re-arms executability, as in WeakSubscribe
		self:_unbindDestroying() -- same as WeakSubscribe
		WeakSubscribed[self] = true
		Subscribed[self] = true -- the strong keep is up BEFORE the tail runs
		resubscribeTail(self)
		return self
	end

	-- the two UNsubscribe entries are NOT gated on `isRunning`. An fn that threw leaves
	-- `_running` up forever (dead by contract, no pcall), and with the gate the handle could
	-- never be released - the strong `Subscribed` keep would hold it and its upstream for the
	-- module's lifetime. Releasing is the safe direction: it never calls fn (a dead handle's
	-- `_cleanup` is already nil - rawRerun consumed it before fn ran), so the reentrancy the
	-- gate guards (subscribing yourself from inside fn) stays closed.
	-- Side effect: fn may unsubscribe itself; a cleanup it then returns is consumed at once
	-- by rawRerun's tail (the handle is no longer executable).
	-- Ref: 2026-09-18 H-133 H-147 Q63 (b) Q68 (b) round11
	function Impl.WeakUnsubscribe(self: any): any -- lenient - does not touch the cleanup
		if Subscribed[self] ~= nil then
			Err.errorBeforeNearest("Quad0092 Effect: subscribed strongly; use :Unsubscribe()", SURFACE) -- error-code: shared
		end
		WeakSubscribed[self] = nil
		self.Subscribed = false
		return self
	end

	function Impl.Unsubscribe(self: any): any -- no `isRunning` gate - see WeakUnsubscribe
		if Subscribed[self] == nil then -- gate FIRST: never strongly subscribed -> error, cleanup untouched
			Err.errorBeforeNearest(
				"Quad0093 Effect: only a strongly subscribed Effect can be released with :Unsubscribe() - a weakly subscribed one must be released with :WeakUnsubscribe(), and one held only by a seat must be released by clearing that seat", -- error-code: shared
				SURFACE
			)
		end
		Subscribed[self] = nil
		WeakSubscribed[self] = nil
		self.Subscribed = false -- blocks future re-runs
		self:_consumeCleanup() -- only when the gate passed: the last cleanup exactly once
		return self
	end

	-- constructor
	local function Effect(fn: any, ...: any): any
		if type(fn) ~= "function" then
			Err.errorBeforeNearest(`Quad0094 Effect: fn must be a function (got {typeof(fn)})`, SURFACE)
		end
		local self = setmetatable({
			fn = fn,
			_deps = {}, -- strong owner of every registration
			_epochs = EpochMap(),
			_cleanup = nil,
			_rerunRequired = false,
			_running = false,
			_pending = false,
			_cleanupRunning = false,
			_dying = false, -- inside a Destroy wave, after our Destroying ran
			_destroyConn = nil,
			Subscribed = false,
		}, Impl)
		EffectBrand:Register(self)
		BindableBrand:Register(self) -- lifetime hooks + `Subscribed` (`LifetimeHandle.luau`)

		-- (0) deps validation - once, in the constructor. `select("#")` so a nil hole
		--     does not silently truncate the list.
		-- A dep from ANOTHER quad instance is UB - not checked here: the guard belongs at the
		--   seat/StateHandler entry, where `q.moduleIdentity` is compared; a dependency edge across
		--   instances simply fires.
		-- Ref: 2026-08-31 2026-09-15 H-182 H-186 architecture.md 13 (cross-instance)
		local seen = {}
		for i = 1, select("#", ...) do
			local d = (select(i, ...))
			if d == nil then
				Err.errorBeforeNearest(`Quad0095 Effect: dep #{i} is nil`, SURFACE)
			end
			if not (isState(d) or isSource(d) or isRef(d)) then
				Err.errorBeforeNearest(`Quad0096 Effect: dep #{i} is not a State/Source/Ref`, SURFACE)
			end
			seen[d] = true -- duplicates are silently ignored (dedup lives in `_deps`/`_epochs`)
		end

		-- (1) register deps - HERE, ONCE. A State/Source dep's `_subs` holds the
		-- Effect ITSELF (an `EmitReceive`, `Impl._receive` below) - no internal Observer; a Ref dep
		-- keeps its callback (the Ref's 2nd arg is the source).
		-- Ref: H-107 round13 3'
		local function onRefFire(_value: any, ref: any)
			self:_receive(ref)
		end
		for d in seen do
			if isRef(d) then
				self._deps[d] = onRefFire -- strong owner = Effect
				d:WeakCallback(onRefFire) -- the Ref side is weak
			else
				(self._deps :: any)[d] = true -- strong owner = Effect
				d._subs[self] = true -- the dep side is weak (`_subs` is weak-keyed)
			end
			-- no seeding: seeding would mark a Gate dep's WITHHELD revision as seen (a State
			-- dep hands over its VALUE map), so an Effect created while the gate withheld would swallow
			-- the later flush - against the gate contract. A direct Epoch dep is marked by the pre-fn
			-- `Sync` in `rawRerun` (the install included); a Ref's registration call `Update`s it.
			-- Ref: H-151 round13 3'
		end

		-- (2) install - once, immediately; cannot be deferred to bind.
		self._rerunRequired = true
		rawRerun(self, true)
		return self
	end

	module.Effect = Effect
	-- public surface joins the shared error-namespace tag layer
	-- Ref: H-231
	Err.setFuncLevel(
		SURFACE,
		Impl.Rerun,
		Impl.WeakSubscribe,
		Impl.Subscribe,
		Impl.WeakUnsubscribe,
		Impl.Unsubscribe,
		Effect
	)

	return Impl
end

-- Dispatch-side registrations for the Effect VALUE (mirror of
-- Observer.luau's `registerDispatchHandlers`, see the rationale there; the
-- only body difference is the cleanup consumption on swap/teardown).
-- Ref: H-39 H-57 H-71 H-266 H-278 H-484
local function registerDispatchHandlers(module: any)
	module:RunInit(InitDispatch)
	local dispatch: QuadTypes.Dispatch = module.Dispatch
	local relate = Relate() -- (inst, k) -> last bound handle; weak value

	dispatch.addHandler({
		name = "EffectLeafHandler",
		keyType = "number", -- only number keys can match (isHandlable checks it too)
		isHandlable = function(_inst: any, k: any, v: any): boolean
			return type(k) == "number" and Brand.isEffect(v)
		end,
		priority = dispatch.HANDLER_PRIORITY_HIGH,
		process = function(inst: any, k: any, v: any, _index: number): (any?, boolean) -> ()
			module.Bookkeeping.setEmpty(inst, k) -- one shared body: Bookkeeping `setEmpty`

			ModuleIdentity.assertOwnAtDispatch(module, v, "Effect")
			local old = relate:GetWeak(inst, k) -- load-bearing dedup
			if old ~= v then
				module.Backend.bindLifetime(inst, v)
			end
			relate:SetWeak(inst, k, v)
			return function(nextValue: any?, _retracting: boolean)
				if nextValue ~= v then
					module.Backend.unbindLifetime(v)
					-- the value leaving its seat consumes its cleanup (`dying` = false - the inst is
					-- alive). Leaving is not destruction-equivalent: re-seating it re-installs fn through
					-- `_rerunRequired` and it lives on - that is why `dying` exists.
					-- Ref: H-57 Q57 round10
					v:_consumeCleanup()
					if relate:GetWeak(inst, k) == v then
						relate:SetWeak(inst, k, nil)
					end
				end
			end
		end,
	})
	dispatch.addHandler({
		name = "EffectDynamicPathGuard",
		isHandlable = function(_inst: any, _k: any, v: any): boolean
			return Brand.isEffect(v)
		end,
		priority = dispatch.HANDLER_PRIORITY_FALLBACK,
		process = function(_inst: any, k: any, _v: any, _index: number): (any?, boolean) -> ()
			Err.errorBefore(`Quad0068 Effect: must be an array item, not the value of a {typeof(k)} key`, SURFACE) -- error-code: shared
			return Void -- unreachable; keeps the contract type
		end,
	})
	DebugKeyFilter.register(dispatch, "EffectStringKeyDebugFilter", function(v: any): string?
		return if Brand.isEffect(v) then "Effect" else nil
	end)
end

local function Init(module: any)
	implsOf(module).Effect = createImpl(module)
	registerDispatchHandlers(module)
end

local function implFor(module: any)
	local impl = implsOf(module).Effect
	if impl == nil then
		error("Quad0098 Effect: Effect.Init(module) has not run for this quad instance", 1)
	end
	return impl
end

return {
	Init = Init,
	implFor = implFor,
}
