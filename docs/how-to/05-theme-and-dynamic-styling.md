---
title: "05. 다크 테마와 라이트 테마"
description: "색에 역할 이름을 붙인 토큰을 만들고, 스위치 하나로 화면 전체의 색이 부드럽게 바뀌게 합니다. 토큰을 스타일과 컴포넌트에서 쓰는 법까지 다룹니다"
---
# [실전 레시피] 05. 다크 테마와 라이트 테마

> **대상 독자**: 다크 테마와 라이트 테마를 오가는 화면을 만들려는 개발자  
> **다루는 개념**: 색 토큰, `q.Operator.Indexed`, `q.Animate`, 토큰을 쓰는 `Modifier`

```luau
-- 시작하기 13장의 설정 모듈
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

이 장은 파일 다섯을 만듭니다. `Palettes.luau`, `Theme.luau`, `Styles.luau`, `ThemedButton.luau`, `SettingsCard.luau`입니다. 모두 위의 줄로 시작합니다.

---

## 1. 만들 것

설정 화면에 "테마 전환" 버튼이 있습니다. 누르면 배경, 글자, 버튼의 색이 한꺼번에 바뀝니다. 뚝 끊기지 않고 0.25초에 걸쳐 넘어갑니다.

색을 화면마다 `Color3.fromRGB(...)`로 적어 두면 이렇게 할 수 없습니다. 바꿀 곳을 다 찾아다녀야 합니다.

그래서 색에 **역할 이름**을 붙입니다. `Background`, `Surface`, `TextPrimary`, `TextMuted`, `Accent`, `Border`입니다. 화면은 색 대신 이 이름을 적고, 이름이 가리키는 색을 한곳에서 바꿉니다. 이 이름 하나를 토큰이라고 부릅니다.

---

## 2. 토큰 만들기

<!-- tabs: Theme.luau, Palettes.luau -->
```luau
-- Theme.luau
const Palettes = require("./Palettes")

const isDark = q.Source(true)

-- 지금 쓸 팔레트
const palette: q.State<Palettes.ColorPalette> = isDark:Compute(function(dark)
    return if dark:Get() then Palettes.DARK else Palettes.LIGHT
end)

--- 팔레트의 키 하나를 따라가는 색 토큰을 만든다. 색이 바뀔 때는 0.25초에 걸쳐 넘어간다.
--- 팔레트에 없는 키를 넘기면 nil을 담은 토큰이 되고, 그 토큰을 프로퍼티에 꽂는 줄에서 에러가 난다.
-- 반환 타입을 적어야 토큰을 Text 같은 엉뚱한 자리에 꽂았을 때 타입 검사가 잡는다
local function token(key: string): q.State<Color3>
    return palette
        -- 키 이름만으로는 값의 타입을 알 수 없어 <<Color3>>를 직접 적는다
        :Apply(q.Operator.Indexed<<Color3>>(key))
        :Apply(q.Animate({
            Time = 0.25,
            Style = Enum.EasingStyle.Quad,
            Direction = Enum.EasingDirection.Out,
        }))
end

return {
    IsDark = isDark,
    Toggle = function()
        isDark:Set(not isDark:Get())
    end,
    Tokens = {
        Background = token("Background"),
        Surface = token("Surface"),
        TextPrimary = token("TextPrimary"),
        TextMuted = token("TextMuted"),
        Accent = token("Accent"),
        Border = token("Border"),
    },
}
```

```luau
-- Palettes.luau
export type ColorPalette = {
    Background: Color3,
    Surface: Color3,
    TextPrimary: Color3,
    TextMuted: Color3,
    Accent: Color3,
    Border: Color3,
}

const LIGHT: ColorPalette = {
    Background = Color3.fromRGB(248, 249, 250),
    Surface = Color3.fromRGB(255, 255, 255),
    TextPrimary = Color3.fromRGB(33, 37, 41),
    TextMuted = Color3.fromRGB(108, 117, 125),
    Accent = Color3.fromRGB(13, 110, 253),
    Border = Color3.fromRGB(222, 226, 230),
}

const DARK: ColorPalette = {
    Background = Color3.fromRGB(18, 18, 18),
    Surface = Color3.fromRGB(30, 30, 30),
    TextPrimary = Color3.fromRGB(240, 240, 240),
    TextMuted = Color3.fromRGB(160, 160, 160),
    Accent = Color3.fromRGB(66, 153, 225),
    Border = Color3.fromRGB(45, 45, 45),
}

return {
    LIGHT = LIGHT,
    DARK = DARK,
}
```
<!-- /tabs -->

두 테마의 색 묶음은 `Palettes.luau`에 따로 두었습니다. 토큰은 색 프로퍼티에 꽂는 `State`입니다. `token` 함수가 세 단계로 만듭니다.

1. `palette`가 지금 쓸 색 묶음을 고릅니다. `isDark`가 바뀌면 `Palettes.LIGHT`와 `Palettes.DARK`를 오갑니다.
2. [`q.Operator.Indexed`](../reference/sugar/02-operator.md)가 그 묶음에서 키 하나를 읽습니다.
3. [`q.Animate`](../getting-started/18-animation.md)가 값이 바뀔 때 0.25초에 걸쳐 넘어가게 합니다.

2단계와 3단계는 [시작하기 14장](../getting-started/14-functions.md)의 `:Apply`로 이어 붙였습니다. 토큰마다 `:Compute`를 하나씩 쓰지 않아도 됩니다.

`q.Animate`를 붙인 `State`는 프로퍼티에만 꽂습니다. `:Get`으로 색을 읽거나 다시 `:Compute`하지 않습니다. 지금 색이 필요하면 `Theme.IsDark`를 봅니다.

---

## 3. 토큰 쓰기

토큰은 `State`라서 프로퍼티 자리에 그대로 적습니다. `Modifier`의 필드에도 적을 수 있습니다.

```luau
-- Styles.luau
const Theme = require("./Theme")

return {
    Button = q.Modifier "TextButton" ()
        :Size(UDim2.new(0, 120, 0, 40))
        :BackgroundColor3(Theme.Tokens.Accent)
        :BorderSizePixel(0),
}
```

버튼 컴포넌트는 이 스타일을 기본으로 깔고, 부르는 쪽이 넘긴 `Modifier`를 그 뒤에 놓습니다. [01장 1절](./01-component-conventions.md#1-스타일을-바깥에서-받기)의 모양 그대로입니다.

```luau
-- ThemedButton.luau
const Styles = require("./Styles")

local function ThemedButton(props: {
    read Text: string?,
    read OnClick: () -> (),
    read Modifier: q.ModifierInto<TextButton>?,
})
    return q.Elem "TextButton" {
        Styles.Button, -- 기본 스타일
        props.Modifier or q.None, -- 부르는 쪽이 넘긴 것이 기본 스타일을 덮는다
        Text = props.Text or "",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        FontFace = Font.fromEnum(Enum.Font.GothamBold),
        TextSize = 14,
        Activated = function()
            props.OnClick()
        end,
    }
end

return ThemedButton
```

`Styles.Button`은 여러 버튼이 같이 씁니다. 버튼마다 다른 `Modifier`를 뒤에 놓아도 `Styles.Button` 자체는 바뀌지 않습니다.

---

## 4. 화면에 놓기

```luau collapse={7-8,10-12,15-20,26-31}
-- SettingsCard.luau
const Theme = require("./Theme")
const ThemedButton = require("./ThemedButton")

local function SettingsCard()
    return q.Elem "Frame" {
        Size = UDim2.new(0, 360, 0, 240),
        Position = UDim2.new(0.5, -180, 0.5, -120),
        BackgroundColor3 = Theme.Tokens.Surface,
        BorderSizePixel = 0,

        UICorner = UDim.new(0, 12),

        q.Elem "TextLabel" {
            Size = UDim2.new(1, -40, 0, 30),
            Position = UDim2.new(0, 20, 0, 20),
            BackgroundTransparency = 1,
            FontFace = Font.fromEnum(Enum.Font.GothamBold),
            TextSize = 18,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Theme.Tokens.TextPrimary,
            Text = "화면 설정",
        },

        q.Elem "TextLabel" {
            Size = UDim2.new(1, -40, 0, 20),
            Position = UDim2.new(0, 20, 0, 55),
            BackgroundTransparency = 1,
            FontFace = Font.fromEnum(Enum.Font.Gotham),
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Theme.Tokens.TextMuted,
            Text = "테마와 표시 옵션을 바꿉니다.",
        },

        ThemedButton {
            Text = "테마 전환",
            OnClick = Theme.Toggle,
            Modifier = q.Modifier "TextButton" ()
                :Position(UDim2.new(0, 20, 1, -60))
                :Size(UDim2.new(0, 140, 0, 38)),
        },
    }
end
```

카드의 배경, 두 라벨의 글자색, 버튼의 배경이 모두 토큰입니다. 버튼을 누르면 `Theme.Toggle`이 `isDark`를 뒤집고, 네 곳의 색이 같이 넘어갑니다.

버튼의 흰 글자는 두 테마에서 같아서 토큰으로 두지 않았습니다.

### 깊은 곳까지 보내야 할 때

이 장의 파일들은 `Theme.luau`를 바로 `require`합니다. 화면이 하나뿐이면 이것으로 충분합니다.

테마를 화면마다 다르게 주고 싶거나, 컴포넌트가 `Theme.luau`의 위치를 몰라야 한다면 [시작하기 16장](../getting-started/16-context.md)의 `Context`에 실어 보냅니다.

### 움직임을 끄고 싶을 때

움직임을 줄이는 설정을 켠 사용자에게는 색이 바로 바뀌어야 합니다. `q.Animate`의 `CanAnimate` 옵션에 `false`를 주면 넘어가는 과정 없이 값이 바로 나갑니다. 옵션 전부는 [레퍼런스: Tween과 Animate](../reference/roblox/06-tween-animate.md)에 있습니다.

---

## 이해 점검

```quiz
# 토큰을 꽂은 줄에서 나는 에러

`token("TextPrimray")`로 토큰을 만드는 줄은 조용히 지나갔는데, 그 토큰을 글자색에 꽂은 줄에서 에러가 납니다. 까닭은 무엇인가요?

- [x] 팔레트에 없는 키라서 토큰이 `nil`을 담고 있습니다. `q.Operator.Indexed`는 없는 키에 에러를 내지 않고, 엔진이 글자색에 `nil`을 받지 않습니다
- [ ] `q.Animate`를 붙인 토큰은 첫 값이 0.25초 뒤에 나오므로, 그 전에 꽂으면 에러가 납니다
- [ ] 토큰은 `Modifier`의 필드에만 적을 수 있고, 프로퍼티 자리에는 직접 적을 수 없습니다

에러는 키를 틀린 줄이 아니라 토큰을 쓰는 줄에서 납니다. 팔레트의 키와 `token`에 넘기는 이름을 맞춰 둡니다.
```

```quiz
# 테마 전환 버튼

"테마 전환" 버튼을 누르면 카드의 배경과 글자색이 같이 바뀝니다. 버튼의 핸들러가 하는 일은 무엇인가요?

- [x] `isDark` 하나를 뒤집습니다. 색을 쓰는 곳은 모두 토큰을 따라 바뀝니다
- [ ] 카드와 라벨을 찾아 색을 하나씩 다시 적습니다
- [ ] 화면을 지우고 새 팔레트로 다시 만듭니다

`palette`가 `isDark`를 따라 바뀌고, 토큰이 `palette`를 따라 바뀌고, 프로퍼티가 토큰을 따라 바뀝니다. 바꾸는 곳은 `isDark` 하나입니다.
```
