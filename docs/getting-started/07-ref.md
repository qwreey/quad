---
title: "07. 인스턴스를 손에 쥐기 — Ref"
description: "만들어진 인스턴스를 Ref 상자에 받아 쓰고, 상자가 채워질 때를 :Callback과 :Wait로 기다리고, 다 만들어진 뒤에 채워지는 PostRef까지 봅니다"
---
# [시작하기] 07. 인스턴스를 손에 쥐기 — `Ref`

> **대상 독자**: [06. 다시 위로 올려보내기](./06-flowing-back.md)를 끝낸 개발자
> **목표**: 카드 안의 버튼을 변수로 받아 직접 만져 보기

카드 안의 버튼은 `card`의 자식으로 만들어져서, 그 버튼을 가리키는 변수가 없습니다. 크기를 재거나 버튼을 직접 만지려면 버튼 자신이 필요합니다. 이 장에서는 그 버튼을 `Ref`라는 상자에 받아 옵니다.

04장의 `card`에 이어서 버튼을 고칩니다.

---

## 1. 상자 놓기 — `q.Ref`

```luau skip
const buttonRef = q.Ref<<TextButton?>>(nil)
```

`q.Ref`는 인스턴스를 담을 빈 상자를 만듭니다. `<<TextButton?>>`은 담길 타입입니다. 처음에는 비어 있으니 `?`를 붙입니다. 타입을 빼고 `q.Ref(nil)`로 쓰면 `nil`만 담는 상자가 되어 `--!strict`에서 막힙니다.

```luau skip
    TextButton {
        buttonRef,
        …
    },
```

상자를 버튼의 숫자 키 자리에 놓습니다. 버튼이 만들어지면 quad가 그 버튼을 상자에 넣습니다.

```luau skip
print(buttonRef.Value.ClassName)
```

담긴 인스턴스는 `.Value`로 꺼냅니다.

모아 보면 이렇습니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다(count와 countText는 04장 그대로)
const count = q.Source(0)
const buttonRef = q.Ref<<TextButton?>>(nil)

const card = Frame {
    -- …프로퍼티와 라벨은 생략…
    TextButton {
        buttonRef,
        -- …프로퍼티 생략…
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

상자는 그 숫자 키 자리가 처리될 때 채워집니다. `card`가 다 만들어진 뒤에는 이미 차 있고, 그 앞에서는 비어 있습니다.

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

클릭은 버튼이 다 만들어진 뒤에 일어나므로, 이 함수가 돌 때 상자는 늘 차 있습니다. `:Unwrap()`은 담긴 값을 그대로 돌려주면서 "여기서는 반드시 차 있다"를 코드에 적습니다. 정말 비어 있으면 그 줄에서 에러가 납니다.

확신이 없는 자리에서는 `if buttonRef.Value then`으로 먼저 확인합니다.

**실행하면** 버튼을 누를 때 숫자가 오르면서 버튼이 반투명해집니다.

같은 중괄호 안에서 버튼이 만들어지는 도중에 버튼을 읽어야 한다면 `q.PreRef`를 씁니다. `q.Ref`와 같은 자리에 놓는데, 그 인스턴스에 아무 일도 일어나기 전에 먼저 채워집니다.

---

## 3. 채워질 때 알기 — `:Callback`과 `:Wait`

상자를 만드는 코드와 채우는 코드가 떨어져 있으면, 상자가 언제 차는지 알아야 할 때가 있습니다.

```luau skip
buttonRef:Callback(function(inst)
    print("상자:", if inst then inst.ClassName else "nil")
end)
```

`:Callback`은 상자에 값이 담길 때 부를 함수를 등록합니다. 등록하는 그 자리에서 지금 값으로 한 번 바로 불리고, 그 뒤로 채워질 때마다 다시 불립니다.

모아 보면 이렇습니다. `:Callback`은 카드를 만들기 전에 등록합니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const buttonRef = q.Ref<<TextButton?>>(nil)

buttonRef:Callback(function(inst)
    print("상자:", if inst then inst.ClassName else "nil")
end)

const card = Frame {
    -- …생략…
    TextButton {
        buttonRef,
        -- …2절 그대로…
        Text = "+ 1",
    },
}
card.Parent = screen
```

**실행하면** `상자: nil`이 먼저 찍히고, 카드가 만들어지면서 `상자: TextButton`이 찍힙니다.

```luau continue
task.spawn(function()
    const inst = if buttonRef.Value then buttonRef.Value else buttonRef:Wait().Value
    print("버튼 준비됨:", inst.ClassName)
end)
```

기다렸다가 그 줄에서 이어 쓰고 싶다면 `:Wait()`을 씁니다. `:Wait()`은 상자가 이미 차 있어도 다음번 채워질 때까지 기다립니다. 그래서 먼저 `.Value`를 보고, 비어 있을 때만 기다립니다. `:Wait()`은 멈출 수 있는 코루틴 안에서 불러야 해서 `task.spawn`으로 감쌌습니다.

**실행하면** 상자가 이미 차 있으므로 곧바로 `버튼 준비됨: TextButton`이 찍힙니다.

`Ref`는 인스턴스마다 새로 만듭니다. 살아 있는 인스턴스를 담은 `Ref`를 다른 자리에 또 놓으면 에러가 납니다. 담긴 인스턴스를 `Destroy()`해도 상자는 저절로 비워지지 않고 그 인스턴스를 계속 가리킵니다.

---

## 4. 다 만들어진 뒤에 받기 — `q.PostRef`

```luau skip
const doneRef = q.PostRef<<Frame?>>(nil)
```

`q.PostRef`는 그 인스턴스의 자식과 프로퍼티가 전부 처리된 뒤에 채워집니다. 자기 아래가 다 만들어진 모습을 볼 때 씁니다.

따로 돌려 보는 예입니다.

```luau
-- 새 예시: 별도 스크립트
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"

const doneRef = q.PostRef<<Frame?>>(nil)

doneRef:Callback(function(inst)
    if inst then
        print("자식 수:", #inst:GetChildren())
    end
end)

const box = Frame {
    doneRef,
    TextLabel { Text = "A" },
    TextLabel { Text = "B" },
}
```

**실행하면** `자식 수: 2`가 찍힙니다. 등록할 때 한 번 불리는 `nil`은 `if inst then`이 걸러 냅니다.

채워지는 순간 그 인스턴스가 부모에 붙어 있는지는 정해져 있지 않습니다. `AbsoluteSize`처럼 화면에 올라가야 정해지는 값은 여기서 읽지 않습니다.

`PreRef`와 `PostRef`는 한 번 채워지면 끝이라, 다른 인스턴스에 다시 놓으면 에러가 납니다.

---

## 이해 점검

```quiz
# :Callback이 불리는 횟수

3절처럼 카드를 만들기 전에 `buttonRef:Callback(fn)`을 등록하면, 카드가 만들어질 때까지 `fn`은 몇 번 불리나요?

- [ ] 한 번 — 버튼이 담길 때만 불립니다
- [x] 두 번 — 등록할 때 `nil`로 한 번, 버튼이 담길 때 한 번
- [ ] 0번 — 카드를 만든 뒤에 등록해야 불립니다

`:Callback`은 등록하는 자리에서 지금 값으로 한 번 바로 불리고, 그 뒤 채워질 때마다 다시 불립니다.
```

```quiz
# 이미 차 있는 상자의 :Wait

상자가 이미 차 있을 때 `buttonRef:Wait()`을 부르면 어떻게 되나요?

- [ ] 담긴 값을 곧바로 돌려줍니다
- [x] 다음번 채워질 때까지 기다립니다
- [ ] 에러가 납니다

`:Wait()`은 언제나 다음번 채워짐을 기다립니다. 그래서 먼저 `.Value`를 보고 비어 있을 때만 기다립니다.
```

---

## 더 알고 싶다면

- `Ref`/`PreRef`/`PostRef`가 채워지는 시점, `:Callback`/`:WeakCallback`/`:Wait`/`:Unwrap`, `Ref`를 다시 쓸 때와 `Destroy()` 뒤의 동작, 에러 문구 — [레퍼런스: `Ref`](../reference/core/07-ref.md)
- 바깥에서 `Ref`를 받는 컴포넌트 — [01. 컴포넌트 경계 규약과 스타일 합성](../how-to/01-component-conventions.md)
