---
title: "09. 생명주기 — 만들어질 때, 다 만들어졌을 때, 없어질 때"
description: "채워지는 때가 다른 Ref인 PreRef와 PostRef, 08장 Effect의 뒤처리로 인스턴스의 세 시점을 잡고, 같은 일을 한 줄로 적는 OnCreated/OnRendered/OnDestroyed를 봅니다"
---
# [시작하기] 09. 생명주기 — 만들어질 때, 다 만들어졌을 때, 없어질 때

> **대상 독자**: [08. 관측하기](./08-observer-effect.md)를 끝낸 개발자
> **목표**: 카드가 만들어질 때, 다 만들어졌을 때, 없어질 때 한 번씩 로그를 찍기

07장의 `Ref<T>`는 자기 숫자 키 자리가 처리될 때 채워졌습니다. 인스턴스 하나가 만들어지는 동안 그보다 먼저 채워지는 `Ref<T>`와, 다 끝난 뒤에 채워지는 `Ref<T>`도 있습니다. 여기에 08장 `Effect`의 뒤처리를 더하면 인스턴스가 만들어질 때, 다 만들어졌을 때, 없어질 때를 잡을 수 있습니다.

시점마다 그 도구를 먼저 보고, 같은 일을 한 줄로 적는 훅을 이어서 봅니다.

08장 코드에 이어서 `card`를 고칩니다.

---

## 1. 만들어질 때 — `q.PreRef`

```luau skip
const cardPre = q.PreRef<<Frame?>>(nil)
```

`q.PreRef`도 `Ref<T>`를 만들고, `q.Ref`와 같은 숫자 키 자리에 놓습니다. 다른 것은 채워지는 때입니다. 그 인스턴스에 아무 일도 일어나기 전, 자식도 프로퍼티도 처리되기 전에 채워집니다. 숫자 키 자리의 어디에 놓아도 그렇습니다.

`q.Ref`와 나란히 놓아 봅니다. 둘 다 카드의 라벨과 버튼 뒤에 놓습니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const cardRef = q.Ref<<Frame?>>(nil)
const cardPre = q.PreRef<<Frame?>>(nil)

cardRef:Callback(function(inst)
    if inst then
        print("Ref: 자식", #inst:GetChildren(), "개")
    end
end)
cardPre:Callback(function(inst)
    if inst then
        print("PreRef: 자식", #inst:GetChildren(), "개")
    end
end)

const card = Frame {
    -- …프로퍼티 생략…
    UICorner = 12,

    -- …05~08장에서 붙인 숫자 키 그대로…
    TextLabel {
        -- …생략…
        Text = "카운트: 0",
    },
    TextButton {
        -- …생략…
        Text = "+ 1",
    },
    cardRef,
    cardPre,
}
card.Parent = screen
```

**실행하면** 이렇게 찍힙니다.

```
PreRef: 자식 0 개
Ref: 자식 2 개
```

`cardPre`는 맨 뒤에 놓였어도 가장 먼저 채워져서, 아직 자식이 하나도 없습니다. `cardRef`는 자기 자리에 와서 채워지므로 앞에 놓인 라벨과 버튼을 봅니다. `UICorner = 12`가 만드는 자식은 둘 다 보지 못합니다. 문자 키는 숫자 키를 다 처리한 뒤에 처리되기 때문입니다.

그래서 `PreRef`는 아무것도 붙기 전의 인스턴스를 받아 처음 상태를 바꾸거나, 바깥 목록에 등록해 둘 때 씁니다.

### 1-1. 한 줄로 — `q.OnCreated`

```luau skip
    q.OnCreated<<Frame>>(function(inst)
        print("만들어짐:", inst.ClassName)
    end),

    -- 위 q.OnCreated는 아래와 같습니다
    q.PreRef<<Frame?>>(nil):Callback(function(inst)
        if inst then
            print("만들어짐:", inst.ClassName)
        end
    end),
```

`q.OnCreated`는 이 모양을 줄인 것일 뿐입니다. `:Callback`은 그 `Ref<T>`를 그대로 돌려주므로, `q.OnCreated`가 돌려주는 것도 이 `PreRef`이고 숫자 키 자리에 그대로 놓습니다. 등록할 때 `nil`로 한 번 불리는 것은 안에서 걸러 주므로 함수가 받는 `inst`는 늘 인스턴스이고, 그래서 타입 인자에도 `?`가 없습니다.

---

## 2. 다 만들어졌을 때 — `q.PostRef`

```luau skip
const cardPost = q.PostRef<<Frame?>>(nil)
```

`q.PostRef`는 그 인스턴스의 자식과 프로퍼티가 전부 처리된 뒤에 채워집니다. 이것도 숫자 키 자리의 어디에 놓아도 같습니다.

1절의 카드에 더해 봅니다. 이번에는 부모도 찍습니다.

```luau
-- 파일 머리
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const cardRef = q.Ref<<Frame?>>(nil)
const cardPre = q.PreRef<<Frame?>>(nil)
const cardPost = q.PostRef<<Frame?>>(nil)

-- …cardRef와 cardPre의 :Callback은 1절 그대로…
cardPost:Callback(function(inst)
    if inst then
        print("PostRef: 자식", #inst:GetChildren(), "개, 부모", inst.Parent)
    end
end)

const card = Frame {
    -- …프로퍼티 생략…
    UICorner = 12,

    -- …05~08장에서 붙인 숫자 키 그대로…
    TextLabel {
        -- …생략…
        Text = "카운트: 0",
    },
    TextButton {
        -- …생략…
        Text = "+ 1",
    },
    cardRef,
    cardPre,
    cardPost,
}
card.Parent = screen
```

**실행하면** 1절의 두 줄 뒤에 이 줄이 찍힙니다.

```
PostRef: 자식 3 개, 부모 nil
```

`cardPost`는 문자 키까지 끝난 뒤에 채워지므로 `UICorner`가 만든 자식까지 셋을 봅니다. 부모는 아직 `nil`입니다. `card.Parent = screen`은 `card`가 다 만들어진 뒤에야 돌기 때문입니다. 다른 방법으로 받은 인스턴스는 이때 이미 부모가 있을 수도 있어서, `PostRef`가 채워질 때 부모에 붙어 있는지는 정해져 있지 않습니다. `AbsoluteSize`처럼 화면에 올라가야 정해지는 값은 여기서 읽지 않습니다.

`PreRef`와 `PostRef`는 한 번 채워지면 끝이라, 다른 인스턴스에 다시 놓으면 에러가 납니다. 확인이 끝나면 이 셋과 `:Callback` 줄은 지웁니다. 아래에서 같은 일을 훅으로 다시 적습니다.

### 2-1. 한 줄로 — `q.OnRendered`

```luau skip
    q.OnRendered<<Frame>>(function(inst)
        print("다 만들어짐: 자식", #inst:GetChildren(), "개")
    end),

    -- 위 q.OnRendered는 아래와 같습니다
    q.PostRef<<Frame?>>(nil):Callback(function(inst)
        if inst then
            print("다 만들어짐: 자식", #inst:GetChildren(), "개")
        end
    end),
```

`q.OnCreated`와 같은 모양으로 `PostRef`를 줄인 것입니다. 그래서 `PostRef`와 같은 주의가 붙습니다. 함수가 불릴 때 카드가 부모에 붙어 있는지는 정해져 있지 않습니다.

---

## 3. 없어질 때 — `q.Effect`의 뒤처리

```luau skip
    q.Effect(function()
        return function()
            print("없어짐")
        end
    end),
```

08장의 `q.Effect`인데, `fn` 뒤에 아무 값도 적지 않았습니다. 그러면 `fn`은 만들 때 한 번 돌고 다시 돌지 않으므로, 뒤처리는 매달린 인스턴스가 파괴될 때 한 번만 돕니다. 08장과 같이 숫자 키 자리에 놓아야 카드에 매달립니다.

### 3-1. 한 줄로 — `q.OnDestroyed`

```luau skip
    q.OnDestroyed(function()
        print("없어짐")
    end),

    -- 위 q.OnDestroyed는 아래와 같습니다
    q.Effect(function()
        return function(dying)
            if dying then
                print("없어짐")
            end
        end
    end),
```

`q.OnDestroyed`도 `Effect`를 줄인 것일 뿐입니다. 뒤처리가 받는 `dying`은 매달린 인스턴스가 파괴되어 돌 때만 `true`이고, `fn`이 다시 돌기 직전 같은 다른 때에는 `false`입니다. `q.OnDestroyed`는 그중 파괴될 때만 함수를 부릅니다. 함수가 인스턴스를 받지 않으므로 타입 인자도 없습니다.

세 훅을 모아 보면 이렇습니다.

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
        print("다 만들어짐: 자식", #inst:GetChildren(), "개")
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
다 만들어짐: 자식 3 개
없어짐
```

확인이 끝나면 `card:Destroy()` 줄은 지웁니다.

---

## 이해 점검

```quiz
# PreRef가 채워지는 때

인스턴스의 숫자 키 자리 맨 뒤에 `q.PreRef`를 놓았습니다. 이 `Ref<T>`는 언제 채워지나요?

- [x] 그 인스턴스의 자식과 프로퍼티가 처리되기 전에, 가장 먼저 채워집니다
- [ ] 앞에 놓인 자식들이 붙은 뒤, 자기 자리에 왔을 때 채워집니다
- [ ] 자식과 프로퍼티가 전부 처리된 뒤에 채워집니다

`PreRef`는 놓인 자리와 상관없이 그 인스턴스에 아무 일도 일어나기 전에 채워집니다. 자기 자리에 왔을 때 채워지는 것은 `q.Ref`이고, 전부 처리된 뒤에 채워지는 것은 `q.PostRef`입니다.
```

```quiz
# OnRendered에서 믿을 수 있는 것

`q.OnRendered` 함수가 불릴 때 믿을 수 있는 것은 무엇인가요?

- [x] 그 인스턴스의 자식과 프로퍼티가 전부 처리되었다는 것
- [ ] 그 인스턴스가 부모에 붙어 화면에 올라갔다는 것
- [ ] `AbsoluteSize`가 화면에 보이는 크기로 정해졌다는 것

`q.OnRendered`는 `PostRef`를 줄인 것이라 자기 아래가 다 만들어진 것만 보장합니다. 부모에 붙어 있는지는 정해져 있지 않습니다.
```

---

## 더 알고 싶다면

- `Ref`/`PreRef`/`PostRef`가 채워지는 시점, 일회용인 `PreRef`/`PostRef`를 다시 놓을 때의 에러 — [레퍼런스: `Ref`](../reference/core/07-ref.md)
- 훅을 여러 개 놓았을 때 불리는 순서, 인스턴스가 살아 있는 채 자리를 떠날 때 `OnDestroyed`가 불리지 않는 경우, 타입 인자를 콜백 파라미터 주석으로 줄 수 없는 이유 — [레퍼런스: 생명주기 훅](../reference/sugar/04-lifecycle-hooks.md)
- 뒤처리가 도는 자리 전부와 `dying` — [레퍼런스: `Observer` / `Effect`](../reference/core/05-observer-effect.md)
- 바깥 연결을 만들고 `OnDestroyed`로 끊기 — [04. RemoteEvent와 엔진 입력을 상태로 브릿징하기](../how-to/04-network-and-input-bridge.md)
