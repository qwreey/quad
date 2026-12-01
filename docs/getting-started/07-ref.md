---
title: "07. 인스턴스를 손에 쥐기 — Ref"
description: "만들어진 인스턴스를 Ref에 받아 쓰고, 차 있다고 확신할 때는 :Unwrap()으로, 값이 담길 때는 :Callback과 :Wait로 받습니다"
---
# [시작하기] 07. 인스턴스를 손에 쥐기 — Ref

> **대상 독자**: [06. 다시 위로 올려보내기](./06-flowing-back.md)를 끝낸 개발자  
> **목표**: 카드 안의 버튼을 변수로 받아 직접 만져 보기

카드 안의 버튼은 카드의 자식으로 만들어져서, 그 버튼을 가리키는 변수가 없습니다. 크기를 재거나 버튼을 직접 만지려면 버튼 자신이 필요합니다. 이 장에서는 그 버튼을 `Ref<T>`에 받아 옵니다.

---

## 1. `Ref<T>` 놓기 — `q.Ref`

```luau skip
const buttonRef = q.Ref<<TextButton?>>(nil)
```

`q.Ref`는 값 하나를 담는 `Ref<T>`를 만듭니다. 담는 값은 무엇이든 될 수 있는데, 숫자 키 자리에 놓으면 quad가 그 자리에 만들어진 인스턴스를 넣어 줍니다.

`<<TextButton?>>`은 담길 타입이고, 처음에는 비어 있으니 `?`를 붙입니다.

```luau skip
    TextButton {
        buttonRef,
        …
    },
```

버튼의 숫자 키 자리에 놓습니다.

```luau skip
print(buttonRef.Value.ClassName)
```

담긴 인스턴스는 `.Value`로 꺼냅니다.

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
const buttonRef = q.Ref<<TextButton?>>(nil)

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
        buttonRef,
        Position = UDim2.new(0, 20, 1, -62),
        Size = UDim2.new(1, -40, 0, 42),
        Text = "+ 1",

        Activated = function()
            count:Set(count:Get() + 1)
        end,
    },
}
card.Parent = screen

print(buttonRef.Value.ClassName)  --> TextButton
```

**실행하면** 출력 창에 `TextButton`이 찍힙니다.

`buttonRef`는 그 숫자 키 자리가 처리될 때 채워집니다. 카드가 다 만들어진 뒤에는 이미 차 있고, 그 앞에서는 비어 있습니다.

`Ref<T>`는 인스턴스마다 새로 만듭니다. 살아 있는 인스턴스를 담은 채로 다른 자리에 또 놓으면 에러가 납니다.

---

## 2. 차 있다고 확신할 때 — `:Unwrap()`

버튼을 누르면 버튼이 반투명해지게 해 봅니다.

```luau skip
        BackgroundTransparency = 0,
        Activated = function()
            count:Set(count:Get() + 1)
            buttonRef:Unwrap().BackgroundTransparency = 0.5
        end,
```

클릭은 버튼이 다 만들어진 뒤에 일어나므로, 이 함수가 돌 때 `buttonRef`는 이미 차 있습니다. `:Unwrap()`은 담긴 값을 그대로 돌려주면서 "여기서는 반드시 차 있다"를 코드에 적습니다. 정말 비어 있으면 그 줄에서 에러가 납니다.

확신이 없는 자리에서는 `if buttonRef.Value then`으로 먼저 확인합니다.

**실행하면** 버튼을 누를 때 숫자가 오르면서 버튼이 반투명해집니다.

---

## 3. 바뀔 때 알기 — `:Callback`과 `:Wait`

`Ref<T>`를 만드는 코드와 채우는 코드가 떨어져 있으면, 값이 언제 바뀌는지 알아야 할 때가 있습니다.

```luau skip
buttonRef:Callback(function(inst)
    print("Callback:", if inst then inst.ClassName else "nil")
end)
```

`:Callback`은 등록하는 그 자리에서 지금 값으로 한 번 불리고, 그 뒤로 값이 바뀔 때마다 다시 불립니다.

```luau skip
task.spawn(function()
    buttonRef:Wait()
    print("Wait:", if buttonRef.Value then buttonRef.Value.ClassName else "nil")
end)
```

`:Wait()`은 다음에 값이 바뀔 때까지 그 줄에서 기다립니다. 멈출 수 있는 코루틴 안에서 불러야 해서 `task.spawn`으로 감쌌습니다.

둘 다 값이 `:Set`될 때 불립니다. quad가 인스턴스를 넣는 것도 `:Set`이고, `buttonRef:Set(…)`으로 직접 넣을 때도 똑같이 불립니다.

담긴 인스턴스가 파괴되어도 `Ref<T>`의 값은 nil로 바뀌지 않아서, 그때는 불리지 않습니다.

모아 보면 이렇습니다. 둘 다 카드를 만들기 전에 걸어 둡니다.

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
const buttonRef = q.Ref<<TextButton?>>(nil)

buttonRef:Callback(function(inst)
    print("Callback:", if inst then inst.ClassName else "nil")
end)

task.spawn(function()
    buttonRef:Wait()
    print("Wait:", if buttonRef.Value then buttonRef.Value.ClassName else "nil")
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
        buttonRef,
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

**실행하면** 이렇게 찍힙니다.

```
Callback: nil
Callback: TextButton
Wait: TextButton
```

카드가 만들어지며 버튼이 들어가자 둘이 함께 불립니다. 이 둘의 순서는 정해져 있지 않습니다.

### 3-1. 준비될 때 받기 — `:UnwrapWait()`

이미 차 있으면 바로 받고, 비어 있으면 찰 때까지 기다리려면 `:UnwrapWait()`을 씁니다. `:Wait()`은 이미 차 있어도 다음 변화를 기다리고, nil로 바뀔 때도 깨어나서 이 일에는 맞지 않습니다.

```luau skip
task.spawn(function()
    const button = buttonRef:UnwrapWait()

    -- 위 한 줄은 아래와 같습니다
    while not buttonRef.Value do
        buttonRef:Wait()
    end
    const button = buttonRef.Value
end)
```

돌려받는 값은 2절의 `:Unwrap()`처럼 nil이 벗겨진 값입니다.

---

## 이해 점검

```quiz
# Ref가 채워지는 때

숫자 키 자리에 놓은 `Ref<T>`에는 언제 인스턴스가 담기나요?

- [x] 그 자리가 처리될 때 담겨서, 생성자가 돌아온 뒤에는 이미 차 있습니다
- [ ] 인스턴스가 부모에 붙어 화면에 올라간 뒤에 담깁니다
- [ ] `.Value`를 처음 읽을 때 quad가 찾아서 담습니다

`Ref<T>`는 생성자가 그 숫자 키 자리를 처리할 때 채워집니다. `Parent`를 대입하기 전에도 이미 차 있고, 읽는 순간에 찾아 주지는 않습니다.
```

```quiz
# :Callback이 불리는 횟수

비어 있는 `Ref<T>`에 `:Callback(fn)`을 등록한 뒤, 그 `Ref<T>`를 숫자 키 자리에 놓아 인스턴스를 하나 만들면 `fn`은 몇 번 불리나요?

- [ ] 한 번 — 인스턴스가 담길 때만 불립니다
- [x] 두 번 — 등록할 때 지금 값(nil)으로 한 번, 인스턴스가 담길 때 한 번
- [ ] 0번 — 인스턴스를 만든 뒤에 등록해야 불립니다

`:Callback`은 등록하는 자리에서 지금 값으로 한 번 바로 불리고, 그 뒤 채워질 때마다 다시 불립니다. 그래서 함수 안에서 nil을 먼저 거릅니다.
```

---

## 더 알고 싶다면

- 채워지는 때가 다른 `PreRef`/`PostRef` — [09. 생명주기](./09-lifecycle-hooks.md)
- `Ref`가 채워지고 비워지는 때, `:Callback`/`:WeakCallback`/`:Wait`/`:Unwrap`, `Ref`를 다시 쓸 때와 `Destroy()` 뒤의 동작, 에러 문구 — [레퍼런스: `Ref`](../reference/core/07-ref.md)
- 바깥에서 `Ref`를 받는 컴포넌트 — [01. 컴포넌트 경계 규약과 스타일 합성](../how-to/01-component-conventions.md)
