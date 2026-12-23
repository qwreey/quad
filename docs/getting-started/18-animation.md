---
title: "18. 움직이게 하기 — Tween과 Animate"
description: "프로퍼티에 흘려보내는 값을 q.Tween으로 감싸 부드럽게 넘어가게 하고, 끝났을 때를 콜백으로 알고, 같은 일을 :Apply(q.Animate { … }) 한 줄로 줄입니다"
---
# [시작하기] 18. 움직이게 하기 — Tween과 Animate

> **대상 독자**: [17. 설정값 여럿을 한 곳에 담기](./17-store.md)를 끝낸 개발자  
> **목표**: 카운터의 색이 툭 튀지 않고 부드럽게 넘어가게 만들기

quad는 Roblox의 TweenService로 프로퍼티를 움직입니다. `TweenService:Create`를 직접 부르는 대신, 프로퍼티로 흘려보내는 값을 감쌉니다. 먼저 손으로 감싸 보고, 그다음 같은 일을 한 줄로 줄입니다.

---

## 1. 값을 감싸는 `q.Tween`

```luau skip
return q.Tween { Value = Color3.fromRGB(255, 215, 0), Time = 0.6 }
```

`q.Tween`은 값 하나를 감싼 `Tween<T>`를 만듭니다. 프로퍼티에 이 값이 오면, quad는 그 프로퍼티를 `Value`로 보내는 트윈을 TweenService로 만들어 재생합니다. `Time`을 비롯한 옵션은 `TweenInfo`에 그대로 들어갑니다.

```luau collapse={1-25,34-51}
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
            TextScaled = true,
            Text = countText,
            TextColor3 = count:Compute(function(c)
                const n = c:Get()
                const isMilestone = n > 0 and n % 10 == 0
                return q.Tween {
                    Value = if isMilestone then Color3.fromRGB(255, 215, 0) else Color3.fromRGB(255, 255, 255),
                    Time = if isMilestone then 0.6 else 0.2,
                }
            end),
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

숫자 라벨의 TextColor3에 꽂으면, 카운트가 10의 배수일 때 금색으로 0.6초, 아니면 흰색으로 0.2초에 걸쳐 넘어갑니다.

목표 Value가 지난번과 같으면 새로 움직이지 않습니다. 처음 그릴 때도 움직이지 않고 그 값으로 바로 찍힙니다.

### 1-1. 끝났을 때 알기 — `Started`·`Completed`·`Cancelled`

금색으로 넘어가는 동안만 버튼 글자를 ✨로 바꿔 봅니다.

```luau skip
    const flash = q.Source(false)
```

반짝이는 중인지를 담을 `Source<boolean>`입니다.

```luau skip
                    Started = function() flash:Set(isMilestone) end,
                    Completed = function() flash:Set(false) end,
                    Cancelled = function() flash:Set(false) end,
```

위 `q.Tween { … }` 안에 콜백 셋을 더합니다.

- `Started`는 움직이기 시작할 때 불립니다.
- `Completed`는 끝까지 갔을 때만 불립니다.
- `Cancelled`는 도중에 다른 값이 와서 끊겼을 때 불립니다.

처음 그릴 때처럼 움직이지 않고 바로 찍히면 Started와 Completed가 그 자리에서 이어 불립니다. 목표가 같아 건너뛸 때는 아무것도 불리지 않습니다.

```luau collapse={1-44,48-57}
-- 새 파일: ReplicatedStorage/Client/UI/Counter
const q = require("./Quad")

const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

return function(props)
    const count = q.Source(props.Start or 0)
    const flash = q.Source(false)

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
            TextScaled = true,
            Text = countText,
            TextColor3 = count:Compute(function(c)
                const n = c:Get()
                const isMilestone = n > 0 and n % 10 == 0
                return q.Tween {
                    Value = if isMilestone then Color3.fromRGB(255, 215, 0) else Color3.fromRGB(255, 255, 255),
                    Time = if isMilestone then 0.6 else 0.2,
                    Started = function() flash:Set(isMilestone) end,
                    Completed = function() flash:Set(false) end,
                    Cancelled = function() flash:Set(false) end,
                }
            end),
        },

        TextButton {
            Size = UDim2.new(1, -24, 0, 40),
            Position = UDim2.new(0, 12, 1, -52),
            BackgroundColor3 = Color3.fromRGB(0, 162, 255),
            TextColor3 = Color3.fromRGB(255, 255, 255),
            Text = flash:Compute(function(f)
                return if f:Get() then "✨" else "+ 1"
            end),
            UICorner = 8,

            Activated = function()
                count:Set(count:Get() + 1)
            end,
        },

        props.Children or q.None,
    }
end
```

버튼의 Text는 flash를 따릅니다. 콜백에서 버튼을 직접 고치지 않고 flash를 거치면, 버튼 글자를 정하는 곳이 Text 한 곳으로 남습니다.

---

## 2. 옵션이 늘 같을 때 — `:Apply(q.Animate { … })`

반짝이는 동안 버튼 배경도 금색으로 바꿉니다. 이번에는 금색으로 갈 때나 돌아올 때나 0.2초면 됩니다.

```luau skip
            BackgroundColor3 = flash:Compute(function(f)
                return if f:Get() then Color3.fromRGB(255, 215, 0) else Color3.fromRGB(0, 162, 255)
            end):Apply(q.Animate { Time = 0.2 }),
```

뒤에 붙인 `:Apply(q.Animate { Time = 0.2 })`가 값이 바뀔 때마다 그 값을 q.Tween으로 감쌉니다. `q.Animate`의 옵션은 Value만 빼고 q.Tween과 같습니다.

이렇게 돌려받은 `State<T>`에는 값이 아니라 `Tween<T>`가 담겨 있습니다. 프로퍼티에만 꽂고, 거기서 다시 `:Compute`하지 않습니다.

모아 보면 이렇습니다.

<!-- tabs: Counter.luau, Main.client.luau -->
```luau collapse={2-7,11-39,50-58}
-- 새 파일: ReplicatedStorage/Client/UI/Counter
const q = require("./Quad")

const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

return function(props)
    const count = q.Source(props.Start or 0)
    const flash = q.Source(false)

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
            TextScaled = true,
            Text = countText,
            TextColor3 = count:Compute(function(c)
                const n = c:Get()
                const isMilestone = n > 0 and n % 10 == 0
                return q.Tween {
                    Value = if isMilestone then Color3.fromRGB(255, 215, 0) else Color3.fromRGB(255, 255, 255),
                    Time = if isMilestone then 0.6 else 0.2,
                    Started = function() flash:Set(isMilestone) end,
                    Completed = function() flash:Set(false) end,
                    Cancelled = function() flash:Set(false) end,
                }
            end),
        },

        TextButton {
            Size = UDim2.new(1, -24, 0, 40),
            Position = UDim2.new(0, 12, 1, -52),
            BackgroundColor3 = flash:Compute(function(f)
                return if f:Get() then Color3.fromRGB(255, 215, 0) else Color3.fromRGB(0, 162, 255)
            end):Apply(q.Animate { Time = 0.2 }),
            TextColor3 = Color3.fromRGB(255, 255, 255),
            Text = flash:Compute(function(f)
                return if f:Get() then "✨" else "+ 1"
            end),
            UICorner = 8,

            Activated = function()
                count:Set(count:Get() + 1)
            end,
        },

        props.Children or q.None,
    }
end
```

```luau collapse={1-6,8-17}
-- 파일 머리: 01장의 줄 아래에 생성자와 Counter를 둔다
const Frame = q.Elem "Frame"
const UIListLayout = q.Elem "UIListLayout"
const Counter = require("@game/ReplicatedStorage/Client/UI/Counter")

-- … screen 줄 아래에 이어집니다
const row = Frame {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(420, 120),
    BackgroundTransparency = 1,

    UIListLayout {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 12),
    },

    Counter { Label = "왼쪽", Start = 0 },
    Counter { Label = "오른쪽", Start = 10 },
}
row.Parent = screen
```
<!-- /tabs -->

**실행하면** 왼쪽 카운터를 열 번 누를 때 숫자가 천천히 금색이 되고, 그동안 버튼도 금색 ✨가 되었다가 0.6초 뒤 "+ 1"로 돌아옵니다. 한 번 더 누르면 숫자가 빠르게 흰색으로 돌아옵니다. 금색으로 가는 도중에 누르면 움직임이 끊겨 Cancelled가 불리고, 버튼 글자가 바로 돌아옵니다.

10에서 시작하는 오른쪽 카운터는 처음 그릴 때 바로 찍혀서 처음부터 금색이고, ✨ 없이 시작합니다.

값마다 옵션이 달라야 하면 1절처럼 계산 안에서 `q.Tween`을 만들고, 옵션이 늘 같으면 `q.Animate`를 붙입니다.

---

## 이해 점검

```quiz
# 같은 목표가 다시 올 때

이 장의 Counter에서 카운트가 11에서 12로 오르면, 숫자 라벨의 TextColor3에는 무슨 일이 일어나나요?

- [ ] 흰색에서 흰색으로 0.2초 움직이고, Started와 Completed가 불립니다
- [x] 새로 움직이지 않고, 콜백도 하나도 불리지 않습니다
- [ ] 흰색을 바로 찍고, Started와 Completed를 잇달아 부릅니다

계산은 다시 돌아 새 `q.Tween`이 나오지만, 목표 Value가 지난번과 같은 흰색이라 건너뜁니다. 바로 찍고 두 콜백을 잇달아 부르는 것은 처음 그릴 때입니다.
```

---

## 더 알고 싶다면

- Style, Direction, DelayTime, Override 같은 옵션 전부, Tween을 받을 수 있는 프로퍼티 타입, 모션 줄이기 설정을 꽂는 `CanAnimate`, Completed에서 다음 움직임을 잇는 법 — [레퍼런스: Tween과 Animate](../reference/roblox/06-tween-animate.md)
- 테마 색을 토큰으로 두고 바꿀 때 움직임 얹기 — [05. 다크 테마와 라이트 테마](../how-to/05-theme-and-dynamic-styling.md)
