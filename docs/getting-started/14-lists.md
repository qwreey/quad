---
title: "14. 목록 만들기 — Slot:List"
description: "데이터 배열에 Slot:List를 걸어 항목마다 컴포넌트를 만들고, 남은 항목은 그대로 두고 빠진 항목은 지웁니다"
---
# [시작하기] 14. 목록 만들기 — `Slot:List`

> **대상 독자**: [13. 함수로 묶기](./13-functions.md)를 끝낸 개발자
> **목표**: 카운터를 데이터 개수만큼 그리고, 데이터가 바뀌면 필요한 것만 만들고 지우기

12장에서는 카운터 둘을 손으로 적었습니다. 개수가 데이터에 따라 바뀐다면 손으로 적을 수 없습니다. 이 장에서는 데이터 배열 하나에 맞춰 카운터를 만들고 지웁니다.

13장 코드에 이어서, 진입점의 `row`를 목록으로 바꿉니다.

---

## 1. 데이터 두기

```luau skip
const rows = q.Source({
    { Id = "a", Label = "왼쪽", Start = 0 },
    { Id = "b", Label = "오른쪽", Start = 10 },
})
```

카운터마다 항목 하나씩 든 배열을 `Source<T>`에 담습니다. 항목마다 바뀌지 않는 `Id`를 하나씩 줍니다. quad는 이 `Id`로 항목을 알아봅니다.

---

## 2. `:List` 걸기

목록은 `CounterBoard`라는 컴포넌트가 그립니다. `src/client/UI/CounterBoard.luau`를 새로 만듭니다.

```luau skip
    const list = q.Slot()
```

원소 없이 빈 `Slot<T>`를 만듭니다. 이 `Slot<T>`는 손으로 채우지 않고 데이터에 맞춰 채웁니다. 손으로 넣고 빼는 `Slot<T>`와는 섞어 쓸 수 없어서, `q.Slot {}`처럼 빈 중괄호로 만들어도 `:List`를 걸 수 없습니다.

```luau skip
    list:List(props.Rows, function(ctx)
        …
    end, function(item)
        return item.Id
    end)
```

`:List`는 데이터와 함수 둘을 받습니다. 가운데 함수(`updateFn`)는 항목마다 불려 그 자리에 둘 원소를 돌려주고, 마지막 함수(`keyFn`)는 항목의 `Id`를 꺼냅니다. 데이터가 바뀔 때마다 다시 돕니다.

`updateFn`이 받는 `ctx`에는 이번 항목(`ctx.Item`)과, 그 `Id`로 지난번에 만든 원소(`ctx.Prev`)가 들어 있습니다.

```luau skip
        if ctx.Item == q.KeyGone then
            return nil
        end
```

데이터에서 빠진 `Id`에는 `ctx.Item`으로 `q.KeyGone`이 옵니다. `nil`을 돌려주면 그 원소를 파괴합니다.

```luau skip
        if ctx.Prev then
            return ctx.Prev
        end
```

이미 만든 원소가 있으면 그대로 돌려줍니다. 다시 만들지 않고 그 자리에 둡니다.

```luau skip
        return Counter { Label = ctx.Item.Label, Start = ctx.Item.Start }
```

처음 보는 `Id`면 카운터를 새로 만듭니다.

모아 보면 이렇습니다.

```luau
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
        },

        list,
    }
end
```

진입점에서는 12장의 `row`와 `Counter` require 줄을 지우고, 그 자리에 보드를 놓습니다. 13장에서 넘긴 `Watch`와 `Children`도 `row`와 함께 빠집니다.

```luau
-- 파일 머리
const CounterBoard = require("@game/ReplicatedStorage/Client/UI/CounterBoard")

-- … screen 줄 아래에 이어집니다
const rows = q.Source({
    { Id = "a", Label = "왼쪽", Start = 0 },
    { Id = "b", Label = "오른쪽", Start = 10 },
})

const board = CounterBoard { Rows = rows }
board.Parent = screen
```

**실행하면** 12장처럼 카운터 둘이 나란히 뜹니다. 다만 이제 개수를 정하는 것은 `rows`입니다.

---

## 3. 데이터를 바꾸면 필요한 것만 바뀝니다

카운터를 하나씩 더하는 버튼을 보드에 답니다.

```luau skip
-- 파일 머리
const TextButton = q.Elem "TextButton"
local nextId = 0 -- 보드가 여럿이어도 Id가 겹치지 않게 파일에 하나만 둔다
```

```luau skip
        list,

        TextButton {
            Size = UDim2.fromOffset(120, 40),
            Text = "+ 카운터",
            Activated = function()
                nextId += 1
                table.insert(props.Rows:Get(), { Id = `new{nextId}`, Label = "새 카운터", Start = 0 })
                props.Rows:Emit()
            end,
        },
```

`list` 다음 자리에 버튼을 더합니다. 누르면 `rows`의 배열에 항목을 하나 더하고 `:Emit()`으로 알립니다.

`Id`는 늘어나기만 하는 `nextId`로 만듭니다. 배열 길이로 만들면 항목을 지운 뒤 같은 `Id`가 다시 생겨 `Quad0145 Slot:List: duplicate key`로 막힙니다.

**실행하면** 누를 때마다 카운터가 하나씩 늘어납니다. 눈여겨볼 것은 일어나지 않는 일입니다.

- 있던 `a`·`b` 카운터는 다시 만들어지지 않습니다. `ctx.Prev`를 그대로 돌려줬기 때문이고, 올려 둔 카운트도 그대로 남습니다.
- `Counter { … }`는 새 `Id` 하나에만 불립니다.
- 배열에서 항목을 빼면 그 `Id`에 `q.KeyGone`이 와서 그 카운터가 파괴됩니다.

`updateFn`이 돌려줄 수 있는 것은 넷입니다.

| 돌려주는 것 | 일어나는 일 |
|---|---|
| `ctx.Prev` | 그 원소를 그대로 둡니다 |
| 새 원소 | 그 자리에 놓습니다. `ctx.Prev`가 있었으면 그것을 파괴하고 바꿉니다 |
| `nil` 또는 `q.None` | 그 `Id`를 버리고 원소를 파괴합니다 |
| `q.Detach` | 원소를 트리에서 떼되 파괴하지 않고 들고 있습니다. 같은 `Id`가 다시 오면 `ctx.Prev`를 돌려줘 그대로 다시 붙입니다 |

`:List`는 원소를 넣기만 하고 화면에 보이는 순서는 정하지 않습니다. 이 예제는 항목을 뒤에 붙이기만 해서 `UIListLayout`에 맡겼습니다. 항목이 배열 중간에 끼어들 수 있다면 `LayoutOrder`를 직접 채웁니다.

---

## 4. 이미 있는 항목의 값이 바뀔 때

`ctx.Prev`를 돌려주는 갈래는 원소를 다시 만들지 않습니다. 그래서 지금 `CounterBoard`는 `rows`에서 어떤 항목의 `Label`을 바꿔도 화면이 그대로입니다.

바뀌는 값은 `Source<T>`에 담아 두고, 그 `Source<T>`만 `:Set`합니다. `updateFn`의 두 번째 반환값이 그 `Source<T>`를 들고 있을 자리입니다.

```luau skip
    const label = q.Source(ctx.Item.Label)
    return TextLabel { Text = label }, label
```

새로 만들 때 `Source<string>`을 만들어 꽂고, 두 번째 값으로 돌려줍니다. quad는 이 값을 그 `Id`에 붙여 두었다가 다음 호출의 `ctx.UserData`로 돌려줍니다.

```luau skip
    if ctx.Prev then
        ctx.UserData:Set(ctx.Item.Label)
        return ctx.Prev, ctx.UserData
    end
```

이미 있는 원소면 그 `Source<string>`에 새 라벨을 넣고, 원소와 `Source<string>`을 그대로 돌려줍니다. 두 번째 값을 빼먹으면 다음 호출에서 `ctx.UserData`가 `nil`로 옵니다.

빠진 `Id`에서는 두 번째 값을 돌려주지 않습니다. 돌려주면 그 값이 목록이 사는 동안 계속 붙잡혀 있습니다.

모아 보면 이렇습니다. 라벨만 있는 작은 목록으로, 라벨 하나를 바꾸고 항목 하나를 더해 봅니다.

```luau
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

**실행하면** `3`, `왼쪽(수정)`, `true`가 찍힙니다. `a`의 라벨은 같은 인스턴스인 채 글자만 바뀌었고, 새로 만들어진 것은 `c` 하나뿐입니다.

---

## 5. 원소가 하나뿐일 때 — `:Single`

11장 6절에서는 자식 하나를 갈아 끼울 때 `State<T>`를 자리에 놓았고, 그 자리에서는 `Offset`을 받을 수 없었습니다. `Offset`이 필요하면 `:Single`을 겁니다.

```luau skip
const single = q.Slot():Single(cur, function(ctx)
    …
end)
```

`:Single`은 원소가 많아야 하나인 `:List`입니다. 배열 대신 값 하나를 담은 `State<T>`를 받습니다. `updateFn`은 `:List`와 같은 `ctx`를 받고, 돌려줄 수 있는 것도 위 표와 같습니다. 값이 비면 `ctx.Item`으로 `q.KeyGone`이 옵니다.

`ctx.Offset`은 11장의 `Offset`입니다. 이 `Slot<T>` 앞에 놓인 자식의 수를 담은 `State<number>`입니다.

모아 보면 이렇습니다. 앞에 자식이 늘면 `LayoutOrder`가 따라 밀리는지 봅니다.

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

**실행하면** `4`와 `5`가 찍힙니다(`single:Get(1)`은 이 `Slot<T>`의 첫 원소입니다). `single` 앞에는 `머리`와 `top`의 둘이 있어 `Offset`이 3이고, `top`이 하나 늘자 4로 밀립니다.

11장 6절처럼 자리에 놓은 `State<T>`는 옛 원소를 떼기만 했지만, `:Single`은 새 원소로 바꿀 때 옛 원소를 파괴합니다.

---

## 이해 점검

```quiz
# 이미 만든 원소를 그대로 두기

`updateFn`에서 `ctx.Prev`를 그대로 돌려주면 어떻게 되나요?

- [x] 그 원소를 다시 만들지 않고 그 자리에 둡니다
- [ ] 그 원소를 파괴하고 같은 모양으로 새로 만듭니다
- [ ] 그 원소를 트리에서 떼어 들고 있습니다

`ctx.Prev`는 그 `Id`로 지난번에 만든 원소입니다. 그대로 돌려주면 다시 만들지 않습니다. 떼어서 들고 있는 것은 `q.Detach`를 돌려줄 때입니다.
```

```quiz
# 이미 있는 항목의 라벨이 바뀔 때

`ctx.Prev`를 돌려주는 갈래에서 바뀐 라벨을 화면에 보이려면 어떻게 하나요?

- [ ] quad가 바뀐 `ctx.Item`을 보고 그 원소의 프로퍼티를 알아서 고칩니다
- [ ] 두 번째 값으로 바뀐 라벨 문자열을 돌려줍니다
- [x] 새로 만들 때 꽂아 둔 `Source<string>`을 두 번째 값으로 돌려 두고, 다음 호출에서 `ctx.UserData`로 받아 `:Set`합니다

두 번째 값은 다음 호출의 `ctx.UserData`가 될 뿐 화면을 바꾸지 않습니다. 프로퍼티에 꽂힌 `Source<string>`을 `:Set`해야 화면이 바뀝니다.
```

---

## 더 알고 싶다면

- `:List`·`:Single`의 전체 계약(`ctx`의 다섯 필드, `q.Detach`, 원소를 파괴하지 않는 `OwnsElements = false`, 에러 문구) — [레퍼런스: `slot:List`](../reference/core/06-slot.md#slotlistdata-updatefn-keyfn-opts)
- `--!strict`에서 `:Single`에 타입 붙이기 — [레퍼런스: `slot:Single`](../reference/core/06-slot.md#slotsinglestate-updatefn-opts)
- 수백 개가 넘는 목록, 데이터 순서대로 `LayoutOrder` 채우기 — [03. `Slot:List`로 긴 목록 다루기](../how-to/03-long-lists-and-windowing.md)
