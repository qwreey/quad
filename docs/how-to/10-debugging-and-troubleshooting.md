---
title: "10. 에러가 났을 때"
description: "quad 에러 메시지를 읽는 법, 에러가 가리키는 줄이 엉뚱해 보일 때 볼 곳, 자주 만나는 에러 다섯과 고치는 법을 다룹니다"
---
# [실전 레시피] 10. 에러가 났을 때

> **대상 독자**: quad 에러를 만나 원인을 찾으려는 개발자  
> **다루는 개념**: 에러 번호, 에러가 가리키는 줄, 자주 만나는 에러, `q.debug`와 `q.Traceback`

```luau
-- 시작하기 13장의 설정 모듈
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## 1. 에러 메시지 읽기

```
ReplicatedStorage.Client.UI.UserProfile:42: Quad0218 Event: handler for "Activated" must be a function (got table)
```

세 부분입니다.

| 부분 | 뜻 |
|---|---|
| `UserProfile:42` | 고칠 줄입니다. quad 안쪽이 아니라 여러분의 코드에서 그 일을 시킨 줄을 가리킵니다. |
| `Quad0218` | 에러 번호입니다. [에러 코드 색인](../reference/errors/00-index.md)에서 이 번호를 찾으면 나는 때와 고치는 법이 있습니다. |
| `Event: handler for …` | 무엇이 왜 안 되는지입니다. 받은 값이 문제일 때는 끝에 `(got …)`이 붙습니다. |

번호가 없는 에러는 quad가 낸 것이 아닙니다. 엔진이 냈거나, 여러분이 넘긴 함수 안에서 난 에러입니다.

### 가리키는 줄이 엉뚱해 보일 때

- **`:Set`이나 `:Get`을 부른 줄, 또는 원소를 놓은 줄을 가리킵니다.** `:Compute`, `Observer`, `Effect`, `:List`에 넘긴 함수 안에서 원소를 만들다 난 에러는, 그 함수를 돌게 만든 바깥 줄을 가리킵니다. 그 함수 안에서 만드는 원소를 봅니다.
- **quad의 파일을 가리킵니다.** `StateHandler.luau` 같은 quad 파일이 나오는 경우는 둘입니다. 계산 함수가 에러를 냈거나 도중에 멈춘 `State`를 quad가 프로퍼티에 넣으려고 읽을 때([`Quad0184`](../reference/errors/01-core-reactive.md#quad0184)), 그리고 `ref:Wait(thread)`로 등록해 둔 코루틴 안에서 그 `Ref`를 원소에 놓을 때([`Quad0130`](../reference/errors/04-ref-observer-effect.md#quad0130))입니다. 에러 메시지 아래에 이어지는 traceback에서 여러분 파일의 가장 가까운 줄을 봅니다.
- **`파일:줄`이 아예 없습니다.** `pcall(q.Claim, …)`처럼 quad 함수를 `pcall`에 바로 넘기면 줄이 빠집니다. `pcall(function() … end)`으로 감쌉니다.

---

## 2. 자주 만나는 에러

### `Quad0023`: 숫자 키 자리에 `nil`

있을 수도 없을 수도 있는 값을 숫자 키 자리에 그대로 놓으면, 값이 없을 때 그 자리가 `nil`이 됩니다. 뒤에 다른 값이 있으면 [`Quad0023`](../reference/errors/02-dispatch-bookkeeping.md#quad0023)이 납니다. 맨 끝자리의 `nil`은 에러 없이 지나가지만 그것도 틀린 코드입니다.

```luau skip
-- 틀림: props.Modifier가 nil이면 그 자리가 비어 버린다
q.Elem "Frame" { props.Modifier, props.Ref, Size = UDim2.new() }

-- 맞음
q.Elem "Frame" { props.Modifier or q.None, props.Ref or q.None, Size = UDim2.new() }
```

조건에 따라 넣는 자식도 같습니다. `if cond then child else q.None`처럼 없는 쪽을 `q.None`으로 둡니다([시작하기 12장 4절](../getting-started/12-components.md#4-비어-있을-수-있는-자리--qnone)).

### `Quad0057`, `Quad0076`: `Ref`를 놓은 자리가 틀림

`Ref`, `Observer`, `Effect`, 슬롯, `Modifier`, `Spread`는 원소의 숫자 키 자리에 놓습니다.

- `Ref = myRef`처럼 문자 키에 적으면 [`Quad0076`](../reference/errors/02-dispatch-bookkeeping.md#quad0076)입니다. `PreRef`와 `PostRef`는 [`Quad0068`](../reference/errors/02-dispatch-bookkeeping.md#quad0068)입니다.
- `Modifier`의 필드에 넣으면 [`Quad0057`](../reference/errors/02-dispatch-bookkeeping.md#quad0057)입니다. `Modifier`는 여러 원소가 같이 쓰는 값이라, 원소 하나에 묶이는 것을 담지 못합니다.

컴포넌트가 `Ref`를 받을 때도 받아서 숫자 키 자리에 놓습니다.

```luau
local function CustomInput(props: { InputRef: q.RefInMarker<TextBox?>? })
    return q.Elem "TextBox" {
        props.InputRef or q.None,
        PlaceholderText = "...",
    }
end
```

`Size = myRef`처럼 실제로 있는 프로퍼티 이름에 적으면 이 에러가 나지 않고 다른 식으로 잘못됩니다. `--!strict`에서는 타입 검사가 그 줄을 잡습니다.

### `Quad0149`, `Quad0166`: 한 슬롯에 두 방식을 섞음

슬롯 하나는 두 방식 가운데 하나로만 씁니다. `:Add`나 `:Remove`로 직접 넣고 빼거나, `:List`나 `:Single`로 데이터를 따라가게 합니다.

- 직접 넣고 빼던 슬롯에 `:List`를 걸면 [`Quad0149`](../reference/errors/03-slot.md#quad0149)입니다. `q.Slot { … }`처럼 처음 값을 주고 만든 슬롯도 직접 넣고 빼는 쪽입니다.
- `:List`를 건 슬롯에 `:Add`를 부르면 [`Quad0166`](../reference/errors/03-slot.md#quad0166)입니다.

```luau skip
-- 틀림: 손으로 넣기 시작한 슬롯에 :List를 건다
const s = q.Slot()
s:Add(q.Elem "Frame" {})
s:List(items, function(ctx) return q.Elem "TextLabel" { Text = ctx.Item :: string } end) -- Quad0149

-- 맞음: 데이터가 있으면 처음부터 :List
const s2 = q.Slot()
s2:List(items, function(ctx) return q.Elem "TextLabel" { Text = ctx.Item :: string } end)
```

### `Quad0181`: `Source`에 `Modifier`를 담음

스타일을 바꾸고 싶어서 `Modifier`를 통째로 `Source`에 넣으면 [`Quad0181`](../reference/errors/01-core-reactive.md#quad0181)입니다. 바뀌는 것은 필드이니, 필드에 `State`를 적습니다([시작하기 10장 1-1절](../getting-started/10-modifier.md#1-1-필드에-값-흘리기)).

### `State`에 담긴 테이블의 필드가 `nil`

실행하면 에러 없이 `theme.Primary`가 `nil`이고, `--!strict`에서는 타입 에러입니다. `State`에는 담긴 값의 필드를 꺼내는 길이 없습니다. [`q.Operator.Indexed`](../reference/sugar/02-operator.md)로 읽습니다.

```luau
const theme = q.Source({ Primary = "red", Size = 10 })
const primary: q.State<string> = theme:Apply(q.Operator.Indexed<<string>>("Primary"))
```

`theme`가 바뀌면 `primary`도 따라 바뀝니다. 결과 타입 `<<string>>`은 직접 적습니다.

### 그 밖에

| 증상 | 볼 곳 |
|---|---|
| `myRef:Wait()`에서 멈춰 깨어나지 않음 | 이미 채워진 `Ref`는 다음 `:Set`까지 기다립니다. `:UnwrapWait()`을 씁니다([시작하기 07장 3-1절](../getting-started/07-ref.md#3-1-준비될-때-받기--unwrapwait)). |
| `Quad0029` | 이미 맡긴 Instance에 `q.Claim`을 또 걸었습니다([Studio에서 만든 UI에 동작 붙이기](./07-studio-ui-binding-and-claim.md#5-맡길-수-없는-것)). |
| `--!strict`에서 `Expected this to be 'number', but got '"Bogus"'` | 그 클래스에 없는 프로퍼티나 이벤트 이름을 적었습니다. "키가 숫자여야 한다"는 뜻이 아닙니다. |
| `--!strict`에서 있어야 할 타입 에러가 안 뜸 | `:Compute` 결과를 받는 줄에 타입을 적었는지 봅니다([01장 5절](./01-component-conventions.md#5---strict에서-더-적는-타입)). |

---

## 3. 그래도 안 풀리면

두 가지를 먼저 켜 봅니다.

- [`q.debug = true`](../reference/core/01-quad-module.md#qdebug)는 에러까지는 아닌 실수를 한 줄씩 찍어 줍니다. 모르는 옵션 이름 같은 것입니다.
- 컴포넌트 함수를 [`q.Traceback`](../reference/sugar/05-fallback-traceback.md)으로 감싸면 에러가 난 자리의 traceback을 받습니다.

그래도 안 되면 [GitHub 이슈](https://github.com/qwreey/quad/issues)로 알려 주세요. 아래를 같이 적으면 빨리 볼 수 있습니다.

- quad 버전(`q.Version`)
- `파일:줄`을 포함한 에러 메시지 전체
- 에러가 나는 가장 작은 코드
- Studio, 실제 클라이언트, `luau` 명령 가운데 어디서 나는지

---

## 이해 점검

```quiz
# 번호가 없는 에러

콘솔에 뜬 에러 메시지에 `QuadNNNN` 번호가 없습니다. 무엇을 뜻하나요?

- [x] quad가 낸 에러가 아닙니다. 엔진이 냈거나, 넘긴 함수 안에서 난 에러입니다
- [ ] quad의 오래된 에러라서 번호가 아직 안 붙었습니다
- [ ] `q.debug`를 켜야 번호가 보입니다

quad가 내는 에러는 모두 번호로 시작합니다. 번호가 있으면 에러 코드 색인에서 찾습니다.
```

```quiz
# 있을 수도 없을 수도 있는 값

`q.Elem "Frame" { props.Modifier, props.Ref, Size = UDim2.new() }`에서 `props.Ref`는 있고 `props.Modifier`가 없을 때 에러가 납니다. 어떻게 고치나요?

- [x] `props.Modifier or q.None`처럼 없는 쪽을 `q.None`으로 둡니다
- [ ] `Modifier = props.Modifier`처럼 문자 키로 옮깁니다
- [ ] 값이 없을 때를 대비해 `pcall`로 감쌉니다

숫자 키 자리가 `nil`이 되면 그 자리가 비어 뒤의 값과 자리가 어긋납니다. `q.None`은 "여기는 비었다"를 알리는 값입니다.
```
