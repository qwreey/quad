---
title: Blocker
description: 값 기반 전파 유보 — On/Off/OffWithoutEmit/Policy와 state:Apply(blocker)
---
알림을 잠시 붙잡아 두는 스위치입니다. 값 여럿을 한 번에 바꿀 때 중간 값이 화면에 새지 않게 하고, 다 바꾼 뒤 한 번만 알립니다.

| 하려는 것 | 항목 |
|---|---|
| 만들고 `State`에 붙이기 | [`q.Blocker()`](#qblocker), [`state:Apply(blocker)`](#stateapplyblocker) |
| 막기 시작하기 | [`blocker:On()`](#blockeron) |
| 풀고 붙잡은 알림 보내기 | [`blocker:Off()`](#blockeroff) |
| 풀고 붙잡은 알림 버리기 | [`blocker:OffWithoutEmit()`](#blockeroffwithoutemit) |
| 지금 막고 있는지 보기 | [`blocker.Blocking`](#blockerblocking) |
| `state:Gate`에 직접 잇기 | [`blocker:Policy(emit)`](#blockerpolicyemit) |

쓰는 법은 [시작하기 19장](/getting-started/19-blocker/)에 있습니다. `Blocker`는 [`state:Gate(setup)`](/reference/core/03-state/#stategatesetup) 위에서 돕니다. 붙잡힌 알림이 어떻게 나가는지는 그쪽을 봅니다.

이 쪽의 항목: [`q.Blocker()`](#qblocker) · [`blocker.Blocking`](#blockerblocking) · [`blocker:On()`](#blockeron) · [`blocker:Off()`](#blockeroff) · [`blocker:OffWithoutEmit()`](#blockeroffwithoutemit) · [`blocker:Policy(emit)`](#blockerpolicyemit) · [`state:Apply(blocker)`](#stateapplyblocker)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## `q.Blocker()`

꺼진 `Blocker`를 새로 만듭니다.

```luau
Blocker: () -> Blocker
```

`Blocking`이 `false`인 `Blocker`를 돌려줍니다. [`state:Apply(blocker)`](#stateapplyblocker)로 `State`에 붙여야 효과가 있습니다.

**동작**

- 한 `Blocker`를 여러 `State`에 붙일 수 있습니다. `:Off()` 한 번이 붙인 곳을 모두 풉니다.
- 붙인 `State`를 놓으면 `Blocker`가 그것을 붙잡아 두지 않습니다.
- `print(blocker)`는 `Blocker(on)`이나 `Blocker(off)`로 찍힙니다.

**하면 안 되는 것**

- 값 둘이 합쳐지는 화면이면, 원천마다 붙이지 않습니다. 합쳐진 뒤 한 곳에 붙입니다. 원천마다 붙이면 끌 때 붙인 곳마다 알림이 하나씩 나가 화면이 여러 번 쓰입니다.

원천마다 붙이는 것은 서로 다른 화면을 한 스위치로 묶을 때 씁니다.

**예시**

```luau
const hp = q.Source(100)
const mp = q.Source(50)
const blocker = q.Blocker()

const shownHp: q.State<number> = hp:Apply(blocker)
const shownMp: q.State<number> = mp:Apply(blocker)

local calls = 0
shownHp:Observer(function()
	calls += 1
end):Subscribe()
shownMp:Observer(function()
	calls += 1
end):Subscribe()
calls = 0

blocker:On()
hp:Set(80)
mp:Set(40)
print(calls) --> 0
blocker:Off()
print(calls) --> 2
```

`:Off()`가 붙인 두 곳에 알림을 하나씩 보내, `Observer`가 하나씩 불렸습니다. 어느 쪽이 먼저 불리는지는 정해져 있지 않습니다.

**더 알고 싶다면** — 합쳐진 뒤 한 곳에 붙이는 모양은 [시작하기 19장](/getting-started/19-blocker/) 2절

---

## `blocker.Blocking`

지금 막고 있으면 `true`입니다.

```luau
read Blocking: boolean
```

**동작**

- 켠 횟수를 세지 않습니다. `:On()`을 두 번 불러도 `:Off()` 한 번에 풀립니다.
- 붙잡아 둔 알림이 있는지는 이 필드로 알 수 없습니다. 그것은 게이트의 `emit(commit)`이 돌려주는 값으로만 압니다([`state:Gate`](/reference/core/03-state/#stategatesetup)).

**하면 안 되는 것**

- 같은 `Blocker`로 막는 구간을 겹치지 않습니다. 안쪽 구간이 `:Off()`를 부르면 바깥 구간이 끝나기 전에 풀립니다. 구간마다 `Blocker`를 따로 만듭니다.

**`--!strict`에서**

한 함수 안에서 `blocker.Blocking == false`를 비교하고 `blocker:On()`을 부른 뒤 다시 `blocker.Blocking == true`를 비교하면, 타입 검사기가 둘째 비교에 `Cannot compare unrelated types`를 냅니다. 앞 비교의 값을 기억해 두기 때문이고, 실행 중의 값은 맞습니다. 다시 읽을 때는 `local function blocking(b) return b.Blocking end`처럼 함수를 거칩니다. [`observer.Subscribed`](/reference/core/05-observer-effect/#observersubscribed)도 같습니다.

---

## `blocker:On()`

막기 시작합니다.

```luau
On: (self: Blocker) -> Blocker
```

자기 자신을 돌려줍니다.

**동작**

- 이 뒤로 붙인 곳에 오는 알림은 `:Off()`까지 붙잡힙니다.
- 값은 막지 않습니다. 막는 동안에도 `:Get()`은 최신 값을 돌려줍니다.

**예시**

```luau
const hp = q.Source(100)
const blocker = q.Blocker()
const shown: q.State<number> = hp:Apply(blocker)

blocker:On()
hp:Set(80)
print(blocker.Blocking, shown:Get()) --> true 80
blocker:Off()
```

---

## `blocker:Off()`

막기를 풀고, 붙인 곳마다 붙잡아 둔 알림을 한 번씩 보냅니다.

```luau
Off: (self: Blocker) -> Blocker
```

자기 자신을 돌려줍니다.

**동작**

- 붙인 곳마다 알림이 한 번 나갑니다. 붙잡아 둔 것이 없는 곳에서는 아무 일도 없습니다.
- 알림을 받은 쪽이 그 자리에서 이 `Blocker`를 다시 켜면, 거기서 멈춥니다. 아직 알림을 보내지 않은 곳은 다음 `:Off()`까지 붙잡아 둡니다.

**하면 안 되는 것**

- 알림 횟수에 기대지 않습니다. 값에 기댑니다. 붙인 곳 둘 아래에서 합쳐지는 `Effect`나 `State`는 한 번의 `:Off()`에 한 번 불릴 수도, 두 번 불릴 수도 있습니다. 값은 언제나 최신입니다.
- 푸는 도중 알림을 받은 쪽이 에러를 낸 뒤의 상태에 기대지 않습니다.

**예시**

```luau
const hp = q.Source(100)
const blocker = q.Blocker()
const shown: q.State<number> = hp:Apply(blocker)
shown:Observer(function(target)
	print("hp:", target:Get())
end):Subscribe()
--> hp: 100

blocker:On()
hp:Set(80)
hp:Set(60)
blocker:Off()
--> hp: 60
```

---

## `blocker:OffWithoutEmit()`

막기를 풀고, 붙잡아 둔 알림은 버립니다.

```luau
OffWithoutEmit: (self: Blocker) -> Blocker
```

자기 자신을 돌려줍니다.

**동작**

- 버린 뒤에도 `:Get()`은 최신 값을 돌려줍니다.
- 그 뒤로 오는 알림은 평소처럼 나갑니다.

**하면 안 되는 것**

- 막는 동안 `State<State<T>>`의 바깥 값을 바꾸고 `:OffWithoutEmit()`으로 풀지 않습니다. 그 값을 꽂은 자리가 다음 알림까지 옛 안쪽 값을 따를 수 있습니다. 화면이 `:Get()`과 다른 값을 보이면 이것을 확인합니다.

**예시**

```luau
const hp = q.Source(100)
const blocker = q.Blocker()
const shown: q.State<number> = hp:Apply(blocker)
shown:Observer(function(target)
	print("hp:", target:Get())
end):Subscribe()
--> hp: 100

blocker:On()
hp:Set(80)
blocker:OffWithoutEmit()
-- 알림은 나가지 않는다
print(shown:Get()) --> 80
```

---

## `blocker:Policy(emit)`

이 `Blocker`를 [`state:Gate(setup)`](/reference/core/03-state/#stategatesetup)에 직접 이을 때 씁니다.

```luau
Policy: (self: Blocker, emit: GateEmit) -> () -> ()

export type GateEmit = (commit: boolean?) -> boolean
```

| 인자 | 설명 |
|---|---|
| `emit` | `:Gate`가 `setup`에 넘겨준 함수 |

`setup`이 돌려줄 함수를 돌려줍니다.

**동작**

- [`state:Apply(blocker)`](#stateapplyblocker)가 하는 일이 이것입니다. 따로 짤 일이 없으면 `:Apply`를 씁니다.
- 부르는 그 자리에서 이 `Blocker`에 등록됩니다. 돌려받은 함수를 놓으면 등록도 사라집니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0017`](/reference/errors/01-core-reactive/#quad0017) | `emit`이 함수가 아닐 때 |

**예시**

```luau
const hp = q.Source(100)
const blocker = q.Blocker()

-- hp:Apply(blocker)와 같다
const gated: q.State<number> = hp:Gate(function(emit)
	return blocker:Policy(emit)
end)
print(gated:Get()) --> 100
```

---

## `state:Apply(blocker)`

`State`에 `Blocker`를 붙인 새 `State<T>`를 만듭니다.

```luau skip
state:Apply(blocker)
-- 아래와 같다
state:Gate(function(emit)
	return blocker:Policy(emit)
end)
```

| 인자 | 설명 |
|---|---|
| `blocker` | 붙일 `Blocker` |

값이 같은 `State<T>`를 돌려줍니다. 화면에는 돌려받은 것을 꽂습니다.

**`--!strict`에서**

돌려받는 타입이 `any`입니다. 받는 줄에 `const gated: q.State<number> = hp:Apply(blocker)`처럼 타입을 적습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0018`](/reference/errors/01-core-reactive/#quad0018) | `:Apply`를 부른 것이 `State`가 아닐 때 |

**예시**

```luau
const hp = q.Source(100)
const blocker = q.Blocker()
const gated: q.State<number> = hp:Apply(blocker)
print(q.isState(gated), gated:Get()) --> true 100
```

**더 알고 싶다면** — [`state:Apply(factory)`](/reference/core/03-state/#stateapplyfactory), 스크롤 이벤트를 `Blocker`로 접는 예는 [실전 레시피 03](/how-to/03-long-lists-and-windowing/)
