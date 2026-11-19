--!strict
--[[
	State - derived reactive node (`:Compute` / `:Depend` / `:Apply`), the
	propagation loop, and the epoch-based recompute judgement.

	Assembly (`H-174`, user-confirmed 2026-08-28): `State.Init(module)` builds
	one implementation table per `quad` instance and keeps `module` in its
	closure, so later units (`Observer`, `Gate`) can read lifetime gates as
	`module.Backend.canExecute(...)` AT FIRE TIME (never captured at init - the
	backend overwrites those fields after `New()`). `implFor(module)` hands
	the same table to `Source.luau`'s init (its only caller -`Store.luau`
	never touches it; it reaches State only through the `Source` values it
	creates).

	There is no runtime `State` constructor - nodes exist only as results of
	`:Compute`/`:Depend` (and `:Gate`, unit 4). `State` is NOT an `Epoch`
	(`state-epoch-plan.md` 4): its counters are private recompute
	bookkeeping, and upstream tracking goes through `valueEpochMap`.

	Sources, transcribed as-is:
	  - `.claude/base/source-state-plan.md` "전파 루프 - 확정 의사코드"
	    (`_emitDown`: snapshot, then `sub:_receive(from)` - every subscriber
	    is an `EmitReceive`, `H-163`), "`:With`도 새 State 노드로 확정"
	    (pass-through node, wider subscription list), "self 인자도 lazy
	    핸들로 통일", "`:Compute(fn, ...)`" (trailing deps: one node),
	    "trailing deps를 `fn`에 lazy positional 인자로도 노출"
	    (`fn(self, previous?, ...deps)`), "`state:Apply(factory)`"
	    (`__apply` method form, `H-158`), "`_hold`로 살아남는다"
	    (downstream -> upstream strong, upstream -> downstream weak).
	  - `.claude/base/state-epoch-plan.md` 4: seeding (`emitEpochMap`
	    empty, `valueEpochMap` filled from every dep -`:Sync(dep)` if the
	    dep is an `Epoch`, `:TrackFrom(dep.valueEpochMap)` otherwise),
	    receive rules 1~3, the `cacheTargetCount`/`cacheCurrCount` pair
	    (`H-85`, `curr = nil` initially), recompute (`d:_track`, then
	    `cacheCurrCount = gen` only on success), `Get` (`Refresh` walk
	    advances the value only - never notifies).
	  - `.claude/base/modifier-plan.md` 7번: a `:Compute` result that is a
	    Modifier errors before it is cached.
	  - `.claude/base/gate-plan.md` "`GateNode` 조립" (unit 4): `state:Gate(setup)`
	    makes a `GateNode` - a pass-through State node whose `_receive` judges
	    with `Peek` on the emit map, merges the source into a weak-key
	    `_withheld` set, and hands control to the policy; `_flush(commit)` is
	    the `emit` the policy holds (empty -> false; swap -> `Sync(batch)` ->
	    `_emitDown(batch)`; `emit(false)` discards). Value is never gated (3번).
]]

local Brand = require("./Brand")
local EpochMap = require("./EpochMap")
local ImplRegistry = require("./ImplRegistry")
local Observer = require("./Observer")
local InitDispatch = require("./Dispatch") -- Init pulls it to register StateHandler (2026-10-01)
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

-- One implementation per quad instance (`H-174`); storage scheme in `ImplRegistry.luau`.
local implsOf = ImplRegistry.implsOf

-- ── debug-only checks (`architecture.md` "debug 층"; kept out of the logic below) ──
-- 2026-10-01 (user decision): a Compute fn only reads and combines - a yield inside it, or a Source
-- write during it, is undefined (`source-state-plan.md` "Compute 순수성"). With `q.debug` on, two
-- signals print one line each and the run goes on unchanged (they never raise). Both find a running
-- fn by looking for `_recompute`'s own frame on a real call stack instead of keeping a counter: a fn
-- that throws is never wrapped (architecture "예외 안전성 계약 - 감싸지 않는다"), so a counter would
-- stay raised after a throw and warn on every later write; the call stack unwinds by itself.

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
-- the defined recovery path (round10 Q50 (a)) and stays silent: its coroutine is dead, or it is this
-- same coroutine (a same-coroutine re-entry with a new generation is a Set inside the fn - signal (b)).
-- Records the running coroutine in `runThreads` (weak both ways - debug must not keep a parked
-- coroutine alive) for the next entry's comparison; a run started while `q.debug` was off leaves no
-- record and is not reported.
local function checkOverlappingRun(node: any, recompute: any, runThreads: { [any]: thread })
	local prior = runThreads[node]
	local current = coroutine.running()
	runThreads[node] = current
	if node._computing == -1 or prior == nil or prior == current or coroutine.status(prior) == "dead" then
		return
	end
	if stackHas(recompute, prior) then
		debugPrint("State: Compute fn entered while an earlier run of this node has not returned - the fn yielded or re-entered (undefined)")
	end
end

local function createImpl(module: any)
	module:RunInit(Observer.Init) -- `:Observer` needs the per-instance Observer impl (idempotent pull, `H-177`)
	local ObserverImpl = Observer.implFor(module)

	local Impl = {}
	Impl.__index = Impl
	-- `StateMarker<T>` 브랜드 필드(H-300 "타입이 약속하면 값에도") - 판정은 여전히 Brand 레지스트리,
	-- 이 필드는 타입 좁힘, 진단용 조언층. `__quadStateValue`는 순수 팬텀(quad-types 주석).
	Impl.__quadState = true
	Impl._moduleIdentity = module.moduleIdentity -- cross-instance guard token; Source/Gate impls inherit it via `__index`
	-- `__tostring` (2026-09-08, advisory 권고 1): the cached value only while the cache is valid -
	-- NEVER recompute here (a print must not run user code); stale/uncomputed shows as `?`.
	local function describe(self: any, kind: string): string
		if self._cacheCurrCount ~= nil and self._cacheCurrCount == self._cacheTargetCount then
			return `{kind}({tostring(self._cache)})`
		end
		return `{kind}(?)`
	end
	function Impl.__tostring(self: any): string
		return describe(self, "State")
	end

	-- ── propagation loop ──────────────────────────────────────────────
	-- Shared by every node type that has `_subs` (Source nodes too).
	local function emitDown(self: any, from: any)
		-- H-23: adding a key during iteration is undefined, so snapshot first.
		-- "이번 파동 중에 붙은 구독자는 다음 파동부터"가 계약.
		local snap = {}
		for sub in self._subs do
			snap[#snap + 1] = sub
		end
		for _, sub in snap do
			(sub :: any):_receive(from) -- every subscriber is an `EmitReceive` (`H-163`)
		end
	end
	Impl._emitDown = emitDown

	-- ── node creation ─────────────────────────────────────────────────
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
			_computing = -1, -- round10 Q50 (a): the generation whose fn is on the stack (or never returned); -1 = none
		}, mt or Impl)
		StateBrand:Register(self) -- `H-152`: a GateNode is a State too - first line of its assembly
		-- 4 seeding: valueEpochMap takes every upstream epoch, live.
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

	-- ── EmitReceive + epoch bookkeeping ──────────────────────────────
	function Impl._track(self: any, map: EpochMap)
		map:TrackFrom(self._valueEpochMap) -- a State is not an Epoch: hand over what it tracks
	end

	function Impl._invalidate(self: any)
		self._cacheTargetCount = bit32.bnot(-self._cacheTargetCount)
	end

	-- 4 "emit을 받았을 때": two maps, two booleans, three cases.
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
		-- round10 Q50 (a) (user decision 2026-09-17): ONE flag, no unwinding -`_running`'s
		-- twin on Observer/Effect, stamped with the generation instead of `true`. It catches
		-- a dependency cycle (fn reads its own value, directly or through a downstream State -
		-- used to be an `EpochMap.luau` stack overflow, and a half value became a valid cache
		-- when a frame swallowed it) and a read from another coroutine while fn yields (fn
		-- used to run twice per generation). No pcall (architecture "예외 안전성 계약 - 감싸지
		-- 않는다"), so a fn that THROWS leaves the stamp: re-reads of the SAME generation get
		-- this message too, and the next upstream change (a new generation) lets fn run again
		-- - that is why the stamp is the generation, not a boolean: the Effect rule ("a throw
		-- kills it") would have turned one transient Operator/validation raise into a dead
		-- binding. Nearest blame: the `:Get()` line that closed the cycle. User: "순수 flag 로
		-- 막는게 가능하고 ... 유저의 흔하게 날 수 있는 실수라 ... 단순 마법 없이 flag 셋으로 만족".
		-- NOT caught (checkpoint code-review): a fn that `Set`s its own dep and THEN reads itself -
		-- the Set bumps the generation, so the re-entry looks like a new one and recurses until
		-- stack overflow. A Set inside a Compute fn is UB ("Compute 순수성"; `q.debug` names it);
		-- a generation-free flag would re-open the thrown-fn problem.
		local gen = self._cacheTargetCount -- snapshot right before fn (`H-85`)
		if self._computing == gen then
			-- round11 `H-540` (탐사 B′): a thrown fn leaves the stamp AND an invalid cache, so `Get`
			-- never reaches its `Refresh` drift branch (that one needs a valid cache) - an upstream
			-- that moved behind a closed gate (Blocker/Debounce: no `_receive`, no new generation)
			-- could then never let fn run again ("$250 stays THROW until any ungated Set"). Ask
			-- the drift here: moved -> this is a new generation after all, take it. A real cycle
			-- (fn still on the stack, nothing moved) keeps raising below.
			if self._valueEpochMap:Refresh() then
				self:_invalidate()
				gen = self._cacheTargetCount
			end
		end
		if self._computing == gen then
			Err.errorBeforeNearest("Quad0184 State: Compute fn is already running for this value - a dependency cycle (the fn reads its own value, directly or through a downstream State), a yield inside the fn, or an earlier read that threw (it runs again once an upstream changes)", SURFACE)
		end
		if module.debug then
			checkOverlappingRun(self, Impl._recompute, debugRunThreads)
		end
		self._computing = gen
		local hold = self._hold
		-- `H-198` (2026-08-31): stamp upstream revisions BEFORE fn - anything that moves DURING fn then
		-- shows up as `Refresh` drift at the NEXT `Get` instead of being marked as already seen (stamping
		-- after fn left a permanent stale cache). Moving during fn is a Set or a yield inside the fn -
		-- undefined (`source-state-plan.md` "Compute 순수성"); the stamp position costs nothing and only
		-- narrows that UB's damage - an observation, not a contract (2026-10-01: `Get` no longer loops).
		for _, dep in hold do
			dep:_track(self._valueEpochMap)
		end
		-- `fn(self, previous?, ...deps)` -`self` is the RECEIVER's lazy handle
		-- (`hold[1]`), never this result node.
		local result = self._fn(hold[1], self._cache, table.unpack(hold, 2))
		self._computing = -1 -- fn returned (the Modifier raise below is ours, not a stuck fn)
		if type(result) == "table" and isModifier(result) then -- `type` first (round14, as `Source`'s `checkSettable`)
			-- `H-205` history: this used to be a hand-counted level 3; the walker
			-- (`H-231`) picks the frame. Q7 셋째 (a) (사용자 결정 2026-09-07): OUTERMOST -
			-- `_recompute` is lazy, so when dispatch forces it first the nearest tagged
			-- frame is `StateHandler.luau` (quad internals, `H-416`); the user's entry line
			-- (their `drive`/creation) is the useful one.
			Err.errorBefore("Quad0181 State: a Compute function returned a Modifier - State/Source cannot hold Modifiers", SURFACE) -- error-code: shared
		end
		-- Written even when an upstream moved during fn (UB - the counters then disagree and the next `Get`
		-- recomputes): validity is held by the two counters, and `_cache` is also the next run's `previous`.
		self._cache = result
		self._cacheCurrCount = gen -- only on success: a thrown fn never marks the cache valid
	end

	function Impl.Get(self: any): any
		-- ONE pass (user decision 2026-10-01 - the `H-198` restart loop is gone). Counter mismatch catches
		-- Sets our `_receive` saw (`H-85`); `Refresh` drift catches an upstream that moved where `_receive`
		-- never hears it (behind a closed gate - a defined path, so this pre-check stays). Values only -
		-- notification still waits for the real emit. The old loop re-checked AFTER the recompute, which only
		-- matters when something moved DURING fn - a Set or a yield inside a Compute fn, both undefined
		-- (`source-state-plan.md` "Compute 순수성"): a value read then may be one wave behind.
		if self._cacheCurrCount ~= self._cacheTargetCount then
			self:_recompute()
		elseif self._valueEpochMap:Refresh() then
			self:_invalidate()
			self:_recompute()
		end
		return self._cache
	end

	-- ── derived-node methods (shared by Source through `__index`) ─────
	local function passThrough(s: any)
		return s:Get()
	end

	-- `H-199`: a nil dep must error, not vanish -`deps[#deps + 1]` would drop it
	-- silently AND shift later deps left, so `fn`'s positional lazy-dep args land
	-- in the wrong slots. Index numbering matches `newNode`'s (self is dep #1).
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

	-- 2026-09-15: renamed from `With` (user decision - same word as the `...deps` of Compute/Effect)
	function Impl.Depend(self: any, ...: any): any
		return newNode(collectDeps(self, ...), passThrough) -- value is `self`'s, subscriptions are wider
	end

	function Impl.Compute(self: any, fn: any, ...: any): any
		if type(fn) ~= "function" then
			-- `H-202`: without this the crash lands at the first `Get` deep inside
			-- `_recompute` - sibling surfaces (Gate/Observer/Apply) all validate here.
			Err.errorBeforeNearest(`Quad0187 State: Compute fn must be a function (got {typeof(fn)})`, SURFACE)
		end
		return newNode(collectDeps(self, ...), fn) -- one node: edges only, no combining node
	end

	-- ── GateNode (`gate-plan.md` "`GateNode` 조립") - same layer as a ComputeNode ──
	local GateImpl = setmetatable({}, { __index = Impl })
	GateImpl.__index = GateImpl
	function GateImpl.__tostring(self: any): string -- metamethods do not inherit through `__index`
		return describe(self, "Gate")
	end

	local function newWithheld()
		return setmetatable({}, WEAK_KEY_MT) -- `H-9`: every withheld table is weak-keyed, the swapped-in one too
	end

	-- The ONLY exception to 4: the emit map is Peeked at receive time and
	-- written at flush (`Sync(batch)`), so "what I have sent downstream" stays true.
	function GateImpl._receive(self: any, from: any)
		local valueChanged = self._valueEpochMap:Update(from)
		local emitChanged = self._emitEpochMap:Peek(from) -- Peek, not Update (`H-72`)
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
			return false -- (1) empty batch: nothing at all (8번)
		end
		self._withheld = newWithheld() -- (2) swap, never clear - nested waves get a fresh table
		if commit == false then
			return true -- discard (`H-55`): no Sync, no propagation
		end
		self._emitEpochMap:Sync(batch) -- (3) BEFORE propagating, all at once
		emitDown(self, batch) -- (4) the detached batch is the payload - the gate itself never is
		return true
	end

	-- `state:Gate(setup)`; `setup(emit) -> onUpstreamEmit`. Returns a State<T> (same T).
	function Impl.Gate(self: any, setup: any): any
		if type(setup) ~= "function" then
			Err.errorBeforeNearest(`Quad0188 State: Gate setup must be a function (emit) -> onUpstreamEmit (got {typeof(setup)})`, SURFACE)
		end
		local node = newNode({ self }, passThrough, GateImpl) -- StateBrand + seeding + `_hold` like any node
		node._withheld = newWithheld()
		node._onUpstreamEmit = Void -- until setup returns: a throwing setup must not leave a nil callee
		-- `H-200` (b): detach while user code (`setup`) runs - whether it THROWS or
		-- returns garbage, no zombie subscriber is left behind (no pcall needed). The
		-- window is unobservable: the withheld set stays empty while detached.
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
	-- (`source-state-plan.md` "`state:Observer(fn)`"). Body lives in `Observer.luau`.
	function Impl.Observer(self: any, fn: any?): any
		if fn ~= nil and type(fn) ~= "function" then
			Err.errorBeforeNearest(`Quad0190 State: Observer fn must be a function or nil (got {typeof(fn)}) - nil makes the always-observe utility`, SURFACE)
		end
		return ObserverImpl.new(self, fn)
	end

	-- Private (round14, user decision 2026-10-06 - debug detector 1): the one creation path for quad's own
	-- bookkeeping Observers (Slot position math, `:List`'s data Observer, the per-position length
	-- Observers). Same handle as `:Observer(fn)`, born `_internal` - before its install run, so the
	-- upstream-feedback debug check skips the install window too. Untagged: never a user entry.
	function Impl._internalObserver(self: any, fn: any): any
		return ObserverImpl.new(self, fn, true)
	end

	function Impl.Apply(self: any, factory: any): any
		if type(factory) == "function" then
			return (factory :: any)(self)
		end
		if type(factory) ~= "table" or type(factory.__apply) ~= "function" then
			Err.errorBeforeNearest(`Quad0191 State: Apply factory must be a function or an object with an __apply method (got {typeof(factory)})`, SURFACE)
		end
		return (factory :: any):__apply(self) -- method form: `self` there is the factory object (`H-158`)
	end

	-- `H-231`: public surface joins the shared error-namespace tag layer
	Err.setFuncLevel(SURFACE, Impl.Get, Impl.Depend, Impl.Compute, Impl.Gate, Impl.Observer, Impl.Apply)

	return Impl
end

local function Init(module: any)
	implsOf(module).State = createImpl(module)
	-- [2026-10-01 user decision] the State VALUE's dispatch handler (StateHandler - unwrap and re-dispatch
	-- `index + 1` on every emission) is registered here, by the module that defines State (`H-278`,
	-- Effect/Observer shape), not by `InitDispatch` - "Dispatch 가 코어 객체들을 아는 방향이 되지 않아야".
	module:RunInit(InitDispatch) -- idempotent pull (the `H-174` idiom)
	StateHandler.register(module.Dispatch, module)
end

local function implFor(module: any)
	local impl = implsOf(module).State
	if impl == nil then
		error("Quad0192 State: State.Init(module) has not run for this quad instance", 1) -- invariant check; every caller pulls it in first (`H-177`)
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
