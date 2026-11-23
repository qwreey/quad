# Naming review — the "marker back to State" helper in quad

You are reviewing ONE public API name (and where it lives) for quad, a reactive UI library for Roblox (Luau, strict types). Judge it from the point of view of quad's USERS: game developers writing components, and authors of component libraries ("kits") built on quad. Everything you need is below — do not look for files. Reply in Korean, concisely. Put your whole answer in one message.

## Context
- Reactive values: `q.Source(v)` makes a writable `Source<T>` (`:Get()`, `:Set(v)`); `src:Compute(fn)` makes a read-only derived `State<T>` (`:Get()`, `:Compute`, `:Observer`, ...). Every Source is a State. There is **no runtime constructor named State** — `State` exists only as a type and as derived values.
- **Markers are a type-level device.** A component's props type uses `StateMarker<T>` (= `{ read __quadState: true, read __quadStateValue: T }`, no methods) for any prop that accepts a reactive value, e.g. `read Disabled: (boolean | StateMarker<boolean>)?`. Reasons: a method-free type is covariant (a `State<number>` fits a `StateMarker<number | UDim>` slot) and cheap to check (with the full `State<T>` in props, big kits hit "Code is too complex to typecheck"). At run time the value in that prop IS the State/Source the caller passed — nothing wraps it. There is also `SlotMarker<T>` (for `Slot<T>`, a reactive list) and plain brand markers `TagMarker`, `AttrMarker`, `ObserverMarker`, `EffectMarker`, `ModifierMarker`. Users meet the word "Marker" only in type annotations today; no value-level API name contains it.
- **The helper being named.** Inside a component body you need methods (`disabled:Compute(...)`), so the marker-typed prop must be given back as the full type. Today kits write `(v :: any) :: State<T>`, which does not check `T`. The helper:
  - signature `<T>(m: StateMarker<T>) -> State<T>`
  - returns the SAME value (identity; no new node, no subscription)
  - raises if the value is not a State (brand check)
  - does NOT accept plain values: a prop typed `boolean | StateMarker<boolean>` must be narrowed first (`if type(v) == "boolean" then q.Source(v) else <helper>(v)`). A single generic helper that also wraps literals cannot be typed in Luau (the solver infers `T = State<number>` when a State is passed to `T | StateMarker<T>`), so literal-wrapping stays per-type user code.
  - Siblings may follow later (e.g. the same for `SlotMarker<T> -> Slot<T>`), but only the State one is needed now.
- Existing surface vocabulary on `q` (sets conventions):
  - PascalCase constructors / callable namespaces: `q.Source`, `q.Slot`, `q.Ref`, `q.Tag`, `q.Attr`, `q.Context`, `q.Effect`, `q.Modifier "Frame"`, `q.Elem "Frame"`, `q.Operator.Not`, `q.Context.Provider`, `q.Raw.Modifier`, `q.Fallback`, `q.Debounce`.
  - camelCase predicates and utilities: `q.isState(x)`, `q.isSource(x)`, `q.isSlot(x)`, `q.isModifier(x)`, ... `q.dispose(x)`.
  - PascalCase namespace tables that are not callable: `q.Raw`, `q.Backend`, `q.Protocols`, `q.BrandPredicates`.
- The library owner rejected the first draft name `q.fromMarker` ("publishing something like fromMarker seems very bad") and asked for a debate on `toState`, and on whether a namespace (e.g. `q.Marker.toState`) is better.

## Candidates to judge (add your own)
1. `q.toState(m)`
2. `q.Marker.toState(m)` (a new namespace `q.Marker`, room for `q.Marker.toSlot` later)
3. `q.fromMarker(m)` (rejected draft — include it only as a baseline)
4. any other shape you think is better (e.g. a verb other than "to", a name on the type side, a different namespace)

## Answer format
For each candidate:
- what a user who has NOT read the docs would guess it does (one line) — in particular, would they expect it to wrap a plain value into a State, or to create a new State?
- verdict: good / acceptable / bad, with one line of reasoning
- confusion risk with the existing quad names above, Roblox, or common JS/Lua idioms (low / medium / high) and why
Then: your recommended name and placement, and up to two alternatives. Finish with at most three lines on whether the word "Marker" should appear in a value-level name at all. Mark guesses as 추정.
