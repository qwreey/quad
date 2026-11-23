---
title: "10. 스타일을 값으로 들고 다니기 — Modifier"
description: "프로퍼티 묶음을 Modifier 값 하나로 빼서 숫자 키 자리에 놓고, 필드에 값을 흘리고, 스타일 모듈 하나에 모읍니다"
---
# [시작하기] 10. 스타일을 값으로 들고 다니기 — `Modifier`

> **대상 독자**: [09. 생성만 보고 싶다면](./09-lifecycle-hooks.md)을 끝낸 개발자
> **목표**: 반복되는 프로퍼티 묶음을 값 하나로 빼서 여러 곳에 놓기

카드의 색과 테두리를 다른 화면에서도 똑같이 쓰고 싶습니다. 이 장에서는 프로퍼티 몇 개를 `Modifier`라는 값 하나로 묶어 인스턴스에 놓습니다.

09장 코드에 이어서 `card`를 고칩니다.

---

## 1. 묶음 만들기 — `q.Modifier`

```luau skip
const CardStyle = q.Modifier "Frame" {
    BackgroundColor3 = Color3.fromRGB(35, 35, 42),
    BorderSizePixel = 0,
}
```

`q.Modifier "Frame"`은 `Frame`에 놓을 프로퍼티 묶음을 만듭니다. 중괄호 안은 `q.Elem`의 문자 키처럼 `이름 = 값`으로 적습니다.

```luau skip
const card = Frame {
    CardStyle,
    …
}
```

묶음을 숫자 키 자리에 놓으면, 그 안의 프로퍼티가 카드에 적힙니다. `card`의 문자 키에 있던 `BackgroundColor3` 줄은 지웁니다.

같은 프로퍼티를 문자 키에도 적으면 문자 키가 이깁니다. `Modifier`를 여럿 놓으면 겹치는 필드는 뒤에 놓은 것이 이깁니다.

모아 보면 이렇습니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"

-- … screen 줄 아래에 이어집니다
const CardStyle = q.Modifier "Frame" {
    BackgroundColor3 = Color3.fromRGB(35, 35, 42),
    BorderSizePixel = 0,
}

const card = Frame {
    CardStyle,
    -- …05~09장에서 붙인 숫자 키 그대로…

    Size = UDim2.fromOffset(240, 160),
    UICorner = 12,

    -- …라벨과 버튼 그대로…
}
card.Parent = screen
```

**실행하면** 카드는 앞 장과 같은 색으로 보입니다. 달라진 것은 그 스타일이 이제 값이라서, 다른 `Frame`에도 같은 것을 놓을 수 있다는 점입니다.

---

## 2. 필드에 값 흘리기

```luau skip
    BackgroundColor3 = hot:Compute(function(h)
        …
    end),
```

`Modifier`의 필드에도 03장처럼 `State`를 넣을 수 있습니다. 그러면 그 묶음을 놓은 인스턴스의 프로퍼티가 값을 따라갑니다.

모아 보면 이렇습니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"

-- … screen 줄 아래에 이어집니다(1절의 CardStyle을 이렇게 바꿉니다)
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
    -- …나머지는 1절 그대로…
    Size = UDim2.fromOffset(240, 160),
    UICorner = 12,
}
card.Parent = screen

hot:Set(true)
```

**실행하면** `hot:Set(true)`에서 카드 배경이 빨갛게 바뀝니다. 확인이 끝나면 `hot:Set(true)` 줄은 지웁니다.

---

## 3. 조금 바꾼 묶음 — setter

```luau skip
const WideCardStyle = CardStyle:Size(UDim2.fromOffset(320, 160))
```

필드 이름을 메서드처럼 부르면, 그 필드만 바꾼 새 `Modifier`를 돌려줍니다. 위 줄은 `CardStyle`에 `Size`를 더한 묶음을 만듭니다.

`CardStyle`은 바뀌지 않습니다. `Modifier`는 한 번 만들면 그대로라서, 기본 스타일 하나에서 여러 변형을 갈라 만들어도 서로 섞이지 않습니다.

---

## 4. 스타일 모듈 하나에 모으기

```luau skip
local function accent(color)
    return q.Modifier "TextButton" {
        BackgroundColor3 = color,
        …
    }
end
```

`Modifier`를 돌려주는 함수를 만들면, 색만 받아 같은 모양의 묶음을 찍어 낼 수 있습니다.

이런 스타일은 모듈 하나에 모아 두는 것을 권합니다. 화면마다 색 값이 흩어지지 않고, 테마를 바꿀 때 고칠 곳이 한 곳이 됩니다.

`src/client/UI/Styles.luau`를 만들고 아래를 넣습니다.

```luau
-- 새 파일: ReplicatedStorage/Client/UI/Styles
const q = require("@game/ReplicatedStorage/Client/UI/Quad")

local function accent(color)
    return q.Modifier "TextButton" {
        BackgroundColor3 = color,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        BorderSizePixel = 0,
    }
end

return {
    Card = q.Modifier "Frame" {
        BackgroundColor3 = Color3.fromRGB(35, 35, 42),
        BorderSizePixel = 0,
    },
    Accent = accent,
}
```

쓰는 쪽은 이 모듈을 require해서 `Styles.Card`와 `Styles.Accent(색)`을 숫자 키 자리에 놓습니다.

`accent`에 색 대신 `Source`를 넘기면, 2절처럼 그 값을 따라가는 묶음이 됩니다. 따로 돌려 보는 예입니다.

```luau
-- 새 예시: 별도 스크립트
const TextButton = q.Elem "TextButton"
const Styles = require("@game/ReplicatedStorage/Client/UI/Styles")

const accentColor = q.Source(Color3.fromRGB(0, 162, 255))

const button = TextButton {
    Styles.Accent(accentColor),
    Text = "+ 1",
}

accentColor:Set(Color3.fromRGB(240, 60, 60))
```

**실행하면** 버튼이 파란색으로 만들어졌다가, `accentColor:Set`에서 빨간색으로 바뀝니다.

테마를 바꿀 때 바뀌는 것은 이렇게 필드의 값입니다. 테마마다 `Modifier`를 통째로 만들어 `q.Source`에 담고 갈아 끼우려 하면 에러(`Quad0181`)가 납니다.

이 튜토리얼의 카운터는 이 모듈을 쓰지 않고, 만들어 두기만 합니다.

---

## 이해 점검

```quiz
# 문자 키와 Modifier가 겹치면

`TextButton { SomeMod, Text = "확정" }`에서 `SomeMod`에도 `Text`가 있다면 버튼의 글자는 무엇인가요?

- [x] 문자 키에 적은 `"확정"`입니다
- [ ] `SomeMod`가 가진 글자입니다
- [ ] 같은 프로퍼티를 둘이 적어서 에러가 납니다

같은 프로퍼티를 문자 키에도 적으면 문자 키가 이깁니다.
```

```quiz
# setter를 부른 뒤의 원본

`const WideCardStyle = CardStyle:Size(UDim2.fromOffset(320, 160))`을 부른 뒤 `CardStyle`은 어떻게 되나요?

- [ ] `CardStyle`에도 `Size`가 생깁니다
- [x] 그대로입니다. `Size`가 있는 것은 새로 만들어진 `WideCardStyle`뿐입니다
- [ ] 더 쓸 수 없게 되어 `WideCardStyle`만 놓을 수 있습니다

setter는 원본을 고치지 않고, 그 필드만 바꾼 새 `Modifier`를 돌려줍니다.
```

---

## 더 알고 싶다면

- setter, `Peek`, `Apply`, `Overridden`, 필드에 `nil`과 `q.None`을 넣을 때의 차이 — [레퍼런스: `Modifier`](../reference/core/08-modifier.md)
- 클래스 이름이 하는 일, 테이블 형태와 체인 형태(`q.Modifier "TextButton" ():TextSize(16)`)의 타입 검사 차이, 이벤트·자식까지 묶는 `q.Spread` — [레퍼런스: `q.Modifier`](../reference/roblox/03-modifier-spread.md)
- `Modifier` 여럿과 `Spread`의 우선순위, 바깥에서 `Modifier`를 받는 컴포넌트 — [01. 컴포넌트 경계 규약과 스타일 합성](../how-to/01-component-conventions.md)
- `Source`에 `Modifier`를 담으면 왜 막히는지 — [10. 에러 읽는 법](../how-to/10-debugging-and-troubleshooting.md) 함정 5
- 토큰 여럿을 테마 하나로 묶는 실전 배치 — [05. 디자인 토큰과 테마 전환](../how-to/05-theme-and-dynamic-styling.md)
