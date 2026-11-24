---
title: Ref
description: 값 상자 프리미티브 — Ref/PreRef/PostRef, 콜백 등록, :Wait, :Unwrap
---

`Ref<T>`는 **값 상자**입니다. 값 하나와 리비전 하나를 들고, 값이 바뀔 때 등록된 콜백을 부릅니다. `State`가 아닙니다 — 전파도, `:Get`도, `:Compute`도 없습니다. quad가 `Ref`에 주는 유일한 추가 의미는 "직전과 구별되는 표식을 나른다"(= `Epoch`)입니다.

`Ref`가 실제로 빛나는 자리는 **컴포넌트가 만든 실물 인스턴스를 밖으로 꺼내오는 통로**입니다. props의 숫자 키 자리에 `Ref`를 놓으면 quad가 그 자리에 만들어진 인스턴스를 `:Set` 해줍니다. 언제 채워지느냐가 셋을 가릅니다 — [`q.PreRef`](#qprereftdefault)는 숫자 키 위치와 무관하게 **가장 먼저**, [`q.Ref`](#qreftdefault)는 **자기 숫자 키 자리가 처리될 때**(형제 자식들과 같은 순서 위에서), [`q.PostRef`](#qpostreftdefault)는 숫자 키와 문자 키가 **전부 끝난 뒤** 채워집니다.

이 페이지의 심볼: [`q.Ref`](#qreftdefault) · [`q.PreRef`](#qprereftdefault) · [`q.PostRef`](#qpostreftdefault) · [`ref.Value`](#refvalue) · [`ref.Revision`](#refrevision) · [`ref.Callbacks`](#refcallbacks) · [`ref.WeakCallbacks`](#refweakcallbacks) · [`ref:Set`](#refsetvalue) · [`ref:Callback`](#refcallbackfn) · [`ref:WeakCallback`](#refweakcallbackfn) · [`ref:Uncallback`](#refuncallbackfn) · [`ref:Wait`](#refwaitthread) · [`ref:Unwrap`](#refunwrap) · [`ref:UnwrapWait`](#refunwrapwait)

이 페이지의 모든 예제는 아래 프롤로그를 전제합니다.

```luau
-- 01장의 설정 모듈: quad_base에 quad_roblox를 설치하고 타입을 다시 내보낸다(시작하기 01 참고)
local q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

## 공통 타입

```luau skip
type RefCallback<T> = (value: T, ref: Ref<T>) -> ()

type Ref<T> = {
    read __quadRefIn: (T) -> (), -- 타입 전용 반공변 팬텀(children 자리의 클래스 검사, RefInMarker)
    read __quadRefOut: () -> T, -- 타입 전용 공변 팬텀(RefOutMarker)
    read Value: T,
    read Revision: number,
    read Callbacks: { [RefCallback<T> | thread]: true },
    read WeakCallbacks: { [RefCallback<T>]: true },
    read Set: <Self>(self: Self, value: T) -> Self,
    read Callback: <Self>(self: Self, fn: RefCallback<T>) -> Self,
    read WeakCallback: <Self>(self: Self, fn: RefCallback<T>) -> Self,
    read Uncallback: <Self>(self: Self, fn: RefCallback<T>) -> Self,
    read Wait: <Self>(self: Self, thread: thread?) -> Self,
    read Unwrap: (self: any) -> StripNil<T>,
}

type PreRef<T> = Ref<T> & { read __quadPreRef: true }
type PostRef<T> = Ref<T> & { read __quadPostRef: true }
```

**`Ref<T>`는 `T`에 불변입니다** — 읽고(`.Value`) 쓰는(`:Set`) 값이라, `Ref<Frame>`은 `Ref<Instance>` 자리에 들어가지 않습니다(TypeScript React의 `RefObject<T>`와 같습니다). 넓은 쪽 타입으로 넘기면 받는 쪽이 `:Set`으로 다른 클래스를 넣어 원래 주인의 기대를 깰 수 있기 때문입니다. 받는 자리의 타입을 그 `Ref`와 같게 적으세요.

콜백의 두 번째 인자는 `Ref` 자신입니다(= 그 `Epoch`). 평범한 사용자 콜백은 그냥 무시하면 됩니다.

변경 메소드는 전부 `self`를 돌려주므로 체이닝됩니다. 반환 타입이 `<Self>` 제네릭이라 `q.PreRef(x):Callback(fn)`도 여전히 `PreRef`입니다.

## Ref를 받는 자리 — 마커와 뷰

```luau skip
type RefOutMarker<T> = { read __quadRefOut: () -> T } -- 읽기만 하는 자리: T에 공변
type RefInMarker<T> = { read __quadRefIn: (T) -> () }  -- 넣어 주기만 하는 자리: T에 반공변
type RefMarker<T> = RefOutMarker<T> & RefInMarker<T>  -- 읽고 쓰는 자리: T에 불변

type RefOut<T> = { -- 읽기 뷰
    read Value: T,
    read Revision: number,
    read Callback: (self: any, fn: (value: T, ref: any) -> ()) -> any,
    read WeakCallback: (self: any, fn: (value: T, ref: any) -> ()) -> any,
    read Uncallback: (self: any, fn: (value: T, ref: any) -> ()) -> any,
    read Wait: (self: any, thread: thread?) -> any,
    read Unwrap: (self: any) -> StripNil<T>,
    -- (팬텀 __quadRefOut)
}
type RefIn<T> = { -- 쓰기 뷰
    read Set: (self: any, value: T) -> any,
    -- (팬텀 __quadRefIn)
}
```

컴포넌트나 함수가 Ref를 **입력으로 받을 때**는 전체형 `Ref<T>` 대신 그 자리에서 하는 일에 맞는 마커를 씁니다. State props를 `StateMarker<T>`로 받는 것과 같은 규칙입니다([컴포넌트 작성 관례](/how-to/01-component-conventions/)). 마커는 팬텀 필드만 있어 props 타입이 가볍고, 변성이 자리의 쓰임과 맞습니다.

- **`RefInMarker<T>`** — 받은 Ref를 자식 배열에 넘기기만 하는 자리(`q.Elem "Frame" { props.Ref }` — quad가 Frame을 넣어 줍니다). 넣어 주기만 하므로 더 넓은 상자도 맞습니다: `RefInMarker<Frame?>` 자리에 `Ref<GuiObject?>`가 들어가고, 형제 클래스(`Ref<TextLabel?>`)는 거부됩니다. 자식 배열 자리 자체가 이 규칙입니다.
- **`RefOutMarker<T>`** — Ref를 읽기만 하는 자리(값을 보고 콜백을 거는 사용자 정의 처리). 더 좁은 상자가 맞습니다: `RefOutMarker<GuiObject?>` 자리에 `Ref<Frame?>`가 들어갑니다.
- **`RefMarker<T>`** — 읽고 쓰는 자리(예: Context로 실어 나른 Ref를 받는 쪽이 `:Set`도 하는 경우). 같은 `T`의 Ref만 맞습니다.

전체형 `Ref<T>`(그리고 `PreRef`·`PostRef`)는 세 마커를 모두 만족합니다. 옵셔널 자리(`Ref<Frame?>?`)에 전체형을 적으면 Luau가 타입 인자를 검사하지 않아 형제 클래스의 Ref도 조용히 통과하므로, 입력 자리에는 마커를 쓰세요.

본문에서 메소드가 필요하면 `q.Marker`로 같은 값을 돌려받습니다. 전체 Ref를 쥐고 있다면 캐스트 없이 뷰 타입에 바로 대입해도 됩니다(`local o: QuadTypes.RefOut<GuiObject?> = frameRef` — QuadTypes = quad_types 패키지).

## `q.Marker.toRef(m)` · `q.Marker.toRefOut(m)` · `q.Marker.toRefIn(m)`

```luau
toRef: <T>(m: RefMarker<T>) -> Ref<T>,
toRefOut: <T>(m: RefOutMarker<T>) -> RefOut<T>,
toRefIn: <T>(m: RefInMarker<T>) -> RefIn<T>,
```

[`q.Marker`의 계약](/reference/core/03-state/#qmarkertostatem)을 따릅니다 — 같은 값을 돌려주고(새 Ref를 만들지 않음), Ref가 아니면 던지며, 평범한 값은 감싸지 않습니다. 뷰도 같은 상자라 `RefIn` 뷰로 `:Set`하면 `RefOut` 뷰의 콜백과 `.Value`에 보입니다.

| 파라미터 | 타입 | 설명 |
|---|---|---|
| `m` | `RefMarker<T>` / `RefOutMarker<T>` / `RefInMarker<T>` | `q.Ref`·`q.PreRef`·`q.PostRef`로 만든 값 |

- **반환**: `m` 자신 — 전체형 `Ref<T>`, 읽기 뷰 `RefOut<T>`, 쓰기 뷰 `RefIn<T>`.
- **에러**: `m`이 Ref가 아니면 [`Quad0292`](/reference/errors/01-core-reactive/#quad0292).
- **뷰의 메소드 반환은 `any`입니다** — 뷰가 자기 타입을 다시 적으면 변성이 깨져서입니다. 체이닝한 결과에 타입이 필요하면 다시 적으세요.

**예제**

```luau
-- QuadTypes = quad_types 패키지
type CardProps = {
    read Ref: QuadTypes.RefInMarker<Frame?>?, -- 바깥이 Frame을 받아 갈 Ref
    read Watch: QuadTypes.RefOutMarker<GuiObject?>?, -- 바깥이 이미 쥔 Ref를 읽기만
}

local function Card(props: CardProps)
    if props.Watch then
        q.Marker.toRefOut(props.Watch):Callback(function(inst)
            -- inst: GuiObject?
        end)
    end
    return q.Elem "Frame" {
        props.Ref or q.None, -- 넣어 주기만 하므로 변환 없이 넘깁니다
    }
end
```

**관련** — [`q.Marker.toState(m)`](/reference/core/03-state/#qmarkertostatem) · [`q.isRef(x)`](/reference/core/11-predicates/#술어-표)

## 숫자 키 자리에만 놓는다

`PreRef`/`PostRef`는 props의 **숫자 키 리터럴 항목**으로만 놓을 수 있습니다. 문자 키의 값으로 두거나 `Source`/`Store` 값에 담아 숫자 키 자리에 닿게 하면 전용 가드가 그 자리에서 던집니다(`PostRef`도 주어만 바뀐 같은 문구) — 단 그 문자 키가 **그 클래스의 반영 프로퍼티 이름**이면 프로퍼티 핸들러가 먼저 받아 가드에 닿지 않습니다(아래 목록). [`q.debug`](/reference/core/01-quad-module/#qdebug)를 켜면 그런 자리마다 경고 한 줄이 나옵니다(같은 요소·키는 한 번, 동작은 그대로).

- `Quad0068 PreRef: must be an array item, not the value of a {typeof(k)} key`
- `Quad0136 PreRef: must be a literal array item - it reached array index {k} through a State/Store value, which the pre-pass cannot see`

평범한 `Ref`는 전용 가드가 없습니다 — 문자 키에 두면 `Quad0076 Dispatch: no handler matched key … (value: table, brand: Epoch, Ref) - a quad value at a string key: it belongs in a numeric (array) slot`. 숫자 키 자리에 닿기만 하면 되므로 `Source`/`Store` 값에 담아 넣어도 그대로 채워지는 것은 `Ref`만이고, `PreRef`/`PostRef`는 State에 담아 숫자 키에 넣어도 `Quad0136`으로 거부됩니다(위 문단).

- Modifier 필드 — `Quad0057 Modifier: field "{k}" cannot hold a handler-layer value (Ref/Observer/Effect/Slot/Modifier/Spread/mapper descriptor)`
- 문자 키(반영 프로퍼티·이벤트가 **아닌** 이름 — `Parent`·오타 등) — `Quad0076`의 문자 키 꼬리 ` - a quad value at a string key: it belongs in a numeric (array) slot`
- 반영 프로퍼티 키 — 생성된 props 타입이 그 값 자리에서 `Ref`를 거부합니다. 타입 검사 없이 넘기면 가드가 아니라 **프로퍼티 핸들러**가 먼저 받아 `inst[k] = ref`로 대입합니다 — mock에서는 `Name = ref`가 번호 없는 `Name must be a string`(핸들러 줄 blame), `Size`/`Visible`은 에러 없이 `Ref` 테이블이 들어가고 `PostRef`는 소비도 발화도 되지 않습니다; 실엔진은 엔진 대입 에러로 추정(미실측). 이벤트 키(`Activated = ref`)는 `Quad0218 Event: handler … must be a function (got table)`. `q.debug`가 켜져 있으면 어느 쪽이든 그 앞에 `Ref: found at string key "Size" - must be an array item (…)` 경고 한 줄이 먼저 나옵니다.

하나의 `Ref`는 **한 자리에만** 놓을 수 있습니다. 생명주기 결합이 그 자리에서 던집니다 — 같은 인스턴스의 두 자리면 `Quad0232 bindLifetime: value is already bound to this Instance (the same handle at two positions?)`, 다른 인스턴스면 `Quad0232 bindLifetime: value is already bound to another Instance`(이 두 문구는 quad-base의 것이라 어느 백엔드에서나 같습니다).

`Source`에 담아 숫자 키 자리에 놓은 `Ref`의 콜백이 그 `Source`를 다시 `:Set`하는 것은 그 자리를 처리하는 도중 같은 자리로 다시 들어오는 재진입이라, 다른 값을 넣으면 정의되지 않은 동작입니다(어느 핸들러든 같은 자리를 처리하는 도중의 재진입은 정의하지 않습니다 — 예외는 엔진이 quad가 쓴 값을 되돌려 보내는 `q.Out`·`OnChange` 왕복 하나입니다, [05](/reference/core/05-observer-effect/)의 "Observer는 최종 소비자" 문단). 같은 값을 되쓰려면 [`:SetIfChanged`](/reference/core/02-source/#sourcesetifchangedv)를 쓰세요 — 값이 같으면 전파 자체가 없어 재진입이 생기지 않습니다.

`PreRef`/`PostRef`는 그 위에 **일회용**이기까지 합니다.

- `Quad0069 PreRef: already used - a PreRef is one-shot (used up once quad places it, fired or not); make a new one for each instance`

[`Fallback`/`Traceback`](/reference/sugar/05-fallback-traceback/) 경계 **밖**에서 만들어 안에 넘긴 `Ref`류도 이 두 제약을 그대로 받습니다. 던진 뒤의 상태는 계약이 아니고, 아래는 지금의 관측입니다 — 던지기 전에 처리된 자리에 놓였다면 이미 위 두 에러 중 하나로 그대로는 다시 쓸 수 없고(`Ref`/`PreRef`), `PostRef`는 pre-pass가 그 항목에 닿은 뒤 본문 루프나 앞선 `PostRef` 콜백이 던졌으면 **배열에서 던진 항목보다 뒤에 놓였어도** 발화 없이 소진됩니다(`q.Elem "Frame" { throwingRef, post }`의 `post` — 재사용은 `Quad0069`; 반대로 앞 자리 `PreRef` 콜백이 pre-pass 안에서 던지면 뒤 자리 `PostRef`는 소비되지 않아 다시 쓸 수 있습니다; 관측 — 계약 아님). `Ref`는 던진 고아 인스턴스(`ref.Value`)를 `q.dispose`하면 풀려 재사용할 수 있었고(관측 — 계약 아님), `PreRef`/`PostRef`는 일회용이라 재시도 때 새로 만들어야 합니다.

## `q.Ref<<T>>(default)`

**시그니처**

```luau
Ref: <T>(default: T) -> Ref<T>
```

**인자**

| 이름 | 타입 | 설명 |
|---|---|---|
| `default` | `T` | 초기 `.Value` |

**반환** — 새 `Ref<T>`. `.Revision`은 0, 콜백 테이블 둘은 비어 있습니다.

**동작**

- 타입 파라미터는 **하나**입니다. nil이 들어올 수 있는 자리는 호출자가 넓힙니다 — `q.Ref<<Frame?>>(nil)`처럼 씁니다. props 숫자 키 자리에 놓는 Ref는 인스턴스가 채워지기 전까지 비어 있으므로 사실상 항상 `T?` 형태입니다.
- 숫자 키 자리에 놓으면, **그 자리가 처리되는 시점**에 `:Set(inst)`가 불립니다. 디스패치는 숫자 키를 인덱스 순서로 돌기 때문에, 앞 자리의 자식이 먼저 놓인 뒤 이 `Ref`가 채워지고, 뒤 자리는 그다음입니다. **그 숫자 키 자리 자체가 다른 값으로 재구동되면**(재바인드/retract 경로) `:Set(nil)`로 되돌아갑니다.
- **인스턴스가 `Destroy()`되는 것과는 무관합니다.** `Ref`는 대상 인스턴스의 `Destroy`를 감지하지도, 반응하지도 않습니다 — 이미 파괴된 인스턴스를 계속 가리킨 채로 남는 것도 정상적으로 가능하고, 그 이후 `.Value`를 읽고 쓰는 것은 UB입니다. 파괴 시점 정리가 필요하면 `Effect`나 이벤트 쪽에서 하세요.
- 인스턴스를 `q.dispose`해도 같습니다 — 묶임만 풀고 `.Value`는 그대로 둡니다.
- `Ref`를 **State에 담아** 숫자 키 자리에 넣었을 때(`st = q.Source(ref)`), 그 인스턴스를 `Destroy`한 뒤의 `st:Set(b)`는 파괴된 인스턴스 위의 동작이라 정해져 있지 않습니다 — 관측(계약 아님)으로는 아무것도 하지 않아, 에러 없이 `b`는 채워지지 않고 옛 `Ref`는 파괴된 인스턴스를 쥔 채 남았습니다. 인스턴스가 살아 있을 때 `st:Set(b)`의 `b`가 이미 다른 자리에 묶여 있으면 `Quad0232`이 그 `Set` 줄에서 납니다. 그 뒤의 상태도 관측일 뿐입니다 — 옛 `Ref`는 이미 `:Set(nil)`로 풀린 뒤였고 자리는 그 뒤 다시 쓸 수 있었습니다.
- `Ref`는 `Epoch`이기도 합니다(다중 태깅) — `q.isRef`와 `q.isEpoch`가 둘 다 참입니다.

**예제**

```luau
local boxRef = q.Ref<<Frame?>>(nil)
local panel = q.Elem "Frame" {
    boxRef,                       -- 숫자 키: 만들어진 Frame이 여기 담긴다
    q.Elem "TextLabel" { Text = "제목" },
}
```

**관련** — [컴포넌트 경계 규약](/how-to/01-component-conventions/)

## `q.PreRef<<T>>(default)`

**시그니처**

```luau
PreRef: <T>(default: T) -> PreRef<T>
```

**동작** — 런타임은 `Ref`와 완전히 같고, 브랜드와 마커 필드만 다릅니다. 차이는 **발화 시점**입니다.

`PreRef`는 그 인스턴스에 **아무 일도 일어나기 전에** 채워집니다. 디스패치의 pre-pass가 숫자 키 자리를 한 번 훑으면서 위치와 무관하게 전부 먼저 발화시킵니다(`PreRef`끼리의 상대 순서는 숫자 키 순서(1부터)). 그래서 같은 props 안의 이벤트 핸들러나 프로퍼티 계산이 이미 채워진 `.Value`를 볼 수 있습니다.

일회용입니다 — 한 번 발화한 `PreRef`를 다른 인스턴스에 다시 놓으면 에러입니다. 인스턴스마다 새로 만드세요.

`PreRef` 콜백 안에서 그 인스턴스를 `Destroy`하는 것은 정의되지 않은 동작입니다 — drive는 멈추지 않고 끝까지 돌아, 같은 인스턴스의 `PostRef`가 파괴된 인스턴스로 발화하고 요소 생성자도 파괴된 인스턴스를 돌려줍니다(관측 — 계약 아님).

**예제**

```luau
local inputRef = q.PreRef<<TextBox?>>(nil)
local form = q.Elem "Frame" {
    q.Elem "TextBox" { inputRef },
    q.Elem "TextButton" {
        Text = "지우기",
        Activated = function()
            inputRef:Unwrap().Text = "" -- pre-pass가 이미 채웠다
        end,
    },
}
```

**관련** — [컴포넌트 경계 규약](/how-to/01-component-conventions/)

## `q.PostRef<<T>>(default)`

**시그니처**

```luau
PostRef: <T>(default: T) -> PostRef<T>
```

**동작** — `PreRef`의 거울입니다. 이 인스턴스의 **숫자 키(자식·서브트리)와 문자 키(프로퍼티·이벤트)가 전부 끝난 뒤** 채워집니다. 여러 개면 숫자 키 순서(1부터)로 발화합니다.

"자식이 전부 붙었다"까지가 계약입니다 — **부모에 붙었는지는 계약이 아닙니다**(어느 쪽으로도 보장하지 않습니다). 발화 기준은 이 인스턴스의 drive(숫자 키·문자 키 처리)가 끝난 시점이지 부모에 마운트되는 시점이 아니므로, 발화 순간 `Parent`는 `nil`일 수도 이미 채워져 있을 수도 있고(리터럴 중첩이냐 `Claim`처럼 이미 트리에 있던 인스턴스냐에 따라), **그 뒤로 바뀌지 않을 수도 있습니다** — 이후의 `Parent` 변경을 기다리는 코드는 영영 안 돌 수 있습니다. 완성된 **자기 아래** 서브트리를 재는 코드(레이아웃 측정 등)가 이 자리입니다.

`PreRef`와 마찬가지로 일회용이고, 숫자 키 리터럴 전용입니다.

**예제**

```luau
local doneRef = q.PostRef<<Frame?>>(nil)
local card = q.Elem "Frame" {
    doneRef,
    q.Elem "TextLabel" { Text = "A" },
    q.Elem "TextLabel" { Text = "B" },
}
doneRef:Callback(function(inst)
    if inst then
        -- 자식 둘이 이미 다 붙어 있다
    end
end)
```

## `ref.Value`

**시그니처**

```luau
read Value: T
```

**동작** — 지금 담긴 값. 직접 읽습니다. `:Set`이 가장 먼저 갱신하는 것이 이 필드이므로, 콜백 안에서 `ref.Value`를 읽으면 이미 새 값입니다.

직접 대입해도 막지는 않지만 리비전도 콜백도 돌지 않습니다 — 쓸 때는 항상 [`:Set`](#refsetvalue)을 쓰세요.

props 숫자 키 자리에 놓은 Ref는 채워지기 전까지 `nil`이라 타입이 사실상 `Ref<T?>`입니다. 런타임 보장이 있는 자리라면 [`:Unwrap()`](#refunwrap)이 그 `nil`을 벗겨줍니다.

## `ref.Revision`

**시그니처**

```luau
read Revision: number
```

**동작** — `:Set` 때마다 바뀌는 표식입니다. `Ref`를 `Epoch`으로 만드는 필드입니다.

계약은 **같다/다르다뿐입니다.** 크기 비교나 증가 방향에 의존하지 마세요 — 32비트 범위를 순환합니다.

## `ref.Callbacks`

**시그니처**

```luau
read Callbacks: { [RefCallback<T> | thread]: true }
```

**동작** — 강하게 붙들린 콜백들의 **집합**(배열이 아닙니다). 키가 콜백 함수 자신이라 중복 등록은 자동으로 하나로 합쳐집니다 — "몇 번 등록했나"라는 질문이 존재하지 않습니다.

[`:Wait()`](#refwaitthread)의 대기 코루틴도 여기 `thread` 키로 들어갔다가 `:Set`이 소진합니다.

이 필드와 [`ref.WeakCallbacks`](#refweakcallbacks)는 진단용으로 읽는 자리입니다 — 테이블의 모양(키 구성, weak 여부)은 예고 없이 바뀔 수 있으니 코드가 기대지 마세요.

## `ref.WeakCallbacks`

**시그니처**

```luau
read WeakCallbacks: { [RefCallback<T>]: true }
```

**동작** — 같은 집합이되 **weak 키** 테이블입니다. 여기에만 등록된 콜백은 다른 곳에서 붙들지 않으면 GC 대상이 됩니다.

약한 등록이 프리미티브이고, `:Callback`은 그 위에 "GC로부터 지켜주기"만 더한 것입니다. `:Set`은 두 테이블을 합쳐 순회하므로 발화 동작은 둘이 같습니다.

## `ref:Set(value)`

**시그니처**

```luau
Set: <Self>(self: Self, value: T) -> Self
```

**인자**

| 이름 | 타입 | 설명 |
|---|---|---|
| `value` | `T` | 새 값 |

**반환** — `self`.

**동작** — 순서가 계약입니다.

1. `.Value`를 먼저 확정합니다.
2. `.Revision`을 바꿉니다.
3. `Callbacks`와 `WeakCallbacks`를 **스냅샷으로 합쳐** 순회합니다. 순회 중 등록/해제를 해도 이번 순회는 흔들리지 않고, 순회 중 해제된 콜백은 건너뜁니다.

순회 도중 콜백 안에서 **같은 콜백을 `:Uncallback` 뒤 다시 `:Callback`하면** 그 콜백은 같은 값을 두 번 받습니다 — 재등록 즉시 호출 한 번, 이미 떠 둔 스냅샷 순회에서 한 번입니다.

콜백이 순회 도중 다시 `:Set`을 부르면(재진입), 안쪽 순회가 이미 모두에게 더 새 값을 전달했으므로 **바깥 순회는 남은 콜백을 건너뛰고 멈춥니다** — 콜백이 낡은 값을 받는 일은 없습니다.

`thread` 키(= `:Wait` 대기자)는 소진되고 `Ref` 자신을 인자로 resume됩니다. `:Wait(thread)`로 등록한 코루틴이 지금 `:Set`을 부르는 코루틴 자신이거나 지금 코루틴을 resume한 바깥 코루틴이면(실행 중인 코루틴은 resume할 수 없으므로) 그 자리에서 던집니다 — 인자 없는 `:Wait()`로 멈춰 있는 코루틴은 `:Set`을 부를 수 없으니 이 경우가 아닙니다. 등록한 코루틴이 그 사이 끝났거나 `coroutine.close`로 닫혔으면 그 등록은 소진만 되고 건너뛰며, 나머지 콜백은 그대로 부릅니다. 한 코루틴을 여러 Ref에 걸어 "먼저 오는 쪽"을 기다리는 식의 조율은 quad가 정의하지 않습니다 — 그건 코루틴 조율 도구의 몫입니다([`ref:Wait`](#refwaitthread)).

- `Quad0130 Ref: cannot :Set from the coroutine that is waiting on this Ref, nor from one it resumed (Wait(thread) registered a {status} coroutine)`

관측(계약 아님): 이 에러가 난 시점에 그 대기자는 이미 소진돼 등록이 풀렸고, `.Value`·`.Revision`은 새 값으로 바뀌어 있으며, 순회에서 그 뒤에 올 콜백은 불리지 않습니다.

`q.None`은 해석하지 않습니다 — `:Set(q.None)`은 `q.None`을 그대로 저장하므로 `.Value`와 `:Unwrap()`이 `q.None`을 돌려줍니다. 숫자 키 자리에 묶인 `Ref`에 직접 `:Set(x)`하면 값만 바뀌고 인스턴스와의 묶임은 그대로 남습니다.

콜백끼리의 발화 순서는 **정해져 있지 않습니다**(등록 순서도 아닙니다). 콜백 안에서 yield하는 것은 정의되지 않은 동작입니다 — 기다릴 일은 따로 띄운 코루틴으로 떼어 내세요.

**예제**

```luau
local ref = q.Ref(0)
ref:Callback(function(v) print("값", v) end) -- 등록 즉시 0으로 한 번 불린다
ref:Set(1):Set(2)                            -- 체이닝
```

## `ref:Callback(fn)`

**시그니처**

```luau
Callback: <Self>(self: Self, fn: RefCallback<T>) -> Self
```

**인자**

| 이름 | 타입 | 설명 |
|---|---|---|
| `fn` | `(value: T, ref: Ref<T>) -> ()` | 값이 바뀔 때 부를 함수 |

**반환** — `self`.

**동작**

- **등록하는 그 자리에서 한 번 즉시 호출됩니다** — 지금 담긴 값으로. 아직 비어 있으면 `nil`로 불립니다(nil 가드는 호출자 몫입니다).
- 콜백을 강하게 붙듭니다(`Callbacks`). 중복 등록은 집합 의미로 한 번입니다.
- 인자 검증: `Quad0132 Ref:Callback: callback must be a function (got {typeof(fn)})`.

## `ref:WeakCallback(fn)`

**시그니처**

```luau
WeakCallback: <Self>(self: Self, fn: RefCallback<T>) -> Self
```

**동작** — `:Callback`과 모든 동작이 같고, **GC 보호만 없습니다**(`WeakCallbacks`에 weak 키로 들어갑니다). 등록 즉시 한 번 호출되는 것도 같습니다.

콜백을 다른 곳에서 붙들고 있고 그 수명에 Ref 구독을 맞추고 싶을 때 씁니다. 인자 검증: `Quad0132 Ref:WeakCallback: callback must be a function (got {typeof(fn)})`.

## `ref:Uncallback(fn)`

**시그니처**

```luau
Uncallback: <Self>(self: Self, fn: RefCallback<T>) -> Self
```

**동작** — 등록을 해제합니다. **두 테이블 모두에서** 지웁니다 — 약하게 등록한 콜백도 이걸로만 뗄 수 있습니다.

등록이 집합이라 "몇 번 뗄지"를 셀 필요가 없습니다. 인자 검증: `Quad0132 Ref:Uncallback: callback must be a function (got {typeof(fn)})`.

## `ref:Wait(thread?)`

**시그니처**

```luau
Wait: <Self>(self: Self, thread: thread?) -> Self
```

**인자**

| 이름 | 타입 | 설명 |
|---|---|---|
| `thread` | `thread?` | 주면 **등록만** 하고 즉시 반환합니다. 생략하면 지금 코루틴을 등록하고 여기서 yield합니다 |

**반환** — `self`. 그래서 `ref:Wait().Value`가 갓 도착한 값을 읽는 관용구입니다.

**동작**

- **`:Wait(thread)`는 그 Ref가 다음에 `:Set`될 때 등록된 코루틴을 한 번 resume합니다** — 정의는 이것뿐입니다(인자 없는 `:Wait()`는 지금 코루틴을 등록하고 yield하는 같은 일). 한 코루틴을 여러 Ref에 거는 조율(먼저 오는 쪽 기다리기, 시간 제한 등)은 quad가 정의하지 않습니다 — 코루틴 조율 도구의 몫입니다. 등록한 코루틴이 `:Set` 전에 끝났거나 닫혔으면 그 등록은 건너뜁니다([`ref:Set`](#refsetvalue)).
- **항상 다음 `:Set`을 기다립니다.** 이미 값이 차 있어도 기다립니다 — `Ref<T?>`에서는 `nil`도 정당한 값이라 "차 있는가"를 여기서 판정할 수 없기 때문입니다. 값이 찰 때까지 기다리려면 [`ref:UnwrapWait()`](#refunwrapwait)(또는 `while not ref.Value do ref:Wait() end`) 관용구를 쓰세요.
- 인자 없이 부르려면 yield 가능한 코루틴 안이어야 합니다.
  - `Quad0134 Ref: Wait() must be called from a yieldable coroutine (pass a thread to register a waiter without yielding)`
- 명시적 `thread`를 주면 등록만 합니다 — 코루틴은 자기 자신만 멈출 수 있지 남의 코루틴을 대신 멈출 수 없기 때문입니다.
  - `Quad0133 Ref: Wait(thread) argument must be a thread (got {typeof(thread)})`
- 대기자는 `Callbacks`에 `thread` 키로 들어가고, `:Set`이 그 키를 소진하며 resume합니다. 중복 등록은 집합이라 무해합니다.

**예제**

```luau
local ref = q.Ref<<string?>>(nil)
task.spawn(function()
    local value = ref:Wait().Value -- 다음 :Set 까지 여기서 멈춘다
    print("도착", value)
end)
ref:Set("hello")
```

:::caution
- 대기자는 그 Ref를 채우는 **`:Set` 안에서** 곧바로 깨어나 그 자리에서 돕니다 — 요소 생성자가 자리를 채우는 마운트 파동, 자리를 비우는 철거 파동 안입니다. 대기자 본문이 던지면 그 에러는 그 `:Set`(마운트/철거)로 되돌아갑니다 — `task.spawn`으로 띄웠어도 `:Wait()`에 멈춘 순간 그 격리는 사라집니다.
- 숫자 키 자리가 철거되면 `:Set(nil)`이 오므로 대기자는 **nil로도 깨어납니다.** `ref:Wait():Unwrap()`은 그때 던집니다 — 철거 뒤에 깨어날 수 있는 대기자는 `ref:Wait().Value`를 nil 검사하세요.
- 영영 채워지지 않는 대기자는 그 Ref가 사는 동안 `Callbacks`에 남습니다(취소 수단 없음). 인스턴스가 파괴돼도 `:Set`이 오지 않으면 남습니다.
- **다른 Ref의 `:Wait()`에 멈춰 있는 코루틴을 `:Wait(thread)`로 등록하는 것은 정의되지 않은 동작입니다.** `r2:Wait(thread)`로 등록한 코루틴이 실은 `r1:Wait()`에 멈춰 있었다면, `r2:Set`이 그 코루틴을 깨울 때 `r1:Wait().Value`가 **r1의 옛 값**을 조용히 돌려주고, r1에는 그 코루틴의 등록이 그대로 남습니다(관측 — 계약 아님).
:::

## `ref:Unwrap()`

**시그니처**

```luau
Unwrap: (self: any) -> StripNil<T> -- StripNil은 T에서 nil 성분만 벗기는 타입 함수
```

**반환** — 담긴 값. 타입에서는 `nil`만 제거됩니다(`Frame?` → `Frame`).

**동작** — 숫자 키 자리에 놓은 `PreRef`는 이벤트 콜백이 돌기 전에 반드시 채워지는데, 타입은 여전히 `Ref<Frame?>`라 매번 `if inst then` 가드를 써야 했습니다. `:Unwrap()`은 그 자리를 위한 것입니다.

**규약이지 강제가 아닙니다** — 런타임 보장이 있는 자리에서만 쓰세요. 비어 있으면 호출한 줄을 blame하며 던집니다.

- `Quad0135 Ref:Unwrap: the Ref is empty (Value is nil) - not filled yet, or never placed`

`Ref`/`PreRef`/`PostRef` 셋 다 같은 동작입니다.

**예제**

```luau
local btnRef = q.PreRef<<TextButton?>>(nil)
local button = q.Elem "TextButton" {
    btnRef,
    Text = "보내기",
    Activated = function()
        btnRef:Unwrap().BackgroundTransparency = 0.5 -- 가드 없이
    end,
}
```

**관련** — [디버깅과 문제 해결](/how-to/10-debugging-and-troubleshooting/)

---

## `ref:UnwrapWait()`

**시그니처**

```luau
UnwrapWait: (self: any) -> StripNil<T>
```

**반환** — `nil`이 아닌 담긴 값. 타입은 `:Unwrap()`과 같이 `nil`만 벗겨집니다.

**동작** — `:Unwrap()`의 기다리는 판입니다.

- 지금 값이 `nil`이 아니면 그 값을 즉시 돌려줍니다. yield하지 않으므로 코루틴 밖에서도 됩니다.
- 비어 있으면 다음 `:Set`을 기다리고, 그 값이 또 `nil`이면(`:Set(nil)` — 숫자 키 자리가 철거될 때 등) 다시 기다립니다. `nil`이 아닌 값이 담기면 그 값을 돌려줍니다.
- [`ref:Wait()`](#refwaitthread)과 다른 점: `:Wait()`은 지금 값을 보지 않고 늘 다음 `:Set`을 기다리며 `self`를 돌려줍니다. `ref:Wait():Unwrap()`은 `:Set(nil)`에 깨어나면 던지지만, `:UnwrapWait()`은 계속 기다립니다.
- 비어 있는데 yield할 수 없는 곳에서 부르면 호출한 줄을 blame하며 던집니다.
  - `Quad0134 Ref:UnwrapWait: the Ref is empty and this is not a yieldable coroutine - call it from one (task.spawn) or check .Value first`

`Ref`/`PreRef`/`PostRef` 셋 다 같은 동작입니다.

**예제**

```luau
local btnRef = q.Ref<<TextButton?>>(nil)
task.spawn(function()
    local button = btnRef:UnwrapWait() -- 차 있으면 즉시, 아니면 찰 때까지
    button.BackgroundTransparency = 0.5
end)
```
