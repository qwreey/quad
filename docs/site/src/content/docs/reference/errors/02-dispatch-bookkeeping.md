---
title: "에러 코드 — 디스패치와 장부"
description: "Dispatch/Bookkeeping/Modifier/None/핸들러 계약이 던지는 에러"
---
항목마다 메시지 원문, 무엇을 했는지 한 줄, 나는 때, 고치는 법을 적습니다. 메시지의 `{…}`에는 실제 값이 들어갑니다.

번호로 찾으려면 [색인](/reference/errors/00-index/)을 봅니다.


### Quad0019

```
Bookkeeping.{fnName}: position must be a positive integer (got {tostring(i)})
```

`q.Bookkeeping`의 함수에 양의 정수가 아닌 위치를 넘겼습니다.

**이럴 때 납니다**

- `setLength`, `setOffsetSource`, `setEmpty`, `getOffsetAt`처럼 위치(`i`나 `at`)를 받는 함수에 양의 정수가 아닌 값을 넘길 때. 메시지의 `{fnName}`은 부른 함수의 이름입니다.

**고치려면**

- 1부터 세는 정수를 넘깁니다.

관련 항목: [Length/Offset 부기](/reference/extend/02-dispatch-handler-contract/#lengthoffset-부기)

### Quad0020

```
Bookkeeping.{fnName}: ownerKey must not be nil
Bookkeeping.claimOwnerAt: inst (ownerKey) must not be nil
Bookkeeping.releaseOwner: ownerKey must not be nil
```

`q.Bookkeeping`의 함수에 주인으로 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `getBookkeeping`, `getOffsetAt`, `setLength`, `setOffsetSource`, `setEmpty`의 `ownerKey`가 `nil`일 때. 메시지의 `{fnName}`은 부른 함수의 이름입니다.
- `claimOwnerAt`의 `inst`가 `nil`일 때
- `releaseOwner`의 `ownerKey`가 `nil`일 때

`ownerKey`는 그 자리들의 주인입니다. 인스턴스이거나 Slot입니다.

**고치려면**

- 실제 주인을 넘깁니다.

관련 항목: [Length/Offset 부기](/reference/extend/02-dispatch-handler-contract/#lengthoffset-부기)

### Quad0021

```
Bookkeeping.{fnName}: length must be a non-negative integer (got {tostring(n)})
```

`q.Bookkeeping.setLength`에 0 이상의 정수가 아닌 길이를 줬습니다.

**이럴 때 납니다**

- `len`이 상수이고, 음수나 소수이거나 숫자가 아닐 때
- `len`이 `State`이고, 등록할 때의 지금 값이 그럴 때. 에러는 그 `setLength` 줄에서 나고, 부기에는 아무것도 적히지 않습니다.
- `len`으로 준 `State`가 나중에 그런 값을 내놓을 때. 에러는 그 `:Set` 줄에서 납니다.

**고치려면**

- 0 이상의 정수를 씁니다.

관련 항목: [`q.Bookkeeping.setLength(ownerKey, i, len, anchor, element)`](/reference/extend/02-dispatch-handler-contract/#qbookkeepingsetlengthownerkey-i-len-anchor-element)

### Quad0022

```
Bookkeeping.getOffsetAt: position {at} is past N+1 (N = {last}, at most {last + 1} may be queried) - or a leaf handler skipped its position registration: position {i} is not registered
```

`q.Bookkeeping.getOffsetAt`으로 등록된 범위 밖의 위치를 물었습니다.

**이럴 때 납니다**

- `getOffsetAt(ownerKey, at)`의 `at`이, 등록된 마지막 위치 `N`에 1을 더한 것보다 클 때
- 중간의 어떤 위치가 등록을 건너뛴 경우도 여기서 잡힙니다. 두 원인을 가를 수 없어 메시지가 둘 다 말합니다.
- `setOffsetSource(ownerKey, i, source)`를 불렀는데 `i` 앞 위치들이 아직 등록되지 않았을 때. 이때 메시지는 직접 부르지 않은 `getOffsetAt`을 말합니다.

**고치려면**

- 등록된 범위 `1..N+1` 안에서 묻습니다.
- 묻거나 `setOffsetSource`를 부르기 전에, 앞 위치들을 계약 순서대로 먼저 등록합니다. 위치마다 `setOffsetSource` 다음 `setLength`, 또는 `setEmpty` 하나입니다.
- 위치를 등록하는 것은 `setLength`와 `setEmpty`뿐입니다. `setOffsetSource`는 등록하지 않고 앞 위치를 묻습니다.

앞 위치를 `setLength`만으로 등록하면 이 에러 대신 [`Quad0023`](#quad0023)이 납니다.

관련 항목: [`q.Bookkeeping.getOffsetAt(ownerKey, at)`](/reference/extend/02-dispatch-handler-contract/#qbookkeepinggetoffsetatownerkey-at)

### Quad0023

```
Bookkeeping.recompute: sourceList[{i}] is nil - a nil hole in the numeric-key part of props ({ a, nil, b })? fill the optional slot with q.None (the children placed before this raise stay seated in the half-built Instance, reachable as child.Parent - q.dispose that Instance to clean up; it takes those children with it, so build the retry with new ones); if you are writing a handler, bookkeeping is broken (setLength without setOffsetSource? the contract says None)
```

숫자 키 자리 중간에 `nil`이 끼었습니다. 핸들러를 쓰는 중이라면 어떤 위치의 `setOffsetSource`를 빠뜨렸습니다.

**이럴 때 납니다**

- props의 숫자 키 자리 중간에 `nil`이 낄 때. 예: `{ a, nil, b }`
- 핸들러를 직접 쓰면서 어떤 위치에 `setLength`만 부르고 `setOffsetSource`나 `setEmpty`를 빠뜨렸을 때

에러 뒤 그 인스턴스는 반쯤 지어진 채 남습니다. `nil` 뒤의 자식까지 붙어 있을 수 있습니다.

**고치려면**

- 비어 있을 수 있는 자리는 `q.None`으로 채웁니다.
- 핸들러를 쓰는 중이라면 그 위치의 `setOffsetSource` 등록을 빠뜨리지 않았는지 봅니다.
- 에러 뒤에는 그 인스턴스를 `q.dispose`로 치웁니다. 붙어 있던 자식도 함께 치워집니다.
- 다시 만들 때는 새 자식으로 만듭니다. 같은 자식 값으로 다시 만들면 `Quad0156`이 납니다.
- 치운 인스턴스를 다시 쓰면 `Quad0219`가 납니다.

관련 항목: [Length/Offset 부기](/reference/extend/02-dispatch-handler-contract/#lengthoffset-부기)

### Quad0024

```
Bookkeeping.recompute: lengthList[{i}] is nil - bookkeeping is broken (setOffsetSource without setLength?)
```

어떤 핸들러가 한 위치에 `setOffsetSource`만 부르고 `setLength`를 부르지 않았습니다.

**이럴 때 납니다**

- 핸들러가 어떤 위치에 `setOffsetSource`만 부르고 `setLength`는 부르지 않았을 때

**고치려면**

- 그 핸들러가 `setLength`도 함께 부르게 합니다.
- 또는 둘을 한 번에 하는 `setEmpty`를 씁니다.

관련 항목: [Length/Offset 부기](/reference/extend/02-dispatch-handler-contract/#lengthoffset-부기)

### Quad0025

```
Bookkeeping.setOffsetSource: source must be a Source<number> or None (got {typeof(source)})
```

`q.Bookkeeping.setOffsetSource`에 `Source<number>`도 `q.None`도 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `setOffsetSource(ownerKey, i, source)`의 `source`가 `Source<number>`도 `q.None`도 아닐 때

**고치려면**

- `Source<number>`나 `q.None`을 넘깁니다. `q.None`은 오프셋을 받을 `Source`가 없다는 뜻입니다.

관련 항목: [`q.Bookkeeping.setOffsetSource(ownerKey, i, source)`](/reference/extend/02-dispatch-handler-contract/#qbookkeepingsetoffsetsourceownerkey-i-source)

### Quad0229

```
Bookkeeping.getOffsetAt: position {at} needs positions 1..{at - 1} registered but {i} is not - a leaf handler skipped its position registration
```

`getOffsetAt`으로 물은 위치 앞에 등록되지 않은 위치가 있습니다.

**이럴 때 납니다**

- 물은 `at`은 `N+1` 이하인데, 그 앞의 어떤 위치 `i`가 등록되지 않았을 때. 어떤 말단 핸들러가 자기 위치의 등록을 건너뛴 것입니다.
- 이 에러는 `q.Dispatch.drive`나 Slot이 여러 자리를 한꺼번에 처리하는 동안에만 보입니다.

그 밖의 때에 같은 구멍이 생기면 [`Quad0023`](#quad0023)이나 [`Quad0024`](#quad0024)가 먼저 납니다. [`Quad0022`](#quad0022)와 짝인 에러입니다.

**고치려면**

- 그 자리를 맡은 핸들러가 반드시 `setLength`와 `setOffsetSource`를 부르게 합니다.
- 또는 둘을 한 번에 하는 `setEmpty`를 부릅니다.

관련 항목: [`q.Bookkeeping.getOffsetAt(ownerKey, at)`](/reference/extend/02-dispatch-handler-contract/#qbookkeepinggetoffsetatownerkey-at)

### Quad0049

```
Modifier:Peek: key must be a non-empty string (got {if key == "" then '""' else typeof(key)})
```

`mod:Peek(key)`에 빈 문자열이나 문자열이 아닌 키를 넘겼습니다.

**이럴 때 납니다**

- `key`가 빈 문자열이거나 문자열이 아닐 때. setter(`mod:Field(...)`)가 거부하는 키와 같습니다.

**고치려면**

- 필드 이름은 비어 있지 않은 문자열로 넘깁니다.

관련 항목: [`mod:Peek<<T>>(key)`](/reference/core/08-modifier/#modpeektkey)

### Quad0050

```
Modifier:Apply: factory must be a function (got {typeof(factory)})
```

`mod:Apply`에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `mod:Apply(factory)`의 `factory`가 함수가 아닐 때

**고치려면**

- Modifier를 받아 값을 돌려주는 함수를 넘깁니다.

관련 항목: [`mod:Apply(factory)`](/reference/core/08-modifier/#modapplyfactory)

### Quad0051

```
Modifier:As: name must be a class name string (got {typeof(name)})
```

`mod:As(name)`에 문자열이 아닌 이름을 넘겼습니다.

**이럴 때 납니다**

- `name`을 줬는데 문자열이 아닐 때

**고치려면**

- 클래스 이름 문자열을 넘기거나 생략합니다.

`name`을 생략하는 것은 됩니다.

관련 항목: [`mod:As(name)`](/reference/core/08-modifier/#modasname)

### Quad0052

```
Modifier: unknown modifier class "{name}" - Modifier.TypedFactory/DefineSubtype it first
```

`mod:As(name)`에 등록되지 않은 클래스 이름을 넘겼습니다.

**이럴 때 납니다**

- `name`이 아직 `Modifier.TypedFactory`나 `DefineSubtype`으로 등록되지 않은 클래스일 때

**고치려면**

- 먼저 `q.Raw.Modifier.TypedFactory(name)`이나 `DefineSubtype`으로 그 이름을 등록합니다.

관련 항목: [`mod:As(name)`](/reference/core/08-modifier/#modasname)

### Quad0053

```
Modifier.Overridden: must be given at least one Modifier
```

`q.Raw.Modifier.Overridden(...)`을 인자 없이 불렀습니다.

**이럴 때 납니다**

- `q.Raw.Modifier.Overridden()`처럼 Modifier를 하나도 넘기지 않을 때

**고치려면**

- 합칠 Modifier를 하나 이상 넘깁니다.

콜론으로 부르는 `mod:Overridden()`은 됩니다. `mod` 자신이 첫 인자로 들어갑니다.

관련 항목: [`q.Raw.Modifier.Overridden(...)`](/reference/core/08-modifier/#qrawmodifieroverridden)

### Quad0054

```
Modifier.Overridden: argument #{i} is not a Modifier (got {typeof(arg)})
```

`Overridden`에 Modifier가 아닌 인자를 넘겼습니다.

**이럴 때 납니다**

- `Overridden`에 넘긴 인자 중 하나가 Modifier가 아닐 때. `q.Raw.Modifier(...)`와 달리 평범한 필드 테이블은 받지 않습니다.

**고치려면**

- 모든 인자를 Modifier로 넘깁니다.
- 평범한 테이블을 합치려면 `q.Raw.Modifier(...)`를 씁니다.

관련 항목: [`q.Raw.Modifier.Overridden(...)`](/reference/core/08-modifier/#qrawmodifieroverridden)

### Quad0055

```
Modifier: unknown modifier class "{target}" - Modifier.TypedFactory/DefineSubtype it first - :As(name) needs the same registration
```

`mod:As<Class>()`의 대상 클래스가 등록되지 않았습니다.

**이럴 때 납니다**

- `mod:As<Class>()`로 검사하며 바꾸려는 대상 클래스가 아직 등록되지 않았을 때

**고치려면**

- 대상 클래스를 `TypedFactory`나 `DefineSubtype`으로 먼저 등록합니다.

`mod:As(name)`도 등록을 건너뛰지 못합니다. 조상 검사만 건너뛰고, 등록되지 않은 이름은 [`Quad0052`](#quad0052)로 거부합니다.

관련 항목: [`mod:As<Class>()`](/reference/core/08-modifier/#modasclass)

### Quad0056

```
Modifier: cannot cast a "{tag}" modifier to "{target}" - not an ancestor (use :As(name) to force)
```

`mod:As<Class>()`로, 조상 관계가 아닌 클래스로 바꾸려 했습니다.

**이럴 때 납니다**

- 대상은 등록돼 있지만, 지금 Modifier의 클래스(메시지의 `{tag}`)가 타입 없음도, 대상 자신도, 대상의 조상도 아닐 때

**고치려면**

- 실제 조상과 자손 관계를 확인합니다.
- 조상 검사 없이 클래스를 바꾸려면 `mod:As(name)`을 씁니다.

관련 항목: [`mod:As<Class>()`](/reference/core/08-modifier/#modasclass)

### Quad0057

```
Modifier: field "{key}" cannot hold a handler-layer value (Ref/Observer/Effect/Slot/Modifier/Spread/mapper descriptor)
Modifier: field "{k}" cannot hold a handler-layer value (Ref/Observer/Effect/Slot/Modifier/Spread/mapper descriptor)
```

Modifier의 필드 값으로, 숫자 키 자리에만 놓는 값을 넣었습니다.

**이럴 때 납니다**

- `mod:Field(value)`의 `value`가 `Ref`, `PreRef`, `PostRef`, `Observer`, `Effect`, `Slot`, `Modifier`, `Spread`일 때. 변환 함수가 그런 값을 돌려줄 때도 같습니다.
- `value`가 `Claim`이나 `Mapper`의 디스크립터일 때. 예: `q.Mapper "Frame" ("Title")`
- 처음 필드 테이블의 값이 위의 값일 때

필드 값으로 `State`나 `Source`를 넣는 것은 됩니다. `State`에 담긴 디스크립터는 여기서 걸러지지 않습니다.

**고치려면**

- 그 값은 필드가 아니라 props의 숫자 키 자리에 놓습니다.

관련 항목: [`mod:<Field>(value)`](/reference/core/08-modifier/#modfieldvalue), [`q.Raw.Modifier(...)`](/reference/core/08-modifier/#qrawmodifier)

### Quad0058

```
Modifier: setter keys must be strings (got {typeof(key)}) - put a non-string key in the props table itself (Frame { [key] = value })
```

Modifier의 setter를 문자열이 아닌 키로 불렀습니다.

**이럴 때 납니다**

- `mod[key](...)`의 `key`가 문자열이 아닐 때. 예: `AttrKey`, `MapperDescriptor`

생성자 쪽의 같은 규칙은 [`Quad0059`](#quad0059)입니다.

**고치려면**

- 그 키는 Modifier가 아니라 props 테이블에 직접 적습니다. 예: `[key] = value`

관련 항목: [`mod:<Field>(value)`](/reference/core/08-modifier/#modfieldvalue)

### Quad0059

```
Modifier: initial-field table keys must be non-empty field names (got {if k == "" then '""' else typeof(k)} at argument #{i})
```

Modifier를 만들 때 필드 테이블에 빈 문자열이나 문자열이 아닌 키를 적었습니다.

**이럴 때 납니다**

- `q.Raw.Modifier{ ... }`나 `q.Modifier "Class" { ... }`에 넘긴 필드 테이블의 키가 빈 문자열이거나 문자열이 아닐 때

**고치려면**

- 필드 이름은 비어 있지 않은 문자열로 씁니다.

관련 항목: [`q.Raw.Modifier(...)`](/reference/core/08-modifier/#qrawmodifier)

### Quad0060

```
Modifier: field "{k}" collides with a reserved Modifier method
```

처음 필드 테이블에 Modifier의 메서드 이름을 필드로 적었습니다.

**이럴 때 납니다**

- 처음 필드 테이블의 키가 `Peek`, `Apply`, `Overridden`, `As` 같은 예약된 메서드 이름일 때. setter로도 만들 수 없는 필드입니다.

**고치려면**

- 다른 이름을 씁니다. 예약된 메서드 이름은 필드가 될 수 없습니다.

관련 항목: [`q.Raw.Modifier(...)`](/reference/core/08-modifier/#qrawmodifier)

### Quad0061

```
Modifier: field "{k}" matches the reserved cast prefix As<Class> - casts are methods, not fields
```

처음 필드 테이블에 캐스트 메서드 모양의 이름을 필드로 적었습니다.

**이럴 때 납니다**

- 처음 필드 테이블의 키가 `As` 뒤에 대문자가 오는 모양일 때

**고치려면**

- 다른 이름을 씁니다. `As<Class>` 모양은 늘 캐스트 메서드의 자리입니다.

관련 항목: [`q.Raw.Modifier(...)`](/reference/core/08-modifier/#qrawmodifier)

### Quad0062

```
Modifier: field "{k}" starts with "__" - metamethod-looking names are never properties
```

처음 필드 테이블에 `__`로 시작하는 이름을 필드로 적었습니다.

**이럴 때 납니다**

- 처음 필드 테이블의 키가 `"__"`로 시작할 때

**고치려면**

- `"__"`로 시작하지 않는 필드 이름을 씁니다.

관련 항목: [`q.Raw.Modifier(...)`](/reference/core/08-modifier/#qrawmodifier)

### Quad0063

```
Modifier: field "{k}" in an initial-field table cannot be a function - a transform goes through mod:{k}(fn); an event handler does not belong in a Modifier (put it as an inline key on the element, or wrap it in a State)
Modifier: the transform for field "{key}" returned a function - a field cannot hold a function (an event handler does not belong in a Modifier; put it as an inline key on the element, or wrap it in a State)
```

Modifier의 필드 값으로 함수를 넣었습니다.

**이럴 때 납니다**

- 처음 필드 테이블의 값으로 함수를 줄 때. setter 자리에서 함수는 변환 함수라는 다른 뜻입니다.
- `mod:Field(fn)`의 변환 함수가 함수를 돌려줄 때. 흔히 `q.Raw.Modifier():Activated(function(_old) return function() … end end)`처럼 이벤트 핸들러를 Modifier에 넣으려 할 때입니다.

지금 필드 값이 `State`일 때는 변환 함수가 나중에 돌아, 여기서 걸리지 않습니다.

**고치려면**

- 변환이 필요하면 `mod:{k}(fn)`을 쓰고, `fn`이 함수가 아닌 값을 돌려주게 합니다.
- 이벤트 핸들러는 Modifier가 아니라 인스턴스의 문자 키에 적습니다. 예: `q.Elem "TextButton" { Activated = fn }`
- 꼭 Modifier로 옮겨야 하면 `State`에 담아 넘깁니다.

관련 항목: [`q.Raw.Modifier(...)`](/reference/core/08-modifier/#qrawmodifier), [`mod:<Field>(value)`](/reference/core/08-modifier/#modfieldvalue)

### Quad0065

```
Modifier: argument #{i} must be a Modifier or a plain field table (got {typeof(arg)})
```

Modifier를 만들며 Modifier도 평범한 필드 테이블도 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q.Raw.Modifier(...)`나 `q.Modifier "Class" (...)`에 넘긴 인자가 Modifier도, 메타테이블 없는 필드 테이블도 아닐 때. 예: `Source`, `Ref`, `Tag` 같은 다른 quad 값

**고치려면**

- Modifier나 평범한 `{ field = value }` 테이블만 넘깁니다.

관련 항목: [`q.Raw.Modifier(...)`](/reference/core/08-modifier/#qrawmodifier)

### Quad0066

```
Modifier.{fn}: {what} must be a non-empty class name string (got {typeof(name)})
```

Modifier 클래스 이름으로 빈 문자열이나 문자열이 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q.Raw.Modifier.TypedFactory(name)`의 `name`이 빈 문자열이거나 문자열이 아닐 때
- `q.Raw.Modifier.DefineSubtype(parent, subtype)`의 `parent`나 `subtype`이 빈 문자열이거나 문자열이 아닐 때

메시지의 `{fn}`은 부른 함수, `{what}`은 검사한 인자의 이름입니다.

**고치려면**

- 비어 있지 않은 클래스 이름 문자열을 넘깁니다.

관련 항목: [`q.Raw.Modifier.TypedFactory<<T>>(name)`](/reference/core/08-modifier/#qrawmodifiertypedfactorytname)

### Quad0067

```
Modifier.DefineSubtype: cannot make "{subtype}" a subtype of "{parent}" - that would make a cycle
```

`DefineSubtype`으로 조상 관계를 거꾸로 이으려 했습니다.

**이럴 때 납니다**

- `q.Raw.Modifier.DefineSubtype(parent, subtype)`으로 이으면, 이미 있는 조상 관계와 함께 순환이 생길 때

**고치려면**

- 순환이 생기지 않는 방향으로 등록합니다.

관련 항목: [`q.Raw.Modifier.DefineSubtype(parent, subtype)`](/reference/core/08-modifier/#qrawmodifierdefinesubtypeparent-subtype)

### Quad0068

```
Modifier: a Modifier cannot be a value of key "{tostring(k)}" - place it in the array part
Effect: must be an array item, not the value of a {typeof(k)} key
Observer: must be an array item, not the value of a {typeof(k)} key
{kind}: must be an array item, not the value of a {typeof(k)} key
Dispatch.drive: a Spread cannot be the value of key "{tostring(k)}" - place it in the array part
Spread: a Spread cannot be the value of key "{tostring(k)}" - place it in the array part
```

숫자 키 자리에만 놓는 값을 문자 키의 값으로 적었습니다.

**이럴 때 납니다**

- `Modifier`를 문자 키의 값으로 적을 때
- `Effect`나 `Observer`를 문자 키의 값으로 적을 때. `State`나 `Store`에 담아 그 자리에 닿게 해도 같습니다.
- `PreRef`나 `PostRef`를 문자 키의 값으로 적을 때. 메시지의 `{kind}`는 `PreRef`나 `PostRef`입니다.
- `Spread`를 문자 키의 값으로 적을 때
- `Spread`를 만드는 테이블에서, 다른 `Spread`를 문자 키의 값으로 적을 때
- `Modifier`나 `Spread`를, 1부터 빈틈없이 이어지지 않는 숫자 키에 놓을 때. 예: 앞 자리가 빈 `{ [5] = mod }`. 메시지에는 그 숫자가 키 이름으로 나옵니다.

그 문자 키가 클래스의 프로퍼티 이름이면 `Effect`와 `Observer`는 이 에러가 나지 않습니다. `PreRef`와 `PostRef`는 프로퍼티나 이벤트 이름일 때 나지 않습니다. 그런 자리는 [`q.debug`](/reference/core/01-quad-module/#qdebug)를 켜면 경고 한 줄로 드러납니다. `PreRef`와 `PostRef`라면 경고는 `{kind}: found at string key …`이고, `--!strict`에서는 타입 에러로도 잡힙니다.

평범한 `Ref`는 이 에러 대신 [`Quad0076`](#quad0076)의 꼬리로 같은 안내를 합니다.

**고치려면**

- 그 값을 1부터 빈틈없이 이어지는 숫자 키 자리에 놓습니다.
- `Effect`, `Observer`, `PreRef`, `PostRef`는 `State`에 담지 않고 그대로 그 자리에 놓습니다.
- 비어 있을 수 있는 Spread는 `props.FieldSpread or q.None`처럼 `q.None`으로 자리를 채웁니다.
- 안쪽 Spread는 `q.Raw.Spread { Visible = true, inner }`처럼 숫자 키 자리에 놓습니다.

관련 항목: [Modifier: 숫자 키 자리에 놓는다](/reference/core/08-modifier/#숫자-키-자리에-놓는다), [Observer·Effect: 숫자 키 자리에 넣기](/reference/core/05-observer-effect/#지켜보기를-시작하는-두-방법), [Ref: 숫자 키 자리에만 놓는다](/reference/core/07-ref/#숫자-키-자리에만-놓는다), [`q.Spread "Class" (props)`](/reference/roblox/03-modifier-spread/#qspread-class-props)

### Quad0069

```
{kind}: already used - a {kind} is one-shot (used up once quad places it, fired or not); make a new one for each instance
```

한 번 쓴 `PreRef`나 `PostRef`를 또 놓았습니다.

**이럴 때 납니다**

- 이미 한 번 숫자 키 자리에 놓여 처리된 `PreRef`나 `PostRef`를 또 놓을 때. 다른 인스턴스든, 같은 테이블의 두 자리(`{ p, p }`)든 같습니다.
- `PostRef`는 아직 값을 받기 전이어도 해당합니다. quad가 자리에 놓인 값을 처리하는 순간 쓴 것으로 칩니다.

메시지의 `{kind}`는 `PreRef`나 `PostRef`입니다.

**고치려면**

- 인스턴스마다 새 `PreRef`나 `PostRef`를 만듭니다. 하나를 다시 쓰지 않습니다.

`ref:Set(inst)`만 직접 부른 것을 놓는 것은 됩니다.

관련 항목: [숫자 키 자리에만 놓는다](/reference/core/07-ref/#숫자-키-자리에만-놓는다)

### Quad0070

```
State: the value chain is circular (a State that eventually holds itself) - a State may hold another State, but not a cycle
```

`State`의 값을 따라가다 자기 자신으로 돌아오는 순환을 만났습니다.

**이럴 때 납니다**

- [`q.debug`](/reference/core/01-quad-module/#qdebug)가 켜져 있고, props에 놓인 `State`의 값 사슬이 자기 자신으로 돌아올 때. 예: `a:Set(b); b:Set(a)`
- Slot에 넣은 `State`의 값 사슬이 순환할 때. 예: `st:Set(st)`

Slot에서는 Slot이 그 값을 읽는 줄에서 납니다.

| 때 | 에러가 나는 곳 |
|---|---|
| 마운트 전 Slot에 넣을 때 | 넣는 줄에서는 나지 않고, 마운트될 때 납니다. |
| 마운트된 Slot에 넣을 때 | 넣는 줄 |
| 그 값을 `:Set`할 때 | 그 `:Set` 줄 |

`q.debug`를 꺼 두면 검사하지 않습니다. debug를 끈 채 까닭 모를 스택 오버플로가 나면, `State`끼리 서로를 값으로 들고 있지 않은지 봅니다.

Slot의 원소 자리에서 난 뒤에는 Slot에 앞 원소가 남아 있을 수 있습니다.

**고치려면**

- 사슬이 순환하지 않게 값 대입을 정리합니다.
- 개발 중에는 `q.debug`를 켜 둡니다.

`State`가 다른 `State`를 값으로 드는 것은 됩니다.

관련 항목: [Quadnomicon Vol. 8: 확장 가능한 디스패치 엔진](/quadnomicon/08-extensible-dispatch-engine/), [`slot:Add`](/reference/core/06-slot/#slotaddelement-index)

### Quad0071

```
Dispatch.retractFrom: no slot at index {i} - the chain array has a hole, bookkeeping is broken
```

`q.Dispatch.retractFrom`이 핸들러 체인을 무르다가 빈 칸을 만났습니다.

**이럴 때 납니다**

- 위임 핸들러의 안쪽 retractor가, 같은 `(inst, key)`에 `retractFrom`을 다시 부를 때. 계약 밖의 재진입입니다.

계약을 지키는 호출로는 나지 않습니다.

**고치려면**

- retractor 안에서 같은 자리를 다시 무르지 않습니다.
- 그런 코드가 없는데 났다면 quad의 결함입니다. 재현되면 알려 주세요.

관련 항목: [`q.Dispatch.retractFrom(inst, key, index)`](/reference/extend/02-dispatch-handler-contract/#qdispatchretractfrominst-key-index)

### Quad0072

```
Dispatch.{fnName}: inst must not be nil
```

`q.Dispatch`의 함수에 `inst`로 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `q.Dispatch.process`, `q.Dispatch.retractFrom`, `q.Dispatch.getHandler`를 `inst = nil`로 직접 부를 때. 메시지의 `{fnName}`은 부른 함수의 이름입니다.

**고치려면**

- 실제 대상 인스턴스를 넘깁니다.

관련 항목: [`q.Dispatch.process(inst, key, value, index)`](/reference/extend/02-dispatch-handler-contract/#qdispatchprocessinst-key-value-index)

### Quad0073

```
Dispatch.{fnName}: index must be a positive integer (got {tostring(index)})
```

`q.Dispatch`의 함수에 1 이상의 정수가 아닌 `index`를 넘겼습니다.

**이럴 때 납니다**

- `q.Dispatch.process`나 `q.Dispatch.retractFrom`의 `index`가 1 이상의 정수가 아닐 때

**고치려면**

- `index`는 체인의 깊이이고 1부터 셉니다.
- 처음 부를 때는 `1`을, 위임할 때는 받은 `index + 1`을 넘깁니다.

관련 항목: [`q.Dispatch.process(inst, key, value, index)`](/reference/extend/02-dispatch-handler-contract/#qdispatchprocessinst-key-value-index)

### Quad0074

```
Dispatch.{fnName}: key must not be nil
```

`q.Dispatch`의 함수에 `key`로 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `q.Dispatch.process`, `q.Dispatch.retractFrom`, `q.Dispatch.getHandler`를 `key = nil`로 부를 때

**고치려면**

- 실제 props 키를 넘깁니다. 숫자나 문자열입니다.

관련 항목: [`q.Dispatch.process(inst, key, value, index)`](/reference/extend/02-dispatch-handler-contract/#qdispatchprocessinst-key-value-index)

### Quad0075

```
Dispatch.process: index {index} would leave a gap in the chain (the chain has {#list} slots - a delegating handler passes index + 1)
```

`q.Dispatch.process`에 체인의 깊이를 건너뛰는 `index`를 넘겼습니다.

**이럴 때 납니다**

- `index`가 그 자리 체인의 길이에 1을 더한 것보다 클 때. 위임 핸들러가 `index + 1`이 아닌 값을 넘긴 경우입니다.

**고치려면**

- 위임할 때는 늘 받은 `index + 1`을 그대로 넘깁니다.

관련 항목: [`q.Dispatch.process(inst, key, value, index)`](/reference/extend/02-dispatch-handler-contract/#qdispatchprocessinst-key-value-index)

### Quad0076

```
Dispatch: no handler matched key {tostring(k)} (value: {typeof(v)}[, brand: {brands}])
```

그 키와 값을 받아 줄 핸들러가 없습니다.

메시지 뒤에는 원인을 말하는 꼬리 하나가 붙고, 값이 `nil`이면 안내가 하나 더 붙습니다. `brand:` 조각은 값에 브랜드가 있을 때만 들어갑니다.

**이럴 때 납니다**

- 문자 키에 그 클래스에 없는 이름을 적을 때. 오타 난 프로퍼티나 이벤트 이름, 다른 클래스의 이름입니다.
- 문자 키에 읽기 전용 프로퍼티를 적을 때. 예: `AbsoluteSize`
- `Parent`를 props에 적을 때
- 숫자 키 자리에 부르지 않은 생성자나 컴포넌트를 놓을 때. 예: `{ q.Elem "Frame" }`
- quad 값을 맞지 않는 종류의 키에 놓을 때. 숫자 키에만 놓는 값을 문자 키에 적거나, 그 반대일 때입니다.
- `Store`, `Context`, `Provider`, `Blocker`, `AttrKey`를 값으로 놓을 때. 숫자 키로 옮겨도 같은 에러가 납니다.
- 그 값을 다루는 프로바이더(quad-roblox 등)가 설치되지 않았을 때

`Tag`나 `Attr`처럼 숫자 키에만 놓는 값을 프로퍼티 이름의 키에 적으면, 이 에러 대신 프로퍼티로 먼저 처리됩니다. 그런 자리는 [`q.debug`](/reference/core/01-quad-module/#qdebug)를 켜면 경고 한 줄로 드러납니다.

**brand: 조각**

`brand:` 뒤에는 그 값이 답하는 브랜드 이름이 모두, 이름순으로 붙습니다. 예: `q.PreRef()`는 `Epoch, PreRef, Ref`, `q.Source(1)`은 `Epoch, Source, State`

[`q.BrandPredicates`](/reference/core/11-predicates/#qbrandpredicates)에 등록된 술어만 묻습니다. 등록되지 않은 `is*` 함수는 묻지 않습니다. 술어가 에러를 내면 걸리지 않은 것으로 칩니다.

**꼬리**

값이 [`q.Protocols.DispatchHint`](/reference/extend/02-dispatch-handler-contract/#qprotocolsdispatchhint)에 속하면, 그 값의 `__dispatchHint(key)`가 돌려준 문장이 ` - ` 뒤에 붙습니다. quad가 등록한 문장은 아래와 같습니다. 문구는 API가 아닙니다.

| 값 | 꼬리 |
|---|---|
| `Store` | ` - a Store is not a value for any key: use one of its fields (store.Name) or wrap it (q.Attr(store))` |
| `Context` | ` - a Context is not a value for any key: read the value you need out of it first` |
| `Provider` | ` - a Provider is not a value for any key: read the value you need out of the Context first` |
| `Blocker` | ` - a Blocker is not a value for any key: apply it to a State (state:Apply(blocker)) and place that State` |
| `AttrKey` | ` - an AttrKey is a key, not a value: use it as the key ([q.AttrKey(name)] = value)` |
| `Tween`(quad-roblox, 문자 키) | ` - this key may not be a field of this element (a typo, a read-only field, or one from another class)` |

`__dispatchHint`가 `nil`을 돌려주거나 값이 `DispatchHint`에 속하지 않으면, 아래 일반 꼬리 중 하나가 붙습니다. 숫자 키의 `Tween`이 그렇습니다.

```
 - this key may not be a field of this element (a typo, a read-only field, or one from another class), or the provider that handles it (e.g. quad-roblox) is not initialized
 - a function in an array slot: a constructor or component that was not called? (a missing {} or ())
 - check that the provider for this value (e.g. quad-roblox) is initialized
 - a quad value at a string key: it belongs in a numeric (array) slot
 - this quad value has no handler at an array position
```

| 꼬리의 시작 | 붙는 때 |
|---|---|
| `this key may not be a field` | 브랜드 없는 값이 문자 키에 있을 때. 프로바이더가 설치된 흔한 경우라면 원인은 오타, 읽기 전용 프로퍼티, 다른 클래스의 이름입니다. |
| `a function in an array slot` | 함수가 숫자 키에 있을 때. 숫자 키에서 함수를 받는 핸들러는 없어, 거의 늘 부르지 않은 생성자나 컴포넌트입니다. |
| `check that the provider` | 그 밖의 브랜드 없는 값이 숫자 키에 있을 때 |
| `a quad value at a string key` | 브랜드 있는 값이 문자 키에 있을 때 |
| `this quad value has no handler` | 브랜드 있는 값이 숫자 키에 있을 때 |

값이 `nil`이면 그 뒤에 이 안내가 더 붙습니다.

```
 (a nil at this depth may be an unwrapped None or a reactive nil - the key's own handler must accept nil)
```

**고치려면**

- 꼬리가 `a function in an array slot`이면, 그 자리의 생성자나 컴포넌트를 불렀는지 봅니다. `q.Elem "Frame"` 뒤의 `{}`, 컴포넌트 뒤의 `()`입니다.
- 문자 키라면 그 클래스에 있는 프로퍼티나 이벤트 이름인지, 오타가 없는지 봅니다.
- 읽기 전용 프로퍼티는 적지 않습니다. 읽으려면 `q.OnChange`를 씁니다.
- `Parent`는 props에 적지 않습니다. 만든 뒤 밖에서 `inst.Parent = …`로 붙입니다.
- quad 값이라면 맞는 종류의 키 자리에 놓습니다.
- `Store`는 `store.Name` 같은 필드를 놓거나 `q.Attr(store)`로 감쌉니다.
- `Context`와 `Provider`는 필요한 값을 먼저 읽어 냅니다.
- `Blocker`는 `State`에 `:Apply`하고 그 `State`를 놓습니다.
- `AttrKey`는 키 자리에 씁니다. 예: `[q.AttrKey(name)] = value`
- 그 값을 다루는 프로바이더가 설치돼 있는지 확인합니다.

관련 항목: [`q.Dispatch.process(inst, key, value, index)`](/reference/extend/02-dispatch-handler-contract/#qdispatchprocessinst-key-value-index)

### Quad0077

```
Dispatch: handler {describeHandler(h)} must return a retractor function at key {tostring(k)}, index {index} (got {typeof(retractor)}) - return Void when there is nothing to undo
```

핸들러의 `process`가 retractor를 돌려주지 않았습니다.

**이럴 때 납니다**

- `process`가 `nil`을 돌려줄 때. 늘 검사합니다.
- `process`가 함수가 아닌 값을 돌려줄 때. 예: `true`, 숫자, 테이블, `__call`이 있는 테이블. [`q.debug`](/reference/core/01-quad-module/#qdebug)가 켜져 있을 때만 검사합니다.

함수인지 가르는 기준은 [`Quad0079`](#quad0079)가 `process` 자체에 거는 것과 같습니다.

`q.debug`를 끈 채 자리를 무를 때 quad 안에서 번호 없는 에러가 나면, `process`가 돌려준 값을 확인합니다.

**고치려면**

- `process`가 늘 함수를 돌려주게 합니다. 무를 것이 없으면 `q.Void`를 돌려줍니다.
- 프로바이더를 만들 때는 `q.debug`를 켜고 시험합니다.

관련 항목: [`q.Dispatch.addHandler(handler)`](/reference/extend/02-dispatch-handler-contract/#qdispatchaddhandlerhandler)

### Quad0079

```
Dispatch.addHandler: handler must be a table with isHandlable/process functions and a numeric priority (got {typeof(handler)})
```

`q.Dispatch.addHandler`에 모양이 맞지 않는 핸들러를 넘겼습니다.

**이럴 때 납니다**

- `handler`가 테이블이 아닐 때
- `isHandlable`이나 `process`가 함수가 아닐 때
- `priority`가 숫자가 아닐 때

**고치려면**

- `{ isHandlable, process, priority, ... }` 모양의 핸들러 레코드를 넘깁니다.

관련 항목: [`q.Dispatch.addHandler(handler)`](/reference/extend/02-dispatch-handler-contract/#qdispatchaddhandlerhandler)

### Quad0080

```
Dispatch.addHandler: priority must be a finite number (got {tostring(pr)})
```

핸들러의 `priority`가 유한한 숫자가 아닙니다.

**이럴 때 납니다**

- `handler.priority`가 NaN이거나 양이나 음의 무한대일 때

**고치려면**

- `HANDLER_PRIORITY_*` 밴드에서 더하거나 뺀 유한한 숫자를 씁니다.

관련 항목: [`q.Dispatch.addHandler(handler)`](/reference/extend/02-dispatch-handler-contract/#qdispatchaddhandlerhandler)

### Quad0081

```
Dispatch.addHandler: keyType must be "number", "string" or nil (got {tostring(kt)})
```

핸들러의 `keyType`이 정해진 값이 아닙니다.

**이럴 때 납니다**

- `handler.keyType`이 `"number"`, `"string"`, `nil` 중 하나가 아닐 때. 흔히 오타입니다.

**고치려면**

- `keyType`은 생략하거나 `"number"`나 `"string"`으로 씁니다.

관련 항목: [`q.Dispatch.addHandler(handler)`](/reference/extend/02-dispatch-handler-contract/#qdispatchaddhandlerhandler)

### Quad0082

```
Dispatch.drive: props must be a table (got {typeof(flattened)})
```

`q.Dispatch.drive`에 테이블이 아닌 props를 넘겼습니다.

**이럴 때 납니다**

- `q.Dispatch.drive(inst, flattened)`의 `flattened`가 테이블이 아닐 때. `drive`를 직접 부를 때 생길 수 있습니다.

**고치려면**

- props 테이블을 넘깁니다.

관련 항목: [`q.Dispatch.drive(inst, flattened)`](/reference/extend/02-dispatch-handler-contract/#qdispatchdriveinst-flattened)

### Quad0083

```
Dispatch.drive: props must be a plain { ... } table - a quad value needs the braces (got {브랜드 이름들 또는 "a table with a metatable"})
```

props 자리에 중괄호 테이블 대신 quad 값 하나를 그대로 넘겼습니다.

**이럴 때 납니다**

- `q.Elem "Frame" (q.Source(1))`처럼 중괄호를 잊고 quad 값을 그대로 넘길 때
- props가 메타테이블이 달린 값일 때
- props가 메타테이블 없는 quad 값일 때. 예: `q.AttrKey(...)`, 매퍼 디스크립터

괄호 안에는 그 값의 브랜드 이름들이나 `a table with a metatable`이 적힙니다.

quad-base의 값은 늘 여기서 걸립니다. 프로바이더가 등록한 브랜드까지 훑는 검사는 [`q.debug`](/reference/core/01-quad-module/#qdebug)가 켜져 있을 때만 합니다. debug를 꺼 두면 메타테이블 없는 프로바이더 값은 여기서 걸리지 않고, 그 필드들이 props로 읽혀 대개 [`Quad0076`](#quad0076)이 납니다.

**고치려면**

- 늘 중괄호로 감싼 평범한 테이블을 넘깁니다. 예: `q.Elem "Frame" { Name = q.Source("x") }`, `q.Elem "Frame" { q.Attr{...} }`, `q.Elem "Frame" { child }`

`q.Elem "Frame" { q.Source(1) }`처럼 감싸도 `Quad0076`이 납니다. 숫자 키에 놓인 `Source<number>`를 받는 핸들러가 없습니다.

관련 항목: [`q.Dispatch.drive(inst, flattened)`](/reference/extend/02-dispatch-handler-contract/#qdispatchdriveinst-flattened)

### Quad0084

```
Dispatch.drive: inst must not be nil
```

`q.Dispatch.drive`에 `inst`로 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `q.Dispatch.drive`를 `inst = nil`로 부를 때

**고치려면**

- 실제 대상 인스턴스를 넘깁니다.

관련 항목: [`q.Dispatch.drive(inst, flattened)`](/reference/extend/02-dispatch-handler-contract/#qdispatchdriveinst-flattened)

### Quad0085

```
Dispatch.drive: array keys must be positive integers (got {k})
```

props의 숫자 키에 1 이상의 정수가 아닌 키를 적었습니다.

**이럴 때 납니다**

- 숫자 키 중 하나가 0, 음수, 소수일 때. 어떤 핸들러도 돌기 전에 검사합니다.

**고치려면**

- 숫자 키는 1부터 세는 정수만 씁니다.
- 중간에 `nil`을 두지 않습니다. 비어 있을 수 있는 자리는 `q.None`으로 채웁니다.

관련 항목: [`q.Dispatch.drive(inst, flattened)`](/reference/extend/02-dispatch-handler-contract/#qdispatchdriveinst-flattened)

### Quad0266

```
Dispatch.addHandler: debugOnly must be a boolean or nil (got {typeof(fd)})
```

핸들러의 `debugOnly`가 불리언이 아닙니다.

**이럴 때 납니다**

- `handler.debugOnly`가 `true`, `false`, `nil`이 아닐 때. 예: `"yes"`나 `1`처럼 참으로 읽히는 값

**고치려면**

- `debugOnly`는 생략하거나 `true`나 `false`로 씁니다.

관련 항목: [`q.Dispatch.addHandler(handler)`](/reference/extend/02-dispatch-handler-contract/#qdispatchaddhandlerhandler)

### Quad0267

```
Bookkeeping.recompute: rewound 10000 times in one pass - a subscriber keeps changing a length before the position it is told about (a Slot Offset callback that adds and removes on every value never settles)
```

`Offset`을 받은 함수가 값마다 앞 자리의 길이를 바꿔, 자리 계산이 끝나지 않았습니다.

**이럴 때 납니다**

- 자리 계산 중에 `Offset`을 받은 함수가, 그 앞자리의 길이를 바꾸기를 끝없이 되풀이할 때
- 흔한 모양은 `slot.Offset`을 지켜보는 `Observer`나 `Effect`가 값마다 옆 Slot의 원소를 넣었다 뺐다 하는 것입니다.

한 번의 계산이 1만 번 넘게 다시 돌면 납니다. 이 한도는 [`q.debug`](/reference/core/01-quad-module/#qdebug)와 상관없이 늘 켜져 있고, [`Quad0263`](/reference/errors/04-ref-observer-effect/#quad0263)과 같은 수입니다.

에러는 그 계산을 시작한 줄을 가리킵니다. Slot의 원소를 넣고 빼는 메서드, `:Set`, `setLength` 같은 줄입니다.

에러 뒤 그 부모의 자리 계산은 멈춘 채 남습니다. [`slot.Offset`](/reference/core/06-slot/#slotoffset)의 주의를 봅니다.

**고치려면**

- 넣고 빼는 조건이 한 값에서 멈추게 합니다. 받은 값에 따라 넣기와 빼기가 번갈아 참이 되면 끝나지 않습니다.
- 넣을지 말지는, 그 함수가 바꾸는 길이에 기대지 않는 값으로 정합니다. 예: 데이터의 개수

다시 계산하다 결국 멈추는 것은 됩니다. 목록이 아무리 길어도 멈추기만 하면 이 에러는 나지 않습니다.

관련 항목: [`slot.Offset`](/reference/core/06-slot/#slotoffset), [Length/Offset 부기](/reference/extend/02-dispatch-handler-contract/#lengthoffset-부기)

### Quad0273

```
Spread: the argument must be a plain table written like an element table (got {typeof(t)})
```

`q.Raw.Spread(…)`에 평범한 테이블이 아닌 값을 넘겼습니다.

**이럴 때 납니다**

- 아무것도 넘기지 않을 때
- Modifier나 State처럼 메타테이블이 붙은 quad 값을 그대로 넘길 때

Spread는 인스턴스를 만들 때 쓰는 테이블과 같은 모양의 테이블에서만 만들어집니다.

**고치려면**

- 인스턴스에 쓰듯 중괄호 테이블을 넘깁니다. 예: `q.Raw.Spread { Visible = true, someRef }`
- 다른 Spread를 합치려면 그 테이블의 숫자 키 자리에 넣거나 `:Append`를 씁니다.

### Quad0275

```
Spread:Append: this Spread is locked - it was already placed in an element or spread into another Spread (a Spread cannot be appended to itself)
```

이미 놓인 Spread에 `:Append`를 불렀습니다.

**이럴 때 납니다**

- 이미 인스턴스에 놓였거나 다른 Spread에 펼쳐진 Spread에 `:Append`를 부를 때
- `s:Append(s)`처럼 자기 자신을 넣을 때

Spread는 놓이거나 펼쳐지는 순간 내용이 복사됩니다. 그 뒤의 `:Append`는 복사된 쪽에 보이지 않으므로 막습니다.

**고치려면**

- 더할 내용은 놓기 전에 `:Append`합니다.
- 놓은 뒤에 내용이 바뀌어야 하면 새 Spread를 만들어 그 인스턴스에 함께 놓습니다.

잠긴 Spread를 읽거나 다시 놓는 것은 됩니다.

### Quad0276

```
Spread:Append: the argument must be a Spread (got {typeof(other)})
```

`:Append`에 Spread가 아닌 값을 넘겼습니다.

**이럴 때 납니다**

- 프로퍼티 테이블이나 `Ref`, `Observer` 같은 값을 바로 넘길 때. `:Append`는 Spread만 받습니다.

**고치려면**

- 더할 내용을 Spread로 감싸 넘깁니다. 예: `s:Append(q.Raw.Spread { obs })`

### 폐기된 번호

업데이트로 폐기되어 더는 나오지 않는 에러 번호입니다. 옛 번호를 만났다면 아래 목록에서 지금 쓰는 번호를 찾습니다.

<details>
<summary>폐기된 번호 목록</summary>

- <a id="quad0064"></a>**Quad0064** — 4.0.0부터 같은 실수는 [`Quad0057`](#quad0057)입니다. 옛 문구: `Modifier: field "{k}" cannot hold a handler-layer value (Ref/Observer/Effect/Slot/Modifier/Spread/mapper descriptor)`
- <a id="quad0264"></a>**Quad0264** — 4.0.0부터 같은 실수는 [`Quad0063`](#quad0063)입니다. 옛 문구: `Modifier: the transform for field "{key}" returned a function - a field cannot hold a function (an event handler does not belong in a Modifier; put it as an inline key on the element, or wrap it in a State)`
- <a id="quad0274"></a>**Quad0274** — 4.0.0부터 같은 실수는 [`Quad0068`](#quad0068)입니다. 옛 문구: `Spread: a Spread cannot be the value of key "{tostring(k)}" - place it in the array part`
- <a id="quad0277"></a>**Quad0277** — 4.0.0부터 같은 실수는 [`Quad0068`](#quad0068)입니다. 옛 문구: `Dispatch.drive: a Spread cannot be the value of key "{tostring(k)}" - place it in the array part`

</details>
