---
title: "04. 반응하기 — 이벤트"
description: "버튼의 이벤트를 프로퍼티처럼 문자 키에 적어, 누를 때마다 Source의 값을 바꿉니다"
---
# [시작하기] 04. 반응하기 — 이벤트

> **대상 독자**: [03. 값이 흐르게 하기](./03-flowing-values.md)를 끝낸 개발자
> **목표**: 버튼을 누를 때마다 카운트가 하나씩 오르게 만들기

03장에서는 `count:Set(7)`처럼 코드로 값을 바꿨습니다. 이 장에서는 그 자리를 버튼 클릭으로 바꿉니다.

03장 2절의 `count:Set(7)`과 2-1절에서 확인용으로 만든 `suffix`, `both` 줄은 지우고 시작합니다. `count`와 `countText`는 그대로 씁니다.

---

## 1. 버튼 달기

카드 안, 라벨 아래에 `TextButton`을 하나 둡니다. 새로 나오는 것은 이 줄입니다.

```luau skip
        Activated = function()
            count:Set(count:Get() + 1)
        end,
```

`Activated`는 버튼을 눌렀을 때 나는 이벤트입니다. 이벤트도 프로퍼티와 같이 문자 키에 이름을 적고, 값으로 부를 함수를 넘깁니다.

함수가 받는 인자는 그 이벤트(`Activated`)가 넘기는 인자 그대로입니다. 여기서는 쓰지 않아서 비워 뒀습니다.

모아 보면 이렇습니다.

```luau
-- 파일 머리: 생성자에 TextButton을 더한다
const TextLabel = q.Elem "TextLabel"
const Frame = q.Elem "Frame"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const count = q.Source(0)

const countText = count:Compute(function(c)
    return `카운트: {c:Get()}`
end)

const card = Frame {
    -- …생략…
    Size = UDim2.fromOffset(240, 160),
    BackgroundColor3 = Color3.fromRGB(35, 35, 42),
    UICorner = 12,

    TextLabel {
        -- …생략…
        Text = countText,
    },

    TextButton {
        Position = UDim2.new(0, 20, 1, -62),
        Size = UDim2.new(1, -40, 0, 42),
        BackgroundColor3 = Color3.fromRGB(0, 162, 255),
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 16,
        UICorner = 8,
        Text = "+ 1",

        Activated = function()
            count:Set(count:Get() + 1)
        end,
    },
}
card.Parent = screen
```

**실행하면** 카드 아래쪽에 파란 `+ 1` 버튼이 생기고, 누를 때마다 위 글씨가 `카운트: 1`, `카운트: 2`로 올라갑니다.

버튼이 바꾸는 것은 `count` 하나뿐입니다. 라벨의 글씨는 03장에서 꽂아 둔 `countText`가 따라 바꿉니다. 화면을 직접 고치는 줄은 어디에도 없습니다.

---

## 이해 점검

```quiz
# 이벤트를 적는 자리

`Activated` 같은 이벤트는 중괄호 안 어디에 적나요?

- [x] 프로퍼티와 같이 문자 키에 이름을 적고, 값으로 함수를 넘깁니다
- [ ] 자식처럼 숫자 키 자리에 함수만 놓습니다
- [ ] `Events = { … }` 안에 모아 적습니다

이벤트도 프로퍼티처럼 `Activated = function() … end`로 적습니다.
```

```quiz
# 이벤트에서 화면 바꾸기

버튼을 누를 때 라벨 글씨가 바뀌게 하려면, 이벤트 함수에서 무엇을 하나요?

- [ ] 바뀐 글자를 함수에서 돌려줍니다
- [x] 라벨의 `Text`가 따라가는 `Source<T>`를 `:Set`합니다
- [ ] 라벨의 `Text`에 꽂은 `:Compute` 결과를 `:Set`합니다

이벤트 함수는 `Source<T>`만 바꾸고, 글씨는 그 값을 따라가는 `State<T>`가 바꿉니다. 이벤트 함수가 돌려준 값은 쓰이지 않고, `:Compute`가 돌려준 `State<T>`에는 `:Set`이 없습니다.
```

---

## 더 알고 싶다면

- 이벤트 콜백이 받는 인자, 이벤트 자리에 올 수 있는 값 — [레퍼런스: `q.Elem` — 문자 키](../reference/roblox/02-elem.md#문자-키--프로퍼티와-이벤트)
- `RemoteEvent`나 `UserInputService` 입력으로 `Source`를 바꾸기 — [04. RemoteEvent와 엔진 입력을 상태로 브릿징하기](../how-to/04-network-and-input-bridge.md)
- `--!strict`로 쓸 때 `:Compute` 결과에 적는 타입 — [01. 컴포넌트 경계 규약과 스타일 합성](../how-to/01-component-conventions.md) 6절 끝 문단
