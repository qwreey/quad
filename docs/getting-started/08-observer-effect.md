---
title: "08. 관측하기 — Observer와 Effect"
description: "값이 바뀔 때 화면 밖에서 무언가 하는 Observer와 Effect를 숫자 키 자리에 달고, 화면 안쪽은 값으로 적는다는 경계를 잡습니다"
---
# [시작하기] 08. 관측하기 — `Observer`와 `Effect`

> **대상 독자**: [07. 인스턴스를 손에 쥐기](./07-ref.md)를 끝낸 개발자
> **목표**: 값이 바뀔 때 로그를 찍고, 뒤처리가 필요한 일까지 붙여 보기

지금까지 값이 닿는 곳은 프로퍼티뿐이었습니다. 그런데 값이 바뀔 때 로그를 찍거나, 소리를 내거나, 서버로 보내야 할 때가 있습니다. 이렇게 화면 밖으로 나가는 일에는 `Observer`와 `Effect`를 씁니다.

07장 코드에 이어서 `card`를 고칩니다.

---

## 1. 값이 바뀔 때마다 — `:Observer`

```luau skip
        count:Observer(function(target)
            print("카운트:", target:Get())
        end),
```

`count:Observer(fn)`은 `count`가 바뀔 때마다 `fn`을 부릅니다. `fn`이 받는 `target`은 `count` 자신이라서, `:Compute`처럼 `target:Get()`으로 값을 읽습니다.

이 줄을 라벨의 숫자 키 자리에 놓습니다. 그러면 그 라벨이 살아 있는 동안 관측하고, 라벨이 `Destroy()`되면 멈춥니다.

모아 보면 이렇습니다.

```luau
-- 파일 머리
const TextLabel = q.Elem "TextLabel"
const Frame = q.Elem "Frame"

-- … screen 줄 아래에 이어집니다(countText와 버튼은 07장 그대로)
const count = q.Source(0)

const card = Frame {
    -- …생략…
    TextLabel {
        -- …생략…
        count:Observer(function(target)
            print("카운트:", target:Get())
        end),
    },
}
card.Parent = screen
```

**실행하면** 만들어지자마자 `카운트: 0`이 찍히고, 버튼을 누를 때마다 `카운트: 1`, `카운트: 2`가 한 줄씩 더 찍힙니다.

숫자 키 자리에 놓지 않으면 만들 때 한 번만 불리고 그 뒤로는 조용합니다. 인스턴스와 상관없이 계속 받고 싶다면 `:Subscribe()`를 부릅니다.

---

## 2. 뒤처리가 필요할 때 — `q.Effect`

```luau skip
    q.Effect(function()
        const n = count:Get()
        print("이펙트:", n)

        return function()
            print("정리:", n)
        end
    end, count),
```

`q.Effect(fn, …)`는 `fn` 뒤에 적은 값이 바뀔 때마다 `fn`을 다시 부릅니다. 뒤에는 값을 여럿 적을 수 있고, 그중 하나만 바뀌어도 다시 돕니다.

`fn`은 값을 인자로 받지 않습니다. 함수 안에서 `count:Get()`으로 직접 읽습니다.

`fn`이 함수를 돌려주면, 그 함수가 뒤처리(cleanup)입니다. 다음에 `fn`이 다시 돌기 직전과, 매달린 인스턴스가 파괴될 때 한 번씩 불립니다.

모아 보면 이렇습니다. `Observer`처럼 숫자 키 자리에 놓아야 계속 돕니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"

-- … screen 줄 아래에 이어집니다(라벨과 버튼은 07장 그대로)
const count = q.Source(0)

const card = Frame {
    -- …생략…
    q.Effect(function()
        const n = count:Get()
        print("이펙트:", n)

        return function()
            print("정리:", n)
        end
    end, count),
}
card.Parent = screen

count:Set(1)
card:Destroy()
```

**실행하면** 이렇게 찍힙니다.

```
이펙트: 0
정리: 0
이펙트: 1
정리: 1
```

값이 1로 바뀌자 0일 때의 뒤처리가 먼저 돌고 새로 실행됩니다. 카드를 파괴하면 마지막 뒤처리가 돌고, 그 뒤로는 `count`가 바뀌어도 조용합니다. 확인이 끝나면 `count:Set(1)`과 `card:Destroy()` 줄은 지웁니다.

---

## 3. 화면 안쪽은 값으로

"카운트가 10 이상이면 버튼을 노랗게"처럼 화면 안쪽을 바꾸는 일은 `Effect`가 아니라 03장처럼 `:Compute`로 합니다. 버튼의 `BackgroundColor3`에 `:Compute` 결과를 꽂습니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const count = q.Source(0)

const card = Frame {
    -- …생략…
    TextButton {
        -- …buttonRef와 Activated는 07장 그대로…
        BackgroundColor3 = count:Compute(function(c)
            return if c:Get() >= 10
                then Color3.fromRGB(255, 190, 0)
                else Color3.fromRGB(0, 162, 255)
        end),
    },
}
card.Parent = screen
```

**실행하면** 버튼이 파란색으로 시작해서, 카운트가 10이 되면 노란색으로 바뀝니다.

같은 일을 `Effect` 안에서 `inst.BackgroundColor3 = …`로 쓰면, 조건이 풀렸을 때 원래 색으로 되돌리는 일까지 직접 써야 합니다. 그 프로퍼티에 이미 값이 꽂혀 있으면 둘이 서로 덮어쓰기도 합니다. 계속 바뀌는 값은 프로퍼티에 꽂고, `Observer`와 `Effect`는 화면 밖의 일에 씁니다. 07장에서 클릭할 때 투명도를 바꾼 것처럼 한 번 일으키는 동작은 손으로 써도 됩니다.

---

## 4. `Ref`도 같이 보기

`Effect`의 뒤에는 07장의 `Ref`도 적을 수 있습니다. 상자가 채워질 때도 `fn`이 다시 돕니다.

카운트가 10 이상인 동안 게임패드 선택(`GuiService.SelectedObject`)을 이 버튼에 두어 봅니다. 선택을 걸었으면 조건이 풀릴 때 풀어 줘야 하므로 뒤처리가 필요한 일입니다.

```luau skip
    q.Effect(function()
        const inst = buttonRef.Value
        if inst and isBig:Get() then
            GuiService.SelectedObject = inst
            return function()
                …
            end
        end
        return nil
    end, isBig, buttonRef),
```

`isBig`(카운트가 10 이상인가)과 `buttonRef`를 둘 다 뒤에 적었습니다. 둘 중 하나가 바뀌면 다시 돕니다. `count` 대신 `isBig`을 적은 것은, 이 일이 신경 쓰는 것이 숫자가 아니라 "10을 넘었는가"이기 때문입니다.

모아 보면 이렇습니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const GuiService = game:GetService("GuiService")

const count = q.Source(0)
const buttonRef = q.Ref<<TextButton?>>(nil)
const isBig = count:Compute(function(c)
    return c:Get() >= 10
end)

const card = Frame {
    -- …생략…
    TextButton {
        buttonRef,
        -- …3절의 BackgroundColor3와 07장의 Activated는 그대로…
        Text = "+ 1",
    },

    q.Effect(function()
        const inst = buttonRef.Value
        if inst and isBig:Get() then
            GuiService.SelectedObject = inst

            return function()
                if GuiService.SelectedObject == inst then
                    GuiService.SelectedObject = nil
                end
            end
        end
        return nil
    end, isBig, buttonRef),
}
card.Parent = screen
```

**실행하면** 카운트가 10이 되는 순간 게임패드 선택이 이 버튼으로 옮겨 오고, 10 아래로 내려가면 뒤처리가 돌아 선택이 풀립니다. 카드를 파괴해도 뒤처리가 돌아, 사라진 버튼이 선택된 채로 남지 않습니다. 마우스로만 확인한다면 선택 표시가 잘 보이지 않을 수 있으니, 선택을 거는 줄과 뒤처리 안에 `print`를 넣어 보세요.

이 버튼은 `PlayerGui` 아래에 있어야 합니다. 밖에 있으면 엔진이 `SelectedObject` 대입을 거부해 `fn`이 에러를 내고, 그 `Effect`는 멈춥니다.

---

## 이해 점검

```quiz
# 숫자 키 자리에 놓지 않은 Observer

`count:Observer(fn)`을 변수에만 담고 숫자 키 자리에도 놓지 않고 `:Subscribe()`도 부르지 않으면 어떻게 되나요?

- [ ] `fn`이 한 번도 불리지 않습니다
- [x] 만들 때 한 번 불리고, 그 뒤로는 조용합니다
- [ ] 값이 바뀔 때마다 계속 불립니다

`Observer`는 만들 때 한 번 불립니다. 그 뒤의 변경까지 받으려면 숫자 키 자리에 놓거나 `:Subscribe()`를 부릅니다.
```

```quiz
# 화면 안쪽을 바꾸는 길

"카운트가 10 이상이면 버튼을 노랗게"는 어떻게 쓰나요?

- [ ] `Effect` 안에서 버튼의 `BackgroundColor3`에 직접 대입합니다
- [x] `BackgroundColor3`에 `:Compute` 결과를 꽂습니다
- [ ] `Observer`에서 조건을 보고 색을 바꾸고, 조건이 풀리면 되돌립니다

화면에 보이는 것은 프로퍼티에 값을 꽂아 적습니다. `Observer`와 `Effect`는 화면 밖의 일에 씁니다.
```

---

## 더 알고 싶다면

- `:Subscribe`/`:WeakSubscribe` 같은 구독 방법, 숫자 키 자리에 놓기 전에 바뀐 값이 어떻게 되는지, 뒤처리가 도는 자리 전부 — [레퍼런스: `Observer` / `Effect`](../reference/core/05-observer-effect.md)
- 만들어질 때, 다 그려졌을 때, 없어질 때 한 번씩 부르는 훅 — [09장](./09-lifecycle-hooks.md)
- `Effect`의 뒤처리로 엔진 연결을 끊기 — [04. RemoteEvent와 엔진 입력을 상태로 브릿징하기](../how-to/04-network-and-input-bridge.md)
