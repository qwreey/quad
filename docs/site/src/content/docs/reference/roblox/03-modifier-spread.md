---
title: "Modifier와 Spread"
description: "q.Modifier \"Class\" — 클래스가 붙은 프로퍼티 묶음(setter, 검사하는 다운캐스트와 검사하지 않는 캐스트), q.Spread \"Class\" — 원소 테이블 조각 묶음(:Append, 잠금), 받는 자리의 마커 ModifierInto/SpreadInto"
---
둘 다 원소 테이블의 숫자 키 자리에 놓으면 그 자리에서 펼쳐집니다. 하는 일은 다릅니다.

| | `q.Modifier "Class"` | `q.Spread "Class"` |
|---|---|---|
| 담는 것 | 프로퍼티 필드만 | 원소 테이블에 적을 수 있는 것 모두. 프로퍼티, 이벤트, 자식, `Ref`, 훅, `q.OnChange` 같은 것 |
| 값 | 바뀌지 않습니다. 메서드는 모두 새 값을 돌려줍니다. | 한 번 쓰는 값입니다. `:Append`로 더하고, 놓이면 잠깁니다. |
| 같은 키 | 뒤에 놓은 Modifier가 이깁니다. | 먼저 놓은 Spread가 이깁니다. |
| 쓰임 | 스타일 묶음을 값으로 들고 다니기, 테마 | 컴포넌트가 안쪽 원소에 무엇이든 더 꽂을 자리를 열어 주기 |

| 하려는 것 | 항목 |
|---|---|
| 클래스가 붙은 Modifier 만들기 | [`q.Modifier "Class" (...)`](#qmodifier-class-) |
| 필드 하나를 바꾼 새 Modifier | [`mod:<Field>(value)`](#modfieldvalue) |
| 조상 클래스의 Modifier를 하위 클래스로 내리기 | [`mod:As<Class>()`](#modasclass) |
| 검사하지 않고 타입이나 태그 바꾸기 | [`mod:As()` / `mod:As(name)` / `mod:As<<T>>()`](#modas--modasname--modast) |
| 원소 테이블 조각을 묶기 | [`q.Spread "Class" (props)`](#qspread-class-props), [`spread:Append(other)`](#spreadappendother) |
| 컴포넌트가 밖에서 받기 | [`Modifier<C>` / `ModifierInto<C>` / `Spread<C>` / `SpreadInto<C>`](#modifierc--modifierintoc--spreadc--spreadintoc) |

쓰는 법은 [시작하기 10장](/getting-started/10-modifier/)에 있습니다. 이 쪽은 클래스가 붙었을 때 달라지는 것을 다룹니다. 클래스와 상관없는 Modifier의 메서드는 [Modifier](/reference/core/08-modifier/)에 있습니다.

클래스가 없는 원본은 `quad-base`의 [`q.Raw.Modifier`](/reference/core/01-quad-module/#qraw)와 `q.Raw.Spread`입니다. 둘 다 타입 검사에서는 `q.Elem`의 원소 테이블에 들어가지 않습니다.

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
const RobloxModule = require("@game/ReplicatedStorage/roblox_packages/quad_roblox") -- 타입 이름(RobloxModule.Modifier<C> 등)
const FrameModifier = q.Modifier "Frame"
const GuiModifier = q.Modifier "GuiObject"
```

---

## `q.Modifier "Class" (...)`

그 클래스의 태그를 단 Modifier를 만듭니다.

```luau
Modifier: <K>(name: K & keyof<ModClassMap>) -> (...any) -> Modifier<Class>
```

| 인자 | 설명 |
|---|---|
| `name` | 클래스 이름. `q.Elem`에 없는 `GuiObject`, `GuiButton`, `UIComponent`, `Instance` 같은 조상 클래스도 됩니다([클래스 맵](/reference/roblox/02-elem/#클래스-맵--어떤-이름을-받는가)). |
| `...` | 0개 이상. 각각 Modifier이거나 평범한 `{ 필드 = 값 }` 테이블입니다. |

그 클래스 태그를 단 새 `Modifier<Class>`를 돌려줍니다. 얼려 둔 값이고, 메서드는 모두 새 값을 돌려줍니다.

**동작**

- 인자를 앞에서부터 필드마다 합칩니다. 뒤 인자가 이깁니다.
- 인자가 없으면 빈 Modifier입니다.
- Modifier를 만들 수 있는 클래스는 47개입니다. `q.Elem`의 31개에 조상 클래스가 더해진 것입니다. 그 밖의 클래스는 [`q.ForClasses`](/reference/roblox/02-elem/#qforclassesmap)의 `Modifier`를 씁니다.
- `tostring(mod)`은 `Modifier<Frame>(3 fields)`처럼 클래스와 필드 수를 보여 줍니다.

**`--!strict`에서**

- 필드 이름과 값 타입은 setter로 적을 때만 검사합니다. `q.Modifier "TextButton" ():Text("x")`가 그 꼴입니다.
- 테이블로 적은 필드(`{ Size = … }`)는 이름도 값 타입도 검사하지 않습니다. `{ Sise = 1 }`, `{ Size = "x" }`, `{ Activated = fn }`이 모두 타입 검사를 지나고 런타임에 걸립니다.

**하면 안 되는 것**

- 필드 테이블에 함수를 적지 않습니다. 변환은 `mod:Field(fn)`으로 넘기고, 이벤트 함수는 원소의 문자 키에 적습니다.
- 다른 클래스의 Modifier를 인자로 넘기지 않습니다. 생성자는 넘긴 Modifier의 태그를 보지 않고 이 클래스로 다시 붙입니다. 타입 검사도 지납니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0059`](/reference/errors/02-dispatch-bookkeeping/#quad0059) | 필드 테이블의 키가 문자열이 아니거나 `""`일 때 |
| [`Quad0060`](/reference/errors/02-dispatch-bookkeeping/#quad0060) | 필드 이름이 `Apply`, `Peek`, `Overridden`, `As`일 때 |
| [`Quad0061`](/reference/errors/02-dispatch-bookkeeping/#quad0061) | 필드 이름이 `As`에 대문자가 이어지는 이름일 때 |
| [`Quad0063`](/reference/errors/02-dispatch-bookkeeping/#quad0063) | 필드 테이블에 함수를 적을 때. Modifier를 만드는 줄에서 납니다. |
| [`Quad0065`](/reference/errors/02-dispatch-bookkeeping/#quad0065) | 인자가 Modifier도 평범한 테이블도 아닐 때 |
| [`Quad0076`](/reference/errors/02-dispatch-bookkeeping/#quad0076) | 테이블로 적은 필드의 이름이 그 클래스에 없을 때. 원소에 놓을 때 납니다. |

**예시**

```luau continue
const base = GuiModifier()
	:Size(UDim2.fromOffset(160, 40))
	:Visible(false)

const boxed = FrameModifier({ BackgroundTransparency = 0.5 }, { BackgroundTransparency = 0.25 })
print(tostring(boxed)) --> Modifier<Frame>(1 fields)

const card = q.Elem "Frame" { base, boxed }
print(card.Visible, card.BackgroundTransparency) --> false 0.25
```

---

## `mod:<Field>(value)`

그 필드만 바꾼 새 Modifier를 돌려줍니다. 클래스의 쓰기 가능한 프로퍼티마다 하나씩 있습니다.

```luau
-- Modifier<Frame>의 Size라면
Size: (self: Modifier<Frame>, value: ModifierField<UDim2>) -> Modifier<Frame>

export type ModifierField<T> =
	(T | TweenView<T> | StateMarker<T | TweenView<T>> | None)? -- nil은 필드를 적지 않은 것
	| ((old: ModifierFieldOut<T>?) -> (T | TweenView<T> | StateMarker<T | TweenView<T>> | None)?)
export type ModifierFieldOut<T> = T | TweenView<T> | StateView<T | TweenView<T>> | None -- 담긴 그대로
```

새 Modifier를 돌려줍니다. 원래 것은 그대로이고, 클래스 태그도 그대로입니다.

| 넘긴 것 | 되는 일 |
|---|---|
| 값 | 그 값으로 덮어씁니다. |
| `Tween` | 트윈 값으로 덮어씁니다([Tween과 Animate](/reference/roblox/06-tween-animate/)). |
| `State` | 필드가 그 `State`를 듭니다. 놓인 인스턴스의 프로퍼티가 값을 따라갑니다. |
| `q.None` | 필드를 `None`으로 둡니다. |
| `nil` | 필드를 적지 않은 것이 됩니다. `mod:X(if c then v else nil)`이나 `number?` 인자도 `--!strict`에서 됩니다. |
| 함수 | 담긴 값을 받아 새 값을 돌려주는 변환입니다. 불리는 때는 [Modifier](/reference/core/08-modifier/#modfieldvalue)에 있습니다. |

**값의 타입**

- `Tween`은 보간할 수 있는 타입에만 넘깁니다. `number`, `boolean`, `UDim`, `UDim2`, `Vector2`, `Vector2int16`, `Vector3`, `Color3`, `CFrame`, `Rect`입니다. [`q.Elem`의 프로퍼티 값](/reference/roblox/02-elem/#문자-키--프로퍼티와-이벤트)과 같습니다.
- 엔진이 `nil`을 받는 프로퍼티(숏핸드 `UICorner`, 값이 인스턴스인 프로퍼티 등)는 `State`의 값에도 `nil`과 `None`을 받습니다.

**`--!strict`에서**

- 변환 함수의 `old`는 담긴 그대로입니다. 값, `Tween`, `State`, `None`, 없음(`nil`)이 모두 올 수 있어 `ModifierFieldOut<T>?`입니다. 쓰기 전에 검사해 좁힙니다.
- `old`의 `State`는 `:Get()`만 있는 타입이고, `Tween`은 `Value`만 있는 타입입니다. 다른 메서드가 필요하면 `q.isState(old)`로 확인한 뒤 캐스트합니다.

**하면 안 되는 것**

- `Ref`, `PreRef`, `PostRef`, `Observer`, `Effect`, `Slot`, `Modifier`, `Spread`를 필드 값으로 넘기지 않습니다. 숫자 키 자리에 놓을 것들입니다. 같이 묶으려면 [Spread](#qspread-class-props)를 씁니다.
- 담긴 값이 `State`인 필드의 변환에서 위의 것을 돌려주지 않습니다. setter 줄에서는 막히지 않습니다. 프로퍼티에 테이블이 들어가 있으면, 변환이 `Ref`를 돌려주고 있지 않은지 봅니다.
- `AttrKey` 같은 문자열이 아닌 키로 setter를 꺼내지 않습니다. 그런 키는 원소의 테이블에 직접 적습니다.

`State`와 `Source`는 필드 값으로 넘겨도 됩니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0057`](/reference/errors/02-dispatch-bookkeeping/#quad0057) | 위의 것을 넘길 때. 담긴 값이 평범한 값일 때 변환이 돌려주는 것도 그 줄에서 납니다. |
| [`Quad0181`](/reference/errors/01-core-reactive/#quad0181) | 담긴 값이 `State`인 필드의 변환이 Modifier를 돌려줄 때. 원소에 놓을 때 납니다. |
| [`Quad0058`](/reference/errors/02-dispatch-bookkeeping/#quad0058) | 문자열이 아닌 키로 setter를 꺼낼 때 |

**예시**

```luau continue
const two = FrameModifier():ZIndex(2)
const bumped = two:ZIndex(function(old)
	if type(old) == "number" then
		return old + 1
	end
	return 1
end)

print(two:Peek<<number>>("ZIndex"), bumped:Peek<<number>>("ZIndex")) --> 2 3
```

---

## `mod:As<Class>()`

조상 클래스의 Modifier를 하위 클래스의 Modifier로 내립니다. 런타임에서도 조상 관계를 검사합니다.

```luau
-- 하위 클래스마다 하나씩 있다. Modifier<GuiObject>라면
AsFrame: (self: Modifier<GuiObject>) -> Modifier<Frame>
AsTextLabel: (self: Modifier<GuiObject>) -> Modifier<TextLabel>
-- … 그리고 자기 자신으로
AsGuiObject: (self: Modifier<GuiObject>) -> Modifier<GuiObject>
```

그 클래스 태그를 단 새 Modifier를 돌려줍니다. 그 클래스의 setter를 부를 수 있습니다.

**동작**

- 자동 완성에 뜨는 `As…` 목록이 내릴 수 있는 클래스의 목록입니다.
- 지금 태그가 없거나, 대상 클래스 자신이거나, 대상의 조상이면 내립니다.
- 엔진에서 만들 수 있는 클래스의 사슬은 설치할 때 모두 등록됩니다. `q.ForClasses`로 쓰는 `BasePart`와 `Part`도 그렇습니다. 직접 등록할 것은 여러분이 만든 클래스뿐입니다([Modifier](/reference/core/08-modifier/#qrawmodifierdefinesubtypeparent-subtype)).
- `As`에 대문자가 이어지는 이름은 필드가 되지 않습니다. `mod:AsTextLabl()` 같은 오타는 필드를 만들지 않고 `Quad0055`를 냅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0056`](/reference/errors/02-dispatch-bookkeeping/#quad0056) | 지금 태그가 대상의 조상이 아닐 때. 억지로 바꾸려면 [`:As(name)`](#modas--modasname--modast)을 씁니다. |
| [`Quad0055`](/reference/errors/02-dispatch-bookkeeping/#quad0055) | 대상 클래스가 등록되지 않았을 때 |

**예시**

```luau continue
const common = GuiModifier():Visible(true)
const title = common:AsTextLabel():Text("제목"):TextSize(20)

const label = q.Elem "TextLabel" { title }
print(label.Visible, label.Text, label.TextSize) --> true 제목 20
```

---

## `mod:As()` / `mod:As(name)` / `mod:As<<T>>()`

검사하지 않고 타입이나 태그를 바꿉니다. 셋을 구분해 씁니다.

| 꼴 | 하는 일 |
|---|---|
| `mod:As()` | 값과 태그를 그대로 두고 타입만 바꿉니다. |
| `mod:As(name)` | 그 이름으로 태그를 바꿉니다. 등록된 클래스인지만 보고 조상 관계는 보지 않습니다. |
| `mod:As<<T>>()` | 결과 타입을 `T`로 정합니다. 맵에 없는 타입으로도 갑니다. |

**`--!strict`에서**

- 타입 인자 없이 쓴 `mod:As(name)`과 `mod:As()`의 결과는 `unknown`이라 원소 테이블에 놓으면 거부됩니다. `mod:As<<RobloxModule.Modifier<TextButton>>>("TextButton")`처럼 타입 인자를 같이 줍니다.

**클래스가 붙은 Modifier의 다른 메서드**

`Apply`, `Peek`, `Overridden`은 [Modifier](/reference/core/08-modifier/)의 것과 같습니다. 클래스와 관련해 알아 둘 것은 이렇습니다.

| 메서드 | 알아 둘 것 |
|---|---|
| [`mod:Apply(factory)`](/reference/core/08-modifier/#modapplyfactory) | `self`가 `any`라 인자도 결과도 검사되지 않습니다. 결과를 `local v: RobloxModule.Modifier<TextButton> = …`처럼 주석 단 변수에 담으면 그 자리는 검사됩니다. |
| [`mod:Peek<<T>>(key)`](/reference/core/08-modifier/#modpeektkey) | 담긴 그대로 돌려줍니다. `T`는 부르는 쪽이 적습니다(`mod:Peek<<UDim2>>("Size")`). 돌려받는 `State`와 `Tween`은 `old`와 같이 읽기만 되는 타입입니다. |
| [`mod:Overridden(...)`](/reference/core/08-modifier/#modoverridden) | 결과에 태그가 없습니다. 클래스가 필요하면 `As<Class>()`로 다시 내립니다. |

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0051`](/reference/errors/02-dispatch-bookkeeping/#quad0051) | `name`이 문자열이 아닐 때 |
| [`Quad0052`](/reference/errors/02-dispatch-bookkeeping/#quad0052) | `name`이 등록되지 않은 클래스일 때 |
| [`Quad0049`](/reference/errors/02-dispatch-bookkeeping/#quad0049) | `:Peek`의 키가 `""`이거나 문자열이 아닐 때 |

**예시**

```luau continue
const forced: RobloxModule.Modifier<TextLabel> = GuiModifier():As<<RobloxModule.Modifier<TextLabel>>>()
const retagged = q.Modifier "TextLabel" ():As("Frame") -- 조상 관계를 보지 않고 태그만 Frame으로
print(tostring(retagged)) --> Modifier<Frame>(0 fields)
```

---

## `q.Spread "Class" (props)`

원소 테이블에 적을 것을 묶은 Spread를 만듭니다.

```luau
Spread: <K>(name: K & keyof<ModClassMap>) -> (props: Props<Class>) -> Spread<Class>
```

| 인자 | 설명 |
|---|---|
| `name` | 클래스 이름. `q.Modifier`와 같은 맵입니다. |
| `props` | 원소 테이블과 같은 모양의 테이블. 문자 키와 숫자 키를 그대로 적고, 그 클래스의 [원소 테이블](/reference/roblox/02-elem/)과 같은 규칙으로 검사됩니다. |

`Spread<Class>`를 돌려줍니다. 원소의 숫자 키 자리에 놓으면 안에 적힌 것이 그 자리에 적은 것처럼 들어갑니다.

**같은 키가 겹칠 때**

먼저 자리를 잡은 것이 이깁니다. 원소에 놓였을 때는 이 순서입니다([숫자 키 — 누가 이기는가](/reference/roblox/02-elem/#숫자-키--자식과-디스크립터)).

| 순서 | 무엇 |
|---|---|
| 1 | 원소에 직접 적은 문자 키 |
| 2 | 앞에 놓은 Spread |
| 3 | 뒤에 놓은 Spread |
| 4 | Modifier |

Spread의 테이블 안에서도 같습니다. 거기에 직접 적은 키가 먼저이고, 그다음은 놓은 차례대로입니다.

**동작**

- 테이블의 숫자 키에 놓은 다른 Spread는 만들 때 그 자리에 펼쳐 넣습니다. 펼친 Spread는 잠깁니다.
- 숫자 키 자리의 값은 놓인 자리에 차례대로 들어갑니다. 자식은 그 자리의 형제 순서를 그대로 가집니다.
- 원소에 놓이거나 다른 Spread에 펼쳐지면 잠깁니다. 잠긴 Spread도 읽거나 다시 놓을 수 있습니다.
- 앞선 Spread에 밀려 함수 값이 버려지면 `q.debug`일 때 한 줄로 알려 줍니다.

**하면 안 되는 것**

- `Ref`나 자식 인스턴스를 든 Spread를 두 원소에 놓지 않습니다. 그것들은 한 자리에만 놓이므로 각자의 규칙대로 에러가 납니다.
- 둘 다 불려야 하는 이벤트 함수를 문자 키로 적지 않습니다. [`q.OnEvent`](/reference/roblox/05-onchange/#qonevent-class-name-fn)로 적으면 겹치지 않습니다.
- Roblox 원소에 `q.Raw.Spread`를 쓰지 않습니다. 런타임에서는 같은 값이지만 클래스 태그가 없어 타입 검사에서 `SpreadInto<C>` 자리에 들어가지 않습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0273`](/reference/errors/02-dispatch-bookkeeping/#quad0273) | 인자가 평범한 테이블이 아닐 때(`nil`, quad의 값) |
| [`Quad0068`](/reference/errors/02-dispatch-bookkeeping/#quad0068) | Spread를 Spread나 원소의 문자 키 값으로 적을 때 |
| [`Quad0275`](/reference/errors/02-dispatch-bookkeeping/#quad0275) | 잠긴 Spread에 `:Append`할 때 |

**예시**

```luau continue
const TextButton = q.Elem "TextButton"

const first = q.Spread "TextButton" { TextSize = 10, Text = "확인" }
const second = q.Spread "TextButton" { TextSize = 20 }

const button = TextButton { first, second, Text = "저장" }
print(button.TextSize, button.Text) --> 10 저장
```

**더 알고 싶다면** — [시작하기 10장 2절](/getting-started/10-modifier/#2-프로퍼티-말고도-적기--qspread)

---

## `spread:Append(other)`

다른 Spread를 이 Spread의 끝에 펼쳐 넣습니다.

```luau
Append: (self: Spread<C>, other: SpreadInto<C>) -> ()
```

| 인자 | 설명 |
|---|---|
| `other` | 같은 클래스나 조상 클래스의 Spread |

아무것도 돌려주지 않습니다. Spread는 그 자리에서 바뀝니다. 이어 부르며 새 값을 받는 것은 Modifier입니다.

**동작**

- `other`의 키는 비어 있는 키만 채웁니다. 이 Spread에 먼저 적힌 것이 이깁니다.
- `other`의 숫자 키 자리 값은 뒤에 붙습니다.
- 넣은 `other`는 잠깁니다.
- 읽거나 지우는 메서드는 없습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0276`](/reference/errors/02-dispatch-bookkeeping/#quad0276) | `other`가 Spread가 아닐 때(평범한 테이블, Modifier) |
| [`Quad0275`](/reference/errors/02-dispatch-bookkeeping/#quad0275) | 이 Spread가 잠겼을 때, 또는 자기 자신을 넣을 때 |

**예시**

```luau continue
local function Field(spread: RobloxModule.SpreadInto<TextBox>?): TextBox
	const own = q.Spread "TextBox" { ClearTextOnFocus = false, PlaceholderText = "이름" }
	if spread then
		own:Append(spread) -- 부르는 쪽이 넘긴 것을 뒤에. 같은 키는 컴포넌트 쪽이 이긴다
	end
	return q.Elem "TextBox" { own }
end

const box = Field(q.Spread "TextBox" { PlaceholderText = "무시됨", Text = "quad" })
print(box.PlaceholderText, box.Text) --> 이름 quad
```

---

## `Modifier<C>` / `ModifierInto<C>` / `Spread<C>` / `SpreadInto<C>`

`quad_roblox`가 내보내는 타입 이름입니다. 클래스를 타입 인자로 받습니다.

| 이름 | 무엇 | 쓰는 자리 |
|---|---|---|
| `Modifier<C>` | 그 클래스의 Modifier. setter, `As<Class>`, 다른 메서드가 모두 있습니다. | 만든 값을 담는 변수, setter를 부르는 함수의 인자 |
| `ModifierInto<C>` | 받는 자리의 마커. `C`나 그 조상 클래스의 Modifier를 받습니다. 메서드가 없습니다. | 컴포넌트 props의 `Modifier` 필드 |
| `Spread<C>` | 그 클래스의 Spread. `:Append`가 있습니다. | 만든 값을 담는 변수 |
| `SpreadInto<C>` | 받는 자리의 마커. `C`나 그 조상 클래스의 Spread를 받습니다. | 컴포넌트 props의 `Spread` 필드 |

**동작**

- 컴포넌트가 밖에서 받을 때는 마커를 받습니다.
- 마커는 값의 클래스 태그만 봅니다. 그 클래스와 조상 클래스의 것이 들어오고, 형제 클래스의 것은 거부됩니다.
- 받은 값은 그대로 안쪽 원소의 숫자 키 자리에 놓습니다.
- 마커에는 메서드가 없습니다. 받은 Modifier에 setter를 더 불러야 하면 `Modifier<C>`를 받고, 부르는 쪽이 `:As<Class>()`로 내려서 넘깁니다.

**`--!strict`에서**

- [`q.Raw.Modifier.TypedFactory`](/reference/core/08-modifier/#qrawmodifiertypedfactorytname)로 만든 여러분의 클래스 Modifier는 `ModifierInto<TextButton>`에 바로 들어가지 않습니다.
- 그 타입이 선언한 `AsTextButton`으로 내려서 넘기거나, 컴포넌트가 그 타입을 받아 자기 필드를 쓴 뒤 `:As<<RobloxModule.Modifier<TextButton>>>("TextButton")`으로 놓습니다.

**예시**

```luau continue
type ThemedProps = {
	read Modifier: RobloxModule.ModifierInto<TextButton>?,
	read Spread: RobloxModule.SpreadInto<TextButton>?,
	read Text: string?,
}

local function Themed(props: ThemedProps): TextButton
	return q.Elem "TextButton" {
		props.Modifier or q.None,
		props.Spread or q.None,
		Text = props.Text or "",
	}
end

Themed({ Modifier = GuiModifier():ZIndex(2), Text = "a" }) -- 조상 클래스
Themed({ Modifier = q.Modifier "TextButton" ():TextSize(18) }) -- 자기 클래스
Themed({ Modifier = q.Modifier "TextLabel" ():TextSize(18) }) -- 타입 에러: 형제 클래스
```

**더 알고 싶다면** — [여러 화면에서 쓸 버튼 만들기](/how-to/01-component-conventions/), [다크 테마와 라이트 테마](/how-to/05-theme-and-dynamic-styling/)
