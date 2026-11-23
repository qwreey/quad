---
title: "17. 움직이게 하기 — Tween과 Animate"
description: "프로퍼티에 흘려보내는 값을 q.Tween으로 감싸 부드럽게 넘어가게 하고, 끝났을 때를 콜백으로 알고, 같은 일을 :Apply(q.Animate { … }) 한 줄로 줄입니다"
---
# [시작하기] 17. 움직이게 하기 — `Tween`과 `Animate`

> **대상 독자**: [16. 설정값 여럿을 한 곳에 담기](./16-store.md)를 끝낸 개발자
> **목표**: 카운터의 색이 툭 튀지 않고 부드럽게 넘어가게 만들기

`TweenService`를 직접 부르지 않아도 됩니다. 프로퍼티로 흘려보내는 값을 감싸기만 하면 됩니다. 먼저 손으로 감싸 보고, 그다음 같은 일을 한 줄로 줄입니다.

16장 코드에 이어서 `Counter.luau`를 고칩니다.

---

## 1. 값을 감싸는 `q.Tween`

```luau skip
return q.Tween { Value = Color3.fromRGB(255, 215, 0), Time = 0.6 }
```

`q.Tween`은 값 하나를 감싼 `Tween<T>`를 만듭니다. 프로퍼티에 이 값이 오면, 지금 값에서 `Value`까지 `Time`초에 걸쳐 옮겨 갑니다.

```luau skip
            TextColor3 = count:Compute(function(c)
                const n = c:Get()
                const isMilestone = n > 0 and n % 10 == 0
                return q.Tween {
                    Value = if isMilestone then Color3.fromRGB(255, 215, 0) else Color3.fromRGB(255, 255, 255),
                    Time = if isMilestone then 0.6 else 0.2,
                }
            end),
```

숫자 라벨의 `TextColor3`를 이렇게 바꿉니다. 카운트가 10의 배수면 금색으로 0.6초, 아니면 흰색으로 0.2초입니다.

**실행하면** 왼쪽 카운터를 보폭 1로 열 번 누를 때 숫자가 천천히 금색이 되고, 한 번 더 누르면 빠르게 흰색으로 돌아옵니다.

1~9번째 클릭에는 아무 일도 없습니다. 목표 `Value`가 지난번과 같으면 새로 움직이지 않기 때문입니다. 처음 그릴 때도 움직이지 않고 그 값으로 바로 찍힙니다. 그래서 10에서 시작하는 오른쪽 카운터는 처음부터 금색입니다.

`Time`처럼 옵션을 값마다 다르게 줄 수 있는 것이 이 모양의 장점입니다.

### 1-1. 끝났을 때 알기 — `Started`·`Completed`·`Cancelled`

금색으로 넘어가는 동안만 버튼 글자를 ✨로 바꿔 봅니다.

```luau skip
    const flash = q.Source(false)
```

반짝이는 중인지를 담을 `Source<boolean>`입니다. `countText` 아래에 둡니다.

```luau skip
                    Started = function() flash:Set(isMilestone) end,
                    Completed = function() flash:Set(false) end,
                    Cancelled = function() flash:Set(false) end,
```

1절의 `q.Tween { … }` 안에 이 세 줄을 더합니다.

- `Started`는 움직이기 시작할 때 불립니다. 금색으로 갈 때만 `flash`를 켭니다.
- `Completed`는 끝까지 갔을 때만 불립니다.
- `Cancelled`는 도중에 다른 값이 와서 끊겼을 때 불립니다.

```luau skip
            Text = flash:Compute(function(f, previous, step)
                return if f:Get() then "✨" else `+ {step:Get()}`
            end, settings.Step),
```

버튼의 `Text`는 `flash`를 따릅니다. 16장에서 단 보폭 글자가 사라지지 않게 `settings.Step`도 뒤에 적어 같이 봅니다.

**실행하면** 10번째 클릭에 버튼 글자가 ✨로 바뀌었다가 0.6초 뒤 `+ 1`로 돌아옵니다. 금색으로 가는 도중에 한 번 더 누르면 그 움직임이 끊겨 `Cancelled`가 불리고, 글자가 바로 돌아옵니다. `Cancelled` 줄을 빼면 이때 ✨가 남습니다.

처음 그릴 때처럼 움직이지 않고 바로 찍히면 `Started`와 `Completed`가 그 자리에서 이어 불립니다. 그래서 오른쪽 카운터도 ✨ 없이 시작합니다. 목표가 같아 건너뛸 때는 아무것도 불리지 않습니다.

콜백에서 버튼을 직접 고치지 않고 `flash`를 거쳐 `Text`로 흘렸습니다. 이렇게 하면 버튼 글자를 정하는 곳이 `Text` 한 곳으로 남습니다.

---

## 2. 옵션이 늘 같을 때 — `:Apply(q.Animate { … })`

반짝이는 동안 버튼 배경도 금색으로 바꿉니다. 이번에는 금색으로 갈 때나 돌아올 때나 0.2초면 됩니다.

```luau skip
            BackgroundColor3 = flash:Compute(function(f)
                return if f:Get() then Color3.fromRGB(255, 215, 0) else theme.Accent
            end):Apply(q.Animate { Time = 0.2 }),
```

계산은 색만 고릅니다. 뒤에 붙인 `:Apply(q.Animate { Time = 0.2 })`가 값이 바뀔 때마다 그 값을 `q.Tween`으로 감쌉니다. 1절에서 손으로 하던 일입니다.

`q.Animate`의 옵션은 `Value`만 빼고 `q.Tween`과 같습니다. 옵션 자리에 `State<T>`를 넣을 수도 있는데, 옵션만 바뀌어서는 다시 움직이지 않고 다음에 값이 바뀔 때 새 옵션이 쓰입니다.

`:Apply`가 돌려준 `State<T>`에는 색이 아니라 `Tween<Color3>`이 담겨 있습니다. 프로퍼티에만 꽂고, 거기서 다시 `:Compute`하지 않습니다.

모아 보면 `Counter.luau`는 이렇습니다.

```luau
-- (Counter.luau — 17장에서 고친 전체)
const q = require("./Quad")
const Theme = require("./Theme")
const Settings = require("./Settings")

const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

return function(props)
    const theme = props.Ctx:Get(Theme.Provider)
    const settings = props.Ctx:Get(Settings.Provider)
    const count = q.Source(props.Start or 0)

    const countText = count:Compute(function(c)
        return `{props.Label}: {c:Get()}`
    end)
    const flash = q.Source(false)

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
                return if f:Get() then Color3.fromRGB(255, 215, 0) else theme.Accent
            end):Apply(q.Animate { Time = 0.2 }),
            TextColor3 = Color3.fromRGB(255, 255, 255),
            Text = flash:Compute(function(f, previous, step)
                return if f:Get() then "✨" else `+ {step:Get()}`
            end, settings.Step),
            UICorner = 8,

            Activated = function()
                count:Set(count:Get() + settings.Step:Get())
            end,
        },

        props.Children or q.None,
        if props.Watch then props.Watch(count) else q.None,
    }
end
```

**실행하면** 10의 배수에 닿을 때마다 숫자가 금색으로 넘어가고, 그동안 버튼도 금색 ✨가 됩니다.

값마다 옵션이 달라야 하면 1절처럼 `:Compute` 안에서 `q.Tween`을 만들고, 옵션이 늘 같으면 `q.Animate`를 붙입니다.

---

## 이해 점검

```quiz
# 같은 목표가 다시 올 때

프로퍼티에 꽂힌 `State<T>`가 지난번과 같은 `Value`의 `q.Tween`을 다시 내놓으면 어떻게 되나요?

- [x] 새로 움직이지 않고, 그 `Tween<T>`의 콜백도 불리지 않습니다
- [ ] 같은 값까지 `Time`초 동안 다시 움직입니다
- [ ] 움직이지 않고 그 값을 바로 찍은 뒤 `Started`와 `Completed`를 부릅니다

`q.Tween`은 목표 `Value`가 바뀔 때만 움직입니다. 바로 찍고 `Started`와 `Completed`를 잇달아 부르는 것은 처음 그릴 때입니다.
```

```quiz
# 움직이는 도중에 새 값이 오면

`q.Tween`이 움직이는 도중에 그 프로퍼티로 다른 목표의 값이 오면, 움직이던 `Tween<T>`의 어느 콜백이 불리나요?

- [ ] `Completed`
- [x] `Cancelled`
- [ ] 아무것도 불리지 않습니다

`Completed`는 끝까지 갔을 때만 불립니다. 도중에 새 값이 와서 끊기면 `Cancelled`가 불립니다.
```

---

## 더 알고 싶다면

- `Style`·`Direction`·`DelayTime`·`Override` 같은 옵션 전부, `Tween`을 받을 수 있는 프로퍼티 타입, 모션 줄이기 설정을 꽂는 `CanAnimate`, `Completed`에서 다음 움직임을 잇는 법 — [레퍼런스: `Tween`과 `Animate`](../reference/roblox/06-tween-animate.md)
- 테마 색을 토큰으로 두고 바꿀 때 움직임 얹기 — [05. 디자인 토큰과 테마 전환](../how-to/05-theme-and-dynamic-styling.md)
