--!strict
--[[
	State - derived reactive node (`:Compute` / `:Depend` / `:Apply`), the
	propagation loop, and the epoch-based recompute judgement.

	Assembly: `State.Init(module)` builds
	one implementation table per `quad` instance and keeps `module` in its
	closure, so later units (`Observer`, `Gate`) can read lifetime gates as
	`module.Backend.canExecute(...)` AT FIRE TIME (never captured at init - the
	backend overwrites those fields after `New()`). `implFor(module)` hands
	the same table to `Source.luau`'s init (its only caller - `Store.luau`
	never touches it; it reaches State only through the `Source` values it
	creates).
	Ref: 2026-08-28 H-174

	There is no runtime `State` constructor - nodes exist only as results of
	`:Compute`/`:Depend` (and `:Gate`). `State` is NOT an `Epoch`
	(`state-epoch-plan.md` 4): its counters are private recompute
	bookkeeping, and upstream tracking goes through `valueEpochMap`.

	The design:
	  - the propagation loop (`_emitDown`: snapshot, then `sub:_receive(from)` -
	    every subscriber is an `EmitReceive`); `:Depend` is a new pass-through
	    node with a wider subscription list; the self argument is a lazy handle
	    too; `:Compute(fn, ...)` takes trailing deps as one node and passes them
	    to `fn` as lazy positional arguments (`fn(self, previous?, ...deps)`);
	    `state:Apply(factory)` has the `__apply` method form; intermediate nodes
	    survive through `_hold` (downstream -> upstream strong, upstream ->
	    downstream weak).
	    Ref: H-158 H-163 source-state-plan.md (propagation loop, With, lazy self handle, Compute trailing deps, Apply, _hold)
	  - state-epoch-plan 4: seeding (`emitEpochMap`
	    empty, `valueEpochMap` filled from every dep - `:Sync(dep)` if the
	    dep is an `Epoch`, `:TrackFrom(dep.valueEpochMap)` otherwise),
	    receive rules 1~3, the `cacheTargetCount`/`cacheCurrCount` pair
	    (`curr = nil` initially), recompute (`d:_track`, then
	    `cacheCurrCount = gen` only on success), `Get` (`Refresh` walk
	    advances the value only - never notifies).
	    Ref: H-85 state-epoch-plan.md 4
	  - modifier-plan 7: a `:Compute` result that is a
	    Modifier errors before it is cached.
	  - GateNode assembly: `state:Gate(setup)`
	    makes a `GateNode` - a pass-through State node whose `_receive` judges
	    with `Peek` on the emit map, merges the source into a weak-key
	    `_withheld` set, and hands control to the policy; `_flush(commit)` is
	    the `emit` the policy holds (empty -> false; swap -> `Sync(batch)` ->
	    `_emitDown(batch)`; `emit(false)` discards). Value is never gated (3).
	    Ref: gate-plan.md (GateNode assembly), modifier-plan.md 7
]]

local Brand = require("./Brand")
local EpochMap = require("./EpochMap")
local ImplRegistry = require("./ImplRegistry")
local Observer = require("./Observer")
local InitDispatch = require("./Dispatch") -- Init pulls it to register StateHandler
local StateHandler = require("./StateHandler")
local Void = require("./Void")
local QuadTypes = require("../luau_packages/quad_types")
local Err = require("./ErrorNamespace")
local debugPrint = require("./DebugPrint") -- `q.debug` diagnostics (prefix + one channel)
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

export type StateData<T> = QuadTypes.StateData<T>
export type State<T> = QuadTypes.State<T>
type EpochMap = EpochMap.EpochMap

local StateBrand = Brand.StateBrand
local isEpoch = Brand.isEpoch
local isState = Brand.isState
local isModifier = Brand.isModifier

local WEAK_KEY_MT = { __mode = "k" }

-- One implementation per quad instance; storage scheme in `ImplRegistry.luau`.
local implsOf = ImplRegistry.implsOf

-- debug-only checks (the debug layer; kept out of the logic below)
-- A Compute fn only reads and combines - a yield inside it, or a Source
-- write during it, is undefined. With `q.debug` on, two
-- signals print one line each and the run goes on unchanged (they never raise). Both find a running
-- fn by looking for `_recompute`'s own frame on a real call stack instead of keeping a counter: a fn
-- that throws is never wrapped (the exception-safety contract), so a counter would
-- stay raised after a throw and warn on every later write; the call stack unwinds by itself.
-- Ref: 2026-10-01 architecture.md debug layer, exception-safety contract; source-state-plan.md (Compute purity)

-- true when `fn` has a frame on `thread`'s stack (the current one when nil). Debug paths only - walks
-- the whole stack.
local function stackHas(fn: any, thread: thread?): boolean
	local level = if thread == nil then 1 else 0
	while true do
		local f = if thread == nil then debug.info(level, "f") else debug.info(thread, level, "f")
		if f == nil then
			return false
		end
		if f == fn then
			return true
		end
		level += 1
	end
end

-- Signal (a), at fn entry: this node still carries the stamp of ANOTHER generation's run whose
-- coroutine is alive and parked inside a recompute - an earlier run of this fn yielded (or this read
-- re-entered it from a coroutine it resumed) and has not returned. A stamp left by a run that THREW is
-- the defined recovery path and stays silent: its coroutine is dead, or it is this
-- same coroutine (a same-coroutine re-entry with a new generation is a Set inside the fn - signal (b)).
-- Records the running coroutine in `runThreads` (weak both ways - debug must not keep a parked
-- coroutine alive) for the next entry's comparison; a run started while `q.debug` was off leaves no
-- record and is not reported.
-- Ref: Q50 (a) round10
local function checkOverlappingRun(node: any, recompute: any, runThreads: { [any]: thread })
	local prior = runThreads[node]
	local current = coroutine.running()
	runThreads[node] = current
	if node._computing == -1 or prior == nil or prior == current or coroutine.status(prior) == "dead" then
		return
	end
	if stackHas(recompute, prior) then
		debugPrint(
			"State: Compute fn entered while an earlier run of this node has not returned - the fn yielded or re-entered (undefined)"
		)
	end
end

local function createImpl(module: any)
	module:RunInit(Observer.Init) -- `:Observer` needs the per-instance Observer impl (idempotent pull)
	local ObserverImpl = Observer.implFor(module)

	local Impl = {}
	Impl.__index = Impl
	-- the `StateMarker<T>` brand field (what the type promises, the value carries) - the check is still
	-- the Brand registry; this field is for type narrowing, an advisory layer. `__quadStateValue` is a
	-- pure phantom (see quad-types).
	-- Ref: H-177 H-300
	Impl.__quadState = true
	Impl._moduleIdentity = module.moduleIdentity -- cross-instance guard token; Source/Gate impls inherit it via `__index`
	-- `__tostring`: the cached value only while the cache is valid -
	-- NEVER recompute here (a print must not run user code); stale/uncomputed shows as `?`.
	-- Ref: 2026-09-08 advisory recommendation 1
	local function describe(self: any, kind: string): string
		if self._cacheCurrCount ~= nil and self._cacheCurrCount == self._cacheTargetCount then
			return `{kind}({tostring(self._cache)})`
		end
		return `{kind}(?)`
	end
	function Impl.__tostring(self: any): string
		return describe(self, "State")
	end

	-- propagation loop
	-- Shared by every node type that has `_subs` (Source nodes too).
	local function emitDown(self: any, from: any)
		-- adding a key during iteration is undefined, so snapshot first.
		-- The contract: a subscriber added during this wave hears from the next wave on.
		-- Ref: H-23 H-163
		local snap = {}
		for sub in self._subs do
			snap[#snap + 1] = sub
		end
		for _, sub in snap do
			(sub :: any):_receive(from) -- every subscriber is an `EmitReceive`
		end
	end
	Impl._emitDown = emitDown

	-- node creation
	local function newNode(deps: { any }, fn: any, mt: any?): any
		for i, dep in deps do
			if not isState(dep) then
				Err.errorBeforeNearest(`Quad0183 State: dep #{i} is not a State/Source`, SURFACE) -- nearest SURFACE = the Compute/Depend/Gate the user called
			end
		end
		local self = setmetatable({
			_fn = fn,
			_hold = deps, -- strong: downstream -> upstream (`_hold` invariant)
			_subs = setmetatable({}, WEAK_KEY_MT), -- weak-key: upstream -> downstream
			_valueEpochMap = EpochMap(),
			_emitEpochMap = EpochMap(), -- starts EMPTY on purpose (4 seeding)
			_cacheTargetCount = 0,
			_cacheCurrCount = nil, -- never computed yet -> always differs
			_cache = nil,
			_computing = -1, -- the generation whose fn is on the stack (or never returned); -1 = none
		}, mt or Impl)
		StateBrand:Register(self) -- a GateNode is a State too - first line of its assembly
		-- 4 seeding: valueEpochMap takes every upstream epoch, live.
		-- Ref: H-152 Q50 (a)
		for _, dep in deps do
			dep._subs[self] = true
			if isEpoch(dep) then
				self._valueEpochMap:Sync(dep)
			else
				self._valueEpochMap:TrackFrom(dep._valueEpochMap)
			end
		end
		return self
	end
	Impl._newNode = newNode

	-- EmitReceive + epoch bookkeeping
	function Impl._track(self: any, map: EpochMap)
		map:TrackFrom(self._valueEpochMap) -- a State is not an Epoch: hand over what it tracks
	end

	function Impl._invalidate(self: any)
		self._cacheTargetCount = bit32.bnot(-self._cacheTargetCount)
	end

	-- state-epoch-plan 4 (on receiving an emit): two maps, two booleans, three cases.
	function Impl._receive(self: any, from: any)
		local valueChanged = self._valueEpochMap:Update(from)
		local emitChanged = self._emitEpochMap:Update(from)
		if valueChanged then
			self:_invalidate() -- rule 1: value is stale
		end
		if valueChanged or emitChanged then
			emitDown(self, from) -- rules 1/2: forward the SAME source; rule 3: swallow
		end
	end

	local debugRunThreads: { [any]: thread } = setmetatable({}, { __mode = "kv" }) :: any -- signal (a) only
	function Impl._recompute(self: any)
		-- ONE flag, no unwinding - `_running`'s twin on Observer/Effect, stamped with the
		-- generation instead of `true`. It catches a dependency cycle (fn reads its own value,
		-- directly or through a downstream State - otherwise an `EpochMap.luau` stack overflow,
		-- and a half value would become a valid cache when a frame swallowed it) and a read from
		-- another coroutine while fn yields (fn would run twice per generation). No pcall (the
		-- exception-safety contract), so a fn that THROWS leaves the stamp: re-reads of the SAME
		-- generation get this message too, and the next upstream change (a new generation) lets
		-- fn run again - that is why the stamp is the generation, not a boolean: the Effect rule
		-- ("a throw kills it") would turn one transient Operator/validation raise into a dead
		-- binding. Nearest blame: the `:Get()` line that closed the cycle. A plain flag is enough
		-- for this common user mistake, no magic needed.
		-- NOT caught: a fn that `Set`s its own dep and THEN reads itself -
		-- the Set bumps the generation, so the re-entry looks like a new one and recurses until
		-- stack overflow. A Set inside a Compute fn is UB (Compute purity; `q.debug` names it);
		-- a generation-free flag would re-open the thrown-fn problem.
		-- Ref: 2026-09-17 H-85 Q50 (a) round10, state-epoch-plan.md (re-entry guard)
		local gen = self._cacheTargetCount -- snapshot right before fn
		if self._computing == gen then
			-- a thrown fn leaves the stamp AND an invalid cache, so `Get` never reaches its
			-- `Refresh` drift branch (that one needs a valid cache) - an upstream that moved
			-- behind a closed gate (Blocker/Debounce: no `_receive`, no new generation) could
			-- then never let fn run again. Ask the drift here: moved -> this is a new generation
			-- after all, take it. A real cycle (fn still on the stack, nothing moved) keeps
			-- raising below.
			-- Ref: H-540 round11 (probe B')
			if self._valueEpochMap:Refresh() then
				self:_invalidate()
				gen = self._cacheTargetCount
			end
		end
		if self._computing == gen then
			Err.errorBeforeNearest(
				"Quad0184 State: Compute fn is already running for this value - a dependency cycle (the fn reads its own value, directly or through a downstream State), a yield inside the fn, or an earlier read that threw (it runs again once an upstream changes)",
				SURFACE
			)
		end
		if module.debug then
			checkOverlappingRun(self, Impl._recompute, debugRunThreads)
		end
		self._computing = gen
		local hold = self._hold
		-- stamp upstream revisions BEFORE fn - anything that moves DURING fn then shows up as
		-- `Refresh` drift at the NEXT `Get` instead of being marked as already seen (stamping
		-- after fn would leave a permanent stale cache). Moving during fn is a Set or a yield
		-- inside the fn - undefined (Compute purity); the stamp position costs nothing and only
		-- narrows that UB's damage - an observation, not a contract (`Get` does not loop).
		-- Ref: 2026-08-31 2026-10-01 H-198
		for _, dep in hold do
			dep:_track(self._valueEpochMap)
		end
		-- `fn(self, previous?, ...deps)` - `self` is the RECEIVER's lazy handle
		-- (`hold[1]`), never this result node.
		local result = self._fn(hold[1], self._cache, table.unpack(hold, 2))
		self._computing = -1 -- fn returned (the Modifier raise below is ours, not a stuck fn)
		if type(result) == "table" and isModifier(result) then -- `type` first, as `Source`'s `checkSettable`
			-- the walker picks the frame. OUTERMOST - `_recompute` is lazy, so when dispatch
			-- forces it first the nearest tagged frame is `StateHandler.luau` (quad internals);
			-- the user's entry line (their `drive`/creation) is the useful one.
			-- Ref: 2026-09-07 H-205 H-231 H-416 Q7 third (a), round14
			Err.errorBefore(
				"Quad0181 State: a Compute function returned a Modifier - State/Source cannot hold Modifiers", -- error-code: shared
				SURFACE
			)
		end
		-- Written even when an upstream moved during fn (UB - the counters then disagree and the next `Get`
		-- recomputes): validity is held by the two counters, and `_cache` is also the next run's `previous`.
		self._cache = result
		self._cacheCurrCount = gen -- only on success: a thrown fn never marks the cache valid
	end

	function Impl.Get(self: any): any
		-- ONE pass, no restart loop. Counter mismatch catches Sets our `_receive` saw; `Refresh`
		-- drift catches an upstream that moved where `_receive` never hears it (behind a closed
		-- gate - a defined path, so this pre-check stays). Values only - notification still waits
		-- for the real emit. A re-check AFTER the recompute would only matter when something moved
		-- DURING fn - a Set or a yield inside a Compute fn, both undefined (Compute purity): a
		-- value read then may be one wave behind.
		-- Ref: 2026-10-01 H-85 H-198
		if self._cacheCurrCount ~= self._cacheTargetCount then
			self:_recompute()
		elseif self._valueEpochMap:Refresh() then
			self:_invalidate()
			self:_recompute()
		end
		return self._cache
	end

	-- derived-node methods (shared by Source through `__index`)
	local function passThrough(s: any)
		return s:Get()
	end

	-- a nil dep must error, not vanish - `deps[#deps + 1]` would drop it
	-- silently AND shift later deps left, so `fn`'s positional lazy-dep args land
	-- in the wrong slots. Index numbering matches `newNode`'s (self is dep #1).
	-- Ref: H-199
	local function collectDeps(self: any, ...: any): { any }
		local deps = { self }
		for i = 1, select("#", ...) do
			local dep = (select(i, ...))
			if dep == nil then
				Err.errorBeforeNearest(`Quad0186 State: dep #{i + 1} is nil`, SURFACE) -- nearest SURFACE = the Depend/Compute the user called
			end
			deps[i + 1] = dep
		end
		return deps
	end

	-- named after the `...deps` of Compute/Effect
	-- Ref: 2026-09-15 (renamed from With)
	function Impl.Depend(self: any, ...: any): any
		return newNode(collectDeps(self, ...), passThrough) -- value is `self`'s, subscriptions are wider
	end

	function Impl.Compute(self: any, fn: any, ...: any): any
		if type(fn) ~= "function" then
			-- without this the crash lands at the first `Get` deep inside
			-- `_recompute` - sibling surfaces (Gate/Observer/Apply) all validate here.
			-- Ref: H-202
			Err.errorBeforeNearest(`Quad0187 State: Compute fn must be a function (got {typeof(fn)})`, SURFACE)
		end
		return newNode(collectDeps(self, ...), fn) -- one node: edges only, no combining node
	end

	-- GateNode (gate-plan, GateNode assembly) - same layer as a ComputeNode
	local GateImpl = setmetatable({}, { __index = Impl })
	GateImpl.__index = GateImpl
	function GateImpl.__tostring(self: any): string -- metamethods do not inherit through `__index`
		return describe(self, "Gate")
	end

	local function newWithheld()
		return setmetatable({}, WEAK_KEY_MT) -- every withheld table is weak-keyed, the swapped-in one too
	end

	-- The ONLY exception to 4: the emit map is Peeked at receive time and
	-- written at flush (`Sync(batch)`), so "what I have sent downstream" stays true.
	-- Ref: H-9 H-72
	function GateImpl._receive(self: any, from: any)
		local valueChanged = self._valueEpochMap:Update(from)
		local emitChanged = self._emitEpochMap:Peek(from) -- Peek, not Update
		if valueChanged then
			self:_invalidate()
		end
		if not (valueChanged or emitChanged) then
			return -- rule 3: swallowed - no policy, not added to the set
		end
		-- Merge the source(s) into the withheld set. A batch is UNFOLDED (never held
		-- by reference - an upstream gate's batch is a one-shot snapshot).
		local withheld = self._withheld
		if isEpoch(from) then
			withheld[from] = true
		else
			for epoch in from do
				withheld[epoch] = true
			end
		end
		self._onUpstreamEmit() -- the policy decides: emit() / emit(false) / nothing
	end

	-- This IS the `emit(commit) -> boolean` the policy holds.
	function GateImpl._flush(self: any, commit: boolean?): boolean
		local batch = self._withheld
		if next(batch) == nil then
			return false -- (1) empty batch: nothing at all (gate-plan 8)
		end
		self._withheld = newWithheld() -- (2) swap, never clear - nested waves get a fresh table
		if commit == false then
			return true -- discard: no Sync, no propagation
		end
		self._emitEpochMap:Sync(batch) -- (3) BEFORE propagating, all at once
		emitDown(self, batch) -- (4) the detached batch is the payload - the gate itself never is
		return true
	end

	-- `state:Gate(setup)`; `setup(emit) -> onUpstreamEmit`. Returns a State<T> (same T).
	function Impl.Gate(self: any, setup: any): any
		if type(setup) ~= "function" then
			Err.errorBeforeNearest(
				`Quad0188 State: Gate setup must be a function (emit) -> onUpstreamEmit (got {typeof(setup)})`,
				SURFACE
			)
		end
		local node = newNode({ self }, passThrough, GateImpl) -- StateBrand + seeding + `_hold` like any node
		node._withheld = newWithheld()
		node._onUpstreamEmit = Void -- until setup returns: a throwing setup must not leave a nil callee
		-- detach while user code (`setup`) runs - whether it THROWS or
		-- returns garbage, no zombie subscriber is left behind (no pcall needed). The
		-- window is unobservable: the withheld set stays empty while detached.
		-- Ref: H-55 H-200 (b)
		self._subs[node] = nil
		local onUpstreamEmit = (setup :: any)(function(commit: boolean?): boolean
			return node:_flush(commit)
		end)
		if type(onUpstreamEmit) ~= "function" then
			Err.errorBeforeNearest("Quad0189 State: Gate setup must return the onUpstreamEmit function", SURFACE)
		end
		node._onUpstreamEmit = onUpstreamEmit -- strong: the policy closure (and, through it, the Blocker handle)
		self._subs[node] = true -- re-attach: the gate starts hearing emits only now
		return node
	end

	-- `state:Observer(fn?)` - leaf subscriber, fires once at registration
	-- (source-state-plan, state:Observer). Body lives in `Observer.luau`.
	function Impl.Observer(self: any, fn: any?): any
		if fn ~= nil and type(fn) ~= "function" then
			Err.errorBeforeNearest(
				`Quad0190 State: Observer fn must be a function or nil (got {typeof(fn)}) - nil makes the always-observe utility`,
				SURFACE
			)
		end
		return ObserverImpl.new(self, fn)
	end

	-- Private: the one creation path for quad's own
	-- bookkeeping Observers (Slot position math, `:List`'s data Observer, the per-position length
	-- Observers). Same handle as `:Observer(fn)`, born `_internal` - before its install run, so the
	-- upstream-feedback debug check skips the install window too. Untagged: never a user entry.
	-- Ref: 2026-10-06 round14 debug detector 1
	function Impl._internalObserver(self: any, fn: any): any
		return ObserverImpl.new(self, fn, true)
	end

	function Impl.Apply(self: any, factory: any): any
		if type(factory) == "function" then
			return (factory :: any)(self)
		end
		if type(factory) ~= "table" or type(factory.__apply) ~= "function" then
			Err.errorBeforeNearest(
				`Quad0191 State: Apply factory must be a function or an object with an __apply method (got {typeof(
					factory
				)})`,
				SURFACE
			)
		end
		return (factory :: any):__apply(self) -- method form: `self` there is the factory object
	end

	-- public surface joins the shared error-namespace tag layer
	-- Ref: H-158 H-231
	Err.setFuncLevel(SURFACE, Impl.Get, Impl.Depend, Impl.Compute, Impl.Gate, Impl.Observer, Impl.Apply)

	return Impl
end

local function Init(module: any)
	implsOf(module).State = createImpl(module)
	-- the State VALUE's dispatch handler (StateHandler - unwrap and re-dispatch
	-- `index + 1` on every emission) is registered here, by the module that defines State
	-- (Effect/Observer shape), not by `InitDispatch` - Dispatch must not depend on the core objects.
	-- Ref: 2026-10-01 H-174 H-278
	module:RunInit(InitDispatch) -- idempotent pull
	StateHandler.register(module.Dispatch, module)
end

local function implFor(module: any)
	local impl = implsOf(module).State
	if impl == nil then
		error("Quad0192 State: State.Init(module) has not run for this quad instance", 1) -- invariant check; every caller pulls it in first
	end
	return impl
end

-- Signal (b)'s probe for `Source.luau` (debug paths only): is a Compute fn of this quad instance
-- running on the current call stack?
local function computeFnOnStack(module: any): boolean
	return stackHas(implFor(module)._recompute, nil)
end

return {
	Init = Init,
	implFor = implFor,
	computeFnOnStack = computeFnOnStack,
}
