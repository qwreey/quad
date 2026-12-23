---
title: "Elem — Instance 생성"
description: "q.Elem \"Class\" {…}의 꼴, 문자 키(프로퍼티와 이벤트)와 숫자 키(자식, Spread, Modifier 등), 숏핸드 키, 클래스 맵과 q.ForClasses"
---
`q.Elem "Frame"`은 그 클래스의 생성자를 돌려줍니다. 생성자에 원소 테이블 하나를 넘기면 인스턴스를 만들어 돌려줍니다.

원소 테이블에는 두 가지 자리가 섞여 들어갑니다. `이름 = 값`처럼 이름이 붙은 자리가 문자 키, 이름 없이 차례로 놓인 자리가 숫자 키입니다([시작하기 02장](/getting-started/02-first-screen/)).

| 알고 싶은 것 | 항목 |
|---|---|
| 생성자 꺼내기와 만들어지는 순서 | [`q.Elem "Class" (props)`](#qelem-class-props) |
| 프로퍼티와 이벤트에 넣을 수 있는 값 | [문자 키](#문자-키--프로퍼티와-이벤트) |
| 자식과 숫자 키 자리에 놓는 것, 겹칠 때 이기는 쪽 | [숫자 키](#숫자-키--자식과-디스크립터) |
| `UICorner = 8` 같은 줄임 키 | [숏핸드 키 넷](#숏핸드-키-넷) |
| 받는 클래스 이름 | [클래스 맵](#클래스-맵--어떤-이름을-받는가), [`q.ForClasses<<Map>>()`](#qforclassesmap) |
| 컴포넌트에 적을 타입 | [타입 이름](#타입-이름--propsc--elemctorc--propertymapc) |

`q.Elem`은 `quad-roblox`가 설치합니다. 설치하기 전에 부르면 `Quad0108`이 납니다([설치와 프로바이더](/reference/roblox/01-install/)).

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
const Frame = q.Elem "Frame"
const TextButton = q.Elem "TextButton"
const UIPadding = q.Elem "UIPadding"
```

---

## `q.Elem "Class" (props)`

그 클래스의 인스턴스를 만드는 생성자를 돌려줍니다.

```luau
Elem: <K>(name: K & keyof<CreatableMap>) -> ElemCtor<Class>
-- ElemCtor<C> = (props: Props<C>) -> C   (타입 함수가 클래스 타입에서 계산한다)
```

| 인자 | 설명 |
|---|---|
| `name` | 클래스 이름. 타입은 [클래스 맵](#클래스-맵--어떤-이름을-받는가)에 있는 이름만 받습니다. 런타임에서는 문자열인지만 봅니다. |

그 클래스의 생성자를 돌려줍니다. 생성자는 원소 테이블 하나를 받아 그 클래스의 인스턴스를 돌려줍니다. `q.Elem "Frame"`의 생성자는 `Frame`을 돌려줍니다.

**만들어지는 순서**

1. 엔진에 인스턴스를 만듭니다.
2. quad가 그 인스턴스를 맡습니다. [`q.Claim`](/reference/roblox/04-claim-mapper/#qclaiminst-desc)으로 맡긴 것과 같은 상태가 됩니다.
3. 원소 테이블을 적용합니다. 숫자 키의 [Spread](/reference/roblox/03-modifier-spread/#qspread-class-props)를 그 자리에 펼치고 `Modifier`의 필드를 채운 뒤, 숫자 키를 문자 키보다 먼저 처리합니다.

숫자 키가 먼저라서 [`q.OnChange`](/reference/roblox/05-onchange/#qonchange-class-name-fn)는 같은 테이블에 적은 프로퍼티의 첫 값도 받습니다.

**생성자는 파일 머리에서 꺼내 둡니다.** 읽기 좋고, 생성자의 타입이 꺼내 둔 자리에서 한 번만 계산됩니다. `q.Elem "Frame" {…}`처럼 쓸 때마다 꺼내도 동작은 같지만, 아주 큰 모듈에서는 Studio의 기본 한도(`LuauSolverConstraintLimit`)에 먼저 닿을 수 있습니다. [`q.OnChange`와 `q.OnEvent`](/reference/roblox/05-onchange/)도 한 모듈에 천 개가 넘으면 그 한도에 닿기 시작합니다.

**하면 안 되는 것**

- 원소 테이블을 두 번 넘기지 않습니다. 생성자가 그 자리에서 바꿔 쓰므로 한 번 쓴 테이블입니다. 인스턴스마다 새 테이블을 만듭니다. 함수로 감싸면 그렇게 됩니다.
- 두 번째로 만든 인스턴스에서 `OnCreated`나 `Modifier`가 빠져 있으면, 같은 원소 테이블을 다시 넘기고 있지 않은지 봅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0278`](/reference/errors/07-roblox/#quad0278) | 클래스 이름이 문자열이 아닐 때 |
| [`Quad0108`](/reference/errors/06-module-backend/#quad0108) | `quad-roblox`를 설치하지 않은 모듈에서 부를 때 |

맵에 없는 클래스 이름은 인스턴스를 만드는 자리에서 엔진이 에러를 냅니다.

**예시**

```luau continue
const label = q.Source("확인")

const button = TextButton {
	-- 문자 키: 프로퍼티와 이벤트
	Text = label, -- State: 값이 바뀌면 프로퍼티가 따라간다
	Size = UDim2.fromOffset(120, 36), -- 평범한 값
	UICorner = 6, -- 숏핸드 키
	Activated = function()
		label:Set("눌렀습니다")
	end,

	-- 숫자 키: 자식, Modifier, Spread, Ref 같은 것
	UIPadding { PaddingLeft = UDim.new(0, 8) },
	q.Modifier "TextButton" ():TextSize(18),
	q.Tag("primary"),
}

print(button.Text, button.TextSize, #button:GetChildren()) --> 확인 18 2
label:Set("저장")
print(button.Text) --> 저장
```

**더 알고 싶다면** — [시작하기 02장](/getting-started/02-first-screen/), 까닭은 [Quadnomicon 8](/quadnomicon/08-extensible-dispatch-engine/)

---

## 문자 키 — 프로퍼티와 이벤트

문자 키에는 그 클래스의 쓰기 가능한 프로퍼티와 이벤트를 적습니다.

**어떤 키가 무엇이 되는가**

| 키 | 되는 것 |
|---|---|
| 쓰기 가능한 프로퍼티 | 프로퍼티에 씁니다. |
| 이벤트 | 그 신호에 연결합니다. |
| 읽기 전용 프로퍼티(`AbsoluteSize` 등) | 받지 않습니다. 읽으려면 [`q.OnChange`](/reference/roblox/05-onchange/#qonchange-class-name-fn)를 씁니다. |
| [숏핸드 키](#숏핸드-키-넷) | 관리되는 자식을 만듭니다. |
| 그 밖 | 타입 에러이고, 런타임에서는 `Quad0076`입니다. |

프로퍼티인지 이벤트인지는 엔진의 리플렉션으로 정합니다. 상속한 것도 포함합니다.

**프로퍼티에 넣을 수 있는 값**

| 넣는 것 | 되는 일 |
|---|---|
| 값 | 한 번 씁니다. |
| [`State`](/reference/core/03-state/) | 값이 바뀔 때마다 다시 씁니다. |
| `q.Tween { … }` | 그 값으로 움직입니다([Tween과 Animate](/reference/roblox/06-tween-animate/)). |
| [`q.None`](/reference/core/10-lifetime-sentinels/#qnone) | `nil`을 씁니다. `Adornee`, `NextSelection*` 같은 인스턴스 참조를 비울 때 씁니다. |
| `nil`이나 `None`을 내놓는 `State` | `nil`을 씁니다. 기본값으로 되돌리지는 않습니다. |

- `Tween`은 보간할 수 있는 타입의 프로퍼티에만 넣습니다. `number`, `boolean`, `UDim`, `UDim2`, `Vector2`, `Vector2int16`, `Vector3`, `Color3`, `CFrame`, `Rect`입니다. 유니언이면 멤버가 모두 여기 들어야 합니다.
- 그 밖의 타입(`Enum.*`, `string`, 인스턴스 참조 등)에는 값, `State`, `None`만 넣습니다. `Tween`을 넣으면 타입 에러입니다.
- `nil`을 받지 못하는 프로퍼티에 `nil`을 쓰면 엔진이 에러를 냅니다. quad는 그 에러를 삼키지 않습니다.

**`--!strict`에서**

- 인스턴스 참조 프로퍼티(`Adornee`, `NextSelection*`, `PrimaryPart` 등)는 `nil`이나 `None`을 내놓는 `State`(`State<Frame?>`)를 받습니다. `Text`, `BackgroundTransparency`처럼 엔진이 `nil`을 거부하는 프로퍼티는 타입이 먼저 거부합니다.
- `src:Apply(q.Animate { … })`의 결과는 타입 검사를 받지 않습니다. 보간할 수 없는 타입의 프로퍼티에 놓아도 잡히지 않습니다. 첫 값은 바로 찍히고 둘째 값부터 엔진이 거부합니다.
- 클래스의 프로퍼티와 이벤트 목록은 여러분의 타입 검사기가 가진 클래스 정의에서 옵니다. 그 정의보다 새로운 멤버는 타입 에러입니다. 예를 들어 어떤 정의에는 `UIShadow.ShowBehindParent`가 없습니다. 만든 뒤 밖에서 `(shadow :: any).ShowBehindParent = true`로 씁니다.
- 반대로 엔진에서 빠진 멤버가 정의에 남아 있으면 타입은 지나고 런타임에 `Quad0076`이 납니다.

어떤 클래스에 어떤 프로퍼티와 이벤트가 있는지는 Roblox 공식 레퍼런스(`https://create.roblox.com/docs/reference/engine/classes/<Class>`)에 있습니다. quad가 더하는 것은 넣을 수 있는 값(`State`, `Tween`, `None`)과 숫자 키 자리뿐입니다.

**이벤트**

- 이벤트 이름을 키로 쓰면 그 신호에 연결합니다.
- 함수는 엔진이 주는 인자만 받습니다. `self`나 인스턴스는 앞에 붙지 않습니다.
- 값에는 함수, 함수를 내놓는 `State`(`nil`이나 `None`을 내놓아도 됩니다), `None`이 옵니다.
- `None`이나 `nil`이면 그 자리의 연결을 끊고 새로 연결하지 않습니다.
- `State`가 다른 함수를 내놓으면 옛 연결을 끊고 하나만 남깁니다. 같은 함수를 다시 내놓아도 끊고 다시 연결합니다.
- 문자 키에는 한 이벤트에 함수 하나입니다. 같은 이벤트에 여럿을 걸려면 숫자 키 자리에 [`q.OnEvent`](/reference/roblox/05-onchange/#qonevent-class-name-fn)를 놓습니다.

```luau continue
TextButton { Activated = function(inputObject: InputObject, clickCount: number) end }
```

**이벤트의 `--!strict`**

- `AncestryChanged`의 둘째 인자 `parent`는 `Instance?`입니다. 인스턴스가 트리에서 빠질 때 엔진이 `nil`을 줍니다. `function(child: Instance, parent: Instance)`로 주석하면 타입 에러이니 본문에서 `nil`을 먼저 거릅니다.
- 인자가 모자란 함수는 잡지 않습니다. `MouseEnter = function() end`는 에러가 아니고, 남는 인자는 버려집니다. 인자가 더 많거나 타입이 다르면 잡힙니다.

**하면 안 되는 것**

- `Parent`를 적지 않습니다. 타입 에러이고, 런타임에서는 `Quad0076`입니다. 만든 뒤 밖에서 `inst.Parent = …` 한 줄로 붙입니다.
- 한 원소 테이블에 레거시 이름과 새 이름(`Font`와 `FontFace` 등)을 같이 적지 않습니다. 한쪽이 무시되는 것 같으면 둘을 같이 적지 않았는지 봅니다(아래 레거시 프로퍼티).

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0076`](/reference/errors/02-dispatch-bookkeeping/#quad0076) | 프로퍼티도 이벤트도 아닌 키일 때. `Parent`, 읽기 전용 프로퍼티, 오타, 다른 클래스의 키가 그렇습니다. |
| [`Quad0218`](/reference/errors/07-roblox/#quad0218) | 이벤트 키에 함수가 아닌 값을 적을 때 |

**예시**

```luau continue
const visible = q.Source(true)

const card = Frame {
	Name = "Card",
	Visible = visible,
}
visible:Set(false)
print(card.Name, card.Visible) --> Card false
```

:::caution 레거시 프로퍼티
엔진이 레거시로 표시한 프로퍼티 가운데 넷은 타입에 일부러 남겨 두었습니다. quad 2.x 코드를 옮길 때 이름을 그대로 쓰게 하려는 것입니다.

| 프로퍼티 | 엔진의 표시 | 있는 곳 | 새 이름 |
|---|---|---|---|
| `Font` | Hidden | `TextLabel`, `TextButton`, `TextBox` | `FontFace` |
| `Transparency` | Hidden | GuiObject 계열 | `BackgroundTransparency` |
| `FontSize` | Deprecated | `TextLabel`, `TextButton`, `TextBox` | `TextSize` |
| `TextWrap` | Deprecated | `TextLabel`, `TextButton`, `TextBox` | `TextWrapped` |

- 검사기의 클래스 정의에 이 넷이 있으면 그대로 쓰고, 없으면 quad가 넣어 줍니다. VS Code 확장의 정의에는 `GuiObject.Transparency`가 없습니다.
- `TextButton`과 `TextBox`에서 엔진이 `Font`, `FontSize`, `TextWrap`을 거부하면 타입 에러가 아니라 런타임 `Quad0076`으로 나옵니다.
- [`q.OnChange`](/reference/roblox/05-onchange/)도 이 넷을 받습니다. 변경을 들을 때는 새 이름으로 듣습니다.
- 편집기는 자동 완성에서 이 넷에 deprecated 표시를 하지 않습니다. 무엇으로 바꿀지는 위 표와 Roblox 공식 레퍼런스에 있습니다.
- 한 프로퍼티에는 한 이름만 씁니다. 옮기는 중이면 `Font` 쪽으로 맞추고, 끝나면 `FontFace` 쪽으로 바꿉니다. 둘을 같이 적으면 어느 쪽이 마지막에 쓰이는지 정해져 있지 않습니다.
:::

---

## 숫자 키 — 자식과 디스크립터

숫자 키 자리에는 자식 인스턴스와, 그 인스턴스에 무언가를 붙이는 값을 놓습니다.

| 값 | 하는 일 |
|---|---|
| 인스턴스 | 자식으로 붙습니다. quad가 만들었거나 [`q.Claim`](/reference/roblox/04-claim-mapper/)으로 맡긴 것만, 한 번에 한 자리에만 놓습니다. |
| [`Slot`](/reference/core/06-slot/) | 바뀌는 자식 구간. 목록이나 하나를 갈아 끼울 때 씁니다. |
| [`Ref` / `PreRef` / `PostRef`](/reference/core/07-ref/) | 만든 인스턴스를 채웁니다. |
| [`Observer` / `Effect`](/reference/core/05-observer-effect/) | 그 인스턴스가 파괴될 때까지 지켜봅니다. |
| [`Spread`](/reference/roblox/03-modifier-spread/#qspread-class-props) | 원소 테이블 조각을 이 자리에 펼칩니다. |
| [`Modifier`](/reference/roblox/03-modifier-spread/) | 프로퍼티 묶음을 펼칩니다. |
| [`q.Tag(...)` / `q.Attr{...}` / `q.StringAttr`·`NumberAttr`·`BooleanAttr`](/reference/core/09-tag-attr/) | CollectionService 태그와 Attribute |
| [`q.OnChange` / `q.OnEvent` / `q.Out`](/reference/roblox/05-onchange/) | 프로퍼티 변경과 이벤트에 함수를 겁니다. |
| [`q.None`](/reference/core/10-lifetime-sentinels/#qnone) | 아무것도 하지 않는 자리 |
| 위의 것을 담은 `State` | 값이 바뀔 때마다 그 자리를 갈아 끼웁니다. `Spread`는 `State`에 담지 않습니다. |

`Spread`, `Modifier`, `Ref`류, `Observer`, `Effect`, `Slot`은 숫자 키 자리에만 놓습니다.

**같은 키가 겹칠 때**

| 순위 | 어디에 적힌 키 | 규칙 |
|---|---|---|
| 1 | 원소 테이블에 직접 적은 문자 키(값이 `None`이어도) | 늘 이깁니다. |
| 2 | Spread가 가져온 키 | 먼저 놓은 Spread가 이깁니다. |
| 3 | Modifier가 가져온 키 | 뒤에 놓은 Modifier가 이깁니다. |

- Spread에서 온 함수 값이 앞선 Spread에 밀려 버려지면 `q.debug`일 때 한 줄로 알려 줍니다. 직접 적은 키에 덮인 것은 알리지 않습니다.
- 둘 다 불려야 하는 이벤트 함수는 문자 키 대신 `q.OnEvent`로 놓습니다.

**자리를 쥔 `State`에 거부될 값을 넣으면 그 자리는 빈 채로 남습니다.** `Frame { src }`에서 `src:Set(x)`의 `x`가 quad가 맡지 않은 인스턴스이거나 이미 다른 자리에 놓인 인스턴스면 에러가 납니다. 그때는 옛 자식이 이미 내려간 뒤입니다.

**클래스에 따라 좁혀집니다**

숫자 키 자리의 타입은 클래스마다 다릅니다. `Ref`, `Modifier`, `Spread`는 그 클래스와 조상 클래스의 것만 받습니다.

```luau continue
const frameRef = q.Ref<<Frame?>>(nil)
const labelRef = q.Ref<<TextLabel?>>(nil)

Frame { frameRef } -- 된다
Frame { labelRef } -- 타입 에러: 형제 클래스의 Ref
Frame { q.Modifier "GuiObject" ():ZIndex(2) } -- 된다: 조상 클래스
Frame { q.Spread "TextLabel" {} } -- 타입 에러: 형제 클래스의 Spread
```

**하면 안 되는 것**

- `Instance.new`나 다른 라이브러리가 만든 인스턴스를 그대로 놓지 않습니다. `q.Elem`으로 만들거나 `q.Claim`으로 맡깁니다. `Slot`의 원소도 같습니다.
- `q.NewModule()`로 만든 다른 모듈이나 `quad_base` 사본이 따로 만든 인스턴스는 이 모듈이 맡은 것이 아닙니다. 맡은 인스턴스인데 `Quad0219`가 나면 `quad_base` 사본이 둘 `require`되고 있지 않은지 봅니다.
- 같은 인스턴스를 두 자리에 놓지 않습니다. `{ c, c }`도 같습니다.
- 자리에 놓인 동안의 인스턴스를 [`q.dispose`](/reference/core/10-lifetime-sentinels/#qdisposevalue)하지 않습니다. 거부됩니다.
- 배열 중간에 `nil`을 두지 않습니다. 조건에 따라 비는 자리는 `or q.None`으로 메웁니다(아래 예시).
- 두 자리의 자식을 맞바꿀 때 `s1:Set(c2); s2:Set(c1)`로 하지 않습니다. 둘 다 먼저 `:Set(nil)`로 비우고 채웁니다.
- 자리를 쥔 `State`에서 난 에러를 `pcall`로 삼키고 계속 가지 않습니다. 자식 하나가 사라졌으면 그런 에러를 삼키지 않았는지 봅니다.
- [`q.Mapper`](/reference/roblox/04-claim-mapper/#qmapper-class-keyprops)는 놓지 않습니다. `q.Claim`에만 씁니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0219`](/reference/errors/07-roblox/#quad0219) | quad가 맡지 않은 인스턴스를 놓을 때. 이미 파괴된 인스턴스도 그렇습니다. |
| [`Quad0068`](/reference/errors/02-dispatch-bookkeeping/#quad0068) | `PreRef`, `PostRef`, `Observer`, `Effect`, `Modifier`, `Spread`를 문자 키의 값으로 적을 때 |
| [`Quad0076`](/reference/errors/02-dispatch-bookkeeping/#quad0076) | `Ref`나 `Slot`을 문자 키의 값으로 적을 때, `q.Mapper`를 놓을 때 |

**예시**

```luau continue
const showBadge = false

const row = Frame {
	q.Elem "TextLabel" { Name = "Title" },
	if showBadge then q.Elem "TextLabel" { Name = "Badge" } else q.None,
	q.Elem "TextLabel" { Name = "Body" },
}
print(#row:GetChildren()) --> 2
```

---

## 숏핸드 키 넷

GuiObject 계열 클래스에는 자주 쓰는 UI 자식을 문자 키 하나로 줄여 쓰는 키가 넷 있습니다.

| 키 | 값 | 하는 일 |
|---|---|---|
| `UICorner` | `number` 또는 `UDim` | 관리되는 `UICorner` 자식의 `CornerRadius`. `number`는 offset `UDim`이 됩니다. |
| `UIPadding` | `UDim` | 관리되는 `UIPadding` 자식의 네 방향 패딩 |
| `UIPaddingOffset` | `number` | 같은 자식의 네 방향 패딩을 offset `UDim`으로 |
| `UIScale` | `number` | 관리되는 `UIScale` 자식의 `Scale` |

**동작**

- 값에 `State`와 `Tween`을 넣을 수 있습니다. 프로퍼티와 같습니다.
- 값이 `nil`이나 `None`이 되면 그 관리 자식을 파괴합니다.
- 관리 자식은 quad가 만든 것입니다. 여러분이 직접 넣은 `UICorner` 자식은 건드리지 않습니다.
- `Tween`을 걸면 관리 자식의 프로퍼티에 같은 `Tween`이 걸리고, 콜백은 값 하나에 한 번 불립니다([Tween과 Animate](/reference/roblox/06-tween-animate/#프로퍼티에서의-동작)).

**하면 안 되는 것**

- `UIPadding`과 `UIPaddingOffset`을 한 인스턴스에 같이 쓰지 않습니다. 같은 관리 자식을 쓰고, 어느 쪽이 이기는지 정해져 있지 않습니다.
- 템플릿에 있는 `UICorner`와 이 키를 같이 쓰지 않습니다. `UICorner`가 둘 생깁니다.
- 타입을 건너뛰어 GuiObject 계열이 아닌 클래스에 쓰지 않습니다. 런타임은 키만 보고 관리 자식을 만듭니다.

**예시**

```luau continue
const radius = q.Source(8 :: number?)

const box = Frame { UICorner = radius, UIPaddingOffset = 12 }
print(#box:GetChildren()) --> 2

radius:Set(nil) -- 관리되는 UICorner를 파괴한다
print(#box:GetChildren()) --> 1
```

---

## 클래스 맵 — 어떤 이름을 받는가

| 받는 것 | 이름 |
|---|---|
| `q.Elem`, `q.Mapper` | 만들 수 있는 클래스 31개 |
| `q.Modifier`, `q.Spread`, `q.OnChange`, `q.OnEvent`, `q.Out` | 위 31개와 그 조상 클래스. `GuiObject`, `GuiButton`, `UIComponent`, `Instance` 등을 더해 47개입니다. |

맵에 없는 이름은 타입 에러입니다.

만들 수 있는 클래스 31개:

`BillboardGui` · `Camera` · `CanvasGroup` · `Folder` · `Frame` · `ImageButton` · `ImageLabel` ·
`ScreenGui` · `ScrollingFrame` · `SurfaceGui` · `TextBox` · `TextButton` · `TextLabel` ·
`UIAspectRatioConstraint` · `UICorner` · `UIDragDetector` · `UIFlexItem` · `UIGradient` ·
`UIGridLayout` · `UIListLayout` · `UIPadding` · `UIPageLayout` · `UIScale` · `UIShadow` ·
`UISizeConstraint` · `UIStroke` · `UITableLayout` · `UITextSizeConstraint` · `VideoFrame` ·
`ViewportFrame` · `WorldModel`

서비스와, 엔진이 Deprecated, NotBrowsable, Internal로 표시한 클래스는 빠집니다. 파트나 모델처럼 맵에 없는 클래스는 [`q.ForClasses`](#qforclassesmap)로 자기 맵을 주고 씁니다.

---

## `q.ForClasses<<Map>>()`

여러분의 클래스 맵으로 `q.Elem`과 같은 일곱 생성자를 만듭니다. Unstable입니다([안정성](/reference/00-index/#안정성)).

```luau
ForClasses: <M>() -> Surface<M>   -- Elem·Modifier·Spread·Mapper·OnChange·OnEvent·Out, 이름 맵이 M인 같은 표면
```

| 인자 | 설명 |
|---|---|
| `M`(타입 인자) | 이름에서 클래스 타입으로 가는 테이블 타입. 값 인자는 없습니다. |

`Elem`, `Modifier`, `Spread`, `Mapper`, `OnChange`, `OnEvent`, `Out`을 담은 테이블을 돌려줍니다. 타입만 여러분의 맵으로 계산되고, 런타임에서는 `q.Elem` 등과 같은 함수입니다.

**동작**

- 내장 맵과 합치지 않습니다. GUI 클래스는 `q.Elem`으로, 그 밖은 여기서 받은 `Elem`으로 나란히 씁니다.
- 맵을 검사하지 않습니다. `{ Part: Frame }`처럼 어긋난 맵도 그대로 믿습니다. 그 생성자는 런타임에 `Part`를 만들지만 타입은 `Frame`입니다.
- 타입 없이 쓰는 길은 따로 없습니다. 맵에 클래스를 더합니다.

**하면 안 되는 것**

- 맵을 크게 만들지 않습니다. 100개 아래로 두고, 월드, 이펙트, 사운드처럼 분야별로 나눕니다. 타입 검사가 "too complex"로 무너지면 맵의 크기를 봅니다.

**예시**

```luau continue
type World = { Part: Part, BasePart: BasePart, MeshPart: MeshPart, Model: Model }
const W = q.ForClasses<<World>>()
const Part = W.Elem "Part"

const floor = Part {
	Anchored = true,
	Size = Vector3.new(64, 1, 64),
	W.Modifier "BasePart" ():CanCollide(true), -- 조상 클래스의 Modifier도 같은 규칙
	W.OnEvent "Part" "Touched" (function(hit: BasePart) end),
}
print(floor.Anchored, floor.CanCollide) --> true true
```

---

## 타입 이름 — `Props<C>` · `ElemCtor<C>` · `PropertyMap<C>`

컴포넌트의 props나 함수 시그니처에 적도록 `quad_roblox`가 내보내는 이름입니다. 클래스 타입을 타입 인자로 받습니다(`Props<Frame>`).

| 이름 | 무엇 |
|---|---|
| `Props<C>` | 생성자가 받는 원소 테이블 전체(문자 키와 숫자 키) |
| `PropsHashPart<C>` | 문자 키 부분만 |
| `PropsArrayItem<C>` | 숫자 키 자리에 올 수 있는 값 하나 |
| `ElemCtor<C>` | 생성자 타입 `(Props<C>) -> C` |
| `MapperProps<C>` | [`q.Mapper`](/reference/roblox/04-claim-mapper/)의 원소 테이블. 숫자 키에 다른 매퍼도 받습니다. |
| `PropertyMap<C>` | 쓰기 가능한 프로퍼티 이름에서 값 타입으로 가는 맵. `index<PropertyMap<Frame>, "Size">`는 `UDim2`입니다. |

읽기 전용을 포함한 읽기 쪽 맵은 따로 내보내지 않습니다. 클래스 타입 자체를 `index<Frame, "AbsoluteSize">`처럼 읽습니다. 다만 [`q.OnChange`](/reference/roblox/05-onchange/)의 함수는 값이 인스턴스인 프로퍼티를 `T?`로 받고, 클래스 타입은 `T` 그대로일 수 있습니다.

**더 알고 싶다면** — [여러 화면에서 쓸 버튼 만들기](/how-to/01-component-conventions/)(`Modifier`, `Spread`, `Ref`를 props로 넘기기), [다크 테마와 라이트 테마](/how-to/05-theme-and-dynamic-styling/)
