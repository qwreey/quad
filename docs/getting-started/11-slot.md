---
title: "11. 자식이 들어갈 자리 — Slot"
description: "숫자 키의 한 자리를 Slot으로 잡아 두고 자식을 넣고 빼며, Offset과 Length로 자리를 읽고, 자식 하나만 바뀔 때는 State를 놓습니다"
---
# [시작하기] 11. 자식이 들어갈 자리 — Slot

> **대상 독자**: [10. 적을 것을 값으로 들고 다니기](./10-modifier.md)를 끝낸 개발자  
> **목표**: 만들어 놓은 화면에 자식을 나중에 넣고 빼기

지금까지 자식은 만들 때 한 번 적었습니다. 이 장에서는 화면을 만든 뒤에 자식을 넣고 뺍니다.

예제는 카운터와 별개인 작은 프레임 `box`로 합니다. 카운터로는 12장에서 돌아갑니다.

---

## 1. 자리 잡아 두기 — `q.Slot`

```luau skip
const items = q.Slot {
    TextLabel { Text = "첫째" },
    …
}
```

`q.Slot`은 원소 여럿이 들어갈 자리를 만듭니다. 중괄호 안에 들어갈 원소를 적습니다.

원소로 올 수 있는 것은 셋입니다.

- 인스턴스
- 다른 슬롯([4절](#4-슬롯-안에-슬롯))
- 인스턴스나 슬롯을 담은 `State<T>`([7절](#7-하나만-갈아-끼우기--state를-자리에-놓기))

이 장은 인스턴스부터 봅니다.

```luau skip
const box = Frame {
    …
    items,
}
```

슬롯을 숫자 키 자리에 놓으면, 원소들이 그 인스턴스의 자식으로 들어갑니다.

모아 보면 이렇습니다.

```luau
-- 새 예시: 별도 스크립트(카운터와 무관)
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

const items = q.Slot {
    TextLabel { Text = "첫째" },
    TextLabel { Text = "둘째" },
}

const box = Frame {
    Size = UDim2.fromOffset(240, 160),
    BackgroundColor3 = Color3.fromRGB(35, 35, 42),

    items,
}

print(#box:GetChildren())   --> 2
```

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../assets/slot-card-dark.svg">
  <img src="../assets/slot-card.svg" alt="Frame의 숫자 키 자리에 놓인 items Slot — Slot이 든 원소 둘이 Frame의 실제 자식이 된다">
</picture>

**실행하면** box 안에 라벨 둘이 생기고 2가 찍힙니다. box의 숫자 키 자리는 items 하나지만 자식은 둘입니다.

---

## 2. 넣고 빼기

```luau skip
items:Add(TextLabel { Text = "셋째" })
```

`:Add`는 원소를 끝에 넣습니다. 둘째 인자로 번호를 주면 그 자리에 끼워 넣습니다.

```luau skip
items:Remove(1)
```

`:Remove`는 그 번호의 원소를 빼고 파괴합니다. `:Clear()`는 전부 파괴하고 비웁니다.

모아 보면 이렇습니다.

```luau continue
-- … 1절 코드에 이어집니다
items:Add(TextLabel { Text = "셋째" })
print(#box:GetChildren())   --> 3

items:Add(TextLabel { Text = "앞에" }, 1)
print(#box:GetChildren())   --> 4

items:Remove(1)
print(#box:GetChildren())   --> 3

items:Clear()
print(#box:GetChildren())   --> 0
```

**실행하면** box를 다시 만들지 않았는데도 자식이 늘고 줄어듭니다.

슬롯은 넣은 원소를 소유하므로, 뺄 때 함께 파괴합니다. 원소를 살린 채 꺼내려면 `items:Extract(1)`을 씁니다. 한 원소는 한 자리에만 들어갈 수 있으니, 다른 슬롯으로 옮길 때도 먼저 이렇게 꺼냅니다.

---

## 3. `Offset`과 `Length`

슬롯은 자기가 부모 안 어디에 있는지를 값 둘로 알려 줍니다.

- `slot.Length: State<number>`는 이 슬롯이 차지한 자식의 수입니다.
- `slot.Offset: State<number>`는 부모의 숫자 키 자리에서 이 슬롯 앞에 놓인 자식의 수입니다. 그래서 이 슬롯의 첫 원소는 Offset + 1번째 자리입니다.

한 부모에 슬롯을 둘 놓고 찍어 봅니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

const slotA = q.Slot { TextLabel { Text = "A1" }, TextLabel { Text = "A2" } }
const slotB = q.Slot { TextLabel { Text = "B1" } }

const panel = Frame {
    TextLabel { Text = "머리" },
    slotA,
    slotB,
}

print(slotA.Offset:Get(), slotA.Length:Get())   --> 1  2
print(slotB.Offset:Get(), slotB.Length:Get())   --> 3  1
```

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../assets/slot-panel-dark.svg">
  <img src="../assets/slot-panel.svg" alt="panel 안의 고정 자식 하나와 slotA·slotB — slotA는 Offset 1 Length 2, slotB는 Offset 3 Length 1">
</picture>

slotA 앞에는 머리 라벨 하나가 있어 Offset이 1입니다. slotB 앞에는 머리 라벨 하나와 slotA의 자식 둘이 있어 3입니다.

```luau continue
-- … 위 코드에 이어집니다
slotA:Add(TextLabel { Text = "A3" })

print(slotA.Offset:Get(), slotA.Length:Get())   --> 1  3
print(slotB.Offset:Get(), slotB.Length:Get())   --> 4  1
```

**실행하면** slotA는 길이만 늘고, 뒤에 있는 slotB의 Offset이 3에서 4로 따라 밀립니다.

---

## 4. 슬롯 안에 슬롯

슬롯에는 다른 슬롯도 넣을 수 있습니다. 폴더 안에 폴더를 넣듯이, 슬롯은 재귀적으로 정의됩니다. 그래서 슬롯의 한 칸에는 자식이 여러 개 담길 수도, 하나도 없을 수도 있습니다.

- 슬롯의 Length는 원소들이 차지하는 자리 수의 합입니다. 인스턴스는 한 자리, 안쪽 슬롯은 그 슬롯의 Length만큼입니다.
- 슬롯의 Offset은 깊이와 상관없이 늘 부모 인스턴스를 기준으로, 그 앞에 놓인 자리 수입니다.

물론 순환하는 슬롯은 정의되지 않습니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

const innerSlotA = q.Slot { TextLabel { Text = "InnerElem1" }, TextLabel { Text = "InnerElem2" } }
const innerSlotB = q.Slot { TextLabel { Text = "InnerElem3" } }

const outerSlot = q.Slot {
    innerSlotA,
    TextLabel { Text = "OuterElem" },
    innerSlotB,
}

const host = Frame { outerSlot }

print(#host:GetChildren(), outerSlot.Offset:Get(), outerSlot.Length:Get())   --> 4  0  4
print(innerSlotA.Offset:Get(), innerSlotA.Length:Get())                      --> 0  2
print(innerSlotB.Offset:Get(), innerSlotB.Length:Get())                      --> 3  1
```

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../assets/slot-host-dark.svg">
  <img src="../assets/slot-host.svg" alt="host 안의 outerSlot(Offset 0 Length 4) — 그 안에 innerSlotA(Offset 0 Length 2), OuterElem, innerSlotB(Offset 3 Length 1). innerSlotB의 Offset 3은 위에 놓인 InnerElem1·InnerElem2·OuterElem의 길이 합">
</picture>

outerSlot의 원소는 셋이지만 Length는 4입니다. innerSlotA가 두 자리, OuterElem이 한 자리, innerSlotB가 한 자리를 차지하기 때문입니다. innerSlotB의 Offset 3은 host 안에서 그 앞에 놓인 InnerElem1, InnerElem2, OuterElem의 수입니다.

```luau continue
-- … 위 코드에 이어집니다
innerSlotA:Add(TextLabel { Text = "InnerElem4" })

print(#host:GetChildren(), outerSlot.Length:Get())   --> 5  5
print(innerSlotB.Offset:Get(), innerSlotB.Length:Get())  --> 4  1
```

**실행하면** innerSlotA에 하나를 넣었을 뿐인데 outerSlot의 Length가 5로 늘고, innerSlotB의 Offset도 4로 밀립니다. InnerElem4는 innerSlotA의 끝, 곧 OuterElem 앞에 들어갔기 때문입니다.

Roblox에서 화면에 보이는 순서는 자식의 순서가 아니라 `LayoutOrder`가 정합니다. 다음 절에서는 이 값을 Offset으로 계산합니다.

---

## 5. 부모 인스턴스에서 몇째 자식인지 구하기

LayoutOrder로 줄을 세우려면 원소가 부모 인스턴스에서 몇째 자식인지 알아야 합니다.

원소 하나만 담은 슬롯으로 감쌉니다. 감싼 슬롯의 Offset이 그 원소 앞에 놓인 자식 수가 되므로, 자리는 Offset + 1입니다.

```luau continue
-- … 4절 코드에 이어집니다
const wrap = q.Slot {}
const item = TextLabel {
    Text = "InnerElem3-2",
    LayoutOrder = wrap.Offset:Compute(function(o)
        return o:Get() + 1
    end),
}
wrap:Add(item)
innerSlotB:Add(wrap)
print(item.LayoutOrder)   --> 6

innerSlotA:Add(TextLabel { Text = "InnerElem5" })
print(item.LayoutOrder)   --> 7

innerSlotB:Add(TextLabel { Text = "맨 앞" }, 1)
print(item.LayoutOrder)   --> 8
```

**실행하면** 6으로 놓입니다. item 앞에 InnerElem1, InnerElem2, InnerElem4, OuterElem, InnerElem3 다섯이 놓여 있기 때문입니다. 그 뒤로 앞의 innerSlotA가 늘거나 innerSlotB 맨 앞에 원소가 끼어들 때마다 따라갑니다.

그 원소 앞에 몇 자리가 놓이는지 셀 수 있다면 감싸지 않아도 됩니다. 앞에 놓이는 것이 슬롯 head 하나라면, 앞의 자리 수는 innerSlotB.Offset + head.Length입니다. 둘 다 `:Compute`의 의존성으로 받습니다.

```luau continue
-- … 위 코드에 이어집니다
const head = q.Slot {}
const tail = TextLabel {
    Text = "InnerElem3-3",
    LayoutOrder = innerSlotB.Offset:Compute(function(o, previous, len)
        return o:Get() + len:Get() + 1
    end, head.Length),
}
innerSlotB:Add(head, 1)
innerSlotB:Add(tail, 2)
print(tail.LayoutOrder)   --> 6

head:Add(TextLabel { Text = "H1" })
print(tail.LayoutOrder)   --> 7

head:Remove(1)
print(tail.LayoutOrder)   --> 6
```

**실행하면** 처음에는 6입니다. innerSlotB 앞에 다섯 자리(innerSlotA의 넷과 OuterElem)가 있고 head는 비어 있어, 5 + 0 + 1입니다. 그 뒤로 head에 넣고 뺄 때마다 tail의 LayoutOrder가 따라갑니다.

---

## 6. 안전하게 파괴하기 — `q.dispose`

슬롯에 든 인스턴스를 `Destroy()`로 직접 파괴하면 슬롯은 그것을 모릅니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

const first = TextLabel { Text = "첫째" }
const items = q.Slot { first, TextLabel { Text = "둘째" } }
const box = Frame { items }

first:Destroy()
print(#box:GetChildren(), items.Length:Get())   --> 1  2
```

**실행하면** 자식은 하나인데 슬롯은 여전히 둘이라고 셉니다. 이 뒤로 슬롯은 고장 납니다.

그래서 파괴는 `q.dispose`로 합니다. 슬롯이든 인스턴스든 받고, 아직 자리에 들어 있어 파괴하면 안 되는 값이면 에러를 냅니다. 조용히 고장 나는 대신 그 줄에서 멈추니 찾기 쉽습니다.

```luau error=Quad0179
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

const first = TextLabel { Text = "첫째" }
const items = q.Slot { first }
const box = Frame { items }

q.dispose(first)   --> Quad0179: 아직 items의 자리에 들어 있다
```

먼저 자리에서 빼고 파괴합니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

const items = q.Slot { TextLabel { Text = "첫째" } }
const box = Frame { items }

const taken = items:Extract(1)
q.dispose(taken)
print(#box:GetChildren(), items.Length:Get())   --> 0  0
```

슬롯을 넘기면 안에 든 원소까지 통째로 파괴됩니다.

```luau continue
-- … 위 코드에 이어집니다
const spare = q.Slot { TextLabel { Text = "A" }, TextLabel { Text = "B" } }
q.dispose(spare)
```

---

## 7. 하나만 갈아 끼우기 — State를 자리에 놓기

바뀌는 원소가 하나뿐이라면 슬롯을 만들지 않고, 그 자리에 `State<T>`를 놓습니다. 지금 보여 줄 화면 하나, 지금 뜬 툴팁 하나 같은 경우입니다.

```luau skip
const cur = q.Source<<Instance?>>(nil)
```

비어 있는 채로 시작하는 소스입니다. `<<Instance?>>`는 07장의 `Ref<T>`처럼 담길 타입입니다.

```luau skip
const host = Frame {
    …
    cur,
}
```

숫자 키 자리에 cur를 놓으면, cur에 든 인스턴스 하나가 그 자리에 들어갑니다. cur가 비어 있으면 아무것도 들어가지 않습니다.

모아 보면 이렇습니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

const cur = q.Source<<Instance?>>(nil)
const after = q.Slot { TextLabel { Text = "뒤" } }

const host = Frame {
    TextLabel { Text = "머리" },
    cur,
    after,
}

print(#host:GetChildren(), after.Offset:Get())   --> 2  1

const a = TextLabel { Text = "A" }
cur:Set(a)
print(#host:GetChildren(), after.Offset:Get())   --> 3  2

const b = TextLabel { Text = "B" }
cur:Set(b)
print(#host:GetChildren(), b.Parent == host, a.Parent)   --> 3  true  nil

cur:Set(nil)
print(#host:GetChildren(), after.Offset:Get())   --> 2  1
```

**실행하면** cur를 바꿀 때마다 그 자리의 자식이 A에서 B로 바뀌고, nil을 넣으면 비워집니다. 비어 있을 때는 자리를 차지하지 않아서, 뒤에 놓인 after의 Offset이 1로 돌아옵니다.

슬롯과 다른 점이 하나 있습니다. 갈아 끼울 때 빠진 원소는 파괴되지 않고 트리에서 떼어지기만 합니다. 위에서 b로 갈아 끼운 뒤의 a는 Parent가 nil인 채 살아 있고, `cur:Set(a)`를 다시 하면 그대로 돌아옵니다.

그래서 떼어 낸 원소는 직접 정리해야 합니다. 더 쓰지 않을 거라면 `q.dispose(a)`로 파괴합니다. 갈아 끼우면서 바로 파괴하려면 `cur:SetAndDispose(b)`를 씁니다.

cur는 슬롯의 원소로도 놓을 수 있습니다.

```luau skip
const items = q.Slot { TextLabel { Text = "머리" }, cur }
```

cur에 담는 것은 슬롯이어도 됩니다. 4절처럼 그 슬롯이 그 자리에 들어가고, 그 안에 넣고 빼는 것이 그대로 반영됩니다.

```luau continue
-- … 위 코드에 이어집니다
const pair = q.Slot { TextLabel { Text = "P1" }, TextLabel { Text = "P2" } }
cur:Set(pair)
print(#host:GetChildren())   --> 4

pair:Add(TextLabel { Text = "P3" })
print(#host:GetChildren())   --> 5
```

---

## 8. 원소의 일반화

1절에서 슬롯의 원소로 올 수 있는 것은 셋이라고 했습니다. 인스턴스, 슬롯, 그 둘을 담은 `State<T>`입니다. 눈치채셨겠지만, 이 셋은 인스턴스의 숫자 키 자리에도 똑같이 들어갑니다.

```luau skip
Frame { slot, Frame {}, q.Source(Frame {}) }
q.Slot { slot, Frame {}, q.Source(Frame {}) }
```

그래서 원소는 슬롯에 들어가는 것만이 아니라, 인스턴스의 숫자 키 자리에 들어가는 것까지 가리킵니다. 다음 장부터 이 뜻으로 씁니다.

---

## 이해 점검

```quiz
# 앞이 줄어든 슬롯의 Offset

`Frame { a, cur, b }`에서 a는 라벨 둘을 든 슬롯, cur는 비어 있는 `q.Source<<Instance?>>(nil)`, b는 라벨 하나를 든 슬롯입니다. `a:Remove(1)`을 한 뒤 `b.Offset:Get()`은 얼마인가요?

- [x] 1
- [ ] 2
- [ ] 3

b 앞에는 a에 남은 라벨 하나만 있습니다. 비어 있는 cur는 자리를 차지하지 않습니다.
```

---

## 더 알고 싶다면

- 넣고 빼는 메서드 전부(`:Replace`, `:ExtractAll`, `:Splice`, `:Move`, `:Swap`, `:IndexOf` 등)와 `q.dispose` — [레퍼런스: Slot](../reference/core/06-slot.md)
- 갈아 끼운 뒤 파괴하는 순서, 아직 자리에 있는 값을 `q.dispose`할 때의 에러 — [레퍼런스: `source:SetAndDispose(v)`](../reference/core/02-source.md#sourcesetanddisposev)
- `--!strict`에서 슬롯에 타입을 붙이는 법 — [01. 컴포넌트 경계 규약과 스타일 합성](../how-to/01-component-conventions.md#4-자식을-받는-컴포넌트에-타입-붙이기)
- Offset과 Length가 어떻게 계산되는지 — [Quadnomicon Vol. 2](../quadnomicon/02-slot-prefix-sum-tree.md)
