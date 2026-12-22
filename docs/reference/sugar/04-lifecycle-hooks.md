---
title: "생명주기 훅"
description: "OnCreated / OnRendered / OnDestroyed — 각 훅이 불리는 시점과 보장하지 않는 것"
---
# OnCreated / OnRendered / OnDestroyed

인스턴스가 만들어질 때, 다 만들어졌을 때, 없어질 때 함수를 부릅니다. 셋 다 숫자 키 자리에 놓습니다.

| 훅 | 돌려주는 것 | 함수가 불리는 때 |
|---|---|---|
| `q.OnCreated(fn)` | `PreRef<I?>` | 인스턴스가 만들어진 직후. 자식도 프로퍼티도 처리되기 전입니다. |
| `q.OnRendered(fn)` | `PostRef<I?>` | 그 인스턴스의 자식과 그 아래 전부, 프로퍼티, 이벤트가 처리된 뒤 |
| `q.OnDestroyed(fn)` | `Effect` | 그 인스턴스가 파괴될 때 한 번 |

쓰는 법은 [시작하기 09장](../../getting-started/09-lifecycle-hooks.md)에 있습니다. 훅이 돌려주는 것은 [`PreRef`, `PostRef`](../core/07-ref.md)와 [`Effect`](../core/05-observer-effect.md#qeffectfn-deps) 그대로입니다.

quad-base에 있어 백엔드 없이도 씁니다.

이 쪽의 항목: [공통 계약](#공통-계약) · [`q.OnCreated<<I>>(fn)`](#qoncreatedifn) · [`q.OnRendered<<I>>(fn)`](#qonrenderedifn) · [`q.OnDestroyed(fn)`](#qondestroyedfn)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## 공통 계약

**훅을 여럿 놓았을 때 불리는 순서**

| 경우 | 순서 |
|---|---|
| `OnCreated`끼리, `OnRendered`끼리 | 숫자 키 순서대로 |
| 종류가 섞여 있을 때 | `OnCreated`가 모두 먼저, `OnRendered`가 모두 마지막 |
| `OnDestroyed`끼리 | 정해져 있지 않습니다. 순서에 기대지 않습니다. |

**`--!strict`에서 요소 타입 적기**

`q.OnCreated<<Frame>>(function(inst) … end)`처럼 타입 인자로 적습니다. 함수 인자에 `function(inst: Frame)`으로 적으면 타입 인자가 채워지지 않고, 신 솔버가 이런 진단을 냅니다.

```
TypeError: Type functions do not currently support types of the form '*error-type*'
```

**하면 안 되는 것**

- 문자 키의 값으로 적지 않습니다. 숫자 키 자리에만 놓습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0101`](../errors/04-ref-observer-effect.md#quad0101) | `fn`이 함수가 아닐 때. 메시지에 훅 이름이 실립니다. |

---

## `q.OnCreated<<I>>(fn)`

인스턴스가 만들어진 직후, 아무것도 처리되기 전에 `fn`을 부릅니다.

```luau
OnCreated: <I>(fn: (inst: I, ref: PreRef<I?>) -> ()) -> PreRef<I?>
```

| 인자 | 설명 |
|---|---|
| `fn` | 인스턴스와 이 `PreRef`를 받는 함수. 인스턴스는 늘 nil이 아닙니다. |

`PreRef<I?>`를 돌려줍니다. `q.isPreRef`가 `true`이고, `PreRef`와 똑같이 움직입니다.

**`fn`이 불리는 때**

- 숫자 키 자리의 어디에 놓아도, 프로퍼티와 자식과 이벤트보다 먼저 불립니다.
- 그래서 처음 상태를 바꾸거나 바깥 목록에 등록하는 자리로 씁니다.

**예시**

```luau
const box = q.Elem "Frame" {
	q.Elem "TextLabel" {},

	q.OnCreated<<Frame>>(function(inst)
		print("만들어짐, 자식", #inst:GetChildren(), "개")
	end),
}
--> 만들어짐, 자식 0 개
```

---

## `q.OnRendered<<I>>(fn)`

인스턴스의 자식과 그 아래 전부, 프로퍼티, 이벤트가 처리된 뒤 `fn`을 부릅니다.

```luau
OnRendered: <I>(fn: (inst: I, ref: PostRef<I?>) -> ()) -> PostRef<I?>
```

| 인자 | 설명 |
|---|---|
| `fn` | 인스턴스와 이 `PostRef`를 받는 함수. 인스턴스는 늘 nil이 아닙니다. |

`PostRef<I?>`를 돌려줍니다.

**`fn`이 불리는 때**

- 자식이 모두 붙은 뒤라, 자식을 세거나 자기 아래를 훑을 수 있습니다.
- 부모에 붙었는지는 정해져 있지 않습니다. 중첩해 적은 요소는 아직 부모가 없을 수 있고, `Claim`으로 받은 것은 이미 붙어 있을 수 있습니다.

**하면 안 되는 것**

- "화면에 올라간 뒤"라고 기대하지 않습니다. 화면 좌표나 `AbsoluteSize`처럼 조상에 따라 정해지는 값을 여기서 읽지 않습니다.
- 이 함수 뒤에 `Parent`가 바뀌기를 기다리는 코드를 짜지 않습니다. `Claim`처럼 `Parent`가 다시 바뀌지 않는 경우가 있어, 한 번도 불리지 않을 수 있습니다.

**예시**

```luau
const box = q.Elem "Frame" {
	q.OnRendered<<Frame>>(function(inst)
		print("다 만들어짐, 자식", #inst:GetChildren(), "개")
	end),

	q.Elem "TextLabel" {},
}
--> 다 만들어짐, 자식 1 개
```

---

## `q.OnDestroyed(fn)`

놓인 인스턴스가 파괴될 때 `fn`을 한 번 부릅니다.

```luau
OnDestroyed: (fn: () -> ()) -> Effect
```

| 인자 | 설명 |
|---|---|
| `fn` | 인자 없는 함수 |

`Effect`를 돌려줍니다. 함수가 인스턴스를 받지 않으니 타입 인자가 없습니다.

**`fn`이 불리는 때**

| 때 | 불리나 |
|---|---|
| `q.OnDestroyed`를 부르거나 자리에 놓을 때 | 아니요 |
| 놓인 인스턴스가 파괴될 때 | 한 번 |
| 인스턴스는 살아 있고, 자리를 `State`로 잡아 `q.None`으로 뺄 때 | 아니요 |
| `q.None`으로 뺀 채 인스턴스가 파괴될 때 | 아니요 |

**예시**

```luau
const box = q.Elem "Frame" {
	q.OnDestroyed(function()
		print("파괴됨")
	end),
}
box:Destroy()
--> 파괴됨
```

**더 알고 싶다면** — 바깥 연결을 만들고 `OnDestroyed`로 끊는 법은 [실전 레시피 04](../../how-to/04-network-and-input-bridge.md), Studio에서 만든 UI에 붙이는 법은 [실전 레시피 07](../../how-to/07-studio-ui-binding-and-claim.md)
