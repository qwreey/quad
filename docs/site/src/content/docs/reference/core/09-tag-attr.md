---
title: Tag / Attr
description: 숫자 키 값 객체 둘 — 태그 집합과 속성 그룹, AttrKey와 타입드 스칼라 슈가
---

인스턴스에 CollectionService 태그를 붙이는 `Tag`와, Attribute를 심는 `Attr`입니다. 둘 다 숫자 키 자리에 놓습니다.

| 하려는 것 | 항목 |
|---|---|
| 태그 붙이기 | [`q.Tag(...names)`](#qtagnames) |
| 태그에 이름을 더하거나 빼기 | [`tag:Added`](#tagaddednames), [`tag:Removed`](#tagremovednames), [`q.Tag.Merged`](#qtagmergedtags) |
| 태그에 이름이 있는지 보기 | [`tag:Contains`](#tagcontainsnames), [`for name in tag`](#for-name-in-tag) |
| Attribute 심기 | [`q.Attr(...)`](#qattr), [`q.StringAttr`](#qstringattrname-value), [`q.NumberAttr`](#qnumberattrname-value), [`q.BooleanAttr`](#qbooleanattrname-value) |
| Attribute 지우기 | [삭제 규칙](#삭제-규칙--none만이-지운다) |
| `Attr` 여럿 합치기 | [`q.Attr.Merged`](#qattrmerged), [`q.Attr.Overridden`](#qattroverridden) |
| `Color3`처럼 엔진 고유 타입의 Attribute | [`q.AttrKey(name)`](#qattrkeyname) |

쓰는 법은 [시작하기 05장](/getting-started/05-tag-attr/)에 있습니다.

`Tag`와 `Attr`은 바뀌지 않습니다. 더하고 합치는 메서드는 모두 새 값을 돌려줍니다.

**백엔드**

값을 만들고 합치는 것은 백엔드 없이도 됩니다. 인스턴스에 놓아 실제로 붙이거나 심을 때는 백엔드가 있어야 하고, 없으면 [`Quad0108`](/reference/errors/06-module-backend/#quad0108)이 납니다. quad-roblox는 `CollectionService`와 `SetAttribute`로 붙이고 심습니다.

이 쪽의 항목: [`q.Tag`](#qtagnames) · [`tag:Added`](#tagaddednames) · [`tag:Removed`](#tagremovednames) · [`tag:Contains`](#tagcontainsnames) · [`for name in tag`](#for-name-in-tag) · [`tag:Apply`](#tagapplyfactory) · [`q.Tag.Merged`](#qtagmergedtags) · [`q.Attr`](#qattr) · [`attr:NameMap`](#attrnamemap) · [`q.Attr.Merged`](#qattrmerged) · [`q.Attr.Overridden`](#qattroverridden) · [`q.AttrKey`](#qattrkeyname) · [`q.StringAttr`](#qstringattrname-value) · [`q.NumberAttr`](#qnumberattrname-value) · [`q.BooleanAttr`](#qbooleanattrname-value)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
-- 설정 모듈이 다시 내보내지 않는 타입(QuadTypes.None)을 쓸 때
const QuadTypes = require("@game/ReplicatedStorage/roblox_packages/quad_types")
```

---

## Tag

`Tag`는 이름의 집합입니다. 순서가 없고, 같은 이름을 두 번 적어도 하나입니다.

```luau skip
type TagNames = string | { read [number]: TagNames } | TagMarker
```

**이름 자리에 오는 것**

`q.Tag`, `:Added`, `:Removed`의 이름 자리는 규칙이 같습니다.

| 오는 것 | 뜻 |
|---|---|
| 문자열 | 그 이름 |
| 다른 `Tag` | 그 집합 전체 |
| 위 둘의 리스트 `{ ... }` | 리스트 안의 것 모두. 몇 단계든 중첩할 수 있습니다. |
| 인자 자리의 nil | 아무것도 더하지 않습니다. 뒤의 인자는 그대로 셉니다. |

**여러 자리에 놓았을 때**

- 한 인스턴스의 여러 자리에서 같은 이름을 붙이면, 마지막 자리가 물러날 때 떨어집니다.
- 같은 `Tag` 값을 두 자리에 놓아도 두 자리로 셉니다.
- 자리의 `Tag`가 바뀌면, 빠진 이름만 떼고 새로 생긴 이름만 붙입니다. 두 집합이 같으면 아무것도 하지 않습니다.

**하면 안 되는 것**

- quad 밖에서 붙인 태그와 같은 이름을 쓰지 않습니다. `Claim`으로 넘겨받은 트리나 `:Clone()` 사본에 Studio에서 붙어 있던 태그는 세지 않습니다. 그래서 마지막 자리가 물러나면 그 태그도 함께 떨어집니다.
- Studio에서 붙인 태그가 사라지거나 StyleSheet의 스타일이 빠지면, 같은 이름을 quad가 붙였다 뗐는지 확인합니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0200`](/reference/errors/05-tag-attr/#quad0200) | 이름 자리에 문자열, `Tag`, 리스트가 아닌 것이 올 때. 메타테이블이 있는 테이블도 여기 듭니다. |
| [`Quad0199`](/reference/errors/05-tag-attr/#quad0199) | 빈 문자열일 때 |
| [`Quad0202`](/reference/errors/05-tag-attr/#quad0202) | 리스트에 정수가 아닌 키가 섞였을 때 |
| [`Quad0203`](/reference/errors/05-tag-attr/#quad0203) | 리스트에 nil 구멍이 있을 때 |

---

## `q.Tag(...names)`

이름들로 새 `Tag`를 만듭니다.

```luau
Tag: setmetatable<{ Merged: (...TagMarker?) -> Tag }, { __call: (self: any, ...TagNames?) -> Tag }>
```

| 인자 | 설명 |
|---|---|
| `...names` | 문자열, `Tag`, 그것들의 리스트. 개수 제한이 없고, 섞어 써도 됩니다. nil은 건너뜁니다. |

새 `Tag`를 돌려줍니다. `q.Tag()`는 빈 집합입니다.

**동작**

- 있을 수도 없을 수도 있는 이름은 `q.Tag("Card", if even then "Even" else nil)`처럼 인자 자리에 nil을 둡니다.
- 리스트는 배열이어야 합니다. 리스트 안의 nil은 테이블이 담지 못해 뒤가 잘리므로, 구멍이 있으면 에러를 냅니다.

**하면 안 되는 것**

- 리스트가 자기 자신을 담게 하지 않습니다(`t[1] = t`). 까닭 모를 스택 오버플로가 나면 이것을 확인합니다.

**예시**

```luau
const CollectionService = game:GetService("CollectionService")

const interactive = q.Tag("clickable", "focusable")
const button = q.Elem "TextButton" {
	interactive,
	q.Tag("primary", nil, { "big" }),
	Text = "확인",
}
print(CollectionService:HasTag(button, "focusable"), CollectionService:HasTag(button, "big")) --> true true
```

**더 알고 싶다면** — [시작하기 05장](/getting-started/05-tag-attr/), [컴포넌트 경계 규약](/how-to/01-component-conventions/), [Quadnomicon Vol. 8](/quadnomicon/08-extensible-dispatch-engine/)

---

## `tag:Added(names)`

이름을 더한 새 `Tag`를 돌려줍니다.

```luau
Added: (self: Tag, names: TagNames?) -> Tag
```

| 인자 | 설명 |
|---|---|
| `names` | 더할 것 하나. 문자열, `Tag`, 리스트 가운데 하나입니다. nil이면 아무것도 더하지 않습니다. |

새 `Tag`를 돌려줍니다. 원래 `Tag`는 그대로입니다.

**동작**

- 이미 있는 이름을 더하면 아무것도 바뀌지 않습니다.
- 에러는 [Tag](#tag)의 에러 표와 같습니다.

**하면 안 되는 것**

- `if even then base:Added("Even") end`처럼 돌려받은 것을 버리지 않습니다. 아무 일도 하지 않고, 타입 검사도 잡지 못합니다. 조건은 `base:Added(if even then "Even" else nil)`처럼 인자 안에 씁니다.

**예시**

```luau
const base = q.Tag("card")
const selected = base:Added("selected")
const both = base:Added({ "selected", "hovered" })
print(base:Contains("selected"), selected:Contains("selected")) --> false true
print(both:Contains("selected", "hovered")) --> true
```

---

## `tag:Removed(names)`

이름을 뺀 새 `Tag`를 돌려줍니다.

```luau
Removed: (self: Tag, names: TagNames?) -> Tag
```

| 인자 | 설명 |
|---|---|
| `names` | 뺄 것 하나. `:Added`와 같은 것을 받습니다. |

새 `Tag`를 돌려줍니다.

**동작**

- 없는 이름을 빼거나 nil을 넘기면 아무것도 바뀌지 않습니다.
- 이름이 아닌 것을 넘기면 `:Added`와 같은 에러가 납니다.
- 이어 부르면 왼쪽부터 적용합니다. `base:Added(if a then "A" else nil):Removed(if b then "B" else nil)`

**예시**

```luau
const tag = q.Tag("card", "selected")
const plain = tag:Removed("selected"):Removed("missing")
print(plain:Contains("card"), plain:Contains("selected")) --> true false
```

---

## `tag:Contains(...names)`

넘긴 이름이 모두 있으면 `true`입니다.

```luau
Contains: (self: Tag, ...string) -> boolean
```

| 인자 | 설명 |
|---|---|
| `...names` | 확인할 이름들. 문자열만 받습니다. |

**동작**

- 이름을 하나도 넘기지 않으면 `true`입니다. 펼쳐 넘긴 목록이 비었을 때를 위한 것입니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0205`](/reference/errors/05-tag-attr/#quad0205) | 문자열이 아닌 인자가 있을 때. nil도 여기 듭니다. |

**예시**

```luau
const tag = q.Tag("card", "selected")
print(tag:Contains("card")) --> true
print(tag:Contains("card", "selected")) --> true
print(tag:Contains("card", "missing")) --> false
```

---

## `for name in tag`

`for`로 이름을 하나씩 돕니다.

```luau skip
export type Tag = setmetatable<{ …메서드… }, { __iter: TagIter }>
```

**동작**

- 반복 변수는 `(이름, true)`입니다.
- 순서는 정해져 있지 않습니다.

**하면 안 되는 것**

- `pairs(tag)`나 `next(tag)`로 돌지 않습니다. 이름 대신 `Tag`의 안쪽 필드가 나옵니다. `for name in tag do`로 돕니다.

**예시**

```luau
const tag = q.Tag("a", "b")
local count = 0
for name in tag do
	count += 1
end
print(count) --> 2
```

---

## `tag:Apply(factory)`

`factory(tag)`를 부르고 그 결과를 돌려줍니다.

```luau
Apply: <U>(self: Tag, factory: (Tag) -> U) -> U
```

| 인자 | 설명 |
|---|---|
| `factory` | `Tag`를 받는 함수 |

`factory`가 돌려준 것을 돌려줍니다. `factory(tag)`와 같습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0206`](/reference/errors/05-tag-attr/#quad0206) | `factory`가 함수가 아닐 때 |

**예시**

```luau
local function withFocus(t: QuadTypes.Tag): QuadTypes.Tag
	return t:Added("focusable")
end

const tag = q.Tag("card"):Apply(withFocus)
print(tag:Contains("focusable")) --> true
```

---

## `q.Tag.Merged(...tags)`

`Tag`들의 이름을 모두 합친 새 `Tag`를 만듭니다.

```luau
Merged: (...TagMarker?) -> Tag
```

| 인자 | 설명 |
|---|---|
| `...tags` | 합칠 `Tag`들. nil은 건너뜁니다. |

새 `Tag`를 돌려줍니다. 결과는 `q.Tag(tag1, tag2, ...)`와 같습니다. 문자열이나 리스트를 섞지 못한다는 것만 다릅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0207`](/reference/errors/05-tag-attr/#quad0207) | `Tag`가 아닌 인자가 있을 때 |

**예시**

```luau
const a = q.Tag("x")
const b = q.Tag("y")
const merged = q.Tag.Merged(a, b)
print(merged:Contains("x", "y")) --> true
```

---

## Attr

`Attr`은 이름과 값을 묶은 것입니다. 숫자 키 자리에 놓으면 인스턴스에 그 이름의 Attribute를 심습니다.

```luau skip
type Attr = {
	read __quadAttr: true,
	read NameMap: (self: Attr) -> { [string]: any },
}
```

**값 자리에 오는 것**

| 값 | 뜻 |
|---|---|
| 문자열, 숫자, 불리언 같은 원시값 | 그 값을 심습니다. |
| `State<T>`, `Source<T>` | 값을 따라 바뀝니다. |
| `q.None` | 그 Attribute를 지웁니다. |

함수와 테이블은 만들 때 에러를 냅니다. `q.Attr(store)`로 넘긴 `Store`의 필드에 함수나 테이블이 있어도 같습니다.

**하면 안 되는 것**

- `State`의 값이 테이블이 되게 하지 않습니다. 만들 때는 모르고, 심을 때 번호 없는 에러가 납니다. Attribute에 묶을 `State`에는 원시값만 담습니다.
- 한 인스턴스의 두 자리에 같은 `Attr` 값을 놓지 않습니다([`Quad0016`](/reference/errors/05-tag-attr/#quad0016)).
- 한 인스턴스의 두 자리에서 같은 이름의 Attribute를 심지 않습니다. 한 Attribute의 주인은 하나입니다([`Quad0002`](/reference/errors/05-tag-attr/#quad0002)).

---

## 삭제 규칙 — `None`만이 지운다

| 한 일 | 결과 |
|---|---|
| 값을 `q.None`으로 둠 | 그 Attribute가 지워집니다. |
| 묶은 `State`의 값이 `q.None`이 됨 | 지워집니다. |
| 묶은 `State`의 값이 nil이 됨 | 지워집니다. |
| 자리의 `Attr`을 다른 것으로 바꿈 | 옛 Attribute가 그대로 남습니다. |

**하면 안 되는 것**

- 자리에서 `Attr`을 빼거나 바꾸는 것으로 지우려 하지 않습니다. 지우려면 값을 `q.None`으로 보냅니다.
- 테이블에 nil을 적어 지우려 하지 않습니다. `q.Attr({ A = nil, B = 1 })`은 에러 없이 `{ B = 1 }`이 됩니다. 테이블에서 지우는 법은 `q.None`뿐입니다.

`q.StringAttr("A", nil)` 같은 타입드 슈거는 nil을 [`Quad0014`](/reference/errors/05-tag-attr/#quad0014)로 막습니다.

**예시**

```luau
const hp = q.Source<<number | QuadTypes.None>>(100)
const stats = q.Elem "Frame" {
	q.Attr({ Hp = hp, Name = "hero" }),
}
print(stats:GetAttribute("Hp")) --> 100

hp:Set(q.None)
print(stats:GetAttribute("Hp")) --> nil
```

---

## `q.Attr(...)`

이름과 값의 묶음을 하나로 합쳐 새 `Attr`을 만듭니다.

```luau
__call: (self: any, ...any) -> Attr
```

| 인자 | 설명 |
|---|---|
| `...` | `Store`, `Attr`, 평범한 테이블. 몇 개든 섞어 넘깁니다. |

새 `Attr`을 돌려줍니다.

**넘긴 것에 따라**

| 넘긴 것 | 들어가는 것 |
|---|---|
| `Store` | 부른 그때 그 `Store`에 있는 필드 모두. 값은 각 필드의 `Source`입니다. |
| `Attr` | 그 `Attr`의 이름과 값 |
| 메타테이블이 없는 테이블 | `{ [이름] = 값 }` 그대로 |

**동작**

- 이름이 겹치면 뒤의 것이 이깁니다. 겹칠 때 에러를 내려면 [`q.Attr.Merged`](#qattrmerged)를 씁니다.
- `Store`는 부른 그때의 모습을 담습니다. 그 뒤 `:Of`로 생긴 필드나, 다른 `Source`로 바꿔 넣은 필드는 따라가지 않습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0010`](/reference/errors/05-tag-attr/#quad0010) | `Store`, `Attr`, 평범한 테이블이 아닌 것을 넘길 때 |
| [`Quad0001`](/reference/errors/05-tag-attr/#quad0001) | 이름이 빈 문자열이거나, 테이블의 키가 문자열이 아닐 때 |
| [`Quad0007`](/reference/errors/05-tag-attr/#quad0007) | 값이 함수일 때 |
| [`Quad0008`](/reference/errors/05-tag-attr/#quad0008) | 값이 `State`도 `q.None`도 아닌 테이블일 때 |
| [`Quad0016`](/reference/errors/05-tag-attr/#quad0016) | 한 인스턴스의 두 자리에 같은 `Attr` 값을 놓을 때 |

**예시**

```luau
const hp = q.Source(100)
const stats = q.Elem "Frame" {
	q.Attr({ Hp = hp, Name = "hero" }, { Name = "villain" }),
}
print(stats:GetAttribute("Name")) --> villain

hp:Set(80)
print(stats:GetAttribute("Hp")) --> 80
```

**더 알고 싶다면** — [시작하기 05장](/getting-started/05-tag-attr/), [Quadnomicon Vol. 8](/quadnomicon/08-extensible-dispatch-engine/)

---

## `attr:NameMap()`

합쳐진 이름과 값을 테이블로 돌려줍니다. 합친 결과를 확인하거나 테스트할 때 씁니다.

```luau
NameMap: (self: Attr) -> { [string]: any }
```

바꿀 수 없는 테이블을 돌려줍니다. 값은 넣은 그대로입니다. `Source`는 `Source`로, `q.None`은 `q.None`으로 나옵니다.

**예시**

```luau
const attr = q.Attr({ A = 1, B = q.Source("x"), C = q.None })
const map = attr:NameMap()
print(map.A) --> 1
print(q.isSource(map.B), map.C == q.None) --> true true
```

---

## `q.Attr.Merged(...)`

`Attr`들을 합칩니다. 이름이 겹치면 에러를 냅니다.

```luau
Merged: (...AttrMarker) -> Attr
```

| 인자 | 설명 |
|---|---|
| `...` | 합칠 `Attr`들 |

새 `Attr`을 돌려줍니다. 두 곳이 같은 Attribute를 심으려는 실수를 막을 때 씁니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0011`](/reference/errors/05-tag-attr/#quad0011) | `Attr`가 아닌 인자가 있을 때 |
| [`Quad0004`](/reference/errors/05-tag-attr/#quad0004) | 이름이 겹칠 때 |

**예시**

```luau
const a = q.Attr({ Kind = "card" })
const b = q.Attr({ Size = 1 })
const merged = q.Attr.Merged(a, b)
print(merged:NameMap().Kind, merged:NameMap().Size) --> card 1
```

---

## `q.Attr.Overridden(...)`

`Attr`들을 합칩니다. 이름이 겹치면 뒤의 것이 이깁니다.

```luau
Overridden: (...AttrMarker) -> Attr
```

| 인자 | 설명 |
|---|---|
| `...` | 합칠 `Attr`들 |

새 `Attr`을 돌려줍니다. `q.Attr(...)`과 같고, `Attr`만 받는다는 것만 다릅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0012`](/reference/errors/05-tag-attr/#quad0012) | `Attr`가 아닌 인자가 있을 때 |

**예시**

```luau
const theme = q.Attr({ Accent = "blue", Size = 1 })
const override = q.Attr({ Accent = "red" })
const final = q.Attr.Overridden(theme, override)
print(final:NameMap().Accent) --> red
```

---

## `q.AttrKey(name)`

Attribute 하나를 문자 키 자리에서 심을 때 쓰는 키를 만듭니다. `q.Elem "Frame" { [q.AttrKey("Hp")] = 100 }`처럼 씁니다.

```luau
AttrKey: (name: string) -> AttrKeyObject

type AttrKeyObject = { read Name: string }
```

| 인자 | 설명 |
|---|---|
| `name` | Attribute 이름. 빈 문자열은 받지 않습니다. |

그 이름의 키를 돌려줍니다.

**동작**

- 값의 타입을 검사하지 않습니다. 검사는 백엔드가 심을 때 합니다.
- 그래서 `q.StringAttr` 같은 슈거가 덮지 못하는 `Color3`, `UDim2`, `Instance` 같은 엔진 고유 타입의 자리입니다.
- 키를 붙잡고 있는 동안은 `q.AttrKey("Hp") == q.AttrKey("Hp")`입니다.
- 값을 `q.None`으로 두면 그 Attribute를 지웁니다.

**하면 안 되는 것**

- 한 인스턴스의 같은 이름을 서로 다른 키나 `Attr`이 함께 심지 않습니다([`Quad0002`](/reference/errors/05-tag-attr/#quad0002)). 이 에러가 난 뒤의 상태에 기대지 않습니다.
- `State<Attr>`를 꽂은 두 자리 사이에서 같은 이름을 옮길 때, 한 번의 `:Set`으로 옮기지 않습니다. 놓는 쪽을 먼저 비우고, 다음 `:Set`에서 받는 쪽에 놓습니다.

**`--!strict`에서**

`{ [q.AttrKey("Hp")] = v }` 꼴은 실행은 되지만 신 솔버가 키와 값 모두에 타입 에러를 냅니다. strict 모듈에서는 숫자 키 자리에 놓는 [`q.Attr`](#qattr)이나 [`q.StringAttr`](#qstringattrname-value) 계열을 씁니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0001`](/reference/errors/05-tag-attr/#quad0001) | `name`이 빈 문자열이거나 문자열이 아닐 때 |
| [`Quad0002`](/reference/errors/05-tag-attr/#quad0002) | 한 인스턴스의 같은 이름을 다른 주인이 이미 심었을 때 |

**예시**

```luau no-run
const marker = q.Elem "Frame" {
	[q.AttrKey("SpawnColor")] = Color3.new(1, 0, 0), -- 타입 에러: strict에서는 이 꼴이 걸린다
}
```

---

## `q.StringAttr(name, value)`

문자열 Attribute 하나를 심는 `Attr`을 만듭니다.

```luau
StringAttr: AttrSugar<string>

type AttrSugar<T> = (name: string, value: T | StateMarker<(T | None)?> | None) -> Attr
```

| 인자 | 설명 |
|---|---|
| `name` | Attribute 이름. 빈 문자열은 받지 않습니다. |
| `value` | 문자열, `State<string>`, `q.None`. `State`의 값이 nil이나 `q.None`이 되면 지웁니다. nil은 받지 않습니다. |

이름 하나뿐인 `Attr`을 돌려줍니다. `q.Attr({ [name] = value })`와 같고, 만들 때 값의 타입을 검사한다는 것만 다릅니다.

숫자 키 자리에 놓으므로 `--!strict`에서도 타입이 맞습니다. `q.AttrKey`의 문자 키 꼴 대신 씁니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0001`](/reference/errors/05-tag-attr/#quad0001) | `name`이 빈 문자열이거나 문자열이 아닐 때 |
| [`Quad0014`](/reference/errors/05-tag-attr/#quad0014) | `value`가 nil일 때. 지우려면 `q.None`을 씁니다. |
| [`Quad0015`](/reference/errors/05-tag-attr/#quad0015) | `value`가 문자열도 `State`도 `q.None`도 아닐 때 |

**예시**

```luau
const label = q.Source("hero")
const card = q.Elem "Frame" {
	q.StringAttr("Label", label),
	q.StringAttr("Kind", "unit"),
}
label:Set("villain")
print(card:GetAttribute("Label"), card:GetAttribute("Kind")) --> villain unit
```

---

## `q.NumberAttr(name, value)`

숫자 Attribute 하나를 심는 `Attr`을 만듭니다.

```luau
NumberAttr: AttrSugar<number>
```

값의 타입이 `number`인 것 말고는 [`q.StringAttr`](#qstringattrname-value)와 같습니다. 에러도 같습니다.

**예시**

```luau
const hp = q.Source(100)
const unit = q.Elem "Frame" { q.NumberAttr("Hp", hp) }
hp:Set(80)
print(unit:GetAttribute("Hp")) --> 80
```

---

## `q.BooleanAttr(name, value)`

불리언 Attribute 하나를 심는 `Attr`을 만듭니다.

```luau
BooleanAttr: AttrSugar<boolean>
```

값의 타입이 `boolean`인 것 말고는 [`q.StringAttr`](#qstringattrname-value)와 같습니다. 에러도 같습니다.

**예시**

```luau
const unit = q.Elem "Frame" { q.BooleanAttr("Friendly", true) }
print(unit:GetAttribute("Friendly")) --> true
```
