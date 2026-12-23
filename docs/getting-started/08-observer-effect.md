---
title: "08. 관측하기 — Observer와 Effect"
description: "값이 바뀔 때 화면 밖에서 무언가 하는 Observer와 Effect를 숫자 키 자리에 놓고, 둘이 되먹임을 다루는 방식의 차이를 봅니다"
---
# [시작하기] 08. 관측하기 — Observer와 Effect

> **대상 독자**: [07. 인스턴스를 손에 쥐기](./07-ref.md)를 끝낸 개발자  
> **목표**: 값이 바뀔 때 로그를 찍고, 뒤처리가 필요한 일까지 붙여 보기

지금까지 값이 닿는 곳은 인스턴스뿐이었습니다. 그런데 값이 바뀔 때 로그를 찍거나, 소리를 내거나, 서버로 보내야 할 때가 있습니다. 이렇게 화면 밖으로 나가는 일에는 옵저버와 이펙트를 씁니다.

---

## 1. 값이 바뀔 때마다 — `:Observer`

```luau collapse={1-18,20-23,30-41}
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

        count:Observer(function(target)
            print("카운트:", target:Get())
        end),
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

`:Observer`는 그 `State<T>` 하나를 지켜보는 옵저버를 만듭니다. 옵저버는 넘긴 함수를 만들 때 한 번 부르고, 그 뒤로는 값이 바뀔 때마다 다시 부릅니다.

함수가 받는 `target`은 `count` 자신이라서, 값은 `target:Get()`으로 읽습니다.

라벨의 숫자 키 자리에 놓으면, 라벨이 파괴될 때까지 관측합니다.

**실행하면** 만들어지자마자 `카운트: 0`이 찍히고, 버튼을 누를 때마다 `카운트: 1`, `카운트: 2`가 한 줄씩 더 찍힙니다.

숫자 키 자리에 놓지 않으면 만들 때 한 번만 불리고 그 뒤로는 조용합니다. 인스턴스와 상관없이 계속 받고 싶다면 `:Subscribe()`를 부릅니다.

옵저버는 받은 값을 바깥(다른 소스, 화면 밖, 로그)으로 내보내는 데 씁니다. 옵저버 안에서는 자신이 지켜보는 값이나, 그 값이 의존하는 값을 `:Set`하면 안 됩니다. 정의되지 않은 동작이라 옵저버가 고장 납니다.

---

## 2. 뒤처리가 필요할 때 — `q.Effect`

```luau collapse={1-11,21-44}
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
    q.Effect(function()
        const n = count:Get()
        print("이펙트:", n)

        return function()
            print("뒤처리:", n)
        end
    end, count),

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

`q.Effect`는 넘긴 함수를 처음에 한 번 부르고, 그 뒤로는 함수 뒤에 적은 값이 바뀔 때마다 다시 부릅니다. 뒤에는 `Source<T>`, `State<T>`, `Ref<T>`를 여럿 섞어 적을 수 있고, 그중 하나만 바뀌어도 다시 돕니다.

이펙트도 옵저버처럼 숫자 키 자리에 놓아야 계속 돕니다.

함수는 값을 인자로 받지 않습니다. 안에서 `count:Get()`으로 직접 읽습니다.

함수가 또 다른 함수를 돌려주면, 그것이 뒤처리(cleanup)입니다. 다음에 다시 돌기 직전과, 이펙트를 놓은 인스턴스가 파괴될 때 한 번씩 불립니다.

뒤처리는 인자를 하나 받습니다. 값이 바뀌어 다시 돌기 직전에는 false이고, 인스턴스가 파괴될 때는 true입니다. 둘을 가를 필요가 없으면 위처럼 받지 않아도 됩니다.

**실행하면** 이렇게 찍힙니다. 아래 두 줄은 버튼을 한 번 눌렀을 때입니다.

```
이펙트: 0
뒤처리: 0
이펙트: 1
```

### 2-1. 지켜보는 값을 안에서 바꾸기

옵저버와 달리 이펙트는 함수나 뒤처리 안에서 자기가 지켜보는 값을 `:Set`해도 됩니다. 넣는 즉시 다시 실행해 달라는 요청이 가지만, 지금 하던 일이 끝날 때까지 기다렸다가 다시 돕니다.

```luau collapse={1-12,25-50}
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
    q.Effect(function()
        const n = count:Get()
        -- 조건이 없으면 끝없이 다시 돌아 Quad0263: 재실행 한도가 납니다
        if n == 0 then
            count:Set(1)
        end
        return function()
            if n == 0 then
                count:Set(2)
            end
        end
    end, count),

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

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../assets/effect-feedback-dark.svg">
  <img src="../assets/effect-feedback.svg" alt="count가 0으로 바뀌어 Effect가 fn을 실행한다. fn 안의 count:Set(1)이 곧바로 Effect에 재실행 요청을 내고, Effect는 fn이 끝날 때까지 기다린다. 이어 뒤처리가 실행되며 count:Set(2)가 또 재실행 요청을 낸다. 뒤처리가 끝나면 fn이 count 2로 한 번만 다시 실행된다">
</picture>

함수에서 한 번, 뒤처리에서 한 번 값을 넣었지만 다시 도는 것은 한 번이고, 그때 읽는 값은 마지막으로 넣은 2입니다. 두 번 하든 세 번 하든 기다리는 요청은 하나로 합쳐집니다.

예제의 `if n == 0`처럼, 되먹일 때는 언젠가 멈추는 조건을 둡니다. 다시 돌 때마다 값을 넣어 끝나지 않으면 [`Quad0263`](../reference/errors/04-ref-observer-effect.md#quad0263) 에러가 납니다.

### 2-2. 의존성 없이 — 살아 있는 동안 붙여 두기

뒤에 아무것도 적지 않으면 함수는 처음 한 번만 돕니다. 인스턴스가 살아 있는 동안만 무언가를 붙여 두고, 파괴될 때 뒤처리에서 뗍니다.

```luau collapse={1-13,22-47}
-- 파일 머리
const RunService = game:GetService("RunService")
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const count = q.Source(0)
const countText = count:Compute(function(c)
    return `카운트: {c:Get()}`
end)

const card = Frame {
    q.Effect(function()
        const conn = RunService.Heartbeat:Connect(function(dt)
            -- … 매 프레임 할 일
        end)
        return function()
            conn:Disconnect()
        end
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

### 2-3. `Ref<T>`와 함께 — 인스턴스가 준비되면

뒤에 `Ref<T>`를 적으면 인스턴스가 담길 때도 다시 돕니다. 인스턴스가 준비됐고 조건도 맞을 때만 엔진 쪽에 무언가를 걸었다가 푸는 일에 씁니다.

```luau collapse={1-17,30-56}
-- 파일 머리
const GuiService = game:GetService("GuiService")
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const count = q.Source(0)
const countText = count:Compute(function(c)
    return `카운트: {c:Get()}`
end)
const isBig = count:Compute(function(c)
    return c:Get() >= 10
end)
const buttonRef = q.Ref<<TextButton?>>(nil)

const card = Frame {
    q.Effect(function()
        const inst = buttonRef.Value
        if inst and isBig:Get() then
            GuiService.SelectedObject = inst
            return function()
                if GuiService.SelectedObject == inst then
                    GuiService.SelectedObject = nil
                end
            end
        end
        return nil
    end, isBig, buttonRef),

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
        buttonRef,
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

isBig이 참인 동안 게임패드 선택을 이 버튼에 두고, 거짓이 되거나 카드가 파괴되면 뒤처리에서 풉니다. 버튼이 PlayerGui 아래에 없으면 엔진이 이 대입을 거부해 이펙트가 멈춥니다.

---

## 이해 점검

```quiz
# 값을 되돌려 넣는 자리

count가 음수가 되면 0으로 되돌리려 합니다. 숫자 키 자리에 놓을 것으로 맞는 것은 무엇인가요?

- [ ] `count:Observer(function(t) if t:Get() < 0 then count:Set(0) end end)`
- [x] `q.Effect(function() if count:Get() < 0 then count:Set(0) end end, count)`
- [ ] `q.Effect(function() count:Set(math.max(count:Get(), 0)) end, count)`

옵저버 안에서 자기가 지켜보는 값을 `:Set`하는 것은 정의되지 않은 동작입니다. 이펙트는 되먹여도 되지만, 셋째처럼 조건 없이 넣으면 `:Set`이 같은 값에도 알려서 끝없이 다시 돌다 [`Quad0263`](../reference/errors/04-ref-observer-effect.md#quad0263) 에러가 납니다.
```

---

## 더 알고 싶다면

- `:Subscribe`/`:WeakSubscribe` 같은 구독 방법, 숫자 키 자리에 놓기 전에 바뀐 값이 어떻게 되는지, 뒤처리가 도는 자리 전부 — [레퍼런스: Observer / Effect](../reference/core/05-observer-effect.md)
- 만들어질 때, 다 만들어졌을 때, 없어질 때 한 번씩 부르는 훅 — [09장](./09-lifecycle-hooks.md)
- 이펙트의 뒤처리로 엔진 연결을 끊기 — [04. RemoteEvent와 엔진 입력을 상태로 브릿징하기](../how-to/04-network-and-input-bridge.md)
