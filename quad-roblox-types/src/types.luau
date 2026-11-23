--!strict
--[[
	quad-roblox public types - the single shared file for the public types (the
	`quad-roblox-types` package took this file over as-is). Roblox globals
	(TweenInfo, Enum, Instance) appear here, so this package is analyzed with the
	pinned `scripts/roblox-defs/globalTypes.d.luau` - quad-base stays defs-free.
	Ref: ROADMAP M5 banner (public types in one file)

	`Tween<T>` - the value-level wrapper (tween-plan's final `Tween{...}` shape).
	The prop unions include it, so the TYPE exists apart from the runtime. The
	whole value - type here, runtime `Tween.luau`, brand `Brand.luau` - is
	quad-roblox's, and the engine-typed fields are precise (one definition, so
	the invariance mismatch between an alias and its source cannot arise). The
	PropertyHandler consumes it.
	Ref: round14 H-298 (a), 2026-09-06 M11 unit 1) and 2), 2026-09-07 tween-plan.md (package boundary), H-326

	`NewChild` - the backend-agnostic core of the children-array element
	union. Internal: the package root does not re-export it - users name the
	child slot `PropsArrayItem<C>`, and this union is only a part of that item.
	The per-class array item (`PropsArrayItem<C>`, `Surface/init.luau`) is
	`NewChild` plus the descriptor kinds and the class-tag markers -
	array-part descriptor kinds join THAT item, not this union.
	Ref: archive/surveys/2026-09-30-declaration-surface-plan.md 5, onchange-plan.md (typing), modifier-plan.md 11, claim-plan 7-12
	The union holds what actually works through `drive`: a static child
	Instance (InstanceChildHandler) or a reactive one (StateHandler -> unwrap),
	plus the members later handlers added (Tag/Attr - see the declaration
	comment; Slot). Ref/PreRef/PostRef are NOT here but on the per-class item -
	`RefInMarker<Class>` (`{ read __quadRefIn: (<Class>) -> () }`, + `State<...>`),
	so a Frame slot admits `Ref<Frame?>` and ancestor boxes but rejects a
	sibling's Ref. Like any planned member, it stayed out of NewChild until its
	runtime existed (no false surface).
	Ref: M10 2026-09-03, M8 2026-09-04, 2026-11-06 (RefInMarker), ref-plan.md (children slot type), round18 H-321, round14 H-298 (a) (that planned widening), H-297
	`None` is in every union (the sentinel carries a marker field, `QuadTypes.None`).
	Ref: 2026-09-02 H-300 (a), bind-system-plan.md (instance creation, the value-union paragraph)
]]

local QuadTypes = require("../luau_packages/quad_types")

-- `Tween<T>` - the value-level tween wrapper, a quad-roblox VALUE type: its option vocabulary is Roblox
-- `TweenInfo`'s, the web names it `Transition` with a different shape, and `Animate` already lives here. The runtime
-- is `Tween.luau` (install -`q.Tween`/`q.isTween` ride `RobloxExtension`), the consumer `Handlers/Property.luau`.
-- The canonical shape is tween-plan's final `Tween{...}` shape section. The engine-typed slots (`Info`/`Style`/
-- `Direction`) are PRECISE: with a single definition the `State<X>` invariance problem does not arise.
-- `Override` is a string singleton union (option enums are literal types, not marker values). `Mapped` is a
-- recursive generic (it returns `Tween<U>`), so the type is split into a data part and a method part (typing-limits
-- 12)) - a derived slot binds its result type explicitly (11)).
-- Ref: 2026-09-07 tween-plan.md (package boundary), round19 Q3 (a), H-326, H-343
export type TweenOverride = "Cancel" | "Finish"
-- One callback: the target instance, the property name (the virtual key for a shorthand), and that Tween's target value
-- Ref: 2026-09-28 round13 bundle 1 (tween-callback-structure 8-1)
export type TweenCallback<T> = (inst: Instance, prop: string, value: T) -> ()
-- The new callback set `wrap` returns (a field left out = no callback). A stored Tween's callback value argument is
-- `any` - T in the opposite polarity would make `Tween<T>` invariant and break the slot unions and `Mapped`
-- inference (measured); the precise T is only on the constructor options.
-- Ref: 2026-09-28 round13 bundle 1
export type TweenCallbacks = {
	read Started: TweenCallback<any>?,
	read Completed: TweenCallback<any>?,
	read Cancelled: TweenCallback<any>?,
}
-- The handle `wrap` receives - the source callback set + `cb:Map(g)` (a new set with `g(f)` applied to each present one)
export type TweenCallbackHandle = TweenCallbacks & {
	Map: (self: TweenCallbacks, g: (f: TweenCallback<any>) -> TweenCallback<any>?) -> TweenCallbacks,
}
-- Every option field is `read` - the constructor only reads, and when a prebuilt table variable is passed, a mutable
-- field makes the new solver compare `Time: number` with `number?` invariantly and refuse it (measured).
export type TweenOptions<T> = {
	read Value: T,
	read Info: TweenInfo?, -- when present, the convenience fields are ignored
	read Time: number?,
	read Style: Enum.EasingStyle?,
	read Direction: Enum.EasingDirection?,
	read RepeatCount: number?,
	read Reverses: boolean?,
	read DelayTime: number?,
	read Override: TweenOverride?, -- 기본 "Cancel"
	-- default true - the consumer (Property handler) compares only the target `Value` and does nothing when equal
	-- Ref: 2026-09-08 Q25
	read Dedup: boolean?,
	-- The callback set: Started fires synchronously right after play, Completed on a natural finish (synchronously for
	-- a snap), Cancelled synchronously where quad replaces or tears down a running tween. The firing contract is the
	-- `Handlers/Property.luau` header. Arguments `(inst, prop, value)` - a function with no parameters still fits.
	-- Ref: 2026-09-21 docs-review 1-5, 2026-09-28 round13 bundle 1 (tween-callback-structure 8-1)
	read Started: TweenCallback<T>?,
	read Completed: TweenCallback<T>?,
	read Cancelled: TweenCallback<T>?,
}
-- The data part for union members (no `Mapped`) - the recursive method table is not put into hundreds of unions
-- directly (typing-limits 8.8). A real Tween value satisfies it structurally.
export type TweenData<T> = {
	read __quadTween: true,
	read Value: T,
	read Info: TweenInfo?,
	read Time: number?,
	read Style: Enum.EasingStyle?,
	read Direction: Enum.EasingDirection?,
	read RepeatCount: number?,
	read Reverses: boolean?,
	read DelayTime: number?,
	read Override: TweenOverride?,
	read Dedup: boolean?,
	read Started: TweenCallback<any>?,
	read Completed: TweenCallback<any>?,
	read Cancelled: TweenCallback<any>?,
}
-- `Mapped` follows typing-limits 13) (`typeof(named function)`) - an inline `<U>(...) -> Tween<U>` leaks its
-- return as `*error-type*` and pollutes the constructor's inference too (measured).
-- Ref: 2026-09-06 round19
local function tweenMapped<T, U>(
	_self: TweenData<T>,
	_fn: (T) -> U,
	_wrap: ((cb: TweenCallbackHandle) -> TweenCallbacks)?
): Tween<U>
	return nil :: any
end
-- `tween:Wrapped(wrap)` - the same value, with the callback set replaced by what `wrap(cb)` returns
-- Ref: round13 bundle 1
local function tweenWrapped<T>(_self: TweenData<T>, _wrap: (cb: TweenCallbackHandle) -> TweenCallbacks): Tween<T>
	return nil :: any
end
export type Tween<T> = TweenData<T> & {
	Mapped: typeof(tweenMapped),
	Wrapped: typeof(tweenWrapped),
}
-- A plain generic function: with a string `Override`, `Tween` carries no fields, so no callable table is
-- needed - and the generic `__call` polluting `T` does not arise.
-- Ref: H-343, H-324 (luau-test/33 block A)
export type TweenConstructor = <T>(opts: TweenOptions<T>) -> Tween<T>
-- A Modifier field's value "as stored" (`Peek`'s result, a setter transform's `old`) - this backend's value algebra
-- `T | Tween<T>` plus a State arm and None. The Tween and State arms are read views instead of the full types (Tween
-- has `Value`, State has `Get`): the Modifier surface a type function builds per member cannot instantiate a generic
-- alias (`State<X>`, `Tween<X>`) in place, and the full State type cannot enter a type function at all
-- ("*error-type*", measured). A hand-written custom Modifier type (`ModifierField<T>`) and `Peek` use the same
-- views so they match. The public name is the root's `ModifierFieldOut<T>`.
-- Ref: round3 Q23 (a) and the Q24 follow-up, 2026-10-20 3.4.0
export type TweenView<T> = { read __quadTween: true, read Value: T }
export type StateView<X> = { read __quadState: true, read __quadStateValue: X, Get: (self: any) -> X }
export type ModifierFieldOut<T> = T | TweenView<T> | StateView<T | TweenView<T>> | QuadTypes.None

-- `Animate(info)` options: the `Tween` options (minus `Value`) + `CanAnimate`, each field `T | State<T>` (the State
-- slot is an input, so `StateMarker<T>` - typing-limits 8.11; the factory resolves it once with `:Get()` and hands
-- plain values to `Tween{...}`). The returned factory is for `:Apply` only and its type is
-- **`(self: any) -> State<Tween<any>>`** (the four measured alternatives below fail). What this loses is more than
-- one cross-T case: `:Apply`'s result itself is unchecked (typing-limits 8.29, 1), so `src:Apply(Animate{})` in a
-- slot that cannot interpolate (`Name`, `FontFace`, an Enum) passes too.
-- (1) The honest `State<T | Tween<T>>` (the CanAnimate=false branch is plain) was "too complex" in any slot union -
-- that limit is gone with markers (slots take it, `spec.shorthandtypes` `_markerUnion`), but (2)-(4) still hold, so
-- the return type stays. (2) A generic factory `<T>(self: State<T>) -> ...` does not fit `:Apply`'s
-- `factory: (State<T>) -> U` slot (generic function value mismatch). (3) Lifting `Animate` itself to `<T>` cannot
-- pin T at the call site. (4) `self: State<any>` is refused by State invariance - only `self: any` passes (the same
-- place where 8.9's `Apply` is `any`). Slot and setter positives all pass; the negatives lost are cross-T through
-- Animate (a number Source's Animate in a UDim2 slot) and the unchecked `:Apply` result above. Runtime consumers
-- take plain and Tween values anyway; only a rare site that reads `anim:Get()` directly branches with `isTween`.
-- Ref: M11 unit 3), tween-plan.md (the `Animate` combinator), 2026-09-07 (markers), H-334 (four checked items), 2026-09-27 round13 E24
export type AnimateInfo = {
	read Info: (TweenInfo | QuadTypes.StateMarker<TweenInfo>)?,
	read Time: (number | QuadTypes.StateMarker<number>)?,
	read Style: (Enum.EasingStyle | QuadTypes.StateMarker<Enum.EasingStyle>)?,
	read Direction: (Enum.EasingDirection | QuadTypes.StateMarker<Enum.EasingDirection>)?,
	read RepeatCount: (number | QuadTypes.StateMarker<number>)?,
	read Reverses: (boolean | QuadTypes.StateMarker<boolean>)?,
	read DelayTime: (number | QuadTypes.StateMarker<number>)?,
	-- a marker like its eight siblings
	-- Ref: round3 H-433
	read Override: (TweenOverride | QuadTypes.StateMarker<TweenOverride>)?,
	read CanAnimate: (boolean | QuadTypes.StateMarker<boolean>)?,
	-- the callback set, carried into the Tween as-is (no State)
	-- Ref: 2026-09-21
	read Started: TweenCallback<any>?,
	read Completed: TweenCallback<any>?,
	read Cancelled: TweenCallback<any>?,
	-- forwarded as-is to the Tween's `Dedup` field (default true - the value comparison is the Property handler's)
	-- Ref: 2026-09-08 Q25
	read Dedup: (boolean | QuadTypes.StateMarker<boolean>)?,
}
export type AnimateFn = (info: AnimateInfo) -> (self: any) -> QuadTypes.State<Tween<any>>

-- The quad-base array-part VALUES join here: `Tag(...)`
-- and `Attr(...)` (the typed scalar sugar `StringAttr(name, v)` etc.
-- returns an `Attr`, so it rides the same member) + their State forms
-- (StateHandler unwraps array elements). OnChange/OnEvent descriptors, Spread and the class-tag Modifier markers are
-- NOT here - they are per-class (`PropsArrayItem<C>` in `Surface/init.luau`, `base/onchange-plan.md`).
-- Ref: 2026-09-03 M10 (widening)
export type NewChild =
	Instance
	-- The State and Slot arms are MARKERS (`StateMarker`/`SlotMarker`, quad-types comments, typing-limits 8.11): the
	-- full `State<Instance>` is invariant, so it refuses `Source(frame)` (`State<Frame>`), `State<Instance?>` and
	-- `State<Slot<...>>`, and every arm costs budget. A marker is covariant in T, so one value union covers
	-- `State<Frame>`, `State<Instance?>` (the NilHandler arm -`State<Slot|nil>`), `State<Slot<Frame>>` (StateHandler
	-- unwrap -> SlotHandler) and `State<Tag>`/`State<Attr>` in this one line. `State<Modifier>` is an error
	-- (modifier-plan 7), so it is not here. `State<Observer?>`/`State<Effect?>` are here as the leaf termination
	-- idiom the canon names (slot-plan: use `State<Observer?>` - a nil emit unsubscribes; StateHandler unwrap ->
	-- leaf handler/NilHandler).
	-- Ref: 2026-09-07 (covariant/invariant), Q1 (the original arm), M10, round3 H-431
	| QuadTypes.SlotMarker<Instance>
	-- Tag/Attr/Observer/Effect input slots are markers too: a full type with methods has no reason to sit in a union
	-- (that is why 8.8 and 8.9 gate function fields), and markers save type-check budget. Real values fit by width
	-- subtyping (8.11).
	-- Ref: 2026-09-07 archive/surveys/2026-09-07-source-layout-plan.md 10-2
	| QuadTypes.StateMarker<
		(
			Instance
			| QuadTypes.SlotMarker<Instance>
			| QuadTypes.TagMarker
			| QuadTypes.AttrMarker
			| QuadTypes.ObserverMarker
			| QuadTypes.EffectMarker
			| QuadTypes.None
		)?
	>
	| QuadTypes.None
	| QuadTypes.TagMarker
	| QuadTypes.AttrMarker
	-- `state:Observer(fn)` / `Effect(fn)` handles in the children array - the leaf idiom
	-- `source-state-plan.md` (`state:Observer(fn)`) and `effect-plan.md` canonise (leaf
	-- handlers in `Observer.luau`/`Effect.luau`).
	-- Ref: 2026-09-07 post-implementation review Q2 (a), H-355
	| QuadTypes.ObserverMarker
	| QuadTypes.EffectMarker
-- Modifiers are not in this union: the class-tag marker `{ read __quadModifier: "Frame" | "GuiObject" | ... }` (own class
-- + ancestors) lives in `PropsArrayItem<C>`, so a sibling class's Modifier is refused. The untyped base Modifier
-- (`q.Raw.Modifier`, tag `true`) has no arm: its fields are never type-checked, the same hole for
-- which `q.Raw.Spread` is refused. `State<Modifier>` is an error (modifier-plan 7).
-- Ref: 2026-10-20 (dropped the arm M7 added on 2026-09-04)

return {}
