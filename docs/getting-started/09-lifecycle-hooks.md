---
title: "09. 생명주기 — 만들어질 때, 다 만들어졌을 때, 없어질 때"
description: "채워지는 때가 다른 Ref인 PreRef와 PostRef, 08장 Effect의 뒤처리로 인스턴스의 세 시점을 잡고, 같은 일을 한 줄로 적는 OnCreated/OnRendered/OnDestroyed를 봅니다"
---
# [시작하기] 09. 생명주기 — 만들어질 때, 다 만들어졌을 때, 없어질 때

> **대상 독자**: [08. 관측하기](./08-observer-effect.md)를 끝낸 개발자  
> **목표**: 카드가 만들어질 때, 다 만들어졌을 때, 없어질 때 한 번씩 로그를 찍기

인스턴스 하나가 만들어지는 동안 `q.Ref`보다 먼저 채워지는 `Ref<T>`와, 다 끝난 뒤에 채워지는 `Ref<T>`가 있습니다. 여기에 08장 이펙트의 뒤처리를 더하면 인스턴스가 만들어질 때, 다 만들어졌을 때, 없어질 때를 잡을 수 있습니다.

---

## 1. 만들어질 때 — `q.PreRef`

```luau skip
const cardPre = q.PreRef<<Frame?>>(nil)
```

`q.PreRef`도 `Ref<T>`를 만들고, `q.Ref`와 같은 숫자 키 자리에 놓습니다. 다른 것은 채워지는 때입니다. 그 인스턴스에 아무 일도 일어나기 전, 자식도 프로퍼티도 처리되기 전에 채워집니다. 숫자 키 자리의 어디에 놓아도 그렇습니다.

`q.Ref`와 나란히 놓아 봅니다. 둘 다 카드의 라벨과 버튼 뒤에 놓습니다.

```luau collapse={1-10,24-49}
-- 파일 머리
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const count = q.Source(0)
const countText = count:Compute(function(c)
    return `카운트: {c:Get()}`
end)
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
        Position = UDim2.new(0, 20, 1, -62),
        Size = UDim2.new(1, -40, 0, 42),
        Text = "+ 1",

        Activated = function()
            count:Set(count:Get() + 1)
        end,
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

`q.OnCreated`는 이 모양을 줄인 것입니다. `:Callback`이 그 `Ref<T>`를 돌려주므로, 훅이 돌려주는 것도 PreRef이고 숫자 키 자리에 놓습니다.

등록할 때의 nil은 안에서 걸러 주므로 함수는 인스턴스만 받고, 타입 인자에도 `?`가 없습니다.

---

## 2. 다 만들어졌을 때 — `q.PostRef`

```luau skip
const cardPost = q.PostRef<<Frame?>>(nil)
```

`q.PostRef`는 그 인스턴스의 자식과 프로퍼티가 전부 처리된 뒤에 채워집니다. 이것도 숫자 키 자리의 어디에 놓아도 같습니다.

이번에는 부모도 찍습니다.

```luau collapse={1-10,20-43}
-- 파일 머리
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const count = q.Source(0)
const countText = count:Compute(function(c)
    return `카운트: {c:Get()}`
end)
const cardPost = q.PostRef<<Frame?>>(nil)

cardPost:Callback(function(inst)
    if inst then
        print("PostRef: 자식", #inst:GetChildren(), "개, 부모", inst.Parent)
    end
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
        Position = UDim2.new(0, 20, 1, -62),
        Size = UDim2.new(1, -40, 0, 42),
        Text = "+ 1",

        Activated = function()
            count:Set(count:Get() + 1)
        end,
    },

    cardPost,
}
card.Parent = screen
```

**실행하면** 이렇게 찍힙니다.

```
PostRef: 자식 3 개, 부모 nil
```

`cardPost`는 문자 키까지 끝난 뒤에 채워지므로 UICorner가 만든 자식까지 셋을 봅니다. 부모는 아직 nil입니다. `card.Parent = screen`은 카드가 다 만들어진 뒤에야 돌기 때문입니다.

다만 `PostRef`가 보장하는 것은 자기 아래가 다 만들어졌다는 것까지이고, 부모에 붙어 있는지는 정해져 있지 않습니다. AbsoluteSize처럼 화면에 올라가야 정해지는 값은 여기서 읽지 않습니다.

`PreRef`와 `PostRef`는 한 번 채워지면 끝이라, 다른 인스턴스에 다시 놓으면 에러가 납니다.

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

`q.OnCreated`와 같은 모양으로 `PostRef`를 줄인 것이라, 함수가 불릴 때 부모에 붙어 있는지는 여기서도 정해져 있지 않습니다.

---

## 3. 없어질 때 — `q.Effect`의 뒤처리

```luau collapse={1-12,18-43}
-- 파일 머리
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const count = q.Source(0)
const countText = count:Compute(function(c)
    return `카운트: {c:Get()}`
end)

const card = Frame {
    q.Effect(function()
        return function()
            print("없어짐")
        end
    end),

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

08장 2-2절처럼 뒤에 아무것도 적지 않은 이펙트라, 뒤처리는 이펙트를 놓은 인스턴스가 파괴될 때 한 번만 돕니다.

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

`q.OnDestroyed`도 이펙트를 줄인 것입니다. [08장 2절](./08-observer-effect.md#2-뒤처리가-필요할-때--qeffect)에서 본 뒤처리의 인자를 `dying`으로 받아, 인스턴스가 파괴될 때(true)만 함수를 부릅니다. 함수가 인스턴스를 받지 않으므로 타입 인자도 없습니다.

세 훅을 모아 보면 이렇습니다.

```luau collapse={1-11,22-45}
-- 파일 머리
const Frame = q.Elem "Frame"
const TextLabel = q.Elem "TextLabel"
const TextButton = q.Elem "TextButton"

-- … screen 줄 아래에 이어집니다
const count = q.Source(0)
const countText = count:Compute(function(c)
    return `카운트: {c:Get()}`
end)

const card = Frame {
    q.OnCreated<<Frame>>(function(inst)
        print("만들어짐:", inst.ClassName)
    end),
    q.OnRendered<<Frame>>(function(inst)
        print("다 만들어짐: 자식", #inst:GetChildren(), "개")
    end),
    q.OnDestroyed(function()
        print("없어짐")
    end),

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
        Position = UDim2.new(0, 20, 1, -62),
        Size = UDim2.new(1, -40, 0, 42),
        Text = "+ 1",

        Activated = function()
            count:Set(count:Get() + 1)
        end,
    },
}
card.Parent = screen

card:Destroy()
```

**실행하면** 이렇게 찍힙니다.

```
만들어짐: Frame
다 만들어짐: 자식 3 개
없어짐
```

---

## 이해 점검

```quiz
# 맨 앞에 놓은 Ref

`Frame { cardRef, TextLabel { … }, TextButton { … }, UICorner = 12 }`처럼 `q.Ref`를 숫자 키 맨 앞에 놓았습니다. cardRef가 채워질 때 그 Frame의 자식은 몇 개인가요?

- [x] 0개
- [ ] 2개
- [ ] 3개

`q.Ref`는 자기 자리에 왔을 때 채워지는데, 맨 앞이라 라벨과 버튼은 아직 붙기 전입니다. UICorner는 문자 키라 숫자 키를 다 처리한 뒤에 만들어집니다.
```

---

## 더 알고 싶다면

- `Ref`/`PreRef`/`PostRef`가 채워지는 시점, 일회용인 `PreRef`/`PostRef`를 다시 놓을 때의 에러 — [레퍼런스: `Ref`](../reference/core/07-ref.md)
- 훅을 여러 개 놓았을 때 불리는 순서, 인스턴스가 살아 있는 채 자리를 떠날 때 `OnDestroyed`가 불리지 않는 경우, 타입 인자를 콜백 파라미터 주석으로 줄 수 없는 이유 — [레퍼런스: 생명주기 훅](../reference/sugar/04-lifecycle-hooks.md)
- 뒤처리가 도는 자리 전부와 `dying` — [레퍼런스: `Observer` / `Effect`](../reference/core/05-observer-effect.md)
- 바깥 연결을 만들고 `OnDestroyed`로 끊기 — [04. RemoteEvent와 엔진 입력을 상태로 브릿징하기](../how-to/04-network-and-input-bridge.md)
