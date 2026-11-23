--!strict
--[[
	Debounce / Throttle - time-based emit gates, as POLICIES on top of
	`state:Gate`, driven by the injected `setTimeout`/`clearTimeout` ops.
	"plan" below is debounce-throttle-plan.md (1-1 the one-bit model, 5 API shape,
	5-4 control handles, 6 injected ops, 7 window/timer policy); gate-plan 5 is the
	`b:Policy(emit)` delegation with its two paths.

	  Debounce{ Time, Leading?, Trailing?, MaxTime?, Handle? } -> factory
	  Throttle{ Time, Leading?, Trailing?, Handle? }           -> factory
	  state:Apply(factory)   -- one GateNode per Apply (own Blocker, own timers)
	  factory:Flush() / factory:Cancel()   -- broadcast to every gate it made
	  opts.Handle (a Ref passed as RefInMarker<GateHandle?>) is Set with { Flush, Cancel } at Apply time

	One implementation, one bit (`reset`): Debounce = the signal restarts the
	window; Throttle = the window length is fixed. Leading/trailing/reopen-after-
	pass are identical (plan 1-1). Semantics are (A) emit-gate: the gate only
	DEFERS downstream notification -`:Get()` inside a window is the latest value
	(plan 4).

	Wiring (gate-plan 5): the upstream-emit path goes through
	`pass()` = `blocker:Policy(emit)` - while a window is open the Blocker is On
	(the converse does not hold during a timer-path commit: window closed, Blocker
	still On until the flush returns), so `pass()` withholds or passes; the timer/handle path calls the
	gate's `emit()` / `emit(false)` directly and uses its return value ("was
	anything withheld") - the ONLY channel to the withheld set, which
	is why there is no `pending` flag here (it could drift from the set). Every commit
	flushes through the direct `emit()` FIRST and settles the window after -
	`Blocker:Off()`/`OffWithoutEmit()` are never used as the flush (they run the
	handle blind: no return value, and `OffWithoutEmit` would discard a live
	batch); the Blocker is flipped Off only on an empty set. A re-entrant
	upstream emit during a flush lands in the fresh set: withheld if the window
	was still counted open (Blocker On), and if it opened the next window itself
	that window is kept (never two windows). `Flush` with nothing withheld is a
	true no-op (the running window is untouched).
	Ref: H-32 H-86 H-118

	MaxTime uses a second timer (plan 7 form (b)), not `min(Time, deadline -
	os.clock())` (6-1): base stays clock-free so a virtual-time backend (the
	test mock) is fully deterministic (plan 11, deterministic tests on a virtual clock).
	The min-form is a later optimization behind the same surface.

	Time sampling (plan 5-2 - polling, no subscription): `Time` is read at every
	`openWindow` (the signal path, the trailing reopen in `commitIdle`, `Flush`), right
	before the schedule and before any state change. `MaxTime` is read once per
	signal at the entry, into a local - only when `Trailing` can arm it.
	There is no entry cache of `Time`: it would guard only one of the timer path's throw
	sites (a bad Time read) while a throwing downstream callback leaves the same half
	state, and it would make a Time change reach the reopened window one signal late.
	So a Time State gone bad between signals throws
	inside the timer callback (or the `Flush` line) when the window reopens - the
	callback ran `closeWindow(); clearCap(); emit()` first, so the batch went out and the
	gate is left Blocker On with no window until the next signal (that signal is withheld
	and goes out trailing after Time; a Leading gate loses one leading edge). A
	downstream callback that throws inside `emit()` leaves the same shape. Exception-
	safety contract: a throw is not recovered - observed, not a contract.
	Ref: 2026-09-27 2026-10-02 H-509 H-542 Q55 (b) E12 round10 round11 round13 round14

	Calling this gate's own `handle:Cancel()`/`Flush()` from a callback its flush reached
	is undefined: observed, the commit reopens a window and the next leading signal waits one Time.
	`q.debug` reports both shapes, from any flush of this gate - the window-end/cap commit, the
	handle `Flush`, and a leading pass (`checkHandleInFlush` below).
	Ref: 2026-09-08 2026-10-02 H-570 round9 (h) round11

	GC (plan 8): a pending timer holds its gate through the callback upvalues
	for at most 2 x Time after the last signal (the window that a pass reopens
	must see an empty set before the gate goes idle) - bounded, self-healing. The
	factory tracks its gates weak-key (5-4) so it never pins them; the strong
	owner of a gate's handle table is the `onUpstreamEmit` closure (same idiom
	as `Blocker`'s handle ownership). An `opts.Handle` Ref the USER holds
	does pin the gate (Ref -> h -> emit -> GateNode -> upstream chain) - that is the
	user's keep, same as holding the gated State itself.
	Ref: H-63
]]

local Brand = require("./Brand")
local Blocker = require("./Blocker")
local QuadTypes = require("../luau_packages/quad_types")
local Err = require("./ErrorNamespace")
local debugPrint = require("./DebugPrint") -- `q.debug` diagnostics (prefix + one channel)

local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE
local isState = Brand.isState
local isRef = Brand.isRef

type Timeout = QuadTypes.Timeout

local WEAK_KEY_MT = { __mode = "k" }

-- `Time` is read at each window open, `MaxTime` once per upstream signal at the gate's entry
-- (plan 5-2: polling, no subscription - an already scheduled timer keeps its delay; `MaxTime`
-- is not read at all when `Trailing = false`).
-- Ref: H-542
local function readTime(name: string, field: string, t: any): number
	local v = if isState(t) then t:Get() else t
	-- `math.huge` is a number, not NaN and >= 0, so without its own test it would pass and the gate
	-- would hold its withheld value until `Flush` (Throttle: forever after the leading pass). A number
	-- tail shows the value - `(got number)` says nothing for -1 or inf.
	-- Ref: 2026-09-28 Q100 (a) Q90 6) round13
	if type(v) ~= "number" or v ~= v or v < 0 or v == math.huge then
		-- reached from emit depth (upstream signal), from timer callbacks and from `Flush` - outermost
		Err.errorBefore(
			`Quad0039 {name}: {field} must be a non-negative number less than math.huge (got {if type(v)
					== "number"
				then tostring(v)
				else typeof(v)})`,
			SURFACE
		)
	end
	return v
end

local function checkTime(name: string, field: string, t: any, optional: boolean)
	if t == nil then
		if optional then
			return
		end
		Err.errorBeforeNearest(`Quad0040 {name}: {field} is required (a number of seconds or a State<number>)`, SURFACE)
	end
	if isState(t) then
		return
	end
	if type(t) ~= "number" or t ~= t or t < 0 or t == math.huge then -- finite only (see readTime)
		Err.errorBeforeNearest(
			`Quad0041 {name}: {field} must be a non-negative number less than math.huge, or a State<number> (got {if type(
					t
				) == "number"
				then tostring(t)
				else typeof(t)})`,
			SURFACE
		)
	end
end

local function checkFlag(name: string, field: string, v: any)
	if v ~= nil and type(v) ~= "boolean" then
		Err.errorBeforeNearest(`Quad0042 {name}: {field} must be a boolean (got {typeof(v)})`, SURFACE)
	end
end

-- debug-only checks (the debug layer; kept out of the logic below)
-- A downstream callback reached by this gate's own flush that calls this gate's `Cancel` - or `Flush`
-- again - is undefined. With
-- `q.debug` on, both handle methods walk the call stack (from their CALLER's frame - level 3: this check
-- is 1, the method itself 2, so a `Flush` never meets its own frame) for the flush frames of ITS gate and
-- print one line; the call goes on unchanged. The flush frames: `commitIdle` (window end / MaxTime
-- cap), the handle `Flush`, and `onUpstreamEmit` - whose
-- leading pass (`pass()` with the Blocker Off) flushes downstream from inside it. Closure identity, so a
-- call inside another gate's flush is not reported. No field: the stack unwinds by itself, so a throw
-- leaves nothing behind (the Observer feedback detector's reasoning).
-- Ref: 2026-10-06 H-570 Q174 round9 (h) round11 round14, architecture.md debug layer
local function checkHandleInFlush(name: string, method: string, commitIdle: any, flush: any, onUpstreamEmit: any)
	local level = 3
	while true do
		local f = debug.info(level, "f")
		if f == nil then
			return
		end
		if f == commitIdle or f == flush or f == onUpstreamEmit then
			debugPrint(
				`{name}: handle:{method}() was called from a callback this gate's own flush reached (undefined - the window may reopen); call it outside that callback`
			)
			return
		end
		level += 1
	end
end

local FactoryImpl = {}
FactoryImpl.__index = FactoryImpl
function FactoryImpl.__tostring(self: any): string
	return `{self._name}(Time={tostring(self._opts.Time)})`
end

-- Broadcast (plan 5-4): snapshot before walking - a flush can propagate into
-- user code that applies this factory again (new gate mid-walk).
local function eachHandle(self: any, method: string)
	local snapshot = {}
	for handle in self._instances do
		snapshot[#snapshot + 1] = handle
	end
	for _, handle in snapshot do
		handle[method](handle)
	end
end

function FactoryImpl.Flush(self: any)
	eachHandle(self, "Flush")
end

function FactoryImpl.Cancel(self: any)
	eachHandle(self, "Cancel")
end

-- Applicative factory, method form: `state:Apply(Debounce{...})`.
-- Ref: H-158
function FactoryImpl.__apply(self: any, state: any): any
	if not isState(state) then
		Err.errorBeforeNearest(`Quad0018 {self._name}: Apply target must be a State (got {typeof(state)})`, SURFACE) -- error-code: shared
	end
	local module, opts, name = self._module, self._opts, self._name
	local reset, leading, trailing = self._reset, self._leading, self._trailing
	local maxTime = opts.MaxTime
	if opts.Handle ~= nil and opts.Handle.Value ~= nil then
		-- one Ref targets ONE :Apply - a shared factory reused with the same Handle
		-- would silently overwrite the first gate's handle.
		-- BEFORE `state:Gate` (a gate raised after the node exists leaves an
		-- orphan subscriber on the upstream - check before any state change) and
		-- OUTERMOST (this frame is tagged, so Nearest would blame State.luau -
		-- the quad-error "guard reached only through tagged frames" rule).
		-- Ref: 2026-09-08 H-509 H-517 Q7 round9 (j)
		Err.errorBefore(
			`Quad0044 {name}: Handle is already filled - one Handle Ref per :Apply (make a new Ref, or drop Handle and use the factory's :Flush()/:Cancel() broadcast; a Ref with a non-nil default is rejected the same way)`,
			SURFACE
		)
	end

	-- the per-gate handle: Flush/Cancel + the timer state (fields, not
	-- upvalues, so the ONE table is what every closure - and the registry - sees)
	local h: any = { _window = nil :: Timeout?, _cap = nil :: Timeout? }

	-- `emit` annotated: `state` is `any` here, so an unannotated parameter is inferred from
	-- its first use (`emit()` -> `() -> boolean`) and `emit(false)` becomes an arity error
	-- under the new solver (LSP `Luau1008`).
	-- Ref: 2026-09-08
	local gated = state:Gate(function(emit: QuadTypes.GateEmit)
		local b = Blocker()
		local pass = b:Policy(emit)
		local onWindowEnd, onCap, onUpstreamEmit

		local function closeWindow()
			if h._window ~= nil then
				module.Backend.clearTimeout(h._window)
				h._window = nil
			end
		end
		local function clearCap()
			if h._cap ~= nil then
				module.Backend.clearTimeout(h._cap)
				h._cap = nil
			end
		end
		local function openWindow()
			-- read + schedule BEFORE any state change: a throwing Time read or a missing
			-- backend must not leave the Blocker On with no window on the signal path. On
			-- the timer path the Blocker is still On from the window that just ended, so a
			-- throw here leaves that shape until the next signal (header - not recovered, observed)
			-- Ref: H-392 H-445 H-509
			local t = module.Backend.setTimeout(onWindowEnd, readTime(name, "Time", opts.Time))
			b:On() -- inside a window: upstream emits are withheld by `pass()`
			h._window = t
		end
		-- idle = no timers + Blocker Off. ONLY on an empty withheld set: `Blocker:
		-- OffWithoutEmit()` is not a flag flip - it runs the registered handle with
		-- `emit(false)`, which would DISCARD a non-empty batch (spec 2 caught this).
		local function goIdle()
			closeWindow()
			clearCap()
			b:OffWithoutEmit()
		end
		-- Timer-path commit: the window is over (expired or cut by the cap). Flush
		-- FIRST through the direct `emit()` (gate-plan 5 two paths - the Blocker is
		-- still On, which is fine: the handle is not involved), THEN settle the
		-- state: if a re-entrant upstream emit already opened the next window, keep
		-- it (its signal sits in the fresh set - it was withheld, not passed); else
		-- reopen if anything went through (minimum Time until the next pass), or go
		-- idle. Shared by window end (trailing) and the MaxTime cap.
		-- Assigned to a forward-declared local (like `onWindowEnd`/`onCap`/`onUpstreamEmit`) so `-O2` cannot
		-- inline it: the debug handle check looks for this frame (`luau-compile --remarks -O2` showed
		-- both direct call sites inlined).
		-- Ref: Q174 2 (3) round14
		local commitIdle
		function commitIdle()
			closeWindow()
			clearCap()
			local had = emit()
			if h._window ~= nil then
				return
			end
			if had then
				openWindow()
			else
				goIdle() -- empty set: OffWithoutEmit is a no-op flush = flag only
			end
		end

		function onWindowEnd()
			h._window = nil -- expired, not cancelled
			if trailing then
				commitIdle()
			else
				emit(false) -- Trailing = false: the batch is DISCARDED (OffWithoutEmit alone would not empty it)
				goIdle()
			end
		end

		function onCap()
			h._cap = nil
			commitIdle() -- the running window is cancelled inside (goIdle) and reopened if anything passed
		end

		-- Handle-path commit (5-4): flush now; only if something went through does
		-- the window restart from now. With nothing withheld this is a true no-op -
		-- the running window (if any) is untouched (idempotent Flush).
		function h.Flush(_self: any)
			if module.debug then
				checkHandleInFlush(name, "Flush", commitIdle, h.Flush, onUpstreamEmit)
			end
			if emit() then
				closeWindow()
				clearCap()
				openWindow()
			end
		end
		function h.Cancel(_self: any)
			if module.debug then
				checkHandleInFlush(name, "Cancel", commitIdle, h.Flush, onUpstreamEmit)
			end
			emit(false) -- drop, no propagation (set now empty -> goIdle is safe)
			goIdle()
		end
		-- the per-gate handle is public surface (reference sugar/03) - without the tag a throw
		-- inside `Flush` (backend `setTimeout` missing) would blame this file while the factory's
		-- broadcast `Flush` blames the user's line
		-- Ref: H-55 H-541 round11 (probe C')
		Err.setFuncLevel(SURFACE, h.Flush, h.Cancel)

		-- synchronous; the gate already merged the source into its set. Named (not returned inline) so the
		-- debug handle check above can recognise its frame (a leading pass flushes from inside it).
		function onUpstreamEmit()
			-- MaxTime: read here, before any state change - a cap read at the tail would throw
			-- after `pass()`/`openWindow()` had moved the Blocker and timer. Only when it can be
			-- armed - a `Trailing = false` Debounce "does nothing" with MaxTime (reference
			-- sugar/03), so it must not validate it either (an invalid State there would throw on
			-- `:Set`) nor re-run a Compute State every signal
			-- Ref: 2026-09-17 H-509 H-542 round11 (probe C')
			local maxT = if maxTime ~= nil and trailing then readTime(name, "MaxTime", maxTime) else nil
			-- `held` = "this signal is withheld, not passed" - read the Blocker BEFORE
			-- anything below flips it: a re-entrant emit during a timer-path
			-- commit sees no window but a still-On Blocker, so `pass()` withholds
			-- Ref: H-510
			local held = b.Blocking or not leading
			if h._window == nil then
				-- idle: a leading gate passes now (Blocker is Off -> `pass()` flushes),
				-- otherwise withhold first
				-- the callers must not flip state BEFORE openWindow's read+schedule - a throwing
				-- Time read (bad State value, missing backend) would leave Blocker On with no window
				-- and the signal withheld until the next emit.
				-- Non-leading: open first (schedules, then On), then withhold. Leading: pass while Off,
				-- then open - a throw there leaves the gate idle, which is consistent.
				-- Ref: 2026-09-16 H-509 hunt B
				if not leading then
					openWindow()
					pass()
				else
					pass()
					if h._window == nil then -- guard: a re-entrant emit during the pass may have opened it
						openWindow()
					end
				end
			else
				pass() -- Blocker is On -> withheld
				if reset then -- the one bit: Debounce restarts the window, Throttle keeps it
					-- schedule the new window before dropping the old one (same ordering rule): if
					-- the Time read or the backend throws, the old window still ends the batch
					local old = h._window
					openWindow()
					module.Backend.clearTimeout(old)
				end
			end
			-- MaxTime (Debounce only): a second timer the signal never resets - armed
			-- when something is withheld and only if trailing can pass it.
			if held and maxTime ~= nil and trailing and h._cap == nil then
				h._cap = module.Backend.setTimeout(onCap, maxT :: number)
			end
		end
		return onUpstreamEmit
	end)

	self._instances[h] = true -- weak-key (plan 5-4): the gate's closure owns `h`, not the factory
	if opts.Handle ~= nil then
		opts.Handle:Set(h) -- the "already filled" gate ran first, above
	end
	return gated
end

local KNOWN_OPTIONS = { Time = true, Leading = true, Trailing = true, MaxTime = true, Handle = true }

local function make(module: any, name: string, reset: boolean, opts: any): any
	if type(opts) ~= "table" then
		Err.errorBeforeNearest(`Quad0045 {name}: options must be a table (got {typeof(opts)})`, SURFACE)
	end
	-- unknown keys (typos) are reported only under `q.debug`, and execution
	-- continues - non-fatal blame with a cost belongs to the debug layer
	-- Ref: 2026-09-15
	if module.debug then
		for key in opts do
			if not KNOWN_OPTIONS[key] then
				debugPrint(
					`{name}: unknown option "{tostring(key)}" is ignored (known: Time, Leading, Trailing, MaxTime, Handle)`
				)
			end
		end
	end
	checkTime(name, "Time", opts.Time, false)
	checkFlag(name, "Leading", opts.Leading)
	checkFlag(name, "Trailing", opts.Trailing)
	if reset then
		checkTime(name, "MaxTime", opts.MaxTime, true)
	elseif opts.MaxTime ~= nil then
		Err.errorBeforeNearest(
			"Quad0046 Throttle: MaxTime is Debounce-only (a throttle already passes every Time)",
			SURFACE
		)
	end
	if opts.Handle ~= nil and not isRef(opts.Handle) then
		Err.errorBeforeNearest(`Quad0047 {name}: Handle must be a Ref (got {typeof(opts.Handle)})`, SURFACE)
	end
	-- defaults differ per name (plan 5-3 table); both false passes nothing -> error
	local leading = if reset then opts.Leading == true else opts.Leading ~= false
	local trailing = opts.Trailing ~= false
	if not leading and not trailing then
		Err.errorBeforeNearest(`Quad0048 {name}: Leading and Trailing both false would pass nothing through`, SURFACE)
	end
	return setmetatable({
		_module = module,
		_name = name,
		_opts = opts,
		_reset = reset,
		_leading = leading,
		_trailing = trailing,
		_instances = setmetatable({}, WEAK_KEY_MT),
	}, FactoryImpl)
end

-- Per-instance: the factories read the module's injected
-- `setTimeout`/`clearTimeout` at schedule time (a provider may install them
-- after the factory was made).
-- Ref: H-174
local function Init(module: any)
	local function Debounce(opts: any): any
		return make(module, "Debounce", true, opts)
	end
	local function Throttle(opts: any): any
		return make(module, "Throttle", false, opts)
	end
	module.Debounce = Debounce
	module.Throttle = Throttle
	-- Tag as public surface functions so their errors blame the caller
	-- Ref: H-231
	Err.setFuncLevel(SURFACE, Debounce, Throttle)
end

Err.setFuncLevel(SURFACE, FactoryImpl.Flush, FactoryImpl.Cancel, FactoryImpl.__apply)

return { Init = Init }
