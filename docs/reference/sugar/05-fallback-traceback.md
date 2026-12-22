---
title: "Fallback / Traceback"
description: "컴포넌트 에러 격리 경계 — 시그니처, err: any 계약, 회수되지 않는 부분 트리"
---
# Fallback / Traceback

컴포넌트 함수 하나를 감쌉니다. 그 안에서 에러가 나도 부르는 쪽으로 번지지 않고, 대신 만든 결과를 돌려줍니다.

| | `onError`가 받는 것 |
|---|---|
| `q.Fallback` | 던진 값 |
| `q.Traceback` | 던진 값과 던진 자리의 트레이스백 |

quad-base에 있어 백엔드 없이도 씁니다.

이 쪽의 항목: [공통 계약](#공통-계약) · [`q.Fallback(base, onError)`](#qfallbackbase-onerror) · [`q.Traceback(base, onError)`](#qtracebackbase-onerror)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## 공통 계약

둘 다 `base`와 같은 인자를 받는 함수를 돌려줍니다.

**돌려받은 함수가 돌려주는 것**

- `base`가 끝까지 돌면 그 결과를 그대로 돌려줍니다.
- `base`가 에러를 내면 `onError`가 돌려준 것을 돌려줍니다.
- 결과 타입은 `Ok | Err`입니다. `base`와 `onError`의 결과를 같은 타입으로 맞춰 두면 부르는 쪽이 간단해집니다.
- 값은 하나만 돌려줍니다. `base`가 여러 값을 돌려줘도 첫 값만 남습니다.

**`onError`가 받는 `err`**

`err`의 타입은 `any`입니다. `error()`는 아무 값이나 던질 수 있고, quad는 던진 값을 고치지 않습니다.

| 던진 것 | `err` |
|---|---|
| 테이블 | 그 테이블 그대로 |
| `error("msg")` | Luau가 붙인 위치가 앞에 붙은 문자열 |
| `error("msg", 0)` | 위치가 붙지 않은 문자열 |

문자열이라고 가정하지 않습니다.

**하면 안 되는 것**

이 경계는 에러가 나기 전까지 만들어진 것을 치우지 않습니다. 대신 만든 UI를 띄워도 그것들은 남습니다.

- 경계 안에서 에러가 난 인스턴스와 `Slot`을 계속 쓰지 않습니다. 대신 보일 UI는 새 인스턴스로 만듭니다.
- 경계 밖에서 만들어 안으로 넘긴 `Ref`, `PreRef`, `PostRef`를 다시 쓰지 않습니다. 새로 만들어 넘깁니다.

| 다시 쓴 것 | 보이는 것 |
|---|---|
| 에러 전에 자리에 놓였던 `Ref`, `PreRef`, `PostRef`를 다른 요소에 놓음 | [`Quad0232`](../errors/06-module-backend.md#quad0232) |
| 에러가 난 요소에 놓였던 `PostRef` | 불리지 않고 다 쓴 것이 됩니다([`Quad0069`](../errors/02-dispatch-bookkeeping.md#quad0069)). |

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0099`](../errors/09-sugar.md#quad0099) | `base`가 함수가 아닐 때 |
| [`Quad0100`](../errors/09-sugar.md#quad0100) | `onError`가 함수가 아닐 때 |

둘 다 감싸는 그 줄에서 납니다.

---

## `q.Fallback(base, onError)`

`base`가 에러를 내면 `onError(err)`가 돌려준 것을 대신 돌려주는 함수를 만듭니다.

```luau
Fallback: <Ok, Err, A...>(base: (A...) -> Ok, onError: (err: any) -> Err) -> (A...) -> Ok | Err
```

| 인자 | 설명 |
|---|---|
| `base` | 감쌀 함수. 보통 컴포넌트입니다. |
| `onError` | 에러가 났을 때 대신 돌려줄 것을 만드는 함수 |

`base`와 같은 인자를 받는 함수를 돌려줍니다. 트레이스백은 받지 않습니다. 필요하면 [`q.Traceback`](#qtracebackbase-onerror)을 씁니다.

**예시**

```luau
local function Risky(n: number): string
	if n < 0 then
		error({ code = "negative" })
	end
	return `값 {n}`
end

const SafeRisky = q.Fallback(Risky, function(err: any): string
	return `실패: {err.code}`
end)

print(SafeRisky(3)) --> 값 3
print(SafeRisky(-1)) --> 실패: negative
```

**더 알고 싶다면** — [실전 레시피 09](../../how-to/09-overlays-modal-toast.md)의 에러 모달

---

## `q.Traceback(base, onError)`

`base`가 에러를 내면 `onError(err, trace)`가 돌려준 것을 대신 돌려주는 함수를 만듭니다.

```luau
Traceback: <Ok, Err, A...>(base: (A...) -> Ok, onError: (err: any, trace: string) -> Err) -> (A...) -> Ok | Err
```

| 인자 | 설명 |
|---|---|
| `base` | 감쌀 함수. 보통 컴포넌트입니다. |
| `onError` | 던진 값과 트레이스백을 받아, 대신 돌려줄 것을 만드는 함수 |

`base`와 같은 인자를 받는 함수를 돌려줍니다.

**`trace`**

- 늘 문자열입니다.
- 에러를 던진 자리에서 뜬 트레이스백입니다. 그래서 던진 줄까지 담깁니다.
- 에러가 나지 않으면 트레이스백을 뜨지 않습니다.

**예시**

```luau
local function ProfileCard(props: { Name: string }): Instance
	return q.Elem "TextLabel" { Text = props.Name }
end

const SafeProfileCard = q.Traceback(ProfileCard, function(err: any, trace: string): Instance
	warn("ProfileCard 실패:", err, trace)
	return q.Elem "TextLabel" { Text = "프로필을 불러올 수 없습니다." }
end)

const card: Instance = SafeProfileCard({ Name = "q" })
print(card.Name) --> TextLabel

const broken = q.Traceback(function(): Instance
	error("깨짐")
end, function(err: any, trace: string): Instance
	print("trace는 문자열:", type(trace) == "string")
	return q.Elem "Frame" {}
end)
broken()
--> trace는 문자열: true
```

**더 알고 싶다면** — 에러가 가리키는 줄을 읽는 법은 [실전 레시피 10](../../how-to/10-debugging-and-troubleshooting.md), 이 경계가 메시지를 고치지 않는 까닭은 [Quadnomicon Vol. 11](../../quadnomicon/11-static-grepability-and-error-architecture.md)
