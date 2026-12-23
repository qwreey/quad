---
title: Ref
description: 값 하나를 담는 상자 — q.Ref, q.PreRef, q.PostRef와 콜백 등록, :Wait, :Unwrap
---

`Ref<T>`는 값 하나를 담는 상자입니다. 값이 `:Set`으로 바뀔 때 등록된 콜백을 부릅니다. `State<T>`가 아니어서 `:Get`이나 `:Compute`는 없습니다.

숫자 키 자리에 놓으면 quad가 그 자리에 만들어진 인스턴스를 넣어 줍니다. 셋은 채워지는 때가 다릅니다.

| | 채워지는 때 |
|---|---|
| [`q.Ref`](#qreftdefault) | 자기 숫자 키 자리가 처리될 때 |
| [`q.PreRef`](#qprereftdefault) | 그 인스턴스의 자식과 프로퍼티가 처리되기 전 |
| [`q.PostRef`](#qpostreftdefault) | 그 인스턴스의 자식과 프로퍼티가 전부 처리된 뒤 |

쓰는 법은 [시작하기 07장](/getting-started/07-ref/)과 [09장](/getting-started/09-lifecycle-hooks/)에 있습니다.

이 쪽의 항목: [`q.Marker.toRef(m)`](#qmarkertorefm--qmarkertorefoutm--qmarkertorefinm) · [`q.Ref`](#qreftdefault) · [`q.PreRef`](#qprereftdefault) · [`q.PostRef`](#qpostreftdefault) · [`ref.Value`](#refvalue) · [`ref.Revision`](#refrevision) · [`ref.Callbacks`](#refcallbacks) · [`ref.WeakCallbacks`](#refweakcallbacks) · [`ref:Set`](#refsetvalue) · [`ref:Callback`](#refcallbackfn) · [`ref:WeakCallback`](#refweakcallbackfn) · [`ref:Uncallback`](#refuncallbackfn) · [`ref:Wait`](#refwaitthread) · [`ref:Unwrap`](#refunwrap) · [`ref:UnwrapWait`](#refunwrapwait)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## 공통 타입

```luau skip
type RefCallback<T> = (value: T, ref: Ref<T>) -> ()

type PreRef<T> = Ref<T> & { read __quadPreRef: true }
type PostRef<T> = Ref<T> & { read __quadPostRef: true }
```

`Ref<T>`의 필드와 메서드는 아래에 항목마다 있습니다.

- 콜백의 둘째 인자는 그 `Ref<T>` 자신입니다. 쓰지 않으면 받지 않아도 됩니다.
- 값을 바꾸는 메서드는 모두 자기 자신을 돌려주므로 이어 부를 수 있습니다. `q.PreRef(x):Callback(fn)`도 그대로 `PreRef<T>`입니다.
- `Ref<T>`는 `T`가 정확히 맞아야 합니다. `Ref<Frame>`은 `Ref<Instance>` 자리에 들어가지 않습니다. 받는 자리의 타입을 그 `Ref<T>`와 같게 적거나, 아래의 마커를 씁니다.

---

## Ref를 받는 자리 — 마커와 뷰

컴포넌트나 함수가 `Ref<T>`를 인자로 받을 때는 전체형 `Ref<T>` 대신 그 자리에서 하는 일에 맞는 마커를 적습니다. State를 `StateMarker<T>`로 받는 것과 같은 규칙입니다([여러 화면에서 쓸 버튼 만들기](/how-to/01-component-conventions/)).

```luau skip
type RefOutMarker<T> = { read __quadRefOut: () -> T }
type RefInMarker<T> = { read __quadRefIn: (T) -> () }
type RefMarker<T> = RefOutMarker<T> & RefInMarker<T>
```

| 마커 | 쓰는 자리 | 들어가는 것 |
|---|---|---|
| `RefInMarker<T>` | 받은 것을 숫자 키 자리에 놓기만 할 때 | `T`보다 넓은 `Ref`. `RefInMarker<Frame?>`에 `Ref<GuiObject?>`가 들어가고, `Ref<TextLabel?>`은 막힙니다. |
| `RefOutMarker<T>` | 값을 읽거나 콜백을 걸기만 할 때 | `T`보다 좁은 `Ref`. `RefOutMarker<GuiObject?>`에 `Ref<Frame?>`이 들어갑니다. |
| `RefMarker<T>` | 읽고 `:Set`도 할 때 | `T`가 같은 `Ref`만 |

`q.Ref`, `q.PreRef`, `q.PostRef`로 만든 것은 세 마커 자리에 모두 들어갑니다. 숫자 키 자리 자체가 `RefInMarker`의 규칙을 따릅니다.

본문에서 메서드를 불러야 하면 [`q.Marker`](#qmarkertorefm--qmarkertorefoutm--qmarkertorefinm)로 같은 값을 돌려받습니다. 전체형을 쥐고 있으면 변환 없이 뷰 타입의 변수에 바로 담아도 됩니다.

**하면 안 되는 것**

- 인자 자리에 `Ref<Frame?>?`처럼 전체형을 옵셔널로 적지 않습니다. Luau가 타입 인자를 검사하지 않아 `Ref<TextLabel?>`도 막지 못합니다. 마커를 적습니다.

---

## `q.Marker.toRef(m)` · `q.Marker.toRefOut(m)` · `q.Marker.toRefIn(m)`

마커로 받은 값을 메서드를 부를 수 있는 타입으로 돌려받습니다.

```luau
toRef: <T>(m: RefMarker<T>) -> Ref<T>,
toRefOut: <T>(m: RefOutMarker<T>) -> RefOut<T>,
toRefIn: <T>(m: RefInMarker<T>) -> RefIn<T>,
```

```luau skip
type RefOut<T> = { -- 읽기 뷰
    read Value: T,
    read Revision: number,
    read Callback: (self: any, fn: (value: T, ref: any) -> ()) -> any,
    read WeakCallback: (self: any, fn: (value: T, ref: any) -> ()) -> any,
    read Uncallback: (self: any, fn: (value: T, ref: any) -> ()) -> any,
    read Wait: (self: any, thread: thread?) -> any,
    read Unwrap: (self: any) -> StripNil<T>,
}
type RefIn<T> = { -- 쓰기 뷰
    read Set: (self: any, value: T) -> any,
}
```

| 인자 | 설명 |
|---|---|
| `m` | `q.Ref`, `q.PreRef`, `q.PostRef`로 만든 값 |

`m` 자신을 돌려줍니다. 새 `Ref<T>`를 만들지 않으므로, `RefIn` 뷰로 `:Set`한 값은 `RefOut` 뷰의 `.Value`와 콜백에 보입니다. [`q.Marker.toState`](/reference/core/03-state/#qmarkertostatem)와 같은 규칙입니다.

뷰의 메서드는 `any`를 돌려줍니다. 이어 부른 결과에 타입이 필요하면 다시 적습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0292`](/reference/errors/01-core-reactive/#quad0292) | `m`이 `Ref`가 아닐 때 |

**예시**

```luau
type CardProps = {
	read Ref: q.RefInMarker<Frame?>?,
	read Watch: q.RefOutMarker<GuiObject?>?,
}

local function Card(props: CardProps)
	if props.Watch then
		q.Marker.toRefOut(props.Watch):Callback(function(inst)
			print("Watch:", if inst then inst.ClassName else "nil")
		end)
	end
	return q.Elem "Frame" {
		props.Ref or q.None, -- 놓기만 하므로 변환하지 않습니다
	}
end

const label = q.Elem "TextLabel" {}
const labelRef = q.Ref<<TextLabel?>>(label)
const cardRef = q.Ref<<Frame?>>(nil)
Card({ Ref = cardRef, Watch = labelRef })
--> Watch: TextLabel
print(cardRef.Value and cardRef.Value.ClassName)
--> Frame
```

**더 알고 싶다면** — [`q.isRef(x)`](/reference/core/11-predicates/#술어-표)

---

## 숫자 키 자리에만 놓는다

`Ref`, `PreRef`, `PostRef`는 원소의 숫자 키 자리에 놓습니다. 다른 자리에 두면 아래처럼 됩니다.

| 둔 곳 | `Ref` | `PreRef`, `PostRef` |
|---|---|---|
| 숫자 키 자리 | 채워집니다 | 채워집니다 |
| `Source`나 `Store`에 담아 숫자 키 자리에 | 채워집니다 | [`Quad0136`](/reference/errors/04-ref-observer-effect/#quad0136) |
| 문자 키의 값 | [`Quad0076`](/reference/errors/02-dispatch-bookkeeping/#quad0076) | [`Quad0068`](/reference/errors/02-dispatch-bookkeeping/#quad0068) |
| Modifier의 필드 | [`Quad0057`](/reference/errors/02-dispatch-bookkeeping/#quad0057) | [`Quad0057`](/reference/errors/02-dispatch-bookkeeping/#quad0057) |

문자 키가 그 클래스의 프로퍼티나 이벤트 이름이면 위 에러 대신 다른 일이 납니다.

- `--!strict`에서는 props 타입이 그 자리의 `Ref`를 막습니다.
- 타입 검사 없이 넘기면 프로퍼티에 `Ref`가 그대로 대입됩니다. 번호 없는 대입 에러가 나거나, 에러 없이 엉뚱한 값이 들어갑니다(`Name = ref`, `Size = ref`).
- 이벤트 이름이면 [`Quad0218`](/reference/errors/07-roblox/#quad0218)이 납니다(`Activated = ref`).
- [`q.debug`](/reference/core/01-quad-module/#qdebug)를 켜면 이런 자리마다 경고가 한 줄 나옵니다. 같은 원소와 키에는 한 번입니다.

**한 자리에만 놓습니다**

`Ref` 하나는 한 자리에만 놓습니다. `PreRef`와 `PostRef`는 한 번 채워지면 다시 쓸 수 없어서, 인스턴스마다 새로 만듭니다.

[`Fallback`/`Traceback`](/reference/sugar/05-fallback-traceback/) 경계 밖에서 만들어 안으로 넘긴 것도 같습니다. 경계 안에서 에러가 난 뒤 다시 시도할 때는 새로 만들어 넘깁니다.

**하면 안 되는 것**

- 경계 안에서 에러가 난 뒤 같은 `Ref`류를 다시 넘기지 않습니다. 다시 시도하는데 `Quad0069`나 `Quad0232`가 나면, 앞선 시도에 넘긴 것을 그대로 넘기고 있지 않은지 봅니다.
- `Source`에 담아 놓은 `Ref`의 콜백에서 그 `Source`에 다른 값을 `:Set`하지 않습니다. 같은 값을 되쓰려면 [`:SetIfChanged`](/reference/core/02-source/#sourcesetifchangedv)를 씁니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0232`](/reference/errors/06-module-backend/#quad0232) | 한 `Ref`를 같은 인스턴스의 두 자리나 다른 인스턴스에 또 놓을 때 |
| [`Quad0069`](/reference/errors/02-dispatch-bookkeeping/#quad0069) | 한 번 놓인 `PreRef`나 `PostRef`를 다시 놓을 때 |

---

## `q.Ref<<T>>(default)`

값 하나를 담는 `Ref<T>`를 만듭니다.

```luau
Ref: <T>(default: T) -> Ref<T>
```

| 인자 | 설명 |
|---|---|
| `default` | 처음 담기는 값 |

새 `Ref<T>`를 돌려줍니다. 등록된 콜백은 없습니다.

타입 인자는 하나입니다. 숫자 키 자리에 놓을 `Ref<T>`는 채워지기 전까지 비어 있으므로 `q.Ref<<Frame?>>(nil)`처럼 `?`를 붙여 만듭니다.

**값이 바뀌는 때**

| 때 | 값 |
|---|---|
| 놓인 숫자 키 자리가 처리될 때. 앞 자리의 자식이 먼저 놓인 뒤입니다. | 그 인스턴스 |
| 놓인 숫자 키 자리가 다른 값으로 바뀔 때 | `nil` |
| 인스턴스가 `Destroy()`되거나 `q.dispose`될 때 | 바뀌지 않습니다 |

`Ref`는 [`Epoch`](/reference/core/11-predicates/#술어-표)이기도 합니다. `q.isRef`와 `q.isEpoch`가 둘 다 `true`입니다.

**하면 안 되는 것**

- 파괴된 인스턴스를 가리키는 `.Value`에 기대지 않습니다. 파괴될 때 할 일은 `Effect`의 뒤처리나 이벤트에서 합니다.
- `Source`에 담아 놓은 `Ref`의 인스턴스를 파괴한 뒤, 그 `Source`에 다른 `Ref`를 `:Set`하지 않습니다. `:Set`한 `Ref`가 에러 없이 채워지지 않으면, 그 자리의 인스턴스가 이미 파괴되지 않았는지 봅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0232`](/reference/errors/06-module-backend/#quad0232) | `Source`에 담아 놓은 자리에 `:Set`한 `Ref`가 이미 다른 자리에 놓여 있을 때. 그 `:Set` 줄에서 납니다. |

**예시**

```luau
const boxRef = q.Ref<<Frame?>>(nil)
const panel = q.Elem "Frame" {
	boxRef,
	q.Elem "TextLabel" { Text = "제목" },
}
print(boxRef.Value == panel)
--> true
```

**더 알고 싶다면** — [시작하기 07장](/getting-started/07-ref/), 바깥에서 `Ref`를 받는 컴포넌트는 [여러 화면에서 쓸 버튼 만들기](/how-to/01-component-conventions/)

---

## `q.PreRef<<T>>(default)`

그 인스턴스에 아무 일도 일어나기 전에 채워지는 `Ref<T>`를 만듭니다.

```luau
PreRef: <T>(default: T) -> PreRef<T>
```

채워지는 때 말고는 [`q.Ref`](#qreftdefault)와 같습니다.

**채워지는 때**

- 숫자 키 자리의 어디에 놓아도, 그 인스턴스의 자식과 프로퍼티가 처리되기 전에 채워집니다.
- 그래서 같은 원소의 이벤트 핸들러와 프로퍼티 계산은 이미 채워진 `.Value`를 봅니다.
- 여럿이면 숫자 키 순서대로 채워집니다.

**하면 안 되는 것**

- 다른 인스턴스에 다시 놓지 않습니다. 인스턴스마다 새로 만듭니다.
- 콜백 안에서 그 인스턴스를 `Destroy()`하지 않습니다. `PostRef`나 원소를 만드는 줄이 파괴된 인스턴스를 내놓으면, `PreRef` 콜백에서 파괴하고 있지 않은지 봅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0069`](/reference/errors/02-dispatch-bookkeeping/#quad0069) | 한 번 놓인 것을 다시 놓을 때 |
| [`Quad0068`](/reference/errors/02-dispatch-bookkeeping/#quad0068) | 문자 키의 값으로 적을 때 |
| [`Quad0136`](/reference/errors/04-ref-observer-effect/#quad0136) | `Source`나 `Store`에 담아 숫자 키 자리에 놓을 때 |

**예시**

```luau
const cardPre = q.PreRef<<Frame?>>(nil)
cardPre:Callback(function(inst)
	if inst then
		print("자식", #inst:GetChildren(), "개")
	end
end)

const card = q.Elem "Frame" {
	q.Elem "TextLabel" { Text = "A" },
	cardPre,
}
--> 자식 0 개
```

**더 알고 싶다면** — [시작하기 09장](/getting-started/09-lifecycle-hooks/)

---

## `q.PostRef<<T>>(default)`

그 인스턴스의 자식과 프로퍼티가 전부 처리된 뒤에 채워지는 `Ref<T>`를 만듭니다.

```luau
PostRef: <T>(default: T) -> PostRef<T>
```

채워지는 때 말고는 [`q.Ref`](#qreftdefault)와 같습니다.

**채워지는 때**

- 숫자 키 자리의 어디에 놓아도, 그 인스턴스의 숫자 키와 문자 키가 전부 처리된 뒤에 채워집니다. 자기 아래 자식은 다 붙어 있습니다.
- 여럿이면 숫자 키 순서대로 채워집니다.
- 그때 부모에 붙어 있는지는 정해져 있지 않습니다. `Parent`는 `nil`일 수도, 이미 정해져 있을 수도 있습니다.

**하면 안 되는 것**

- 채워진 뒤 `Parent`가 바뀌기를 기다리지 않습니다. 끝내 바뀌지 않을 수 있습니다.
- 다른 인스턴스에 다시 놓지 않습니다. 인스턴스마다 새로 만듭니다.

**에러**

[`q.PreRef`](#qprereftdefault)와 같습니다.

**예시**

```luau
const cardPost = q.PostRef<<Frame?>>(nil)
cardPost:Callback(function(inst)
	if inst then
		print("자식", #inst:GetChildren(), "개")
	end
end)

const card = q.Elem "Frame" {
	cardPost,
	q.Elem "TextLabel" { Text = "A" },
	q.Elem "TextLabel" { Text = "B" },
}
--> 자식 2 개
```

**더 알고 싶다면** — [시작하기 09장](/getting-started/09-lifecycle-hooks/)

---

## `ref.Value`

지금 담긴 값입니다.

```luau
read Value: T
```

콜백 안에서 읽어도 이미 새 값입니다. 숫자 키 자리에 놓은 것은 채워지기 전까지 `nil`입니다. 차 있는 것이 확실한 자리에서는 [`:Unwrap()`](#refunwrap)이 `nil`을 벗겨 줍니다.

**하면 안 되는 것**

- 직접 대입하지 않습니다. 콜백이 불리지 않습니다. [`:Set`](#refsetvalue)을 씁니다.

---

## `ref.Revision`

`:Set`을 부를 때마다 바뀌는 수입니다.

```luau
read Revision: number
```

앞서 읽은 것과 같은지 다른지만 비교합니다. 크기나 늘어나는 방향에 기대지 않습니다. 32비트 범위를 돌아 처음으로 돌아갑니다.

---

## `ref.Callbacks`

`:Callback`으로 등록한 콜백의 집합입니다. 디버깅할 때 읽는 자리입니다.

```luau
read Callbacks: { [RefCallback<T> | thread]: true }
```

키가 콜백 자신이라, 같은 콜백을 두 번 등록해도 하나입니다. [`:Wait`](#refwaitthread)로 기다리는 코루틴도 여기 들어 있습니다.

테이블의 모양은 예고 없이 바뀔 수 있습니다. 코드가 이 필드에 기대지 않습니다.

---

## `ref.WeakCallbacks`

`:WeakCallback`으로 등록한 콜백의 집합입니다. 디버깅할 때 읽는 자리입니다.

```luau
read WeakCallbacks: { [RefCallback<T>]: true }
```

여기에만 등록된 콜백은 다른 곳에서 붙들지 않으면 가비지 컬렉션으로 사라집니다. 불리는 방식은 `Callbacks`와 같습니다.

테이블의 모양은 예고 없이 바뀔 수 있습니다. 코드가 이 필드에 기대지 않습니다.

---

## `ref:Set(value)`

값을 바꾸고 등록된 콜백을 부릅니다.

```luau
Set: <Self>(self: Self, value: T) -> Self
```

| 인자 | 설명 |
|---|---|
| `value` | 새 값 |

자기 자신을 돌려줍니다.

**콜백이 불리는 때**

- `.Value`와 `.Revision`이 먼저 바뀐 뒤 불립니다.
- 콜백끼리의 순서는 정해져 있지 않습니다. 등록한 순서도 아닙니다.
- 부르는 도중에 등록하거나 해제해도 이번 호출은 흔들리지 않습니다. 도중에 해제된 콜백은 건너뜁니다.
- 콜백 안에서 같은 콜백을 `:Uncallback`한 뒤 다시 `:Callback`하면, 그 콜백은 같은 값을 두 번 받습니다.
- 콜백이 다시 `:Set`을 부르면, 앞의 `:Set`은 남은 콜백을 부르지 않고 끝납니다. 남은 콜백은 더 새 값으로 이미 불렸습니다.
- [`:Wait`](#refwaitthread)로 기다리던 코루틴은 이 `:Set` 안에서 깨어납니다. 그 사이 끝났거나 닫힌 코루틴은 건너뜁니다.

`q.None`을 넣으면 `q.None`이 그대로 담깁니다. 숫자 키 자리에 놓인 `Ref`에 직접 `:Set`하면 값만 바뀌고, 그 자리에 놓인 상태는 그대로입니다.

**하면 안 되는 것**

- 콜백 안에서 yield하지 않습니다. 기다려야 하는 일은 따로 띄운 코루틴에서 합니다.
- `:Wait(thread)`로 등록한 코루틴 안에서, 또는 그 코루틴이 띄운 코루틴 안에서 이 `Ref`를 `:Set`하지 않습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0130`](/reference/errors/04-ref-observer-effect/#quad0130) | `:Wait(thread)`로 등록한 코루틴이 지금 `:Set`을 부르는 코루틴이거나, 그것을 resume한 바깥 코루틴일 때 |

**예시**

```luau
const ref = q.Ref(0)
ref:Callback(function(v)
	print("값", v)
end)
--> 값 0
ref:Set(1):Set(2)
--> 값 1
--> 값 2
```

---

## `ref:Callback(fn)`

값이 바뀔 때마다 부를 함수를 등록합니다.

```luau
Callback: <Self>(self: Self, fn: RefCallback<T>) -> Self
```

| 인자 | 설명 |
|---|---|
| `fn` | `(value: T, ref: Ref<T>) -> ()`. 새 값과 그 `Ref<T>`를 받습니다. |

자기 자신을 돌려줍니다.

**`fn`이 불리는 때**

- 등록하는 그 자리에서 지금 값으로 한 번. 비어 있으면 `nil`로 불리므로, 필요하면 `fn`에서 `nil`을 거릅니다.
- 그 뒤로 `:Set`이 불릴 때마다.

`fn`은 [`:Uncallback`](#refuncallbackfn)으로 뗄 때까지 붙들려 있습니다. 같은 `fn`을 여러 번 등록해도 한 번 등록한 것과 같습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0132`](/reference/errors/04-ref-observer-effect/#quad0132) | `fn`이 함수가 아닐 때 |

---

## `ref:WeakCallback(fn)`

값이 바뀔 때마다 부를 함수를 등록하되, 그 함수를 붙들어 두지 않습니다.

```luau
WeakCallback: <Self>(self: Self, fn: RefCallback<T>) -> Self
```

다른 곳에서 `fn`을 붙들지 않으면 가비지 컬렉션으로 등록이 사라집니다. `fn`을 쥔 쪽의 수명에 등록을 맞출 때 씁니다.

나머지는 [`:Callback`](#refcallbackfn)과 같습니다. 등록하는 자리에서 한 번 불리는 것도 같습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0132`](/reference/errors/04-ref-observer-effect/#quad0132) | `fn`이 함수가 아닐 때 |

---

## `ref:Uncallback(fn)`

등록한 함수를 뗍니다.

```luau
Uncallback: <Self>(self: Self, fn: RefCallback<T>) -> Self
```

자기 자신을 돌려줍니다. `:Callback`과 `:WeakCallback`으로 등록한 것을 모두 뗍니다. 여러 번 등록했어도 한 번 부르면 됩니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0132`](/reference/errors/04-ref-observer-effect/#quad0132) | `fn`이 함수가 아닐 때 |

---

## `ref:Wait(thread?)`

다음 `:Set`까지 기다립니다.

```luau
Wait: <Self>(self: Self, thread: thread?) -> Self
```

| 인자 | 설명 |
|---|---|
| `thread` | 주면 그 코루틴을 등록만 하고 바로 돌아옵니다. 생략하면 지금 코루틴이 여기서 멈춥니다. |

자기 자신을 돌려주므로, `ref:Wait().Value`로 새 값을 읽습니다.

**깨어나는 때**

- 다음 `:Set`이 불릴 때 한 번. 이미 값이 차 있어도 다음 `:Set`을 기다립니다. 찬 값을 바로 받으려면 [`:UnwrapWait()`](#refunwrapwait)를 씁니다.
- 숫자 키 자리가 비워지면 `nil`로도 깨어납니다. 이때 `ref:Wait():Unwrap()`은 에러를 내므로, `ref:Wait().Value`를 `nil` 검사합니다.
- 깨어난 코루틴은 그 `:Set` 안에서 곧바로 돕니다. 여기서 에러가 나면 `:Set`을 부른 쪽에서 납니다. quad가 채운 것이면 원소를 만들거나 자리를 비우는 줄입니다. `task.spawn`으로 띄웠어도 같습니다.
- `:Set`이 끝내 오지 않으면 그 `Ref`가 사는 동안 기다림이 남습니다. 취소하는 방법은 없습니다. 인스턴스가 파괴되어도 `:Set`은 오지 않습니다.

**하면 안 되는 것**

- 한 코루틴을 여러 `Ref`에 걸어 먼저 오는 쪽을 기다리지 않습니다. 시간 제한도 마찬가지입니다. 코루틴을 조율하는 도구를 씁니다.
- 다른 `Ref`의 `:Wait()`에 멈춰 있는 코루틴을 `:Wait(thread)`로 등록하지 않습니다. `ref:Wait().Value`가 새 값이 아닌 옛 값을 돌려주면, 그 코루틴을 다른 `Ref`에도 등록하지 않았는지 봅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0134`](/reference/errors/04-ref-observer-effect/#quad0134) | 인자 없이 yield할 수 없는 곳에서 부를 때. `task.spawn` 안에서 부르거나 `thread`를 넘깁니다. |
| [`Quad0133`](/reference/errors/04-ref-observer-effect/#quad0133) | `thread`가 코루틴이 아닐 때 |

**예시**

```luau
const ref = q.Ref<<string?>>(nil)
task.spawn(function()
	const value = ref:Wait().Value
	print("도착", value)
end)
ref:Set("hello")
--> 도착 hello
```

---

## `ref:Unwrap()`

담긴 값을 돌려줍니다. 비어 있으면 에러를 냅니다.

```luau
Unwrap: (self: any) -> StripNil<T> -- StripNil은 T에서 nil만 벗기는 타입 함수
```

담긴 값을 돌려주고, 타입에서는 `nil`만 빠집니다(`Frame?`이 `Frame`으로). `Ref`, `PreRef`, `PostRef`가 모두 같습니다.

차 있는 것이 확실한 자리에서 `if ref.Value then` 없이 쓰려고 있습니다. 숫자 키 자리에 놓인 `PreRef`를 이벤트 핸들러에서 읽는 것이 그런 자리입니다. 확실하지 않으면 `.Value`를 검사합니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0135`](/reference/errors/04-ref-observer-effect/#quad0135) | 비어 있을 때. `:Unwrap()`을 부른 줄에서 납니다. |

**예시**

```luau
const btnRef = q.PreRef<<TextButton?>>(nil)
const button = q.Elem "TextButton" {
	btnRef,
	Text = "보내기",
	Activated = function()
		btnRef:Unwrap().BackgroundTransparency = 0.5
	end,
}
```

**더 알고 싶다면** — [디버깅과 문제 해결](/how-to/10-debugging-and-troubleshooting/)

---

## `ref:UnwrapWait()`

`nil`이 아닌 값이 담길 때까지 기다려 그 값을 돌려줍니다.

```luau
UnwrapWait: (self: any) -> StripNil<T>
```

`nil`이 아닌 담긴 값을 돌려줍니다. 타입은 [`:Unwrap()`](#refunwrap)과 같습니다. `Ref`, `PreRef`, `PostRef`가 모두 같습니다.

**돌아오는 때**

- 지금 차 있으면 바로 돌아옵니다. 멈추지 않으므로 코루틴 밖에서 불러도 됩니다.
- 비어 있으면 `nil`이 아닌 값이 `:Set`될 때까지 기다립니다. `nil`이 `:Set`되면 계속 기다립니다.

[`:Wait()`](#refwaitthread)는 지금 값을 보지 않고 늘 다음 `:Set`을 기다리며, `nil`에도 깨어납니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0134`](/reference/errors/04-ref-observer-effect/#quad0134) | 비어 있는데 yield할 수 없는 곳에서 부를 때. `:UnwrapWait()`를 부른 줄에서 납니다. |

**예시**

```luau
const btnRef = q.Ref<<TextButton?>>(nil)
task.spawn(function()
	const button = btnRef:UnwrapWait()
	print("받음", button.ClassName)
end)

const button = q.Elem "TextButton" { btnRef }
--> 받음 TextButton
```
