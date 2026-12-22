---
title: Observer / Effect
description: 값이 바뀔 때 함수를 부르는 둘 — state:Observer(fn)과 q.Effect(fn, ...deps), 지켜보기를 시작하고 끝내는 메서드
---
값이 바뀔 때 함수를 부릅니다. 화면 밖의 일(로그, 소리, 저장)을 할 때 씁니다.

| | 지켜보는 것 | 뒤처리 |
|---|---|---|
| `Observer` | `State<T>` 하나 | 없음 |
| `Effect` | `Source<T>`, `State<T>`, `Ref<T>` 여럿 | 함수가 돌려준 것을 부릅니다 |

쓰는 법은 [시작하기 08장](/getting-started/08-observer-effect/)에 있습니다.

이 쪽의 항목: [`state:Observer(fn)`](#stateobserverfn) · [`observer.Subscribed`](#observersubscribed) · [`observer:Subscribe()`](#observersubscribe) · [`observer:WeakSubscribe()`](#observerweaksubscribe) · [`observer:Unsubscribe()`](#observerunsubscribe) · [`observer:WeakUnsubscribe()`](#observerweakunsubscribe) · [`q.Effect(fn, ...deps)`](#qeffectfn-deps) · [`effect:Rerun()`](#effectrerun) · [`effect:Subscribe()`](#effectsubscribe) · [`effect:WeakSubscribe()`](#effectweaksubscribe) · [`effect:Unsubscribe()`](#effectunsubscribe) · [`effect:WeakUnsubscribe()`](#effectweakunsubscribe)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## 지켜보기를 시작하는 두 방법

만든 직후의 `Observer`와 `Effect`는 아직 값을 지켜보지 않습니다. 둘 중 한 방법으로 시작합니다.

| 방법 | 언제까지 |
|---|---|
| 숫자 키 자리에 놓기 | 그 인스턴스가 파괴될 때까지 |
| `:Subscribe()` 또는 `:WeakSubscribe()` | `:Unsubscribe()` 또는 `:WeakUnsubscribe()`를 부를 때까지 |

화면에 딸린 일은 숫자 키 자리에 놓습니다.

```luau
const hp = q.Source(100)

const label = q.Elem "TextLabel" {
	Text = hp:Compute(function(self: q.StateData<number>)
		return `HP {self:Get()}`
	end),

	hp:Observer(function(target)
		print("hp:", target:Get())
	end),
	q.Effect(function()
		print("effect:", hp:Get())
	end, hp),
}
--> hp: 100
--> effect: 100
```

**하면 안 되는 것**

- 한 `Observer`나 `Effect`에 두 방법을 같이 쓰지 않습니다.
- 문자 키의 값으로 적지 않습니다. 숫자 키 자리에만 놓습니다.
- 인스턴스 여럿이 함께 파괴될 때, 어느 인스턴스의 뒤처리가 먼저 불리는지에 기대지 않습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0230`](/reference/errors/04-ref-observer-effect/#quad0230) | 숫자 키 자리에 놓인 것에 `:Subscribe()`나 `:WeakSubscribe()`를 부를 때 |
| [`Quad0104`](/reference/errors/06-module-backend/#quad0104) | 구독된 것을 숫자 키 자리에 놓을 때 |
| [`Quad0232`](/reference/errors/06-module-backend/#quad0232) | 한 인스턴스에 놓인 것을 다른 인스턴스에 또 놓을 때 |
| [`Quad0068`](/reference/errors/02-dispatch-bookkeeping/#quad0068) | 문자 키의 값으로 적을 때 |

프로바이더를 설치하지 않은 `Quad.NewModule()`에서는 `:Subscribe()`가 [프로바이더가 없다는 에러](/reference/errors/06-module-backend/)를 냅니다.

---

## `state:Observer(fn)`

`State<T>` 하나가 바뀔 때마다 함수를 부릅니다.

```luau
Observer: (self: StateData<T>, fn: ObserverFn<T>?) -> Observer

export type ObserverFn<T> = (targetState: State<T>, self: Observer, emitFrom: (Epoch | EpochSet)?) -> ()
```

| 인자 | 설명 |
|---|---|
| `fn` | 부를 함수. 생략하면 값을 지켜보기만 합니다. |

`fn`이 받는 것은 셋입니다.

| 자리 | 설명 |
|---|---|
| `targetState` | 지켜보는 `State<T>`. 값은 인자로 오지 않으니 `:Get()`으로 읽습니다. |
| `self` | 이 `Observer` |
| `emitFrom` | 이 알림을 낸 곳. 만들 때와 지켜보기를 시작할 때 불리는 호출에서는 nil입니다. |

돌려받은 `Observer`는 [숫자 키 자리에 놓거나 구독해야](#지켜보기를-시작하는-두-방법) 값을 지켜보기 시작합니다.

**`fn`이 불리는 때**

- 만드는 그 자리에서 한 번
- 지켜보기 시작한 뒤로 값이 바뀔 때마다
- 지켜보기 시작하기 전에 값이 바뀌었으면, 시작하는 순간 한 번. 그 사이 몇 번 바뀌었든 한 번입니다.

**Observer는 최종 소비자입니다.** 지켜본 값을 화면 밖으로 내보내는 자리이고, 값을 만들어 되돌려 넣는 자리가 아닙니다.

- `fn`이 다른 값을 `:Set`하는 것은 됩니다.
- `fn`이 지켜보는 값이나 그 값을 만든 소스를 `:Set`하는 것은 정의되지 않은 동작입니다. 값을 고쳐 되써야 하면 [`q.Effect`](#qeffectfn-deps)를 씁니다.

**하면 안 되는 것**

- `fn` 안에서 yield하지 않습니다. 기다려야 하는 일은 따로 띄운 코루틴에서 합니다.
- `fn` 안에서 그 `Observer` 자신을 구독하거나 숫자 키 자리에 놓지 않습니다. 구독을 푸는 것은 됩니다.
- 같은 값을 지켜보는 `Observer`와 `Effect`가 여럿일 때, 불리는 순서에 기대지 않습니다. 순서가 필요하면 함수 하나에서 차례로 부릅니다.

**에러**

`fn`이 에러를 내면 그 `Observer`는 다시 구독하거나 다른 자리에 놓을 수 없습니다. 새로 만듭니다.

| 코드 | 때 |
|---|---|
| [`Quad0190`](/reference/errors/01-core-reactive/#quad0190) | `fn`이 함수도 nil도 아닐 때 |
| [`Quad0087`](/reference/errors/04-ref-observer-effect/#quad0087) | `fn` 안에서 자기 자신을 자리에 놓을 때 |
| [`Quad0088`](/reference/errors/04-ref-observer-effect/#quad0088) | `fn` 안에서 자기 자신을 구독할 때 |

**예시**

```luau
const hp = q.Source(100)

const observer = hp:Observer(function(target)
	print("hp:", target:Get())
end)
--> hp: 100

hp:Set(80)
-- 아직 지켜보기 전이라 불리지 않는다

observer:Subscribe()
--> hp: 80

hp:Set(60)
--> hp: 60
```

**더 알고 싶다면** — [State](/reference/core/03-state/), `Observer`와 `Effect`가 알림을 받는 방식의 차이는 [Quadnomicon 12](/quadnomicon/12-two-ways-to-receive-a-wave/)

---

## `observer.Subscribed`

`:Subscribe()`나 `:WeakSubscribe()`로 구독되어 있으면 `true`입니다.

숫자 키 자리에 놓여 지켜보는 중일 때는 `false`입니다. `Effect`에도 같은 필드가 있습니다.

`--!strict`에서 이 필드를 비교한 뒤 `:Subscribe()`를 부르고 다시 비교하면, 타입 검사기가 앞의 값을 기억해 둘째 비교에 진단을 냅니다. 다시 읽을 때는 `local function subscribed(h) return h.Subscribed end`처럼 함수를 거칩니다.

---

## `observer:Subscribe()`

지켜보기를 시작합니다. 변수에 담아 두지 않아도 `:Unsubscribe()`를 부를 때까지 이어집니다.

```luau
Subscribe: (self: Observer) -> Observer
```

자기 자신을 돌려줍니다. 시작하기 전에 값이 바뀌었으면 그 자리에서 `fn`이 한 번 불립니다.

| 코드 | 때 |
|---|---|
| [`Quad0089`](/reference/errors/04-ref-observer-effect/#quad0089) | 이미 구독되어 있을 때 |
| [`Quad0230`](/reference/errors/04-ref-observer-effect/#quad0230) | 숫자 키 자리에 놓여 있을 때 |
| [`Quad0088`](/reference/errors/04-ref-observer-effect/#quad0088) | `fn` 안에서 부르거나, `fn`이 에러를 낸 뒤에 부를 때 |

---

## `observer:WeakSubscribe()`

지켜보기를 시작합니다. `Observer`를 변수에 담아 두는 동안만 이어지고, 놓으면 멈춥니다.

```luau
WeakSubscribe: (self: Observer) -> Observer
```

나머지는 [`:Subscribe()`](#observersubscribe)와 같습니다.

---

## `observer:Unsubscribe()`

`:Subscribe()`로 시작한 지켜보기를 끝냅니다. `fn` 안에서 불러도 됩니다.

```luau
Unsubscribe: (self: Observer) -> Observer
```

| 코드 | 때 |
|---|---|
| [`Quad0093`](/reference/errors/04-ref-observer-effect/#quad0093) | `:Subscribe()`로 구독한 것이 아닐 때 |

---

## `observer:WeakUnsubscribe()`

`:WeakSubscribe()`로 시작한 지켜보기를 끝냅니다. 구독한 적이 없어도 에러를 내지 않습니다.

```luau
WeakUnsubscribe: (self: Observer) -> Observer
```

| 코드 | 때 |
|---|---|
| [`Quad0092`](/reference/errors/04-ref-observer-effect/#quad0092) | `:Subscribe()`로 구독되어 있을 때 |

---

## `q.Effect(fn, ...deps)`

값이 바뀔 때마다 함수를 다시 부르고, 다시 부르기 전에 뒤처리를 부릅니다.

```luau
Effect: (fn: EffectFn, ...any) -> Effect

export type EffectFn = (self: Effect) -> ...((dying: boolean) -> ())
```

| 인자 | 설명 |
|---|---|
| `fn` | 부를 함수. 값은 인자로 오지 않으니 안에서 `:Get()`으로 읽습니다. 뒤처리 함수를 돌려줄 수 있습니다. |
| `...deps` | 지켜볼 `Source<T>`, `State<T>`, `Ref<T>`. 하나라도 바뀌면 `fn`이 다시 불립니다. |

돌려받은 `Effect`는 숫자 키 자리에 놓거나 [`:Subscribe()`](#effectsubscribe)를 불러야 값을 지켜보기 시작합니다.

**`fn`이 불리는 때**

- 만드는 그 자리에서 한 번
- 그 뒤로 `deps` 중 하나가 바뀔 때마다. 한 번의 `:Set`이 여러 `deps`에 닿아도 한 번만 불립니다.
- `fn` 안에서 `deps`를 `:Set`하면, `fn`이 끝난 뒤 한 번 더 불립니다.
- 지켜보기 시작하기 전에 `deps`가 바뀌었으면, 시작하는 순간 한 번 불립니다.

**뒤처리가 불리는 때**

뒤처리는 인자 `dying`을 받습니다.

| 때 | `dying` |
|---|---|
| `fn`이 다시 불리기 직전 | `false` |
| [`:Unsubscribe()`](#effectunsubscribe) | `false` |
| 놓인 자리가 다른 값으로 바뀔 때 | `false` |
| 놓인 인스턴스가 파괴될 때 | `true` |

뒤처리는 함수 하나만 돌려줍니다. 정리할 것이 여럿이면 함수 하나로 묶습니다.

**하면 안 되는 것**

- `fn`과 뒤처리 안에서 yield하지 않습니다. 기다려야 하는 일은 따로 띄운 코루틴에서 하고, 결과를 `Source<T>`에 넣습니다.
- `fn`과 뒤처리 안에서 그 `Effect` 자신을 구독하거나 숫자 키 자리에 놓지 않습니다.
- `fn`이 `deps`를 조건 없이 `:Set`하면 끝없이 다시 불립니다. 같은 값이면 넘어가는 [`:SetIfChanged`](/reference/core/02-source/#sourcesetifchangedv)를 씁니다.

**에러**

`fn`이나 뒤처리가 에러를 내면 그 `Effect`는 더 불리지 않습니다. 새로 만들어야 합니다.

| 코드 | 때 |
|---|---|
| [`Quad0094`](/reference/errors/04-ref-observer-effect/#quad0094) | `fn`이 함수가 아닐 때 |
| [`Quad0095`](/reference/errors/04-ref-observer-effect/#quad0095), [`Quad0096`](/reference/errors/04-ref-observer-effect/#quad0096) | `deps`에 nil이나 지켜볼 수 없는 값이 있을 때 |
| [`Quad0086`](/reference/errors/04-ref-observer-effect/#quad0086) | `fn`이 함수도 nil도 아닌 것을 돌려줄 때 |
| [`Quad0087`](/reference/errors/04-ref-observer-effect/#quad0087) | `fn`이나 뒤처리 안에서 자기 자신을 자리에 놓을 때 |
| [`Quad0263`](/reference/errors/04-ref-observer-effect/#quad0263) | `fn`이 한 번에 1만 번 넘게 다시 불릴 때 |

**예시**

```luau
const hp = q.Source(100)

const effect = q.Effect(function(self)
	const value = hp:Get()
	print("hp:", value)
	return function()
		print("뒤처리:", value)
	end
end, hp)
--> hp: 100

effect:Subscribe()
hp:Set(80)
--> 뒤처리: 100
--> hp: 80
effect:Unsubscribe()
--> 뒤처리: 80
```

**더 알고 싶다면** — 쓰는 법은 [시작하기 08장](/getting-started/08-observer-effect/), 왜 이렇게 도는지는 [Quadnomicon Vol. 6](/quadnomicon/06-liveness-gate-and-isolation/)

---

## `effect:Rerun()`

`fn`을 지금 다시 부릅니다. 앞서 돌려받은 뒤처리가 먼저 불립니다.

```luau
Rerun: (self: Effect) -> Effect
```

자기 자신을 돌려줍니다.

- 지켜보기 시작하기 전에 부르면, 시작하는 순간 한 번 불립니다.
- `fn` 안에서 부르면, `fn`이 끝난 뒤 한 번 더 불립니다.

---

## `effect:Subscribe()`

지켜보기를 시작합니다. 변수에 담아 두지 않아도 `:Unsubscribe()`를 부를 때까지 이어집니다.

```luau
Subscribe: (self: Effect) -> Effect
```

자기 자신을 돌려줍니다. 시작하기 전에 `deps`가 바뀌었으면 그 자리에서 `fn`이 한 번 불립니다.

| 코드 | 때 |
|---|---|
| [`Quad0089`](/reference/errors/04-ref-observer-effect/#quad0089) | 이미 구독되어 있을 때 |
| [`Quad0230`](/reference/errors/04-ref-observer-effect/#quad0230) | 숫자 키 자리에 놓여 있을 때 |
| [`Quad0088`](/reference/errors/04-ref-observer-effect/#quad0088) | `fn`이나 뒤처리 안에서 부르거나, 그 둘이 에러를 낸 뒤에 부를 때 |

---

## `effect:WeakSubscribe()`

지켜보기를 시작합니다. `Effect`를 변수에 담아 두는 동안만 이어지고, 놓으면 멈춥니다.

```luau
WeakSubscribe: (self: Effect) -> Effect
```

나머지는 [`:Subscribe()`](#effectsubscribe)와 같습니다.

---

## `effect:Unsubscribe()`

`:Subscribe()`로 시작한 지켜보기를 끝내고, 뒤처리를 한 번 부릅니다. `fn` 안에서 불러도 됩니다.

```luau
Unsubscribe: (self: Effect) -> Effect
```

| 코드 | 때 |
|---|---|
| [`Quad0093`](/reference/errors/04-ref-observer-effect/#quad0093) | `:Subscribe()`로 구독한 것이 아닐 때. 이때 뒤처리는 불리지 않습니다. |

---

## `effect:WeakUnsubscribe()`

`:WeakSubscribe()`로 시작한 지켜보기를 끝냅니다. 뒤처리는 부르지 않습니다. 구독한 적이 없어도 에러를 내지 않습니다.

```luau
WeakUnsubscribe: (self: Effect) -> Effect
```

| 코드 | 때 |
|---|---|
| [`Quad0092`](/reference/errors/04-ref-observer-effect/#quad0092) | `:Subscribe()`로 구독되어 있을 때 |
