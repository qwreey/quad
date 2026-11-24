---
title: "11. 자식이 들어갈 자리 — Slot"
description: "숫자 키의 한 자리를 Slot으로 잡아 두고 자식을 넣고 빼며, Offset과 Length로 자리를 읽고, 자식 하나만 바뀔 때는 State를 놓습니다"
---
# [시작하기] 11. 자식이 들어갈 자리 — Slot

> **대상 독자**: [10. 스타일을 값으로 들고 다니기](./10-modifier.md)를 끝낸 개발자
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

`q.Slot`은 자식 여럿이 들어갈 자리를 만듭니다. 중괄호 안에 처음 들어갈 원소를 적습니다.

```luau skip
const box = Frame {
    …
    items,
}
```

슬롯을 숫자 키 자리에 놓으면, 그 자리를 슬롯이 든 원소들이 차지합니다.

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

슬롯은 자기가 든 원소의 주인이라서, 뺄 때 파괴합니다. 원소를 살린 채 꺼내려면 `items:Extract(1)`을 씁니다. 한 원소는 한 자리에만 들어갈 수 있으니, 다른 슬롯으로 옮길 때도 먼저 이렇게 꺼냅니다.

---

## 3. `Offset`과 `Length`

슬롯은 자기가 부모 안 어디에 있는지를 값 둘로 알려 줍니다.

- `slot.Length`는 이 슬롯이 차지한 자식의 수입니다.
- `slot.Offset`은 이 슬롯 앞에 놓인 자식의 수입니다. 그래서 이 슬롯의 첫 원소는 부모 안에서 `Offset + 1`번째입니다.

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

slotA 앞에는 머리 라벨 하나가 있어 Offset이 1입니다. slotB 앞에는 그 하나에 slotA의 둘이 더해져 3입니다.

```luau continue
-- … 위 코드에 이어집니다
slotA:Add(TextLabel { Text = "A3" })

print(slotA.Offset:Get(), slotA.Length:Get())   --> 1  3
print(slotB.Offset:Get(), slotB.Length:Get())   --> 4  1
```

**실행하면** slotA는 길이만 늘고, 뒤에 있는 slotB의 Offset이 3에서 4로 따라 밀립니다.

### 3-1. 슬롯 안에 슬롯

슬롯에는 다른 슬롯도 원소로 넣을 수 있습니다. 안쪽 슬롯은 슬롯 그대로 바깥 슬롯의 원소가 되고, 바깥 슬롯 안에서 자기 Length만큼 자리를 차지합니다.

슬롯은 이렇게 재귀적입니다. 원소는 인스턴스이거나 다시 슬롯이고, Offset과 Length도 같은 규칙으로 정해집니다.

- Length는 원소들이 차지하는 자리를 더한 값입니다. 인스턴스는 한 자리, 슬롯은 그 슬롯의 Length만큼입니다.
- Offset은 얼마나 깊이 있든, 부모 인스턴스 안에서 그 앞에 놓인 자리 수입니다.

물론 순환하는 슬롯은 정의되지 않습니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

const innerA = q.Slot { TextLabel { Text = "Inner1" }, TextLabel { Text = "Inner2" } }
const innerB = q.Slot { TextLabel { Text = "Inner3" } }

const outer = q.Slot {
    innerA,
    TextLabel { Text = "Outer" },
    innerB,
}

const host = Frame { outer }

print(#host:GetChildren(), outer.Offset:Get(), outer.Length:Get())   --> 4  0  4
print(innerA.Offset:Get(), innerA.Length:Get())                      --> 0  2
print(innerB.Offset:Get(), innerB.Length:Get())                      --> 3  1
```

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../assets/slot-host-dark.svg">
  <img src="../assets/slot-host.svg" alt="host 안의 outer Slot(Offset 0 Length 4) — 그 안에 innerA(Offset 0 Length 2), Outer, innerB(Offset 3 Length 1). innerB의 Offset 3은 위에 놓인 Inner1·Inner2·Outer의 길이 합">
</picture>

그림으로 보면 위 규칙 그대로입니다. outer의 Length 4는 innerA의 2, Outer 하나, innerB의 1을 더한 값이고, innerB의 Offset 3은 host 안에서 그 앞에 놓인 Inner1, Inner2, Outer의 수입니다.

```luau continue
-- … 위 코드에 이어집니다
innerA:Add(TextLabel { Text = "Inner4" })

print(#host:GetChildren(), outer.Length:Get())   --> 5  5
print(innerB.Offset:Get(), innerB.Length:Get())  --> 4  1
```

**실행하면** innerA에 하나를 넣었을 뿐인데 outer의 Length가 5로 늘고, innerB의 Offset도 4로 밀립니다. Inner4는 innerA의 끝, 곧 Outer 앞에 들어갔기 때문입니다.

Roblox에서는 자식의 순서가 화면에 보이는 순서를 정하지 않습니다. 보이는 순서는 `LayoutOrder`로 정하고, 그 값을 Offset으로 계산하는 것이 다음 절입니다.

### 3-2. 전체에서 몇 번째인지가 필요할 때

```luau skip
    LayoutOrder = innerB.Offset:Compute(function(o)
        return o:Get() + 2
    end),
```

Offset과 Length는 `State<T>`라서 `:Compute`로 이어 쓸 수 있습니다. 다만 값을 채우는 것은 quad라서 `:Set`은 없습니다.

`+ 2`는 이 원소가 innerB 안에서 둘째라는 뜻입니다. 거기에 innerB 앞의 자식 수를 더하면 부모 전체에서의 순번이 됩니다.

모아 보면 이렇습니다. 3-1절 코드에 이어서 innerB에 둘째 원소를 넣습니다.

```luau continue
-- … 3-1절 코드에 이어집니다(Inner4를 넣은 뒤라 innerB.Offset은 4입니다)
const second = TextLabel {
    Text = "Inner3-2",
    LayoutOrder = innerB.Offset:Compute(function(o)
        return o:Get() + 2
    end),
}
innerB:Add(second)
print(second.LayoutOrder)   --> 6

innerA:Add(TextLabel { Text = "Inner5" })
print(second.LayoutOrder)   --> 7
```

**실행하면** 새 원소의 LayoutOrder가 6으로 놓이고, 앞의 innerA가 늘자 7로 따라갑니다.

손으로 `:Add`할 때는 넣는 쪽이 슬롯 안의 순번을 압니다. 데이터로 목록을 만들 때는 quad가 그 순번을 넘겨줍니다([14장](./14-lists.md)).

---

## 4. 하나만 갈아 끼우기 — State를 자리에 놓기

바뀌는 자식이 하나뿐이라면 슬롯을 만들지 않고, 그 자리에 `State<T>`를 놓습니다. 지금 보여 줄 화면 하나, 지금 뜬 툴팁 하나 같은 경우입니다.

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

숫자 키 자리에 놓으면, 그 자리는 `cur`에 든 인스턴스 하나가 됩니다. cur가 비어 있으면 그 자리도 비어 있습니다.

모아 보면 이렇습니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

const cur = q.Source<<Instance?>>(nil)

const host = Frame {
    TextLabel { Text = "머리" },
    cur,
}

print(#host:GetChildren())   --> 1

const a = TextLabel { Text = "A" }
cur:Set(a)
print(#host:GetChildren(), host:GetChildren()[2].Text)   --> 2  A

const b = TextLabel { Text = "B" }
cur:Set(b)
print(#host:GetChildren(), host:GetChildren()[2].Text)   --> 2  B

cur:Set(nil)
print(#host:GetChildren())   --> 1
```

**실행하면** 그 자리가 cur를 따라 A, B로 갈아 끼워지고, 마지막에 다시 빕니다.

슬롯과 다른 점이 하나 있습니다. 갈아 끼운 옛 원소는 파괴되지 않고 트리에서 떼어지기만 합니다. 위에서 b로 갈아 끼운 뒤의 a는 Parent가 nil인 채 살아 있고, `cur:Set(a)`를 다시 하면 그대로 돌아옵니다.

그래서 떼어진 옛 원소는 여러분이 버려야 합니다. 더 쓰지 않을 거라면 `q.dispose(a)`로 파괴합니다. 갈아 끼우면서 바로 버리려면 `cur:SetAndDispose(b)`를 씁니다.

이 자리에서는 Offset을 받을 수 없습니다. LayoutOrder처럼 Offset이 필요하면 [14장](./14-lists.md)의 `:Single`을 씁니다.

---

## 5. 데이터로 넣고 빼기

화면에 보일 것이 데이터 배열 하나에서 나온다면, 손으로 넣고 빼는 일은 늘 같습니다. 늘어난 항목만 만들고, 빠진 항목만 지우고, 남은 항목은 그대로 둡니다.

그 일을 quad가 대신하는 것이 슬롯의 `:List`이고, [14. 목록 만들기](./14-lists.md)에서 다룹니다.

---

## 이해 점검

```quiz
# Slot에서 뺀 원소

`items:Remove(1)`로 슬롯에서 뺀 원소는 어떻게 되나요?

- [ ] 트리에서 떨어진 채 살아 있어, 다른 곳에 다시 넣을 수 있습니다
- [x] 파괴됩니다. 살린 채 꺼내려면 `:Extract`를 씁니다
- [ ] 화면에서만 숨겨지고, 그 자리에 그대로 남습니다

슬롯은 자기가 든 원소의 주인이라서 `:Remove`와 `:Clear`로 뺀 원소를 파괴합니다.
```

```quiz
# 자리에 놓은 State를 갈아 끼우면

숫자 키 자리에 놓은 cur에 `cur:Set(b)`를 하면, 앞에 들어 있던 a는 어떻게 되나요?

- [ ] 슬롯의 `:Remove`처럼 파괴됩니다
- [x] 트리에서 떼어지기만 하고 살아 있습니다. 더 쓰지 않으면 `q.dispose`로 버립니다
- [ ] 자리에 그대로 남아 a와 b가 함께 보입니다

자리에 놓은 `State<T>`는 옛 원소를 떼어 내기만 합니다. 갈아 끼우면서 버리려면 `:SetAndDispose`를 씁니다.
```

---

## 더 알고 싶다면

- CRUD 전부(`:Replace`·`:ExtractAll`·`:Splice`·`:Move`·`:Swap`·`:IndexOf` 등), 한 원소를 두 자리에 넣을 때의 에러, 마운트되기 전의 Length, Offset을 보는 콜백이 지킬 것, `q.dispose` — [레퍼런스: Slot](../reference/core/06-slot.md)
- 갈아 끼운 뒤 버리는 순서, 아직 자리에 있는 값을 `q.dispose`할 때의 에러 — [레퍼런스: `source:SetAndDispose(v)`](../reference/core/02-source.md#sourcesetanddisposev)
- `--!strict`에서 슬롯에 타입을 붙이는 법 — [01. 컴포넌트 경계 규약과 스타일 합성](../how-to/01-component-conventions.md#4-자식을-받는-컴포넌트에-타입-붙이기)
- Offset과 Length가 어떻게 계산되는지 — [Quadnomicon Vol. 2](../quadnomicon/02-slot-prefix-sum-tree.md)
