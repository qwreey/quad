---
title: "18. 흐름을 잠시 막기 — Blocker"
description: "값 여럿을 한 번에 바꿀 때 중간 값이 화면에 새지 않도록, q.Blocker로 알림을 붙잡아 뒀다가 한 번에 보냅니다"
---
# [시작하기] 18. 흐름을 잠시 막기 — `Blocker`

> **대상 독자**: [17. 움직이게 하기](./17-animation.md)를 끝낸 개발자
> **목표**: 값 여럿을 한 번에 바꿀 때 중간 값이 화면에 새지 않게 막기

지금까지는 값을 하나씩 바꿨습니다. 이 장에서는 둘을 같이 바꿔야 할 때 생기는 일을 보고 막습니다.

이 장의 예제는 카운터와 따로 돌려 보는 짧은 스크립트입니다.

---

## 1. 값 둘을 같이 바꾸면

점수를 숫자 `amount`와 단위 `unit`으로 나눠 담고, 03장 3절처럼 `:Compute` 안에 `print`를 넣어 언제 계산되는지 봅니다.

```luau
-- 새 예시: 별도 스크립트
const TextLabel = q.Elem "TextLabel"

const amount = q.Source(10)
const unit = q.Source("점")

const text = amount:Compute(function(a, previous, u)
    print("계산", `{a:Get()} {u:Get()}`)
    return `{a:Get()} {u:Get()}`
end, unit)

const label = TextLabel { Text = text }  --> 계산 10 점
```

10점을 100포인트로 바꾸는 함수를 더합니다. 숫자와 단위를 같이 바꿔야 합니다.

```luau continue
local function usePoints()
    if unit:Get() == "포인트" then
        return -- 이미 포인트면 다시 곱하지 않는다
    end
    amount:Set(amount:Get() * 10)
    unit:Set("포인트")
end

usePoints()
--> 계산 100 점
--> 계산 100 포인트
```

**실행하면** 계산이 두 번 일어납니다. `amount:Set`이 끝난 순간 라벨에 `100 점`이 한 번 쓰입니다. 바꾸기 전에도 바꾼 뒤에도 맞지 않는 값입니다.

두 `:Set`이 따로따로 바뀌었다고 알렸기 때문입니다.

---

## 2. 알림을 붙잡아 두기 — `q.Blocker`

```luau skip
const blocker = q.Blocker()
```

`q.Blocker()`는 알림을 잠시 붙잡아 두는 `Blocker`를 만듭니다.

```luau skip
end, unit):Apply(blocker)
```

`:Compute` 뒤에 `:Apply(blocker)`를 붙입니다. 13장에서는 `:Apply`에 함수를 넘겼는데, `Blocker`도 넘길 수 있습니다. 돌려받은 것은 `Blocker`가 붙은 새 `State<string>`이고, 라벨에는 이것을 꽂아야 합니다.

```luau skip
    blocker:On()
    amount:Set(amount:Get() * 10)
    unit:Set("포인트")
    blocker:Off()
```

바꾸는 줄을 `:On()`과 `:Off()`로 감쌉니다. 그 사이의 알림은 붙잡혀 있다가 `:Off()`에서 한 번에 나갑니다.

모아 보면 이렇습니다.

```luau
-- 새 예시: 별도 스크립트
const TextLabel = q.Elem "TextLabel"

const amount = q.Source(10)
const unit = q.Source("점")
const blocker = q.Blocker()

const text = amount:Compute(function(a, previous, u)
    print("계산", `{a:Get()} {u:Get()}`)
    return `{a:Get()} {u:Get()}`
end, unit):Apply(blocker)

const label = TextLabel { Text = text }  --> 계산 10 점

local function usePoints()
    if unit:Get() == "포인트" then
        return
    end
    blocker:On()
    amount:Set(amount:Get() * 10)
    unit:Set("포인트")
    blocker:Off()
end

usePoints()  --> 계산 100 포인트
```

**실행하면** 계산이 한 번만 일어나고, 라벨은 `10 점`에서 곧바로 `100 포인트`가 됩니다.

`Blocker`는 두 값이 합쳐진 뒤에 붙입니다.

```mermaid
flowchart LR
    A["<code>amount</code>"] --> P["<code>:Compute</code>"]
    U["<code>unit</code>"] --> P
    P --> G["<code>:Apply(blocker)</code><br/>알림을 붙잡는다"]
    G --> T["<code>Text</code>"]
```

`amount`와 `unit`에 따로 붙여도 `100 점`은 막힙니다. 하지만 `:Off()` 때 알림이 붙인 곳마다 하나씩 나가서 라벨이 두 번 쓰입니다.

### 2-1. 막는 동안에도 값은 최신입니다

```luau continue
blocker:On()
amount:Set(200)

print(label.Text)  --> 100 포인트
print(text:Get())
--> 계산 200 포인트
--> 200 포인트

blocker:Off()
print(label.Text)  --> 200 포인트
```

**실행하면** 막는 동안 라벨은 `100 포인트` 그대로지만, `text:Get()`은 새로 계산한 `200 포인트`를 돌려줍니다. `Blocker`가 막는 것은 알림이지 값이 아닙니다. `:Off()`에서 라벨이 최신 값으로 한 번에 넘어갑니다.

이렇게 켜 둔 채 두면 화면만 멈추는 일시정지가 됩니다. 일시정지에는 `Blocker`를 따로 하나 만들어 `text:Apply(pause)`처럼 한 겹 더 붙입니다. `Blocker`는 켜짐과 꺼짐 하나뿐이라, 같은 `Blocker`를 쓰면 일시정지 중에 부른 `usePoints()`의 `:Off()`가 일시정지까지 풀어 버립니다.

---

## 이해 점검

```quiz
# Blocker가 붙는 곳

`state:Apply(blocker)`를 불렀지만 프로퍼티에는 원래의 `state`를 꽂았습니다. `blocker:On()` 뒤에 값을 바꾸면 어떻게 되나요?

- [ ] `Blocker`가 `state`에 붙어 있으므로 그대로 막힙니다
- [x] 아무것도 막히지 않고, 프로퍼티가 바로 바뀝니다
- [ ] 그 스크립트의 모든 `Source<T>`가 한꺼번에 막힙니다

`:Apply(blocker)`는 `state`를 바꾸지 않고, `Blocker`가 붙은 새 `State<T>`를 돌려줍니다. 프로퍼티가 그것을 보고 있어야 알림이 붙잡힙니다.
```

```quiz
# 막는 동안의 값

`Blocker`가 켜진 동안 소스를 `:Set`하고, `Blocker`가 붙은 `State<T>`를 `:Get()`하면 어떻게 되나요?

- [x] 프로퍼티는 그대로지만 `:Get()`은 새 값으로 계산한 최신 값을 돌려줍니다
- [ ] 막는 동안의 `:Set`은 버려져서 `:Get()`도 켜기 전의 값을 돌려줍니다
- [ ] `:Get()`을 부르는 순간 붙잡혀 있던 알림이 나가 프로퍼티도 바뀝니다

`Blocker`는 알림만 붙잡고 값은 막지 않습니다. 프로퍼티는 `:Off()` 때 바뀝니다.
```

---

## 더 알고 싶다면

- 붙잡은 알림을 버리고 푸는 `:OffWithoutEmit()`, 한 `Blocker`를 여러 곳에 붙일 때 — [레퍼런스: `Blocker`](../reference/sugar/06-blocker.md)
- `Blocker` 아래에 있는 게이트와 직접 짜는 법 — [레퍼런스: `state:Gate(setup)`](../reference/core/03-state.md#stategatesetup)
- "멎고 0.2초 뒤에 한 번" 같은 시간으로 막기 — [레퍼런스: `Debounce` / `Throttle`](../reference/sugar/03-debounce-throttle.md)
- 스크롤 이벤트가 몰릴 때 `Blocker`로 접는 예 — [03. `Slot:List`로 긴 목록 다루기](../how-to/03-long-lists-and-windowing.md)
