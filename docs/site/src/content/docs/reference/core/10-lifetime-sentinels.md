---
title: 생명주기와 센티널
description: None/Detach/KeyGone/Void 센티널, q.dispose, 매퍼 루트, 그리고 quad-base가 백엔드의 hold op 위에 조립하는 생명주기 프리미티브 넷
---
이 쪽은 세 가지를 모읍니다.

| 무엇 | 항목 |
|---|---|
| 값이 아니라 뜻을 나르는 상수(센티널) | [`q.None`](#qnone), [`q.Detach`](#qdetach), [`q.KeyGone`](#qkeygone), [`q.MapperRoot`](#qmapperroot), [`q.Void`](#qvoid) |
| quad가 관리하는 값을 파괴하기 | [`q.dispose(value)`](#qdisposevalue) |
| 값의 수명을 인스턴스에 묶고 물어보기 | [`q.Backend.bindLifetime`](#qbackendbindlifetimeinst-value), [`unbindLifetime`](#qbackendunbindlifetimevalue), [`canBound`](#qbackendcanboundvalue), [`canExecute`](#qbackendcanexecutevalue), [`isClaimed`](#qbackendisclaimedinst) |

`q.Backend`에는 설치된 백엔드에 따라 답이 달라지는 함수들이 있습니다. 대부분은 백엔드가 넣고 quad가 부르는 것이라 앱 코드가 부를 일이 없습니다. 이 쪽의 다섯은 앱 코드에서 불러도 됩니다. 전체 목록은 [백엔드 프로바이더 계약](/reference/extend/01-backend-provider-contract/#1-아키텍처-개요-base와-provider의-분리)에 있습니다.

센티널은 같은 값인지로만 판정합니다(`v == q.None`). 타입에 붙은 `__quadNone` 같은 필드는 타입에만 있으니 읽지 않습니다.

이 쪽의 항목: [q.None](#qnone) · [q.Detach](#qdetach) · [q.KeyGone](#qkeygone) · [q.Void](#qvoid) · [q.dispose(value)](#qdisposevalue) · [q.MapperRoot](#qmapperroot) · [q.Backend.bindLifetime(inst, value)](#qbackendbindlifetimeinst-value) · [q.Backend.unbindLifetime(value)](#qbackendunbindlifetimevalue) · [q.Backend.canBound(value)](#qbackendcanboundvalue) · [q.Backend.canExecute(value)](#qbackendcanexecutevalue) · [q.Backend.isClaimed(inst)](#qbackendisclaimedinst)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## `q.None`

"일부러 비워 둔 자리"를 뜻하는 값입니다.

```luau
None: None

export type None = { read __quadNone: true }
```

**동작**

- nil과 달리 실제로 있는 값입니다. 숫자 키 자리에 놓아도 구멍을 만들지 않아, 뒤에 놓인 것이 사라지지 않습니다.
- 그래서 있을 수도 없을 수도 있는 자식이나 Modifier를 `props.Modifier or q.None`처럼 놓습니다.
- 숫자 키 자리에 놓으면 아무 일도 하지 않습니다.
- 문자 키의 값으로 적으면 그 키를 맡은 핸들러가 nil을 받습니다. nil을 어떻게 다룰지는 그 핸들러가 정합니다.
- `tostring(q.None)`은 `"None"`입니다.
- 같은 quad-base 사본에서는 모든 모듈 인스턴스가 같은 `q.None`을 씁니다.

판정하는 `q.isNone`은 없습니다. `v == q.None`으로 비교합니다.

**예시**

```luau
local function Card(props: { Title: string, Modifier: any? }): Frame
	return q.Elem "Frame" {
		props.Modifier or q.None, -- nil을 놓으면 뒤의 자식이 사라진다
		q.Elem "TextLabel" { Text = props.Title },
	}
end

const card = Card { Title = "안녕" }
print(#card:GetChildren()) --> 1
print(tostring(q.None)) --> None
```

---

## `q.Detach`

`Slot:List`나 `Slot:Single`의 `updateFn`이 돌려주어, 원소를 파괴하지 않고 떼어 두게 합니다.

```luau
Detach: Detach

export type Detach = { read __quadDetach: true }
```

**`updateFn`이 돌려준 것에 따라**

| 돌려준 것 | 원소는 |
|---|---|
| `q.Detach` | 트리에서 빠지지만 파괴되지 않습니다. 같은 키가 다시 나오면 `ctx.Prev`로 돌아옵니다. |
| nil, `q.None` | 파괴됩니다. |
| 원소 | 그 자리에 놓입니다. |

`OwnsElements = false`인 `Slot`에서는 떼어 둔 것을 들고 있지 않습니다.

**하면 안 되는 것**

- 값 자리에 놓지 않습니다. `updateFn`이 돌려주는 데만 씁니다.

**더 알고 싶다면** — [Slot의 `q.Detach`](/reference/core/06-slot/#qdetach), [시작하기 15장](/getting-started/15-lists/)

---

## `q.KeyGone`

데이터에서 사라진 키를 어떻게 할지 물을 때 `updateFn`의 `ctx.Item`으로 오는 값입니다.

```luau
KeyGone: KeyGone

export type KeyGone = { read __quadKeyGone: true }
```

지난번에 있던 키가 이번 데이터에 없으면, `updateFn`이 그 키로 한 번 더 불립니다. 이때 `ctx.Item`은 `q.KeyGone`이고 `ctx.Index`는 `0`입니다.

이 호출에서 돌려줄 수 있는 것은 둘입니다.

| 돌려준 것 | 원소는 |
|---|---|
| nil, `q.None` | 파괴됩니다. |
| `q.Detach` | 떼어 둡니다. |

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0147`](/reference/errors/03-slot/#quad0147) | 이 호출에서 원소를 돌려줄 때 |

**더 알고 싶다면** — [Slot의 `q.KeyGone`](/reference/core/06-slot/#qkeygone)

---

## `q.Void`

아무것도 하지 않는 함수입니다.

```luau
Void: (...any) -> ()
```

**동작**

- 어떤 인자를 받아도 아무것도 하지 않고, 아무것도 돌려주지 않습니다.
- 모든 모듈 인스턴스가 같은 함수를 씁니다. 빈 함수를 매번 새로 만들지 않으려고 씁니다.
- 디스패치 핸들러가 "되돌릴 것이 없다"는 뜻으로 돌려주는 값이 이것입니다. 되돌리는 함수를 생략하면 안 됩니다([디스패치 핸들러 계약](/reference/extend/02-dispatch-handler-contract/)).

**예시**

```luau
print(select("#", q.Void(1, 2, 3))) --> 0
```

---

## `q.dispose(value)`

quad가 관리하는 값을 파괴합니다.

```luau
dispose: (value: any) -> ()
```

| 인자 | 설명 |
|---|---|
| `value` | 파괴할 것. `Slot`이거나, 백엔드가 요소로 치는 값입니다. |

아무것도 돌려주지 않습니다.

**동작**

- `Slot`이면 그 아래를 모두 파괴합니다.
- 요소면 백엔드의 방법으로 파괴합니다.
- quad가 만든 값인지는 보지 않습니다. 어느 자리에도 놓이지 않은 `Instance.new`나 `:Clone()`의 결과도 파괴합니다.

**하면 안 되는 것**

어딘가에 놓인 값은 먼저 그 자리에서 뺍니다.

| 놓인 곳 | 빼는 법 |
|---|---|
| 손으로 채우는 `Slot` | `:Extract`나 `:Remove` |
| `Slot:List` | 데이터에서 그 키를 지웁니다. |
| `State`가 쥔 숫자 키 자리 | 그 `State`를 `:Set(nil)`. `Source`면 [`:SetAndDispose(v)`](/reference/core/02-source/#sourcesetanddisposev)가 빼고 파괴하기를 한 번에 합니다. |
| 문자 키 줄임말로 만든 자식 | 그 키를 nil로. 자식도 함께 파괴됩니다. |

- 다른 모듈 인스턴스의 자리에 놓인 값을 이 모듈의 `q.dispose`에 넘기지 않습니다. 막지 않지만 정의되지 않은 동작입니다.
- 부모를 quad 밖에서 `inst:Destroy()`했으면, 그 아래 있던 값은 함께 파괴되어 다시 쓸 수 없습니다. 살려 둘 값은 파괴 전에 `:Extract`로 뺍니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0178`](/reference/errors/03-slot/#quad0178) | `value`가 nil일 때 |
| [`Quad0179`](/reference/errors/03-slot/#quad0179) | 아직 어딘가에 놓여 있을 때 |
| [`Quad0180`](/reference/errors/03-slot/#quad0180) | `Slot`도 아니고 이 백엔드의 요소도 아닐 때 |
| [`Quad0108`](/reference/errors/06-module-backend/#quad0108) | 백엔드를 설치하지 않은 모듈에서 부를 때 |

**예시**

```luau
const slot = q.Slot()
const child = q.Elem "Frame" {}
slot:Add(child)

print((pcall(q.dispose, child))) --> false
-- 아직 slot에 놓여 있어 Quad0179가 난다
slot:Extract(1) -- 파괴하지 않고 자리에서 뺀다
q.dispose(child)
print(q.Backend.isClaimed(child)) --> false
```

**더 알고 싶다면** — [Slot의 `q.dispose`](/reference/core/06-slot/#qdisposevalue)

---

## `q.MapperRoot`

`Claim`의 매퍼에서 "이것이 맨 위 인스턴스"를 뜻하는 키입니다.

```luau
MapperRoot: MapperRoot

export type MapperRoot = { read __quadMapperRoot: true }
```

맨 위 매퍼의 키 자리에 적습니다. `q.Mapper "Frame" (q.MapperRoot) { … }`처럼 씁니다. 타입이 붙지 않은 매퍼는 [`q.Raw.Mapper`](/reference/core/01-quad-module/#qraw)로 만듭니다.

**더 알고 싶다면** — [Claim과 Mapper](/reference/roblox/04-claim-mapper/)

---

## `q.Backend.bindLifetime(inst, value)`

값의 수명을 요소의 수명에 묶습니다. 요소가 파괴되면 묶인 값도 함께 수거되고, 그 뒤로 불리지 않습니다.

```luau
bindLifetime: (inst: any, value: any) -> ()
```

| 인자 | 설명 |
|---|---|
| `inst` | 묶을 요소 |
| `value` | 묶을 값. 테이블, 함수, userdata여야 합니다. |

아무것도 돌려주지 않습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0102`](/reference/errors/06-module-backend/#quad0102) | `inst`가 nil일 때 |
| [`Quad0103`](/reference/errors/06-module-backend/#quad0103) | `value`가 nil일 때 |
| [`Quad0265`](/reference/errors/06-module-backend/#quad0265) | `value`가 숫자, 문자열, 불리언, buffer, thread일 때 |
| [`Quad0232`](/reference/errors/06-module-backend/#quad0232) | `value`가 이미 다른 요소에 묶여 있을 때 |
| [`Quad0108`](/reference/errors/06-module-backend/#quad0108) | 백엔드를 설치하지 않은 모듈에서 부를 때 |

`Quad0108`은 백엔드가 넣어야 하는 다른 함수들도 같은 모양으로 냅니다. 메시지의 이름 자리만 바뀝니다. 각 함수가 지킬 것은 [백엔드 프로바이더 계약](/reference/extend/01-backend-provider-contract/)에 있습니다.

**예시**

```luau
const host = q.Elem "Frame" {}
const value = {}
q.Backend.bindLifetime(host, value)
print(q.Backend.canBound(value)) --> false
```

---

## `q.Backend.unbindLifetime(value)`

묶인 값을 요소가 파괴되기 전에 풉니다.

```luau
unbindLifetime: (value: any) -> ()
```

| 인자 | 설명 |
|---|---|
| `value` | 풀 값 |

아무것도 돌려주지 않습니다.

**동작**

- 묶여 있지 않은 값이면 아무것도 하지 않습니다.
- `Effect`를 풀 때 뒤처리는 부르지 않습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0105`](/reference/errors/06-module-backend/#quad0105) | `value`가 nil일 때 |
| [`Quad0265`](/reference/errors/06-module-backend/#quad0265) | `value`가 숫자, 문자열 같은 원시값일 때 |
| [`Quad0108`](/reference/errors/06-module-backend/#quad0108) | 백엔드를 설치하지 않은 모듈에서 부를 때 |

**예시**

```luau
const host = q.Elem "Frame" {}
const value = {}
q.Backend.bindLifetime(host, value)
q.Backend.unbindLifetime(value)
print(q.Backend.canBound(value)) --> true
```

---

## `q.Backend.canBound(value)`

이 값을 지금 묶어도 되는지 묻습니다. 어디에도 묶여 있지 않으면 `true`입니다.

```luau
canBound: (value: any) -> boolean
```

`canBound(v)`는 언제나 `not canExecute(v)`와 같습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0108`](/reference/errors/06-module-backend/#quad0108) | 백엔드를 설치하지 않은 모듈에서 부를 때 |

---

## `q.Backend.canExecute(value)`

이 값이 지금 불려도 되는지 묻습니다.

```luau
canExecute: (value: any) -> boolean
```

`Observer`나 `Effect`가 아래 둘 중 하나일 때 `true`입니다.

- 살아 있는 인스턴스에 놓여 있을 때
- `:Subscribe()`나 `:WeakSubscribe()`로 구독 중일 때

**쓰는 자리**

`Effect`의 `fn`이 이벤트 연결이나 지연 실행을 걸어 둔 콜백 안에서 씁니다. 그 콜백은 놓인 인스턴스가 파괴된 뒤, 뒤처리가 연결을 끊기 전에 한 번 더 불릴 수 있습니다. Roblox의 기본 Deferred 시그널에서 그런 틈이 생깁니다. 콜백 첫 줄에서 `q.Backend.canExecute(self)`를 물어 `false`면 그 호출을 건너뜁니다.

**하면 안 되는 것**

- `fn` 안에서 묻지 않습니다. 만드는 자리의 첫 호출은 아직 놓이거나 구독되기 전이라 늘 `false`입니다.
- "아직 놓이기 전"과 "이미 파괴됨"을 가리는 데 쓰지 않습니다. 둘 다 `false`입니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0108`](/reference/errors/06-module-backend/#quad0108) | 백엔드를 설치하지 않은 모듈에서 부를 때 |

**예시**

```luau
local handle: q.Effect? = nil
const frame = q.Elem "Frame" {
	q.Effect(function(self)
		handle = self
		print("fn 안:", q.Backend.canExecute(self))
		-- 연결한 콜백이라면 첫 줄에서
		-- if not q.Backend.canExecute(self) then return end
	end),
}
--> fn 안: false

print(q.Backend.canExecute(handle)) --> true
frame:Destroy()
print(q.Backend.canExecute(handle)) --> false
```

---

## `q.Backend.isClaimed(inst)`

이 인스턴스가 quad의 손에 있고 지금 살아 있는지 묻습니다.

```luau
isClaimed: (inst: any) -> boolean
```

| `inst` | 돌려주는 것 |
|---|---|
| `q.Elem`이 만들었거나 `q.Claim`이 넘겨받은, 살아 있는 인스턴스 | `true` |
| quad 밖에서 만든 인스턴스 | `false` |
| `q.dispose`나 `Slot`이 파괴한 인스턴스 | 그 즉시 `false` |
| quad 밖에서 `inst:Destroy()`한 인스턴스 | Roblox 백엔드에서는 그 즉시 `false` |
| 인스턴스가 아닌 값 | `false` |

에러를 내지 않습니다.

**쓰는 자리**

인스턴스가 살아 있는지 알아야 하는데, 파괴 알림이 오는 순서에 기댈 수 없을 때 씁니다. Deferred 시그널에서는 자식의 파괴 처리가 부모의 `OnDestroyed`보다 먼저 돌 수 있습니다. 그때 자식 쪽 정리 코드는 `q.Backend.isClaimed(layer)`로 부모가 살아 있는지 묻습니다.

**하면 안 되는 것**

- quad 밖의 파괴를 바로 알려 주지 못하는 엔진의 백엔드에서는, quad가 만든 인스턴스를 `inst:Destroy()`로 파괴하지 않습니다. `q.dispose`를 씁니다.

**예시**

```luau
const made = q.Elem "Frame" {}
const outside = Instance.new("Frame")
print(q.Backend.isClaimed(made), q.Backend.isClaimed(outside)) --> true false

q.dispose(made)
print(q.Backend.isClaimed(made)) --> false
```

---

## 관련

- [Slot](/reference/core/06-slot/): `q.Detach`와 `q.KeyGone`이 오가는 `Slot:List`와 `Slot:Single`
- [브랜드 술어](/reference/core/11-predicates/): 센티널에 술어가 없는 것
- [백엔드 프로바이더 계약](/reference/extend/01-backend-provider-contract/): `q.Backend`의 함수 전체와 계약
- 수명을 묶는 것이 메모리에서 하는 일은 [Quadnomicon Vol. 3](/quadnomicon/03-luau-memory-topology/)
