---
title: "15. 층을 건너 값 넘기기 — q.Context"
description: "값을 Context 하나에 담아 넘기고, 중간 컴포넌트는 안을 모른 채 건네기만 하게 합니다"
---
# [시작하기] 15. 층을 건너 값 넘기기 — `q.Context`

> **대상 독자**: [14. 목록 만들기](./14-lists.md)를 끝낸 개발자
> **목표**: 진입점에서 정한 강조 색을, `CounterBoard`가 모르는 채로 `Counter`까지 내려보내기

이제 화면은 진입점, `CounterBoard`, `Counter` 세 층입니다. 진입점에서 정한 강조 색을 `Counter`가 쓰게 하려면, props로는 쓰지도 않는 `CounterBoard`까지 그 색을 받아 넘겨야 합니다. 이 장에서는 값을 `Context` 하나에 담아, 중간 층은 그것만 넘기게 합니다.

14장 코드에 이어서 고칩니다.

---

## 1. `Provider<T>` 만들기 — `q.Context.Provider`

`src/client/UI/Theme.luau`를 만들고 아래를 넣습니다.

```luau
-- 새 파일: ReplicatedStorage/Client/UI/Theme
const q = require("./Quad")

return {
    Provider = q.Context.Provider("Theme"),
}
```

`q.Context.Provider`는 `Context`에 값을 담고 꺼낼 때 쓰는 `Provider<T>`를 만듭니다. `T`는 그것으로 담고 꺼낼 값의 타입입니다. 이름은 에러 메시지에 찍히는 용도이고, 같은 이름으로 두 번 만들어도 서로 다른 `Provider<T>`입니다.

담는 쪽과 꺼내는 쪽이 같은 `Provider<T>`를 써야 하므로, 둘 다 require할 수 있는 모듈에 둡니다.

---

## 2. `Context`에 담아 넘기기 — `q.Context()`

```luau skip
const ctx = q.Context():Set(Theme.Provider, {
    Accent = Color3.fromRGB(0, 162, 255),
})
```

`q.Context()`는 빈 `Context`를 만듭니다. `:Set(provider, 값)`은 그 `Provider<T>`로 값을 담고 같은 `Context`를 돌려주므로, `ctx`가 곧 값이 담긴 `Context`입니다.

```luau skip
const board = CounterBoard { Rows = rows, Ctx = ctx }
```

진입점은 `ctx`를 `Ctx` prop으로 보드에 넘깁니다.

```luau skip
        return Counter {
            Label = ctx.Item.Label,
            Start = ctx.Item.Start,
            Ctx = props.Ctx,
        }
```

`CounterBoard`의 `updateFn`에서 카운터를 만드는 줄을 이렇게 고칩니다. 받은 `Context`를 열어 보지 않고 `Counter`에 그대로 건넵니다. `ctx.Item`의 `ctx`는 14장의 `updateFn`이 받는 값이고, `Context`는 `props.Ctx`입니다.

`CounterBoard`는 `Theme`을 require하지도 않습니다. `Context`에 무엇이 늘어도 이 파일은 그대로입니다.

---

## 3. 말단에서 꺼내기 — `:Get`

```luau skip
    const theme = props.Ctx:Get(Theme.Provider)
```

`Counter`는 자기가 쓸 `Provider<T>`로 값을 꺼냅니다. `:Get`은 그 `Provider<T>`로 담긴 값을 돌려줍니다.

```luau skip
            BackgroundColor3 = theme.Accent,
```

버튼의 `BackgroundColor3`를 13장의 `highlightColor(count, 10)` 대신 `Context`에서 온 색으로 바꿉니다.

모아 보면 이렇습니다. `Counter.luau`에서는 `Theme`을 require하고, 쓰지 않게 된 `highlightColor`를 지웁니다.

```luau
-- (Counter.luau — 15장에서 고친 전체)
const q = require("./Quad")
const Theme = require("./Theme")

const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

return function(props)
    const theme = props.Ctx:Get(Theme.Provider)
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
            BackgroundColor3 = theme.Accent,
            TextColor3 = Color3.fromRGB(255, 255, 255),
            Text = "+ 1",
            UICorner = 8,

            Activated = function()
                count:Set(count:Get() + 1)
            end,
        },

        props.Children or q.None,
        if props.Watch then props.Watch(count) else q.None,
    }
end
```

진입점에서는 `Context`를 만들어 보드에 넘깁니다.

```luau no-run
-- 파일 머리
const CounterBoard = require("@game/ReplicatedStorage/Client/UI/CounterBoard")
const Theme = require("@game/ReplicatedStorage/Client/UI/Theme")

-- … screen 줄 아래에 이어집니다
const rows = q.Source({
    { Id = "a", Label = "왼쪽", Start = 0 },
    { Id = "b", Label = "오른쪽", Start = 10 },
})

const ctx = q.Context():Set(Theme.Provider, {
    Accent = Color3.fromRGB(0, 162, 255),
})

const board = CounterBoard { Rows = rows, Ctx = ctx }
board.Parent = screen
```

**실행하면** 카운터 버튼이 모두 `Context`에 담은 파란색으로 칠해집니다. `Accent`를 다른 색으로 바꿔 다시 실행하면 버튼 색도 바뀝니다. 그동안 `CounterBoard`는 손대지 않았습니다.

---

## 4. 알아 둘 것

`Context`는 손으로 넘깁니다. React의 Context처럼 트리를 거슬러 올라가 찾아 주지 않습니다. 줄어드는 것은 중간 층이 알아야 할 이름이지, 넘기는 일 자체가 아닙니다. 넘기기를 빠뜨려 `props.Ctx`가 `nil`이면 `:Get`을 부르는 줄에서 Luau 에러(`attempt to index nil with 'Get'`)가 납니다.

담기지 않은 `Provider<T>`로 `:Get`하면 에러가 납니다.

```
Quad0038 Context:Get: no value for Provider(Locale) - the creator of this Context did not :Set it (use :Peek to test)
```

없을 수도 있는 값은 `:Peek`으로 꺼냅니다. `:Peek`은 없으면 `nil`을 돌려줍니다.

`:Get`은 그 순간 담긴 값을 한 번 돌려줄 뿐입니다. 카운터를 만든 뒤에 `Context`에 다른 색을 `:Set`해도, 이미 만든 카운터는 그대로입니다. 실행 중에 바뀌는 값을 내리는 법은 16장에서 봅니다.

---

## 이해 점검

```quiz
# 중간 컴포넌트가 하는 일

`Context`를 받아 아래 컴포넌트에 넘기기만 하는 중간 컴포넌트에 대한 설명으로 옳은 것은 무엇인가요?

- [ ] 쓰이는 `Provider<T>`의 모듈을 require해 `:Get`으로 한 번 꺼내 본 뒤 넘겨야 합니다
- [ ] 아래 컴포넌트가 트리를 거슬러 올라가 `Context`를 찾으므로, 아무것도 넘기지 않아도 됩니다
- [x] 받은 `Context`를 그대로 건네기만 하면 되고, 안에 무엇이 담겼는지 몰라도 됩니다

중간 컴포넌트는 `Provider<T>`를 모른 채 `Context`만 넘깁니다. 다만 `Context`도 props로 손수 넘기는 것이라 넘기는 줄은 있어야 합니다.
```

```quiz
# 읽은 뒤에 바꾼 Context의 값

컴포넌트가 만들 때 `ctx:Get(provider)`로 꺼낸 색을 버튼에 썼습니다. 그 뒤 같은 `ctx`에 `ctx:Set(provider, newColor)`를 하면 이미 만든 버튼은 어떻게 되나요?

- [x] 그대로입니다
- [ ] 새 색으로 바뀝니다
- [ ] 이미 담긴 `Provider<T>`에 다시 `:Set`해서 에러가 납니다

`:Get`은 그 순간 담긴 값을 한 번 돌려줄 뿐이라, 그 뒤에 바꿔도 이미 읽어 간 쪽은 모릅니다. 같은 `Provider<T>`에 다시 `:Set`하면 덮어쓸 뿐 에러는 나지 않습니다.
```

---

## 더 알고 싶다면

- `Provider<T>`에 타입 붙이기, `Context`를 복제하는 API가 없는 이유, `:Set`에 `nil`을 넣을 때의 에러 — [레퍼런스: `Context` / `Provider`](../reference/sugar/01-context.md)
- 토큰을 아래로 내리는 두 방법 — [05. 디자인 토큰과 테마 전환](../how-to/05-theme-and-dynamic-styling.md)
