---
title: "02. 첫 화면 — 카드 하나 그리기"
description: "q.Elem으로 꺼낸 생성자로 어두운 카드 하나를 만들고, 그 안에 글씨를 한 줄 넣습니다"
---
# [시작하기] 02. 첫 화면 — 카드 하나 그리기

> **대상 독자**: [01. 프레임워크 설정하기](./01-setup.md)를 끝낸 개발자
> **목표**: 화면에 카드 하나를 띄우고, 그 안에 글씨를 한 줄 넣기

이 장부터 17장까지는 예제 하나를 조금씩 키웁니다. 마지막에는 누를 때마다 숫자와 색이 바뀌는 카운터가 됩니다.

01장의 진입점 `Main.client.luau`에서 `hello` 라벨 부분만 지우고 시작합니다. 나머지 줄은 그대로 쓰고, 이 장부터는 코드에 다시 적지 않습니다.

---

## 1. 카드 만들기

먼저 한 줄씩 봅니다.

```luau skip
const Frame = q.Elem "Frame"
```

`q.Elem "Frame"`은 `Frame`을 만드는 함수를 돌려줍니다. 01장의 `ScreenGui`, `TextLabel`처럼 파일 머리에 한 번 꺼내 두고 계속 씁니다. 이렇게 꺼내 두면 파일이 길어져도 타입 검사가 한도에 걸리지 않습니다.

```luau skip
const card = Frame {
    …
}
```

그 함수에 중괄호로 내용을 넘기면, 그 순간 진짜 `Frame`이 만들어져 `card`에 담깁니다.

```luau skip
    Size = UDim2.fromOffset(240, 160),
    BackgroundColor3 = Color3.fromRGB(35, 35, 42),
    …
```

중괄호 안의 `이름 = 값`은 그 인스턴스의 프로퍼티입니다. Roblox Studio 속성 창에서 고치던 그 값들입니다. `Frame`에 어떤 프로퍼티가 있는지는 [Roblox 레퍼런스](https://create.roblox.com/docs/reference/engine/classes/Frame)에 있습니다.

```luau skip
    UICorner = 12,
    …
```

`UICorner`는 프로퍼티가 아니라 quad가 주는 줄임말입니다. 모서리를 12픽셀만큼 둥글게 해 줍니다.

```luau skip
card.Parent = screen
```

`Parent`만은 중괄호 안에 쓸 수 없습니다. 만든 뒤에 이렇게 따로 붙입니다.

모아 보면 이렇습니다.

```luau
-- 파일 머리: 생성자에 Frame을 더한다
const ScreenGui = q.Elem "ScreenGui"
const TextLabel = q.Elem "TextLabel"
const Frame = q.Elem "Frame"

-- … screen 줄 아래에 이어집니다
const card = Frame {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(240, 160),
    BackgroundColor3 = Color3.fromRGB(35, 35, 42),
    UICorner = 12,
}
card.Parent = screen
```

**실행하면** 화면 한가운데에 모서리가 둥근 어두운 사각형이 뜹니다.

---

## 2. 글씨 넣기

카드 안에 라벨을 넣습니다. 생성자는 01장에서 꺼내 둔 `TextLabel`을 씁니다.

```luau skip
const card = Frame {
    …
    TextLabel { … },
}
```

이름 없이 놓은 원소는 그 인스턴스의 자식이 됩니다. 자식을 넣는 키가 따로 있지 않습니다.

이 둘을 앞으로 이렇게 부릅니다. `이름 = 값`처럼 이름이 붙은 자리는 **문자 키**, 이름 없이 순서대로 놓인 자리는 **숫자 키**입니다. 숫자 키 자리에는 뒤 장에서 자식 말고 다른 것들도 들어갑니다.

방금 만든 `card`를 이렇게 고칩니다.

```luau
-- 파일 머리
const ScreenGui = q.Elem "ScreenGui"
const TextLabel = q.Elem "TextLabel"
const Frame = q.Elem "Frame"

-- … screen 줄 아래에 이어집니다
const card = Frame {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(240, 160),
    BackgroundColor3 = Color3.fromRGB(35, 35, 42),
    UICorner = 12,

    TextLabel {
        Position = UDim2.fromOffset(16, 0),
        Size = UDim2.new(1, -32, 0, 48),
        BackgroundTransparency = 1,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextScaled = true,
        Text = "카운트: 0",
    },
}
card.Parent = screen
```

**실행하면** 사각형 위쪽에 흰 글씨로 `카운트: 0`이 보입니다.

---

## 이해 점검

```quiz
# 자식 넣기

`Frame { … }` 안에 이름 없이 `TextLabel { … }`을 놓으면 어떻게 되나요?

- [x] 그 라벨이 `Frame`의 자식이 됩니다
- [ ] 이름이 없어서 무시되고, 라벨은 만들어지지 않습니다
- [ ] 라벨이 `Frame`과 나란히, `screen`의 자식이 됩니다

이름 없이 놓은 원소(숫자 키)는 그 인스턴스의 자식이 됩니다.
```

```quiz
# Parent 붙이기

quad로 만든 인스턴스를 부모 아래에 붙이려면 어떻게 하나요?

- [ ] 중괄호 안에 `Parent = parent`를 적습니다
- [x] 만든 뒤에 `inst.Parent = parent`로 대입합니다
- [ ] 생성자에 부모를 두 번째 인자로 넘깁니다

`Parent`는 중괄호 안에 쓸 수 없어서(적으면 에러가 납니다) 만든 뒤 따로 대입합니다. 생성자는 중괄호 테이블 하나만 받습니다.
```

---

## 더 알고 싶다면

- 문자 키·숫자 키에 올 수 있는 것 전부, 줄임 키(`UICorner`, `UIPadding` 등), `Parent`를 안에 쓸 수 없는 이유, 생성자를 꺼내 두는 이유 — [레퍼런스: `q.Elem`](../reference/roblox/02-elem.md)
