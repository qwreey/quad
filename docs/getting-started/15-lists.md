---
title: "15. 목록 만들기 — Slot:List"
description: "데이터 배열에 Slot:List를 걸어 항목마다 컴포넌트를 만들고, 남은 항목은 그대로 두고 빠진 항목은 지웁니다"
---
# [시작하기] 15. 목록 만들기 — Slot:List

> **대상 독자**: [14. 함수로 묶기](./14-functions.md)를 끝낸 개발자  
> **목표**: 카운터를 데이터 개수만큼 그리고, 데이터가 바뀌면 필요한 것만 만들고 지우기

지금까지는 카운터를 손으로 하나씩 적었습니다. 개수가 데이터에 따라 바뀐다면 손으로 적을 수 없습니다. 이 장에서는 데이터 배열 하나에 맞춰 카운터를 만들고 지웁니다.

---

## 1. 데이터 두기

```luau
const rows = q.Source({
    { Id = "a", Label = "왼쪽", Start = 0 },
    { Id = "b", Label = "오른쪽", Start = 10 },
})
```

카운터마다 항목 하나씩 든 배열을 `Source<T>`에 담습니다. 항목마다 바뀌지 않는 `Id`를 하나씩 줍니다. quad는 이 Id로 항목을 알아봅니다.

---

## 2. `:List` 걸기

목록은 `CounterBoard`라는 컴포넌트가 그립니다. `src/client/UI/CounterBoard.luau`를 새로 만듭니다.

```luau skip
    const list = q.Slot()
```

인자 없이 빈 `Slot<T>`를 만듭니다. 이 슬롯은 손으로 넣고 빼지 않고 데이터에 맞춰 채웁니다. `q.Slot {}`은 빈 채로 시작해 손으로 넣고 빼는 슬롯이라, 비어 있어도 `:List`를 걸 수 없습니다.

```luau skip
    list:List(props.Rows, function(ctx)
        …
    end, function(item)
        return item.Id
    end)
```

`:List`는 데이터와 함수 둘을 받습니다. 가운데 함수(`updateFn`)는 데이터가 바뀔 때마다 항목별로 불려 그 자리에 둘 원소를 돌려주고, 마지막 함수(`keyFn`)는 항목의 Id를 꺼냅니다.

`:List`는 그 슬롯을 그대로 돌려줍니다. 그래서 `const list = q.Slot():List(…)`처럼 한 줄로 이어 쓸 수도 있습니다.

updateFn이 받는 `ctx`에는 이번 항목(`ctx.Item`)과, 그 Id로 지난번에 만든 원소(`ctx.Prev`)가 들어 있습니다.

```luau skip
        if ctx.Item == q.KeyGone then
            return nil
        end
```

데이터에서 빠진 Id에는 `ctx.Item`으로 `q.KeyGone`이 옵니다. nil을 돌려주면 그 원소를 파괴합니다.

```luau skip
        if ctx.Prev then
            return ctx.Prev
        end
```

이미 만든 원소가 있으면 그대로 돌려줍니다. 다시 만들지 않고 그 자리에 둡니다.

```luau collapse={1-17,19-37}
-- 새 파일: ReplicatedStorage/Client/UI/CounterBoard
const q = require("./Quad")
const Counter = require("./Counter")

const Frame = q.Elem "Frame"
const UIListLayout = q.Elem "UIListLayout"

return function(props)
    const list = q.Slot()

    list:List(props.Rows, function(ctx)
        if ctx.Item == q.KeyGone then
            return nil
        end
        if ctx.Prev then
            return ctx.Prev
        end
        return Counter { Label = ctx.Item.Label, Start = ctx.Item.Start }
    end, function(item)
        return item.Id
    end)

    return Frame {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(640, 120),
        BackgroundTransparency = 1,

        UIListLayout {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 12),
            SortOrder = Enum.SortOrder.LayoutOrder,
        },

        list,
    }
end
```

처음 보는 Id면 카운터를 새로 만듭니다.

### 2-1. updateFn이 돌려줄 수 있는 것

위 코드는 nil, ctx.Prev, 새 원소 셋을 돌려줬습니다. 하나가 더 있어 모두 넷입니다.

| 돌려주는 것 | 일어나는 일 |
|---|---|
| `ctx.Prev` | 그 원소를 그대로 둡니다 |
| 새 원소 | 그 자리에 놓습니다. ctx.Prev가 있었으면 그것을 파괴하고 바꿉니다 |
| `nil` 또는 `q.None` | 그 Id를 버리고 원소를 파괴합니다 |
| `q.Detach` | 원소를 트리에서 떼되 파괴하지 않고 슬롯이 들고 있습니다([4절](#4-잠시-떼어-두기--qdetach)) |

---

## 3. 데이터를 바꾸면 필요한 것만 바뀝니다

카운터를 하나씩 더하는 버튼을 보드에 답니다.

```luau skip
        TextButton {
            LayoutOrder = 1,
            Size = UDim2.fromOffset(120, 40),
            Text = "+ 카운터",
            Activated = function()
                nextId += 1
                table.insert(props.Rows:Get(), { Id = `new{nextId}`, Label = "새 카운터", Start = 0 })
                props.Rows:Emit()
            end,
        },
```

누르면 rows의 배열에 항목을 하나 더하고 `:Emit()`으로 알립니다.

Id는 파일 머리에 둔 nextId를 늘려 만듭니다. 배열 길이로 만들면, 항목을 지운 뒤 새로 만든 Id가 남아 있는 항목의 Id와 겹쳐 [`Quad0145`](../reference/errors/03-slot.md#quad0145) 에러로 막힙니다.

모아 보면 이렇습니다.

<!-- tabs: Counter.luau, CounterBoard.luau, Main.client.luau -->
```luau collapse={2-7,15-43}
-- 새 파일: ReplicatedStorage/Client/UI/Counter
const q = require("./Quad")

const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

return function(props)
    const count = q.Source(props.Start or 0)

    const countText = count:Compute(function(c)
        return `{props.Label}: {c:Get()}`
    end)

    return Frame {
        Size = UDim2.fromOffset(200, 120),
        BackgroundColor3 = Color3.fromRGB(35, 35, 42),
        UICorner = 12,

        TextLabel {
            Position = UDim2.fromOffset(12, 0),
            Size = UDim2.new(1, -24, 0, 48),
            BackgroundTransparency = 1,
            TextColor3 = Color3.fromRGB(255, 255, 255),
            TextScaled = true,
            Text = countText,
        },

        TextButton {
            Size = UDim2.new(1, -24, 0, 40),
            Position = UDim2.new(0, 12, 1, -52),
            BackgroundColor3 = Color3.fromRGB(0, 162, 255),
            TextColor3 = Color3.fromRGB(255, 255, 255),
            Text = "+ 1",
            UICorner = 8,

            Activated = function()
                count:Set(count:Get() + 1)
            end,
        },

        props.Children or q.None,
    }
end
```

```luau collapse={2-8,12-37}
-- 새 파일: ReplicatedStorage/Client/UI/CounterBoard
const q = require("./Quad")
const Counter = require("./Counter")

const Frame = q.Elem "Frame"
const TextButton = q.Elem "TextButton"
const UIListLayout = q.Elem "UIListLayout"

local nextId = 0 -- 보드가 여럿이어도 Id가 겹치지 않게 파일에 하나만 둔다

return function(props)
    const list = q.Slot()

    list:List(props.Rows, function(ctx)
        if ctx.Item == q.KeyGone then
            return nil
        end
        if ctx.Prev then
            return ctx.Prev
        end
        return Counter { Label = ctx.Item.Label, Start = ctx.Item.Start }
    end, function(item)
        return item.Id
    end)

    return Frame {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(640, 120),
        BackgroundTransparency = 1,

        UIListLayout {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 12),
            SortOrder = Enum.SortOrder.LayoutOrder,
        },

        list,

        TextButton {
            LayoutOrder = 1,
            Size = UDim2.fromOffset(120, 40),
            Text = "+ 카운터",
            Activated = function()
                nextId += 1
                table.insert(props.Rows:Get(), { Id = `new{nextId}`, Label = "새 카운터", Start = 0 })
                props.Rows:Emit()
            end,
        },
    }
end
```

```luau
-- 파일 머리: 01장의 줄 아래에 CounterBoard를 둔다
const CounterBoard = require("@game/ReplicatedStorage/Client/UI/CounterBoard")

-- … screen 줄 아래에 이어집니다
const rows = q.Source({
    { Id = "a", Label = "왼쪽", Start = 0 },
    { Id = "b", Label = "오른쪽", Start = 10 },
})

const board = CounterBoard { Rows = rows }
board.Parent = screen
```
<!-- /tabs -->

**실행하면** 카운터 둘이 나란히 뜨고, "+ 카운터"를 누를 때마다 카운터가 하나씩 늘어납니다. 있던 카운터는 다시 만들어지지 않아, 올려 둔 카운트가 그대로 남습니다.

### 3-1. 보이는 순서

`:List`는 원소를 넣기만 하고 화면에 보이는 순서는 정하지 않습니다. 이 예제는 UIListLayout이 LayoutOrder로 줄을 세우게 하고, 버튼에만 1을 주었습니다.

```luau skip
        UIListLayout {
            …
            SortOrder = Enum.SortOrder.LayoutOrder,
        },

        list,

        TextButton {
            LayoutOrder = 1,
            …
        },
```

카운터는 LayoutOrder가 모두 0이라 버튼 앞에 서고, 카운터끼리는 넣은 순서대로 놓입니다. 항목이 배열 중간에 끼어들 수 있다면 카운터의 LayoutOrder도 직접 채웁니다.

### 3-2. 이미 있는 항목의 값이 바뀔 때

ctx.Prev를 돌려주는 갈래는 원소를 다시 만들지 않습니다. 그래서 지금 CounterBoard는 rows에서 어떤 항목의 Label을 바꿔도 화면이 그대로입니다.

바뀌는 값은 `Source<T>`에 담아 두고, 그 소스만 `:Set`합니다. updateFn의 두 번째 반환값이 그 소스를 들고 있을 자리입니다.

```luau skip
    const label = q.Source(ctx.Item.Label)
    return TextLabel { Text = label }, label
```

새로 만들 때 `Source<string>`을 만들어 꽂고, 두 번째 값으로 돌려줍니다. quad는 이 값을 그 Id에 붙여 두었다가 다음 호출의 `ctx.UserData`로 돌려줍니다.

```luau skip
    if ctx.Prev then
        ctx.UserData:Set(ctx.Item.Label)
        return ctx.Prev, ctx.UserData
    end
```

이미 있는 원소면 그 소스에 새 라벨을 넣고, 원소와 소스를 그대로 돌려줍니다. 두 번째 값을 빼먹으면 다음 호출에서 ctx.UserData가 nil로 옵니다.

모아 보면 이렇습니다. 라벨만 있는 작은 목록으로, 라벨 하나를 바꾸고 항목 하나를 더해 봅니다.

```luau collapse={2-11,22-25}
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

const names = q.Source({
    { Id = "a", Label = "왼쪽" },
    { Id = "b", Label = "오른쪽" },
})

const list = q.Slot()

list:List(names, function(ctx)
    if ctx.Item == q.KeyGone then
        return nil
    end
    if ctx.Prev then
        ctx.UserData:Set(ctx.Item.Label)
        return ctx.Prev, ctx.UserData
    end
    const label = q.Source(ctx.Item.Label)
    return TextLabel { Text = label }, label
end, function(item)
    return item.Id
end)

const box = Frame { list }
const first = box:GetChildren()[1]

names:Set({
    { Id = "a", Label = "왼쪽(수정)" },
    { Id = "b", Label = "오른쪽" },
    { Id = "c", Label = "새로" },
})

print(#box:GetChildren())              --> 3
print(box:GetChildren()[1].Text)       --> 왼쪽(수정)
print(box:GetChildren()[1] == first)   --> true
```

**실행하면** 3, 왼쪽(수정), true가 찍힙니다. a의 라벨은 같은 인스턴스인 채 글자만 바뀌었고, 새로 만들어진 것은 c 하나뿐입니다.

---

## 4. 잠시 떼어 두기 — `q.Detach`

탭처럼 데이터에서 빠졌다가 곧 돌아오는 항목은, 파괴하지 않고 떼어 두었다가 그대로 다시 붙일 수 있습니다.

```luau skip
        if ctx.Item == q.KeyGone then
            return q.Detach
        end
```

nil 대신 `q.Detach`를 돌려주면 원소를 트리에서 떼기만 합니다. 같은 Id가 다시 오면 떼어 둔 원소가 ctx.Prev로 오고, 그것을 돌려주면 그대로 다시 붙습니다.

떼어 둔 원소도 주인은 이 슬롯입니다.

- 슬롯이 파괴되면 떼어 둔 원소도 파괴됩니다.
- 슬롯을 놓은 인스턴스가 파괴되어도 떼어 둔 원소가 예외 없이 파괴됩니다.

그래서 떼어 둔 원소를 따로 정리할 필요가 없고, 슬롯보다 오래 들고 있을 수도 없습니다.

모아 보면 이렇습니다. 원소마다 파괴될 때 글자를 찍는 이펙트(08장)를 놓아, 언제 파괴되는지 봅니다.

```luau collapse={2-8,13-27}
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

const tabs = q.Source({ { Id = "a" }, { Id = "b" } })

const list = q.Slot()

list:List(tabs, function(ctx)
    if ctx.Item == q.KeyGone then
        return q.Detach
    end
    if ctx.Prev then
        return ctx.Prev
    end
    const id = ctx.Item.Id
    return TextLabel {
        Text = id,
        q.Effect(function()
            return function()
                print(`{id} 파괴됨`)
            end
        end),
    }
end, function(item)
    return item.Id
end)

const box = Frame { list }
const b = box:GetChildren()[2]

tabs:Set({ { Id = "a" } })
print(#box:GetChildren(), b.Parent)   --> 1  nil

tabs:Set({ { Id = "a" }, { Id = "b" } })
print(box:GetChildren()[2] == b)      --> true

tabs:Set({ { Id = "a" } })
box:Destroy()                         --> b 파괴됨
                                      --> a 파괴됨
```

**실행하면** b는 빠질 때 Parent만 nil이 되고, 돌아올 때 같은 인스턴스로 다시 붙습니다. 떼어 둘 때는 뒤처리가 불리지 않습니다. 마지막에 b를 떼어 둔 채로 box를 파괴하자, 붙어 있던 a와 함께 b도 파괴됐습니다.

---

## 5. 원소가 하나뿐일 때 — `:Single`

`:Single`은 원소가 많아야 하나인 `:List`입니다. 배열 대신 값 하나를 담은 `State<T>`를 받습니다.

```luau skip
const single = q.Slot():Single(cur, function(ctx)
    …
end)
```

updateFn이 받는 ctx도, 돌려줄 수 있는 것(2-1절의 표)도 목록 때와 같습니다. 값이 비면 ctx.Item으로 q.KeyGone이 옵니다.

원소 하나를 갈아 끼우는 방법은 [11장 7절](./11-slot.md#7-하나만-갈아-끼우기--state를-자리에-놓기)에도 있었습니다. 숫자 키 자리에 `State<T>`를 놓는 방법입니다. 둘은 이렇게 다릅니다.

| | 자리에 놓은 `State<T>` | `:Single` |
|---|---|---|
| Offset | 없습니다 | `ctx.Offset`으로 받습니다. 이 슬롯의 Offset입니다 |
| 바꿀 때 옛 원소 | 떼기만 합니다 | 파괴합니다 |

모아 보면 이렇습니다. 앞에 원소가 늘면 LayoutOrder가 따라 밀리는지 봅니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

const cur = q.Source<<string?>>(nil)

const single = q.Slot():Single(cur, function(ctx)
    if ctx.Item == q.KeyGone then
        return nil
    end
    return TextLabel {
        Text = ctx.Item,
        LayoutOrder = ctx.Offset:Compute(function(o)
            return o:Get() + 1
        end),
    }
end)

const top = q.Slot { TextLabel { Text = "T1" }, TextLabel { Text = "T2" } }

const panel = Frame {
    TextLabel { Text = "머리" },
    top,
    single,
}

cur:Set("지금 화면")
print(single:Get(1).LayoutOrder)   --> 4

top:Add(TextLabel { Text = "T3" })
print(single:Get(1).LayoutOrder)   --> 5
```

**실행하면** 4와 5가 찍힙니다(`single:Get(1)`은 이 슬롯의 첫 원소입니다). top이 하나 늘자 Offset이 따라 밀렸습니다.

---

## 이해 점검

```quiz
# 바뀌는 값을 키로 쓰면

CounterBoard의 keyFn이 `item.Label`을 돌려주게 바꿨습니다. 왼쪽 카운터를 5까지 올린 뒤, rows에서 그 항목의 Label을 "왼쪽(수정)"으로 바꿔 `:Set`하면 어떻게 되나요?

- [ ] 라벨도 카운트도 그대로입니다
- [ ] 라벨만 바뀌고 카운트 5는 남습니다
- [x] 옛 카운터는 파괴되고 새 카운터가 0부터 셉니다

quad는 keyFn이 돌려준 값으로 항목을 알아봅니다. Label이 바뀌면 옛 키에는 `q.KeyGone`이 와서 파괴되고 새 키는 처음 보는 항목이라 새로 만드니, 키는 바뀌지 않는 Id로 둡니다.
```

---

## 더 알고 싶다면

- `:List`·`:Single`의 전체 계약(ctx의 다섯 필드, q.Detach, 원소를 파괴하지 않는 `OwnsElements = false`, 에러 문구) — [레퍼런스: `slot:List`](../reference/core/06-slot.md#slotlistdata-updatefn-keyfn-opts)
- `--!strict`에서 `:Single`에 타입 붙이기 — [레퍼런스: `slot:Single`](../reference/core/06-slot.md#slotsinglestate-updatefn-opts)
- 수백 개가 넘는 목록, 데이터 순서대로 LayoutOrder 채우기 — [03. `Slot:List`로 긴 목록 다루기](../how-to/03-long-lists-and-windowing.md)
