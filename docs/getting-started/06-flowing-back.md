---
title: "06. 다시 위로 올려보내기 — q.Out"
description: "입력창에 타이핑한 값처럼 엔진이 바꾼 프로퍼티를 q.Out으로 Source에 다시 써 넣습니다"
---
# [시작하기] 06. 다시 위로 올려보내기 — `q.Out`

> **대상 독자**: [05. 이름표와 속성](./05-tag-attr.md)을 끝낸 개발자
> **목표**: 입력창에 타이핑한 글자를 `Source`로 받아 오기

지금까지 값은 `Source`에서 인스턴스로 내려가기만 했습니다. 그런데 입력창에 사용자가 타이핑하면, 그 글자는 quad가 아니라 엔진이 `Text`에 씁니다. 이 장에서는 그 글자를 다시 `Source`로 올립니다.

05장 코드는 그대로 두고, `screen`에 라벨과 입력창을 하나씩 더합니다.

---

## 1. 입력창 놓기

이름을 담을 `name`과, 그 이름을 보여 줄 라벨, 이름을 적을 입력창(`TextBox`)을 둡니다. 라벨과 입력창 모두 `Text`에 `name`을 꽂습니다.

```luau
-- 파일 머리: 생성자에 TextBox를 더한다
const TextLabel = q.Elem "TextLabel"
const TextBox = q.Elem "TextBox"

-- … card 아래에 이어집니다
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

입력창의 글자를 지우고 다른 이름을 타이핑해 보세요. 라벨은 바뀌지 않습니다. `Text = name`은 값을 내려보내기만 해서, 엔진이 입력창에 쓴 글자는 `name`에 들어오지 않습니다.

---

## 2. `q.Out`으로 올려보내기

```luau skip
    q.Out "TextBox" "Text" (name),
```

`nameBox`의 숫자 키 자리에 이 줄을 더합니다. 엔진이 `TextBox`의 `Text`를 바꾸면, 그 값을 `name`에 써 넣습니다. 클래스 이름, 프로퍼티 이름, 써 넣을 `Source`를 차례로 받습니다.

`Text = name` 줄은 그대로 둡니다. `Text = name`이 내려보내고, `q.Out`이 올려보냅니다.

모아 보면 이렇습니다. 올라온 값이 다시 내려가는지 보려고, `name`을 `"quad"`로 되돌리는 버튼도 하나 답니다.

```luau
-- 파일 머리
const TextButton = q.Elem "TextButton"
const TextBox = q.Elem "TextBox"

-- … card 아래에 이어집니다(nameLabel은 1절 그대로)
const name = q.Source("quad")

const nameBox = TextBox {
    q.Out "TextBox" "Text" (name),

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

**실행하면** 입력창에 타이핑하는 대로 라벨이 따라 바뀝니다. `이름 되돌리기`를 누르면 입력창도 `quad`로 돌아갑니다.

`name`이 입력창에 쓰고 입력창이 다시 `name`에 쓰지만, 끝없이 돌지는 않습니다. `q.Out`은 받은 값을 03장의 `:SetIfChanged`로 넣어서, `name`에 이미 든 값과 같으면 아무 일도 일어나지 않습니다.

`q.Out`에는 `Source<T>`만 넘길 수 있습니다. `:Compute` 결과는 `:Set`이 없어서 넘기면 에러가 납니다.

---

## 3. 받은 값을 가공하고 싶을 때 — `q.OnChange`

받은 값을 바꿔서 넣거나 다른 일을 하고 싶을 때는 `q.OnChange`를 씁니다. `q.Out`과 같은 자리에 놓고, 프로퍼티가 바뀔 때 부를 함수를 넘깁니다. 함수는 새 값을 받습니다.

어디에 넣느냐에 따라 두 가지로 나뉩니다.

**올려보내기만 할 때.** 받은 값을 입력창과 상관없는 다른 소스에 넣습니다.

```luau skip
    q.OnChange "TextBox" "Text" (function(text)
        shout:Set(string.upper(text))
    end),
```

`shout`은 입력창에 꽂혀 있지 않아서 값이 위로만 흐릅니다. 평소처럼 `:Set`으로 넣으면 됩니다.

**내려보내면서 올려보낼 때.** 받은 값을 바꿔서, 그 입력창에 꽂힌 소스에 다시 넣습니다. 입력창에 친 글자를 숫자로 받아 두는 경우가 흔합니다.

```luau skip
const age = q.Source(20)
…
    Text = age:Compute(function(a)
        return tostring(a:Get())
    end),
    q.OnChange "TextBox" "Text" (function(text)
        const n = tonumber(text)
        if n then
            age:SetIfChanged(n)
        else
            age:Set(age:Get())
        end
    end),
```

`age`는 입력창으로 내려가고, 입력창이 바뀌면 다시 `age`로 올라옵니다. 이렇게 고리가 될 때는 내려간 값이 그대로 올라오는 일이 잦습니다. 입력창이 처음 `"20"`을 받을 때도 이 함수가 불립니다. 그래서 `q.Out`처럼 `:SetIfChanged`로 넣어, 같은 값이면 아무 일도 일어나지 않게 합니다.

숫자가 아닌 글자를 치면 넣을 값이 없습니다. 그냥 넘기면 입력창에는 친 글자가 남고 `age`와 어긋납니다. 그래서 `age:Set(age:Get())`으로 같은 값을 다시 넣습니다. `:Set`은 같은 값에도 알리므로 입력창이 `age`의 값으로 되돌아갑니다. 최대 길이로 자르기처럼 입력을 고쳐 되돌리는 경우도 같은 이유로 `:Set`을 씁니다.

---

## 이해 점검

```quiz
# 내려보내기만 할 때

`Text = name`만 있고 `q.Out`은 없는 입력창에 `Alex`를 타이핑하면 `name:Get()`은 무엇을 돌려주나요?

- [x] 여전히 `"quad"`입니다
- [ ] `"Alex"`입니다
- [ ] 에러가 납니다

`Text = name`은 `name`의 값을 입력창으로 내려보내기만 합니다. 엔진이 바꾼 값을 받아 오려면 `q.Out`을 놓아야 합니다.
```

```quiz
# q.Out에 넘기는 것

`q.Out "TextBox" "Text" (…)`의 괄호 안에 넣을 수 있는 것은 무엇인가요?

- [x] `q.Source`로 만든 `Source<T>`
- [ ] `:Compute`가 돌려준 값
- [ ] 새 값을 받을 함수

`q.Out`은 받은 값을 `:Set`으로 써 넣으므로 `Source`만 받습니다. 함수를 넘기고 싶으면 `q.OnChange`를 씁니다.
```

---

## 더 알고 싶다면

- `q.Out`이 같은 값을 건너뛰는 이유, `:Compute` 결과를 넘겼을 때의 에러, 애니메이션되는 프로퍼티에 걸면 안 되는 이유, `q.OnEvent` — [레퍼런스: `q.OnChange` / `q.OnEvent` / `q.Out`](../reference/roblox/05-onchange.md)
- 입력창 여럿을 `q.Out`으로 받아 한곳에 모으기, 잘라서 되쓸 때 `:Set`을 쓰는 이유 — [02. 폼 유효성 검사와 제출 버튼 제어](../how-to/02-form-validation-pattern.md)
- `:Set`과 `:SetIfChanged` — [레퍼런스: `Source`](../reference/core/02-source.md)
