---
title: "04. 반응하기 — 이벤트"
description: "버튼의 이벤트를 프로퍼티처럼 문자 키에 적어 누를 때마다 Source의 값을 바꾸고, 같은 이벤트를 여럿이 받을 때는 q.OnEvent를 놓습니다"
---
# [시작하기] 04. 반응하기 — 이벤트

> **대상 독자**: [03. 값이 흐르게 하기](./03-flowing-values.md)를 끝낸 개발자  
> **목표**: 버튼을 누를 때마다 카운트가 하나씩 오르게 만들기

03장에서는 `count:Set(7)`처럼 코드로 값을 바꿨습니다. 이 장에서는 버튼을 눌러 바꿉니다.

---

## 1. 버튼 달기

카드 안, 라벨 아래에 TextButton을 하나 둡니다.

```luau collapse={1-12,14-27}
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

`Activated`는 버튼을 눌렀을 때 나는 이벤트입니다. 이벤트도 프로퍼티와 같이 문자 키에 이름을 적고, 값으로 부를 함수를 넘깁니다. 함수는 그 이벤트가 넘기는 인자를 받습니다.

**실행하면** 카드 아래쪽에 `+ 1` 버튼이 생기고, 누를 때마다 위 글씨가 `카운트: 1`, `카운트: 2`로 올라갑니다.

버튼은 count만 바꾸고, 글씨는 countText가 따라 바꿉니다.

---

## 2. 같은 이벤트를 여럿이 받을 때 — `q.OnEvent`

문자 키에는 이벤트 하나에 함수 하나만 적을 수 있습니다. 같은 이벤트를 다른 함수도 받아야 한다면, 숫자 키 자리에 `q.OnEvent`를 놓습니다.

```luau collapse={1-27,38-43}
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
    },

    TextButton {
        Text = "+ 1",

        Activated = function()
            count:Set(count:Get() + 1)
        end,

        q.OnEvent "TextButton" "Activated" (function()
            print("눌렀습니다")
        end),

        Position = UDim2.new(0, 20, 1, -62),
        Size = UDim2.new(1, -40, 0, 42),
    },
}
card.Parent = screen
```

`q.OnEvent "TextButton" "Activated"`에 함수를 넘기면, 숫자 키 자리에 놓을 값이 됩니다. 클래스 이름과 이벤트 이름을 차례로 적습니다.

- 몇 개든 놓을 수 있습니다.
- 문자 키에 적은 함수와 함께 있어도 됩니다. 이벤트가 나면 모두 불립니다.

**실행하면** 버튼을 누를 때마다 카운트가 오르고 `눌렀습니다`도 찍힙니다.

---

## 이해 점검

```quiz
# 한 이벤트에 함수 둘

버튼을 누를 때 카운트도 올리고 로그도 찍으려고, 버튼에 `Activated = …`를 두 번 적었습니다. 버튼을 누르면 어떻게 되나요?

- [ ] 적은 순서대로 둘 다 불립니다
- [x] 뒤에 적은 함수만 불립니다
- [ ] 앞에 적은 함수만 불립니다

중괄호 안은 Luau 테이블이라, 같은 키를 두 번 적으면 뒤의 값이 앞의 값을 덮어씁니다. 둘 다 받으려면 하나는 `q.OnEvent`로 숫자 키 자리에 놓습니다.
```

---

## 더 알고 싶다면

- `q.OnEvent`의 인자와 에러 — [레퍼런스: `q.OnEvent`](../reference/roblox/05-onchange.md#qonevent-class-name-fn)
- 이벤트 콜백이 받는 인자, 이벤트 키에 줄 수 있는 값 — [레퍼런스: `q.Elem` — 문자 키](../reference/roblox/02-elem.md#문자-키--프로퍼티와-이벤트)
- `RemoteEvent`나 `UserInputService` 입력으로 `Source`를 바꾸기 — [04. RemoteEvent와 엔진 입력을 상태로 브릿징하기](../how-to/04-network-and-input-bridge.md)
- `--!strict`로 쓸 때 `:Compute` 결과에 적는 타입 — [01. 여러 화면에서 쓸 버튼 만들기](../how-to/01-component-conventions.md#5---strict에서-더-적는-타입) 5절
