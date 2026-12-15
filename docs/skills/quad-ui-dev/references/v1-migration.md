# Rewriting quad 2.x code for quad 4.x (agent reference)

For agents porting a **quad 2.x** codebase (`Quad.Init(id)` / `Class "Frame"` / `Store.GetStore`)
to the current quad. There is no automatic converter — every 2.x idiom is rewritten by hand.
Read `SKILL.md` first; this file only covers what changes coming *from 2.x*.

## 0. Toolchain (do this before anything else)

The new solver is required; the three limit flags are recommended (the same four the repo's gates use):

```
luau-lsp analyze --flag:LuauSolverV2=true --flag:LuauTarjanChildLimit=160000 \
  --flag:LuauSubtypingIterationLimit=100000 --flag:LuauTypeInferIterationLimit=1000000 \
  --definitions=<roblox defs> <files>
```

- No `LuauSolverV2` → type-checking quad's own sources fails: `TypeError: read keyword is illegal here`.
- Without the three limit flags almost everything still checks (3.4.0); the known exception is an annotation that
  compares an ancestor-class Modifier type (`local m: Modifier<GuiObject> = …`, a `Modifier<GuiButton>` parameter) —
  `Code is too complex to typecheck!` there. Prefer a concrete class, `ModifierInto<C>`, or no annotation.

Bootstrap: `require(path).Init(id)` → two modules plus `Quad:UseProvider(QuadRoblox)`.
`require(quad-base)` **is** the default instance; there is no id-keyed instance registry
(`Quad.NewModule()` for an isolated one; share state by exporting the `Store` or via `q.Context`).

## 1. Mapping table

| 2.x | 4.x |
| :--- | :--- |
| `Class "Frame"` → `Frame {...}` | `q.Elem "Frame" {...}` |
| `Class "<class not in the class map>"` | `local W = q.ForClasses<<{ Part: Part }>>()` then `W.Elem "Part" {...}` (or a cast) |
| `Frame "id" {...}` | removed (id lookup is gone) |
| `Mount(parent, obj)` | `obj.Parent = parent` (`Parent` is never a prop) |
| `Mount(to, a, b)` | array part; a children **variable** only as `{ table.unpack(children) }`, last element |
| `mounts:Add(item)` / `mounts:Unmount()` | `q.Slot<<Instance>>()` + `:Add(el, index?)` / `:Clear()`; keyed data → `slot:List` |
| `[Event "Activated"] = fn(self, ...)` | hash key `Activated = fn(...)`, **no `self`**, arity must match |
| `[Event.Prop "Text"] = fn` | `q.OnChange "TextBox" "Text" (fn)` in the array part (fn gets the new value) |
| `Event.Created` / `Event.CreatedAsync` | `q.OnCreated<<T>>(fn)` / `q.OnRendered<<T>>(fn)` |
| `Class.Extend()` + `:Render(props)` | a plain function |
| `:Init` + `props:Default("Size", v)` | `props.Size or default` |
| `:AfterRender(obj)` | `q.OnRendered<<T>>(fn)` — parenting NOT guaranteed |
| `:Unload` | `q.OnDestroyed(fn)` |
| `self "_button"` linker | `q.PreRef<<TextButton?>>(nil)` in the array part + `ref:Unwrap()` |
| `Store.GetStore("myStore")` | `q.Store { key = q.Source(v) }` — no name lookup; **defaults must be Sources** |
| `myStore "color"` | `store.color` (the very Source passed in) |
| `myStore.NewKey = v` (undeclared) | `store:Of<<T>>("NewKey")` — the only dynamic door; annotation mandatory |
| `register:With(fn)` | `state:Compute(fn, ...deps)` — deps arrive as **handles**, read with `:Get()` |
| `register:With(table)` | `state:Apply(q.Operator.Indexed<<V>>(key))` |
| `register:Add(v)` | `state:Apply(q.Operator.Sum(v))` — **numbers only** |
| `register:Default(v)` | `state:Apply(q.Operator.Alternative(v))` |
| `register:Tween{ Time = 2 }` | `state:Apply(q.Animate { Time = 2 })` |
| `register:Register(fn)` | `state:Observer(fn)` — callback gets `(targetState, observer, emitFrom?)`, not the value |
| `register:Observe(fn)` | `Observer` + `:Subscribe()`, or `q.Effect(fn, ...deps)` |
| `Style {...}`; `Frame { s }` | `q.Modifier "Class"{...}` in the array part; later entry wins |
| `Corner` / `PaddingAll` / `PaddingAllOffset` / `Scale` | `UICorner` / `UIPadding` / `UIPaddingOffset` / `UIScale` |
| `Font = Enum.Font.X` | works — kept on the typed surface as engine-legacy (Roblox tags it `Hidden`; no editor deprecation mark). Fine for a literal port; `FontFace = Font.fromEnum(...)` is the current API. Same for `FontSize` / `TextWrap` / `Transparency` |

**4.x has no `:With`.** 2.x `register:With(fn)` = derive → 4.x `:Compute(fn, ...deps)`.
4.x's `state:Depend(...)` only widens the subscription (mints one extra node, passes no value, takes no callback) —
it is *not* the port of `:With`. Never map by name alone.

## 2. Removed, with no drop-in replacement

- **id lookup** — `Frame "id" {}`, `Store.GetObject/GetObjects/AddObject`, `objectList`. Use `q.Tag`
  for classification, and a `Ref` placed *at the element* for a direct reference.
  **`Ref` is not an id-lookup replacement**: it wraps an instance you already hold, it does not find one.
- **`Style "Child" {}`** (name-targeted styling) — pass a `Modifier` to the element itself.
- **`Init(QuadId)` namespaces** — singleton + opt-in `Quad.NewModule()`.
- **`Class.Extend` OOP surface** — `Getter` / `Setter` / `UpdateTriggers` / `:Update()`. Updates are
  per-property; there is no re-render.
- **register metatable chaining** (`:With`→`:Add`→`:Tween` accumulating) — each step is an explicit node.
- **imperative tweens** — `Tween.RunTween` / `RunTweens` / `StopTween` / `StopPropertyTween` /
  `IsTweening` / `IsPropertyTweening`, `Tween.Easings.*`, function easings, `CallBack`/`OnStepped`/
  `Ended`, tweening plain tables. Only declarative `q.Tween{}` / `q.Animate{}`; overlap is settled by
  `Override = "Cancel" | "Finish"`.
- **`Apply(inst){props}` rebinding** (only on `master`'s unreleased 2.25 line; not in the 2.24 release) —
  rejected; only `q.Claim(inst, q.Mapper…)` survives (claim-once, all direct children mapped, never a
  shared engine container).
- **`Signal.Bindable` / `Disconnecter`** — cleanup is bound to instance lifetime; disconnect your own
  connections in `q.OnDestroyed`.
- **`Quad.Lang`, `tracker.lua` (hot reload), `Quad.Round`, `RoundSize`** — out of scope. `RoundSize` is the
  only shorthand that is gone: `Corner` / `PaddingAll` / `PaddingAllOffset` / `Scale` were **renamed** to
  `UICorner` / `UIPadding` / `UIPaddingOffset` / `UIScale`. They now manage only the child they created
  themselves, so a `UICorner` you placed in Studio is left alone.

## 3. Strict-mode blockers (verbatim diagnostic heads)

| Literal 2.x translation | Diagnostic | Fix |
| :--- | :--- | :--- |
| inline unannotated `:Compute` in a prop table | none in 3.4.0 (3.3 printed `Expected this to be '(StateData<number>, UDim2?, ...any) -> UDim2' …`) — but a `:Compute` result's return type is never checked against the prop in any form: `Position = n:Compute(function(h) return h:Get() end)` (a number) passes | annotate params `QuadTypes.StateData<T>` so the callback body is checked; match the return to the prop by hand |
| `q.Slot()` | `… but got 'Slot<unknown>'` | `q.Slot<<Instance>>()`; single angle brackets are a **SyntaxError** |
| `q.OnCreated(function(inst: Frame) end)` — annotated param | `Type functions do not currently support types of the form '*error-type*'` | `q.OnCreated<<Frame>>(fn)` (same for `OnRendered`) |
| `q.OnCreated(function(inst) end)` — fully unannotated param | none — passes silently, but `inst` never gets a specialized type (no autocomplete) | same fix: `q.OnCreated<<Frame>>(fn)` |
| key not on the typed surface (2.x `Corner`/`PaddingAllOffset`/`Scale`) | `Expected this to be 'number', but got '"Corner"'` + an array-union mismatch line | this two-line shape means "no such property" (the key is read as an array index) |
| event callback with leading `self` (2.x's `fn(self, …)`, e.g. `Activated`) | `Expected this to be '(((InputObject, number) -> ()) \| { read __quadNone: true } \| { read __quadState: true, … })?' but got '(InputObject, number, unknown) -> ()'` | drop `self` and match the engine's exact arity — **shrinking to exactly 2 args instead** (`function(self, inputObject)`) passes with **zero diagnostics**: bidirectional inference binds `self` to `InputObject` and the second param to `number` (clickCount), so arguments are shifted by one at runtime. Write `function(inputObject, clickCount)` with no `self` |
| `Activated` on a `Frame` | `Expected this to be 'number', but got '"Activated"'` | use a `GuiButton` class |
| `nil` in the array part | `` `nil` is not a subtype of `Instance \| { read __quadSlot: true, … } \| …` `` | `props.X or q.None` |
| prebuilt props table `q.Elem "Frame" (props)` | `Expected this to be '{ [number]: Instance | … }'` … ``Expected property `Name` to be exactly `{ read __quadState: true, read __quadStateValue: string }`, but got `string` `` | bidirectional inference only works at the literal site |
| children array variable `q.Elem "ScreenGui" (children)` | same family of param mismatch | `q.Elem "ScreenGui" { table.unpack(children) }` |
| `q.Store()` then `store.Text = v` | `Cannot add property 'Text' to table '{ } & { Names: …, Of: … }'` | declare in defaults, or `store:Of<<string>>("Text")` |
| `State<Frame>` into a `State<Instance>` param | `'Frame' is not exactly 'Instance'` (hundreds of lines) | `State<T>` is invariant — declare inputs as the prop type (covariant marker) or `State<Instance>` |
| `Slot:List` updateFn returning `nil` first | `Expected this to be 'nil', but got 'TextLabel'` | annotate both `ctx` and the return pack: `function(ctx: RowCtx): (any, RowUD?)` (the return pack alone clears the diagnostic but leaves `ctx.Item` fields unchecked; `== q.KeyGone` does not narrow, so cast `ctx.Item :: Row` after it) |
| `q.Context.Provider("Theme")` uncast | `Get()` resolves to `unknown`, fails at the prop site | `q.Context.Provider<<Theme>>("Theme")` |
| `q.Ref(nil)` | `… but got 'Ref<nil>'` | `q.Ref<<Frame?>>(nil)` |
| `[q.AttrKey("Hp")] = v` | `Expected this to be 'number', but got 'AttrKeyObject'` | runtime is fine, types are not opened — use array-part `q.Attr{...}` / `q.NumberAttr(...)` |
| `Text = 42` | `Expected this to be '(string \| { read __quadNone: true } \| { read __quadState: true, read __quadStateValue: string })?', but got 'number'` | `tostring(42)` |
| `Op.Sum(UDim2 …)` | `None of the overloads for function that accept 2 arguments are compatible` | arithmetic/bitwise operators are number-only; other types go through `:Compute` |

Explicit type arguments use **double** angle brackets: `q.Slot<<Instance>>()`,
`q.OnCreated<<Frame>>(fn)`, `store:Of<<string>>("Text")`, `q.ForClasses<<{ Part: Part }>>()`,
`q.Operator.Indexed<<Color3>>("Primary")`, `q.Ref<<Frame?>>(nil)`.

## 4. What strict mode does NOT catch

1. **Nil hole in the array part when the props type is loose.** With a precise element type the
   union mismatch is reported; with `any?` (the shape a 2.x untyped props bag translates into) it
   passes silently and dies at runtime inside bookkeeping:
   `Quad0023 Bookkeeping.recompute: sourceList[1] is nil - a nil hole in the numeric-key part of props ({ a, nil, b })? fill the optional slot with q.None; …`.
   Always write `or q.None`, and do not type props as `any`.
2. **`store:Of("x")` without a type argument** yields `Source<any>`, disabling checking downstream.
   Keys added by `Of` after the fact land on the **next** re-dispatch.
3. **`q.Store { k = plainValue }`** type-checks but errors at construction:
   `Quad0198 Store: default for "k" is not a Source (got ...)`. Wrap every default in `q.Source(...)`.
4. **`store.key = v`** replaces the field wholesale and loses the `Source`. Use `store.key:Set(v)`.
