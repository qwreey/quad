---
title: "08. 관측하기 — Observer와 Effect"
description: "값이 바뀔 때 화면 밖에서 무언가 하는 Observer와 Effect를 숫자 키 자리에 달고, 둘이 되먹임을 다루는 방식의 차이를 봅니다"
---
# [시작하기] 08. 관측하기 — `Observer`와 `Effect`

> **대상 독자**: [07. 인스턴스를 손에 쥐기](./07-ref.md)를 끝낸 개발자
> **목표**: 값이 바뀔 때 로그를 찍고, 뒤처리가 필요한 일까지 붙여 보기

지금까지 값이 닿는 곳은 프로퍼티뿐이었습니다. 그런데 값이 바뀔 때 로그를 찍거나, 소리를 내거나, 서버로 보내야 할 때가 있습니다. 이렇게 화면 밖으로 나가는 일에는 `Observer`와 `Effect`를 씁니다.

07장 코드에 이어서 `card`를 고칩니다.

---

## 1. 값이 바뀔 때마다 — `:Observer`

```luau skip
        count:Observer(function(target)
            print("카운트:", target:Get())
        end),
```

`count:Observer(fn)`은 `count`가 바뀔 때마다 `fn`을 부릅니다. `fn`이 받는 `target`은 `count` 자신이라서, `:Compute`처럼 `target:Get()`으로 값을 읽습니다.

이 줄을 라벨의 숫자 키 자리에 놓습니다. 그러면 그 라벨이 살아 있는 동안 관측하고, 라벨이 `Destroy()`되면 멈춥니다.

모아 보면 이렇습니다.

```luau
-- 파일 머리
const TextLabel = q.Elem "TextLabel"
const Frame = q.Elem "Frame"

-- … screen 줄 아래에 이어집니다(countText와 버튼은 07장 그대로)
const count = q.Source(0)

const card = Frame {
    -- …생략…
    TextLabel {
        -- …생략…
        count:Observer(function(target)
            print("카운트:", target:Get())
        end),
    },
}
card.Parent = screen
```

**실행하면** 만들어지자마자 `카운트: 0`이 찍히고, 버튼을 누를 때마다 `카운트: 1`, `카운트: 2`가 한 줄씩 더 찍힙니다.

숫자 키 자리에 놓지 않으면 만들 때 한 번만 불리고 그 뒤로는 조용합니다. 인스턴스와 상관없이 계속 받고 싶다면 `:Subscribe()`를 부릅니다.

`fn`은 받은 값을 바깥(다른 소스, 화면 밖, 로그)으로 내보내는 데 씁니다. `fn` 안에서 관측하는 `count`나 그 상류를 다시 `:Set`하면 어떻게 될지 정해져 있지 않습니다. 자기 값을 되먹여야 한다면 아래 `Effect`를 씁니다.

---

## 2. 뒤처리가 필요할 때 — `q.Effect`

```luau skip
    q.Effect(function()
        const n = count:Get()
        print("이펙트:", n)

        return function()
            print("정리:", n)
        end
    end, count),
```

`q.Effect(fn, …)`는 처음에 `fn`을 한 번 부르고, 그 뒤로는 `fn` 뒤에 적은 값이 바뀔 때마다 다시 부릅니다. 뒤에는 `Source<T>`, `State<T>`, 07장의 `Ref<T>`를 여럿 섞어 적을 수 있고, 그중 하나만 바뀌어도 다시 돕니다.

`fn`은 값을 인자로 받지 않습니다. 함수 안에서 `count:Get()`으로 직접 읽습니다.

`fn`이 함수를 돌려주면, 그 함수가 뒤처리(cleanup)입니다. 다음에 `fn`이 다시 돌기 직전과, 매달린 인스턴스가 파괴될 때 한 번씩 불립니다.

모아 보면 이렇습니다. `Observer`처럼 숫자 키 자리에 놓아야 계속 돕니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"

-- … screen 줄 아래에 이어집니다(라벨과 버튼은 07장 그대로)
const count = q.Source(0)

const card = Frame {
    -- …생략…
    q.Effect(function()
        const n = count:Get()
        print("이펙트:", n)

        return function()
            print("정리:", n)
        end
    end, count),
}
card.Parent = screen

count:Set(1)
card:Destroy()
```

**실행하면** 이렇게 찍힙니다.

```
이펙트: 0
정리: 0
이펙트: 1
정리: 1
```

값이 1로 바뀌자 0일 때의 뒤처리가 먼저 돌고 새로 실행됩니다. 카드를 파괴하면 마지막 뒤처리가 돌고, 그 뒤로는 `count`가 바뀌어도 조용합니다. 확인이 끝나면 `count:Set(1)`과 `card:Destroy()` 줄은 지웁니다.

`Observer`와 달리 `Effect`는 `fn` 안에서 자기가 보는 값을 `:Set`해도 됩니다. 실행 중에 바뀐 것은 그 실행이 끝날 때까지 기다렸다가 한 번 더 돕니다.

```mermaid
sequenceDiagram
    participant C as count
    participant E as Effect fn
    C->>E: 바뀜, fn 실행
    E->>C: fn 안에서 count:Set
    Note over E: 실행 중에 온 변화는 기다린다
    E-->>E: fn 끝
    C->>E: 기다리던 변화로 한 번 더 실행
```

값이 자리를 잡아 더 바뀌지 않으면 거기서 멈춥니다. 매번 `:Set`해서 끝나지 않으면 에러가 납니다.

### 2-1. 의존성 없이 — 살아 있는 동안 붙여 두기

뒤에 아무것도 적지 않으면 `fn`은 처음 한 번만 돕니다. 인스턴스가 살아 있는 동안만 무언가를 붙여 두고, 파괴될 때 뒤처리에서 뗍니다.

```luau skip
    q.Effect(function()
        const conn = RunService.Heartbeat:Connect(function(dt)
            …
        end)
        return function()
            conn:Disconnect()
        end
    end),
```

### 2-2. `Ref<T>`와 함께 — 인스턴스가 준비되면

뒤에 `Ref<T>`를 적으면 인스턴스가 담길 때도 `fn`이 돕니다. 인스턴스가 준비됐고 조건도 맞을 때만 엔진 쪽에 무언가를 걸었다가 푸는 일에 씁니다.

```luau skip
    q.Effect(function()
        const inst = buttonRef.Value
        if inst and isBig:Get() then
            GuiService.SelectedObject = inst
            return function()
                if GuiService.SelectedObject == inst then
                    GuiService.SelectedObject = nil
                end
            end
        end
        return nil
    end, isBig, buttonRef),
```

카운트가 10 이상(`isBig`)인 동안 게임패드 선택을 이 버튼에 두고, 10 아래로 내려가거나 카드가 파괴되면 뒤처리에서 풉니다. 버튼이 `PlayerGui` 아래에 없으면 엔진이 이 대입을 거부해 `Effect`가 멈춥니다.

---

## 이해 점검

```quiz
# 숫자 키 자리에 놓지 않은 Observer

`count:Observer(fn)`을 변수에만 담고 숫자 키 자리에도 놓지 않고 `:Subscribe()`도 부르지 않으면 어떻게 되나요?

- [ ] `fn`이 한 번도 불리지 않습니다
- [x] 만들 때 한 번 불리고, 그 뒤로는 조용합니다
- [ ] 값이 바뀔 때마다 계속 불립니다

`Observer`는 만들 때 한 번 불립니다. 그 뒤의 변경까지 받으려면 숫자 키 자리에 놓거나 `:Subscribe()`를 부릅니다.
```

```quiz
# Effect의 뒤처리가 도는 때

숫자 키 자리에 놓은 `q.Effect(fn, src)`에서, `fn`이 돌려준 뒤처리 함수는 언제 불리나요?

- [ ] `src`가 바뀌어 `fn`이 새로 돈 다음에 불립니다
- [x] `fn`이 다시 돌기 직전과, 매달린 인스턴스가 파괴될 때 불립니다
- [ ] 매달린 인스턴스가 파괴될 때 한 번만 불립니다

값이 바뀌면 지난번 뒤처리가 먼저 돌고 나서 `fn`이 새로 돕니다. 인스턴스가 파괴될 때는 마지막 뒤처리가 한 번 돕니다.
```

---

## 더 알고 싶다면

- `:Subscribe`/`:WeakSubscribe` 같은 구독 방법, 숫자 키 자리에 놓기 전에 바뀐 값이 어떻게 되는지, 뒤처리가 도는 자리 전부 — [레퍼런스: `Observer` / `Effect`](../reference/core/05-observer-effect.md)
- 만들어질 때, 다 만들어졌을 때, 없어질 때 한 번씩 부르는 훅 — [09장](./09-lifecycle-hooks.md)
- `Effect`의 뒤처리로 엔진 연결을 끊기 — [04. RemoteEvent와 엔진 입력을 상태로 브릿징하기](../how-to/04-network-and-input-bridge.md)
