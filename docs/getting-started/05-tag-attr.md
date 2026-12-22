---
title: "05. 반응형 태그와 Attribute — Tag와 Attr"
description: "카드의 숫자 키 자리에 값을 놓아 CollectionService 태그와 Attribute를 달고, 값을 따라 바뀌게 합니다"
---
# [시작하기] 05. 반응형 태그와 Attribute — Tag와 Attr

> **대상 독자**: [04. 반응하기](./04-reacting.md)를 끝낸 개발자  
> **목표**: 카드에 태그와 Attribute를 달고, 값을 따라 바뀌게 하기

지금까지 숫자 키 자리에는 자식과 `q.OnEvent`를 놓았습니다. 이 장에서는 인스턴스 자신에 붙는 표시 둘을 놓습니다. CollectionService의 태그와 인스턴스의 Attribute입니다.

---

## 1. 태그 붙이기 — `q.Tag`

```luau skip
    q.Tag("MyUI", "Card"),
```

카드의 숫자 키 자리에 이 줄을 놓으면 태그 MyUI와 Card가 붙습니다.

태그는 이름의 집합입니다. 어떤 이름이 있는지 없는지만 있고, 순서나 개수는 없습니다. 같은 이름을 두 번 적어도 하나입니다. `q.Tag()`는 빈 집합입니다.

### 1-1. 값에서 나오는 태그

태그도 값을 따라 바뀌게 할 수 있습니다. 카운트가 짝수일 때만 `Even`을 붙여 봅니다.

```luau skip
    count:Compute(function(c)
        return if c:Get() % 2 == 0 then q.Tag("Even") else q.Tag()
    end),
```

숫자 키 자리에 태그를 내놓는 `State<T>`를 놓으면, 그 태그가 붙고 값을 따라 바뀝니다.

모아 보면 이렇습니다.

```luau collapse={1-11,17-40}
-- 파일 머리
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const count = q.Source(0)
const countText = count:Compute(function(c)
    return `카운트: {c:Get()}`
end)

const card = Frame {
    q.Tag("MyUI", "Card"),
    count:Compute(function(c)
        return if c:Get() % 2 == 0 then q.Tag("Even") else q.Tag()
    end),

    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(240, 160),
    BackgroundColor3 = Color3.fromRGB(35, 35, 42),
    UICorner = 12,

    TextLabel {
        Size = UDim2.new(1, 0, 0, 48),
        BackgroundTransparency = 1,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextScaled = true,
        Text = countText,
    },

    TextButton {
        Position = UDim2.new(0, 20, 1, -62),
        Size = UDim2.new(1, -40, 0, 42),
        Text = "+ 1",

        Activated = function()
            count:Set(count:Get() + 1)
        end,
    },
}
card.Parent = screen
```

**실행하면** 처음엔 카드에 MyUI, Card, Even이 붙어 있습니다. 버튼을 누를 때마다 Even이 떨어졌다 붙었다 하고, 나머지 둘은 계속 붙어 있습니다.

Studio 탐색기에서 카드를 고르면 속성 창 아래쪽 **Tags** 칸에서 볼 수 있습니다.

### 1-2. 합치기

`q.Tag`의 이름 자리에는 다른 태그도 올 수 있습니다. 집합이 펴져서 하나가 됩니다.

```luau
const base = q.Tag("MyUI", "Card")
const even = q.Tag(base, "Even")
print(even:Contains("MyUI"), even:Contains("Even"))   --> true  true
```

그래서 1-1절의 태그는 이렇게도 씁니다. 한 자리에서 집합 전체를 내놓는 모양입니다.

```luau skip
    count:Compute(function(c)
        return q.Tag(base, if c:Get() % 2 == 0 then q.Tag("Even") else q.Tag())
    end),
```

태그만 받는 `q.Tag.Merged(a, b)`도 있습니다. 문자열을 섞으면 에러라, 태그끼리만 합친다는 것을 분명히 할 때 씁니다.

### 1-3. 여러 자리에 놓은 태그

한 인스턴스의 숫자 키 자리 여러 곳에 태그를 놓아도 됩니다. 인스턴스에는 모든 자리의 이름을 합친 것이 붙습니다.

- 어느 자리의 값이 바뀌면 합친 결과를 다시 구해, 새로 생긴 이름은 붙이고 없어진 이름은 뗍니다.
- 그래서 같은 이름이 두 자리에 있을 때 한 자리에서 빠져도, 다른 자리에 남아 있으면 떨어지지 않습니다.

---

## 2. 값 심기 — `q.Attr`

```luau skip
    q.Attr {
        Kind = "counter",  -- 문자열
        Count = count,     -- 숫자, count를 따라 바뀐다
        Active = active,   -- 불리언, active를 따라 바뀐다
        Pinned = false,    -- 불리언
    },
```

`q.Attr`는 이름과 값을 묶어 Attribute로 심습니다. 값 자리에 count처럼 `Source<T>`나 `State<T>`를 넣으면, 그 Attribute가 값을 따라 바뀝니다.

```luau skip
active:Set(q.None)
```

Attribute를 지우려면 그 값을 `q.None`으로 바꿉니다.

모아 보면 이렇습니다.

```luau collapse={1-10,20-46}
-- 파일 머리
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const count = q.Source(0)
const countText = count:Compute(function(c)
    return `카운트: {c:Get()}`
end)
const active = q.Source(true)

const card = Frame {
    q.Attr {
        Kind = "counter",
        Count = count,
        Active = active,
        Pinned = false,
    },

    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(240, 160),
    BackgroundColor3 = Color3.fromRGB(35, 35, 42),
    UICorner = 12,

    TextLabel {
        Size = UDim2.new(1, 0, 0, 48),
        BackgroundTransparency = 1,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextScaled = true,
        Text = countText,
    },

    TextButton {
        Position = UDim2.new(0, 20, 1, -62),
        Size = UDim2.new(1, -40, 0, 42),
        Text = "+ 1",

        Activated = function()
            count:Set(count:Get() + 1)
        end,
    },
}
card.Parent = screen

print(card:GetAttribute("Count"))   --> 0
count:Set(2)
print(card:GetAttribute("Count"))   --> 2

active:Set(q.None)
print(card:GetAttribute("Active"))  --> nil
```

**실행하면** 카드에 Kind, Count, Active, Pinned 네 Attribute가 심기고, `active:Set(q.None)` 뒤에는 Active가 사라집니다. Count는 버튼을 누를 때마다 따라 오릅니다. Studio 속성 창 아래쪽 **Attributes** 칸에서 볼 수 있습니다.

### 2-1. 합치기

`q.Attr`에도 테이블이나 다른 Attr을 여럿 넘길 수 있습니다. 이름이 겹치면 뒤의 것이 이깁니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"

const base = q.Attr { Kind = "counter", Pinned = false }
const box = Frame {
    q.Attr(base, { Pinned = true }),
}
print(box:GetAttribute("Pinned"))   --> true
```

겹치면 에러를 내고 싶을 때는 `q.Attr.Merged(a, b)`를 씁니다.

### 2-2. 한 Attribute의 주인은 하나입니다

태그와 다른 점이 하나 있습니다. 같은 이름의 태그는 1-3절처럼 여러 자리에서 붙여도 되지만, 같은 이름의 Attribute를 한 인스턴스의 두 자리에서 심으면 에러가 납니다. 한 Attribute의 주인은 하나입니다.

```luau skip
const box = Frame {
    q.Attr { Pinned = true },
    q.Attr { Pinned = true },   --> Quad0002: 이미 다른 주인이 심은 이름
}
```

---

## 이해 점검

```quiz
# 두 자리에서 붙인 같은 태그

카드의 숫자 키 자리에 `q.Tag("Card")`를 놓고, 다른 자리에는 selected가 참이면 `q.Tag("Card", "Selected")`를, 거짓이면 `q.Tag()`를 내놓는 `State<T>`를 놓았습니다. selected가 참이었다가 거짓이 되면 카드에 남는 태그는 무엇인가요?

- [x] Card
- [ ] 없습니다
- [ ] Card와 Selected

같은 이름의 태그는 그 이름을 붙인 자리가 하나라도 남아 있으면 떨어지지 않습니다. 첫 자리의 Card가 그대로 있으니 Selected만 떨어집니다.
```

---

## 더 알고 싶다면

- `tag:Added`/`:Removed` 같은 태그 연산, 한 이름을 두 자리에서 붙일 때, Attribute를 지우는 규칙 전부, `q.BooleanAttr` 같은 한 개짜리 함수, 이름이 겹칠 때의 에러 — [레퍼런스: `Tag` / `Attr`](../reference/core/09-tag-attr.md)
- [Roblox: `CollectionService`](https://create.roblox.com/docs/reference/engine/classes/CollectionService) · [인스턴스 Attribute](https://create.roblox.com/docs/studio/properties#instance-attributes)
- 태그·Attribute로 고르는 선택자 — [Roblox: `Instance:QueryDescendants`](https://create.roblox.com/docs/reference/engine/classes/Instance#QueryDescendants)
- 태그를 선택자로 삼는 스타일시트 — [Roblox: UI 스타일링](https://create.roblox.com/docs/ui/styling) · [`StyleRule.Selector`](https://create.roblox.com/docs/reference/engine/classes/StyleRule#Selector)
