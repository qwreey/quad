---
title: "에러 코드 — Tag·Attr"
description: "Tag/Attr/AttrKey/타입드 Attr가 던지는 에러"
---
항목마다 메시지 원문과 나는 때, 고치는 법을 적습니다. 메시지의 `{…}`는 실제 값이 들어갈 자리입니다. 번호로 찾으려면 [색인](/reference/errors/00-index/)을 봅니다.


### Quad0001

```
AttrKey: name must be a non-empty string
{ctx}: attribute name cannot be empty
{ctx}: plain-table keys must be non-empty strings
{fnName}: name must be a non-empty string
```

속성 이름에 비어 있지 않은 문자열이 아닌 것을 썼습니다.

**이럴 때 납니다**

| 메시지 | 때 |
|---|---|
| `AttrKey: …` | `q.AttrKey(name)`의 `name`이 문자열이 아니거나 빈 문자열일 때 |
| `{ctx}: attribute name cannot be empty` | `q.Attr(...)`에 넘긴 `Store`의 이름 중에 빈 문자열이 있을 때 |
| `{ctx}: plain-table keys …` | `q.Attr(...)`에 넘긴 평범한 테이블의 키 중에 문자열이 아니거나 빈 문자열인 것이 있을 때 |
| `{fnName}: …` | `q.StringAttr`, `q.NumberAttr`, `q.BooleanAttr`의 `name`이 문자열이 아니거나 빈 문자열일 때 |

`{ctx}`에는 부른 자리 이름 `Attr`가, `{fnName}`에는 부른 함수 이름이 들어갑니다.

`Store`의 생성자와 `:Of`는 빈 이름을 [`Quad0193`](/reference/errors/01-core-reactive/#quad0193)으로 먼저 막습니다. `store[""] = q.Source(2)`처럼 필드를 직접 대입한 `Store`를 `q.Attr`에 넘기면 이 에러가 납니다.

**고치려면**

- 이름과 평범한 테이블의 키를 비어 있지 않은 문자열로 씁니다.
- `Store`의 필드는 직접 대입하지 않습니다. 생성자나 `store:Of(name)`으로 만듭니다.

관련 항목: [`q.AttrKey(name)`](/reference/core/09-tag-attr/#qattrkeyname) · [`q.Attr(...)`](/reference/core/09-tag-attr/#qattr) · [`q.StringAttr(name, value)`](/reference/core/09-tag-attr/#qstringattrname-value)

### Quad0002

```
AttrKey: attribute "{k.Name}" is already bound by another owner
```

한 인스턴스의 같은 속성 이름을 두 곳에서 동시에 놓았습니다.

**이럴 때 납니다**

- 같은 이름을 가진 그룹 `q.Attr(...)` 둘을 한 인스턴스에 놓을 때. `{ q.Attr({ Hp = 5 }), q.Attr({ Hp = 9 }) }`가 그렇습니다.
- 그룹 `q.Attr`과 `[q.AttrKey("Hp")] = …`를 한 인스턴스에 함께 놓을 때
- 먼저 그 이름을 차지한 쪽이 자리에서 물러나기 전에, 다른 쪽이 같은 이름에 값을 놓을 때
- 엔진이 그 이름의 쓰기를 한 번 거부한 뒤, 같은 이름을 다시 놓을 때

그룹은 이름마다 자기 키를 씁니다. 그래서 `AttrKey`를 직접 쓰지 않았어도 메시지는 `AttrKey`를 말할 수 있습니다.

같은 이름의 `q.AttrKey(name)`는 그 키를 쥐고 있는 동안 같은 객체가 나오므로, 키 하나를 여러 번 불러서는 이 에러가 나지 않습니다.

**고치려면**

- 한 인스턴스에서 속성 이름 하나는 한 곳에서만 놓습니다.
- 그룹 여럿이 같은 이름을 가지면 `q.Attr.Overridden(...)`으로 하나로 합쳐 놓습니다. 뒤 인자가 이깁니다.
- 또는 먼저 것을 그 자리에서 물린 뒤, 다음 `:Set`에서 다시 놓습니다.
그 인스턴스에서 그룹의 다른 속성까지 바뀌지 않으면, 앞서 이 에러가 났는지 봅니다.

엔진이 `SetAttribute`를 거부한 뒤에도 같은 메시지가 날 수 있습니다. 값을 고쳐 다시 놓아도 이 메시지가 나면, 엔진이 그 값의 타입과 이름을 받는지 확인합니다.

관련 항목: [`q.AttrKey(name)`](/reference/core/09-tag-attr/#qattrkeyname)

### Quad0004

```
{ctx}: attribute name "{name}" appears more than once
```

`q.Attr.Merged`로 합치는 값들이 같은 속성 이름을 함께 가집니다.

**이럴 때 납니다**

- `q.Attr.Merged(...)`에 넘긴 `Attr` 값 여럿이 같은 속성 이름을 가질 때

**고치려면**

- 이름이 겹치지 않게 합니다.
- 겹쳐도 되면 [`q.Attr.Overridden`](/reference/core/09-tag-attr/#qattroverridden)을 씁니다.

관련 항목: [`q.Attr.Merged(...)`](/reference/core/09-tag-attr/#qattrmerged)

### Quad0007

```
{ctx}: attribute "{name}" cannot be a function - attribute values are raw values or State
```

속성 값 자리에 함수를 놓았습니다.

**이럴 때 납니다**

- `q.Attr`에 넘긴 평범한 테이블의 값 자리에 함수를 둘 때
- `q.Attr(store)`로 넘긴 `Store`의 필드에 함수를 직접 넣었을 때

속성 값은 원시 값이거나 `State`, `q.None`이어야 합니다.

**고치려면**

- 함수 대신 값 자체나 `State`를 넘깁니다.

관련 항목: [`q.Attr(...)`](/reference/core/09-tag-attr/#qattr)

### Quad0008

```
{ctx}: attribute "{name}" cannot be a table - attribute values are raw values, None or State (got {typeof(v)})
```

속성 값 자리에 `q.None`도 `State`도 아닌 테이블을 놓았습니다.

**이럴 때 납니다**

- `q.Attr`에 넘긴 평범한 테이블의 값 자리에 다른 테이블을 둘 때
- `q.Attr(store)`로 넘긴 `Store`의 필드에 그런 테이블을 직접 넣었을 때
- `Slot`, `Ref`, `Tween`, `Modifier` 같은 값을 둘 때

엔진은 그런 테이블을 속성 값으로 저장할 수 없습니다.

**고치려면**

- 원시 값이나 `State`, `q.None`만 값 자리에 둡니다.

관련 항목: [`q.Attr(...)`](/reference/core/09-tag-attr/#qattr)

### Quad0010

```
{ctx}: arguments must be Stores, Attr values or plain tables
```

`q.Attr`에 받지 않는 종류의 인자를 넘겼습니다.

**이럴 때 납니다**

- `q.Attr(...)`의 인자가 `Store`도, `Attr` 값도, 평범한 테이블도 아닐 때

**고치려면**

- 인자를 그 세 종류 중 하나로 바꿉니다.

관련 항목: [`q.Attr(...)`](/reference/core/09-tag-attr/#qattr)

### Quad0011

```
Attr.Merged: arguments must be Attr values
```

`q.Attr.Merged`에 `Attr` 값이 아닌 인자를 넘겼습니다.

**이럴 때 납니다**

- `q.Attr.Merged(...)`의 인자 중에 `Attr` 값이 아닌 것이 있을 때

**고치려면**

- 모든 인자를 `q.Attr(...)`로 만든 값으로 바꿉니다.

관련 항목: [`q.Attr.Merged(...)`](/reference/core/09-tag-attr/#qattrmerged)

### Quad0012

```
Attr.Overridden: arguments must be Attr values
```

`q.Attr.Overridden`에 `Attr` 값이 아닌 인자를 넘겼습니다.

**이럴 때 납니다**

- `q.Attr.Overridden(...)`의 인자 중에 `Attr` 값이 아닌 것이 있을 때

**고치려면**

- 모든 인자를 `Attr` 값으로 바꿉니다.

관련 항목: [`q.Attr.Overridden(...)`](/reference/core/09-tag-attr/#qattroverridden)

### Quad0014

```
{fnName}: value of "{name}" must not be nil - use None to delete
```

타입이 정해진 Attr 함수의 값 자리에 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `q.StringAttr`, `q.NumberAttr`, `q.BooleanAttr`의 값 자리에 리터럴 `nil`을 넘길 때

평범한 테이블은 `nil`을 담을 수 없어서, 그대로 두면 항목이 소리 없이 사라집니다. 이 에러가 그것을 막습니다.

**고치려면**

- 지우려는 뜻이면 `nil` 대신 `q.None`을 씁니다.

관련 항목: [`q.StringAttr(name, value)`](/reference/core/09-tag-attr/#qstringattrname-value)

### Quad0015

```
{fnName}: value of "{name}" must be a {luaType}, State or None (got {typeof(value)})
```

타입이 정해진 Attr 함수에 그 타입이 아닌 값을 넘겼습니다.

**이럴 때 납니다**

- `q.StringAttr`, `q.NumberAttr`, `q.BooleanAttr`의 값이 `State`도 `q.None`도 아니면서, 그 함수의 원시 타입과 다를 때. `StringAttr`이면 원시 타입은 `string`입니다.

**고치려면**

- 값의 타입을 맞춥니다.
- 또는 `State`나 `q.None`으로 넘깁니다.

관련 항목: [`q.StringAttr(name, value)`](/reference/core/09-tag-attr/#qstringattrname-value)

### Quad0016

```
Attr: the same group value is placed at two positions of this instance
```

같은 `Attr` 그룹 값을 한 인스턴스의 두 자리에 놓았습니다.

**이럴 때 납니다**

- 같은 `Attr` 그룹 값 객체를 한 인스턴스의 서로 다른 두 자리에 동시에 놓을 때

**고치려면**

- 그 그룹은 한 자리에만 놓습니다.
- 자리마다 새 `q.Attr(...)`를 만들어 놓지 않습니다. 같은 이름을 두 그룹이 갖게 되어 곧바로 [`Quad0002`](#quad0002)가 납니다.

관련 항목: [`q.Attr(...)`](/reference/core/09-tag-attr/#qattr)

### Quad0199

```
Tag: names must be strings - an empty string is not a tag name
```

태그 이름으로 빈 문자열을 넘겼습니다.

**이럴 때 납니다**

- `q.Tag(...)`의 이름 자리에 `""`을 넘길 때
- `tag:Added`나 `tag:Removed`의 이름 자리에 `""`을 넘길 때

**고치려면**

- 비어 있지 않은 이름을 씁니다.

관련 항목: [Tag](/reference/core/09-tag-attr/#tag)

### Quad0200

```
Tag: names must be strings, Tags, or a plain {...} list of those (got an AttrKey/Mapper descriptor)
Tag: names must be strings, Tags, or a plain {...} list of those (got {typeof(v)})
Tag: names must be strings, Tags, or a plain {...} list of those (got a table with a metatable)
```

태그 이름 자리에 문자열도, `Tag`도, 평범한 리스트도 아닌 것을 넘겼습니다.

**이럴 때 납니다**

| 메시지의 꼬리 | 때 |
|---|---|
| `got an AttrKey/Mapper descriptor` | `AttrKey`나 `Mapper` 같은 값을 넘길 때 |
| `got {typeof(v)}` | 숫자, 불리언처럼 테이블이 아닌 값을 넘길 때 |
| `got a table with a metatable` | 메타테이블이 달린 테이블을 넘길 때 |

메타테이블이 달린 테이블에는 `State`나 `Attr` 같은 quad 값도 듭니다. `q.Tag(state)`도 이 에러입니다.

`q.None`도 메타테이블이 달린 테이블입니다. `q.Tag(q.None)`과 `tag:Added(q.None)`도 이 에러이고, 이름이 없다는 뜻으로는 `nil`을 씁니다.

`q.Tag(...)`를 부르는 꼴은 타입 검사가 없어서 `--!strict`에서도 잡히지 않습니다.

**고치려면**

- 문자열, `Tag`, 또는 그것들의 평범한 `{...}` 리스트를 넘깁니다. 평범한 리스트는 메타테이블이 없는 테이블입니다.
- `State`를 따라가는 태그를 만들려면 문자열로 바꾸지 않습니다. `state:Compute(function(v) return q.Tag(v) end)`를 숫자 키 자리에 놓습니다.

관련 항목: [`q.Tag(...names)`](/reference/core/09-tag-attr/#qtagnames)

### Quad0202

```
Tag: names must be strings, Tags, or a plain {...} list of those - a name list is an array, not a hash table
```

태그 이름 리스트로 배열이 아닌 테이블을 넘겼습니다.

**이럴 때 납니다**

- 이름 리스트에 정수가 아니거나 1보다 작은 키가 있을 때

**고치려면**

- 1부터 이어지는 정수 키를 가진 배열로 넘깁니다.

관련 항목: [`q.Tag(...names)`](/reference/core/09-tag-attr/#qtagnames)

### Quad0203

```
Tag: names must be strings, Tags, or a plain {...} list of those - a name list cannot have nil holes
```

태그 이름 리스트 중간에 빈 칸이 있습니다.

**이럴 때 납니다**

- 이름 리스트 중간에 `nil`이 있을 때. 항목 수와 가장 큰 인덱스가 다르면 그렇습니다.

**고치려면**

- 그 자리를 빼거나 실제 값을 채웁니다.

관련 항목: [`q.Tag(...names)`](/reference/core/09-tag-attr/#qtagnames)

### Quad0205

```
Tag:Contains: names must be strings (got {typeof(name)} at argument {i})
```

`tag:Contains`에 문자열이 아닌 이름을 넘겼습니다.

**이럴 때 납니다**

- `tag:Contains(...names)`의 인자 중 하나가 문자열이 아닐 때
- 인자 중 하나가 `nil`일 때

**고치려면**

- 검사할 이름을 모두 문자열로 넘깁니다.

관련 항목: [`tag:Contains(...names)`](/reference/core/09-tag-attr/#tagcontainsnames)

### Quad0206

```
Tag: Apply factory must be a function (got {typeof(factory)})
```

`tag:Apply`에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `tag:Apply(factory)`의 `factory`가 함수가 아닐 때

**고치려면**

- 함수를 넘깁니다.

관련 항목: [`tag:Apply(factory)`](/reference/core/09-tag-attr/#tagapplyfactory)

### Quad0207

```
Tag.Merged: arguments must be Tag values
```

`q.Tag.Merged`에 `Tag`가 아닌 값을 넘겼습니다.

**이럴 때 납니다**

- `q.Tag.Merged(...tags)`의 인자 중에 `nil`도 `Tag`도 아닌 값이 있을 때

`q.Tag.Merged`는 `Tag`만 받습니다.

**고치려면**

- `Tag` 값만 넘깁니다.
- 문자열이나 리스트를 섞으려면 `q.Tag(...)`를 씁니다.

관련 항목: [`q.Tag.Merged(...tags)`](/reference/core/09-tag-attr/#qtagmergedtags)

### 폐기된 번호

업데이트로 폐기되어 더는 나오지 않는 에러 번호입니다. 옛 번호를 만났다면 아래 목록에서 지금 쓰는 번호를 찾습니다.

<details>
<summary>폐기된 번호 목록</summary>

- <a id="quad0003"></a>**Quad0003** — 4.0.0부터 같은 실수는 [`Quad0001`](#quad0001)입니다. 옛 문구: `{ctx}: attribute name cannot be empty`
- <a id="quad0005"></a>**Quad0005** — 4.0.0부터 같은 실수는 [`Quad0004`](#quad0004)입니다. 옛 문구: `Attr.Merged: attribute name "{name}" appears more than once`
- <a id="quad0006"></a>**Quad0006** — 4.0.0부터 같은 실수는 [`Quad0001`](#quad0001)입니다. 옛 문구: `{ctx}: plain-table keys must be non-empty strings`
- <a id="quad0009"></a>**Quad0009** — 4.0.0부터 같은 실수는 [`Quad0004`](#quad0004)입니다. 옛 문구: `{ctx}: attribute name "{name}" appears more than once`
- <a id="quad0013"></a>**Quad0013** — 4.0.0부터 같은 실수는 [`Quad0001`](#quad0001)입니다. 옛 문구: `{fnName}: name must be a non-empty string`
- <a id="quad0201"></a>**Quad0201** — 이제 던지지 않습니다. 이름 리스트의 중첩 깊이에는 한도가 없습니다. `t[1] = t`처럼 리스트가 자기 자신을 담게 하지 않습니다. 까닭 모를 스택 오버플로가 quad 안쪽 줄에서 나면, 이름 리스트가 자기 자신을 담고 있지 않은지 봅니다. 이 번호는 다른 에러에 다시 쓰지 않습니다. 참고: [`q.Tag(...names)`](/reference/core/09-tag-attr/#qtagnames). 옛 문구: `Tag: names must be strings, Tags, or a plain {...} list of those - this list nests deeper than 64 levels (does it contain itself?)`
- <a id="quad0204"></a>**Quad0204** — 4.0.0부터 같은 실수는 [`Quad0200`](#quad0200)입니다. 옛 문구: `Tag: names must be strings, Tags, or a plain {...} list of those (got {typeof(v)})`
- <a id="quad0237"></a>**Quad0237** — 4.0.0부터 같은 실수는 [`Quad0200`](#quad0200)입니다. 옛 문구: `Tag: names must be strings, Tags, or a plain {...} list of those (got a table with a metatable)`

</details>
