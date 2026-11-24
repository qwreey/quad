--!strict
--[[
	quad-types - the public type contract of `Quad`. No implementation: quad-base implements these types, and
	quad-roblox / future backends and plugins depend on this package instead of the heavier quad-base.

	The only runtime values here are the shared constants (the table at the end of the file) and the brand factory
	`Brand()` - a small typing aid, like an enum. Brand INSTANCES are made by each package in its own `Brand.luau`
	(quad-base, quad-roblox, ...); the factory lives here so a package can make brands without quad-base.

	Why a separate package: a package that receives the quad-base instance at run time (`quad:UseProvider(QuadRoblox)`)
	does not need quad-base as a dependency - but a dev-only dependency does not propagate to whoever installs it,
	and a require used only for types still runs at run time and would crash there. So the types need a package
	small enough to always be a real dependency: this one.

	Layout (one file on purpose - fewer ModuleScripts to ship, less work for the language server): input-slot
	markers and sentinels first, then value and handle types, then the `Quad` surface, `CheckedQuad` and the
	runtime values. Each region below folds in editors that understand `--#region`.

	Method fields (those taking `self`) are `read`: a value never needs to replace a method, and with a read-write field
	`ref.Callback = f` or `src.Set = f` type-checked silently. A `read` field is also compared covariantly, which measured
	slightly cheaper to check. Function fields of `Quad` that are not methods (constructors, predicates) and the backend's
	generated setters are left read-write.
	Ref: 2026-09-07 H-230 project-setup-plan.md, typing-limits.md
	Ref: 2026-11-23 Q17 research/quad-types-shape-plan.md 3
]]

local TypeVersionCheck = require("./luau_packages/type_version_check")
local QuadError = require("./luau_packages/quad_error")

--#region Marker
-- Input-slot markers: method-free types an input slot takes instead of the full type. A real value fits by width
-- subtyping; a marker whose phantom field holds `T` read-only is covariant in `T`. The runtime side of each brand
-- (`Impl.__quadX = true`) is set by the module that implements the type. Slots that need methods (outputs, `self`,
-- `Peek` results, a transform's `old`) keep the full type.
-- Ref: 2026-09-07 H-300 typing-limits 8.11

-- Ref: 2026-09-07 H-326 H-327 H-353 typing-limits 8.11 luau-test/done/34 luau-test/done/35
--- Read slots for a State (children, backend prop values, Modifier setters, Slot elements, ...). The full `State<T>` is
--- invariant (`Set(T)` and `Get(): T`), so `State<number>` did not fit a `State<number | UDim>` slot; this marker is
--- covariant and needs one arm. `__quadState` exists at run time; `__quadStateValue` is a pure phantom (no runtime value
--- - nothing may read it).
export type StateMarker<T> = { read __quadState: true, read __quadStateValue: T }

export type SlotMarker<T> = { read __quadSlot: true, read __quadSlotValue: T }

-- Ref: 2026-11-06 typing-limits 8.41
--- Write slots (`Source<T>` props a component `:Set`s): a `StateMarker<T>` plus a brand only a Source carries, so a
--- derived State is refused while the type stays method-free. INVARIANT in T, unlike StateMarker: a write slot must not
--- take a narrower Source (`SourceMarker<EnumItem>` given a `Source<Enum.EasingStyle>` could be Set to another enum), so
--- `__quadSourceValue` is a read-write phantom. The receiving side states the type; a caller that wants a wider pool says
--- so with `q.Source<<EnumItem>>(...)`, and a generic component whose T is not inferred takes `<<T>>`. The body takes the
--- Source back with `q.Marker.toSource`.
export type SourceMarker<T> = {
	read __quadState: true,
	read __quadStateValue: T,
	read __quadSource: true,
	__quadSourceValue: T,
}

export type TagMarker = { read __quadTag: true }
-- Ref: 2026-09-07 H-389 tag-plan.md attribute-plan.md archive/surveys/2026-09-07-source-layout-plan.md
--- A name slot takes `TagNames`: a string, another Tag (marker), or a plain list of those (nesting allowed). The list
--- indexer is `read` because a mutable `{T}` is invariant and would refuse a `{ tag, "x" }` literal. A hash table passes
--- the indexer type (a table without an indexer is its subtype) and is caught at run time by `flattenInto`.
export type TagNames = string | { read [number]: TagNames } | TagMarker

export type AttrMarker = { read __quadAttr: true }

export type ObserverMarker = { read __quadObserver: true }

export type EffectMarker = { read __quadEffect: true }

-- Ref: 2026-11-10 H-973 typing-limits 8.43
--- A library's entry slot for the game's q (`return function(q: QuadMarker)`). The full `Quad` type is invariant in
--- itself (`self: Quad` methods) and holds dozens of generic functions, so a `Quad` from another copy of this package
--- fails the exact-equality check even when it reads the same; this one read field compares across copies. The entry
--- checks the brand at run time, then casts back to its full q type.
export type QuadMarker = { read __quadModule: true }

--- The untyped base Modifier (`q.Raw.Modifier`) marker, for backend-neutral slots (quad-base specs). quad-roblox's typed
--- elements take only the class-tag marker `{ read __quadModifier: "Frame" | "GuiObject" | ... }` since 3.4.0
--- (`PropsArrayItem<C>` - the ancestor chain, so a superclass Modifier fits a subclass child slot).
export type ModifierMarker = { read __quadModifier: true }
--#endregion Marker

--#region Sentinel
-- Sentinels are identity values; the decision is always identity or brand (`v == None`). The marker field on each type
-- is an advisory layer for narrowing only - identity comparison does not narrow (truthiness does), so user code may
-- still need a cast on `Item`.
-- Ref: 2026-09-03 H6-16 H-300

export type Detach = { read __quadDetach: true }
export type KeyGone = { read __quadKeyGone: true }

-- Ref: 2026-09-02 H-300
--- The `None` sentinel: the value is quad-base `None.luau`'s frozen table. The marker field keeps this type from matching
--- every table (an empty table type would), so backend prop unions (scalars, events, children) can carry None.
export type None = { read __quadNone: true }

-- Ref: claim-plan.md 2 7-1
--- `Claim`'s mapper descriptor and root sentinel - the same split as None: the type is a marker field, the runtime check
--- is the brand (`isMapperDescriptor`) or identity (`MapperRoot`).
export type MapperDescriptor = { read _mapper: true }
export type MapperRoot = { read __quadMapperRoot: true }
--#endregion Sentinel

--#region Error, Epoch, Relate
-- Ref: H-231
--- quad-error constructs namespaces without state; the tag map lives in the single namespace quad-base makes (so copies
--- of quad-error do not split it).
export type ErrorNamespace = QuadError.Namespace

-- Ref: 2026-09-15 state-epoch-plan.md 2
--- The minimal `Epoch` interface: decided by identity + "a Revision different from last time" only, never ordered. The
--- runtime check is `isEpoch`. `Revision` is read-only - only the owner bumps it.
export type Epoch = { read Revision: number }
export type EpochSet = { [Epoch]: true } -- a set, not an array (a gate batch arrives as is)

-- Ref: relate-plan.md
--- A relation keyed weakly by `inst`; `Weak`/`Strong` name how the VALUE is held.
export type Relate = {
	read SetStrong: (self: Relate, inst: any, key: any, value: any) -> (),
	read GetStrong: (self: Relate, inst: any, key: any) -> any?,
	read SetWeak: (self: Relate, inst: any, key: any, value: any) -> (),
	read GetWeak: (self: Relate, inst: any, key: any) -> any?,
}
--#endregion Error, Epoch, Relate

--#region Ref
-- Ref: 2026-09-08
--- `StripNil<T>` removes only `nil` from `T` (`Ref:Unwrap()`'s result): `number?` -> `number`, `(number | string)?` ->
--- `number | string`, a T without nil is unchanged - both solvers. A type function, so new-solver syntax (like
--- `CheckReservedKeys`).
export type function StripNil(t: type): type
	if t:is("union") then
		local comps: { type } = {}
		for _, c in t:components() do
			if not c:is("nil") then
				table.insert(comps, c)
			end
		end
		if #comps == 1 then
			return comps[1]
		end
		return types.unionof(table.unpack(comps))
	end
	return t
end

-- Ref: H-128 ref-plan.md
--- `Ref<T>`: a box with ONE type parameter - a slot that may hold nil is widened by the caller (`Ref<<T?>>(nil)`). The
--- callback is `fn(value, ref)`; the second argument is the Ref itself (an `Epoch`).
export type RefCallback<T> = (value: T, ref: Ref<T>) -> () -- type-surface: allow - a callback's parameters are what quad hands the user
export type Ref<T> = {
	-- Ref: 2026-11-06 H-321 round18 typing-limits 8.9
	--- Contravariant phantom for the class check in children: a generated `<Class>Elem` takes only
	--- `{ read __quadRefIn: (<Class>) -> () }`, so `Ref<Frame?>` and a wider `Ref<GuiObject?>` fit while a sibling
	--- `Ref<TextLabel?>` and an untyped `Ref<nil>` are refused. `Set`'s parameter carries the same information, but the
	--- solver does not see contravariance through a generic method (8.9) and `Set` collides with the union member
	--- `State.Set` - so T is baked into a non-generic name no union shares. Runtime value is `Void` (never called).
	--- Formerly `__quadRefAccepts`.
	read __quadRefIn: (T) -> (),
	-- Ref: 2026-11-06 typing-limits 8.42
	--- Covariant phantom: the read side of the box for `RefOutMarker<T>`. A function type, not a plain `T`: a read-only
	--- field of type `T?` is satisfied by a table that lacks it (missing reads as nil), so a bare `T` phantom would let any
	--- table through an optional-T marker slot. Runtime value is `Void`, like `__quadRefIn`.
	read __quadRefOut: () -> T,
	read Value: T,
	read Revision: number,
	read Callbacks: { [RefCallback<T> | thread]: true }, -- a strong set (+ `:Wait` waiters)
	read WeakCallbacks: { [RefCallback<T>]: true }, -- weak keys
	-- Ref: H-317 round18
	--- Methods that return self are `<Self>` generic: returning `Ref<T>` would drop the marker of `PreRef<T>` (an
	--- intersection) on the first chained call. Measured: chaining, marker kept, wrong T refused, plain Ref -> PreRef
	--- refused.
	read Set: <Self>(self: Self, value: T) -> Self,
	read Callback: <Self>(self: Self, fn: RefCallback<T>) -> Self,
	read WeakCallback: <Self>(self: Self, fn: RefCallback<T>) -> Self,
	read Uncallback: <Self>(self: Self, fn: RefCallback<T>) -> Self,
	-- Ref: Q5
	--- Always waits for the NEXT `:Set`; given a thread it only registers it and returns self at once. Waiters are the
	--- thread keys of `.Callbacks` (`:Set` drains and resumes them).
	read Wait: <Self>(self: Self, thread: thread?) -> Self,
	-- Ref: 2026-11-06 ref-plan.md typing-limits 8.42
	--- Empty -> error at the calling line, else the value with nil stripped (`ref:Unwrap():CaptureFocus()` inside an event
	--- callback - only where the runtime guarantees a value). `self: any`, not `Ref<T>`: the only non-generic
	--- self-referencing method; with it, a Ref built inline in an optional parameter typed `RefOut<T>?` was rejected even
	--- for the same T (solver quirk).
	read Unwrap: (self: any) -> StripNil<T>,
	-- Ref: desk Q23
	--- `:Unwrap()` that waits instead of raising: the current value at once if not nil, else yields until a non-nil value
	--- is `:Set` (a `:Set(nil)` wake keeps waiting). Unlike `:Wait()` it looks at the current value first.
	read UnwrapWait: (self: any) -> StripNil<T>,
}
-- Ref: H-300 ref-plan.md
--- `PreRef`/`PostRef`: a `Ref` at run time, nominal through a marker field (present on the value too). They differ only in
--- when they fire. Children array literals only - a Modifier field, Source or Store value refuses them by type.
export type PreRef<T> = Ref<T> & { read __quadPreRef: true }
export type PostRef<T> = Ref<T> & { read __quadPostRef: true }

-- Ref: 2026-11-06 typing-limits 8.42
--- Ref input markers and views. A Ref is a read-write box, so `Ref<T>` is invariant. A slot that only READS the box takes
--- `RefOutMarker<T>` (covariant: a `Ref<Frame?>` fits a `RefOutMarker<GuiObject?>` slot); a slot that only WRITES into it
--- - what quad does with a Ref in a children array - takes `RefInMarker<T>` (contravariant: a `Ref<GuiObject?>` fits a
--- `RefInMarker<Frame?>` slot); a slot that does both takes `RefMarker<T>`, which is both. Markers carry phantoms only, no
--- members. A full `Ref<T>` satisfies all three, so `q.Marker.toRefOut(ref)` works on a Ref as well as on a marker.
export type RefOutMarker<T> = { read __quadRefOut: () -> T }
export type RefInMarker<T> = { read __quadRefIn: (T) -> () }
export type RefMarker<T> = RefOutMarker<T> & RefInMarker<T>
-- Ref: typing-limits 8.42
--- Views (what `q.Marker.toRefOut` / `toRefIn` give back). Methods are non-generic, `read`, and never name the view itself
--- (return and the callback's `ref` are `any`): a `<Self>` generic method or a self-reference makes the view invariant
--- again, and a read-write method field is compared invariantly.
export type RefOut<T> = {
	read __quadRefOut: () -> T,
	read Value: T,
	read Revision: number,
	read Callback: (self: any, fn: (value: T, ref: any) -> ()) -> any,
	read WeakCallback: (self: any, fn: (value: T, ref: any) -> ()) -> any,
	read Uncallback: (self: any, fn: (value: T, ref: any) -> ()) -> any,
	read Wait: (self: any, thread: thread?) -> any,
	read Unwrap: (self: any) -> StripNil<T>,
	read UnwrapWait: (self: any) -> StripNil<T>,
}
export type RefIn<T> = {
	read __quadRefIn: (T) -> (),
	read Set: (self: any, value: T) -> any,
}
--#endregion Ref

--#region State, Source, Store
-- Ref: typing-limits 1 source-state-plan.md audit/handtrace-round10-reference-impl/spikes/ty11_store_final.luau
--- Declaration style: the data/method split of typing-limits 12) - the only style where unannotated callback parameters
--- are inferred. `Compute`'s `-> State<U>` is the known limit of 11) (a recursive type returned with a different type
--- argument leaks silently), so code that derives a State annotates the result. Callbacks get
--- `fn(self, previous?, ...deps)`, all lazy handles read with `:Get()`.
export type StateData<T> = { read __quadState: true, read __quadStateValue: T, read Get: (self: StateData<T>) -> T }
-- ORDER MATTERS: State/Source (and ModifierFieldOut) come right after StateData. A non-generic alias declared BEFORE the
-- non-uniform recursive generic (`Compute: <U> -> State<U>`) that instantiates it turns the reference into the error type
-- (any) in both solvers - options like `Time` and Operator results went unchecked. Aliases that name State/Source go
-- below this point.
-- Ref: 2026-09-15

-- Ref: H-459 Q23 round3 declaration-naming-table 5절
--- A Modifier field's value "as stored" - the output type shared by `Peek` and a setter transform's `old` (quad-roblox
--- `ModifierField<T>`): a literal | the State handle itself (not its value - it stays reactive) | None (explicit unset).
--- One State arm (the upper bound of what is stored); input arms are markers (8.11). quad-base does not know the engine's
--- value vocabulary - a backend aliases it with its own algebra in `T`: quad-roblox's
--- `FieldOut<T> = QuadTypes.ModifierFieldOut<T | Tween<T>>`. NOTE: under a provider, base `Raw.Modifier()`'s `Peek` still
--- uses this definition, so `Peek<<UDim2>>` has no Tween arm - call `Peek<<UDim2 | Tween<UDim2>>>` when the field can hold
--- a Tween (T = the whole value algebra). Named `FieldOut` until 3.4.0.
export type ModifierFieldOut<T> = T | State<T> | None

export type State<T> = StateData<T> & {
	--- deps are `...any`: narrowing positions with a type pack `D...` twisted callback dep inference into `{read Get: ...}`
	--- in strict and blocked normal calls. Annotate dep parameters inside the callback.
	read Compute: <U>(self: StateData<T>, fn: (self: StateData<T>, previous: U?, ...any) -> U, ...any) -> State<U>,
	-- Ref: 2026-09-15
	--- The value is the receiver's; only `...deps` are added (same word as `:Compute`/`q.Effect` deps). Formerly `With`.
	read Depend: (self: StateData<T>, ...any) -> State<T>,
	-- Ref: 2026-10-12 H-94 H-158 Q144 round13 round14 typing-limits 8.14 luau-test/done/26
	--- An applicative factory is a function or an object with a method-style `__apply` (a public protocol hook). Declared
	--- as an OVERLOAD INTERSECTION: as one union, an object with more fields (`Blocker`) could not width-subtype into the
	--- generic `U` and `state:Apply(blocker)` failed in strict. The object arm's `__apply` is `read ... : any` - typed as
	--- `(self: any, state: any) -> any`, a user's `{ __apply = function(self, state) ... end }` was refused ("None of the
	--- overloads") whether annotated or not (8.14); the arm only widens, so it was not breaking. The object arm returns
	--- `any`, so annotate the result (`local g: State<number> = s:Apply(b)`, as for any derived State).
	read Apply: (<U>(self: StateData<T>, factory: (State<T>) -> U) -> U)
		& ((self: StateData<T>, factory: { read __apply: any }) -> any),
	--- Runs once on registration. With no argument it is the "always observed" utility.
	read Observer: (self: StateData<T>, fn: ObserverFn<T>?) -> Observer,
	--- One GateNode on the propagation path (the value is not hidden, only the notification is held). Same T.
	read Gate: (self: StateData<T>, setup: GateSetup) -> State<T>,
}
--- `Source` satisfies `State` structurally and is also an `Epoch` (multi-tagging).
export type Source<T> = State<T> & {
	read __quadSource: true, -- runtime `Impl.__quadSource = true` (Source.luau); input slots that write take `SourceMarker<T>`
	__quadSourceValue: T, -- pure phantom (no runtime value, like `__quadStateValue`): makes `SourceMarker<T>` invariant
	read Revision: number,
	read Set: (self: Source<T>, v: T) -> Source<T>,
	-- Ref: 2026-10-01
	--- Does nothing when `v == current` (Luau `==`, shared `__eq`), else the same as `Set`. Returns self.
	read SetIfChanged: (self: Source<T>, v: T) -> Source<T>,
	-- Ref: 2026-10-01 SL-74
	--- `Set(v)`, then `dispose` the value it replaced (skips nil / None / the same reference). Returns self.
	read SetAndDispose: (self: Source<T>, v: T) -> Source<T>,
	read Emit: (self: Source<T>) -> Source<T>,
}

-- Ref: H-112 typing-limits 0
--- Reserved-key diagnostic - takes only `keyof<T>` (a union of key singletons). A type function cannot `error()` (the
--- function itself would count as failed), so it prints and returns `types.never`. The list mirrors quad-base
--- `Store.luau`'s `RESERVED` - rename both together. Type functions stop at diagnostics.
export type function CheckReservedKeys(keys: type)
	local list = if keys:is("union") then keys:components() else { keys }
	for _, k in list do
		if k:is("singleton") then
			local v = k:value()
			-- plus the whole "__" prefix (Store.luau `isReserved` - keep the two in step)
			-- Ref: 2026-09-15
			if v == "Of" or v == "Names" or (type(v) == "string" and string.sub(v, 1, 2) == "__") then
				print(`quad.Store: "{v}" is a reserved key`)
				return types.never
			end
		end
	end
	return types.singleton(true)
end
--- `Store<T>`: `T` is the plain record (`{ hp: Source<number>, ... }`), no type function on it. `__reservedCheck` is a
--- phantom (nil at run time, never read, not in `Names()`).
export type Store<T> = T & {
	read Of: <U>(self: any, name: string) -> Source<U>,
	read Names: (self: any) -> { string },
	__reservedCheck: CheckReservedKeys<keyof<T>>,
}
--#endregion State, Source, Store

--#region Effect, Observer
-- The alias names `ObserverFn`/`EffectFn`/`GateEmit`/`GateSetup` were approved as the implementation named them.
-- Ref: 2026-08-31 H-187

-- Ref: source-state-plan.md lifecycle-pattern.md (2)
--- `Observer`: a leaf subscription that does not carry the value. `fn(targetState, self, emitFrom?)` - the third
--- argument is the origin (`Epoch` | set); install and catch-up fires pass `nil`. Four entry points: Weak is the
--- primitive, `.Subscribed` covers strong and weak.
export type Observer = {
	read __quadObserver: true, -- runtime `Impl.__quadObserver = true` (input slots take `ObserverMarker`)
	read Subscribed: boolean,
	read Subscribe: (self: Observer) -> Observer,
	read WeakSubscribe: (self: Observer) -> Observer,
	read Unsubscribe: (self: Observer) -> Observer,
	read WeakUnsubscribe: (self: Observer) -> Observer,
}
-- Ref: 2026-11-23 Q17 research/quad-types-shape-plan.md 3
--- `targetState` is the full `State<T>`, not `StateData<T>` as in a `Compute` callback: this alias is not generic over a
--- result type, so unannotated callbacks still infer, and a user's `function(t: State<number>)` annotation fits (with
--- `StateData<T>` the parameter is contravariant and that annotation was refused).
export type ObserverFn<T> = (targetState: State<T>, self: Observer, emitFrom: (Epoch | EpochSet)?) -> () -- type-surface: allow - a callback's parameters are what quad hands the user

-- Ref: H-144 effect-plan.md
--- `Effect`: the handle of `Effect(fn, ...deps)`, `fn(self) -> ...cleanup`. The four entry points have Observer's names and
--- gates, but their BODIES are Effect's own.
export type Effect = {
	read __quadEffect: true, -- runtime `Impl.__quadEffect = true` (input slots take `EffectMarker`)
	read Subscribed: boolean,
	read Rerun: (self: Effect) -> Effect,
	read Subscribe: (self: Effect) -> Effect,
	read WeakSubscribe: (self: Effect) -> Effect,
	read Unsubscribe: (self: Effect) -> Effect,
	read WeakUnsubscribe: (self: Effect) -> Effect,
}
-- Ref: 2026-09-17 H-95 H-185 Q57 round10
--- The pack only means "returning nothing is fine": the runtime takes the FIRST returned cleanup only (combine several
--- as `function() a() b() end`). The cleanup's `dying` is true only when the bound instance died; any other drain (before
--- a re-run, Unsubscribe, slot replaced) passes false. A no-argument `() -> ()` still fits.
export type EffectFn = (self: Effect) -> ...((dying: boolean) -> ())
--#endregion Effect, Observer

--#region Gate, Blocker, Debounce, Throttle
-- Ref: gate-plan.md 2
--- `state:Gate(setup)` policy contract: the outer function runs once at creation, the returned closure on every upstream
--- emit. `emit()`/`emit(true)` = flush the absorbed set, `emit(false)` = drop it, the return = whether anything was
--- pending.
export type GateEmit = (commit: boolean?) -> boolean
export type GateSetup = (emit: GateEmit) -> () -> ()

-- Ref: blocker-plan.md
--- `Blocker`: a policy over `GateNode`, wired by `state:Apply(blocker)` through `__apply`.
export type Blocker = {
	-- Ref: 2026-09-15
	--- The state is one field. Progressive, not `Blocked`: the past participle reads as "has blocked something" - a blocker
	--- is an active subject (`Subscribed` is passive, hence a participle).
	read Blocking: boolean,
	read On: (self: Blocker) -> Blocker,
	read Off: (self: Blocker) -> Blocker,
	read OffWithoutEmit: (self: Blocker) -> Blocker,
	read Policy: (self: Blocker, emit: GateEmit) -> () -> (),
	--- `state:Apply(b)` returns the gated `State<T>` (same T) - the caller annotates the result (see `State.Apply`).
	read __apply: (self: any, state: any) -> any,
}

-- Ref: 2026-09-08 H-300 debounce-throttle-plan.md 6절
--- Time ops `setTimeout(func, delay) -> Timeout` / `clearTimeout(timeout)` are injected by the backend (function first -
--- Roblox `task.delay` is the other way round). A closed loop, so a marker makes it nominal in practice; `_native` is the
--- backend's payload - base neither reads nor writes it. Formerly `__type_timeout`.
export type Timeout = { read __quadTimeout: true, read _native: any }
-- Ref: debounce-throttle-plan.md 5-4절
--- Control handle: taken with `Handle = Ref<<GateHandle?>>(nil)`, method style (`h.Value:Flush()`).
export type GateHandle = {
	read Flush: (self: GateHandle) -> (), -- pass the pending signal now (and reopen the window); no-op when nothing is pending
	read Cancel: (self: GateHandle) -> (), -- drop the pending signal and go idle (no propagation)
}
export type DebounceOptions = {
	read Time: number | StateMarker<number>, -- window (s), reset by every signal; a State is read when scheduling (no subscription)
	read Leading: boolean?, -- default false
	read Trailing: boolean?, -- default true
	read MaxTime: (number | StateMarker<number>)?, -- pass at least this often even if signals never stop (Debounce only)
	read Handle: RefInMarker<GateHandle?>?, -- quad only writes the handle into it
}
export type ThrottleOptions = {
	read Time: number | StateMarker<number>, -- window (s); signals do not reset it
	read Leading: boolean?, -- default true
	read Trailing: boolean?, -- default true
	read Handle: RefInMarker<GateHandle?>?, -- quad only writes the handle into it
}
-- Ref: H-158 debounce-throttle-plan.md 5-4절
--- The applicative factory `Debounce{...}`/`Throttle{...}` return (method-style `__apply`): broadcasts `:Flush()`/`:Cancel()`
--- to every gate it made (weak registry). The caller annotates the result State
--- (`local g: State<T> = s:Apply(Debounce{ Time = 0.3 })`, as for `Blocker`).
export type TimedGate = {
	read Flush: (self: TimedGate) -> (),
	read Cancel: (self: TimedGate) -> (),
	read __apply: (self: any, state: any) -> any,
}
--#endregion Gate, Blocker, Debounce, Throttle

--#region Context, Provider
-- Ref: 2026-09-15 context-plan.md archive/context-rejected.md
--- An explicit value container - a typed bag of Stores handed down through props, not a tree lookup (implicit Context
--- was rejected). `Provider<T>` is a table-identity key; `__quadProviderValue` is a covariant phantom so `ctx:Get(p)`
--- infers `T`, and `__quadProviderAccepts` a contravariant one (runtime `Void`, like `Ref.__quadRefIn`) that makes `T`
--- invariant - with the covariant one alone `ctx:Set(p, otherType)` widened `T` and passed. A read-write key is
--- invariant (like React's `RefObject`): `Provider<Frame>` does not fit a `Provider<Instance>` slot.
export type Provider<T> = {
	read __quadProvider: true,
	read __quadProviderValue: T,
	read __quadProviderAccepts: (T) -> (),
	read Name: string?,
}
export type Context = {
	read __quadContext: true,
	read Set: <T>(self: Context, provider: Provider<T>, value: T) -> Context, -- changes this bag, returns self
	read Get: <T>(self: Context, provider: Provider<T>) -> T, -- error when missing
	read Peek: <T>(self: Context, provider: Provider<T>) -> T?, -- nil when missing - to check presence
}
export type ContextConstructor = setmetatable<
	{ Provider: <T>(name: string?) -> Provider<T> },
	{ __call: (self: any) -> Context }
>
--#endregion Context, Provider

--#region Operator
-- Ref: 2026-09-08 operator-plan.md
--- Every operator is `factory(self) -> State<U>`, attached with `state:Apply`. Number arguments are plain or a State.
export type NumArg = number | StateMarker<number> -- input slot, so a marker
export type NumOp = (self: StateData<number>) -> State<number>
export type Operator = {
	Not: (self: any) -> State<boolean>, -- non-generic, `self: any`: neither a generic function value nor `StateData<any>` fits `Apply`'s function overload (measured)
	Sum: (...NumArg) -> NumOp,
	Product: (...NumArg) -> NumOp,
	Min: (...NumArg) -> NumOp,
	Max: (...NumArg) -> NumOp,
	Band: (...NumArg) -> NumOp,
	Bor: (...NumArg) -> NumOp,
	Bxor: (...NumArg) -> NumOp,
	Bnot: NumOp,
	Shl: (n: NumArg) -> NumOp,
	Shr: (n: NumArg) -> NumOp,
	Clamp: (lo: NumArg, hi: NumArg) -> NumOp,
	Alternative: <T>(default: T | StateData<T>) -> (self: StateData<T?>) -> State<T>, -- type-surface: allow - with `T | StateMarker<T>` the solver binds T to the Source itself and a normal call fails
	-- Ref: 2026-09-08 typing-limits 8.15
	--- The caller gives the result type: `theme:Apply(Operator.Indexed<<string>>("Primary"))`. Inferring it from the key is
	--- not possible with the current solver; move to that when unannotated inference works.
	Indexed: <V>(key: any) -> (self: any) -> State<V>,
}
--#endregion Operator

--#region Tag, Attr
-- Value shapes: tag-plan.md "값 모양", attribute-plan.md "채택안". The constructors are callable namespaces (call =
-- construct, fields = compose), declared with `setmetatable<A, B>`: an intersection is uninhabited and breaks value
-- casts and generic flow.
-- Ref: H10-3 H10-4 typing-limits 8.6

-- Ref: 2026-09-15 typing-limits 8.6
--- A Tag lists its names by generalized iteration (`for name, _ in tag do`), not a `:Names()` method - iteration makes no
--- new data and container traversal belongs on `__iter` in Luau. A plain record type cannot be iterated in either solver
--- (`Cannot iterate over a table without indexer`), hence the metatable type. `pairs(tag)` does not use `__iter` and walks
--- internal fields - unsupported (Luau replaced `__pairs` with `__iter`).
export type TagIter = (self: any) -> (({ [string]: true }, string?) -> (string?, true?), { [string]: true })
export type Tag = setmetatable<
	{
		-- runtime `TagImpl.__quadTag = true`
		-- Ref: H-300
		read __quadTag: true,
		read Added: (self: Tag, names: TagNames?) -> Tag, -- nil = nothing to add -`tag:Added(if cond then "x" else nil)`
		read Removed: (self: Tag, names: TagNames?) -> Tag,
		-- true when all are present; vararg
		-- Ref: H-468
		read Contains: (self: Tag, ...string) -> boolean,
		read Apply: <U>(self: Tag, factory: (Tag) -> U) -> U,
	},
	{ __iter: TagIter }
>
-- Ref: H10-3 H10-4 typing-limits 8.6
--- The callable-table form, not an intersection (an intersection of a function and a table is uninhabited: value casts collapse, generics get
--- polluted). The remaining hole -`__call` arguments unchecked - closed in luau-lsp 1.70.1. `Merged` is the strict form
--- that takes only Tags (same result as `Tag(a, b)`).
export type TagConstructor = setmetatable<
	{ Merged: (...TagMarker?) -> Tag },
	{ __call: (self: any, ...TagNames?) -> Tag }
> -- nil slots = nothing

-- (`Tween<T>` lives in quad-roblox `types.luau`: its option vocabulary is Roblox `TweenInfo`'s, and a web backend would
-- name and shape it differently. quad-types has no Tween.)
-- Ref: 2026-09-07 tween-plan.md (package boundary)

export type Attr = {
	-- runtime `AttrImpl.__quadAttr = true`; input slots take `AttrMarker`
	-- Ref: H-300
	read __quadAttr: true,
	read NameMap: (self: Attr) -> { [string]: any },
}
export type AttrConstructor = setmetatable<{
	Merged: (...AttrMarker) -> Attr,
	Overridden: (...AttrMarker) -> Attr,
}, { __call: (self: any, ...any) -> Attr }>

export type AttrKeyObject = { read Name: string }
-- Ref: 2026-09-03 attribute-plan.md typing-limits 3
--- AttrKey is an untyped primitive (it does not know the value type - for engine types no family covers; the backend's
--- setAttr validates). The value type lives in the array-part sugar `AttrSugar<T>`.
export type AttrKeyConstructor = (name: string) -> AttrKeyObject
-- Ref: Q126
--- Typed scalar sugar - an array-part value (a one-entry group `Attr({ [name] = value })`). The value is T | State | None
--- (delete); nil is refused at run time. The State slot is a marker; a State holding nil/None deletes.
export type AttrSugar<T> = (name: string, value: T | StateMarker<(T | None)?> | None) -> Attr
--#endregion Tag, Attr

--#region Modifier
-- Ref: modifier-plan.md
--- The runtime surface only (four reserved methods). Per-class setter types (`<Class>Modifier`) are generated by the
--- backend; `Overridden` is `any`.
export type Modifier = {
	-- Ref: H-300 modifier-plan.md 11절
	--- Marker (also a real runtime field, Dispatch/Modifier/init.luau): `true` = untyped (base `Modifier()`); a class tag
	--- is the class-name string, declared by each generated or user-defined `<Class>Modifier` type.
	read __quadModifier: true,
	-- Ref: Q24 modifier-plan.md 9절
	--- `:Peek<<T>>(key)` (explicit instantiation, like `store:Of<<T>>`) returns `ModifierFieldOut<T>?` - the value as
	--- stored, like a transform's `old`. `T` is the field's whole value algebra (backend vocabulary included -`X | Tween<X>`
	--- under quad-roblox); a generated `<Class>Modifier`'s `Peek` overrides it with that alias.
	read Peek: <T>(self: Modifier, key: string) -> ModifierFieldOut<T>?,
	-- Ref: 2026-09-04 typing-limits 8.9
	--- self and factory are `any`: a function field that names its own type, meeting a same-name method of a union
	--- member (`Tag`/`State`), makes the solver's union check pass silently - recursion was given up to keep the class
	--- check in children. An annotated factory stays typed; an unannotated one is `any`.
	read Apply: <U>(self: any, factory: (any) -> U) -> U,
	read Overridden: (self: Modifier, ...any) -> any,
	-- Ref: modifier-plan.md 11절
	--- Unchecked cast: with no argument, self as is (type only); with a name, checks it exists and swaps the tag. The
	--- checked `As<Class>()` is a method on each class type.
	read As: <T>(self: Modifier, name: string?) -> T,
}
-- Ref: 2026-09-04 H-310
--- Arguments are a Modifier or a `{ field = value }` table; later ones override per field (`Overridden` rule) -
--- `Modifier()` == `Modifier({})`. `TypedFactory<<T>>(name)` names a class and returns the constructor that plants its tag
--- (T = that class's Modifier type, generated or user-defined); `DefineSubtype(parent, subtype)` registers one relation
--- edge only (several parents allowed - interfaces). Both are public API (the provider is just the first user), both
--- dedup. One function, one job.
export type ModifierConstructor = setmetatable<{
	Overridden: (...any) -> any,
	TypedFactory: <T>(name: string) -> (...(Modifier | { [string]: any })) -> T,
	DefineSubtype: (parent: string, subtype: string) -> (),
}, { __call: (self: any, ...(Modifier | { [string]: any })) -> Modifier }>
--#endregion Modifier

--#region Handler, Dispatch
-- Ref: 2026-10-01 Q135 round13
--- `Handler`: three required members + optional `name`, `keyType`, `debugOnly`. `isHandlable` is a pure predicate (also
--- given inst; the `debugOnly` diagnostic warning is the one exception). `process` returns the retractor that undoes it
--- (required -`Void` when there is nothing to clean up).
--- `name` is diagnostic only: tie warnings, `listHandlers`, debug chain dumps; no effect on scanning or matching.
--- Ref: 2026-08-31 H-214 dispatch-core-plan.md "핸들러 계약"
--- `keyType` declares "this handler can only match keys of this type", so `getHandler` scans only that bucket (number /
--- string / other); without it the handler is in every bucket. `isHandlable` stays the final judge - the declaration only
--- skips keys that predicate already refuses. A wrong declaration silently drops the handler from that bucket and a
--- lower-priority undeclared handler may match instead, so it must equal `isHandlable`'s `type(k)` guard.
--- Ref: 2026-09-08 H-484 Q37 round7
--- `debugOnly`: when true the handler is a candidate only in scans where `module.debug` is true - otherwise it is skipped
--- quietly, not an error (`getHandler` picks one of two bucket sets per call). Read once at registration, like `keyType`.
--- For diagnostic filters only, `isHandlable` may have a side effect (print a warning, return `false` and let dispatch
--- flow on).
export type Handler = {
	name: string?,
	keyType: ("number" | "string")?,
	debugOnly: boolean?,
	isHandlable: (inst: any, key: any, value: any) -> boolean,
	priority: number,
	-- Ref: H-258
	--- Retractor contract: when the second argument `retracting` is true it is a plain teardown (via retractFrom - this
	--- slot is not processed again); when false, a re-process by the same handler follows (branch (A)). A handler that
	--- takes nil as a value tells "the nil of a teardown" from "a nil value" by this flag.
	process: (inst: any, key: any, value: any, index: number) -> (nextValue: any?, retracting: boolean) -> (),
}

-- Ref: dispatch-core-plan.md "Dispatch 체인" architecture.md "코드 스타일"
--- `Dispatch`: the scan/run engine. Not a primitive - a per-module-instance namespace (installed by
--- `InitDispatch(module)`, lowercase members by the namespace rule). `HANDLER_PRIORITY_*` are band constants over an open
--- number space (`+ 1` fine-tuning allowed).
export type Dispatch = {
	getHandler: (inst: any, key: any, value: any) -> Handler?,
	process: (inst: any, key: any, value: any, index: number) -> (),
	retractFrom: (inst: any, key: any, index: number) -> (),
	addHandler: (handler: Handler) -> (),
	listHandlers: () -> { Handler },
	drive: (inst: any, flattened: { [any]: any }) -> (),
	HANDLER_PRIORITY_HIGH: number,
	HANDLER_PRIORITY_NORMAL: number,
	HANDLER_PRIORITY_LOW: number,
	HANDLER_PRIORITY_FALLBACK: number,
}
--#endregion Handler, Dispatch

--#region Slot
-- Ref: 2026-09-07 typing-limits 1
--- Contract: slot-plan.md "CRUD API 확정" and "`Slot:List(...)`". Input slots (`Add`/`Replace`/`Extract`'s new element,
--- `Splice`, `IndexOf`, the constructor's `initial`) take markers -`Slot<Frame>` and `State<Frame>` fit a
--- `Slot<Instance>` element slot covariantly. Outputs (`Get`/`Extract`/`ExtractAll`/`Splice` results, `updateFn`'s `prev`)
--- are the unwrapped original value, so the full `SlotItem<T>` - two roles of one value, two aliases. Self-reference with
--- the SAME argument is safe like `Ref<T>` (the 1 limit is returning itself with a DIFFERENT argument).
-- a State holding nil/None takes the element down
-- Ref: Q126
export type SlotElement<T> = T | StateMarker<(T | None)?> | SlotMarker<T>
export type SlotItem<T> = T | State<T> | Slot<T>
export type SlotListOpts = { read OwnsElements: boolean? }
-- Ref: 2026-09-15
--- `updateFn(ctx) -> (result, userdata)`: `ctx` is a fresh table each call (`Item`/`Index`/`Offset`/`Prev`/`UserData`,
--- the same shape for `:List` and `:Single`); its fields are not `read` because a user annotating it as a plain record
--- would mismatch in a contravariant position. `result` is an element | nil/None (destroy) | Detach (hold); `Item` can be
--- the `KeyGone` sentinel. Inside the signatures the shape stays inline: within the `Slot<T>` <-> `SlotElement<T>` recursive
--- group an alias taking the method generics `<Item, UD>` is refused as "recursion with other parameters" (typing-limits
--- 11)). The name for annotating `ctx` is `SlotCtx` below, outside the group - same shape; change both together.
export type Slot<T> = {
	read __quadSlot: true, -- runtime `Slot_mt.__quadSlot = true`
	read __quadSlotValue: T, -- pure phantom (like StateMarker's)
	read Length: State<number>, -- read-only - only the bookkeeping writes it (internals cast)
	read Offset: State<number>,
	read Add: (self: Slot<T>, element: SlotElement<T>, index: number?) -> number,
	read Remove: (self: Slot<T>, index: number) -> (),
	read Replace: (self: Slot<T>, index: number, newElement: SlotElement<T>) -> (),
	read Extract: (self: Slot<T>, index: number, newElement: SlotElement<T>?) -> SlotItem<T>,
	read ExtractAll: (self: Slot<T>) -> { SlotItem<T> },
	read Splice: (self: Slot<T>, index: number, removeCount: number, ...SlotElement<T>) -> { SlotItem<T> },
	read Clear: (self: Slot<T>) -> (),
	read Move: (self: Slot<T>, oldIndex: number, newIndex: number) -> (),
	read Swap: (self: Slot<T>, indexA: number, indexB: number) -> (),
	read Get: (self: Slot<T>, index: number) -> SlotItem<T>?,
	read IndexOf: (self: Slot<T>, element: SlotElement<T>) -> number?,
	-- Ref: 2026-10-12 Q185 round14
	--- `fn(slot)` now when this Slot is not in the middle of an operation, otherwise right after that operation has
	--- finished - the way to CRUD a Slot from a callback that runs inside its own insert/remove (`Quad0167`).
	read WhenIdle: (self: Slot<T>, fn: (slot: Slot<T>) -> ()) -> (),
	read List: <Item, UD>(
		self: Slot<T>,
		data: { Item } | StateMarker<{ Item }>,
		updateFn: (
			ctx: { Item: Item | KeyGone, Index: number, Offset: State<number>, Prev: SlotItem<T>?, UserData: UD? }
		) -> (any, UD?),
		keyFn: ((item: Item, index: number) -> any)?,
		opts: SlotListOpts?
	) -> Slot<T>,
	-- Ref: 2026-09-11 typing-limits 8.19
	--- The same `<Item, UD>` as `:List` (only `index` and `keyFn` drop out): the driving State is data (`Item`), not tied to
	--- the element type `T` - with `state: T?`, driving a `Slot<Instance>` from a `Source<string?>` failed in strict. The
	--- identity sugar (no `updateFn`) needs `Item = T`, but as an overload arm the solver could not pick the generic arm at
	--- all, so it is one signature and the runtime guard (`Slot: this backend cannot mount this value`) catches a non-element
	--- State given to the sugar.
	read Single: <Item, UD>(
		self: Slot<T>,
		state: Item? | StateMarker<Item?>,
		updateFn: ((
			ctx: { Item: Item | KeyGone, Index: number, Offset: State<number>, Prev: SlotItem<T>?, UserData: UD? }
		) -> (any, UD?))?,
		opts: SlotListOpts?
	) -> Slot<T>,
	-- Ref: 2026-10-15
	--- Build once: `fn` is called once when this Slot is first mounted, and the one value it returns (element, State,
	--- Slot, or nil) is the content. Remounting does not call it again. More than one return value raises `Quad0272`.
	read Lazy: (self: Slot<T>, fn: () -> (SlotElement<T> | None)?) -> Slot<T>, -- None = empty content, like nil (runtime List.luau)
}

-- Ref: 2026-10-20 Q192 round15
--- The name of the `ctx` that `slot:List`/`slot:Single`'s `updateFn` receives - the same as the inline shape in those two
--- signatures (outside the recursive group, so it can be an alias). Parameter order puts what consumers change first:
--- `Item`, `UD`, then the element type `T` (no default - this package does not know the engine; a kit aliases it with
--- `Instance`). Measured: concrete and generic + explicit instantiation forms of `:List` pass and fail exactly like the
--- inline shape.
export type SlotCtx<Item, UD, T> = {
	Item: Item | KeyGone,
	Index: number,
	Offset: State<number>,
	Prev: SlotItem<T>?,
	UserData: UD?,
}
--#endregion Slot

--#region Bookkeeping, Backend
-- Ref: 2026-10-01
--- `Bookkeeping`: the Length/Offset bookkeeping namespace leaf-handler authors use (formerly six Dispatch re-exports plus a
--- private `_bookkeeping`). `_recompute` and `_getBlocker` (the batch Blocker) are internal.
export type Bookkeeping = {
	-- Ref: dispatch-core-plan.md "Length/Offset"
	--- Length/Offset bookkeeping - a contract only leaf-handler authors keep: both are required for every array slot
	--- (omitting one is undefined behavior); release in the order setOffsetSource(None) -> setLength(0).
	setLength: (ownerKey: any, i: number, len: number | StateMarker<number>, anchor: any?, element: any?) -> (),
	setOffsetSource: (ownerKey: any, i: number, source: any) -> (), -- Source<number> | None
	-- Ref: 2026-09-07 Q3
	--- That release pair as one body (setOffsetSource(None) -> setLength(0, anchor)) - the "empty slot" registration of nop
	--- and leaf handlers.
	setEmpty: (ownerKey: any, i: number, anchor: any?) -> (),
	getOffsetAt: (ownerKey: any, at: number) -> number,
	getBookkeeping: (ownerKey: any) -> any,
	-- Ref: 2026-09-17 Q48 round10
	--- Ownership: one value sits in one slot at a time. A handler that places a value (changes its parent), whatever the
	--- key kind, registers the slot with `claimOwnerAt(value, inst, k)` and releases it with `releaseOwner(value, inst)` in
	--- its retractor. Slot elements, static children and shorthand-managed children share this registry; a value another
	--- slot holds is refused with `already mounted elsewhere`, and `q.dispose` is refused while held. Returns false when
	--- exactly the same slot already holds it (re-confirm, no-op).
	claimOwnerAt: (element: any, inst: any, k: any) -> boolean,
	releaseOwner: (element: any, ownerKey: any) -> (),
}

-- Ref: 2026-09-15
--- `Backend`: the contract ops a backend installs and quad calls - not an app-facing surface (kept out of completion and of
--- the `Quad` type's top level). Member names are the old flat `q.<op>` names.
export type Backend = {
	-- Ref: 2026-09-18 Q59 round11 lifecycle-pattern.md
	--- Lifecycle, implemented by quad-base itself (not planted by the backend). `canBound(v) == not canExecute(v)`.
	bindLifetime: (inst: any, value: any) -> (),
	unbindLifetime: (value: any) -> (),
	canBound: (value: any) -> boolean,
	canExecute: (value: any) -> boolean,
	--- The four hold ops the backend injects (instance-side bookkeeping) that the four above are built on. `holdLifetime`
	--- puts value in inst's strong holder and leaves a weak proof of life on value (throws when inst is not quad-owned - a
	--- committing operation); `releaseLifetime` undoes it (no-op when not held; does not touch inst or call cleanup);
	--- `isHeld`: is the proof still alive (pure); `isHeldBy`: does this very inst hold it.
	holdLifetime: (inst: any, value: any) -> (),
	releaseLifetime: (value: any) -> (),
	isHeld: (value: any) -> boolean,
	isHeldBy: (value: any, inst: any) -> boolean,
	--- Injected engine op (EngineOps), called by `Effect._bindDestroying`. An error stub until injected.
	onDestroying: (inst: any, fn: () -> ()) -> { Connected: boolean, Disconnect: (self: any) -> () },
	-- Ref: architecture.md EngineOps debounce-throttle-plan.md 6절
	--- The two time ops. Error stubs until injected.
	setTimeout: (func: () -> (), delay: number) -> Timeout,
	clearTimeout: (timeout: Timeout) -> (),
	-- Ref: H-25 H-501
	--- Injected physical ops. quad-base has only the not-installed stub (`Quad0108`); the backend factory covers it with
	--- the real implementation. Signatures: slot-plan.md "물리 조작은 주입 op다".
	nativeInsert: (target: any, offset: number, elements: { any }) -> (),
	nativeExtract: (target: any, offset: number, elements: { any }, newElements: { any }?) -> (),
	nativeRemove: (target: any, offset: number, elements: { any }, newElements: { any }?) -> (),
	nativeMove: (target: any, fromOffset: number, elements: { any }, toOffset: number) -> (),
	nativeSwap: (target: any, offsetA: number, elementsA: { any }, offsetB: number, elementsB: { any }) -> (),
	nativeDispose: (element: any) -> (),
	-- Ref: H-40
	--- Element-type whitelist predicate, installed by the backend with its own check (tests swap in the mock's).
	isInst: (value: any) -> boolean,
	-- Ref: claim-plan.md 7-9
	--- gcconn/gchold setup op -`q.Elem`'s second stage and `Claim` call the same op; a double claim errors on the existing
	--- setup.
	nativeClaim: (inst: any) -> (),
	-- Ref: 2026-09-16 Q64 round11 question.md 2
	--- Is inst claimed: quad-roblox checks the setup `nativeClaim` left (gchold) + gcconn alive; the mock a `Data.claimed`
	--- flag (`Instance.new` is claimed at birth, `Instance.foreign` after `nativeClaim`/lazy hold). `Claim`'s resolve pass
	--- asks it for every inst. A Slot refuses an unclaimed element - auto-claiming would be magic; the user owns it first
	--- with `Claim`/`q.Elem`.
	isClaimed: (inst: any) -> boolean,
	-- Ref: 2026-09-17 Q49 round10 claim-plan.md
	--- Mapper key lookup op (a lookup, so the composition-fallback exception applies; errors until injected). Nil when the
	--- class differs.
	nativeFindChild: (inst: any, key: any, className: string?) -> any,
	-- Ref: 2026-09-03 dispatch-core-plan.md "base가 소유하는 핸들러와 주입되는 엔진 op"
	--- Injected ops the base-owned handlers (Tag/Attr) call. quad-base has guiding stubs; quad-roblox `EngineOps` fills them
	--- with CollectionService / `SetAttribute`.
	addTag: (inst: any, names: { string }) -> (),
	removeTag: (inst: any, names: { string }) -> (),
	setAttr: (inst: any, name: string, v: any) -> (),
	-- Ref: 2026-10-22
	--- What the installed provider says it is - written by the provider next to its ops (plain data, no stub), read by
	--- `q:AssertProvider(name, versionPattern)`. nil until a provider writes it.
	provider: { read name: string, read version: string }?,
}
--#endregion Bookkeeping, Backend

--#region Quad
--- The public surface quad-base implements.
export type Quad = {
	Version: "4.0.0", -- keep equal to quad-base/pesde.toml's version
	read __quadModule: true, -- the QuadMarker brand (a library entry takes the game's q as QuadMarker)
	debug: boolean,
	-- Ref: 2026-10-20
	--- A new independent module instance (named `New` until 3.4.0).
	NewModule: () -> Quad,
	-- Ref: 2026-10-20
	--- Base raw materials (untyped) - a backend builds its typed `q.Modifier "Frame"` / `q.Spread "Frame" {...}` /
	--- `q.Mapper "Frame"` on these. The Spread result type is deliberately unnamed (typed code uses the backend's
	--- `Spread<C>`).
	Raw: {
		Modifier: ModifierConstructor,
		Spread: (t: { [any]: any }) -> { read __quadSpread: true, Append: (self: any, other: any) -> () },
		Mapper: (className: string) -> (key: any) -> (props: any) -> MapperDescriptor,
	},
	read RunInit: (self: Quad, initFn: (Quad) -> any) -> (),
	read AddPlugin: <Self, P>(self: Self, pluginFn: (Self) -> P) -> Self & P,
	-- Ref: 2026-09-02 H-305
	--- Backend (provider) installation only. The same type shape as AddPlugin with a different contract: one slot per
	--- module, locked to the fn identity (the same fn again is a no-op; any other identity - another provider, or another
	--- copy or version of the same backend - errors). The backend surface (`Elem`, ...) is typed through the returned
	--- intersection `Self & P`, not through quad-types.
	read UseProvider: <Self, P>(self: Self, providerFn: (Self) -> P) -> Self & P,
	-- Ref: 2026-10-22
	--- For consumers that are not providers (component kits): a per-instance result cache (the first call for `key` runs
	--- `build(q)`, later calls return that value) and a check that throws unless the game installed the named provider at
	--- a matching version (`Backend.provider`).
	read GetOrCreate: <Self, T>(self: Self, key: any, build: (Self) -> T) -> T,
	read AssertProvider: (self: Quad, name: string, versionPattern: string) -> (),

	-- Ref: H-80
	--- Top-level values.
	Relate: () -> Relate,
	Void: (...any) -> (),
	Ref: <T>(default: T) -> Ref<T>,
	PreRef: <T>(default: T) -> PreRef<T>,
	PostRef: <T>(default: T) -> PostRef<T>,
	--- `State` has no runtime constructor (derived only) - only its type is exported above.
	Source: <T>(v: T) -> Source<T>,
	-- Ref: 2026-09-08 H-508 H-83 Q43 round8
	--- An overload intersection: the single generic `<T>(defaults: T?)` left `T` as `unknown` on the no-argument call, and
	--- `keyof<unknown>` in `__reservedCheck` raised at the first use (strict). The no-argument arm pins `Store<{}>`; the
	--- runtime is unchanged (`Store.luau` `or {}`).
	Store: (() -> Store<{}>) & (<T>(defaults: T) -> Store<T>),
	-- Ref: H-70
	--- deps are State/Source/Ref, not passed to `fn`.
	Effect: (fn: EffectFn, ...any) -> Effect,
	Blocker: () -> Blocker,
	-- Ref: debounce-throttle-plan.md
	--- Time-gate sugar - pure sugar over `Blocker` + `state:Gate` + the time ops.
	Debounce: (opts: DebounceOptions) -> TimedGate,
	Throttle: (opts: ThrottleOptions) -> TimedGate,
	-- Ref: 2026-09-09 H-120 lifecycle-hooks-plan.md typing-limits 8.16
	--- Lifecycle hook sugar - pure factories returning a `PreRef`/`PostRef`/`Effect`. The nil-guard wrapper means `fn` gets
	--- a non-nil `inst`. quad-base does not know the backend's element type, hence the generic `I` - filled only by an
	--- explicit type argument (`q.OnCreated<<Frame>>(function(inst) ... end)`); annotating the callback parameter
	--- (`function(inst: Frame)`) dies in the new solver ("Type functions do not currently support types of the form
	--- '*error-type*'").
	OnCreated: <I>(fn: (inst: I, ref: PreRef<I?>) -> ()) -> PreRef<I?>,
	OnRendered: <I>(fn: (inst: I, ref: PostRef<I?>) -> ()) -> PostRef<I?>,
	OnDestroyed: (fn: () -> ()) -> Effect,
	-- Ref: fallback-plan.md
	--- Component error isolation sugar - pure functions over `pcall`/`xpcall` + `debug.traceback`. `err` is `any` (never
	--- assume a string).
	Fallback: <Ok, Err, A...>(base: (A...) -> Ok, onError: (err: any) -> Err) -> (A...) -> Ok | Err,
	Traceback: <Ok, Err, A...>(base: (A...) -> Ok, onError: (err: any, trace: string) -> Err) -> (A...) -> Ok | Err,
	-- Ref: 2026-09-08 context-plan.md operator-plan.md
	--- Explicit value container and operator combinators.
	Context: ContextConstructor,
	Operator: Operator,

	-- Ref: H-25 2026-09-15
	--- Subsystem namespaces. The record is closed, so a field missing here would be a type error on access even though it
	--- exists at run time - update this record with each subsystem.
	Dispatch: Dispatch,
	Bookkeeping: Bookkeeping,
	Backend: Backend,
	-- Ref: 2026-10-01 Q106 round13
	--- The registered brand-predicate set (one `Brand()` instance per module instance). A provider `:Register`s its
	--- `is<Brand>` predicates at install (base predicates are registered by `NewModule()` too); Dispatch's diagnostic scan
	--- treats only registered `is*` fields as brand predicates and reports every name that matched. It lives on the module
	--- instance, not as a quad-types global, because there may be several copies of quad-types - the runtime module is the
	--- single source.
	BrandPredicates: Brand,
	-- Ref: 2026-10-06 Q161 round14
	--- The public set of capability (protocol) brands (`q.Protocols.DispatchHint`, ...). The same shape as at run time, so
	--- adding keys does not change the type; users narrow with `local hint = quad.Protocols.DispatchHint; if hint then ...
	--- end`. The members' hook `__dispatchHint` is not in the type.
	Protocols: { [string]: Brand? },

	-- Ref: H-231
	--- The shared error namespace - every surface and backend must use the same tag map for the walker to see the
	--- boundary. A backend takes this one instead of making a namespace from its own quad-error copy.
	errorNamespace: ErrorNamespace,

	-- Ref: 2026-09-15
	--- The instance identity token - an empty table (does not hold the module). Backends and plugins attach it to their
	--- values to ask "did this instance make it?". No content; identity is the whole contract.
	read moduleIdentity: {},

	-- Ref: 2026-09-02 H-300
	--- The `None` sentinel (defined in quad-base `None.luau`, re-exported here). `isNone` is `v == None` identity; the
	--- structural type is advisory (see `export type None`).
	None: None,

	-- Ref: H-25
	--- Slot surface. `Slot(initial?)` is sugar for repeated `:Add`. `dispose` is the only safe way to delete a
	--- quad-managed value (errors while mounted).
	Slot: <T>(initial: { read [number]: SlotElement<T> }?) -> Slot<T>,
	Detach: Detach,
	KeyGone: KeyGone,
	dispose: (value: any) -> (),
	isSlot: (x: any) -> boolean,

	-- Ref: 2026-09-07 brand-plan.md
	--- Brand predicates (every quad-base brand). `isTween` is quad-roblox's (`RobloxExtension` - a backend brand belongs to
	--- the backend surface).
	isEpoch: (x: any) -> boolean,
	isSource: (x: any) -> boolean,
	isState: (x: any) -> boolean,
	--- Marker namespace contract: each function takes a value received in an input slot under a marker type and gives it
	--- back as its full type - the same value (no new node, no subscription), brand-checked (raises otherwise), never
	--- wrapping a plain value. A provider or plugin adds its own marker's entry by assigning it inside its function (a
	--- hypothetical example: `q.Marker.toWidget = toWidget` - no such entry ships today; the way it fills `q.Backend`) and
	--- declares it in its extension type; a `Marker` field in the returned extension table would replace the whole
	--- namespace (the merge is one level, no hidden deep merge).
	Marker: {
		toState: <T>(m: StateMarker<T>) -> State<T>,
		toSource: <T>(m: SourceMarker<T>) -> Source<T>,
		toRef: <T>(m: RefMarker<T>) -> Ref<T>,
		toRefOut: <T>(m: RefOutMarker<T>) -> RefOut<T>,
		toRefIn: <T>(m: RefInMarker<T>) -> RefIn<T>,
	},
	isStore: (x: any) -> boolean,
	isObserver: (x: any) -> boolean,
	isEffect: (x: any) -> boolean,
	isBlocker: (x: any) -> boolean,
	isContext: (x: any) -> boolean,
	isProvider: (x: any) -> boolean,
	isModifier: (x: any) -> boolean,
	isRef: (x: any) -> boolean,
	isPreRef: (x: any) -> boolean,
	isPostRef: (x: any) -> boolean,
	isMapperDescriptor: (x: any) -> boolean,
	-- Ref: claim-plan.md 2
	--- `Claim(inst, desc) -> inst`: make an existing tree quad-owned (no type argument; returns the inst given).
	Claim: <T>(inst: T, desc: MapperDescriptor) -> T,
	-- Ref: H-25 claim-plan.md 7-1
	--- The root-key sentinel of `Claim`'s mapper. The generic descriptor factory is `Raw.Mapper` since 3.4.0 (formerly
	--- `newMapperClass`; the source of the backend's `q.Mapper "Frame"`).
	MapperRoot: MapperRoot,

	-- Ref: 2026-09-02 H10-3 H10-4 typing-limits 8.6
	--- Tag/Attr surface. The two callable namespaces use the `setmetatable<A,B>` form (see the Tag, Attr region).
	isTag: (x: any) -> boolean,
	isAttr: (x: any) -> boolean,
	isAttrKey: (x: any) -> boolean,
	Tag: TagConstructor,
	--- `Modifier` is the backend's typed `q.Modifier "Frame"` since 3.4.0 (base's own constructor is `Raw.Modifier`)
	Attr: AttrConstructor,
	AttrKey: AttrKeyConstructor,
	StringAttr: AttrSugar<string>,
	NumberAttr: AttrSugar<number>,
	BooleanAttr: AttrSugar<boolean>,
}
--#endregion Quad

--#region Version check, Brand
--[[
	`CheckedQuad<T, Pattern>` - checks at compile time that the injected value's real type `T` has a `Version` matching
	`Pattern` (a glob/caret string, see the `type-version-check` package -`"*"` / `"N^"` / exact). quad-base and
	quad-roblox are developed together in one monorepo and use the same-major lower-bound pattern of each release
	(`"4.0^.0^"`), but an independently published backend plugin (quad-spring-roblox, ...) can choose a looser pattern such
	as `"4.*.*"` - so the pattern is a parameter.

	NOTE: use it as a VIRTUAL FIELD only - never pass `T` through. `TypeVersionCheck.CheckVersion<Actual, Pattern>` is built
	for that (it returns a trivial `true` and never references or rebuilds `T`): a value that went through a
	`type function`, even as a pass-through, silently breaks later generic self-method chaining such as `AddPlugin`
	(measured - typing-limits.md 6, `type-version-check/src/init.luau`).

	Usage:
	```lua
	local checked: QuadTypes.CheckedQuad<typeof(injectedQuad), "4.*.*"> = injectedQuad :: any
	local _ = checked.__versionCheck -- pins the diagnostic to this line (the annotation alone already evaluates the check - measured with luau-analyze 0.734 and luau-lsp 1.70.1 alike)
	-- from here `checked` has exactly injectedQuad's type (unchanged) - AddPlugin chaining and later generic
	-- operations all work
	```
	Ref: 2026-09-26 (the measurement in the usage example)
]]
export type CheckedQuad<T, Pattern> = T & {
	__versionCheck: TypeVersionCheck.CheckVersion<index<T, "Version">, Pattern>,
}

-- Ref: 2026-09-15 brand-plan.md "구현 - 인스턴스 브랜드" archive/brand-shared-registry-reversed.md
--- `Brand` - the instance-brand factory. Only the factory lives here; brand instances and `isX` predicates are made by
--- each package's own `Brand.luau` (quad-base: State/Slot/Tag/..., quad-roblox: Tween, ...). `Brand()` makes one object
--- holding one weak-key set; values register themselves into the brands they belong to (multi-tagging is why it exists -
--- a `Source` is both `SourceBrand` and `EpochBrand`). No reverse lookup. Methods are PascalCase (`:Register`/`:Is`) -
--- the factory is a public surface third-party backends use. Depends on nothing (in particular no `None` branch -
--- `isNone` is `v == None`).
export type Brand = {
	read Register: (self: Brand, x: any) -> (),
	read Is: (self: Brand, x: any) -> boolean,
}

local function Brand(): Brand
	local members = setmetatable({}, { __mode = "k" }) :: { [any]: true }
	return {
		Register = function(_self: Brand, x: any)
			members[x] = true
		end,
		Is = function(_self: Brand, x: any): boolean
			return members[x] == true
		end,
	}
end

-- Shared constants - here for the same reason as the types: values a backend must reach without the heavy quad-base.
-- `HANDLER_PRIORITY_*` are band constants (the names, order and plus/minus offset space are the contract; quad-base `Dispatch`
-- re-exposes them). `ERROR_LEVEL_SURFACE` is the quad-error tag layer (only "public surface" for now): every public
-- surface function and every handler function `addHandler` receives is tagged at this layer, and errors for user input
-- and provider contract violations aim at it.
-- Ref: 2026-08-31 H-213 H-230 H-231
--#endregion Version check, Brand

return {
	Brand = Brand,
	HANDLER_PRIORITY_HIGH = 1000,
	HANDLER_PRIORITY_NORMAL = 0,
	HANDLER_PRIORITY_LOW = -1000,
	HANDLER_PRIORITY_FALLBACK = -1000000,
	ERROR_LEVEL_SURFACE = 1,
}
