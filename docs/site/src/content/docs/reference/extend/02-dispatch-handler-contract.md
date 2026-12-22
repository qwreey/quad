---
title: 디스패치 핸들러 계약
description: Handler 레코드와 retractor의 계약, 우선순위 밴드, q.Dispatch와 q.Bookkeeping의 표면
---
`q.Elem "Frame" { ... }`이 원소를 만들 때, quad는 props의 자리를 하나씩 디스패치에 넘깁니다. 디스패치는 등록된 핸들러를 우선순위대로 훑어, 그 (원소, 키, 값)을 처리할 첫 핸들러를 고릅니다. 고른 핸들러가 돌려준 retractor는 그 자리에 보관됩니다. 나중에 같은 자리에 다른 값이 오면, 보관한 retractor로 앞의 일을 무릅니다.

이 쪽은 핸들러를 직접 만드는 사람을 위한 계약입니다. 백엔드의 `Tween`이나 플러그인의 스프링 값 같은 새 값 타입, 새 props 낱말을 더하려면, 이 계약을 지키는 테이블 하나를 `q.Dispatch.addHandler`로 등록합니다.

이 쪽의 항목: [Handler 레코드](#handler-레코드) · [retractor](#retractor) · [우선순위 밴드](#우선순위-밴드) · [`addHandler`](#qdispatchaddhandlerhandler) · [`listHandlers`](#qdispatchlisthandlers) · [`getHandler`](#qdispatchgethandlerinst-key-value) · [`process`](#qdispatchprocessinst-key-value-index) · [`retractFrom`](#qdispatchretractfrominst-key-index) · [`drive`](#qdispatchdriveinst-flattened) · [`q.Protocols.DispatchHint`](#qprotocolsdispatchhint) · [Length/Offset 부기](#lengthoffset-부기) · [`setLength`](#qbookkeepingsetlengthownerkey-i-len-anchor-element) · [`setOffsetSource`](#qbookkeepingsetoffsetsourceownerkey-i-source) · [`setEmpty`](#qbookkeepingsetemptyownerkey-i-anchor) · [`getOffsetAt`](#qbookkeepinggetoffsetatownerkey-at) · [`getBookkeeping`](#qbookkeepinggetbookkeepingownerkey) · [`claimOwnerAt`](#qbookkeepingclaimowneratelement-inst-k) · [`releaseOwner`](#qbookkeepingreleaseownerelement-ownerkey) · [예제](#예제--커스텀-값-타입-하나-붙이기)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

`q.Dispatch`와 `q.Bookkeeping`은 모듈 인스턴스마다 따로 있습니다. 한 모듈 인스턴스에 등록한 핸들러는 다른 모듈 인스턴스에서 보이지 않습니다.

---

## Handler 레코드

`q.Dispatch.addHandler`에 넘기는 테이블의 모양입니다.

```luau
export type Handler = {
	name: string?,
	keyType: ("number" | "string")?,
	debugOnly: boolean?,
	isHandlable: (inst: any, key: any, value: any) -> boolean,
	priority: number,
	process: (inst: any, key: any, value: any, index: number) -> (nextValue: any?, retracting: boolean) -> (),
}
```

| 필드 | 필수 | 설명 |
|---|---|---|
| `isHandlable` | 예 | 이 (원소, 키, 값)을 맡을 수 있는지 답합니다. 순수해야 합니다. |
| `priority` | 예 | 훑는 순서. 큰 값이 먼저입니다. [밴드 상수](#우선순위-밴드)에서 `± n`으로 조정합니다. |
| `process` | 예 | 그 자리를 실제로 처리하고, [retractor](#retractor)를 돌려줍니다. |
| `name` | | 진단에만 쓰입니다. 동률 경고와 `listHandlers`에 보입니다. 훑기와 매치에는 영향이 없습니다. |
| `keyType` | | `"number"`나 `"string"`. 이 타입의 키에서만 후보가 됩니다. |
| `debugOnly` | | `true`면 [`q.debug`](/reference/core/01-quad-module/#qdebug)가 켜져 있을 때만 후보가 됩니다. |

**`isHandlable`**

- 부작용을 넣지 않습니다. 매치되지 않는 훑기에서도 계속 불립니다.
- 예외는 `debugOnly` 핸들러입니다. 진단 경고를 찍어도 됩니다.

**`process`가 받는 것과 돌려줄 것**

- `index`는 그 자리의 체인 깊이입니다. 처음 들어올 때 `1`입니다.
- 값을 한 겹 벗겨 아래로 넘기는 핸들러(래퍼)는 `q.Dispatch.process(inst, key, 벗긴값, index + 1)`을 부릅니다. 같은 자리에 핸들러가 층으로 쌓이고, 무를 때는 깊은 층부터 풀립니다.
- retractor 함수를 꼭 돌려줍니다. 무를 것이 없으면 [`q.Void`](/reference/core/10-lifetime-sentinels/#qvoid)를 돌려줍니다.
- `nil`을 돌려주면 그 자리에서 [`Quad0077`](/reference/errors/02-dispatch-bookkeeping/#quad0077)이 납니다.
- 함수가 아닌 다른 값(`true`, 숫자, 테이블, `__call` 테이블)은 `q.debug`를 켰을 때만 그 자리에서 `Quad0077`로 거부됩니다. 이 검사는 `process`마다 도는 경로라 평소에는 하지 않습니다.

나중에 그 자리를 무를 때 번호 없는 에러가 나면, `q.debug`를 켜고 `process`가 함수가 아닌 것을 돌려주지 않는지 봅니다.

**`keyType`**

- 훑을 후보를 키의 타입별로 좁히는 선언입니다. 선언하지 않으면 모든 키에서 후보가 됩니다.
- 최종 판정은 여전히 `isHandlable`입니다. 선언은 `isHandlable`이 어차피 거부할 키에서 묻지 않게 할 뿐입니다.
- 선언 값은 `isHandlable`의 `type(key)` 검사와 같아야 합니다. 어긋나면 등록은 통과하지만, 그 핸들러는 맞는 키에서도 조용히 빠지고 더 낮은 우선순위의 핸들러가 대신 매치될 수 있습니다.
- 등록할 때 한 번 읽습니다. 나중에 필드를 바꿔도 반영되지 않습니다.

**`debugOnly`**

- `q.debug`가 꺼져 있으면 에러 없이 후보에서 빠집니다. 그 키는 이 핸들러가 없는 것처럼 훑어집니다.
- `q.debug`는 훑을 때마다 읽습니다. 켜고 끄면 다음 훑기부터 바로 반영됩니다.
- 필드 자체는 `keyType`처럼 등록할 때 한 번 읽습니다.
- 보통은 경고를 찍고 `false`를 돌려 훑기를 그대로 흘려보내는 진단 필터로 씁니다. `true`를 돌려 debug에서만 키를 맡아도 됩니다.
- debug를 꺼 두면 드는 비용은 분기 하나입니다. 등록해도 나머지 핸들러끼리의 순서(동률 포함)는 바뀌지 않습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0079`](/reference/errors/02-dispatch-bookkeeping/#quad0079) | 테이블이 아니거나, `isHandlable`이나 `process`가 함수가 아니거나, `priority`가 숫자가 아닐 때 |
| [`Quad0080`](/reference/errors/02-dispatch-bookkeeping/#quad0080) | `priority`가 유한한 수가 아닐 때 |
| [`Quad0081`](/reference/errors/02-dispatch-bookkeeping/#quad0081) | `keyType`이 `"number"`, `"string"`, nil이 아닐 때 |
| [`Quad0266`](/reference/errors/02-dispatch-bookkeeping/#quad0266) | `debugOnly`가 불리언도 nil도 아닐 때 |
| [`Quad0077`](/reference/errors/02-dispatch-bookkeeping/#quad0077) | `process`가 retractor 함수를 돌려주지 않을 때 |

---

## retractor

`process`가 돌려주는 함수입니다. 디스패치가 그 자리를 무를 때 부릅니다.

```luau
(nextValue: any?, retracting: boolean) -> ()
```

| 인자 | 설명 |
|---|---|
| `nextValue` | 같은 핸들러가 곧 처리할 새 값. 철거일 때는 nil입니다. |
| `retracting` | `true`면 철거입니다. 이 자리는 다시 처리되지 않습니다. `false`면 같은 핸들러의 `process`가 곧 뒤따릅니다. |

nil을 값으로 받는 핸들러는 `retracting`으로 "철거의 nil"과 "값인 nil"을 가립니다. `nextValue == nil`만 보면 둘이 섞입니다.

**retractor가 불리는 때**

| 때 | 디스패치가 하는 일 |
|---|---|
| 같은 핸들러가 새 값을 맡을 때 | 앉아 있던 retractor를 `(새 값, false)`로 부르고, 그 층만 새 retractor로 바꿉니다. 아래 층은 건드리지 않습니다. |
| 다른 핸들러가 새 값을 맡을 때 | 그 층과 아래 층을 깊은 쪽부터 `(nil, true)`로 무르고, 새 핸들러를 설치합니다. |
| 철거할 때 | 깊은 쪽부터 `(nil, true)`로 부릅니다. |
| 원소가 `Destroy`로 사라질 때 | 부르지 않습니다. 체인과 retractor와 구독은 원소와 함께 수거됩니다. |

`"Note"` 자리에 값을 두 번 넣고 철거하면 이렇게 불립니다. 실행되는 코드는 [예제](#예제--커스텀-값-타입-하나-붙이기)에 있습니다.

| 때 | 호출 |
|---|---|
| 첫 값 | `process(inst, "Note", 값1, 1)` |
| 둘째 값 | `retractor(값2, false)`, 그다음 `process(inst, "Note", 값2, 1)` |
| 철거 | `retractor(nil, true)` |

**`nextValue`는 힌트입니다**

retractor는 무엇을 남기고 무엇을 지울지만 정합니다. 새 값이 놓일 수 있는지(맡은 원소인지, 자리가 비었는지, 순환인지)는 뒤따르는 `process`가 판정합니다.

- retractor에 그 검사를 넣지 않습니다. 같은 판정을 두 자리에 적게 됩니다.
- `process`가 새 값을 거부하면, 철거는 이미 끝났으므로 자리는 빈 채 남습니다. 사용자 쪽 서술은 [roblox/02](/reference/roblox/02-elem/)의 "숫자 키" 절에 있습니다.

**하면 안 되는 것**

- 값을 아래로 넘기는 래퍼는 어느 분기에서도 다시 넘깁니다. 한 번 넘겼다가 이번에 넘기지 않으면, 깊은 층이 마지막 철거까지 남아 옛 값의 구독과 부작용이 계속 돕니다.
- 그 층을 정말 걷어 내야 하면 `q.Dispatch.retractFrom(inst, key, index + 1)`을 직접 부릅니다. quad의 래퍼는 늘 다시 넘기므로 해당하지 않습니다.
- retractor 안에서 같은 `(inst, key)`에 `retractFrom`을 다시 부르지 않습니다. [`Quad0071`](/reference/errors/02-dispatch-bookkeeping/#quad0071)이 나면 이것을 봅니다.
- 파괴 때 해야 할 일을 retractor에 두지 않습니다. 원소가 파괴될 때 retractor는 불리지 않습니다.

---

## 우선순위 밴드

```luau
HANDLER_PRIORITY_HIGH: number
HANDLER_PRIORITY_NORMAL: number
HANDLER_PRIORITY_LOW: number
HANDLER_PRIORITY_FALLBACK: number
```

| 상수 | 값 | 쓰임 |
|---|---|---|
| `q.Dispatch.HANDLER_PRIORITY_HIGH` | `1000` | 센티널이나 래퍼처럼, 다른 어떤 해석보다 먼저 봐야 하는 것 |
| `q.Dispatch.HANDLER_PRIORITY_NORMAL` | `0` | 보통의 값 핸들러 |
| `q.Dispatch.HANDLER_PRIORITY_LOW` | `-1000` | 더 구체적인 핸들러에 양보하는 것 |
| `q.Dispatch.HANDLER_PRIORITY_FALLBACK` | `-1000000` | 아무도 맡지 않았을 때의 마지막 그물 |

우선순위는 열린 숫자입니다. 계약은 밴드의 순서와 뜻이고, 숫자 값 자체는 계약이 아닙니다. `HANDLER_PRIORITY_NORMAL + 1`처럼 밴드에서 더하고 빼서 씁니다.

**동률일 때**

- 같은 우선순위끼리의 순서는 정의되지 않습니다. 먼저 등록한 쪽이 이기는 것도 아닙니다.
- 등록 순서가 같으면 매번 같은 순서입니다.
- 관계없는 우선순위의 핸들러가 하나 더 등록되면 기존 동률의 순서가 바뀔 수 있습니다. 나중에 붙은 플러그인 하나가 기존 두 핸들러의 승자를 조용히 바꿀 수 있습니다.
- 서로 다른 `keyType`을 선언한 둘은 같은 키를 두고 경쟁하지 않으므로 동률로 치지 않습니다.
- `debugOnly` 핸들러는 따로 정렬되어 debug 훑기에서만 합쳐집니다. 그것과 동률이면 `debugOnly` 쪽이 먼저입니다.

**동률을 알리는 진단**

`q.debug`가 켜져 있으면 등록할 때 진단 한 줄이 나옵니다.

- 둘째 핸들러가 등록되는 순간, 첫 동률 상대 하나만 알립니다.
- 그 뒤에 순서가 다시 바뀌는 것은 알리지 않습니다.
- 등록한 뒤에 `q.debug`를 켜면 아무것도 나오지 않습니다.

**`NORMAL + 2`의 진단 필터**

quad는 `HANDLER_PRIORITY_NORMAL + 2`에 `debugOnly` 진단 필터를 등록해 둡니다.

- 숫자 키 자리에만 놓는 quad 값(Ref 가족, Observer, Effect, Slot, Tag, Attr)이 문자 키에 놓이면, `q.debug`일 때 경고 한 줄을 찍습니다. 같은 원소와 키에는 한 번입니다.
- 경고만 찍고 훑기를 그대로 흘려보냅니다. 그 아래의 `NORMAL`(프로퍼티)과 `NORMAL + 1`(인스턴스 줄임 키)이 받는 동작은 바뀌지 않습니다.
- 그런 값을 문자 키에서 일부러 받는 핸들러를 `NORMAL + 1` 이하에 두면, debug에서 이 경고가 보입니다. 경고 없이 받으려면 `NORMAL + 3` 이상에 등록합니다.

---

## `q.Dispatch.addHandler(handler)`

핸들러를 이 모듈 인스턴스에 등록합니다.

```luau
addHandler: (handler: Handler) -> ()
```

| 인자 | 설명 |
|---|---|
| `handler` | [Handler 레코드](#handler-레코드) |

아무것도 돌려주지 않습니다.

**동작**

- 등록된 핸들러는 늘 우선순위가 높은 것부터 정렬되어 있습니다. 등록할 때마다 키 타입별 후보 목록을 다시 만듭니다.
- 받은 `isHandlable`과 `process`는 quad 쪽 프레임으로 등록됩니다. 그래서 그 안에서 난 quad 에러가 핸들러의 줄이 아니라 사용자가 쓴 줄을 가리킵니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0079`](/reference/errors/02-dispatch-bookkeeping/#quad0079) | 레코드의 모양이 틀릴 때 |
| [`Quad0080`](/reference/errors/02-dispatch-bookkeeping/#quad0080) | `priority`가 유한한 수가 아닐 때 |
| [`Quad0081`](/reference/errors/02-dispatch-bookkeeping/#quad0081) | `keyType`이 틀릴 때 |
| [`Quad0266`](/reference/errors/02-dispatch-bookkeeping/#quad0266) | `debugOnly`가 틀릴 때 |

---

## `q.Dispatch.listHandlers()`

등록된 핸들러를 모두 돌려줍니다.

```luau
listHandlers: () -> { Handler }
```

우선순위 순으로 담은 배열의 사본입니다(`table.clone`). `debugOnly` 핸들러도 `q.debug`와 관계없이 들어 있고, 각 항목의 `debugOnly` 필드로 가립니다.

- 순수 조회라 아무것도 출력하지 않습니다. 보여 줄지는 부르는 쪽이 정합니다.
- 사본인 것은 배열뿐입니다. 안의 핸들러 테이블은 등록된 그 테이블입니다.

**하면 안 되는 것**

- 돌려받은 핸들러 테이블을 고치지 않습니다. `getHandler`가 돌려준 것도 같습니다.
- 예를 들어 `isHandlable`을 갈아 끼우면, 등록된 핸들러가 그 자리에서 바뀌어 그 뒤의 모든 매치에 영향을 줍니다.

---

## `q.Dispatch.getHandler(inst, key, value)`

이 자리를 맡을 핸들러를 찾기만 합니다.

```luau
getHandler: (inst: any, key: any, value: any) -> Handler?
```

| 인자 | 설명 |
|---|---|
| `inst` | 대상 원소 |
| `key` | props의 키 |
| `value` | 그 자리의 값 |

우선순위 순으로 `isHandlable`이 참을 준 첫 핸들러를 돌려줍니다. 없으면 nil입니다.

**동작**

- 키의 타입에 맞는 후보만 훑습니다.
- `process`나 retractor를 부르지 않고, 부기도 건드리지 않습니다.
- 매치 실패를 에러로 만드는 것은 `process`의 일입니다. 여기서는 nil을 돌려줍니다.
- `q.debug`가 켜져 있으면 `debugOnly` 핸들러도 훑으므로, 진단 필터가 경고를 찍을 수 있습니다.

**하면 안 되는 것**

- 그 백엔드의 원소가 아닌 값(예: 빈 테이블)을 `inst`로 넘기지 않습니다. nil만 검사하므로, 그런 값은 핸들러 안에서 quad 밖의 에러를 냅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0072`](/reference/errors/02-dispatch-bookkeeping/#quad0072) | `inst`가 nil일 때 |
| [`Quad0074`](/reference/errors/02-dispatch-bookkeeping/#quad0074) | `key`가 nil일 때 |

---

## `q.Dispatch.process(inst, key, value, index)`

그 자리에 값을 설치합니다.

```luau
process: (inst: any, key: any, value: any, index: number) -> ()
```

| 인자 | 설명 |
|---|---|
| `inst` | 대상 원소 |
| `key` | props의 키. 숫자 키 자리면 숫자, 문자 키면 문자열입니다. |
| `value` | 그 자리의 값 |
| `index` | 체인 깊이. 처음 들어올 때 `1`, 래퍼가 아래로 넘길 때 받은 `index + 1` |

아무것도 돌려주지 않습니다.

**동작**

- 맡을 핸들러를 골라 그 `process`를 부릅니다. 앞에 앉은 retractor는 [retractor가 불리는 때](#retractor)의 표대로 불립니다.
- 핸들러의 `process` 안에서 `index + 1`로 다시 부르면, 같은 자리의 아래 층이 됩니다.
- 매치되는 핸들러가 없으면 그 자리에서 던집니다. 에러는 사용자가 쓴 줄을 가리킵니다.
- 값이 [`q.BrandPredicates`](/reference/core/11-predicates/#qbrandpredicates)에 등록된 술어에 걸리면 메시지에 브랜드 이름을 싣습니다.
- 값이 [`q.Protocols.DispatchHint`](#qprotocolsdispatchhint)에 속하면 그 값이 준 문장을 싣습니다. 메시지의 갈래는 [`Quad0076`](/reference/errors/02-dispatch-bookkeeping/#quad0076)에 있습니다.

**nil 값**

`None`을 벗긴 자리나 `State`가 nil을 낸 자리에는 `value`가 nil로 옵니다. 그 키를 계속 맡으려면 `isHandlable`이 nil을 받아들여야 합니다. 받지 않으면 `Quad0076`이 나고, 메시지에 이 안내가 한 줄 붙습니다.

**`Slot`은 양의 정수 키에만 놓입니다**

quad의 `Slot` 핸들러는 "키가 1 이상의 정수이고 값이 `Slot`"일 때만 맡습니다. `process`를 직접 불러 `Slot`을 `0`, 음수, 소수 키에 놓으면 `Quad0076`(`brand: Slot`)으로 거부됩니다. `q.Elem "<Class>" { … }`의 숫자 키는 늘 1부터의 정수라 사용자 코드는 여기에 닿지 않습니다.

**하면 안 되는 것**

- 파괴된 인스턴스에 부르지 않습니다. 부르기 전에 [`q.Backend.isClaimed`](/reference/core/10-lifetime-sentinels/#qbackendisclaimedinst)로 살아 있는지 확인합니다([한계와 주의](#한계와-주의)).

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0072`](/reference/errors/02-dispatch-bookkeeping/#quad0072) | `inst`가 nil일 때 |
| [`Quad0074`](/reference/errors/02-dispatch-bookkeeping/#quad0074) | `key`가 nil일 때 |
| [`Quad0073`](/reference/errors/02-dispatch-bookkeeping/#quad0073) | `index`가 양의 정수가 아닐 때 |
| [`Quad0075`](/reference/errors/02-dispatch-bookkeeping/#quad0075) | `index`가 체인의 길이에 1을 더한 것보다 클 때. 래퍼는 받은 `index + 1`을 넘깁니다. |
| [`Quad0076`](/reference/errors/02-dispatch-bookkeeping/#quad0076) | 맡을 핸들러가 없을 때 |
| [`Quad0077`](/reference/errors/02-dispatch-bookkeeping/#quad0077) | 핸들러가 retractor 함수를 돌려주지 않을 때 |

---

## `q.Dispatch.retractFrom(inst, key, index)`

그 자리의 체인을 `index`부터 무릅니다.

```luau
retractFrom: (inst: any, key: any, index: number) -> ()
```

| 인자 | 설명 |
|---|---|
| `inst` | 대상 원소 |
| `key` | props의 키 |
| `index` | 무르기 시작할 깊이. 이 깊이를 포함합니다. |

아무것도 돌려주지 않습니다.

**동작**

- `index`부터 체인의 끝까지, 깊은 쪽부터 무릅니다. 얕은 층이 깊은 층을 만들었기 때문입니다.
- 각 retractor는 `(nil, true)`로 불립니다. 철거이고, 뒤따르는 `process`가 없다는 뜻입니다.
- Length/Offset 부기는 풀어 주지 않습니다. 숫자 키 자리를 맡은 핸들러는 retractor에서 `setEmpty`로 직접 풉니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0072`](/reference/errors/02-dispatch-bookkeeping/#quad0072) | `inst`가 nil일 때 |
| [`Quad0074`](/reference/errors/02-dispatch-bookkeeping/#quad0074) | `key`가 nil일 때 |
| [`Quad0073`](/reference/errors/02-dispatch-bookkeeping/#quad0073) | `index`가 양의 정수가 아닐 때 |
| [`Quad0071`](/reference/errors/02-dispatch-bookkeeping/#quad0071) | retractor 안에서 같은 `(inst, key)`에 다시 부를 때 |

---

## `q.Dispatch.drive(inst, flattened)`

props 테이블 하나를 원소에 통째로 적용합니다. 백엔드가 원소를 만드는 경로(`q.Elem "Class" { ... }`)와 `Claim`이 이 함수를 부릅니다.

```luau
drive: (inst: any, flattened: { [any]: any }) -> ()
```

| 인자 | 설명 |
|---|---|
| `inst` | 대상 원소 |
| `flattened` | props 테이블. 평범한 `{ ... }` 테이블이어야 합니다. |

아무것도 돌려주지 않습니다.

**도는 순서**

| 순서 | 하는 일 |
|---|---|
| 1. `Spread` 펼치기 | 숫자 키 자리의 `Spread`를 그 자리에 펼칩니다. 배열 길이가 바뀔 수 있습니다. |
| 2. `Modifier` 펼치기 | 숫자 키 자리의 `Modifier`를 그 자리에서 쓰고, 그 필드를 문자 키에 합칩니다. 숫자 키가 양의 정수인지와 문자 키의 `Modifier`도 이때 검사합니다. |
| 3. 배치 열기 | 숫자 키가 있을 때만, 그 원소의 배치 `Blocker`를 켭니다. |
| 4. `PreRef` | 숫자 키의 `PreRef`가 여기서 불리고, `PostRef`는 모아 둡니다. 쓴 자리는 센티널로 바뀌어 배열에 구멍이 생기지 않습니다. |
| 5. 본문 | 모든 자리에 `process(inst, key, value, 1)`을 부릅니다. |
| 6. `PostRef` | 본문 뒤, 배치를 닫기 전에 불립니다. 콜백 안의 `slot:Add` 같은 변경도 같은 배치에 들어갑니다. |
| 7. 배치 닫기 | 배치를 닫고 자리 계산을 정확히 한 번 다시 합니다. |

1과 2는 어떤 핸들러도 부기를 건드리기 전에 끝납니다.

**하면 안 되는 것**

- `q.Elem`이 이미 만든 원소에 `drive`를 다시 불러 자식을 덧붙이지 않습니다. 자식을 덧붙이려면 처음부터 놓은 `Slot`에 `Add`합니다.
- 다시 부르면 숫자 키 자리 1, 2, …가 다시 처리되어, 앉아 있던 것이 파괴가 아니라 철거됩니다. `Effect`는 그 자리에서 뒤처리가 `false`로 불리고, `OnDestroyed`는 조용히 풀려 불리지 않습니다.
- 파괴된 인스턴스에 부르지 않습니다([한계와 주의](#한계와-주의)).

**중괄호를 빠뜨린 호출**

`q.Elem "Frame" (q.Source(1))`처럼 중괄호를 빠뜨리면, 그 값의 안쪽 필드가 props로 읽히는 대신 [`Quad0083`](/reference/errors/02-dispatch-bookkeeping/#quad0083)이 납니다.

- `drive`마다 도는 검사는 싼 것 둘입니다. 메타테이블이 있는 테이블, 그리고 메타테이블 없이 quad가 브랜드를 붙이는 `AttrKey`와 매퍼를 잡습니다.
- quad-base의 값은 모두 이 둘에 걸립니다.
- 모듈에 등록된 브랜드 술어를 모두 훑는 검사는 [`q.debug`](/reference/core/01-quad-module/#qdebug)가 켜져 있을 때만 돕니다.
- 그래서 메타테이블 없는 평범한 테이블에 브랜드를 붙이는 프로바이더 값은, debug를 꺼 두면 그 필드가 props로 읽힙니다. 대개 `Quad0076`으로 끝납니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0082`](/reference/errors/02-dispatch-bookkeeping/#quad0082) | `flattened`가 테이블이 아닐 때 |
| [`Quad0083`](/reference/errors/02-dispatch-bookkeeping/#quad0083) | `flattened`가 quad 값일 때. 중괄호를 빠뜨린 경우입니다. |
| [`Quad0084`](/reference/errors/02-dispatch-bookkeeping/#quad0084) | `inst`가 nil일 때 |
| [`Quad0085`](/reference/errors/02-dispatch-bookkeeping/#quad0085) | 숫자 키가 양의 정수가 아닐 때 |

---

## `q.Protocols.DispatchHint`

맡을 핸들러가 없을 때의 에러에, 값이 직접 원인 문장을 주게 하는 프로토콜입니다.

```luau
Protocols: { [string]: Brand? } -- 지금 키는 DispatchHint 하나
-- 멤버 값이 갖는 훅:
-- value:__dispatchHint(key: any) -> string?
```

`DispatchHint`는 `QuadTypes.Brand()` 인스턴스입니다. quad-base 사본마다 하나이고, 그 사본의 모든 모듈 인스턴스가 같은 객체를 씁니다.

**불리는 때**

- 이 브랜드에 속한 값이 맡을 핸들러가 없는 자리에 놓이면([`Quad0076`](/reference/errors/02-dispatch-bookkeeping/#quad0076)), 디스패치가 그 값의 `__dispatchHint(key)`를 한 번 부릅니다.
- 돌려받은 문장을 에러의 원인 설명(` - ` 뒤)으로 씁니다. nil을 돌려주면 일반 꼬리를 씁니다.
- 에러가 가리키는 줄은 바꾸지 않습니다. 문장만 줍니다.
- 에러를 만들 때만 불리므로 평소 경로의 비용은 없습니다.

**값 쪽에서 할 일**

- 값을 만들 때 `quad.Protocols.DispatchHint:Register(value)`를 부릅니다. 타입이 `Brand?`라 한 번 nil을 확인해 좁힙니다.
- 그 값(대개 메타테이블의 `__index` 쪽)에 `__dispatchHint`를 둡니다.
- 판정은 훅이 아니라 등록입니다. 같은 이름의 메서드가 있어도, 등록되지 않은 값에는 묻지 않습니다.
- `key`를 보고 갈라도 됩니다. 예를 들어 `Tween`은 문자 키에서만 원인을 말하고, 숫자 키에서는 nil을 돌려 일반 꼬리에 맡깁니다.
- 문장은 quad의 메시지 모양을 따르면 다른 꼬리와 어울립니다. 소문자로 시작하고, 무엇이 틀렸는지와 어떻게 놓아야 하는지를 한 문장에 씁니다.

quad-base의 `Store`, `Context`, `Provider`, `Blocker`, `AttrKey`와 quad-roblox의 `Tween`이 자기 문장을 등록합니다. 그 문장은 [`Quad0076`](/reference/errors/02-dispatch-bookkeeping/#quad0076)의 표에 있습니다.

**하면 안 되는 것**

- 훅에서 던지지 않습니다. 디스패치는 훅을 감싸지 않으므로 정의되지 않은 동작입니다.
- 문자열과 nil 말고는 돌려주지 않습니다.

**`q.BrandPredicates`와의 차이**

| | 모으는 것 | 쓰이는 곳 |
|---|---|---|
| [`q.BrandPredicates`](/reference/core/11-predicates/#qbrandpredicates) | 값에 이름을 붙이는 `is<Brand>` 술어 | 메시지의 `brand: …` |
| `q.Protocols` | quad가 부르는 훅을 가진 값의 브랜드. 키 하나가 능력 하나입니다. | 그 훅을 부를지 정할 때 |

- 다른 능력이 공개되면 `q.Protocols`에 키가 더해집니다. 키를 더하는 것은 호환을 깨지 않습니다.
- 그래서 타입이 런타임과 같은 `{ [string]: Brand? }`이고, 읽는 쪽은 nil을 확인해 좁힙니다. 훅 `__dispatchHint`는 타입에 싣지 않습니다.
- 밑줄 둘로 시작하는 이름(`__dispatchHint`, `__apply`)은 quad가 부르는 공개 훅이고 계약입니다. 밑줄 하나(`_x`)는 안쪽 필드라 계약이 아닙니다.
- 다른 quad-base 사본에서 만든 값은 이 사본의 브랜드에 속하지 않습니다([사본 경계](/reference/core/11-predicates/#사본-경계)).

**예시**

```luau
const SpringImpl = {}
SpringImpl.__index = SpringImpl
function SpringImpl.__dispatchHint(_self: any, key: any): string?
	if type(key) == "string" then
		return "a Spring drives a value: put it inside a State (state:Apply(spring)), not at a property key"
	end
	return nil -- 숫자 키: 일반 꼬리
end

const DispatchHint = q.Protocols.DispatchHint -- Brand? 한 번 좁혀 둔다

local function Spring(target: number)
	const self = setmetatable({ Target = target }, SpringImpl)
	if DispatchHint then
		DispatchHint:Register(self)
	end
	return self
end

const frame = q.Elem "Frame" {}
const ok, err = pcall(q.Dispatch.process, frame, "Motion", Spring(1), 1)
print(ok, string.match(tostring(err), "Quad%d+")) --> false Quad0076
print(string.find(tostring(err), "a Spring drives a value", 1, true) ~= nil) --> true
```

---

## Length/Offset 부기

숫자 키 자리 하나는 실제 원소 여럿을 차지할 수 있습니다. 자식 하나일 수도 있고, `Slot`이 펼치는 N개일 수도 있습니다. 그래서 quad는 자리마다 길이와 시작 offset을 적어 두고 부분합으로 계산합니다.

아래 함수들은 이 기록을 쓰는 말단 핸들러를 위한 표면이고, `q.Dispatch`가 아니라 `q.Bookkeeping`(타입 `Bookkeeping`)에 있습니다. 말단 핸들러는 값을 아래로 넘기지 않고 그 자리를 직접 처리하는 핸들러입니다.

**숫자 키 자리를 맡은 말단 핸들러가 지킬 것**

- 자리마다 길이(`setLength`)와 offset 소스(`setOffsetSource`)를 둘 다 등록합니다. 아무것도 놓지 않는 자리는 `setEmpty`로 둘을 한 번에 등록합니다.
- 풀 때는 `setOffsetSource(None)` 다음 `setLength(0)` 순서입니다. `setEmpty`가 이 둘을 이 순서로 합니다.
- 문자 키 핸들러에는 이 의무가 없습니다.

하나라도 빠뜨리면 그 주인의 offset 계산이 깨집니다. [`Quad0023`](/reference/errors/02-dispatch-bookkeeping/#quad0023), [`Quad0024`](/reference/errors/02-dispatch-bookkeeping/#quad0024), [`Quad0229`](/reference/errors/02-dispatch-bookkeeping/#quad0229)가 나면, 어느 핸들러가 등록을 건너뛰지 않았는지 봅니다.

**값을 실제로 놓는 핸들러가 지킬 것**

값을 놓는다는 것은 그 값의 부모를 바꾼다는 뜻입니다. 기준은 키의 종류가 아니라 부모를 바꾸는가입니다.

- `process`에서 `claimOwnerAt(value, inst, k)`로 자리를 등록하고, retractor에서 `releaseOwner(value, inst)`로 풉니다.
- 문자 키 핸들러라도 자식을 만들어 붙이면 등록합니다. quad-roblox의 줄임 키가 `(inst, "_quad_round")` 자리로 그렇게 합니다.
- 값을 놓지 않는 핸들러에는 이 의무가 없습니다. `setEmpty`만 부르는 말단, 프로퍼티나 이벤트처럼 값을 쓰기만 하는 핸들러가 그렇습니다.
- 자기가 잡은 자리만 풉니다.

하나의 값은 한 번에 한 자리에만 앉습니다. 이 기록은 `Slot`의 원소, 정적 자식, 줄임 키가 만든 자식이 모두 같이 씁니다. 그래서 어느 경로로든 둘째 자리는 [`Quad0156`](/reference/errors/03-slot/#quad0156)으로 거부되고, 앉아 있는 동안 `q.dispose`도 거부됩니다.

`releaseOwner`는 `ownerKey`가 맞기만 하면 통과합니다. 남의 자리, 예를 들어 어떤 `Slot`의 원소를 그 `Slot`을 `ownerKey`로 넘겨 풀면 그 `Slot`의 기록이 깨집니다. `Slot`이 다음 CRUD에서 `ownership tracking is broken`으로 멈추면 이것을 봅니다.

**공통 에러**

| 코드 | 때 |
|---|---|
| [`Quad0020`](/reference/errors/02-dispatch-bookkeeping/#quad0020) | `ownerKey`가 nil일 때 |
| [`Quad0019`](/reference/errors/02-dispatch-bookkeeping/#quad0019) | 위치가 양의 정수가 아닐 때 |
| [`Quad0021`](/reference/errors/02-dispatch-bookkeeping/#quad0021) | 길이가 음이 아닌 정수가 아닐 때 |

---

## `q.Bookkeeping.setLength(ownerKey, i, len, anchor, element)`

자리 `i`가 차지하는 원소 수를 등록합니다.

```luau
setLength: (ownerKey: any, i: number, len: number | StateMarker<number>, anchor: any?, element: any?) -> ()
```

| 인자 | 설명 |
|---|---|
| `ownerKey` | 기록의 주인. 원소이거나 `Slot`입니다. |
| `i` | 숫자 키 자리. 1부터 셉니다. |
| `len` | 이 자리가 차지하는 원소 수. 상수이거나 `State<number>`입니다. |
| `anchor` | `len`이 `State`일 때, 그 구독의 수명을 묶을 원소. 생략하면 `ownerKey`입니다. |
| `element` | 이 자리에 놓인 원소. 나중에 원소에서 자리를 되찾는 데 씁니다. |

아무것도 돌려주지 않습니다.

**동작**

- `len`이 `State`면 그것을 지켜보다가, 값이 바뀔 때마다 뒤 자리들의 offset을 다시 계산합니다.
- 등록은 자리 `i` 뒤의 offset만 다시 계산하게 합니다. 자리 `i` 자신의 offset은 앞 자리들의 합이라 바뀌지 않습니다.
- `len`이 `State`면 등록할 때 지금 값을 한 번 읽어 상수와 같은 검사를 합니다. 기록을 쓰기 전이라, 잘못된 값이면 `Quad0021`을 내고 그 자리는 등록되지 않습니다.
- `len`이 `Compute`면 이 읽기에서 계산이 한 번 앞당겨 돕니다.
- 그 뒤의 값은 바뀔 때마다 검사합니다.

**하면 안 되는 것**

- `ownerKey`가 `Slot`이면 `anchor`를 생략하지 않고, 그 `Slot`이 붙은 원소를 넘깁니다.
- 수명은 `Slot`이 아니라 실제 원소에 묶입니다. `Slot`을 앵커로 두면 Roblox 백엔드에서 [`Quad0226`](/reference/errors/07-roblox/#quad0226)이 납니다.
- 한 원소를 한 주인의 두 자리에 넘기지 않습니다. 정의되지 않은 동작입니다.
- 앞 자리의 길이가 바뀌었는데 뒤 offset이 따라오지 않으면, 같은 원소를 두 자리에 넘기지 않았는지 봅니다.

---

## `q.Bookkeeping.setOffsetSource(ownerKey, i, source)`

자리 `i`의 offset을 알려 줄 곳을 등록합니다.

```luau
setOffsetSource: (ownerKey: any, i: number, source: any) -> () -- Source<number> | None
```

| 인자 | 설명 |
|---|---|
| `ownerKey` | 기록의 주인 |
| `i` | 숫자 키 자리 |
| `source` | `Source<number>`나 `q.None` |

아무것도 돌려주지 않습니다.

**동작**

- `Source<number>`를 주면, 그 자리의 절대 offset이 바뀔 때마다 그 소스에 `:Set`합니다. 등록할 때 지금 값과 다르면 한 번 `:Set`합니다.
- `q.None`을 주면 "알려 줄 곳 없음"입니다. 계산에 참여하지 않는다는 뜻은 아니고, 참여는 길이 쪽이 정합니다.
- 그런 자리의 offset이 필요하면 `getOffsetAt`으로 가져옵니다.
- 잘못된 `source`면 기록을 하나도 쓰지 않고 던집니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0025`](/reference/errors/02-dispatch-bookkeeping/#quad0025) | `source`가 `Source<number>`도 `q.None`도 아닐 때 |

---

## `q.Bookkeeping.setEmpty(ownerKey, i, anchor)`

"이 자리는 비어 있다"를 등록합니다.

```luau
setEmpty: (ownerKey: any, i: number, anchor: any?) -> ()
```

`setOffsetSource(ownerKey, i, None)` 다음 `setLength(ownerKey, i, 0, anchor)`를 이 순서로 부르는 것과 같습니다.

아무것도 놓지 않는 말단 핸들러가 자기 자리를 계산에서 빼지 않고 등록하는 방법입니다. 값이 nil인 자리, 쓰고 난 센티널 자리가 그런 예입니다. 철거할 때도 이것으로 풉니다.

---

## `q.Bookkeeping.getOffsetAt(ownerKey, at)`

자리 `at`의 절대 offset을 계산해 돌려줍니다.

```luau
getOffsetAt: (ownerKey: any, at: number) -> number
```

| 인자 | 설명 |
|---|---|
| `ownerKey` | 기록의 주인 |
| `at` | 물을 자리. 등록된 마지막 자리에 1을 더한 데까지 물을 수 있습니다. |

0부터 세는 offset을 돌려줍니다. 주인이 `Slot`이면 그 `Slot`의 `.Offset`에서 시작하고, 원소면 0에서 시작합니다.

- 길이가 `State`인 자리가 있으면, 계산 중에 그 `:Get()`이 사용자 코드를 돌릴 수 있습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0022`](/reference/errors/02-dispatch-bookkeeping/#quad0022) | 등록된 마지막 자리에 1을 더한 것보다 뒤를 물을 때 |
| [`Quad0229`](/reference/errors/02-dispatch-bookkeeping/#quad0229) | 앞 자리 중 등록되지 않은 것이 있을 때. 말단 핸들러가 등록을 건너뛴 경우입니다. |

---

## `q.Bookkeeping.getBookkeeping(ownerKey)`

그 주인의 기록 테이블을 돌려줍니다.

```luau
getBookkeeping: (ownerKey: any) -> any
```

- 없으면 만들어서 돌려줍니다. nil을 돌려주지 않으므로 다시 확인할 필요가 없습니다.
- 반환 타입이 `any`인 것은 필드 구성이 공개 계약이 아니기 때문입니다. 진단과 디버깅에만 쓰고, 필드 모양에 기대는 코드를 쓰지 않습니다.

---

## `q.Bookkeeping.claimOwnerAt(element, inst, k)`

`element`가 `inst`의 자리 `k`에 앉는다고 등록합니다.

```luau
claimOwnerAt: (element: any, inst: any, k: any) -> boolean
```

| 인자 | 설명 |
|---|---|
| `element` | 앉힐 값 |
| `inst` | 자리의 주인. `Slot`의 원소면 그 `Slot`, 그 밖에는 부모 원소입니다. |
| `k` | 자리 키. 숫자 키 자리의 위치이거나, 줄임 키가 만든 자식의 이름입니다. |

새로 등록했으면 `true`를 돌려줍니다. 정확히 같은 자리가 이미 쥐고 있으면 아무것도 하지 않고 `false`를 돌려줍니다. 같은 값이 다시 `process`될 때 그렇고, 이때는 원소를 붙이는 일도 건너뜁니다.

**자리의 종류**

| quad가 쓰는 자리 | `inst` | `k` |
|---|---|---|
| `Slot`의 원소 | 그 `Slot` | 위치 |
| 정적 자식 | 부모 원소 | 숫자 키 |
| 줄임 키가 만든 자식 | 부모 원소 | 자식 이름 |

모두 한 기록이라 서로 섞이지 않습니다.

**부르는 순서**

- 부기와 원소를 붙이는 일보다 먼저 부릅니다. 거부될 때 아무것도 남지 않아야 하기 때문입니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0157`](/reference/errors/03-slot/#quad0157) | `element`가 nil일 때 |
| [`Quad0020`](/reference/errors/02-dispatch-bookkeeping/#quad0020) | `inst`가 nil일 때 |
| [`Quad0159`](/reference/errors/03-slot/#quad0159) | `k`가 nil일 때 |
| [`Quad0156`](/reference/errors/03-slot/#quad0156) | 다른 자리가 이미 쥔 값일 때 |

---

## `q.Bookkeeping.releaseOwner(element, ownerKey)`

`claimOwnerAt`으로 등록한 자리를 풉니다.

```luau
releaseOwner: (element: any, ownerKey: any) -> ()
```

| 인자 | 설명 |
|---|---|
| `element` | 풀 값 |
| `ownerKey` | `claimOwnerAt`에 넘긴 `inst` |

아무것도 돌려주지 않습니다.

- retractor에서, 부기를 푸는 `setEmpty`까지 끝낸 마지막에 부릅니다. quad의 핸들러가 이 순서입니다.
- 그 `ownerKey`가 쥔 값이 아니면, 기록이 깨진 것이므로 던집니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0161`](/reference/errors/03-slot/#quad0161) | `element`가 nil일 때 |
| [`Quad0020`](/reference/errors/02-dispatch-bookkeeping/#quad0020) | `ownerKey`가 nil일 때 |
| [`Quad0163`](/reference/errors/03-slot/#quad0163) | 그 `ownerKey`가 쥔 값이 아닐 때 |

---

## 예제 — 커스텀 값 타입 하나 붙이기

문자 키에 놓이는 값 타입 하나와, 그 값을 맡을 핸들러를 등록합니다. 값을 직접 `q.Dispatch.process`로 놓아 retractor가 불리는 순서를 봅니다.

```luau
-- 이 확장이 다루는 값
local function LogValue(text: string)
	return table.freeze({ __logValue = text })
end

q.Dispatch.addHandler({
	name = "LogValueHandler",
	keyType = "string", -- 문자 키에서만 후보가 된다
	isHandlable = function(_inst: any, key: any, value: any): boolean
		return type(key) == "string" and type(value) == "table" and (value :: any).__logValue ~= nil
	end,
	priority = q.Dispatch.HANDLER_PRIORITY_NORMAL,
	process = function(_inst: any, key: any, value: any, _index: number)
		print(`mount {key} = {(value :: any).__logValue}`)
		return function(_nextValue: any?, retracting: boolean)
			print(`unmount {key} (retracting = {tostring(retracting)})`)
		end
	end,
})

const frame = q.Elem "Frame" {}
q.Dispatch.process(frame, "Note", LogValue("hello"), 1)
--> mount Note = hello
q.Dispatch.process(frame, "Note", LogValue("world"), 1)
--> unmount Note (retracting = false)
--> mount Note = world
q.Dispatch.retractFrom(frame, "Note", 1)
--> unmount Note (retracting = true)
```

- 원소를 `Destroy`하면 retractor는 불리지 않습니다.
- 이 자리에 놓인 `State`가 `q.None`을 내면, `unmount Note (retracting = true)` 뒤에 `Quad0076`이 납니다. 이 예제의 `isHandlable`이 nil을 받지 않기 때문입니다([nil 값](#qdispatchprocessinst-key-value-index)).

**숫자 키 자리를 맡는 핸들러라면**

`process`와 retractor에서 자리를 등록하고 풉니다.

| 경우 | `process`에서 | retractor에서 |
|---|---|---|
| 원소 하나를 놓을 때 | `claimOwnerAt(value, inst, key)`, `setOffsetSource(inst, key, 오프셋소스)`, `setLength(inst, key, 1)` 순서 | `setEmpty(inst, key)`, `releaseOwner(value, inst)` 순서 |
| 아무것도 놓지 않을 때 | `setEmpty(inst, key)` | |

모두 `q.Bookkeeping`의 함수입니다.

---

## 한계와 주의

- `process`와 retractor에서 던지지 않습니다. 디스패치는 둘을 pcall로 감싸지 않고, 던진 뒤의 기록이 맞는다고 약속하지 않습니다.
- 던진 뒤 그 자리는 철거로도 되돌릴 수 없으니, 원소를 새로 만듭니다.
- 한 키를 바꾸거나 치울 때마다 같은 에러가 되풀이되면, 그 자리의 retractor가 던지고 있지 않은지 봅니다.
- retractor 안에서 같은 `(inst, key)`에 `retractFrom`을 다시 부르지 않습니다. 정의되지 않은 동작이고, `Quad0071`이 나면 이것을 봅니다.
- `keyType`을 잘못 선언하면 등록은 통과하고 조용히 빠집니다([Handler 레코드](#handler-레코드)).
- 동률의 순서는 정의되지 않습니다. 진단은 `q.debug`가 켜져 있을 때만 나옵니다([우선순위 밴드](#우선순위-밴드)).
- `isHandlable`은 부작용 없이 순수해야 합니다. `debugOnly` 핸들러의 진단 경고만 예외입니다.
- 원소가 `Destroy`로 사라질 때 retractor는 불리지 않습니다. 정리가 아니라 메모리 해제이고, 체인과 retractor와 구독은 원소와 함께 수거됩니다.

**파괴된 인스턴스에 `process`나 `drive`를 부르지 않습니다**

공개 `q.Dispatch.process`와 `drive`는 입구에서 인스턴스가 살아 있는지 보지 않습니다. 파괴된 인스턴스에 부르면 핸들러가 모두 성공한 것처럼 돌고, 결과는 정의되지 않습니다.

- 사용자 코드는 이 경로에 닿지 않습니다. 인스턴스가 죽으면 그 자리의 구독이 함께 풀려, 그 뒤의 `Set`은 아무것도 건드리지 않습니다.
- 확장을 만드는 쪽이 이 함수들을 직접 부를 때만 해당합니다. 부르기 전에 [`q.Backend.isClaimed`](/reference/core/10-lifetime-sentinels/#qbackendisclaimedinst)로 살아 있는지 확인합니다.
- 파괴된 부모 아래에 자식이 새로 생기거나, 끊기지 않는 연결이 남으면, 파괴된 인스턴스에 이 함수들을 부르지 않았는지 봅니다. `q.debug`를 켜면 quad가 맡지 않은 인스턴스에 `process`를 부를 때 진단 한 줄이 나옵니다.

---

## 관련

- [백엔드 프로바이더 규약](/reference/extend/01-backend-provider-contract/): 핸들러가 부르는 주입 op(`native*`, 생명주기)의 계약
- [core/10 생명주기와 센티널](/reference/core/10-lifetime-sentinels/): retractor 자리에 돌려주는 `q.Void`, 값 자리의 `q.None`
- [sugar/06 Blocker](/reference/sugar/06-blocker/): 배치에 쓰이는 `Blocker`
- [시작하기 21장](/getting-started/21-handlers/): 핸들러가 자리를 맡는 모습을 처음 보는 곳
- [Quadnomicon Vol. 8](/quadnomicon/08-extensible-dispatch-engine/): 이 엔진이 왜 이렇게 생겼는가
- [Quadnomicon Vol. 2](/quadnomicon/02-slot-prefix-sum-tree/): Length/Offset 부분합 트리의 설계
