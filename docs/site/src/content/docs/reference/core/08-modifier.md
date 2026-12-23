---
title: Modifier
description: 프로퍼티 묶음을 값 하나로 — 만들기, 필드를 바꾸는 setter, Peek, Apply, Overridden, 클래스 태그와 다운캐스트
---

`Modifier`는 프로퍼티 몇 개를 값 하나로 묶은 것입니다. 원소의 숫자 키 자리에 놓으면 그 필드가 문자 키에 적은 것처럼 들어갑니다.

Modifier는 바뀌지 않습니다. 필드를 바꾸는 메서드는 모두 새 Modifier를 돌려주고, 원래 것은 그대로 둡니다. 그래서 기본 Modifier 하나에서 여러 변형을 갈라 만들어도 서로 섞이지 않습니다.

| 만드는 것 | 쓰는 곳 |
|---|---|
| `q.Modifier "Class" { … }` | Roblox 원소에 놓을 때. 필드가 그 클래스의 프로퍼티로 타입 검사됩니다([roblox/03](/reference/roblox/03-modifier-spread/)). |
| [`q.Raw.Modifier(...)`](#qrawmodifier) | 클래스 태그가 없는 무타입 Modifier. 필드를 타입 검사하지 않습니다. |

quad-roblox의 원소(`q.Elem "Frame" { … }`)는 타입 검사에서 무타입 Modifier를 받지 않습니다. 런타임에서는 받습니다. Roblox 원소에는 `q.Modifier "Class"`를 씁니다.

쓰는 법은 [시작하기 10장](/getting-started/10-modifier/)에 있습니다.

이 쪽의 항목: [`q.Raw.Modifier`](#qrawmodifier) · [`mod:<Field>`](#modfieldvalue) · [`mod:Peek`](#modpeektkey) · [`mod:Apply`](#modapplyfactory) · [`mod:Overridden`](#modoverridden) · [`mod:As(name)`](#modasname) · [`mod:As<Class>()`](#modasclass) · [`q.Raw.Modifier.Overridden`](#qrawmodifieroverridden) · [`q.Raw.Modifier.TypedFactory`](#qrawmodifiertypedfactorytname) · [`q.Raw.Modifier.DefineSubtype`](#qrawmodifierdefinesubtypeparent-subtype)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## 공통 타입

```luau skip
-- 필드에 담긴 그대로의 값: 적은 값, State, 또는 None
type ModifierFieldOut<T> = T | State<T> | None
```

`Modifier`의 메서드는 아래에 항목마다 있습니다. 클래스 태그는 `__quadModifier` 필드에 있고, 무타입이면 `true`, 타입이 있으면 클래스 이름입니다.

---

## 숫자 키 자리에 놓는다

Modifier는 원소의 숫자 키 자리에 놓습니다. 겹치는 필드는 아래 순서로 정해집니다.

- 문자 키에 직접 적은 것이 어느 Modifier의 필드보다 이깁니다. 직접 적은 `q.None`도 같습니다.
- Modifier끼리는 숫자 키 자리의 뒤쪽에 놓은 것이 이깁니다.

Modifier를 놓은 숫자 키 자리 때문에 배열에 구멍이 생기지는 않습니다.

**하면 안 되는 것**

- 문자 키의 값으로 적지 않습니다.
- Modifier를 `Source`에 담아 통째로 갈아 끼우지 않습니다. 바뀌는 것은 필드의 값으로 `State`를 넣습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0068`](/reference/errors/02-dispatch-bookkeeping/#quad0068) | 문자 키의 값으로 적을 때 |
| [`Quad0181`](/reference/errors/01-core-reactive/#quad0181) | `Source`에 담을 때 |

**예시**

```luau
const base = q.Modifier "Frame" { BackgroundTransparency = 1, BorderSizePixel = 2 }
const accent = q.Modifier "Frame" { BackgroundTransparency = 0.5 }
const box = q.Elem "Frame" { base, accent, BorderSizePixel = 0 }
print(box.BackgroundTransparency, box.BorderSizePixel)
--> 0.5 0
```

---

## `q.Raw.Modifier(...)`

필드 테이블과 Modifier를 합쳐 무타입 Modifier를 만듭니다.

```luau
Modifier: setmetatable<{
    Overridden: (...any) -> any,
    TypedFactory: <T>(name: string) -> (...(Modifier | { [string]: any })) -> T,
    DefineSubtype: (parent: string, subtype: string) -> (),
}, { __call: (self: any, ...(Modifier | { [string]: any })) -> Modifier }>
```

부르면 Modifier를 만들고, 필드로는 [`Overridden`](#qrawmodifieroverridden), [`TypedFactory`](#qrawmodifiertypedfactorytname), [`DefineSubtype`](#qrawmodifierdefinesubtypeparent-subtype)을 꺼냅니다.

| 인자 | 설명 |
|---|---|
| `...` | Modifier나 필드 테이블. 뒤 인자가 필드마다 앞 인자를 덮어씁니다. |

새 무타입 Modifier를 돌려줍니다. 인자가 없으면 빈 Modifier입니다. `q.Raw.Modifier()`와 `q.Raw.Modifier({})`는 같습니다.

**필드 테이블에 적을 수 있는 것**

- 필드 테이블은 메타테이블이 없는 평범한 테이블입니다. `Source`, `Ref`, `Tag` 같은 quad 값을 인자로 넘기지 않습니다.
- 필드의 값으로 `State`와 `Source`는 됩니다.
- 필드의 값으로 함수는 안 됩니다. 값을 바꾸는 함수는 [`mod:<Field>(fn)`](#modfieldvalue)로 넘기고, 이벤트 핸들러는 원소의 문자 키에 적습니다.
- 필드의 값으로 `Ref`, `Observer`, `Effect`, `Slot`, `Modifier`, `Spread`는 안 됩니다. 원소의 숫자 키 자리에 놓습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0065`](/reference/errors/02-dispatch-bookkeeping/#quad0065) | 인자가 Modifier도 평범한 테이블도 아닐 때 |
| [`Quad0059`](/reference/errors/02-dispatch-bookkeeping/#quad0059) | 필드 이름이 빈 문자열이거나 문자열이 아닐 때 |
| [`Quad0060`](/reference/errors/02-dispatch-bookkeeping/#quad0060) | 필드 이름이 `Peek`, `Apply`, `Overridden`, `As`일 때 |
| [`Quad0061`](/reference/errors/02-dispatch-bookkeeping/#quad0061) | 필드 이름이 `As`와 대문자로 시작할 때 |
| [`Quad0062`](/reference/errors/02-dispatch-bookkeeping/#quad0062) | 필드 이름이 `__`로 시작할 때 |
| [`Quad0063`](/reference/errors/02-dispatch-bookkeeping/#quad0063) | 필드의 값이 함수일 때 |
| [`Quad0057`](/reference/errors/02-dispatch-bookkeeping/#quad0057) | 필드의 값이 `Ref`, `Observer`, `Effect`, `Slot`, `Modifier`, `Spread`일 때 |

**예시**

```luau
const card = q.Modifier "Frame" {
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
}
const wide = q.Modifier "Frame" (card, { BorderSizePixel = 2, LayoutOrder = 3 })
const panel = q.Elem "Frame" { wide }
print(panel.BackgroundTransparency, panel.BorderSizePixel, panel.LayoutOrder)
--> 0.2 2 3
```

**더 알고 싶다면** — [다크 테마와 라이트 테마](/how-to/05-theme-and-dynamic-styling/), [여러 화면에서 쓸 버튼 만들기](/how-to/01-component-conventions/)

---

## `mod:<Field>(value)`

그 필드만 바꾼 새 Modifier를 돌려줍니다.

```luau
<Field>: (self: Modifier<C>, value: ModifierField<T>) -> Modifier<C>
```

`<Field>` 자리에는 필드 이름을 씁니다. `Peek`, `Apply`, `Overridden`, `As`와 `As`에 대문자가 이어지는 이름을 뺀 문자열은 모두 이렇게 부를 수 있습니다. 위 시그니처는 quad-roblox의 `Modifier<C>`에서의 모양입니다.

| 넘긴 것 | 되는 일 |
|---|---|
| 값 | 그 필드를 그 값으로 덮어씁니다. |
| `State<T>` | 필드가 그 `State<T>`를 듭니다. 놓인 인스턴스의 프로퍼티가 값을 따라갑니다. |
| 함수 | 지금 값을 받아 새 값을 돌려주는 변환입니다. 아래 표를 봅니다. |
| `nil` | 이 Modifier에서 그 필드가 빠집니다. 앞에 놓인 Modifier나 문자 키가 채울 수 있습니다. |
| `q.None` | 필드를 `None`으로 둡니다. 놓인 인스턴스의 프로퍼티를 비웁니다. |

`nil`과 `q.None`은 다릅니다. `nil`은 이 Modifier가 그 필드를 다루지 않는다는 뜻이고, `q.None`은 비우라는 값입니다. `mod:X(if c then v else nil)`처럼 조건에 따라 `nil`을 넘겨도 됩니다.

새 Modifier의 클래스 태그는 원래 것과 같습니다.

**변환 함수가 받는 것과 불리는 때**

변환 함수는 그 필드의 지금 값에 따라 다르게 돕니다.

| | 지금 값이 평범한 값 | 지금 값이 `State<T>` |
|---|---|---|
| 받는 `old` | 그 값. 필드가 없으면 `nil` | 그 `State<T>`. `old:Get()`으로 읽습니다. |
| 불리는 때 | setter를 부른 줄에서 | 그 Modifier를 놓은 원소를 만들 때부터, 값이 바뀔 때마다 |
| `nil`을 돌려주면 | 필드가 빠져 앞선 Modifier의 값이 남습니다. | 필드가 남아 앞선 Modifier의 값을 덮고 `nil`을 씁니다. |
| 함수를 돌려주거나 에러를 내면 | setter를 부른 줄에서 에러가 납니다. | 원소를 만드는 줄이나 그 뒤의 `:Set` 줄에서 에러가 납니다. |

비우려는 뜻이면 `nil` 대신 `q.None`을 돌려줍니다.

**하면 안 되는 것**

- 이벤트 이름의 setter에 핸들러를 넘기지 않습니다. 핸들러가 아니라 변환으로 한 번 불리고, 이벤트에 연결되지 않습니다. 이벤트 핸들러는 원소의 문자 키에 적습니다.

**`--!strict`에서**

- 무타입 `q.Raw.Modifier()`의 타입에는 setter가 없습니다. `q.Raw.Modifier():Size(…)`는 없는 속성이라는 진단이 납니다. `q.Modifier "Class"`나 [`TypedFactory`](#qrawmodifiertypedfactorytname)로 만들거나, 필드를 생성자의 테이블에 적습니다.
- 변환 함수의 `old`는 `ModifierFieldOut<T>?`입니다. 쓰는 갈래로 `(old :: number)`처럼 캐스트합니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0057`](/reference/errors/02-dispatch-bookkeeping/#quad0057) | `Ref`, `Observer`, `Effect`, `Slot`, `Modifier`, `Spread`를 넘기거나 변환이 돌려줄 때 |
| [`Quad0063`](/reference/errors/02-dispatch-bookkeeping/#quad0063) | 변환이 함수를 돌려줄 때 |
| [`Quad0058`](/reference/errors/02-dispatch-bookkeeping/#quad0058) | 문자열이 아닌 키로 setter를 꺼낼 때. 그런 키는 원소의 테이블에 직접 적습니다. |

**예시**

```luau
const base = q.Modifier "Frame" { BackgroundTransparency = 0.5, LayoutOrder = 1 }

const dimmed = base:BackgroundTransparency(0.9)
const bumped = base:LayoutOrder(function(old)
	return (old :: number) + 1
end)
print(base:Peek<<number>>("BackgroundTransparency"), dimmed:Peek<<number>>("BackgroundTransparency"))
--> 0.5 0.9
print(bumped:Peek<<number>>("LayoutOrder"))
--> 2

const order = q.Source(1)
const doubled = base:LayoutOrder(order):LayoutOrder(function(old)
	return (old :: q.StateData<number>):Get() * 2
end)
const frame = q.Elem "Frame" { doubled }
print(frame.LayoutOrder)
--> 2
order:Set(5)
print(frame.LayoutOrder)
--> 10
```

---

## `mod:Peek<<T>>(key)`

필드에 담긴 값을 그대로 돌려줍니다.

```luau
Peek: <T>(self: Modifier, key: string) -> ModifierFieldOut<T>?
type ModifierFieldOut<T> = T | State<T> | None
```

| 인자 | 설명 |
|---|---|
| `key` | 필드 이름. 빈 문자열은 안 됩니다. |

필드가 `State<T>`를 들고 있으면 그 `State<T>`를, `None`이면 `None`을 돌려줍니다. `:Get()`을 부르지 않습니다. 필드가 없으면 `nil`입니다.

`T`는 부르는 쪽이 적습니다. 무타입 `q.Raw.Modifier`에서는 그 필드에 담길 수 있는 백엔드의 값까지 `T`에 넣습니다. 필드에 `Tween`이 담길 수 있으면 `mod:Peek<<UDim2 | Tween<UDim2>>>("Size")`처럼 씁니다. `q.Modifier "Class"`로 만든 것은 이미 그렇게 되어 있습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0049`](/reference/errors/02-dispatch-bookkeeping/#quad0049) | `key`가 빈 문자열이거나 문자열이 아닐 때 |

**예시**

```luau
const size = q.Source(UDim2.fromOffset(100, 40))
const mod = q.Raw.Modifier { Size = size, Visible = true }

print(mod:Peek<<UDim2>>("Size") == size)
--> true
print(mod:Peek<<boolean>>("Visible"), mod:Peek<<string>>("Text"))
--> true nil
```

---

## `mod:Apply(factory)`

`factory`에 이 Modifier를 넘겨 부르고, 그 결과를 돌려줍니다.

```luau
Apply: <U>(self: any, factory: (any) -> U) -> U
```

| 인자 | 설명 |
|---|---|
| `factory` | Modifier를 받아 무엇이든 돌려주는 함수 |

`factory(mod)`의 결과를 그대로 돌려줍니다. 타입을 적은 `factory`면 그 타입이, 적지 않았으면 `any`가 됩니다.

여러 setter를 함수 하나로 묶어 두고 이어 부르는 중간에 끼울 때 씁니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0050`](/reference/errors/02-dispatch-bookkeeping/#quad0050) | `factory`가 함수가 아닐 때 |

**예시**

```luau
local function rounded(mod: any)
	return mod:BorderSizePixel(0):BackgroundTransparency(0.1)
end

const styled = q.Raw.Modifier():Apply(rounded)
print(styled:Peek("BorderSizePixel"), styled:Peek("BackgroundTransparency"))
--> 0 0.1
```

---

## `mod:Overridden(...)`

이 Modifier에 다른 Modifier들을 필드마다 덮어쓴 새 Modifier를 돌려줍니다.

```luau
Overridden: (self: Modifier, ...any) -> any
```

뒤에 넘긴 것이 이깁니다. `a:Overridden(b)`는 [`q.Raw.Modifier.Overridden(a, b)`](#qrawmodifieroverridden)와 같습니다.

Modifier 둘을 원소의 숫자 키 자리에 차례로 놓아도 결과는 같습니다. 합친 것을 변수 하나에 담아 두거나 다른 곳에 넘겨야 할 때 이 메서드를 씁니다.

돌려받는 것은 무타입입니다. 클래스가 필요하면 [`mod:As<Class>()`](#modasclass)로 다시 내립니다.

---

## `mod:As(name)`

검사하지 않고 타입을 바꾸거나 클래스 태그를 갈아 끼웁니다.

```luau
As: <T>(self: Modifier, name: string?) -> T
```

| 인자 | 설명 |
|---|---|
| `name` | 바꿀 클래스 이름. 생략하면 값은 그대로 두고 타입만 바꿉니다. |

`T`로 돌려줍니다. `T`는 부르는 쪽이 적습니다(`mod:As<<MyModifier>>()`).

`name`을 주면 등록된 클래스인지만 보고 태그를 바꿉니다. 조상 관계는 보지 않습니다. 조상 관계를 검사하려면 [`mod:As<Class>()`](#modasclass)를 씁니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0051`](/reference/errors/02-dispatch-bookkeeping/#quad0051) | `name`이 문자열이 아닐 때 |
| [`Quad0052`](/reference/errors/02-dispatch-bookkeeping/#quad0052) | `name`이 등록되지 않은 클래스일 때 |

---

## `mod:As<Class>()`

조상 클래스의 Modifier를 하위 클래스의 Modifier로 내립니다.

```luau
As<Class>: (self: Modifier<Ancestor>) -> Modifier<Class> -- 하위 클래스마다 하나씩(타입 함수가 계산)
```

그 클래스 태그를 단 새 Modifier를 돌려줍니다. `mod:AsFrame()`, `mod:AsTextButton()`처럼 `As`에 클래스 이름을 붙여 부릅니다.

**내릴 수 있는 때**

대상 클래스가 등록되어 있고, 지금 태그가 아래 셋 중 하나여야 합니다.

| 지금 태그 | |
|---|---|
| 무타입 | 내립니다 |
| 대상 클래스 자신 | 내립니다 |
| 대상 클래스의 조상 | 내립니다. 부모가 여럿이면 모든 경로를 봅니다. |

`As`에 대문자가 이어지는 이름은 필드 이름으로 쓸 수 없습니다. 그래서 `mod:AsTextLabl()` 같은 오타는 필드를 만들지 않고 에러를 냅니다. `AspectRatio`처럼 `As` 다음이 소문자면 평범한 setter입니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0055`](/reference/errors/02-dispatch-bookkeeping/#quad0055) | 대상 클래스가 등록되지 않았을 때 |
| [`Quad0056`](/reference/errors/02-dispatch-bookkeeping/#quad0056) | 지금 태그가 대상의 조상이 아닐 때. 억지로 바꾸려면 [`:As(name)`](#modasname)을 씁니다. |

**예시**

```luau
const common = q.Modifier "GuiObject" ():Visible(true)
const button = common:AsTextButton()
print(button:Peek<<boolean>>("Visible"))
--> true
```

---

## `q.Raw.Modifier.Overridden(...)`

Modifier들을 필드마다 합친 새 Modifier를 돌려줍니다.

```luau
Overridden: (...any) -> any
```

| 인자 | 설명 |
|---|---|
| `...` | 합칠 Modifier. 하나 이상이고, 뒤에 넘긴 것이 이깁니다. |

새 무타입 Modifier를 돌려줍니다.

[`q.Raw.Modifier(...)`](#qrawmodifier)와 같은 방식으로 합치지만 Modifier만 받습니다. 필드에 담긴 값은 그대로 옮겨집니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0053`](/reference/errors/02-dispatch-bookkeeping/#quad0053) | 인자가 하나도 없을 때 |
| [`Quad0054`](/reference/errors/02-dispatch-bookkeeping/#quad0054) | 인자가 Modifier가 아닐 때 |

**예시**

```luau
const theme = q.Raw.Modifier { BackgroundTransparency = 0.2, BorderSizePixel = 1 }
const danger = q.Raw.Modifier { BackgroundTransparency = 0 }

const merged = q.Raw.Modifier.Overridden(theme, danger)
print(merged:Peek("BackgroundTransparency"), merged:Peek("BorderSizePixel"))
--> 0 1
```

---

## `q.Raw.Modifier.TypedFactory<<T>>(name)`

클래스 이름을 등록하고, 그 태그를 다는 생성자를 돌려줍니다.

```luau
TypedFactory: <T>(name: string) -> (...(Modifier | { [string]: any })) -> T
```

| 인자 | 설명 |
|---|---|
| `name` | Modifier의 클래스 이름. 빈 문자열은 안 됩니다. |

생성자를 돌려줍니다. 부르는 모양은 [`q.Raw.Modifier(...)`](#qrawmodifier)와 같습니다. 같은 이름으로 다시 부르면 같은 생성자가 나오므로, 두 모듈이 같은 클래스를 등록해도 됩니다.

`q.Modifier "Class"`도 이 함수로 만든 생성자입니다. 컴포넌트가 자기 클래스를 등록할 때도 씁니다. 상속 관계는 [`DefineSubtype`](#qrawmodifierdefinesubtypeparent-subtype)으로 따로 등록합니다.

**`--!strict`에서**

- quad-roblox의 입력 자리 마커 `ModifierInto<C>`는 엔진 클래스의 태그만 받습니다. 직접 등록한 클래스의 Modifier는 `:AsTextButton()`처럼 엔진 클래스로 내려서 넘깁니다([roblox/03](/reference/roblox/03-modifier-spread/#modifierc--modifierintoc--spreadc--spreadintoc)).

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0066`](/reference/errors/02-dispatch-bookkeeping/#quad0066) | `name`이 빈 문자열이거나 문자열이 아닐 때 |

**예시**

```luau
const QuadTypes = require("@game/ReplicatedStorage/roblox_packages/quad_types")

type CardModifier = {
	read __quadModifier: "Card",
	Elevation: (self: CardModifier, value: number) -> CardModifier,
	Peek: <T>(self: CardModifier, key: string) -> QuadTypes.ModifierFieldOut<T>?,
	As: <T>(self: CardModifier, name: string?) -> T,
}

const Card = q.Raw.Modifier.TypedFactory<<CardModifier>>("Card")
const raised = Card({ Elevation = 2 })
print(raised:Elevation(3):Peek<<number>>("Elevation"))
--> 3
```

---

## `q.Raw.Modifier.DefineSubtype(parent, subtype)`

`subtype`이 `parent`의 하위 클래스라고 등록합니다.

```luau
DefineSubtype: (parent: string, subtype: string) -> ()
```

| 인자 | 설명 |
|---|---|
| `parent` | 상위 클래스 이름 |
| `subtype` | 하위 클래스 이름 |

돌려주는 것은 없습니다. 두 이름 모두 그 자리에서 등록되므로 순서를 신경 쓰지 않아도 됩니다.

등록한 관계는 [`mod:As<Class>()`](#modasclass)가 조상인지 볼 때 씁니다.

- 한 클래스가 부모를 여럿 가질 수 있습니다.
- 같은 관계를 두 번 등록하면 아무 일도 하지 않습니다.
- 순환이 되는 관계만 막습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0066`](/reference/errors/02-dispatch-bookkeeping/#quad0066) | `parent`나 `subtype`이 빈 문자열이거나 문자열이 아닐 때 |
| [`Quad0067`](/reference/errors/02-dispatch-bookkeeping/#quad0067) | 등록하면 순환이 될 때 |

**예시**

```luau
const Clickable = q.Raw.Modifier.TypedFactory<<any>>("Clickable")
q.Raw.Modifier.TypedFactory<<any>>("Card")
q.Raw.Modifier.DefineSubtype("Clickable", "Card")

const card = Clickable({ Active = true }):AsCard()
print(card:Peek("Active"))
--> true
```
