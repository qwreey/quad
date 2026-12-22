---
title: "Context"
description: "명시적 타입드 값 가방 Context와 그 키 Provider의 생성자·메소드·에러 계약"
---
값 여럿을 하나에 담아 손으로 넘기는 `Context`와, 그 안에 값을 담고 꺼낼 때 쓰는 `Provider<T>`입니다. 중간 층의 컴포넌트가 안에 무엇이 들었는지 모른 채 `Context` 하나만 건네게 할 때 씁니다.

트리를 거슬러 올라가 값을 찾아 주지 않습니다. 컴포넌트는 props로 `Context`를 받아 자기가 쓸 `Provider<T>`로 꺼냅니다.

| 하려는 것 | 항목 |
|---|---|
| 빈 `Context` 만들기 | [`q.Context()`](#qcontext) |
| 담고 꺼낼 때 쓸 `Provider<T>` 만들기 | [`q.Context.Provider(name?)`](#qcontextprovidername) |
| 담기 | [`ctx:Set(provider, value)`](#ctxsetprovider-value) |
| 꺼내기, 없으면 에러 | [`ctx:Get(provider)`](#ctxgetprovider) |
| 꺼내기, 없으면 nil | [`ctx:Peek(provider)`](#ctxpeekprovider) |

쓰는 법은 [시작하기 16장](/getting-started/16-context/)에 있습니다.

quad-base에 있어 백엔드 없이도 씁니다.

이 쪽의 항목: [`q.Context()`](#qcontext) · [`q.Context.Provider(name?)`](#qcontextprovidername) · [`ctx:Set(provider, value)`](#ctxsetprovider-value) · [`ctx:Get(provider)`](#ctxgetprovider) · [`ctx:Peek(provider)`](#ctxpeekprovider) · [`provider.Name`](#providername) · [술어](#술어)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## `q.Context()`

빈 `Context`를 만듭니다.

```luau
Context: ContextConstructor

export type ContextConstructor =
	setmetatable<{ Provider: <T>(name: string?) -> Provider<T> }, { __call: (self: any) -> Context }>
```

인자는 받지 않습니다. 빈 `Context`를 돌려주고, [`:Set`](#ctxsetprovider-value)으로 채웁니다.

`q.Context`는 부를 수도 있고 필드도 있습니다. `q.Context()`는 `Context`를 만들고, `q.Context.Provider`는 `Provider<T>`를 만듭니다.

**동작**

- 담은 `Provider<T>`와 값을 놓지 않고 붙잡아 둡니다.
- 담긴 것을 하나씩 훑는 메서드는 없습니다.
- `tostring(ctx)`는 담긴 개수를 `Context(2)`처럼 보여 줍니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0255`](/reference/errors/01-core-reactive/#quad0255) | 인자를 넘길 때. 처음 값을 테이블로 넘기는 `q.Context({ [P] = v })`도 여기 듭니다. |

**예시**

```luau
const ThemeProvider = q.Context.Provider<<string>>("Theme")
const ctx = q.Context():Set(ThemeProvider, "dark")
print(tostring(ctx)) --> Context(1)
```

---

## `q.Context.Provider(name?)`

`Context`에 값을 담고 꺼낼 때 쓰는 `Provider<T>`를 만듭니다. `T`는 담고 꺼낼 값의 타입입니다.

```luau
Provider: <T>(name: string?) -> Provider<T>
```

| 인자 | 설명 |
|---|---|
| `name` | 에러 메시지와 `tostring`에 찍힐 이름. 생략할 수 있습니다. |

새 `Provider<T>`를 돌려줍니다.

**동작**

- 만들 때마다 다른 `Provider<T>`입니다. 같은 `name`으로 두 번 만들어도 서로 다릅니다.
- 그래서 담는 쪽과 꺼내는 쪽이 같은 `Provider<T>`를 쓰도록, 둘 다 require하는 모듈에 둡니다.
- 다른 quad-base 사본에서 만든 `Provider<T>`는 알아보지 못합니다([사본 경계](/reference/core/11-predicates/#사본-경계)).

**`--!strict`에서**

- `T`는 만드는 자리에서 한 번 적습니다. 그 뒤로는 `:Get`이 알아서 `T`를 돌려줍니다.
- 적는 법은 둘입니다. `q.Context.Provider("Theme") :: q.Provider<Theme>`처럼 캐스트하거나, `q.Context.Provider<<Theme>>("Theme")`처럼 타입 인자로 적습니다.
- `Provider<Frame>`은 `Provider<Instance>` 자리에 들어가지 않습니다. 타입이 정확히 같아야 합니다.
- `Provider<number>`로 문자열을 `:Set`하면 타입 에러입니다.
- 타입에만 있는 필드 `__quadProviderAccepts`, `__quadProviderValue`는 읽지 않습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0035`](/reference/errors/01-core-reactive/#quad0035) | `name`이 문자열도 nil도 아닐 때 |

**예시**

```luau
type Theme = { ButtonBg: Color3 }

const ThemeProvider = q.Context.Provider("Theme") :: q.Provider<Theme>
const UserProvider = q.Context.Provider<<{ Name: string }>>("User")

const a = q.Context.Provider("Theme")
print(a == ThemeProvider) --> false
```

---

## `ctx:Set(provider, value)`

그 `Provider<T>`로 값을 담습니다.

```luau
Set: <T>(self: Context, provider: Provider<T>, value: T) -> Context
```

| 인자 | 설명 |
|---|---|
| `provider` | 담을 때 쓸 `Provider<T>` |
| `value` | 담을 값. nil이 아니어야 합니다. |

자기 자신을 돌려주니 `:Set`을 이어 부를 수 있습니다.

**동작**

- 부른 그 `Context`를 바꿉니다. 복사본을 만들지 않습니다.
- 이미 담긴 `Provider<T>`면 새 값으로 덮어씁니다.
- `false`도 값으로 담깁니다.
- `q.None`도 값으로 담기고, `:Get`이 `q.None`을 돌려줍니다. 값이 없음을 나타내려면 `:Set`을 부르지 않습니다.

**하면 안 되는 것**

- 아래 층에 몇 가지만 더해 넘기려고, 받은 `Context`를 고치지 않습니다. 고치면 받은 쪽 모두가 바뀐 값을 봅니다. `q.Context()`로 새로 만들어 필요한 것을 다시 `:Set`해 넘깁니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0037`](/reference/errors/01-core-reactive/#quad0037) | `value`가 nil일 때 |
| [`Quad0036`](/reference/errors/01-core-reactive/#quad0036) | `provider`가 `Provider<T>`가 아닐 때. `:Get`과 `:Peek`도 같은 코드를 냅니다. |

**예시**

```luau
const ShowHint = q.Context.Provider<<boolean>>("ShowHint")
const ctx = q.Context()
ctx:Set(ShowHint, true)
ctx:Set(ShowHint, false)
print(ctx:Get(ShowHint)) --> false
```

---

## `ctx:Get(provider)`

그 `Provider<T>`로 담긴 값을 꺼냅니다. 없으면 에러를 냅니다.

```luau
Get: <T>(self: Context, provider: Provider<T>) -> T
```

| 인자 | 설명 |
|---|---|
| `provider` | 꺼낼 때 쓸 `Provider<T>` |

담긴 값을 돌려줍니다. 타입은 `Provider<T>`의 `T`입니다.

**동작**

- 부른 그때의 값을 돌려줍니다. 나중에 `:Set`으로 바꿔도 이미 꺼내 간 곳은 모릅니다.
- 실행 중에 바뀌는 값은 `Source<T>`나 `Store`를 담아 넘깁니다.
- 없을 수도 있는 값은 [`:Peek`](#ctxpeekprovider)으로 꺼냅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0038`](/reference/errors/01-core-reactive/#quad0038) | 그 `Provider<T>`로 담긴 값이 없을 때. 에러는 `:Get`을 부른 줄을 가리킵니다. |
| [`Quad0036`](/reference/errors/01-core-reactive/#quad0036) | `provider`가 `Provider<T>`가 아닐 때 |

**예시**

```luau
type Theme = { ButtonBg: Color3 }
const ThemeProvider = q.Context.Provider<<Theme>>("Theme")

local function ThemedButton(props: { Ctx: q.Context }): TextButton
	const theme = props.Ctx:Get(ThemeProvider)
	return q.Elem "TextButton" { BackgroundColor3 = theme.ButtonBg }
end

-- 중간 층은 안에 무엇이 들었는지 모른 채 건넨다
local function Shell(props: { Ctx: q.Context }): Frame
	return q.Elem "Frame" {
		ThemedButton { Ctx = props.Ctx },
	}
end

const ctx = q.Context():Set(ThemeProvider, { ButtonBg = Color3.fromRGB(40, 40, 40) })
const shell = Shell { Ctx = ctx }
print(#shell:GetChildren()) --> 1
```

---

## `ctx:Peek(provider)`

그 `Provider<T>`로 담긴 값을 꺼냅니다. 없으면 nil을 돌려줍니다.

```luau
Peek: <T>(self: Context, provider: Provider<T>) -> T?
```

| 인자 | 설명 |
|---|---|
| `provider` | 꺼낼 때 쓸 `Provider<T>` |

담긴 값이나 nil을 돌려줍니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0036`](/reference/errors/01-core-reactive/#quad0036) | `provider`가 `Provider<T>`가 아닐 때 |

**예시**

```luau
const UserProvider = q.Context.Provider<<{ Name: string }>>("User")
const ctx = q.Context()
print(ctx:Peek(UserProvider)) --> nil
```

---

## `provider.Name`

만들 때 준 이름입니다. 주지 않았으면 nil입니다.

```luau
read Name: string?
```

**동작**

- 읽기만 합니다. `Provider<T>`는 바꿀 수 없습니다.
- 에러 메시지와 `tostring`이 이 이름을 씁니다.

| `name` | `tostring(provider)` |
|---|---|
| `"Theme"` | `Provider(Theme)` |
| 생략 | `Provider` |

**예시**

```luau
const named = q.Context.Provider<<number>>("Theme")
const unnamed = q.Context.Provider<<number>>()
print(named.Name, tostring(named)) --> Theme Provider(Theme)
print(unnamed.Name, tostring(unnamed)) --> nil Provider
```

---

## 술어

| 호출 | `true`일 때 |
|---|---|
| `q.isContext(x)` | `x`가 같은 quad-base 사본에서 만든 `Context`일 때 |
| `q.isProvider(x)` | `x`가 같은 quad-base 사본에서 만든 `Provider<T>`일 때 |

**더 알고 싶다면** — [브랜드 술어](/reference/core/11-predicates/), `Context`로 테마를 내려보내는 법은 [실전 레시피 05](/how-to/05-theme-and-dynamic-styling/)
