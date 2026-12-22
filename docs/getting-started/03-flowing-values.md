---
title: "03. 값이 흐르게 하기"
description: "값을 담는 Source를 프로퍼티에 꽂고, 중간에 :Compute로 값을 가공해 화면이 값을 따라오게 만듭니다"
---
# [시작하기] 03. 값이 흐르게 하기

> **대상 독자**: [02. 첫 화면](./02-first-screen.md)을 끝낸 개발자  
> **목표**: 값 하나를 바꿨을 때 화면이 저절로 따라오게 만들기

02장의 라벨은 `Text = "카운트: 0"`으로 한 번 적고 끝난 글씨입니다. 이 장에서는 값을 바꾸면 글씨도 따라 바뀌게 합니다.

---

## 1. 값을 담는 `Source`

한 줄씩 봅니다.

```luau skip
const label = q.Source("카운트: 0")
```

`q.Source`는 값을 하나 담아 두는 소스를 만듭니다.

```luau skip
        Text = label,
```

프로퍼티에 글자 대신 그 소스를 꽂습니다. 이제 라벨의 Text는 소스에 든 값을 따라갑니다.

```luau skip
label:Set("카운트: 1")
```

`:Set`으로 소스의 값을 바꾸면 라벨의 글씨도 바뀝니다.

모아 보면 이렇습니다.

```luau collapse={1-5,9-19}
-- 파일 머리
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

-- … screen 줄 아래에 이어집니다
const label = q.Source("카운트: 0")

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
        Text = label,
    },
}
card.Parent = screen

label:Set("카운트: 1")
```

**실행하면** 화면에 `카운트: 1`이 보입니다.

---

## 2. 값을 가공하는 `:Compute`

우리가 세려는 것은 숫자입니다. 소스에는 숫자를 담고, 화면에 보일 글자는 그 숫자로 만듭니다.

```luau skip
const count = q.Source(0)
const countText = count:Compute(function(c)
    return `카운트: {c:Get()}`
end)
```

`:Compute`는 `count`가 바뀔 때마다 함수를 다시 불러 새 값을 만듭니다.

함수가 받는 `c`는 숫자가 아니라 `count` 자신이라서, 값은 `c:Get()`으로 꺼냅니다.

```luau skip
const countColor = count:Compute(function(c)
    -- 꺼내 돌려주기만 하지 않고 if 같은 처리도 할 수 있다
    return if c:Get() >= 10
        then Color3.fromRGB(255, 190, 0)
        else Color3.fromRGB(255, 255, 255)
end)
```

글자색도 같은 방법으로 만듭니다.

모아 보면 이렇습니다.

```luau collapse={1-5,17-28,31-34}
-- 파일 머리
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

-- … screen 줄 아래에 이어집니다
const count = q.Source(0)

const countText = count:Compute(function(c)
    return `카운트: {c:Get()}`
end)

const countColor = count:Compute(function(c)
    return if c:Get() >= 10
        then Color3.fromRGB(255, 190, 0)
        else Color3.fromRGB(255, 255, 255)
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
        TextScaled = true,
        Text = countText,
        TextColor3 = countColor,
    },
}
card.Parent = screen

count:Set(7)
```

**실행하면** 화면에 흰 글씨로 `카운트: 7`이 보입니다. `count:Set(12)`로 바꿔 보면 노란 글씨가 됩니다. 값은 이렇게 흐릅니다.

```mermaid
flowchart LR
    A["<code>count</code><br/>숫자를 담는다"] --> B["<code>:Compute</code><br/>글자로 바꾼다"] --> C["<code>Text</code><br/>화면에 그린다"]
```

### 2-1. 다른 값도 같이 볼 때

`:Compute`가 다른 값도 같이 보게 하려면, 그 값을 함수 뒤에 적어 줍니다. 몇 개든 적을 수 있습니다.

```luau continue
-- … 위쪽 코드에 이어집니다
const suffix = q.Source("회")
const mark = q.Source("!")

const both = count:Compute(function(c, previous, s, m)
    return `{c:Get()}{s:Get()}{m:Get()}`
end, suffix, mark)

print(both:Get())  --> 7회!
suffix:Set("번")
print(both:Get())  --> 7번!
mark:Set("?")
print(both:Get())  --> 7번?
```

뒤에 적은 값은 적은 순서대로 함수의 셋째 자리부터 들어옵니다. 여기서는 `suffix`가 `s`로, `mark`가 `m`으로 들어옵니다.

둘째 자리 previous는 직전에 만든 값이고, 처음 돌 때는 nil입니다. 여기서는 쓰지 않지만, 뒤에 적은 값이 셋째 자리부터 들어오므로 자리를 채워 적습니다.

중요한 것은 뒤에 적는 일입니다. 함수 안에서 `suffix:Get()`을 부르기만 하고 뒤에 적지 않으면, suffix가 바뀌어도 both가 다시 계산되지 않습니다.

---

## 3. 값은 언제 흐를까

`:Compute` 함수 안에 print를 넣으면 값이 언제 흘러가는지 볼 수 있습니다.

```luau
-- 파일 머리
const TextLabel = q.Elem "TextLabel"

const count = q.Source(0)
const countText = count:Compute(function(c)
    print("계산", c:Get())
    return `카운트: {c:Get()}`
end)

const label = TextLabel { Text = countText }  --> 계산 0

count:Set(1)           --> 계산 1
count:Set(1)           --> 계산 1
count:Emit()           --> 계산 1
count:SetIfChanged(1)
count:SetIfChanged(2)  --> 계산 2
```

`:Set`은 같은 값을 넣어도 바뀌었다고 알립니다.

`:Emit`은 값은 그대로 두고 바뀌었다고 알리기만 합니다. `count:Set(count:Get())`과 같은 일입니다.

`:SetIfChanged`는 값이 달라졌을 때만 넣고 알립니다.

### 3-1. 담긴 테이블을 직접 고쳤을 때

소스에 테이블을 담아 두고 그 테이블을 직접 고치면, 소스는 바뀐 줄 모릅니다. 고친 뒤 `:Emit`으로 알립니다.

```luau
const items = q.Source({ "사과" })
const itemsText = items:Compute(function(s)
    print("계산", #s:Get())
    return table.concat(s:Get(), ", ")
end)
print(itemsText:Get())
--> 계산 1
--> 사과

table.insert(items:Get(), "배")
print(itemsText:Get())
--> 사과

items:Emit()
print(itemsText:Get())
--> 계산 2
--> 사과, 배
```

---

## 4. `Source<T>`와 `State<T>`

지금까지 만든 두 가지 값에는 이름이 있습니다. 이 문서는 앞으로 그 타입 이름으로 부릅니다. `T`는 담긴 값의 타입입니다.

- `q.Source(0)`이 돌려준 count는 **`Source<number>`** 입니다. `:Set`으로 값을 넣을 수 있습니다.
- `:Compute`가 돌려준 countText는 **`State<string>`** 입니다. 읽을 수만 있고 `:Set`이 없습니다.

`T`는 보통 처음 넣은 값에서 정해집니다. 직접 정하려면 `q.Source<<number | string>>(0)`처럼 `<<…>>` 안에 적습니다.

`Source<T>`도 `State<T>`의 한 종류라서, `State<T>`를 넣는 자리에는 소스도 그대로 넣을 수 있습니다. 1절에서 `Text = label`이 된 것도 그래서입니다.

---

## 이해 점검

```quiz
# 같은 값을 넣을 때

소스 items에 테이블을 담고, items로 만든 `State<T>`를 라벨의 Text에 꽂아 두었습니다. `table.insert(items:Get(), "배")`를 한 뒤 `items:SetIfChanged(items:Get())`를 부르면 어떻게 되나요?

- [ ] 다시 계산되어 라벨에 배가 보입니다
- [x] 아무 일도 일어나지 않습니다
- [ ] 같은 값을 넣었다는 에러가 납니다

넣은 것이 담겨 있던 바로 그 테이블이라서 `:SetIfChanged`는 같은 값으로 보고 건너뜁니다. 제자리에서 고친 테이블은 `:Emit()`으로 알립니다.
```

```quiz
# 다른 값을 같이 볼 때

`count:Compute(function(c) return c:Get() .. suffix:Get() end)`를 라벨의 Text에 꽂았습니다. 이제 `suffix:Set("번")`을 하면 라벨은 어떻게 되나요?

- [ ] 바로 번이 붙은 글자로 바뀝니다
- [x] count가 다음에 바뀔 때까지 그대로입니다
- [ ] 뒤에 적지 않은 값을 읽어서 에러가 납니다

`:Compute`는 원래 값과 함수 뒤에 적은 값만 지켜봅니다. suffix가 바뀔 때도 다시 계산되게 하려면 `end, suffix)`처럼 함수 뒤에 적습니다.
```

---

## 더 알고 싶다면

- `:Set`, 제자리 변경을 알리는 `:Emit` — [레퍼런스: `Source`](../reference/core/02-source.md)
- `:Get`이 실제로 계산하는 시점, `:Compute`의 인자 규칙, `:Depend` — [레퍼런스: `State`](../reference/core/03-state.md)
- `--!strict`에서 붙일 타입 주석 — [01. 컴포넌트 경계 규약과 스타일 합성](../how-to/01-component-conventions.md)
