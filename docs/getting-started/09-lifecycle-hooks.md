---
title: "09. 생성만 보고 싶다면 — 생명주기 훅"
description: "만들어질 때·다 그려졌을 때·없어질 때 한 번씩 부르는 OnCreated/OnRendered/OnDestroyed를 숫자 키 자리에 달고, 그것이 PreRef/PostRef/Effect 그 자체임을 봅니다"
---
# [시작하기] 09. 생성만 보고 싶다면 — 생명주기 훅

> **대상 독자**: [08. 관측하기](./08-observer-effect.md)를 끝낸 개발자
> **목표**: 카드가 만들어질 때, 다 그려졌을 때, 없어질 때 한 번씩 로그를 찍기

이 세 순간은 07장의 `PreRef`·`PostRef`와 08장의 `Effect`로도 잡을 수 있습니다. 그런데 그러려면 상자를 만들고, `:Callback`을 걸고, `nil`을 거르는 줄이 매번 붙습니다. 이 장에서는 같은 일을 한 줄로 적는 훅 셋을 씁니다.

08장 코드에 이어서 `card`를 고칩니다.

---

## 1. 만들어질 때 — `q.OnCreated`

```luau skip
    q.OnCreated<<Frame>>(function(inst)
        print("만들어짐:", inst.ClassName)
    end),
```

`card`의 숫자 키 자리에 이 줄을 놓으면, 카드가 만들어지자마자 그 인스턴스를 받아 함수를 한 번 부릅니다. 프로퍼티와 자식이 처리되기 전입니다. `<<Frame>>`은 07장의 `Ref`처럼 받을 인스턴스의 타입입니다.

이 줄은 07장에서 배운 것으로 쓰면 이렇습니다.

```luau skip
const created = q.PreRef<<Frame?>>(nil)
created:Callback(function(inst)
    if inst then
        print("만들어짐:", inst.ClassName)
    end
end)
```

`q.OnCreated`가 돌려주는 것이 바로 이런 `PreRef`입니다. 등록할 때 `nil`로 한 번 불리는 것은 안에서 걸러 주므로, 함수가 받는 `inst`는 늘 인스턴스입니다.

---

## 2. 다 그려졌을 때 — `q.OnRendered`

```luau skip
    q.OnRendered<<Frame>>(function(inst)
        print("다 그려짐: 자식", #inst:GetChildren(), "개")
    end),
```

카드의 자식과 프로퍼티가 전부 처리된 뒤에 불립니다. 돌려주는 것은 07장의 `PostRef`입니다.

그래서 `PostRef`와 같은 주의가 붙습니다. 이때 카드가 부모에 붙어 있는지는 정해져 있지 않으니, `AbsoluteSize`처럼 화면에 올라가야 정해지는 값은 여기서 읽지 않습니다.

---

## 3. 없어질 때 — `q.OnDestroyed`

```luau skip
    q.OnDestroyed(function()
        print("없어짐")
    end),
```

카드가 파괴될 때 한 번 불립니다. 만들 때는 불리지 않습니다. 함수가 인스턴스를 받지 않으므로 타입 인자도 없습니다.

돌려주는 것은 08장의 `Effect`이고, 함수는 그 뒤처리 자리에서 돕니다. 그래서 08장과 같이 숫자 키 자리에 놓아야 카드에 묶여 불립니다.

모아 보면 이렇습니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const card = Frame {
    -- …프로퍼티 생략…
    UICorner = 12,

    -- …05~08장에서 붙인 숫자 키 그대로…
    q.OnCreated<<Frame>>(function(inst)
        print("만들어짐:", inst.ClassName)
    end),
    q.OnRendered<<Frame>>(function(inst)
        print("다 그려짐: 자식", #inst:GetChildren(), "개")
    end),
    q.OnDestroyed(function()
        print("없어짐")
    end),

    TextLabel {
        -- …생략…
        Text = "카운트: 0",
    },
    TextButton {
        -- …생략…
        Text = "+ 1",
    },
}
card.Parent = screen

card:Destroy()
```

**실행하면** 이렇게 찍힙니다. 08장에서 단 `Observer`와 `Effect`의 줄도 사이사이 함께 찍힙니다.

```
만들어짐: Frame
다 그려짐: 자식 3 개
없어짐
```

자식이 셋인 것은 라벨과 버튼에 더해 `UICorner = 12`가 만든 자식까지 세기 때문입니다. 확인이 끝나면 `card:Destroy()` 줄은 지웁니다.

---

## 이해 점검

```quiz
# 훅을 놓는 자리

`q.OnCreated(fn)`이 돌려준 값은 어디에 두어야 하나요?

- [ ] 문자 키에 `OnCreated = fn`으로 적습니다
- [x] 그 인스턴스의 숫자 키 자리에 놓습니다
- [ ] 어디에도 두지 않습니다. 부르기만 하면 등록됩니다

훅 셋이 돌려주는 것은 `PreRef`·`PostRef`·`Effect` 그 자체라서, 07·08장에서 그것들을 놓던 숫자 키 자리에 놓습니다.
```

```quiz
# OnRendered에서 믿을 수 있는 것

`q.OnRendered` 함수가 불릴 때 믿을 수 있는 것은 무엇인가요?

- [x] 그 인스턴스의 자식과 프로퍼티가 전부 처리되었다는 것
- [ ] 그 인스턴스가 부모에 붙어 화면에 올라갔다는 것
- [ ] `AbsoluteSize`가 화면에 보이는 크기로 정해졌다는 것

`OnRendered`는 `PostRef`라서 자기 아래가 다 만들어진 것만 보장합니다. 부모에 붙어 있는지는 정해져 있지 않습니다.
```

---

## 더 알고 싶다면

- 훅을 여러 개 놓았을 때 불리는 순서, 인스턴스가 살아 있는 채 자리를 떠날 때 `OnDestroyed`가 불리지 않는 경우, 타입 인자를 콜백 파라미터 주석으로 줄 수 없는 이유 — [레퍼런스: 생명주기 훅](../reference/sugar/04-lifecycle-hooks.md)
- 훅이 얹혀 있는 `PreRef`/`PostRef` — [레퍼런스: `Ref`](../reference/core/07-ref.md)
- 뒤처리가 도는 자리 전부 — [레퍼런스: `Observer` / `Effect`](../reference/core/05-observer-effect.md)
- 바깥 연결을 만들고 `OnDestroyed`로 끊기 — [04. RemoteEvent와 엔진 입력을 상태로 브릿징하기](../how-to/04-network-and-input-bridge.md)
