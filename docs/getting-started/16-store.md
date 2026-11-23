---
title: "16. 설정값 여럿을 한 곳에 담기 — q.Store"
description: "이름 붙은 Source 여럿을 q.Store 하나로 묶어 15장의 Context에 싣고, 진입점에서 바꾼 값이 이미 뜬 카운터까지 퍼지게 합니다"
---
# [시작하기] 16. 설정값 여럿을 한 곳에 담기 — `q.Store`

> **대상 독자**: [15. 층을 건너 값 넘기기](./15-context.md)를 끝낸 개발자
> **목표**: 카운터가 한 번에 오르는 폭을 진입점에서 바꾸면, 이미 뜬 카운터까지 따라가게 만들기

15장의 `Context`는 카운터를 만들 때 한 번 읽혔습니다. 실행 중에 바뀌는 값을 내리려면 `Context`에 `Source<T>`를 담습니다. 이 장에서는 그런 `Source<T>` 여럿을 `q.Store`로 묶어, 카운터의 보폭을 진입점에서 바꿉니다.

15장 코드에 이어서 고칩니다.

---

## 1. 이름 붙은 묶음 — `q.Store`

```luau skip
const settings = q.Store({
    Step = q.Source(1),
})
```

`q.Store`는 `Source<T>` 여럿에 이름을 붙여 한 테이블로 묶습니다. 돌려준 `settings`는 `Store<T>`이고, `T`는 넣은 테이블의 모양입니다. 여기서는 `{ Step: Source<number> }`입니다.

값은 모두 `Source<T>`여야 합니다. `Step = 1`처럼 넣으면 그 자리에서 에러가 납니다.

```luau skip
settings.Step:Set(3)
```

`settings.Step`은 넣은 그 `Source<number>`입니다. 감싼 것이 아니라서 `:Get`, `:Set`, `:Compute`를 그대로 씁니다.

모아 보면 이렇습니다.

```luau
-- 새 예시: 별도 스크립트
const settings = q.Store({
    Step = q.Source(1),
})

print(settings.Step:Get())   --> 1

settings.Step:Set(3)
print(settings.Step:Get())   --> 3
```

**실행하면** `1`과 `3`이 찍힙니다.

---

## 2. `Context`에 실어 보내기

`src/client/UI/Settings.luau`를 만들고 아래를 넣습니다. `Theme`과 같은 모양의 `Provider<T>` 모듈입니다.

```luau
-- 새 파일: ReplicatedStorage/Client/UI/Settings
const q = require("./Quad")

return {
    Provider = q.Context.Provider("Settings"),
}
```

```luau skip
const ctx = q.Context()
    :Set(Theme.Provider, { Accent = Color3.fromRGB(0, 162, 255) })
    :Set(Settings.Provider, settings)
```

진입점에서 `Context`를 만드는 줄에 `:Set`을 하나 이어 붙입니다. `:Set`이 같은 `Context`를 돌려주므로 이어서 담을 수 있습니다.

`CounterBoard`는 이번에도 그대로입니다. 설정이 더 늘어도 `settings`에 이름만 더하면 되고, `Provider<T>`와 넘기는 길은 그대로입니다.

---

## 3. 말단에서 꺼내 쓰기

```luau skip
    const settings = props.Ctx:Get(Settings.Provider)
```

`Counter`에서 같은 `Context`를 `Settings`로 한 번 더 꺼냅니다. 파일 머리에는 `const Settings = require("./Settings")`를 더합니다.

```luau skip
            Text = settings.Step:Compute(function(s)
                return `+ {s:Get()}`
            end),
            Activated = function()
                count:Set(count:Get() + settings.Step:Get())
            end,
```

버튼의 `Text`와 `Activated`를 이렇게 고칩니다. 글자는 `Step`을 따라 바뀌고, 누를 때는 그 순간의 `Step`만큼 더합니다.

진입점에는 보폭을 바꾸는 버튼을 하나 답니다. 모아 보면 진입점은 이렇습니다.

```luau no-run
-- 파일 머리
const TextButton = q.Elem "TextButton"
const CounterBoard = require("@game/ReplicatedStorage/Client/UI/CounterBoard")
const Theme = require("@game/ReplicatedStorage/Client/UI/Theme")
const Settings = require("@game/ReplicatedStorage/Client/UI/Settings")

-- … screen 줄 아래에 이어집니다
const rows = q.Source({
    { Id = "a", Label = "왼쪽", Start = 0 },
    { Id = "b", Label = "오른쪽", Start = 10 },
})

const settings = q.Store({
    Step = q.Source(1),
})

const ctx = q.Context()
    :Set(Theme.Provider, { Accent = Color3.fromRGB(0, 162, 255) })
    :Set(Settings.Provider, settings)

const board = CounterBoard { Rows = rows, Ctx = ctx }
board.Parent = screen

const stepButton = TextButton {
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0.5, 72),
    Size = UDim2.fromOffset(120, 32),
    Text = settings.Step:Compute(function(s)
        return `보폭: {s:Get()}`
    end),
    Activated = function()
        settings.Step:Set(settings.Step:Get() % 5 + 1) -- 1, 2, 3, 4, 5, 다시 1
    end,
}
stepButton.Parent = screen
```

**실행하면** 카운터 아래에 `보폭: 1` 버튼이 뜹니다. 누를 때마다 2, 3, 4, 5, 다시 1로 바뀌고, 이미 뜬 카운터들의 버튼 글자도 `+ 2`, `+ 3`으로 따라 바뀝니다. 카운터를 누르면 그만큼 오릅니다.

15장의 `Accent`는 만들 때 한 번 읽는 색이라 이미 뜬 카운터에 닿지 않았습니다. 이번에는 `Context`에 담긴 것이 `Source<number>`라서, 이미 뜬 카운터도 바뀐 값을 받습니다.

`Store<T>`도 `Source<T>`처럼 따로 정리할 것이 없습니다. 아무도 붙잡지 않게 되면 다른 테이블처럼 사라집니다.

---

## 이해 점검

```quiz
# Store 안의 값

`q.Store({ Step = q.Source(1) })`로 만든 `settings`에서 `settings.Step`은 무엇인가요?

- [x] 넣은 그 `Source<number>`입니다
- [ ] 넣은 `Source<number>`를 감싼 새 `State<number>`라서 `:Set`이 없습니다
- [ ] 숫자 `1`입니다

`Store<T>`는 `Source<T>`에 이름을 붙여 묶기만 합니다. 그래서 `settings.Step:Set(3)`처럼 그대로 씁니다.
```

```quiz
# 실행 중에 바뀌는 값 내려보내기

`Context`로 내려보낸 값이 실행 중에 바뀌면, 이미 만든 컴포넌트까지 따라가게 하고 싶습니다. `Context`에 무엇을 담나요?

- [ ] 보통 값을 담고, 바꿀 때마다 같은 `Provider<T>`에 다시 `:Set`합니다
- [x] `Source<T>`(여럿이면 묶은 `Store<T>`)를 담고, 컴포넌트는 꺼낸 `Source<T>`를 프로퍼티나 `:Compute`에 잇습니다
- [ ] 보통 값을 담고, 컴포넌트에서 `:Get` 대신 `:Peek`으로 꺼냅니다

`:Get`과 `:Peek`은 담긴 것을 한 번 돌려줄 뿐이라, 보통 값은 읽어 간 뒤에 바꿔도 닿지 않습니다. 읽어 간 것이 `Source<T>`면 그 뒤에 바뀐 값도 따라옵니다.
```

---

## 더 알고 싶다면

- 이름이 실행 중에 정해지는 필드를 만드는 `:Of`, 필드 이름을 돌려주는 `:Names`, 필드로 쓸 수 없는 이름, 에러 문구 — [레퍼런스: `Store`](../reference/core/04-store.md)
- 값 여럿에 검증과 제출이 붙는 폼 — [02. 폼 유효성 검사와 제출 버튼 제어](../how-to/02-form-validation-pattern.md)
- 네트워크로 받은 데이터를 `Store<T>` 하나에 모으기 — [04. RemoteEvent와 엔진 입력을 상태로 브릿징하기](../how-to/04-network-and-input-bridge.md)
