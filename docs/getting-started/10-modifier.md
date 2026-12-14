---
title: "10. 스타일을 값으로 들고 다니기 — Modifier"
description: "프로퍼티 묶음을 Modifier 값 하나로 빼서 숫자 키 자리에 놓고, 필드에 값을 흘리고, setter로 조금 바꾼 묶음을 만듭니다"
---
# [시작하기] 10. 스타일을 값으로 들고 다니기 — Modifier

> **대상 독자**: [09. 생명주기](./09-lifecycle-hooks.md)를 끝낸 개발자  
> **목표**: 반복되는 프로퍼티 묶음을 값 하나로 빼서 여러 곳에 놓기

카드의 색과 테두리는 그 카드의 프로퍼티로만 적혀 있어, 다른 화면에서 쓰려면 복사해야 합니다. 이 장에서는 프로퍼티 몇 개를 `Modifier`라는 값 하나로 묶어 인스턴스에 놓습니다.

---

## 1. 묶음 만들기 — `q.Modifier`

```luau skip
const CardStyle = q.Modifier "Frame" {
    BackgroundColor3 = Color3.fromRGB(35, 35, 42),
    BorderSizePixel = 0,
}
```

`q.Modifier "Frame"`은 Frame에 놓을 프로퍼티 묶음을 만듭니다. 중괄호 안은 생성자의 문자 키처럼 `이름 = 값`으로 적습니다.

```luau skip
const card = Frame {
    CardStyle,
    …
}
```

묶음을 숫자 키 자리에 놓으면, 그 안의 프로퍼티가 카드에 적힙니다.

같은 프로퍼티를 문자 키에도 적으면 문자 키가 이깁니다. Modifier를 여럿 놓으면 겹치는 필드는 뒤에 놓은 것이 이깁니다.

모아 보면 이렇습니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const count = q.Source(0)
const countText = count:Compute(function(c)
    return `카운트: {c:Get()}`
end)

const CardStyle = q.Modifier "Frame" {
    BackgroundColor3 = Color3.fromRGB(35, 35, 42),
    BorderSizePixel = 0,
}

const card = Frame {
    CardStyle,

    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(240, 160),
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

**실행하면** 어두운 카드가 뜹니다. 색과 테두리는 이제 CardStyle이라는 값에 있어서, 다른 Frame에도 같은 것을 놓을 수 있습니다.

### 1-1. 필드에 값 흘리기

```luau skip
    BackgroundColor3 = hot:Compute(function(h)
        …
    end),
```

Modifier의 필드에도 03장처럼 `State<T>`를 넣을 수 있습니다. 그러면 그 묶음을 놓은 인스턴스의 프로퍼티가 값을 따라갑니다.

모아 보면 이렇습니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const count = q.Source(0)
const countText = count:Compute(function(c)
    return `카운트: {c:Get()}`
end)
const hot = q.Source(false)

const CardStyle = q.Modifier "Frame" {
    BackgroundColor3 = hot:Compute(function(h)
        return if h:Get()
            then Color3.fromRGB(240, 60, 60)
            else Color3.fromRGB(35, 35, 42)
    end),
    BorderSizePixel = 0,
}

const card = Frame {
    CardStyle,

    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(240, 160),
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

hot:Set(true)
```

**실행하면** 마지막 줄에서 카드 배경이 빨갛게 바뀝니다.

테마처럼 바뀌는 것은 이렇게 필드의 값으로 둡니다. Modifier를 통째로 소스에 담아 갈아 끼우려 하면 [`Quad0181`](../reference/errors/01-core-reactive.md#quad0181) 에러가 납니다.

### 1-2. 조금 바꾼 묶음 — setter

```luau skip
const WideCardStyle = CardStyle:Size(UDim2.fromOffset(320, 160))
```

필드 이름을 메서드처럼 부르면, 그 필드만 바꾼 새 Modifier를 돌려줍니다. CardStyle은 바뀌지 않아서, 기본 스타일 하나에서 여러 변형을 갈라 만들어도 서로 섞이지 않습니다.

---

## 이해 점검

```quiz
# 테마를 통째로 갈아 끼우기

라이트·다크 테마를 바꾸려고 Modifier 둘(LightStyle, DarkStyle)을 만들었습니다. `const style = q.Source(LightStyle)`을 카드의 숫자 키 자리에 놓고, 나중에 `style:Set(DarkStyle)`로 바꾸려 합니다. 어떻게 되나요?

- [ ] `:Set`을 하면 카드의 스타일이 DarkStyle로 바뀝니다
- [ ] LightStyle만 적히고, `:Set`은 무시됩니다
- [x] `q.Source(LightStyle)`을 만드는 줄에서 에러가 납니다

Modifier는 소스에 담을 수 없어 [`Quad0181`](../reference/errors/01-core-reactive.md#quad0181)이 납니다. 테마로 바뀌는 색은 소스에 두고, 1-1절처럼 Modifier의 필드에 그 소스로 만든 `State<T>`를 넣습니다.
```

---

## 더 알고 싶다면

- setter, `Peek`, `Apply`, `Overridden`, 필드에 `nil`과 `q.None`을 넣을 때의 차이 — [레퍼런스: `Modifier`](../reference/core/08-modifier.md)
- 클래스 이름이 하는 일, 테이블 형태와 체인 형태(`q.Modifier "TextButton" ():TextSize(16)`)의 타입 검사 차이, 이벤트·자식까지 묶는 `q.Spread` — [레퍼런스: `q.Modifier`](../reference/roblox/03-modifier-spread.md)
- `Modifier` 여럿과 `Spread`의 우선순위, 바깥에서 `Modifier`를 받는 컴포넌트 — [01. 컴포넌트 경계 규약과 스타일 합성](../how-to/01-component-conventions.md)
- `Source`에 `Modifier`를 담으면 왜 막히는지 — [10. 에러 읽는 법](../how-to/10-debugging-and-troubleshooting.md) 함정 5
- 토큰 여럿을 테마 하나로 묶는 실전 배치 — [05. 디자인 토큰과 테마 전환](../how-to/05-theme-and-dynamic-styling.md)
