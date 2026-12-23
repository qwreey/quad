---
title: "01. 여러 화면에서 쓸 버튼 만들기"
description: "버튼 하나를 여러 화면에서 쓸 수 있게 만들어 갑니다. 바깥에서 스타일을 받고, 안쪽 원소에 핸들러를 더 꽂게 하고, 자식을 받고, 값이든 State든 받는 prop을 다룹니다"
---
# [실전 레시피] 01. 여러 화면에서 쓸 버튼 만들기

> **대상 독자**: 컴포넌트를 만들어 여러 화면에 나눠 쓰려는 개발자  
> **다루는 개념**: 바깥에서 받는 `Modifier`와 `Ref`, 안쪽 원소에 꽂는 `Spread`, 자식을 받는 `SlotElement`, 값과 State를 같이 받는 prop

[시작하기 12장](../getting-started/12-components.md)에서 컴포넌트는 평범한 함수라는 것을, [10장](../getting-started/10-modifier.md)에서 스타일을 `Modifier`로 들고 다닌다는 것을 봤습니다. 이 장은 그 둘로 실제로 쓸 만한 컴포넌트를 만들어 갑니다. 부르는 쪽이 원하는 만큼 바꿀 수 있고, 바꾸면 안 되는 것은 지켜지는 컴포넌트입니다.

예제는 `--!strict`로 적었고, 아래 줄들이 파일 머리에 있다고 봅니다. `q`는 [시작하기 13장](../getting-started/13-component-types.md)의 설정 모듈입니다.

```luau
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
const None = q.None

-- 설정 모듈이 다시 내보내지 않는 타입(SpreadInto)을 쓸 때
const RobloxModule = require("@game/ReplicatedStorage/roblox_packages/quad_roblox")
```

---

## 1. 스타일을 바깥에서 받기

게임에 파란 버튼이 여러 화면에 있습니다. 함수 하나로 묶습니다.

```luau continue
local function PlainButton(props: { read Text: string, read OnClick: () -> () }): TextButton
    return q.Elem "TextButton" {
        Size = UDim2.fromOffset(140, 40),
        BackgroundColor3 = Color3.fromRGB(0, 140, 240),
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 16,
        UICorner = 8,

        Text = props.Text,
        Activated = function()
            props.OnClick()
        end,
    }
end
```

곧 문제가 생깁니다. 삭제 버튼은 빨갛고 조금 작아야 합니다. `Color`와 `Size`를 props에 더하면 당장은 풀리지만, 다음에는 글자 크기를, 그다음에는 테두리를 더하게 됩니다.

프로퍼티를 하나씩 받지 않고 `Modifier`를 통째로 받습니다. 기본 스타일도 `Modifier`로 만들어 두고, 받은 것을 그 **뒤에** 놓습니다.

```luau continue
type ButtonProps = {
    read Text: string,
    read OnClick: () -> (),
    read Modifier: q.ModifierInto<TextButton>?,
    read Ref: q.RefInMarker<TextButton?>?,
}

local function Button(props: ButtonProps): TextButton
    const baseStyle = q.Modifier "TextButton" {
        Size = UDim2.fromOffset(140, 40),
        BackgroundColor3 = Color3.fromRGB(0, 140, 240),
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 16,
    }

    return q.Elem "TextButton" {
        baseStyle,
        props.Modifier or None, -- 뒤에 놓인 Modifier가 같은 프로퍼티를 덮는다
        props.Ref or None,

        -- 직접 적은 프로퍼티는 어떤 Modifier도 덮지 못한다
        Text = props.Text,
        Activated = function()
            props.OnClick()
        end,
        UICorner = 8,
    }
end

const confirm = Button { Text = "확인", OnClick = function() print("확인") end }

const delete = Button {
    Text = "삭제",
    OnClick = function() print("삭제") end,
    Modifier = q.Modifier "TextButton" {
        BackgroundColor3 = Color3.fromRGB(240, 60, 60),
        Size = UDim2.fromOffset(100, 36),
    },
}
```

`delete`는 색과 크기만 바뀝니다. 글자색과 글자 크기는 기본 스타일 그대로입니다. `Modifier`는 프로퍼티 단위로 덮기 때문입니다.

이 모양에서 컴포넌트를 만드는 사람이 정하는 것은 둘입니다.

| 프로퍼티 | 적는 곳 |
|---|---|
| 부르는 쪽이 바꿔도 되는 것 | 기본 스타일 `Modifier`에 적고, 받은 `Modifier`를 그 뒤에 놓습니다. |
| 부르는 쪽이 바꾸면 안 되는 것 | 원소 테이블에 직접 적습니다. |

위 `Button`에서 `Text`와 `UICorner`는 직접 적었으니, 부르는 쪽이 `Modifier`에 `Text`를 넣어 와도 바뀌지 않습니다.

`props.Ref`도 같은 식으로 받았습니다. 부르는 쪽이 버튼 인스턴스를 잡아야 할 때 [`Ref`](../getting-started/07-ref.md)를 넘깁니다.

### 받은 값은 꼭 놓습니다

```luau continue
local function BrokenButton(props: ButtonProps): TextButton
    return q.Elem "TextButton" {
        Text = props.Text,
        Activated = function()
            props.OnClick()
        end,
        -- props.Modifier와 props.Ref를 놓지 않았다
    }
end
```

이 버튼에 `Modifier`를 넘기면 아무 일도 일어나지 않습니다. 경고도 에러도 없습니다. quad는 넘겨받고 쓰지 않은 값을 알아채지 못합니다.

부르는 쪽이 스타일을 줬는데 화면이 그대로라면, 컴포넌트가 그 값을 놓았는지부터 봅니다.

### 타입은 `ModifierInto`로

`q.ModifierInto<TextButton>`은 `TextButton`의 `Modifier`와 그 조상 클래스(`GuiObject` 등)의 `Modifier`를 받습니다. 형제 클래스인 `TextLabel`의 `Modifier`는 타입 검사에서 거부합니다.

옵셔널 자리(`?`)에는 `RobloxModule.Modifier<TextButton>?`처럼 전체형을 적지 않습니다. Luau 타입 검사기가 옵셔널 자리의 전체형에서는 클래스를 검사하지 않아서, 다른 클래스의 `Modifier`를 넘겨도 통과합니다. `Ref`와 `Slot`도 같습니다. `q.RefInMarker<T>`, `q.SlotElement<T>`처럼 [시작하기 13장](../getting-started/13-component-types.md)의 마커 타입으로 받습니다. 타입 검사만 그런 것이고, 맞지 않는 값을 실제로 넣으면 실행할 때 에러가 납니다(luau-lsp 1.70.1 기준).

---

## 2. 안쪽 원소에 더 꽂게 하기

검색창 컴포넌트를 만듭니다. 바깥은 `Frame`이고 그 안에 `TextBox`가 있습니다.

부르는 쪽은 안쪽 `TextBox`에 포커스가 들어왔는지 알고 싶어 합니다. `Modifier`로는 안 됩니다. `Modifier`는 프로퍼티만 담고 이벤트는 담지 못합니다.

이럴 때 [`Spread`](../getting-started/10-modifier.md)를 받습니다. `Spread`는 원소 테이블의 조각입니다. 프로퍼티, 이벤트, `Ref`, 자식까지 담고, 놓인 자리에 펼쳐집니다.

```luau continue
type SearchBoxProps = {
    read Placeholder: string?,
    read FieldSpread: RobloxModule.SpreadInto<TextBox>?,
}

local function SearchBox(props: SearchBoxProps): Frame
    const active = q.Source(false)
    const borderSize: q.State<number> = active:Compute(function(a)
        return if a:Get() then 2 else 0
    end)

    return q.Elem "Frame" {
        Size = UDim2.fromOffset(240, 32),
        BorderSizePixel = borderSize, -- 포커스가 있는 동안 테두리를 보인다

        q.Elem "TextBox" {
            props.FieldSpread or None, -- 부르는 쪽의 조각이 이 자리에 펼쳐진다
            PlaceholderText = props.Placeholder or "",
            ClearTextOnFocus = false,

            Focused = function()
                active:Set(true)
            end,
            FocusLost = function()
                active:Set(false)
            end,
        },
    }
end

const focused = q.Source(false)

const box = SearchBox {
    Placeholder = "아이템 검색",
    FieldSpread = q.Spread "TextBox" {
        q.OnEvent "TextBox" "Focused" (function() focused:Set(true) end),
        q.OnEvent "TextBox" "FocusLost" (function() focused:Set(false) end),
        TextSize = 18,
        ClearTextOnFocus = true, -- 컴포넌트가 직접 적은 키라 바뀌지 않는다
    },
}
```

부르는 쪽의 `TextSize = 18`은 들어갑니다. `ClearTextOnFocus = true`는 들어가지 않습니다. 1절과 같은 규칙입니다. 컴포넌트가 원소 테이블에 직접 적은 키는 `Spread`도 덮지 못합니다.

### 같은 이벤트를 양쪽이 들을 때

`SearchBox`는 테두리를 켜고 끄려고 `Focused`와 `FocusLost`를 듣습니다. 부르는 쪽도 같은 두 이벤트를 듣습니다.

부르는 쪽이 `Spread` 안에 `Focused = fn`처럼 문자 키로 적으면, 컴포넌트가 직접 적은 `Focused`에 밀려 불리지 않습니다. 프로퍼티와 같은 규칙입니다.

그래서 `Spread` 안의 이벤트는 위 예처럼 [`q.OnEvent`](../getting-started/04-reacting.md)로 적습니다. `q.OnEvent`로 만든 값은 이름 없는 자리에 놓여서 밀려나지 않습니다. 컴포넌트의 핸들러와 부르는 쪽의 핸들러가 둘 다 불립니다.

### `Modifier`와 `Spread` 가운데 무엇으로 받을까

| 받으려는 것 | 쓰는 것 |
|---|---|
| 색, 크기 같은 프로퍼티만 | `Modifier`. 만들어 두고 여러 버튼에 넘길 수 있습니다. |
| 이벤트, `Ref`, 자식까지 | `Spread`. `Ref`나 자식을 담았으면 원소마다 새로 만듭니다. |

같은 키가 겹칠 때의 순서는 [시작하기 10장 2-2절](../getting-started/10-modifier.md#2-2-같은-키가-겹칠-때)에 있습니다.

---

## 3. 자식을 받기

제목과 본문 자리가 있는 대화상자를 만듭니다. 본문에 무엇이 들어갈지는 부르는 쪽이 정합니다.

자식은 `q.SlotElement<Instance>?`로 받습니다. 인스턴스 하나도 받고, 슬롯도 받고, 인스턴스나 `q.None`을 담은 `State`도 받는 타입입니다.

```luau continue
local function ModalDialog(props: { read Title: string, read Children: q.SlotElement<Instance>? }): Frame
    return q.Elem "Frame" {
        Size = UDim2.fromOffset(400, 300),
        BackgroundColor3 = Color3.fromRGB(25, 25, 30),

        q.Elem "TextLabel" {
            Text = props.Title,
            Size = UDim2.new(1, 0, 0, 40),
        },

        q.Elem "Frame" {
            Position = UDim2.fromOffset(0, 40),
            Size = UDim2.new(1, 0, 1, -40),
            BackgroundTransparency = 1,

            props.Children or None, -- 받은 자식을 본문 자리에 놓는다
        },
    }
end

-- 인스턴스 하나를 넘긴다
const notice = ModalDialog {
    Title = "알림",
    Children = q.Elem "TextLabel" { Text = "저장했습니다" },
}

-- 슬롯을 넘긴다
const body = q.Slot<<Instance>>({ q.Elem "TextLabel" { Text = "본문" } })
const settings = ModalDialog { Title = "설정", Children = body }
```

내용이 고정이면 인스턴스 하나를 넘깁니다. 열어 둔 채로 내용을 바꿔야 하면 슬롯을 넘깁니다. 부르는 쪽이 `body:Add(...)`, `body:Remove(...)`로 갈아 끼우고, 컴포넌트는 자리 하나만 잡아 두면 됩니다.

자식 여럿을 배열(`{ Instance }`)로 받아 `table.unpack`으로 펼치지는 않습니다. `table.unpack`은 테이블의 마지막 자리에 있을 때만 전부 펼쳐지고, 중간에 있으면 첫 값 하나만 들어갑니다.

컴포넌트가 형제 여럿을 **돌려줘야** 할 때는 슬롯을 돌려줍니다. [시작하기 12장 1-2절](../getting-started/12-components.md)에 있습니다.

---

## 4. 값이든 State든 받는 prop

토글 스위치를 만듭니다. 어떤 화면은 `Disabled = true`로 고정해서 쓰고, 어떤 화면은 `Disabled = someState`로 바뀌는 값을 넘기고 싶어 합니다.

받는 자리의 타입을 `boolean | q.StateMarker<boolean>`으로 둡니다. 그리고 함수 첫머리에서 **State 하나로 맞춥니다.** 그러면 그 아래 코드는 둘을 가를 필요 없이 `:Compute`와 `:Get`만 씁니다.

```luau continue
type ToggleProps = {
    read Disabled: (boolean | q.StateMarker<boolean>)?,
    read Width: (number | q.StateMarker<number>)?,
}

local function boolState(v: (boolean | q.StateMarker<boolean>)?, default: boolean): q.State<boolean>
    if v == nil then
        return q.Source(default)
    elseif type(v) == "boolean" then
        return q.Source(v) -- 고정된 값은 새 Source로 감싼다
    end
    return q.Marker.toState(v) -- State는 그대로 쓴다
end

local function numberState(v: (number | q.StateMarker<number>)?, default: number): q.State<number>
    if v == nil then
        return q.Source(default)
    elseif type(v) == "number" then
        return q.Source(v)
    end
    return q.Marker.toState(v)
end

local function Toggle(props: ToggleProps): TextButton
    const disabled = boolState(props.Disabled, false)
    const width = numberState(props.Width, 120)

    const size: q.State<UDim2> = width:Compute(function(w)
        return UDim2.fromOffset(w:Get(), 32)
    end)
    const transparency: q.State<number> = disabled:Compute(function(d)
        return if d:Get() then 0.5 else 0
    end)

    return q.Elem "TextButton" {
        Size = size,
        BackgroundTransparency = transparency,
        Text = "",
    }
end

const fixed = Toggle { Disabled = true }

const locked = q.Source(false)
const live = Toggle { Disabled = locked, Width = 160 }
```

`boolState`와 `numberState`를 제네릭 함수 하나(`asState<T>`)로 합치지는 않습니다. State를 넘긴 호출에서 결과를 `q.State<boolean>`으로 받는 줄이 타입 에러가 됩니다(luau-lsp 1.70.1 기준). 쓰는 타입은 불린, 숫자, 문자열 정도라 타입마다 하나씩 둡니다.

값의 타입까지 제네릭으로 받는 컴포넌트(`RadioButton<T>`, `Combo<T>`)를 라이브러리로 내놓는다면 받는 법이 따로 있습니다. [확장 02. 제네릭 컴포넌트의 타입](../extend/02-generic-component-types.md)을 봅니다.

---

## 5. `--!strict`에서 더 적는 타입

시작하기의 화면 코드는 13장을 빼면 타입을 거의 적지 않습니다. 컴포넌트를 `--!strict`로 쓸 때는 두 곳에 타입을 적습니다.

| 자리 | 적는 것 | 적지 않으면 |
|---|---|---|
| `:Compute` 결과를 받는 줄 | `const size: q.State<UDim2> = ...` | 그 값을 쓰는 곳이 검사되지 않습니다. `Text`에 숫자를 넣어도 조용합니다. |
| `Slot:List`에 변수로 넘기는 key 함수 | `(item: T, index: number) -> any` | 인자를 하나만 받는 함수는 들어가지 않습니다. 그 자리에 바로 쓴 함수는 괜찮습니다. |

4절의 `Toggle`이 첫째 줄의 예입니다. 타입 검사기는 `:Compute`에 넘긴 함수가 돌려주는 값을 받는 줄의 타입과 맞춰 보지 않습니다. 그래서 받는 줄에 적는 타입은 손으로 맞춥니다.

`:Compute`를 원소 테이블 안에 바로 쓰지 않는 것도 같은 까닭입니다. `Text = n:Compute(function(v) ... end)`처럼 쓰면 돌려주는 값의 타입이 `Text`와 대조되지 않습니다. 위처럼 타입을 적은 변수로 먼저 뺍니다.

그 밖에 `--!strict`에서 만나는 진단은 [08장 7절의 표](./08-migrating-from-v1.md)에 모여 있습니다.

---

## 이해 점검

```quiz
# 스타일을 줬는데 그대로일 때

`Button { Text = "삭제", Modifier = redStyle }`로 불렀는데 버튼이 여전히 파랗습니다. 에러는 없습니다. 가장 먼저 볼 곳은 어디인가요?

- [x] `Button` 안에서 `props.Modifier`를 원소 테이블에 놓았는지 봅니다
- [ ] `redStyle`을 `q.Spread`로 다시 만듭니다
- [ ] `Modifier` 대신 `BackgroundColor3`를 props에 따로 받습니다

quad는 넘겨받고 놓지 않은 값을 알아채지 못해서 경고도 에러도 내지 않습니다. 놓았는데도 그대로라면, 컴포넌트가 그 프로퍼티를 원소 테이블에 직접 적었는지 봅니다. 직접 적은 프로퍼티는 `Modifier`가 덮지 못합니다.
```

```quiz
# 부르는 쪽이 바꾸면 안 되는 프로퍼티

`SearchBox`의 안쪽 `TextBox`에서 `ClearTextOnFocus = false`를 부르는 쪽이 바꾸지 못하게 하려면 어디에 적나요?

- [x] 안쪽 `TextBox`의 원소 테이블에 직접 적습니다
- [ ] 기본 스타일 `Modifier`에 적고 맨 뒤에 놓습니다
- [ ] 받은 `Spread` 뒤에 `Spread`를 하나 더 놓아 덮습니다

원소 테이블에 직접 적은 키는 `Modifier`도 `Spread`도 덮지 못합니다. 바꿔도 되는 것은 기본 스타일 `Modifier`에 적고, 받은 `Modifier`를 그 뒤에 놓습니다.
```

```quiz
# 열어 둔 채로 내용을 바꾸는 대화상자

`ModalDialog`를 열어 둔 채로 본문의 줄을 더하고 빼야 합니다. `Children`에 무엇을 넘기나요?

- [x] 슬롯을 넘기고, 부르는 쪽이 그 슬롯에 `:Add`와 `:Remove`를 합니다
- [ ] 줄이 바뀔 때마다 `ModalDialog`를 새로 만듭니다
- [ ] 인스턴스 배열을 넘기고 컴포넌트가 `table.unpack`으로 펼칩니다

`q.SlotElement<Instance>?`는 인스턴스 하나도 슬롯도 받습니다. 슬롯을 넘기면 컴포넌트는 자리만 잡아 두고, 내용은 부르는 쪽이 갈아 끼웁니다.
```
