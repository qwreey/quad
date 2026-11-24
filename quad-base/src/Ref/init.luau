--!strict
--[[
	Ref - general value box: `.Value` / `.Revision` / `:Set` / `:Callback` /
	`:WeakCallback` / `:Uncallback` / `:Wait(thread?)` / `:Unwrap()` / `:UnwrapWait()` + `isRef`,
	and `EpochBrand` membership. `PreRef`/`PostRef` live in their own files
	(same runtime, brand + `_fired`); the dispatch handlers are at the bottom.
	Ref: H-128 ROADMAP.md M2, M8 unit 1

	The contract:
	  - the surface returns self from mutations; an already filled Ref calls
	    a new callback once on registration;
	  - `.Callbacks` is a set, not an array (dedup contract), snapshotted
	    before iterating;
	  - `:WeakCallback(fn)` uses the weak-key table `.WeakCallbacks` - Weak is
	    the primitive and `:Callback` only adds the GC keep;
	  - `:Set(value)` order is value -> revision -> callbacks (the code below
	    is that block);
	  - a Ref satisfies `Epoch` (`.Revision`, brand); the revision bump is the
	    uint32 wrap-around decrement `bit32.bnot(-rev)`; only `==`/`~=` are contract.
	Ref: ref-plan.md (API shape, Callbacks is a set, WeakCallback, Set order, Ref satisfies Epoch), state-epoch-plan.md 2

	Single type parameter, `Ref<T>(T) -> Ref<T>`: a nil-able slot is widened
	by the caller, `Ref<<T?>>(nil)`.
	Ref: ref-plan.md (generic signature)

	Callback signature is `fn(value, ref)` - the second argument is the Ref
	itself, i.e. the `Epoch` a consumer (`Effect`) feeds to `EpochMap:Update`.
	Plain user callbacks just ignore it.

	`Ref` is NOT a State: no emit propagation, no `Get`/`Compute`. Being an
	`Epoch` only means "carries a mark distinguishable from the previous one".
]]

local Brand = require("./Brand")
local DebugKeyFilter = require("./DebugKeyFilter")
local QuadTypes = require("../luau_packages/quad_types")
local Err = require("./ErrorNamespace")
local Relate = require("./Relate")
local Void = require("./Void")
local InitDispatch = require("./Dispatch")
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

export type Ref<T> = QuadTypes.Ref<T>
type Callback<T> = QuadTypes.RefCallback<T>

local RefBrand = Brand.RefBrand
local EpochBrand = Brand.EpochBrand

local WEAK_KEY_MT = { __mode = "k" }

local RefImpl = {}
RefImpl.__index = RefImpl
-- phantom type fields: never called - the TYPE carries T in a
-- contravariant slot (`__quadRefIn`, so class-checked children admit ancestor boxes) and in a covariant one
-- (`__quadRefOut`, for `RefOutMarker`). They live on the metatable (one slot each, `__index`-resolved) rather
-- than per instance: the value is identical for every Ref and the type marker rule only asks that the fields
-- read as the type promises.
-- Ref: 2026-11-06 H-300 H-321 M8 3)
RefImpl.__quadRefIn = Void
RefImpl.__quadRefOut = Void
-- `__tostring`: the nominal kind (PreRef/PostRef carry their type marker on the instance) + the
-- current value
-- Ref: 2026-09-08 H-300 advisory recommendation 1
function RefImpl.__tostring(self: any): string
	local kind = if rawget(self, "__quadPreRef")
		then "PreRef"
		elseif rawget(self, "__quadPostRef") then "PostRef"
		else "Ref"
	return `{kind}({tostring(self.Value)})`
end

function RefImpl.Set<T>(self: Ref<T>, value: T): Ref<T>
	-- the public `Ref<T>` declares these `read` - only the owner writes, through the impl view
	local w = self :: any
	w.Value = value -- (1) settle the value first
	w.Revision = bit32.bnot(-self.Revision) -- (2) before callbacks

	-- (3) snapshot before iterating: registering/unregistering during
	-- the walk must not disturb the iteration.
	-- `table.clone` + set-merge - cheaper than rebuilding an array, and the
	-- strong plain clone keeps weak-registered callbacks alive for the walk.
	-- Both-table dedup is free (set semantics); `:Wait()` puts its thread
	-- waiters in `.Callbacks` only, so draining below stays right.
	-- Ref: 2026-08-31 2026-09-15 H-23 H-108 H-208
	local callbacks = self.Callbacks
	local weakCallbacks = self.WeakCallbacks
	local snapshot: { [any]: true } = table.clone(callbacks)
	for k in weakCallbacks do
		snapshot[k] = true
	end
	local revision = self.Revision
	for k in snapshot do
		if self.Revision ~= revision then
			-- a callback re-entered `:Set`: that inner walk already delivered the
			-- newer value to everyone, so this walk drops the rest - a callback
			-- never receives a stale value.
			-- Ref: 2026-08-28 H-169
			break
		end
		if callbacks[k] == nil and weakCallbacks[k] == nil then
			continue -- released while we were walking
		end
		if type(k) == "thread" then
			callbacks[k] = nil -- waiters are consumed
			-- the Ref itself, not the value. `resume` never raises; the immediately
			-- returned failure is re-raised here (a later yield's fate is out of our
			-- hands), per the "no pcall" contract.
			-- `Wait(thread)` may have registered the CURRENT coroutine,
			-- and resuming a running coroutine is a raw VM error with no position -
			-- say what happened instead
			-- Ref: H-170 H-411
			local status = coroutine.status(k)
			if status == "dead" then
				-- the thread finished or was `coroutine.close`d since it registered - e.g. a `co`
				-- also registered on another Ref that woke it first (coordinating one thread across
				-- Refs is not defined by quad). The registration is simply spent (consumed above);
				-- resuming would raise an id-less "cannot resume dead coroutine" and cut this walk short.
				-- Ref: 2026-09-30 2026-10-01 Q136 1) round13
				continue
			end
			-- "normal" = the waiter resumed us
			-- Ref: H-426
			if status == "running" or status == "normal" then
				Err.errorBeforeNearest(
					`Quad0130 Ref: cannot :Set from the coroutine that is waiting on this Ref, nor from one it resumed (Wait(thread) registered a {status} coroutine)`,
					SURFACE
				)
			end
			local ok, err = coroutine.resume(k, self)
			if not ok then
				error(err, 0) -- error-code: rethrow
			end
		else
			-- value + the Ref itself (= `Epoch`). The cast only quiets the checker:
			-- `k` comes from a `{ any }` snapshot and the `thread` branch is above.
			(k :: Callback<T>)(value, self)
		end
	end
	return self
end

-- "Weak" is the primitive: same behaviour, same guards, only the GC keep
-- removed. Registration calls the callback once right away with whatever
-- is there - nil/unset included (the nil guard is the caller's, see
-- lifecycle-hooks-plan).
-- Without the gate nil would die at `WeakCallbacks[nil]`, a non-function at the call -
-- both VM lines inside this file. One gate, three doors.
-- Ref: H-120 H-473 G-22 (Gemini review 5)
local function checkCallback(fn: any, surface: string)
	if type(fn) ~= "function" then
		Err.errorBeforeNearest(`Quad0132 {surface}: callback must be a function (got {typeof(fn)})`, SURFACE)
	end
end

function RefImpl.WeakCallback<T>(self: Ref<T>, fn: Callback<T>): Ref<T>
	checkCallback(fn, "Ref:WeakCallback")
	self.WeakCallbacks[fn] = true
	fn(self.Value, self)
	return self
end

function RefImpl.Callback<T>(self: Ref<T>, fn: Callback<T>): Ref<T>
	checkCallback(fn, "Ref:Callback")
	self.Callbacks[fn] = true -- the strong keep, on top of the weak primitive
	fn(self.Value, self)
	return self
end

-- `:Wait(thread?)` - the waiter side of the thread-key branch in `:Set`.
-- No argument: capture the running coroutine, register it as a waiter and
-- yield here; `:Set` consumes the key and resumes it with the Ref itself, so
-- `ref:Wait().Value` reads the fresh value. ALWAYS waits for the NEXT `:Set`,
-- filled or not (`nil` is a legitimate value in `Ref<<T?>>`, so "filled" is
-- not decidable here; wait for a filled value with
-- `while not ref.Value do ref:Wait() end`, since `:Set(nil)` also wakes).
-- An explicit thread: register only and return at once - a coroutine can
-- only suspend itself, never someone else's already-suspended thread.
-- Dedup is free (set semantics).
-- Ref: M8 brief 0 Q5 (a), ref-plan.md (API shape)
function RefImpl.Wait<T>(self: Ref<T>, thread: thread?): Ref<T>
	if thread ~= nil then
		if type(thread) ~= "thread" then
			Err.errorBeforeNearest(
				`Quad0133 Ref: Wait(thread) argument must be a thread (got {typeof(thread)})`,
				SURFACE
			)
		end
		self.Callbacks[thread] = true
		return self
	end
	if not coroutine.isyieldable() then
		-- a raw `coroutine.yield` here would surface as the host's
		-- "attempt to yield across metamethod/C-call boundary" with quad blamed
		-- (review finding) - say what the caller did wrong instead
		Err.errorBeforeNearest(
			"Quad0134 Ref: Wait() must be called from a yieldable coroutine (pass a thread to register a waiter without yielding)", -- error-code: shared
			SURFACE
		)
	end
	local running = coroutine.running()
	self.Callbacks[running] = true
	coroutine.yield() -- resumed by `:Set` with `self` - the return below is the same value
	return self
end

-- Detaches a user-registered callback. Both tables - a weakly registered
-- callback is otherwise impossible to remove and keeps firing.
-- Dedup on registration means there is never a "how many times" question.
function RefImpl.Uncallback<T>(self: Ref<T>, fn: Callback<T>): Ref<T>
	checkCallback(fn, "Ref:Uncallback")
	self.Callbacks[fn] = nil
	self.WeakCallbacks[fn] = nil
	return self
end

-- `:Unwrap()`: the runtime guarantee a `PreRef`
-- placed in a children array is filled before any event callback can run has no
-- type-level counterpart (`Ref<Frame?>`), so every callback needed an `if v then`.
-- Returns the value or raises at the caller's line; the TYPE strips nil
-- (`QuadTypes.StripNil<T>` type function - measured on both solvers).
-- Ref: 2026-09-08 ref-plan.md (Unwrap)
function RefImpl.Unwrap<T>(self: Ref<T>): any
	local value = self.Value
	if value == nil then
		Err.errorBeforeNearest(
			"Quad0135 Ref:Unwrap: the Ref is empty (Value is nil) - not filled yet, or never placed",
			SURFACE
		)
	end
	return value
end

-- `:UnwrapWait()`: `:Unwrap()` that waits instead of raising. Unlike `:Wait()` it
-- looks at the current value first: filled -> returned at once (no yield, so this
-- also works outside a coroutine); empty -> wait for the next `:Set`, and again
-- while it stays nil (`:Set(nil)`, e.g. a slot retract, also wakes waiters).
-- Ref: desk Q23 (name by debate, audit/naming/ref-wait-unwrap-2026-11-24)
function RefImpl.UnwrapWait<T>(self: Ref<T>): any
	local value = self.Value
	while value == nil do
		if not coroutine.isyieldable() then
			Err.errorBeforeNearest(
				"Quad0134 Ref:UnwrapWait: the Ref is empty and this is not a yieldable coroutine - call it from one (task.spawn) or check .Value first", -- error-code: shared
				SURFACE
			)
		end
		self.Callbacks[coroutine.running()] = true
		coroutine.yield() -- resumed by `:Set`; loop re-reads `.Value`
		value = self.Value
	end
	return value
end

local function Ref<T>(default: T): Ref<T>
	local self = setmetatable({
		Value = default,
		Revision = 0,
		Callbacks = {},
		WeakCallbacks = setmetatable({}, WEAK_KEY_MT),
	}, RefImpl)
	RefBrand:Register(self)
	EpochBrand:Register(self) -- multi-tagging: a Ref is also an Epoch
	return (self :: any) :: Ref<T>
end

-- public surface joins the shared error-namespace tag layer
-- Ref: H-231
Err.setFuncLevel(
	SURFACE,
	RefImpl.Set,
	RefImpl.Callback,
	RefImpl.WeakCallback,
	RefImpl.Uncallback,
	RefImpl.Wait,
	RefImpl.Unwrap,
	RefImpl.UnwrapWait,
	Ref
)

-- dispatch handlers: the module that declares the value registers its leaf handler + guards.
-- The retract follows the plan's pseudocode (order: bindLifetime -> relate:SetWeak -> v:Set),
-- with double-placement prevention and the mirrored dynamic path guard. `Processed*Ref`
-- handlers and the pre-pass are Dispatch's (Dispatch/RefPrePass.luau).
-- Ref: H-278 M8 unit 2, round18 Q4, ref-plan.md (Ref retract, double placement, dynamic path guard)
local function registerDispatchHandlers(module: any)
	module:RunInit(InitDispatch) -- idempotent pull
	local dispatch: QuadTypes.Dispatch = module.Dispatch
	-- (inst, k) -> last bound Ref - spurious re-emit dedup only (closure
	-- capture cannot see across process calls). Weak: `v:Set(inst)`
	-- makes the value reference its own key; v is strongly held by gchold
	-- while bound, so the entry cannot fall out early.
	-- Ref: H-71 H-174 H-266
	local relate = Relate()

	dispatch.addHandler({
		name = "RefLeafHandler",
		keyType = "number", -- only number keys can match (isHandlable checks it too)
		isHandlable = function(_inst: any, k: any, v: any): boolean
			-- array-only leaf; the most specific brands win the other two kinds.
			-- `RefBrand:Is` (not `isRef`, which is the union of all three) - the
			-- exclusions already cover the other two, so three lookups, not five
			return type(k) == "number" and RefBrand:Is(v) and not Brand.isPreRef(v) and not Brand.isPostRef(v)
		end,
		priority = dispatch.HANDLER_PRIORITY_HIGH,
		process = function(inst: any, k: any, v: any, _index: number): (any?, boolean) -> ()
			-- terminal handlers register their array position - no
			-- physical element, so None/0 (shared body: offsetSource -> length)
			-- Ref: H-39 H-484
			module.Bookkeeping.setEmpty(inst, k, inst)

			local old = relate:GetWeak(inst, k) -- read Weak to match the SetWeak write
			if old ~= v then -- same Ref already here -> spurious re-emit, skip both
				module.Backend.bindLifetime(inst, v) -- alive elsewhere -> error here (double placement)
				relate:SetWeak(inst, k, v) -- BEFORE Set (Q4): a callback re-driving this slot dedups
				v:Set(inst)
			end
			return function(nextValue: any?, _retracting: boolean)
				-- nextValue is nil or a new Ref this same handler is about to bind
				if nextValue ~= v then
					module.Backend.unbindLifetime(v) -- v may be placed elsewhere afterwards
					-- clear only when actually standing down (checklist 4) - BEFORE the Set (read, then
					-- write): `Set(nil)` wakes `ref:Wait()` waiters inline and a throwing one (`:Unwrap()`
					-- on nil) would leave this record, so re-placing the same Ref would hit the
					-- `old == v` dedup and never fill it again
					-- Ref: H-256 H-569 round11 (probe K' 3)
					if relate:GetWeak(inst, k) == v then
						relate:SetWeak(inst, k, nil)
					end
					v:Set(nil) -- the ordinary re-set contract, no new channel
				end
			end
		end,
	})
	local function addGuard(name: string, predicate: (any) -> boolean, kind: string)
		dispatch.addHandler({
			name = name,
			isHandlable = function(_inst: any, _k: any, v: any): boolean
				return predicate(v) -- k-agnostic on purpose: the literal array path is
				-- consumed by the pre-pass, so a match here is a type-check bypass
			end,
			priority = dispatch.HANDLER_PRIORITY_FALLBACK,
			process = function(_inst: any, k: any, _v: any, _index: number): (any?, boolean) -> ()
				if type(k) == "number" then
					-- an array slot the pre-pass could not see: the value arrived
					-- through a State/Store (StateHandler unwrap) - say so instead of
					-- blaming the key type
					Err.errorBefore(
						`Quad0136 {kind}: must be a literal array item - it reached array index {k} through a State/Store value, which the pre-pass cannot see`,
						SURFACE
					)
				end
				Err.errorBefore(`Quad0068 {kind}: must be an array item, not the value of a {typeof(k)} key`, SURFACE) -- error-code: shared
				return Void -- unreachable; keeps the contract type
			end,
		})
	end
	addGuard("PreRefDynamicPathGuard", Brand.isPreRef, "PreRef")
	addGuard("PostRefDynamicPathGuard", Brand.isPostRef, "PostRef")
	-- No guard for the plain Ref: it would repeat what Dispatch's no-match message already says for a
	-- branded value at a string key (`Quad0076` "a quad value at a string key: it belongs in a numeric
	-- (array) slot"), and `RefLeafHandler` takes every number key, so a `Quad0136` branch would be
	-- unreachable. The PreRef/PostRef guards above stay - their literal-array-only rule (the pre-pass
	-- cannot see a State/Store-delivered PreRef/PostRef) is not something the no-match message knows.
	-- The debug layer adds one string-key filter for the family (the two guards above stay as they are)
	-- Ref: 2026-10-02 H-567 Q135 round11 round13
	DebugKeyFilter.register(dispatch, "RefStringKeyDebugFilter", function(v: any): string?
		if not Brand.isRef(v) then
			return nil
		end
		return if Brand.isPreRef(v) then "PreRef" elseif Brand.isPostRef(v) then "PostRef" else "Ref"
	end)
end

-- PreRef/PostRef share this body (the Ref runtime as is, only the brand tag
-- differs) - one factory so the marker/_fired conventions cannot drift
-- between the two files. Not a public surface.
-- Ref: M8 2) review, ref-plan.md
local function tagged<T>(default: T, brand: any, markerKey: string): any
	local self: any = Ref(default)
	brand:Register(self)
	self[markerKey] = true -- type marker for the nominal type
	self._fired = false -- one-shot guard the pre-pass flips at consume time
	return self
end

return { Ref = Ref, Init = registerDispatchHandlers, _tagged = tagged }
