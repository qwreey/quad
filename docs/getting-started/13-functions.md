---
title: "13. 함수로 묶기 — :Apply"
description: "State를 돌려주는 함수와 컴포넌트에 넘기는 함수로 반복을 줄이고, :Apply로 q.Operator 계산과 스타일 함수를 붙입니다"
---
# [시작하기] 13. 함수로 묶기 — :Apply

> **대상 독자**: [12. 컴포넌트로 쪼개기](./12-components.md)를 끝낸 개발자
> **목표**: 버튼 색 규칙과 로그 남기기를 함수로 묶어 Counter에 붙이고, 스타일도 함수로 덧입히기

컴포넌트가 인스턴스를 돌려주는 함수였듯이, `State<T>`나 옵저버를 돌려주는 함수도 만들 수 있습니다. 이 장에서는 그런 함수로 Counter를 고칩니다.

12장의 `Counter.luau`와 진입점에 이어서 고칩니다.

---

## 1. `State<T>`를 돌려주는 함수

```luau skip
local function highlightColor(state, threshold)
    return state:Compute(function(c)
        return if c:Get() >= threshold
            then Color3.fromRGB(255, 190, 0)
            else Color3.fromRGB(0, 162, 255)
    end)
end
```

03장 countColor의 "10 이상이면 노랑" 규칙을 함수로 옮겼습니다. 기준이 될 `State<number>`와 문턱 값을 받아, `:Compute`로 만든 `State<Color3>`를 돌려줍니다. `Counter.luau`의 생성자 줄 아래에 둡니다.

```luau skip
            BackgroundColor3 = highlightColor(count, 10),
```

12장에서 색 하나로 두었던 버튼의 `BackgroundColor3`를 이 줄로 바꿉니다. 돌려받은 것이 `State<Color3>`라서 문자 키에 그대로 꽂힙니다.

**실행하면** 카운트가 10 이상인 카운터의 버튼이 노란색이 됩니다. 오른쪽 카운터는 10에서 시작하니 처음부터 노랗습니다.

같은 규칙이 필요한 버튼이 늘어도 `highlightColor(…)` 한 줄씩이면 됩니다.

---

## 2. 컴포넌트에 함수를 넘기기

count는 Counter 안에서 만들어서, 부르는 쪽은 손에 쥘 수 없습니다. 그런데 부르는 쪽에서 "이 카운터가 바뀔 때 로그를 남기고 싶다"면 어떻게 할까요. 부르는 쪽이 함수를 넘기고, Counter가 그 함수에 count를 건네면 됩니다.

```luau skip
        props.Children or q.None,
        if props.Watch then props.Watch(count) else q.None,
    }
```

Counter가 돌려주는 프레임의 맨 끝에 둘째 줄을 더합니다. `props.Watch`가 있으면 count를 넘겨 부르고, 돌려받은 값을 그 자리에 놓습니다. 없으면 q.None이 자리를 채웁니다.

```luau skip
    Counter {
        Label = "왼쪽",
        Start = 0,
        Watch = function(count)
            return count:Observer(function(t)
                print("왼쪽 카운터:", t:Get())
            end)
        end,
    },
```

부르는 쪽은 count를 받아 옵저버를 만들어 돌려줍니다. 그 옵저버는 카운터의 숫자 키 자리에 놓이니, 카운터가 살아 있는 동안 계속 받습니다.

Watch가 돌려주는 것은 숫자 키 자리에 놓일 수 있는 것이면 됩니다. 이펙트도, Modifier도 됩니다.

모아 보면 이렇습니다. 먼저 `Counter.luau` 전체입니다.

```luau
-- (Counter.luau — 13장에서 고친 전체)
const q = require("./Quad")

const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

local function highlightColor(state, threshold)
    return state:Compute(function(c)
        return if c:Get() >= threshold
            then Color3.fromRGB(255, 190, 0)
            else Color3.fromRGB(0, 162, 255)
    end)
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
            BackgroundColor3 = highlightColor(count, 10),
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

진입점의 row에서는 왼쪽 카운터에 `Watch`를 넘깁니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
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

    Counter {
        Label = "왼쪽",
        Start = 0,
        Watch = function(count)
            return count:Observer(function(t)
                print("왼쪽 카운터:", t:Get())
            end)
        end,
    },
    Counter {
        Label = "오른쪽",
        Start = 10,
        Children = q.Slot {
            TextLabel { Text = "덤으로 붙는 자식", TextSize = 12 },
        },
    },
}
row.Parent = screen
```

**실행하면** 왼쪽 카운터가 만들어질 때 `왼쪽 카운터: 0`이 찍히고, 누를 때마다 새 값이 한 줄씩 찍힙니다. Watch를 넘기지 않은 오른쪽 카운터는 아무것도 찍지 않습니다.

---

## 3. 자기를 함수에 넘기기 — `:Apply`

```luau skip
const plusTen = count:Apply(q.Operator.Sum(10))
```

`x:Apply(f)`는 `f(x)`를 불러 그 결과를 돌려줍니다. 1절의 highlightColor처럼 값을 받아 무언가를 만드는 함수를, 그 값 뒤에 바로 붙일 때 씁니다.

### 3-1. 흔한 계산 — `q.Operator`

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

Sum처럼 인자를 받는 연산은 꼭 불러서 넘깁니다. `count:Apply(q.Operator.Sum)`이라고 쓰면 에러 없이 `State<number>` 대신 함수가 돌아옵니다. 인자가 없는 Not은 반대로 부르지 않고 `flag:Apply(q.Operator.Not)`처럼 넘깁니다.

### 3-2. 스타일 덧입히기 — Modifier에 `:Apply`

```luau skip
local function accent(color)
    return function(mod)
        return mod:BackgroundColor3(color):TextColor3(Color3.fromRGB(255, 255, 255))
    end
end
```

10장의 setter로 두 필드를 덮어쓰는 일을 함수로 묶었습니다. accent(색)은 Sum(10)처럼 함수를 돌려주고, 그 함수는 Modifier를 받아 두 필드를 덮어쓴 새 Modifier를 돌려줍니다.

```luau skip
    ButtonStyle:Apply(accent(Color3.fromRGB(0, 162, 255))),
```

어느 Modifier에 붙여도 그 위에 두 필드만 덮어씁니다. 원래 스타일은 그대로라서, 기본 스타일 하나에 여러 강조를 덧입혀 쓸 수 있습니다. 색 대신 소스를 넘기면 10장 1-1절처럼 그 값을 따라갑니다.

```luau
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

## 4. 어디서 불러도 됩니다

```luau skip
const extra = if props.Verbose
    then count:Observer(function(t) print(t:Get()) end)
    else q.None
```

옵저버나 이펙트를 만드는 줄은 조건문 안에 있어도 되고 반복문 안에 있어도 됩니다. 만든 값을 숫자 키 자리에 놓기만 하면 됩니다.

React의 Hook처럼 "맨 위에서, 늘 같은 순서로" 부를 필요가 없습니다. 12장에서 본 대로 컴포넌트 함수는 한 번만 돌고 다시 돌지 않기 때문입니다.

---

## 이해 점검

```quiz
# 컴포넌트 안의 값에 바깥에서 무언가 걸기

컴포넌트 안에서 만든 `Source<T>`가 바뀔 때, 부르는 쪽에서 로그를 남기고 싶습니다. 어떻게 하나요?

- [ ] 컴포넌트가 돌려준 인스턴스에서 그 `Source<T>`를 꺼내 `:Observer`를 겁니다
- [x] 부르는 쪽이 props로 함수를 넘기고, 컴포넌트가 그 함수에 `Source<T>`를 건네 돌려받은 옵저버를 숫자 키 자리에 놓습니다
- [ ] 부르는 쪽에서 같은 이름으로 `q.Source`를 만들면 컴포넌트 안의 것과 이어집니다

컴포넌트가 돌려주는 것은 인스턴스라 그 안의 `Source<T>`를 꺼낼 길이 없고, 이름이 같다고 이어지지도 않습니다. 함수를 넘기면 컴포넌트가 자기 소스를 건네고, 돌려받은 옵저버를 자기 자리에 놓아 살려 둡니다.
```

```quiz
# :Apply가 하는 일

`state:Apply(f)`는 무엇을 하나요?

- [x] `f(state)`를 한 번 불러 그 결과를 돌려줍니다
- [ ] f로 계산한 값을 state에 다시 넣습니다
- [ ] state가 바뀔 때마다 f를 다시 불러 새 값을 만듭니다

`:Apply`는 f에 state를 넘겨 한 번 부르는 것이 전부이고, state는 그대로입니다. 값을 따라 바뀌는 것은 f가 돌려준 `State<T>`입니다.
```

---

## 더 알고 싶다면

- `mod:Apply`와 Modifier를 합치는 `:Overridden` — [레퍼런스: Modifier](../reference/core/08-modifier.md#modapplyfactory)
- `q.Operator`의 전체 목록, 숫자 전용인 연산, 결과에 타입 적기 — [레퍼런스: Operator](../reference/sugar/02-operator.md)
- `:Apply`에 함수 대신 `__apply`를 가진 객체를 넘기는 모양과 그 에러 — [레퍼런스: `state:Apply(factory)`](../reference/core/03-state.md#stateapplyfactory)
- 재사용 로직을 함수로 빼는 규약, `--!strict`에서 이런 함수에 타입 붙이기 — [01. 컴포넌트 경계 규약과 스타일 합성](../how-to/01-component-conventions.md#6-재사용-로직-추출-hook-규칙의-족쇄가-없는-팩토리)
