---
title: "19. 값은 언제 흐르나 — 게으름 한 번에 보기"
description: "03장의 print 실험을 이어, 계산은 누군가 읽을 때 일어난다는 것과 Observer·Effect·Slot:List·Animate·Blocker가 언제 도는지를 한자리에서 봅니다"
---
# [시작하기] 19. 값은 언제 흐르나 — 게으름 한 번에 보기

> **대상 독자**: [18. 흐름을 잠시 막기](./18-blocker.md)를 끝낸 개발자
> **목표**: "이 코드는 언제 도나"를 한 가지 원리로 설명하기

[03장 3절](./03-flowing-values.md#3-값은-언제-흐를까)에서 `:Compute` 안에 `print`를 넣어 언제 다시 계산되는지 봤습니다. 그때는 `:Compute`가 만든 `State<T>`가 늘 라벨에 꽂혀 있었습니다. 이 장에서는 아무 데도 꽂지 않은 것부터 같은 방법으로 봅니다. 새로 배우는 API는 없습니다.

이 장의 예제도 따로 돌려 보는 짧은 스크립트입니다.

---

## 1. 읽는 쪽이 없으면 계산하지 않습니다

```luau
-- 새 예시: 별도 스크립트
const count = q.Source(0)

const countText = count:Compute(function(c)
    print("계산", c:Get())
    return `카운트: {c:Get()}`
end)

count:Set(1)
count:Set(2)
```

**실행하면** 아무것도 찍히지 않습니다. `:Set`을 두 번 했는데 계산은 한 번도 일어나지 않았습니다.

```luau continue
print(countText:Get())
--> 계산 2
--> 카운트: 2

print(countText:Get())  --> 카운트: 2
```

`:Get()`으로 읽는 순간 한 번 계산합니다. 그 뒤로 바뀐 것이 없으면 다시 읽어도 계산하지 않습니다.

`:Set`은 값을 넣고 바뀌었다고 알릴 뿐이고, 계산은 누군가 값을 읽을 때 일어납니다. 03장에서 `:Set`마다 계산이 찍힌 것은 라벨이 꽂혀 있어서, 알림을 받자마자 값을 읽어 `Text`에 썼기 때문입니다.

---

## 2. 알림이 두 길로 와도 계산은 한 번입니다

```luau
-- 새 예시: 별도 스크립트
const TextLabel = q.Elem "TextLabel"

const n = q.Source(1)
const doubled = n:Compute(function(s)
    return s:Get() * 2
end)
const total = n:Compute(function(s, previous, d)
    print("계산", s:Get() + d:Get())
    return tostring(s:Get() + d:Get())
end, doubled)

const label = TextLabel { Text = total }  --> 계산 3

n:Set(5)  --> 계산 15
```

`n`이 바뀌었다는 알림은 `total`에 두 길로 옵니다. `n`에서 바로 오는 길과 `doubled`를 거쳐 오는 길입니다.

**실행하면** 그래도 `계산`은 한 번만 찍히고, 그때 `doubled`도 이미 새 값이라 `15`입니다. `5 + 2`처럼 반만 바뀐 값은 나오지 않습니다. 알림이 몇 번 오든, 값은 읽을 때 한 번 계산하기 때문입니다.

---

## 3. `Observer`와 `Effect`는 스스로 돕니다

`Observer`와 `Effect`에는 값을 읽어 갈 쪽이 따로 없습니다. 로그를 찍거나 연결을 거는 일 자체가 목적이라, 만드는 자리에서 바로 한 번 돕니다.

그 뒤로는 살아 있어야 계속 받습니다. 08장처럼 숫자 키 자리에 놓거나 `:Subscribe()`를 부른 경우입니다. 살아나기 전에 바뀐 것은 버려지지 않습니다.

```luau
-- 새 예시: 별도 스크립트
const hp = q.Source(100)

const observer = hp:Observer(function(target)
    print("관측", target:Get())
end)
--> 관측 100

hp:Set(80)
hp:Set(60)

observer:Subscribe()  --> 관측 60
```

**실행하면** 만들 때 `관측 100`이 찍히고, 살아나기 전의 두 `:Set`에는 아무것도 찍히지 않습니다. `:Subscribe()`를 부르는 순간 최신 값으로 한 번 `관측 60`이 찍힙니다. 몇 번 바뀌었든 한 번입니다. `Effect`도 같습니다.

---

## 4. 앞 장에서 본 자리들

같은 원리로 앞 장의 자리들이 언제 도는지 모으면 이렇습니다.

| 자리 | 언제 도나 |
|---|---|
| `:Compute`(03) | 누군가 값을 읽을 때. 아무도 읽지 않으면 돌지 않습니다 |
| `Observer`·`Effect`(08) | 만드는 자리에서 한 번. 그 뒤로는 살아 있을 때 바뀔 때마다, 살아나기 전에 바뀐 것은 살아날 때 한 번 |
| `Slot:List`(14) | 그 `Slot<T>`가 처음 자리에 놓일 때. 그 뒤로는 데이터가 바뀔 때마다 |
| `q.Animate`의 옵션(17) | 옵션만 바뀌어서는 돌지 않습니다. 다음에 값이 바뀔 때 새 옵션이 쓰입니다 |
| `Blocker`(18) | 막는 동안에는 알림만 쌓이고 값은 최신입니다. `:Off()`에 알림이 한 번 나갑니다 |

`Slot:List`는 `:List`를 건 줄에서 바로 돌지 않습니다. 그 `Slot<T>`가 인스턴스의 숫자 키 자리에 처음 놓일 때 돌고, 그 전에 데이터가 몇 번 바뀌었든 그때의 데이터로 한 번 돕니다.

---

## 5. 그래서 계산 함수는 바깥을 고치지 않습니다

`:Compute`의 함수가 언제 몇 번 도는지는 읽는 쪽이 정합니다. 그래서 그 함수 안에서 다른 소스를 `:Set`하거나 바깥 상태를 고치면, 그 일이 언제 일어날지 알 수 없습니다. 계산 함수는 값을 읽어 새 값을 돌려주기만 하고, 바깥을 건드리는 일은 `Observer`나 `Effect`에 둡니다.

여기까지면 화면을 만들기에 충분합니다. 다음 20장은 남이 쓴 코드를 읽을 때 도움이 되는 원리 하나를 봅니다.

---

## 이해 점검

```quiz
# 아무도 읽지 않는 State

`:Compute`로 `State<T>`를 만들어 두고 아무 데도 꽂지 않은 채 소스를 두 번 `:Set`하면, 계산 함수는 몇 번 도나요?

- [ ] `:Set`마다 한 번씩, 두 번 돕니다
- [ ] 만들 때 한 번 돌고, 그 뒤로 두 번 더 돕니다
- [x] 한 번도 돌지 않습니다

계산은 누군가 값을 읽을 때 일어납니다. `:Get()`으로 읽거나 프로퍼티에 꽂아야 비로소 한 번 돕니다.
```

```quiz
# 알림이 두 길로 올 때

프로퍼티에 꽂힌 `State<T>` 하나가 소스를 직접 보면서, 그 소스에서 `:Compute`로 만든 다른 `State<T>`도 함께 봅니다. 소스를 한 번 `:Set`하면 앞의 `State<T>`의 계산 함수는 몇 번 도나요?

- [ ] 두 번 돕니다. 첫 번째에는 거쳐 오는 `State<T>`가 아직 옛 값입니다
- [x] 한 번 돕니다. 그때 거쳐 오는 `State<T>`도 이미 새 값입니다
- [ ] 한 번도 돌지 않습니다. 거쳐 오는 `State<T>`가 먼저 바뀌어야 합니다

알림은 두 길로 오지만 계산은 값을 읽을 때 한 번입니다. 그 한 번에 거쳐 오는 `State<T>`도 새로 계산됩니다.
```

---

## 더 알고 싶다면

- `:Get`이 언제 계산하는지, 계산 함수 안에서 하면 안 되는 일 — [레퍼런스: `State`](../reference/core/03-state.md)
- `Observer`·`Effect`가 살아나는 두 길, 미뤘다가 다시 도는 규칙 — [레퍼런스: `Observer` / `Effect`](../reference/core/05-observer-effect.md)
- 바뀐 것을 어떻게 빨리 알아내는지, 안쪽 구조 — [Quadnomicon Vol. 1](../quadnomicon/01-revision-and-epochmap.md)
