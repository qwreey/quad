---
title: "12. 컴포넌트로 쪼개기"
description: "카운터를 평범한 함수로 감싸 모듈로 옮기고, 상태와 자식을 밖에서 받고, 안쪽 버튼에 적을 것을 q.Spread로 받습니다"
---
# [시작하기] 12. 컴포넌트로 쪼개기

> **대상 독자**: [11. 자식이 들어갈 자리](./11-slot.md)를 끝낸 개발자  
> **목표**: 카운터를 모듈 하나로 묶어 두 개를 나란히 띄우고, 상태와 자식을 바깥에서 받을 수 있게 만들기

지금 카운터는 진입점에 통째로 적혀 있어서, 하나 더 필요해지면 그 덩어리를 복사해야 합니다. 이 장에서는 카운터를 함수로 묶어 모듈로 옮깁니다.

---

## 1. 컴포넌트는 평범한 함수입니다

```luau skip
return function(props)
    const count = q.Source(props.Start or 0)
    …
    return Frame { … }
end
```

quad에서 컴포넌트는 props 테이블을 받아 원소를 돌려주는 함수입니다. 바뀌어야 할 값은 props에서 받고, 상태는 함수 안에서 만듭니다.

`src/client/UI/Counter.luau`를 새로 만듭니다. 앞 장들의 카운터와 같은 모양인데, 이름과 시작 값을 props에서 받습니다.


```luau skip
const Counter = require("@game/ReplicatedStorage/Client/UI/Counter")
…
    Counter { Label = "왼쪽", Start = 0 },
```

진입점에서는 모듈을 require해 받고, `Frame { … }`처럼 부릅니다.

진입점의 screen 아래는 새로 씁니다. 카운터 둘을 나란히 놓습니다. 모아 보면 이렇습니다.

<!-- tabs: Counter.luau, Main.client.luau -->
```luau collapse={3-7,16-40}
-- 새 파일: ReplicatedStorage/Client/UI/Counter
const q = require("./Quad")     -- 같은 폴더의 설정 모듈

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
    }
end
```

```luau collapse={8-11}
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

**실행하면** 카운터 두 개가 나란히 뜨고, 각자 따로 셉니다.

### 1-1. 함수는 한 번만 실행됩니다

Counter를 부를 때마다 함수가 한 번 실행되고, 그때 만든 count가 그 카운터의 상태가 됩니다.

```luau skip
return function(props)
    const count = q.Source(props.Start or 0)

    return Frame {
        TextLabel {
            Text = `{props.Label}: {count:Get()}`,   -- 처음 값으로 고정됩니다
        },
        …
    }
end
```

이렇게 쓰면 버튼을 눌러도 숫자가 오르지 않습니다. count가 바뀌어도 이 함수는 다시 실행되지 않습니다. 그래서 Text는 함수가 실행될 때 `:Get()`으로 꺼낸 처음 값으로 고정됩니다. React를 사용하다 왔다면 헷갈릴 만한 부분입니다.

값을 따라가게 하려면 `:Compute`로 만든 `State<T>`를 꽂습니다.

```luau skip
return function(props)
    const count = q.Source(props.Start or 0)

    return Frame {
        TextLabel {
            Text = count:Compute(function(c)
                return `{props.Label}: {c:Get()}`
            end),
        },
        …
    }
end
```

함수가 한 번만 실행되므로, 옵저버나 이펙트를 만드는 줄은 조건문 안에 있어도 되고 반복문 안에 있어도 됩니다. 만든 값을 숫자 키 자리에 놓기만 하면 됩니다.

```luau skip
const extra = if props.Verbose
    then count:Observer(function(t) print(t:Get()) end)
    else q.None
```

React의 Hook처럼 "맨 위에서, 늘 같은 순서로" 부를 필요가 없습니다.

### 1-2. 슬롯을 돌려주는 컴포넌트

형제 여럿을 돌려주고 싶을 때는 감싸는 Frame을 만드는 대신 슬롯을 돌려줍니다. 슬롯도 원소라서, 돌려받은 슬롯을 숫자 키 자리에 놓거나 다른 슬롯에 넣을 수 있습니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

local function Pair(props)
    return q.Slot {
        TextLabel { Text = props.A },
        TextLabel { Text = props.B },
    }
end

const list = q.Slot { Pair { A = "1", B = "2" } }
const host = Frame { list }
print(#host:GetChildren(), list.Length:Get())   --> 2  2

list:Add(Pair { A = "3", B = "4" })
print(#host:GetChildren(), list.Length:Get())   --> 4  4
```

슬롯을 돌려주는 컴포넌트는 바깥에서 `Modifier`나 `Ref`를 받지 않습니다. 그것을 놓을 인스턴스가 없기 때문입니다.

---

## 2. 상태를 밖에서 받기

체크박스가 켜졌는지는 체크박스보다 그것을 쓰는 화면이 알아야 할 때가 많습니다. 이럴 때는 부르는 쪽이 소스를 만들어 넘깁니다. 컴포넌트는 그 소스를 읽어 화면에 반영하고, 눌리면 `:Set`합니다.

```luau skip
    const checked = props.Value
```

컴포넌트는 소스를 만들지 않고, 받은 것을 그대로 씁니다.

`src/client/UI/Checkbox.luau`를 새로 만듭니다. 부르는 쪽은 소스를 만들어 넘기고, 같은 소스로 자기 라벨도 그립니다.

<!-- tabs: Checkbox.luau, Main.client.luau -->
```luau collapse={2-5,10-13}
-- 새 파일: ReplicatedStorage/Client/UI/Checkbox
const q = require("./Quad")

const TextButton = q.Elem "TextButton"

return function(props)
    const checked = props.Value

    return TextButton {
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundTransparency = 1,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Text = checked:Compute(function(c)
            return `{if c:Get() then "☑" else "☐"} {props.Label}`
        end),

        Activated = function()
            checked:Set(not checked:Get())
        end,
    }
end
```

```luau collapse={1-7,11-19}
-- 파일 머리
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const UIListLayout = q.Elem "UIListLayout"
const Checkbox = require("@game/ReplicatedStorage/Client/UI/Checkbox")

-- … screen 줄 아래에 이어집니다
const agreed = q.Source(false)

const panel = Frame {
    Size = UDim2.fromOffset(260, 80),
    BackgroundColor3 = Color3.fromRGB(35, 35, 42),
    UICorner = 12,

    UIListLayout {
        FillDirection = Enum.FillDirection.Vertical,
        Padding = UDim.new(0, 4),
    },

    Checkbox { Label = "약관에 동의합니다", Value = agreed },

    TextLabel {
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
        TextColor3 = Color3.fromRGB(180, 180, 190),
        Text = agreed:Compute(function(c)
            return if c:Get() then "켜짐" else "꺼짐"
        end),
    },
}
panel.Parent = screen
```
<!-- /tabs -->

**실행하면** 체크박스를 누를 때마다 글자 앞의 ☐와 ☑가 바뀌고, 아래 라벨도 꺼짐과 켜짐으로 따라 바뀝니다.

누른 곳은 컴포넌트 안이고 라벨은 밖이지만, 둘 다 같은 agreed를 따라가므로 함께 움직입니다. 같은 agreed를 Checkbox 둘에 넘기면 둘이 같이 켜지고 꺼집니다.

읽기만 하는 컴포넌트라면 `:Compute`가 돌려준 `State<T>`를 넘겨도 됩니다. 거기에는 `:Set`이 없으니, 그 컴포넌트는 값을 바꿀 수 없습니다.

---

## 3. 자식을 넘겨받기

부르는 쪽이 카운터 안에 무언가를 더 넣고 싶다면, [11장](./11-slot.md)의 슬롯을 props로 넘겨받습니다.

```luau collapse={1-40}
-- 새 파일: ReplicatedStorage/Client/UI/Counter
const q = require("./Quad")     -- 같은 폴더의 설정 모듈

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

Counter가 돌려주는 프레임의 마지막 자리에 이 줄을 더합니다. 부르는 쪽이 넘긴 슬롯이 이 자리에 들어갑니다.

```luau collapse={1-19}
-- 파일 머리: 01장의 줄 아래에 생성자와 Counter를 둔다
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

    Counter { Label = "왼쪽", Start = 0 },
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

부르는 쪽은 넣을 것을 `q.Slot`으로 싸서 넘깁니다. props 이름은 정하기 나름이라, 자식 자리가 둘이면 LeftChildren, RightChildren처럼 둘을 받아도 됩니다.

**실행하면** 오른쪽 카운터 안에만 라벨이 하나 더 붙습니다.

Children을 넘기지 않은 왼쪽 카운터에서는 `props.Children`이 비어 있어 `q.None`이 그 자리에 들어갑니다. `q.None`은 4절에서 봅니다.

---

## 4. 비어 있을 수 있는 자리 — `q.None`

`q.None`은 자리만 채우고 아무 일도 하지 않는 값입니다.

중괄호 안에 이름 없이 적은 값은 차례로 1번, 2번… 자리가 됩니다. 그중 하나가 nil이면 그 번호가 비어 에러가 납니다.

```luau skip
const box = Frame {
    props.Badge,       --> Quad0023: 1번 자리가 nil입니다
    TextLabel { Text = "본문" },
}
```

없을 수도 있는 값에는 `or q.None`을 붙입니다. 자식이든 태그든 Modifier든 같습니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

local function Card(props)
    return Frame {
        props.Tag or q.None,
        props.Modifier or q.None,
        props.Badge or q.None,
        if props.Pinned then TextLabel { Text = "고정" } else q.None,

        TextLabel { Text = "본문" },
    }
end

const card = Card {}
print(#card:GetChildren())   --> 1
```

---

## 5. 버튼에 적을 것을 넘겨받기 — `q.Spread`

부르는 쪽이 컴포넌트 안의 버튼에 무언가를 더 적고 싶다면, [10장 2절](./10-modifier.md#2-프로퍼티-말고도-적기--qspread)의 Spread를 props로 넘겨받습니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextButton = q.Elem "TextButton"

local function Stepper(props)
    return Frame {
        TextButton {
            props.ButtonSpread or q.None,
            Text = "+ 1",
            TextSize = 14,
        },
    }
end

const plain = Stepper {}
const big = Stepper {
    ButtonSpread = q.Spread "TextButton" {
        q.Tag("Primary"),
        BorderSizePixel = 2,
        TextSize = 20,
    },
}

const button = big:GetChildren()[1]
print(game:GetService("CollectionService"):HasTag(button, "Primary"))   --> true
print(button.BorderSizePixel)                                           --> 2
print(button.TextSize)                                                  --> 14
```

버튼의 중괄호에 `props.ButtonSpread or q.None`을 놓습니다. 부르는 쪽이 넘긴 것이 이 자리에서 버튼에 적은 것처럼 들어갑니다.

**실행하면** 태그 Primary가 붙고 테두리 두께가 2가 됩니다. 글자 크기는 14 그대로입니다. Stepper가 버튼에 직접 적어 둔 문자 키는 Spread로 바꿀 수 없습니다.

이렇게 받아 두면, 안쪽 버튼의 프로퍼티를 바꾸거나 태그와 Ref를 다는 일을 부르는 쪽이 할 수 있습니다.

---

## 이해 점검

```quiz
# 컴포넌트 안에서 꺼낸 값

컴포넌트 Status가 `TextLabel { Text = if props.Value:Get() then "켜짐" else "꺼짐" }`을 돌려줍니다. `q.Source(false)`로 만든 agreed를 넘겨 `Status { Value = agreed }`를 만든 뒤 `agreed:Set(true)`를 하면 라벨 글자는 무엇인가요?

- [x] 꺼짐 그대로입니다
- [ ] 켜짐으로 바뀝니다
- [ ] Status가 다시 실행되어 새 라벨이 생깁니다

컴포넌트 함수는 부를 때 한 번만 실행되어서, 그때 `:Get()`으로 꺼낸 글자가 Text에 적히고 끝납니다. 값을 따라가게 하려면 `:Compute`로 만든 `State<T>`를 꽂습니다.
```

---

## 더 알고 싶다면

- 바깥에서 Modifier, Ref, Spread, 자식을 받는 컴포넌트를 만들어 보기, `--!strict`에서 props에 타입 붙이기 — [01. 여러 화면에서 쓸 버튼 만들기](../how-to/01-component-conventions.md)
- 구멍이 어디서 어떤 에러를 내는지 — [10. 에러 읽는 법](../how-to/10-debugging-and-troubleshooting.md) 함정 1
- 숫자 키 자리에 올 수 있는 값 전부 — [레퍼런스: q.Elem](../reference/roblox/02-elem.md#숫자-키--자식과-디스크립터)
- 값 여럿에 검증과 제출이 붙는 폼 — [02. 가입 폼 만들기](../how-to/02-form-validation-pattern.md)
