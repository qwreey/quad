---
title: "Claim과 Mapper"
description: "이미 있는 인스턴스 트리를 quad가 맡아 원소 테이블대로 다루기 — q.Claim, q.Mapper, q.MapperRoot"
---
Studio에서 만든 GUI나 `template:Clone()`한 사본처럼 이미 있는 트리를 quad가 맡게 합니다. 맡긴 뒤에는 [`q.Elem`](/reference/roblox/02-elem/)으로 만든 것과 똑같이 원소 테이블을 적용합니다.

`q.Mapper`로 "이 자리는 이름이 `Title`인 자식"이라고 적고, `q.Claim`이 그 자리를 실제 인스턴스로 찾아 적용합니다.

| 하려는 것 | 항목 |
|---|---|
| 있는 트리를 맡기기 | [`q.Claim(inst, desc)`](#qclaiminst-desc) |
| 자식 자리를 이름으로 적기 | [`q.Mapper "Class" (key)(props)`](#qmapper-class-keyprops) |
| 루트 자리 적기 | [`q.MapperRoot`](#qmapperroot) |

쓰는 법은 [실전 레시피 07](/how-to/07-studio-ui-binding-and-claim/)에 있습니다. `q.Claim`은 `quad-base`에 있고, `q.Mapper`는 `quad-roblox`가 설치합니다.

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
const MapFrame = q.Mapper "Frame"
const MapLabel = q.Mapper "TextLabel"
const Root = q.MapperRoot
```

---

## `q.Claim(inst, desc)`

이미 있는 인스턴스 트리를 quad가 맡고, 매퍼에 적은 원소 테이블을 적용합니다.

```luau
Claim: <T>(inst: T, desc: MapperDescriptor) -> T
```

| 인자 | 설명 |
|---|---|
| `inst` | 맡길 트리의 루트. 설치된 백엔드의 인스턴스여야 합니다. |
| `desc` | `q.Mapper "Class" (q.MapperRoot)(props)`로 만든 루트 매퍼 |

넘긴 `inst`를 타입까지 그대로 돌려줍니다.

**동작**

- 원소 테이블의 숫자 키 자리에 놓인 매퍼를 그 이름의 직계 자식으로 찾습니다. 중첩된 매퍼는 그 자식의 자식에서 찾습니다.
- 자식은 이름과 클래스로 찾습니다. 매퍼의 클래스를 상속한 클래스도 맞습니다(`IsA`).
- 원소 테이블은 `q.Elem`의 생성자와 같은 규칙으로 적용됩니다. Spread, `Modifier`, 문자 키와 숫자 키의 순서, `q.None`이 모두 같습니다.
- 안쪽 자식부터 바깥으로 적용합니다. `q.Elem`과 같은 순서입니다.
- 매퍼와 새로 만든 원소를 한 테이블에 섞어 놓아도 됩니다.
- 넘긴 원소 테이블은 그 자리에서 바뀝니다. 매퍼가 있던 숫자 키에는 찾은 인스턴스가 들어갑니다.
- 루트 인스턴스의 클래스는 루트 매퍼의 클래스와 대조하지 않습니다.
- `q.debug = true`면 자식 키가 문자열이 아니거나 루트 매퍼에 적은 키가 무시될 때 한 줄로 알려 줍니다([`q.debug`](/reference/core/01-quad-module/#qdebug)).

**지켜야 하는 것**

| 무엇 | 설명 |
|---|---|
| 한 번만 맡깁니다 | 한 인스턴스는 한 번만 맡길 수 있습니다. `q.Elem`으로 만든 것도 이미 맡겨진 것입니다. |
| 그려지는 직계 자식은 모두 매퍼로 적습니다 | 매퍼 배열의 순서가 자식의 순서입니다. 기존 트리의 순서가 다르면 맞추는 것은 쓰는 쪽 몫이고, quad는 다시 정렬하지 않습니다. |
| `PlayerGui`, `CoreGui`는 맡기지 않습니다 | 엔진과 여러 스크립트가 자식을 넣고 빼는 곳이라 맡을 수 없습니다. 맡긴 트리의 루트는 밖에서 `.Parent`를 정해도 됩니다. |

[숏핸드 키](/reference/roblox/02-elem/#숏핸드-키-넷)가 만든 `UICorner` 같은 것은 자식 자리로 세지 않습니다. 템플릿에 이미 있는 `UICorner`를 `q.Mapper "UICorner" ("UICorner")({ … })`로 적으면 보통의 숫자 키 자리입니다.

매퍼의 테이블에 놓은 [`q.PreRef`](/reference/core/07-ref/#qprereftdefault)는 quad가 그 인스턴스에 무언가를 하기 전에 채워집니다. 그때 인스턴스에는 템플릿의 자식과 프로퍼티가 이미 있습니다. `q.Elem`에서처럼 "아직 아무것도 없다"를 전제하지 않습니다.

**하면 안 되는 것**

- `Quad.NewModule()`로 만든 다른 모듈과 한 트리를 나눠 맡기지 않습니다. 맡긴 기록이 모듈마다 따로라 막히지 않습니다.
- 이미 파괴된 인스턴스를 맡기지 않습니다.
- 이름이 같은 자식이 둘인 자리를 매퍼로 적지 않습니다. 어느 쪽이 잡히는지 정해져 있지 않습니다.
- 템플릿에 있는 `UICorner`를 매퍼로 적으면서 숏핸드 키도 쓰지 않습니다. `UICorner`가 둘 생기면 둘을 같이 쓰고 있지 않은지 봅니다.
- 원소 테이블에 `Parent`를 적지 않습니다. [`q.Elem`과 같습니다](/reference/roblox/02-elem/#문자-키--프로퍼티와-이벤트).
- `Slot`으로 넣은 자식이 엉뚱한 자리에 들어가면, 매퍼로 적지 않은 그려지는 직계 자식이 남아 있지 않은지 봅니다.
- 프로퍼티를 적는 줄에서 까닭 모를 에러가 나면, 루트 인스턴스의 클래스가 루트 매퍼의 클래스와 같은지 봅니다.

**에러**

아래 에러는 아무것도 맡기 전에 납니다. 고쳐서 같은 루트에 다시 부르면 됩니다.

| 코드 | 때 |
|---|---|
| [`Quad0033`](/reference/errors/06-module-backend/#quad0033) | `inst`가 설치된 백엔드의 인스턴스가 아닐 때 |
| [`Quad0034`](/reference/errors/06-module-backend/#quad0034) | `desc`가 매퍼가 아닐 때 |
| [`Quad0027`](/reference/errors/06-module-backend/#quad0027) | 한 번 쓴 매퍼를 다시 쓸 때 |
| [`Quad0030`](/reference/errors/06-module-backend/#quad0030) | 매퍼의 원소 테이블이 테이블이 아닐 때 |
| [`Quad0028`](/reference/errors/06-module-backend/#quad0028) | 매퍼 둘이 같은 자식을 가리킬 때 |
| [`Quad0029`](/reference/errors/06-module-backend/#quad0029) | 루트나 자식이 이미 맡겨진 인스턴스일 때. 템플릿에 위젯을 꽂아 둔 경우가 그렇습니다. 그 자식은 매퍼에서 빼고 따로 다룹니다. |
| [`Quad0032`](/reference/errors/06-module-backend/#quad0032) | 그 이름의 자식이 없거나, 이름은 맞는데 매퍼의 클래스가 아닐 때 |

원소 테이블을 적용하다 나는 에러는 `q.Elem`의 생성자와 같습니다. 이때는 이미 트리를 맡은 뒤라, 같은 트리에 다시 부르면 `Quad0029`가 납니다. 새 사본으로 다시 합니다.

| 코드 | 때 |
|---|---|
| [`Quad0085`](/reference/errors/02-dispatch-bookkeeping/#quad0085) | 숫자 키가 양의 정수가 아닐 때(`[0]`, `[2.5]`, 음수) |
| [`Quad0057`](/reference/errors/02-dispatch-bookkeeping/#quad0057) | 매퍼를 `Modifier`의 필드에 넣을 때. `Modifier`를 만드는 줄에서 납니다. |
| [`Quad0076`](/reference/errors/02-dispatch-bookkeeping/#quad0076) | 매퍼를 `q.Elem`의 원소 테이블에 놓을 때. 매퍼는 `q.Claim`에만 씁니다. |

**예시**

```luau continue
-- Studio에서 만들어 둔 트리 대신
const template = Instance.new("Frame")
const titleLabel = Instance.new("TextLabel")
titleLabel.Name = "Title"
titleLabel.Parent = template

const title = q.Source("안녕")

const card = q.Claim(template, MapFrame(Root)({
	BackgroundTransparency = 0.25, -- 루트 자신의 프로퍼티
	MapLabel("Title")({ Text = title }), -- 이름이 Title인 직계 자식
}))

print(card.BackgroundTransparency, titleLabel.Text) --> 0.25 안녕
title:Set("반가워")
print(titleLabel.Text) --> 반가워
```

**더 알고 싶다면** — [실전 레시피 07](/how-to/07-studio-ui-binding-and-claim/), 까닭은 [Quadnomicon 7](/quadnomicon/07-instance-identity-and-gc-philosophy/)

---

## `q.Mapper "Class" (key)(props)`

`q.Claim`에서 "이 자리는 이 이름의 자식"이라고 적는 매퍼를 만듭니다.

```luau
Mapper: <K>(name: K & keyof<CreatableMap>) -> (key: string | MapperRoot) -> (props: MapperProps<Class>) -> MapperDescriptor
```

| 인자 | 설명 |
|---|---|
| `name` | 클래스 이름. [`q.Elem`과 같은 맵](/reference/roblox/02-elem/#클래스-맵--어떤-이름을-받는가)의 31개입니다. 그 밖의 클래스는 [`q.ForClasses`](/reference/roblox/02-elem/#qforclassesmap)의 `Mapper`를 씁니다. |
| `key` | 이 자리에 놓일 자식의 이름. 루트 자리면 [`q.MapperRoot`](#qmapperroot)입니다. |
| `props` | 그 클래스의 원소 테이블. `q.Elem`의 생성자에 넘기는 것과 같은 모양입니다. |

`MapperDescriptor`를 돌려줍니다. 한 번만 씁니다. `q.Claim`에 한 번 쓰면 다시 쓸 수 없습니다.

**동작**

- `q.Elem`과 같은 꼴에 한 단계가 더 있습니다. 클래스, `(key)`, `(props)` 순서로 받습니다.
- 원소 테이블의 숫자 키 자리에는 `q.Elem`의 생성자가 받는 것 모두와 다른 매퍼를 놓을 수 있습니다. 다른 매퍼를 놓으면 중첩 매핑입니다.
- 런타임에서는 클래스 이름이 문자열인지만 봅니다.
- 타입 없는 원본은 [`q.Raw.Mapper(className)`](/reference/core/01-quad-module/#qraw)입니다.

**하면 안 되는 것**

- 매퍼를 변수에 담아 두고 여러 번 쓰지 않습니다. 매번 새로 만드는 함수로 감쌉니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0278`](/reference/errors/07-roblox/#quad0278) | 클래스 이름이 문자열이 아닐 때 |
| [`Quad0026`](/reference/errors/06-module-backend/#quad0026) | `q.Raw.Mapper`에 문자열이 아닌 클래스 이름을 넘길 때 |

**예시**

```luau continue
local function CardMapper(text: string)
	return MapFrame(Root)({
		MapLabel("Title")({ Text = text }),
	})
end

for i = 1, 2 do
	const copy = Instance.new("Frame")
	const label = Instance.new("TextLabel")
	label.Name = "Title"
	label.Parent = copy

	q.Claim(copy, CardMapper(`항목 {i}`)) -- 매번 새 매퍼
	print(label.Text)
end
--> 항목 1
--> 항목 2
```

---

## `q.MapperRoot`

루트 매퍼의 `key` 자리에 적는 값입니다. "이름으로 찾지 말고 `q.Claim`이 받은 인스턴스 자신"이라는 뜻입니다.

```luau
MapperRoot: MapperRoot -- export type MapperRoot = { read __quadMapperRoot: true }
```

`tostring`은 `MapperRoot`입니다. 값은 [`quad-base`가 가진 센티널](/reference/core/10-lifetime-sentinels/)입니다.

**예시**

```luau continue
const frame = Instance.new("Frame")
q.Claim(frame, q.Mapper "Frame" (q.MapperRoot)({ Visible = false }))
print(frame.Visible) --> false
print(tostring(q.MapperRoot)) --> MapperRoot
```
