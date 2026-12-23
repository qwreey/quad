---
title: "16. 층을 건너 값 넘기기 — q.Context"
description: "값을 Context 하나에 담아 넘기고, 중간 컴포넌트는 안을 모른 채 건네기만 하게 합니다"
---
# [시작하기] 16. 층을 건너 값 넘기기 — q.Context

> **대상 독자**: [15. 목록 만들기](./15-lists.md)를 끝낸 개발자  
> **목표**: 진입점에서 정한 강조 색을, CounterBoard가 모르는 채로 Counter까지 내려보내기

진입점이 CounterBoard를 띄우고, CounterBoard가 Counter를 띄웁니다. 진입점에서 정한 강조 색을 Counter가 쓰게 하려면, 그 색을 쓰지 않는 CounterBoard까지 props로 받아 넘겨야 합니다. 이 장에서는 값을 `Context` 하나에 담아, 중간 층은 그것만 넘기게 합니다.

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

`q.Context.Provider`는 `Context`에 값을 담고 꺼낼 때 쓰는 `Provider<T>`를 만듭니다. T는 담고 꺼낼 값의 타입입니다. 이름은 에러 메시지에 찍힐 뿐이라, 같은 이름으로 두 번 만들어도 서로 다른 `Provider<T>`입니다.

담는 쪽과 꺼내는 쪽이 같은 `Provider<T>`를 써야 하므로, 둘 다 require할 수 있는 모듈에 둡니다.

---

## 2. `Context`에 담아 넘기기 — `q.Context()`

```luau skip
const ctx = q.Context():Set(Theme.Provider, {
    Accent = Color3.fromRGB(0, 162, 255),
})
```

`q.Context()`는 빈 `Context`를 만들고, `:Set(provider, 값)`은 그 `Provider<T>`로 값을 담습니다.

```luau skip
const board = CounterBoard { Ctx = ctx }
```

진입점은 ctx를 `Ctx` prop으로 보드에 넘깁니다.

```luau skip
        Counter { Label = "왼쪽", Start = 0, Ctx = props.Ctx },
```

CounterBoard는 받은 `Context`를 열어 보지 않고 Counter에 그대로 건넵니다. Theme을 require하지도 않아서, Context에 무엇이 늘어도 이 파일은 그대로입니다.

`Context`는 이렇게 손으로 넘깁니다. React의 Context처럼 트리를 거슬러 올라가 찾아 주지 않습니다. 줄어드는 것은 중간 층이 알아야 할 이름이지, 넘기는 일 자체가 아닙니다.

---

## 3. 말단에서 꺼내기 — `:Get`

```luau skip
    const theme = props.Ctx:Get(Theme.Provider)
```

Counter는 자기가 쓸 `Provider<T>`로 값을 꺼냅니다. `:Get`은 그 `Provider<T>`로 담긴 값을 돌려줍니다.

담긴 값이 없으면 `:Get`은 [`Quad0038`](../reference/errors/01-core-reactive.md#quad0038) 에러를 냅니다. 없을 수도 있는 값은 `:Peek`으로 꺼냅니다. `:Peek`은 값이 없으면 nil을 돌려줍니다.

```luau skip
            BackgroundColor3 = theme.Accent,
```

꺼낸 색은 버튼의 BackgroundColor3에 씁니다.

모아 보면 이렇습니다.

<!-- tabs: Counter.luau, CounterBoard.luau, Main.client.luau -->
```luau collapse={4-8,11-33,35-45}
-- 새 파일: ReplicatedStorage/Client/UI/Counter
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
    }
end
```

```luau collapse={2-7,10-18}
-- 새 파일: ReplicatedStorage/Client/UI/CounterBoard
const q = require("./Quad")
const Counter = require("./Counter")

const Frame = q.Elem "Frame"
const UIListLayout = q.Elem "UIListLayout"

return function(props)
    return Frame {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(420, 120),
        BackgroundTransparency = 1,

        UIListLayout {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 12),
        },

        Counter { Label = "왼쪽", Start = 0, Ctx = props.Ctx },
        Counter { Label = "오른쪽", Start = 10, Ctx = props.Ctx },
    }
end
```

```luau
-- 파일 머리: 01장의 줄 아래에 CounterBoard와 Theme을 둔다
const CounterBoard = require("@game/ReplicatedStorage/Client/UI/CounterBoard")
const Theme = require("@game/ReplicatedStorage/Client/UI/Theme")

-- … screen 줄 아래에 이어집니다
const ctx = q.Context():Set(Theme.Provider, {
    Accent = Color3.fromRGB(0, 162, 255),
})

const board = CounterBoard { Ctx = ctx }
board.Parent = screen
```
<!-- /tabs -->

**실행하면** 카운터 버튼이 모두 Context에 담은 파란색으로 칠해집니다. `Accent`를 다른 색으로 바꿔 다시 실행하면 버튼 색도 바뀝니다. 그동안 CounterBoard는 손대지 않았습니다.

---

## 4. `:Set`은 부른 그 Context를 바꿉니다

`:Set`은 값을 담은 뒤 같은 Context를 돌려줍니다. 그래서 여럿을 담을 때 이어 쓸 수 있습니다.

```luau skip
const ctx = q.Context()
    :Set(Theme.Provider, theme)
    :Set(Locale.Provider, locale)
```

이어 쓰는 모양은 10장의 Modifier와 닮았지만 하는 일은 다릅니다.

- Modifier의 메서드는 새 Modifier를 돌려줍니다. 원래 Modifier는 그대로입니다.
- Context의 `:Set`은 부른 그 Context에 값을 담고, 그 Context를 돌려줍니다. 새 Context는 생기지 않습니다.

그래서 이미 넘긴 Context에 `:Set`하면, 넘겨받은 쪽이 들고 있는 Context에도 그 값이 담깁니다.

---

## 이해 점검

```quiz
# 같은 이름의 Provider

Main.client.luau와 Counter.luau가 각자 `q.Context.Provider("Theme")`를 만들었습니다. Main은 자기 것으로 `:Set`하고, Counter는 자기 것으로 `:Get`합니다. 어떻게 되나요?

- [ ] 이름이 같아서 담긴 값이 꺼내집니다
- [ ] nil이 돌아옵니다
- [x] 담긴 값이 없다는 에러가 납니다

이름은 에러 메시지에 찍힐 뿐이라 둘은 서로 다른 `Provider<T>`입니다. 담기지 않은 `Provider<T>`로 `:Get`하면 [`Quad0038`](../reference/errors/01-core-reactive.md#quad0038)이 나고, nil을 돌려주는 것은 `:Peek`입니다.
```

---

## 더 알고 싶다면

- `Provider<T>`에 타입 붙이기, Context를 복제하는 API가 없는 이유, `:Set`에 nil을 넣을 때의 에러 — [레퍼런스: Context / Provider](../reference/sugar/01-context.md)
- 테마 색을 토큰으로 두고 화면 전체를 바꾸기 — [05. 다크 테마와 라이트 테마](../how-to/05-theme-and-dynamic-styling.md)
