---
title: State
description: 읽기만 하는 State<T> — :Get, :Compute, :Depend, :Apply, :Observer, :Gate, 그리고 마커를 돌려받는 q.Marker.toState·toSource
---
다른 값에서 만들어지는 값입니다. 읽기만 하고 `:Set`이 없습니다. `q.State` 같은 생성자는 없고, `:Compute`, `:Depend`, `:Gate`, `:Apply`의 결과로만 생깁니다. 값을 넣어야 하면 [`Source<T>`](/reference/core/02-source/)를 씁니다.

| 메서드 | 돌려주는 것 |
|---|---|
| `:Get()` | 지금 값 |
| `:Compute(fn, ...deps)` | `fn`으로 계산한 새 `State<U>` |
| `:Depend(...)` | 값은 같고, `...`가 바뀔 때도 알리는 새 `State<T>` |
| `:Apply(factory)` | `factory`가 돌려준 것 |
| `:Observer(fn)` | 값이 바뀔 때 `fn`을 부르는 `Observer` |
| `:Gate(setup)` | 알림을 붙잡았다가 내보내는 새 `State<T>` |

쓰는 법은 [시작하기 03장](/getting-started/03-flowing-values/)에 있습니다.

이 쪽의 항목: [`state:Get()`](#stateget) · [`state:Compute(fn, ...deps)`](#statecomputefn-deps) · [`state:Depend(...)`](#statedepend) · [`state:Apply(factory)`](#stateapplyfactory) · [`state:Observer(fn)`](#stateobserverfn) · [`state:Gate(setup)`](#stategatesetup) · [`q.Marker.toState(m)`](#qmarkertostatem) · [`q.Marker.toSource(m)`](#qmarkertosourcem)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

**타입 이름**

- 이 쪽은 [01장의 설정 모듈](/getting-started/01-setup/)이 다시 내보낸 이름으로 `q.State<T>`처럼 적습니다. 설정 모듈을 거치지 않으면 `quad_types` 패키지의 `QuadTypes.State<T>`로 적습니다.
- `StateData<T>`는 `State<T>`에서 `:Get()`만 남긴 것입니다. `:Compute`와 `:Observer`의 `fn`이 받는 인자가 이 타입입니다.
- `StateData<T>`의 `__quadStateValue`는 타입에만 있는 필드입니다. 실행 중에는 없으니 읽지 않습니다.
- `--!strict`에서 `State<number>`는 `State<number | UDim>` 자리에 들어가지 않습니다. 값을 넘겨받는 자리가 마커 타입을 받는 까닭입니다([Quadnomicon Vol. 4](/quadnomicon/04-covariant-markers/)).

`print(state)`는 계산된 값이 있으면 `State(<값>)`, 아직 계산 전이면 `State(?)`로 찍습니다. 찍으려고 계산하지는 않습니다. `:Gate`가 만든 것은 `Gate(2)`, `Gate(?)`처럼 찍힙니다.

---

## `state:Get()`

지금 값을 돌려줍니다.

```luau
Get: (self: StateData<T>) -> T
```

**계산하는 때**

- 아무도 `:Get()`을 부르지 않으면 `:Compute`의 `fn`은 불리지 않습니다.
- 값이 이미 최신이면 여러 번 불러도 다시 계산하지 않습니다.
- 최신이 아니면 한 번 계산해 돌려줍니다.
- 닫힌 [`:Gate`](#stategatesetup) 뒤에서 바뀐 값도 `:Get()`은 계산해 옵니다. 그래도 지켜보는 `Observer`나 `Effect`는 `:Gate`가 알림을 내보낼 때까지 불리지 않습니다.

**하면 안 되는 것**

- `:Compute`의 `fn` 안에서 `:Set`하거나 yield하지 않습니다. 그러면 `:Get()`이 최신 값을 돌려준다는 약속이 없습니다.

**예시**

```luau
const count = q.Source(1)
const double: q.State<number> = count:Compute(function(self)
	print("계산")
	return self:Get() * 2
end)

print(double:Get())
--> 계산
--> 2
print(double:Get())
--> 2
```

---

## `state:Compute(fn, ...deps)`

이 값과 `deps`에서 새 값을 계산하는 `State<U>`를 만듭니다.

```luau
Compute: <U>(self: StateData<T>, fn: (self: StateData<T>, previous: U?, ...any) -> U, ...any) -> State<U>
```

| 인자 | 설명 |
|---|---|
| `fn` | 계산 함수. 받는 것은 아래 표와 같습니다. |
| `...deps` | 함께 지켜볼 `State<T>`나 `Source<T>`. 하나라도 바뀌면 다시 계산합니다. |

`fn`이 받는 것은 이렇습니다.

| 자리 | 설명 |
|---|---|
| `self` | `:Compute`를 부른 그 값. 값이 아니니 `self:Get()`으로 읽습니다. |
| `previous` | 이 `State<U>`가 바로 전에 계산한 값. 처음에는 `nil`입니다. |
| 셋째부터 | `deps`를 넘긴 순서대로. 이것도 `:Get()`으로 읽습니다. |

`State<U>` 하나를 돌려줍니다. `deps`가 여럿이어도 하나입니다.

**동작**

- `fn`이 조건에 따라 `self:Get()`을 건너뛰어도 됩니다. 읽지 않은 값은 그때 계산하지 않습니다.
- `previous`는 누적하거나 바로 전 값과 비교할 때 씁니다.
- 여러 `State` 가운데 하나를 고를 때는 고를 것들을 모두 `deps`에 넣고, 고른 것의 `:Get()` 값을 돌려줍니다. 그러면 한 번의 `:Set`이 고르는 조건과 값을 함께 바꿔도 한 번만 알립니다.
- `State` 자체를 돌려주는 계산(`State<State<T>>`)도 됩니다. 다만 이것으로 고르면, 고르는 조건과 값이 함께 바뀔 때 빠진 쪽의 새 값이 한 번 쓰였다가 바뀔 수 있습니다. 그 값이 이미 다른 곳에 놓인 Instance면 [`Quad0156`](/reference/errors/03-slot/#quad0156)이 납니다. 고를 때는 위처럼 값으로 돌려줍니다.

**하면 안 되는 것**

- `fn` 안에서 어떤 값도 `:Set`하거나 `:Emit`하지 않습니다. 읽어서 계산해 돌려주기만 합니다. 다른 값을 고쳐 써야 하면 [`q.Effect`](/reference/core/05-observer-effect/#qeffectfn-deps)로 옮깁니다.
- `fn` 안에서 yield하지 않습니다. 계산은 `:Get()`을 부른 자리에서 그대로 돕니다.
- 까닭 모를 스택 오버플로가 나면, `fn` 안에서 자기가 보는 값을 `:Set`하고 있지 않은지 봅니다.
- `:Get()`이 한 박자 늦은 값을 돌려주는 것 같으면, `fn` 안에 `:Set`이나 yield가 있지 않은지 봅니다.
- `previous`로 받은 Instance나 연결을 `fn` 안에서 지우고 새로 만들지 않습니다. `fn`이 언제 몇 번 불릴지는 읽는 쪽이 정합니다([시작하기 20장](/getting-started/20-laziness/)). 만들고 치워야 하는 것은 `q.Effect`의 뒤처리로 다룹니다.

[`q.debug`](/reference/core/01-quad-module/#qdebug)를 켜면 `fn` 안의 `:Set`, `:Emit`, yield가 경고 한 줄로 드러납니다. 동작은 그대로입니다.

**`--!strict`에서**

- 결과 타입이 온전히 추론되지 않는 자리가 있습니다. 만드는 줄에 `const area: q.State<number> = …`처럼 결과 타입을 적습니다.
- `deps`는 `...any`로 받으니 `fn`의 셋째 인자부터 `other: q.StateData<number>`처럼 타입을 적습니다.

**에러**

`fn`이 에러를 내면, 상류가 바뀌기 전까지 그 값을 다시 읽어도 `Quad0184`가 납니다. 그 값을 읽던 `Effect`는 더 불리지 않습니다. 에러를 내던 `fn`이 상류가 바뀐 뒤 다시 돌아 회복하는 것에 기대어 짜지 않습니다.

| 코드 | 때 |
|---|---|
| [`Quad0187`](/reference/errors/01-core-reactive/#quad0187) | `fn`이 함수가 아닐 때 |
| [`Quad0186`](/reference/errors/01-core-reactive/#quad0186) | `deps`에 nil이 있을 때 |
| [`Quad0183`](/reference/errors/01-core-reactive/#quad0183) | `deps`에 `State`나 `Source`가 아닌 값이 있을 때 |
| [`Quad0181`](/reference/errors/01-core-reactive/#quad0181) | `fn`이 Modifier를 돌려줄 때 |
| [`Quad0184`](/reference/errors/01-core-reactive/#quad0184) | `fn`이 자기 값을 직접, 또는 이 값에서 만든 `State`를 거쳐 읽을 때. `fn`이 yield한 사이 다른 곳에서 읽을 때와 앞서 에러를 낸 뒤 다시 읽을 때도 납니다. |

`Quad0186`과 `Quad0183`의 번호는 `:Compute`를 부른 값이 1번입니다. `deps`의 첫째는 `#2`입니다. nil을 먼저 다 본 뒤 타입을 보므로, `a:Depend(5, nil)`은 `dep #3 is nil`을 냅니다.

**예시**

```luau
const width = q.Source(2)
const height = q.Source(10)

const area: q.State<number> = width:Compute(function(self, previous, other: q.StateData<number>)
	return self:Get() * other:Get()
end, height)

print(area:Get()) --> 20
height:Set(20)
print(area:Get()) --> 40
```

**더 알고 싶다면** — [How-To 02 폼 검증](/how-to/02-form-validation-pattern/), 왜 이렇게 도는지는 [Quadnomicon Vol. 1](/quadnomicon/01-revision-and-epochmap/)

---

## `state:Depend(...)`

값은 그대로 두고, 넘긴 것이 바뀔 때도 바뀌었다고 알리는 `State<T>`를 만듭니다. "A의 값을 쓰되 B가 바뀌어도 다시 알려야 할 때" 씁니다.

```luau
Depend: (self: StateData<T>, ...any) -> State<T>
```

| 인자 | 설명 |
|---|---|
| `...` | 함께 지켜볼 `State<T>`나 `Source<T>`. `:Compute`의 `deps`와 같은 에러를 냅니다. |

값이 `:Depend`를 부른 것과 같은 `State<T>`를 돌려줍니다.

- 넘긴 것의 값은 읽어 오지 않습니다. 그 값이 필요하면 뒤에 `:Compute`를 붙여 그 안에서 `:Get()`합니다.
- `:Observer(fn)`과 다릅니다. `:Observer`는 값을 지켜보며 함수를 부르고, `:Depend`는 함수 없이 새 `State<T>`를 만듭니다.

**예시**

```luau
const text = q.Source("hello")
const locale = q.Source("ko")

const shown: q.State<string> = text:Depend(locale)
shown:Observer(function(target)
	print("shown:", target:Get())
end):Subscribe()
--> shown: hello

locale:Set("en")
--> shown: hello
```

---

## `state:Apply(factory)`

이 값을 `factory`에 넘기고, `factory`가 돌려준 것을 돌려줍니다. [`Blocker`](/reference/sugar/06-blocker/)나 `Debounce`처럼 값에 붙이는 것을 이어 쓸 때 씁니다.

```luau
Apply: (<U>(self: StateData<T>, factory: (State<T>) -> U) -> U)
     & ((self: StateData<T>, factory: { __apply: (self: any, state: any) -> any }) -> any)
```

| 인자 | 설명 |
|---|---|
| `factory` | 함수, 또는 `__apply` 메서드가 있는 테이블 |

| `factory` | 부르는 것 | 돌려주는 것의 타입 |
|---|---|---|
| 함수 | `factory(state)` | 함수가 돌려준 타입 그대로 |
| `__apply`가 있는 테이블 | `factory:__apply(state)` | `any` |

`Blocker`, `Debounce`, `Throttle`은 테이블 쪽으로, `q.Animate { … }`는 함수 쪽으로 붙습니다.

**`--!strict`에서**

테이블을 넘기면 결과가 `any`입니다. 받는 줄에 결과 타입을 적습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0191`](/reference/errors/01-core-reactive/#quad0191) | `factory`가 함수도 아니고 `__apply`가 있는 테이블도 아닐 때 |

**예시**

```luau
const raw = q.Source(0)
const blocker = q.Blocker()
const gated: q.State<number> = raw:Apply(blocker)
print(gated:Get()) --> 0
```

**더 알고 싶다면** — [Blocker](/reference/sugar/06-blocker/), [How-To 05 테마와 동적 스타일](/how-to/05-theme-and-dynamic-styling/)

---

## `state:Observer(fn)`

값이 바뀔 때마다 `fn`을 부르는 `Observer`를 만듭니다. 자세한 것은 [Observer / Effect 쪽의 같은 항목](/reference/core/05-observer-effect/#stateobserverfn)에 있습니다.

```luau
Observer: (self: StateData<T>, fn: ObserverFn<T>?) -> Observer
```

- `fn`은 값이 아니라 지켜보는 `State<T>`를 받습니다. `:Get()`으로 읽습니다.
- `fn`은 만드는 그 자리에서 한 번 불립니다.

| 코드 | 때 |
|---|---|
| [`Quad0190`](/reference/errors/01-core-reactive/#quad0190) | `fn`이 함수도 nil도 아닐 때 |

---

## `state:Gate(setup)`

위에서 온 알림을 붙잡아 두었다가 정할 때 내보내는 `State<T>`를 만듭니다. [`Blocker`](/reference/sugar/06-blocker/)와 `Debounce`가 이것으로 만들어집니다.

```luau
Gate: (self: StateData<T>, setup: GateSetup) -> State<T>

export type GateEmit = (commit: boolean?) -> boolean
export type GateSetup = (emit: GateEmit) -> () -> ()
```

| 인자 | 설명 |
|---|---|
| `setup` | 만들 때 한 번 불립니다. `emit`을 받고, 위에서 알림이 올 때마다 부를 함수를 돌려줍니다. |

값이 위와 같은 `State<T>`를 돌려줍니다.

**`emit`**

| 부르는 꼴 | 하는 일 |
|---|---|
| `emit()`, `emit(true)` | 붙잡아 둔 알림을 지금 한 번에 내보냅니다. |
| `emit(false)` | 붙잡아 둔 알림을 버립니다. 내보내지 않습니다. |

붙잡아 둔 것이 있었으면 `true`를 돌려줍니다. 없었으면 아무것도 하지 않고 `false`입니다.

**동작**

- 붙잡는 것은 알림뿐입니다. 붙잡아 둔 동안에도 `:Get()`은 최신 값을 돌려줍니다.
- 붙잡아 둔 동안 여러 번 바뀌어도 내보낼 때는 한 번 알립니다.
- 붙잡아 둔 동안 새로 만든 `Observer`나 `Effect`는, 내보낼 때 같은 값으로 한 번 더 불립니다.
- 내보낸 알림을 받는 `Observer`의 `emitFrom`에는 `Source`가 아니라 여럿을 모은 것이 옵니다.
- `:Gate` 위에 `:Gate`를 얹어도 됩니다.
- 내보내는 도중 아래의 `Effect`가 위의 값을 `:Set`하면, 그 변경은 새로 붙잡혀 `setup`이 돌려준 함수를 다시 거칩니다.

**하면 안 되는 것**

- `:Gate`가 여럿 이어졌을 때 아래가 몇 번 불리는지에 기대지 않습니다. 순서에 따라 달라집니다([Blocker](/reference/sugar/06-blocker/)의 `:Off()` 절). 횟수가 아니라 값에 기댑니다.
- 아래의 `Observer`에서 위의 값을 `:Set`하지 않습니다. [`state:Observer(fn)`](/reference/core/05-observer-effect/#stateobserverfn)을 봅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0188`](/reference/errors/01-core-reactive/#quad0188) | `setup`이 함수가 아닐 때 |
| [`Quad0189`](/reference/errors/01-core-reactive/#quad0189) | `setup`이 함수를 돌려주지 않을 때 |

**예시**

```luau
const raw = q.Source(0)
local release: ((commit: boolean?) -> boolean)? = nil

const held: q.State<number> = raw:Gate(function(emit)
	release = emit
	return function() end -- 위에서 알림이 와도 내보내지 않고 붙잡아 둔다
end)

held:Observer(function(target)
	print("held:", target:Get())
end):Subscribe()
--> held: 0

raw:Set(1)
raw:Set(2)
print(held:Get()) --> 2

print((release :: any)())
--> held: 2
--> true
```

**더 알고 싶다면** — [Blocker](/reference/sugar/06-blocker/)는 이 위에 만든 것입니다. [Observer / Effect](/reference/core/05-observer-effect/)

---

## `q.Marker.toState(m)`

컴포넌트가 `StateMarker<T>`로 받은 prop을, 메서드를 부를 수 있는 `State<T>`로 돌려받습니다.

```luau
toState: <T>(m: StateMarker<T>) -> State<T>
```

| 인자 | 설명 |
|---|---|
| `m` | `StateMarker<T>`로 받은 `State`나 `Source`. 리터럴 값은 먼저 걸러 냅니다. |

`m` 자신을 `State<T>` 타입으로 돌려줍니다. 새로 만들거나 구독하지 않습니다.

컴포넌트는 반응형 prop을 메서드가 없는 `StateMarker<T>`로 받습니다. props 타입이 가벼워지기 때문입니다([여러 화면에서 쓸 버튼 만들기](/how-to/01-component-conventions/)). 본문에서 `:Compute`나 `:Get`을 부르려면 이것으로 `State<T>`를 돌려받습니다.

- `(v :: any) :: q.State<T>`로 캐스트해도 실행 결과는 같습니다. 다만 캐스트는 `T`를 검사하지 않습니다. `q.Marker.toState`는 `T`를 그대로 이어받습니다.

**`q.Marker`의 계약**

`q.Marker`의 함수는 마커 타입으로 받은 값을 그 전체 타입으로 돌려줍니다. 같은 값을 돌려주고, 맞는 종류가 아니면 에러를 내며, 평범한 값을 감싸 주지 않습니다.

- 프로바이더나 플러그인은 자기 값 타입의 항목을 더할 수 있습니다. 자기 함수 안에서 `q.Marker.toWidget = toWidget`처럼 직접 넣고, 확장 타입에 그 항목을 적습니다(가상의 예입니다).
- 확장 표에 `Marker` 필드를 담아 돌려주지 않습니다. 합치기가 한 단계뿐이라 `q.Marker` 전체가 바뀝니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0290`](/reference/errors/01-core-reactive/#quad0290) | `m`이 `State`가 아닐 때. `T \| StateMarker<T>`로 받은 prop은 `type(v)`로 리터럴을 먼저 가릅니다. |

**예시**

```luau
-- QuadTypes = quad_types 패키지(설정 모듈이 StateMarker를 다시 내보내지 않으면 직접)
type Props = { read Disabled: (boolean | QuadTypes.StateMarker<boolean>)? }

local function Toggle(props: Props)
	const v = props.Disabled
	const disabled: q.State<boolean> = if v == nil then q.Source(false)
		elseif type(v) == "boolean" then q.Source(v)
		else q.Marker.toState(v)
	-- 이 아래는 갈래 없이 disabled:Compute(...)
end
```

**더 알고 싶다면** — [`q.isState(x)`](/reference/core/11-predicates/#술어-표), [입력 자리는 마커](/how-to/01-component-conventions/)

---

## `q.Marker.toSource(m)`

컴포넌트가 `SourceMarker<T>`로 받은 prop을 `Source<T>`로 돌려받습니다. `Value`처럼 컴포넌트가 값을 되써야 하는 prop에 씁니다.

```luau
toSource: <T>(m: SourceMarker<T>) -> Source<T>
```

| 인자 | 설명 |
|---|---|
| `m` | `q.Source(v)`로 만든 값 |

`m` 자신을 `Source<T>` 타입으로 돌려줍니다.

- `SourceMarker<T>` 자리에 `:Compute`로 만든 `State<T>`를 넘기면 타입 에러가 납니다.
- 제네릭 컴포넌트에서 `T`는 대개 추론됩니다. 안 되면 `<<T>>`로 적습니다.

**`--!strict`에서**

| 부딪히는 것 | 고치는 법 |
|---|---|
| `SourceMarker<EnumItem>` 자리가 `Source<Enum.EasingStyle>`을 거부합니다. `SourceMarker<T>`는 `T`가 정확히 같아야 합니다. `Source<any>`도 거부됩니다. | 만들 때 `q.Source<<EnumItem>>(...)`처럼 넓게 적습니다. 컴포넌트의 `T`가 추론되지 않으면 `RadioButton<<Enum.EasingStyle>> { ... }`처럼 적습니다. |
| `Source<T>` 변수를 바로 `q.Marker.toSource(src)`에 넘기면 `T`가 추론되지 않습니다(luau-lsp 1.70.1). | 이미 `Source<T>`면 거칠 필요가 없으니 그대로 씁니다. 꼭 거쳐야 하면 `q.Marker.toSource<<T>>(src)`로 적습니다. |

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0291`](/reference/errors/01-core-reactive/#quad0291) | `m`이 `Source`가 아닐 때. 캐스트로 타입 검사를 건너뛰고 `:Compute`로 만든 `State`를 넘긴 경우입니다. |

**예시**

```luau
-- QuadTypes = quad_types 패키지
type RadioProps<T> = { read Value: QuadTypes.SourceMarker<T>, read Option: T }

local function Radio<T>(props: RadioProps<T>)
	const value = q.Marker.toSource(props.Value)
	-- 클릭하면 value:Set(props.Option)
end
```

**더 알고 싶다면** — [`q.Source(v)`](/reference/core/02-source/#qsourcev), [`q.isSource(x)`](/reference/core/11-predicates/#술어-표)
