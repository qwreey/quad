---
title: "14. 함수로 묶기 — :Apply"
description: ":Apply로 q.Operator 계산을 붙이고, 같은 모양의 함수를 직접 만들어 State와 Modifier에 붙이고, 컴포넌트에 함수를 넘겨 안쪽 값을 받아 씁니다"
---
# [시작하기] 14. 함수로 묶기 — :Apply

> **대상 독자**: [13. 컴포넌트에 타입 붙이기](./13-component-types.md)를 끝낸 개발자  
> **목표**: 버튼 색 규칙을 함수로 묶어 Counter에 붙이고, 스타일도 함수로 덧입히기

같은 계산이나 같은 스타일을 여러 곳에 쓸 때는 함수로 묶습니다. 이 장에서는 그런 함수를 `:Apply`로 값 뒤에 붙입니다.

---

## 1. 자기를 함수에 넘기기 — `:Apply`

```luau skip
const plusTen = count:Apply(q.Operator.Sum(10))
```

`x:Apply(f)`는 `f(x)`를 불러 그 결과를 돌려줍니다. 값을 받아 무언가를 만드는 함수를, 그 값 뒤에 바로 붙일 때 씁니다.

`q.Operator.Sum(10)`은 "10을 더한다"는 함수를 돌려줍니다. 그래서 위 줄은 count에 10을 더한 `State<number>`가 됩니다. q.Operator에는 이런 함수가 산술, 논리, 비트 연산마다 들어 있습니다.

```luau
-- 새 예시: 별도 스크립트
const count = q.Source(0)
const plusTen = count:Apply(q.Operator.Sum(10))

print(plusTen:Get())   --> 10

count:Set(5)
print(plusTen:Get())   --> 15
```

**실행하면** 10과 15가 찍힙니다.

Sum처럼 인자를 받는 연산은 불러서 넘기고, 인자가 없는 Not은 `flag:Apply(q.Operator.Not)`처럼 부르지 않고 넘깁니다. Sum을 부르지 않고 넘기면 에러 없이 `State<number>` 대신 함수가 돌아옵니다.

---

## 2. 붙일 함수 직접 만들기

`:Apply`에 붙일 함수는 Sum(10)과 같은 모양으로 만듭니다. 옵션을 받아, `State<T>`를 받는 함수를 돌려줍니다.

```luau skip
local function highlightColor(threshold)
    return function(state)
        return state:Compute(function(c)
            return if c:Get() >= threshold
                then Color3.fromRGB(255, 190, 0)
                else Color3.fromRGB(0, 162, 255)
        end)
    end
end
```

`highlightColor(10)`은 "10 이상이면 노란색"이라는 함수입니다. 그 함수는 `State<number>`를 받아, `:Compute`로 만든 `State<Color3>`를 돌려줍니다.

```luau skip
            BackgroundColor3 = count:Apply(highlightColor(10)),
```

count 뒤에 붙이면 버튼의 BackgroundColor3에 꽂을 `State<Color3>`가 됩니다.

`highlightColor(10)`은 아직 어느 `State<T>`에도 묶이지 않은 함수입니다. 이름을 붙여 두고 여러 곳에 붙일 수 있습니다.

```luau skip
const warnColor = highlightColor(10)

const scoreColor = score:Apply(warnColor)
const comboColor = combo:Apply(warnColor)
```

모아 보면 이렇습니다.

<!-- tabs: Counter.luau, Main.client.luau -->
```luau collapse={2-7,19-41,43-51}
-- 새 파일: ReplicatedStorage/Client/UI/Counter
const q = require("./Quad")

const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

local function highlightColor(threshold)
    return function(state)
        return state:Compute(function(c)
            return if c:Get() >= threshold
                then Color3.fromRGB(255, 190, 0)
                else Color3.fromRGB(0, 162, 255)
        end)
    end
end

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
            BackgroundColor3 = count:Apply(highlightColor(10)),
            TextColor3 = Color3.fromRGB(255, 255, 255),
            Text = "+ 1",
            UICorner = 8,

            Activated = function()
                count:Set(count:Get() + 1)
            end,
        },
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

**실행하면** 카운트가 10 이상인 카운터의 버튼이 노란색이 됩니다. 오른쪽 카운터는 10에서 시작하니 처음부터 노랗습니다.

---

## 3. 스타일 덧입히기 — Modifier에 `:Apply`

```luau skip
local function accent(color)
    return function(mod)
        return mod:BackgroundColor3(color):TextColor3(Color3.fromRGB(255, 255, 255))
    end
end
```

accent(색)도 highlightColor(10)처럼 함수를 돌려줍니다. 그 함수는 Modifier를 받아 두 필드를 덮어쓴 새 Modifier를 돌려줍니다.

```luau skip
    ButtonStyle:Apply(accent(Color3.fromRGB(0, 162, 255))),
```

어느 Modifier에 붙여도 그 위에 두 필드만 덮어씁니다. 원래 스타일은 그대로라서, 기본 스타일 하나에 여러 강조를 덧입혀 쓸 수 있습니다. 색 대신 소스를 넘기면 그 값을 따라갑니다.

```luau collapse={2-8}
-- 새 예시: 별도 스크립트
const TextButton = q.Elem "TextButton"

const ButtonStyle = q.Modifier "TextButton" {
    BorderSizePixel = 0,
    TextSize = 18,
}

local function accent(color)
    return function(mod)
        return mod:BackgroundColor3(color):TextColor3(Color3.fromRGB(255, 255, 255))
    end
end

const accentColor = q.Source(Color3.fromRGB(0, 162, 255))

const button = TextButton {
    ButtonStyle:Apply(accent(accentColor)),
    Text = "+ 1",
}

accentColor:Set(Color3.fromRGB(240, 60, 60))
```

**실행하면** 버튼이 파란색으로 만들어졌다가, 마지막 줄에서 빨간색으로 바뀝니다.

---

## 4. 컴포넌트에 함수 넘기기

[12장 5절](./12-components.md#5-버튼에-적을-것을-넘겨받기--qspread)의 Spread는 부르는 쪽이 미리 만들어 넘깁니다. 그래서 컴포넌트 안에서 만든 count는 Spread에 쓸 수 없습니다.

count를 보고 정해야 한다면 Spread 대신 함수를 넘깁니다. 컴포넌트가 그 함수에 count를 건넵니다.

```luau skip
        TextButton {
            if props.Button then props.Button(count) else q.None,
            Text = "+ 1",
        },
```

받는 쪽은 `props.Button`이 있으면 count를 넘겨 부르고, 돌려받은 것을 버튼의 숫자 키 자리에 놓습니다.

```luau skip
    Button = function(count)
        return q.Spread "TextButton" {
            TextSize = count:Apply(growBy(2)),
            count:Observer(function(c)
                print("지금:", c:Get())
            end),
        }
    end,
```

부르는 쪽은 count를 받아, 그것으로 만든 Spread를 돌려줍니다. 여기서는 count를 따라 커지는 TextSize와, count를 찍는 옵저버를 적었습니다.

함수가 돌려주는 것은 숫자 키 자리에 놓을 수 있는 것이면 됩니다. 옵저버 하나만 돌려줘도 되고, 여럿이면 이렇게 `q.Spread`로 묶습니다.

모아 보면 이렇습니다.

```luau collapse={2-12,19-25}
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextButton = q.Elem "TextButton"

local function growBy(step)
    return function(state)
        return state:Compute(function(c)
            return 14 + c:Get() * step
        end)
    end
end

local function Stepper(props)
    const count = q.Source(0)

    return Frame {
        TextButton {
            if props.Button then props.Button(count) else q.None,
            Text = "+ 1",

            Activated = function()
                count:Set(count:Get() + 1)
            end,
        },
    }
end

const stepper = Stepper {
    Button = function(count)
        return q.Spread "TextButton" {
            TextSize = count:Apply(growBy(2)),
            count:Observer(function(c)
                print("지금:", c:Get())
            end),
        }
    end,
}
--> 지금: 0

const button = stepper:GetChildren()[1]
print(button.TextSize)   --> 14
```

**실행하면** 만들어질 때 `지금: 0`이 찍히고 TextSize는 14입니다. 화면에 붙여 버튼을 누르면, 누를 때마다 `지금: 1`, `지금: 2`가 찍히고 글자가 2씩 커집니다.

---

## 5. 어디서 불러도 됩니다

```luau skip
const extra = if props.Verbose
    then count:Observer(function(t) print(t:Get()) end)
    else q.None
```

옵저버나 이펙트를 만드는 줄은 조건문 안에 있어도 되고 반복문 안에 있어도 됩니다. 만든 값을 숫자 키 자리에 놓기만 하면 됩니다.

React의 Hook처럼 "맨 위에서, 늘 같은 순서로" 부를 필요가 없습니다. 컴포넌트 함수는 한 번만 돌기 때문입니다.

---

## 이해 점검

```quiz
# :Apply가 하는 일

`ButtonStyle:Apply(accent(Color3.fromRGB(240, 60, 60)))`을 한 줄로 부르기만 하고, 버튼은 `TextButton { ButtonStyle, Text = "+ 1" }`로 만들었습니다. 버튼의 배경색은 어떻게 되나요?

- [ ] 빨간색이 됩니다
- [x] 바뀌지 않습니다
- [ ] Modifier에 `:Apply`를 불러 에러가 납니다

`:Apply`는 새 Modifier를 돌려줄 뿐이고 ButtonStyle은 그대로입니다. 돌려받은 Modifier를 숫자 키 자리에 놓아야 빨간색이 됩니다.
```

---

## 더 알고 싶다면

- `mod:Apply`와 Modifier를 합치는 `:Overridden` — [레퍼런스: Modifier](../reference/core/08-modifier.md#modapplyfactory)
- `q.Operator`의 전체 목록, 숫자 전용인 연산, 결과에 타입 적기 — [레퍼런스: Operator](../reference/sugar/02-operator.md)
- `:Apply`에 함수 대신 `__apply`를 가진 객체를 넘기는 모양과 그 에러 — [레퍼런스: `state:Apply(factory)`](../reference/core/03-state.md#stateapplyfactory)
- 재사용 로직을 함수로 빼는 규약, `--!strict`에서 이런 함수에 타입 붙이기 — [01. 컴포넌트 경계 규약과 스타일 합성](../how-to/01-component-conventions.md#6-재사용-로직-추출-hook-규칙의-족쇄가-없는-팩토리)
