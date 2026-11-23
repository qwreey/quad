--!strict
--[[
	InitLifetimeHandle(module) - the four top-level lifetime primitives
	(`bindLifetime`/`unbindLifetime`/`canBound`/`canExecute`) and the error stubs
	for every injected engine op. Base utilities keep only the interface; the backend
	factory injects the engine side by mutation.
	Ref: lifecycle-pattern.md (bindLifetime/canBound/canExecute/unbindLifetime), module-lifecycle-plan.md

	The four primitives are implemented HERE, by quad-base: most of `bindLifetime` is
	quad-base knowledge (the nil gates, the three refusal messages, the Observer/Effect
	hooks, the `.Subscribed` arm of the liveness predicate), and a copy per backend would
	leak base-private hooks into the provider contract, so any small base change would
	force every backend to change. The backend injects only what it alone knows - the
	four hold ops below - and this file composes the primitives on top.
	Ref: 2026-09-18 Q59 round11

	This file knows no value TYPE either (no `isObserver`/`isEffect` branches - extending
	the set must not mean editing the core). One internal capability brand, `BindableBrand`
	(`Brand.luau`, not on `q.`), carries it:
	  - hooks (methods on the member, each OPTIONAL - nil = skipped; each type owns its bodies):
	      `_assertBindable()`  before the commit (may refuse - nothing written yet)
	      `_afterBind(inst)`   after `holdLifetime`        (Observer: catch-up; Effect: Destroying hookup)
	      `_beforeUnbind()`    before `releaseLifetime`    (Effect: drop the Destroying connection)
	  - data, NOT a hook: a member carries the boolean `Subscribed` - the global-path
	    arm of `isBoundAlive` (`canExecute`, every delivery: no user code on that path) and of
	    the refusal message read it directly.
	A value outside the brand has no hooks - pure GC relation (lifecycle-pattern (0.5)).
	A brandless table that happens to carry `_assertBindable` is not asked (no duck typing) -
	a private `_` name, not a public promise. A public registration surface is backlog.
	Ref: 2026-10-01 H-111 H-184 H-229 backlog/bindable-brand-publication.md

	Contract (types in `quad-types`):
	  -- quad-base implements (this file):
	  bindLifetime(inst, value)   -- inst is needed here and only here
	  unbindLifetime(value)       -- early release of one value; no-op if unbound, nil / a primitive is an error
	  canBound(value)  -> boolean -- "may I bind this now?"  true = not bound anywhere
	  canExecute(value)-> boolean -- "may this fire now?"    emit-propagation gate
	  `canBound(v) == not canExecute(v)` - both wrap one predicate (`isBoundAlive` below).
	  -- the backend injects (instance-side knowledge only):
	  holdLifetime(inst, value)   -- put value in inst's strong holder (gchold) and leave the
	                                 liveness evidence (gcconn) on value; throws if inst is not
	                                 quad-owned (quad-roblox) / lazily claims (mock). COMMITS.
	  releaseLifetime(value)      -- the reverse: drop value from its holder, clear the evidence;
	                                 no-op when not held; never touches inst; never runs cleanup.
	  isHeld(value)    -> boolean -- is the evidence on value still alive (gcconn.Connected)?
	  isHeldBy(value, inst) -> boolean -- is value held by THIS inst? (one error-message arm)
	  Names: `hold` is the verb of the existing noun `gchold`, `release` sits next to
	  `Bookkeeping.releaseOwner`; not attach/detach, because `q.Detach` (keep alive) means
	  the opposite of op 2.
	  Ref: 2026-09-18 H-474 Q94

	quad-base knows nothing about Instances, so the injected ops default to stubs
	that error loudly (never a silent no-op - base cannot guess an arbitrary
	engine's "right" default). quad-roblox overwrites them on the module
	instance (`quad-roblox/src/LifetimeHandle.luau`); tests overwrite them with the
	mock backend (`quad-base/test/mock.luau` `installLifetime`).

	They are flat top-level functions, not `LifetimeHandle.bind(...)` -
	first-class primitives handler authors call directly, like `isState`.
	The `onDestroying(inst, fn)` engine op stub is installed here too - it belongs
	to the same backend injection and `Effect` needs it. So are `isInst`/`nativeClaim`/
	`nativeFindChild`/`isClaimed` - the ops classified with `onDestroying` as "cannot be
	composed, so missing = a clear error"; without stubs a bare `Quad.NewModule()`
	would raise a nil-call from `Slot/Elements.luau`/`Claim.luau` and blame quad internals.
	Ref: 2026-09-16 H-97 H-373 architecture.md EngineOps line, slot-plan.md (default implementation)
]]

local Brand = require("./Brand")
local QuadTypes = require("../luau_packages/quad_types")
local Err = require("./ErrorNamespace")
local NotInstalled = require("./NotInstalled")
local SURFACE = QuadTypes.ERROR_LEVEL_SURFACE

local BindableBrand = Brand.BindableBrand

-- Error depth (checklist 0): `errorBefore` (outermost) for EVERY stub: the stub tags
-- ITSELF, so "nearest" is always the stub's direct caller - and in-tree that caller is
-- quad internals (`Observer.luau` `Subscribe` -> `canBound`, `Slot/Elements.luau` ->
-- `isInst`), which would be blamed. Outermost
-- reaches the user's line from both direct and dispatch-depth calls; what it
-- does not serve is any USER CALLBACK running inside a tagged public method
-- (an Observer/Effect fn, `Tag:Apply`, a handler author's `canBound(v)` line) -
-- those blame the public call that ran the callback (untagged stubs).
-- the loud stub factory (`NotInstalled.luau` - one body for the three modules;
-- the blame reasoning above is repeated in that file's header)
-- Ref: H-231 H-348 H-370 H-373 H-378 4 Q7, Q3 2
local function notInstalled(name: string): (...any) -> ...any
	return NotInstalled(
		name,
		"the lifetime primitives / engine ops",
		"; headless tests install their own provider the same way"
	)
end

-- cheap entry gate: only a value with an identity can be bound. A primitive passed to the backend's
-- holder would break it - `bindLifetime(inst, 1)` would overwrite the gcconn slot `gchold[1]`
-- (quad-roblox), two unrelated binds of the same string would collide (`Quad0232`), NaN would die in a
-- VM "table index is NaN", and `isHeld(5)` would be true for every 5. Values bound in-tree are
-- quad values, Instances and closures, so buffer/thread are refused too. `unbindLifetime` takes the same
-- check (symmetric - no primitive can be bound, so releasing one is a caller bug, like nil).
-- `raise` is the caller's depth (bind: outermost like `Quad0103`; unbind: nearest like `Quad0105`).
-- Ref: 2026-10-01 H-474 Q94 (a) round13
local function checkIdentityValue(fnName: string, value: any, raise: (string, any) -> ())
	local t = type(value)
	if t ~= "table" and t ~= "function" and t ~= "userdata" then
		raise(
			`Quad0265 {fnName}: value must be a table, function or userdata (got {typeof(value)}) - a primitive has no identity to bind`,
			SURFACE
		)
	end
end

local function Init(module: any)
	local Backend = module.Backend

	-- the four hold ops: stubs until a backend installs them
	for _, name in { "holdLifetime", "releaseLifetime", "isHeld", "isHeldBy" } do
		if Backend[name] == nil then
			Backend[name] = notInstalled(name)
		end
	end

	-- the four primitives: quad-base's own
	-- The hold ops are read from `Backend` at CALL time, never captured here (a backend
	-- installs after `New()`; a capture would pin the stub forever).
	-- Ref: H-174

	-- private predicate shared by both public entry points (lifecycle-pattern (3)):
	-- "does this value have a structurally live binding?" - (a) the inst-scoped
	-- path the backend answers, (b) the global subscription path (strong or weak -
	-- `WeakSubscribe` raises the flag too) that only `BindableBrand` members have.
	-- Hot path (`canExecute` runs on every delivery): (b) is one brand lookup + one field
	-- read - data, never a hook (no user code here).
	-- Ref: H-111 H-444 G-14 round3
	local function isBoundAlive(value: any): boolean
		if value == nil then
			return false -- `canExecute(nil)`/`canBound(nil)` would die in Relate
		end
		if Backend.isHeld(value) then
			return true
		end
		return BindableBrand:Is(value) and value.Subscribed == true
	end

	local function canBound(value: any): boolean
		return not isBoundAlive(value)
	end

	local function canExecute(value: any): boolean
		return isBoundAlive(value)
	end

	local function bindLifetime(inst: any, value: any)
		if inst == nil then
			Err.errorBefore("Quad0102 bindLifetime: inst must not be nil", SURFACE) -- its own message, not "Claim it first"
		end
		if value == nil then
			Err.errorBefore("Quad0103 bindLifetime: value must not be nil", SURFACE) -- instead of dying at `gchold[nil]`
		end
		checkIdentityValue("bindLifetime", value, Err.errorBefore) -- error-code: via checkIdentityValue
		if not canBound(value) then
			-- Only report which path holds the value. Never index `.Subscribed`
			-- unconditionally - value may be a plain closure; the brand guarantees the field.
			local isGlobal = BindableBrand:Is(value) and value.Subscribed == true
			-- say WHICH Instance holds it - the same handle at two
			-- positions of one Instance (`q.Elem "Frame" { eff, eff }`) is not "another"
			-- Ref: H-395 H-447 round3
			Err.errorBefore( -- error-code: inline if
				if isGlobal
					then "Quad0104 bindLifetime: value is already subscribed"
					elseif
						Backend.isHeldBy(value, inst)
					then "Quad0232 bindLifetime: value is already bound to this Instance (the same handle at two positions?)" -- error-code: shared
					else "Quad0232 bindLifetime: value is already bound to another Instance", -- error-code: shared
				SURFACE
			)
		end
		-- ask the value's own hook guard BEFORE committing bookkeeping -
		-- if it throws we must not leave a half-bound handle behind. That promise covers
		-- `_assertBindable` ONLY. No hook is wrapped (the exception-safety contract): a throw
		-- from `_afterBind` (after the commit - Observer's catch-up / Effect's Destroying hookup
		-- run user callbacks) leaves the handle bound to this inst (a retry with the same handle
		-- says "already bound ..."), and a throw from `_beforeUnbind` leaves it held.
		-- Documented UB: data broken by an error is ordinary, and a throwing hook is UB.
		-- Inside a hook: binding the same value again is refused by `canBound` (it is
		-- held by then); re-entering bind/unbind for another value is UB.
		-- (0.5) a value outside `BindableBrand` has no hooks - pure GC relation.
		-- Ref: 2026-09-17 2026-10-01 H-159 H-184 H-229 Q56 (b) round10, architecture.md exception-safety contract
		local bindable = BindableBrand:Is(value)
		if bindable then
			local assertBindable: ((any) -> ())? = (value :: any)._assertBindable
			if assertBindable ~= nil then
				assertBindable(value)
			end
		end

		-- the commit: the backend's holder + evidence (contracts 1 and 2). Its own gate
		-- ("this Instance is not claimed by quad" / "not a mock instance") throws here, before
		-- anything is written - the same "nothing left behind" promise as the gates above.
		-- Order: the VALUE gates above run before the INSTANCE gate in here - a value already
		-- bound elsewhere handed to an unclaimed Instance reports "already bound", not "not
		-- claimed". Both are the user's errors; base cannot ask the instance question itself
		-- (`isClaimed` has different corpse semantics), so the split fixes this order.
		-- Ref: 2026-09-18 H-548
		Backend.holdLifetime(inst, value)

		if bindable then
			local afterBind: ((any, any) -> ())? = (value :: any)._afterBind
			if afterBind ~= nil then
				afterBind(value, inst) -- Observer: catch-up; Effect: Destroying hookup + catch-up
			end
		end
	end

	local function unbindLifetime(value: any)
		if value == nil then
			-- nil is not an unbound value, it is a missing argument, and a silent success
			-- there would hide the bug (same door as bindLifetime)
			-- Ref: H-444 H-447 H-474 Q31 (Gemini review 5)
			Err.errorBeforeNearest("Quad0105 unbindLifetime: value must not be nil", SURFACE)
		end
		checkIdentityValue("unbindLifetime", value, Err.errorBeforeNearest) -- error-code: via checkIdentityValue
		-- symmetric teardown - never calls cleanup, never detaches Ref
		-- callbacks or dep `_subs` memberships (lifecycle-pattern (1); an
		-- Effect has no inner Observers). Hook before release -
		-- the mirror of bind's commit -> `_afterBind`; a throw here is UB (see bind).
		-- Ref: round13 3'
		if BindableBrand:Is(value) then
			local beforeUnbind: ((any) -> ())? = (value :: any)._beforeUnbind
			if beforeUnbind ~= nil then
				beforeUnbind(value) -- Effect: drop the Destroying connection; Observer: none
			end
		end
		Backend.releaseLifetime(value) -- O(1) early release of this one value; inst untouched
	end

	Backend.bindLifetime = bindLifetime
	Backend.unbindLifetime = unbindLifetime
	Backend.canBound = canBound
	Backend.canExecute = canExecute
	-- every function in the shared error namespace is tagged, or
	-- errorBeforeNearest below these frames cannot find the surface.
	-- Ref: H-231 H-238
	Err.setFuncLevel(SURFACE, bindLifetime, unbindLifetime, canBound, canExecute)

	-- injected engine ops: stubs until a backend installs them
	-- `onDestroying(inst, fn): Connection` - the injected engine op `Effect._bindDestroying`
	-- calls (`architecture.md` EngineOps line: a hook, not a manipulation, so no
	-- composition fallback - missing means a clear error). The same backend that
	-- fills the hold ops fills this one; until then, the same loud stub.
	Backend.onDestroying = notInstalled("onDestroying")
	-- the non-composable engine ops (see header). `if nil` - a provider may already be there
	-- (same idiom as `Tag.luau`/`Attr/Key.luau`).
	-- Ref: H-373
	if Backend.isInst == nil then
		Backend.isInst = notInstalled("isInst")
	end
	if Backend.nativeClaim == nil then
		Backend.nativeClaim = notInstalled("nativeClaim")
	end
	-- `isClaimed(inst)` - Slot's foreign-element gate (`Slot/Elements.luau`): unclaimed
	-- elements are rejected, never auto-claimed.
	-- Ref: 2026-09-16 question.md 2
	if Backend.isClaimed == nil then
		Backend.isClaimed = notInstalled("isClaimed")
	end
	if Backend.nativeFindChild == nil then
		Backend.nativeFindChild = notInstalled("nativeFindChild")
	end
	-- all six are required (no composition fallback), and a missing one is a stub error - without
	-- the stub a backend that forgot one would die with `attempt to call a nil value` on a
	-- Slot/Raw.luau line.
	-- Ref: 2026-09-08 H-501 H-2 Q6
	for _, name in { "nativeInsert", "nativeExtract", "nativeRemove", "nativeMove", "nativeSwap", "nativeDispose" } do
		if Backend[name] == nil then
			Backend[name] = notInstalled(name)
		end
	end
	-- the two time ops. Same base general-utility group as the hold ops: pure Luau has
	-- no scheduler at all, so base cannot default them - `Debounce`/`Throttle` need a
	-- backend (or the mock's virtual clock).
	-- Ref: 2026-09-08 architecture.md EngineOps line, debounce-throttle-plan.md 6
	for _, name in { "setTimeout", "clearTimeout" } do
		if Backend[name] == nil then
			Backend[name] = notInstalled(name)
		end
	end
end

return Init
