---
title: "06. 다시 위로 올려보내기 — q.OnChange와 q.Out"
description: "입력창에 타이핑한 값처럼 엔진이 바꾼 프로퍼티를 q.OnChange로 받아 Source에 넣고, 그대로 넣을 때는 q.Out으로 줄여 씁니다"
---
# [시작하기] 06. 다시 위로 올려보내기 — q.OnChange와 q.Out

> **대상 독자**: [05. 반응형 태그와 Attribute](./05-tag-attr.md)을 끝낸 개발자  
> **목표**: 입력창에 타이핑한 글자를 소스로 받아 오기

지금까지 값은 소스에서 인스턴스로 내려가기만 했습니다. 그런데 입력창에 사용자가 타이핑하면, 그 글자는 quad가 아니라 엔진이 Text에 씁니다. 이 장에서는 그 글자를 다시 소스로 올립니다.

---

## 1. 입력창 놓기

이름을 담을 `name`과, 그 이름을 보여 줄 라벨, 이름을 적을 입력창(TextBox)을 둡니다. 라벨의 Text에는 name으로 만든 글을, 입력창의 Text에는 name을 꽂습니다.

```luau collapse={1-5,9-12,20-24}
-- 파일 머리
const TextLabel = q.Elem "TextLabel"
const TextBox = q.Elem "TextBox"

-- … screen 줄 아래에 이어집니다
const name = q.Source("quad")

const nameLabel = TextLabel {
    Position = UDim2.fromOffset(20, 20),
    Size = UDim2.fromOffset(240, 28),
    BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Text = name:Compute(function(n)
        return `{n:Get()}의 카운터`
    end),
}
nameLabel.Parent = screen

const nameBox = TextBox {
    Position = UDim2.fromOffset(20, 52),
    Size = UDim2.fromOffset(240, 32),
    BackgroundColor3 = Color3.fromRGB(50, 50, 58),
    TextColor3 = Color3.fromRGB(255, 255, 255),
    PlaceholderText = "이름",
    Text = name,
}
nameBox.Parent = screen
```

**실행하면** 화면 왼쪽 위에 `quad의 카운터`라는 글씨와, `quad`가 적힌 입력창이 뜹니다.

입력창에 다른 이름을 타이핑해도 라벨은 바뀌지 않습니다. `Text = name`은 값을 내려보내기만 해서, 엔진이 입력창에 쓴 글자는 name에 들어오지 않습니다.

---

## 2. 프로퍼티가 바뀔 때 — `q.OnChange`

`q.OnChange`는 프로퍼티가 바뀔 때마다 함수를 부릅니다. 입력창의 Text처럼 사람이 바꾸는 값에도, AbsoluteSize나 AbsolutePosition처럼 엔진이 계산해 바꾸는 값에도 씁니다.

```luau collapse={1-19,24-33}
-- 파일 머리
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"
const TextBox = q.Elem "TextBox"

-- … screen 줄 아래에 이어집니다
const name = q.Source("quad")

const nameLabel = TextLabel {
    Position = UDim2.fromOffset(20, 20),
    Size = UDim2.fromOffset(240, 28),
    BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Text = name:Compute(function(n)
        return `{n:Get()}의 카운터`
    end),
}
nameLabel.Parent = screen

const nameBox = TextBox {
    q.OnChange "TextBox" "Text" (function(text)
        name:SetIfChanged(text)
    end),

    Position = UDim2.fromOffset(20, 52),
    Size = UDim2.fromOffset(240, 32),
    BackgroundColor3 = Color3.fromRGB(50, 50, 58),
    TextColor3 = Color3.fromRGB(255, 255, 255),
    PlaceholderText = "이름",
    Text = name,
}
nameBox.Parent = screen

const resetButton = TextButton {
    Position = UDim2.fromOffset(20, 92),
    Size = UDim2.fromOffset(120, 28),
    Text = "이름 되돌리기",
    Activated = function()
        name:Set("quad")
    end,
}
resetButton.Parent = screen
```

입력창의 숫자 키 자리에 놓습니다. 클래스 이름, 프로퍼티 이름, 함수를 차례로 받고, 함수는 새 값을 받습니다.

`Text = name`이 내려보내고, `q.OnChange`가 올려보냅니다. 엔진에서 올라온 값을 소스에 넣을 때는 `:SetIfChanged`를 기본으로 씁니다.

**실행하면** 입력창에 타이핑하는 대로 라벨이 따라 바뀝니다. 이름 되돌리기 버튼을 누르면 입력창도 quad로 돌아갑니다.

엔진이 계산하는 프로퍼티도 같은 모양입니다. 프레임의 실제 너비를 소스에 받아 두려면 이렇게 씁니다.

```luau skip
const width = q.Source(0)
…
    q.OnChange "Frame" "AbsoluteSize" (function(size)
        width:SetIfChanged(size.X)
    end),
```

### 2-1. 바꿔서 되쓸 때

입력창에 친 글자를 숫자로 받아, 그 입력창에 꽂힌 소스에 다시 넣는 경우가 흔합니다.

```luau collapse={19-25}
-- 파일 머리
const TextBox = q.Elem "TextBox"

-- … screen 줄 아래에 이어집니다
const age = q.Source(20)

const ageBox = TextBox {
    Text = age:Compute(function(a)
        return tostring(a:Get())
    end),
    q.OnChange "TextBox" "Text" (function(text)
        const n = tonumber(text)
        if n then
            age:SetIfChanged(n)
        else
            age:Emit() -- 입력창을 age의 값으로 되돌린다
        end
    end),

    Position = UDim2.fromOffset(20, 52),
    Size = UDim2.fromOffset(240, 32),
    BackgroundColor3 = Color3.fromRGB(50, 50, 58),
    TextColor3 = Color3.fromRGB(255, 255, 255),
}
ageBox.Parent = screen
```

값은 이렇게 돕니다.

```mermaid
flowchart LR
    A["<code>age</code>"] -->|"<code>:Compute</code>로 글자가 되어"| B["입력창 <code>Text</code>"]
    B -->|"바뀌면 <code>q.OnChange</code>"| C{"<code>age</code>와 같은 값?"}
    C -->|"다르면 <code>:SetIfChanged</code>가 넣음"| A
    C -->|"같으면"| D["멈춤"]
```

`:SetIfChanged`는 같은 값이면 넣지 않으므로, 내려간 값이 그대로 올라오면 고리가 거기서 멈춥니다. `:Set`이었다면 같아도 다시 age로 들어가 한 바퀴를 더 돕니다. 2절의 name도 같은 고리입니다.

숫자가 아닌 글자를 치면 넣을 값이 없습니다. 그냥 넘기면 입력창에 친 글자가 남아 age와 어긋나므로, `age:Emit()`으로 알려 입력창을 그 값으로 되돌립니다. 되돌린 글자가 다시 올라오면 이번엔 숫자라서 `:SetIfChanged`에서 멈춥니다.

### 2-2. 고쳐서 넣을 때

최대 길이로 자르기처럼 입력을 고쳐서 넣을 때는 넣는 메서드를 둘로 가릅니다.

```luau collapse={1-16,27-33}
-- 파일 머리
const TextBox = q.Elem "TextBox"

-- … screen 줄 아래에 이어집니다
const name = q.Source("quad")

-- 한글이 깨지지 않게 네 글자로 자른다
local function clip(text)
    const max = 4
    const count = utf8.len(text)
    if count == nil or count <= max then
        return text
    end
    return string.sub(text, 1, utf8.offset(text, max + 1) - 1)
end

const nameBox = TextBox {
    Text = name,
    q.OnChange "TextBox" "Text" (function(text)
        const cut = clip(text)   -- 네 글자로 자른 글자
        if cut == text then
            name:SetIfChanged(text)
        else
            name:Set(cut) -- 입력창을 자른 글자로 되돌린다
        end
    end),

    Position = UDim2.fromOffset(20, 52),
    Size = UDim2.fromOffset(240, 32),
    BackgroundColor3 = Color3.fromRGB(50, 50, 58),
    TextColor3 = Color3.fromRGB(255, 255, 255),
}
nameBox.Parent = screen
```

- 고칠 것이 없으면 `:SetIfChanged`로 넣습니다.
- 고쳤으면 `:Set`으로 넣습니다. 같은 값이어도 알려서 입력창이 고친 글자로 되돌아갑니다.
- 접힌 부분의 `clip`은 글자 수를 `utf8`로 세어 자릅니다. 한글은 한 글자가 여러 바이트라서 `string.sub`으로 바로 자르면 글자가 깨집니다.

고쳤을 때 `:SetIfChanged`를 쓰면 안 되는 이유는 표로 보면 보입니다.

| | 입력창 `Text` | 소스 |
|---|---|---|
| 처음 | `asdf` | `asdf` |
| `f`를 하나 더 침 | `asdff` | `asdf` |
| 잘라서 `:SetIfChanged("asdf")` | `asdff` 그대로 | `asdf`와 같아서 아무 일도 없음 |
| 잘라서 `:Set("asdf")` | `asdf`로 되돌아감 | 같아도 알려서 다시 내려감 |

잘라 낸 값이 소스에 이미 든 값과 같으면 `:SetIfChanged`는 아무것도 하지 않아서, 입력창에 넘친 글자가 남습니다.

---

## 3. 그대로 넣을 때 — `q.Out`

받은 값을 바꾸지 않고 소스에 그대로 넣을 때는 `q.Out`으로 줄여 씁니다.

```luau skip
    q.Out "TextBox" "Text" (name),

    -- 위 한 줄은 아래와 같습니다
    q.OnChange "TextBox" "Text" (function(text)
        name:SetIfChanged(text)
    end),
```

`q.Out`은 이 모양을 줄인 것이라, `q.Out "Frame" "AbsoluteSize" (size)`처럼 다른 프로퍼티에도 같은 모양으로 씁니다.

`q.Out`에는 `Source<T>`만 넘길 수 있습니다. `:Compute` 결과는 `:Set`이 없어서 넘기면 에러가 납니다.

---

## 이해 점검

```quiz
# 넘친 글자가 남는 때

2-2절의 코드에서 글자를 잘랐을 때도 `name:SetIfChanged(cut)`으로 넣었습니다. 입력창에 넘친 글자가 남는 것은 언제인가요?

- [ ] 자를 때마다 늘 남습니다
- [x] 자른 글자가 name에 이미 든 값과 같을 때만 남습니다
- [ ] 남지 않습니다. 자른 글자가 늘 입력창으로 내려갑니다

name이 `asd`일 때 `asdfg`를 붙여 넣으면, 자른 `asdf`가 name과 달라서 입력창이 `asdf`로 돌아옵니다. 거기서 한 글자를 더 치면 자른 `asdf`가 name과 같아 아무 일도 없고, 입력창에 `asdff`가 남습니다. `:Set`으로 넣으면 두 경우 모두 돌아옵니다.
```

---

## 더 알고 싶다면

- `q.Out`을 걸면 안 되는 프로퍼티, 이벤트를 받는 `q.OnEvent` — [레퍼런스: `q.OnChange` / `q.OnEvent` / `q.Out`](../reference/roblox/05-onchange.md)
- 입력창 여럿을 `q.Out`으로 받아 한곳에 모으기, 앞뒤 공백 다듬기 — [02. 가입 폼 만들기](../how-to/02-form-validation-pattern.md)
- `:Set`과 `:SetIfChanged` — [레퍼런스: `Source`](../reference/core/02-source.md)
