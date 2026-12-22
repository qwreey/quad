---
title: "OnChange·OnEvent·Out"
description: "프로퍼티가 바뀔 때와 엔진 이벤트가 날 때 함수를 부르는 것, 바뀐 값을 Source에 되쓰는 것 — 숫자 키 자리에 놓는 q.OnChange, q.OnEvent, q.Out"
---
프로퍼티가 바뀔 때, 엔진 이벤트가 날 때 함수를 부릅니다. 셋 다 원소 테이블의 숫자 키 자리에 놓습니다. [`Tag`](/reference/core/09-tag-attr/)나 [생명주기 훅](/reference/sugar/04-lifecycle-hooks/)과 같은 자리입니다.

| 하려는 것 | 항목 |
|---|---|
| 프로퍼티가 바뀔 때 함수 부르기 | [`q.OnChange "Class" "Name" (fn)`](#qonchange-class-name-fn) |
| 한 이벤트에 함수 여럿 걸기 | [`q.OnEvent "Class" "Name" (fn)`](#qonevent-class-name-fn) |
| 바뀐 값을 `Source`에 그대로 넣기 | [`q.Out "Class" "Name" (src)`](#qout-class-name-src) |

셋 다 클래스 이름, 프로퍼티나 이벤트 이름, 함수(또는 `Source`)를 차례로 받습니다. 쓰는 법은 [시작하기 04장 2절](/getting-started/04-reacting/#2-같은-이벤트를-여럿이-받을-때--qonevent)과 [06장](/getting-started/06-flowing-back/)에 있습니다.

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
const Frame = q.Elem "Frame"
const OnFrameChange = q.OnChange "Frame" -- 클래스 단계까지 꺼내 둘 수 있다
```

---

## `q.OnChange "Class" "Name" (fn)`

그 프로퍼티가 바뀔 때마다 함수를 부릅니다.

```luau
OnChange: <C>(class: C & keyof<ModClassMap>) -> <K>(name: K & keyof<읽기 표면>) -> (fn: (값) -> ()) -> OnChangeDescriptor<K>
```

| 인자 | 설명 |
|---|---|
| `class` | 놓을 원소의 클래스나 그 조상. [Modifier·Spread와 같은 맵](/reference/roblox/02-elem/#클래스-맵--어떤-이름을-받는가)입니다. |
| `name` | 프로퍼티 이름. 그 클래스에서 읽을 수 있는 프로퍼티면 됩니다. 읽기 전용 프로퍼티도 받습니다. |
| `fn` | 새 값을 받는 함수 |

`fn`의 인자 타입은 클래스와 이름에서 정해집니다. 주석을 생략해도 잘못 쓰면 타입 에러가 납니다. 편집기의 마우스 올림 정보와 자동 완성은 주석을 달아야 나옵니다.

같은 이름이라도 클래스마다 타입이 다릅니다. `UIStroke`의 `Color`는 `Color3`이고, `UIGradient`의 `Color`는 `ColorSequence`입니다.

숫자 키 자리에 놓을 값 `{ Name, Callback }`을 돌려줍니다. 얼려 둔 테이블이고, 부를 때마다 새로 만듭니다.

**값이 인스턴스인 프로퍼티**

- 함수가 받는 값은 `T?`입니다. `"Parent"`면 `Instance?`입니다.
- 인스턴스가 트리에서 빠지는 순간 엔진이 `nil`을 줍니다. `Parent`를 지켜보는 것은 대개 이 순간을 잡으려는 것입니다.
- `function(p: Instance)`로 주석하면 타입 에러입니다. 본문에서 `nil`을 먼저 거릅니다.
- `AncestryChanged` 이벤트의 둘째 인자 `parent`도 `Instance?`입니다.

**`fn`이 불리는 때**

- 그 프로퍼티가 바뀔 때마다. 받는 값은 신호가 전달될 때 읽은 값입니다.
- 같은 원소 테이블에 적은 값이 처음 쓰일 때. 숫자 키가 문자 키보다 먼저 처리되기 때문입니다.
- Roblox의 Deferred 신호 모드에서는 원소를 만든 그 줄이 아니라 프레임 끝에 불립니다.

**초기값도 콜백에 닿습니다.** 다만 처음 쓰는 값이 엔진 기본값과 다를 때만입니다. `Frame { Visible = true }`처럼 기본값과 같으면 엔진이 신호를 내지 않아 불리지 않습니다. 헤드리스 테스트의 mock은 같은 값에도 신호를 내서 한 번 불립니다.

**자리에 놓았을 때**

- 같은 이름을 두 번 놓으면 둘 다 연결됩니다.
- 숫자 키 자리를 차지하지만 자식으로 세지 않습니다.
- [`State`](/reference/core/03-state/)에 담아 놓으면 바꿔 끼울 수 있습니다. [`q.None`](/reference/core/10-lifetime-sentinels/#qnone)을 넣으면 연결을 끊고, 새것을 넣으면 그것 하나를 다시 연결합니다.
- 같은 것을 다시 넣어도 끊고 다시 연결합니다.

**하면 안 되는 것**

- 놓을 원소의 클래스도 그 조상도 아닌 클래스를 적지 않습니다. 타입은 이름만 기억해서 막지 못합니다. 그 클래스에 없는 프로퍼티면 런타임에 엔진이 에러를 냅니다.
- 타입을 우회해 없는 이름을 넘기지 않습니다. quad는 프로퍼티가 있는지 다시 보지 않고, 엔진이 에러를 냅니다.
- 한 모듈에 천 개 넘게 놓으면 Studio 기본 한도에서 타입 검사가 무너지기 시작합니다. 자동 완성이 갑자기 안 나오면 [Elem](/reference/roblox/02-elem/#qelem-class-props)의 "생성자는 파일 머리에서 꺼내 둡니다" 문단을 봅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0278`](/reference/errors/07-roblox/#quad0278) | 클래스 이름이 문자열이 아니거나 `""`일 때 |
| [`Quad0281`](/reference/errors/07-roblox/#quad0281) | 한 단계에 인자를 둘 이상 넘길 때. `q.OnChange("Text", fn)`이나 `q.OnChange "TextLabel" ("Text", fn)`이 그렇습니다. |
| [`Quad0221`](/reference/errors/07-roblox/#quad0221) | 프로퍼티 이름이 문자열이 아니거나 `""`일 때 |
| [`Quad0222`](/reference/errors/07-roblox/#quad0222) | `fn`이 함수가 아닐 때 |

**예시**

```luau continue
const seen = {}

const label = q.Elem "TextLabel" {
	Text = "a", -- 기본값 "Label"과 달라 처음 쓰일 때도 불린다
	q.OnChange "TextLabel" "Text" (function(v)
		table.insert(seen, v)
	end),
}

label.Text = "b"
task.wait() -- Deferred 모드에서는 프레임 끝에 불리므로 기다린다
print(table.concat(seen, ",")) --> a,b
```

**더 알고 싶다면** — [시작하기 06장](/getting-started/06-flowing-back/)

---

## `q.OnEvent "Class" "Name" (fn)`

엔진 이벤트에 함수를 연결합니다. 문자 키와 달리 한 이벤트에 몇 개든 놓을 수 있습니다.

```luau
OnEvent: <C>(class: C & keyof<ModClassMap>) -> <K>(name: K & keyof<이벤트>) -> (fn: 그 이벤트의 콜백) -> OnEventDescriptor<K>
```

| 인자 | 설명 |
|---|---|
| `class` | `q.OnChange`와 같습니다. |
| `name` | 그 클래스의 이벤트 이름 |
| `fn` | 이벤트의 인자를 받는 함수. 인자 타입은 클래스와 이벤트 이름에서 정해집니다. |

숫자 키 자리에 놓을 값을 돌려줍니다.

**동작**

- `fn`은 엔진이 주는 인자만 받습니다. `self`나 인스턴스는 오지 않습니다. 문자 키에 적은 이벤트 함수와 같습니다.
- 문자 키에 적은 함수와 같이 있어도 됩니다. 이벤트가 나면 모두 불립니다.
- 원소가 파괴되면 연결을 끊습니다.
- 자식으로 세지 않는 것, `State`에 담아 바꿔 끼우는 것, 같은 이벤트를 여럿 놓는 것은 `q.OnChange`와 같습니다.
- 훅 둘이 각자 `MouseLeave`를 거는 경우나, [Spread](/reference/roblox/03-modifier-spread/#qspread-class-props)로 넘긴 함수가 원소 자신의 함수와 겹치는 경우에 씁니다.

**하면 안 되는 것**

- 타입을 우회해 그 클래스에 없는 이벤트 이름을 넘기지 않습니다. 연결하는 순간 엔진이 에러를 냅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0278`](/reference/errors/07-roblox/#quad0278) · [`Quad0281`](/reference/errors/07-roblox/#quad0281) | 클래스와 이름 단계. `q.OnChange`와 같습니다. |
| [`Quad0279`](/reference/errors/07-roblox/#quad0279) | 이벤트 이름이 문자열이 아니거나 `""`일 때 |
| [`Quad0280`](/reference/errors/07-roblox/#quad0280) | `fn`이 함수가 아닐 때 |

**예시**

```luau continue
const hovered = q.Source(false)
const OnGui = q.OnEvent "GuiObject"

const hoverHook = q.Spread "GuiObject" {
	OnGui "MouseEnter" (function(x: number, y: number)
		hovered:Set(true)
	end),
	OnGui "MouseLeave" (function()
		hovered:Set(false)
	end),
}

const box = Frame {
	hoverHook,
	MouseLeave = function()
		print("원소 자신의 함수도 불린다")
	end,
}
```

---

## `q.Out "Class" "Name" (src)`

엔진이 바꾼 프로퍼티 값을 `Source`에 그대로 넣습니다. `q.OnChange`에서 `src:SetIfChanged(v)`를 부르는 것을 줄인 것입니다.

```luau
Out: <C>(class: C & keyof<ModClassMap>) -> <K>(name: K & keyof<읽기 표면>) -> (src: SourceMarker<값>) -> OnChangeDescriptor<K>
```

| 인자 | 설명 |
|---|---|
| `class`, `name` | `q.OnChange`와 같습니다. |
| `src` | 값을 넣을 `Source`. 값 타입은 그 프로퍼티를 읽을 때의 타입입니다. |

`q.OnChange`와 같은 값을 돌려주고, 같은 숫자 키 자리에 놓습니다.

내려보내는 쪽은 평범한 문자 키입니다. 두 방향을 나란히 적습니다.

**동작**

- 새 값이 `src:Get()`과 같으면 넣지 않습니다. [`src:SetIfChanged(v)`](/reference/core/02-source/#sourcesetifchangedv)로 넣습니다.
- 그 밖은 `q.OnChange`와 같습니다. 자식으로 세지 않고, 같은 이름을 여럿 놓을 수 있고, `State`에 담아 바꿔 끼울 수 있습니다.
- 포커스나 커서는 건드리지 않습니다. 입력하는 도중에 밖에서 `text:Set`하면 입력창이 그 값으로 덮입니다. 그러지 않아야 하면 `FocusLost` 이벤트로 확정하는 쪽을 직접 씁니다.
- 앞뒤 공백을 깎는 것처럼 다듬어 넣는 법은 [실전 레시피 02의 6절](/how-to/02-form-validation-pattern/#6-입력-다듬기--앞뒤-공백을-깎은-값이-필요할-때)에 있습니다.

**`src`에 넘길 수 있는 것**

- `Source`만 넘깁니다. `:Compute` 결과 같은 파생 `State`는 넘기지 않습니다.
- 값이 인스턴스인 프로퍼티(`Adornee` 등)는 정확히 `Source<T?>`를 넘깁니다. `Source<T>`는 타입 검사에서 거부됩니다.
- `:Compute` 결과를 `local s: q.State<UDim2>`처럼 주석 단 변수로 넘기면 타입 검사에서 걸립니다. 주석 없이 그 자리에서 `:Compute`한 결과는 타입 검사를 지나고 런타임에 `Quad0224`가 납니다.

**하면 안 되는 것**

- 엔진 값을 잘라 넣는 자리(최대 길이 등)에 쓰지 않습니다. 그 자리는 [`q.OnChange`](#qonchange-class-name-fn)에서 `src:Set`으로 넣습니다([실전 레시피 02](/how-to/02-form-validation-pattern/#길이-제한--잘라서-되쓸-땐-set)).
- 잘라 넣는 입력창에 넘친 글자가 남으면, 그 자리에 `q.Out`이나 `:SetIfChanged`를 쓰고 있지 않은지 봅니다.
- [`q.Tween`](/reference/roblox/06-tween-animate/)이나 [`q.Animate`](/reference/roblox/06-tween-animate/)가 거는 프로퍼티에 걸지 않습니다. `q.Out`은 사람이 직접 바꾸는 프로퍼티(입력창의 `Text` 등)를 위한 것입니다.
- 끌어서 옮긴 값과 놓은 뒤 제자리로 돌리는 애니메이션은 `Source`를 둘로 가릅니다. 끄는 동안은 `q.Out`으로 받고, 돌리는 애니메이션은 다른 `Source`에 걸고 `Dedup = false`를 줍니다([실전 레시피 04](/how-to/04-network-and-input-bridge/#끌어다-놓으면-제자리로-돌아가는-카드)).

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0278`](/reference/errors/07-roblox/#quad0278) · [`Quad0281`](/reference/errors/07-roblox/#quad0281) | 클래스와 이름 단계. `q.OnChange`와 같습니다. |
| [`Quad0223`](/reference/errors/07-roblox/#quad0223) | 프로퍼티 이름이 문자열이 아니거나 `""`일 때 |
| [`Quad0224`](/reference/errors/07-roblox/#quad0224) | `src`가 `Source`가 아닐 때. `:Compute` 결과도 여기에 듭니다. |

**예시**

```luau continue
const text = q.Source("")

const input = q.Elem "TextBox" {
	Text = text, -- Source에서 입력창으로
	q.Out "TextBox" "Text" (text), -- 입력창에서 Source로
}

input.Text = "hello" -- 사람이 친 것처럼
task.wait()
print(text:Get()) --> hello

text:Set("bye")
print(input.Text) --> bye
```

**더 알고 싶다면** — [시작하기 06장 3절](/getting-started/06-flowing-back/#3-그대로-넣을-때--qout), [실전 레시피 02](/how-to/02-form-validation-pattern/)
