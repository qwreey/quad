---
title: "에러 코드 — 반응형 코어"
description: "Source/State/Store/Blocker/Context/Operator/Debounce·Throttle/Gate가 던지는 에러"
---
항목마다 메시지 원문, 무엇을 했는지 한 줄, 나는 때, 고치는 법을 적습니다. 메시지의 `{…}`에는 실제 값이 들어갑니다.

번호로 찾으려면 [색인](/reference/errors/00-index/)을 봅니다.


### Quad0017

```
Blocker: Policy emit must be a function (got {typeof(emit)})
```

`blocker:Policy(emit)`을 직접 부르며 함수가 아닌 `emit`을 넘겼습니다.

**이럴 때 납니다**

- `blocker:Policy(emit)`을 직접 부르고, `emit`이 함수가 아닐 때

**고치려면**

- 게이트의 `setup`이 넘겨준 `emit` 함수를 그대로 넘깁니다.

`state:Apply(blocker)`로 붙이면 언제나 함수가 넘어가므로 이 에러는 나지 않습니다.

관련 항목: [`blocker:Policy(emit)`](/reference/sugar/06-blocker/#blockerpolicyemit)

### Quad0018

```
Blocker: Apply target must be a State (got {typeof(state)})
{self._name}: Apply target must be a State (got {typeof(state)})
Operator.{name}: Apply target must be a State (got {typeof(self)})
Animate: Apply target must be a State (got {…}) - put the Animate on the State that feeds the field: state:Apply(q.Animate{ ... })
```

`State`에만 붙는 것을 `State`가 아닌 것에 붙였습니다.

**이럴 때 납니다**

- `blocker:__apply(x)`를 직접 불러 `x`에 `State`가 아닌 값을 넘길 때
- `q.Debounce{...}`나 `q.Throttle{...}`이 돌려준 팩토리의 `__apply`를 직접 불러 `State`가 아닌 값을 넘길 때
- Operator 연산을 `Tag`나 `Modifier`의 `:Apply`에 넘길 때. 예: `q.Tag(...):Apply(q.Operator.Not)`, `modifier:Apply(q.Operator.Bnot)`
- Operator 연산을 직접 불러 `State`가 아닌 값을 넘길 때. 예: `q.Operator.Not(5)`, 또는 `q.Operator.Sum(1)`이 돌려준 함수를 직접 부를 때
- `q.Animate{ … }`를 `Modifier`나 `Tag`의 `:Apply`에 넘길 때. 예: `mod:Apply(q.Animate{…})`, `tag:Apply(q.Animate{…})`
- `q.Animate{ … }`를 Modifier setter의 변환 함수 자리에 넘기고, 그 필드가 비었거나 평범한 값일 때. 예: `mod:BackgroundTransparency(q.Animate{…})`

`Animate` 메시지의 괄호 안에는 `Modifier`나 `Tag`, 또는 받은 값의 타입이 적힙니다. setter 자리에서 났다면 그 필드에 있던 옛 값의 타입입니다.

**고치려면**

- `State`에 `state:Apply(...)`로 붙입니다.
- `__apply`나 Operator 연산을 직접 부르지 않습니다.
- `Modifier`나 `Tag`의 `:Apply`에는 넘기지 않습니다.
- Modifier setter의 변환 함수 자리에는 `q.Animate`를 넘기지 않습니다. 필드가 이미 `State`여도 마찬가지입니다.
- Modifier 필드를 애니메이션하려면 그 필드에 적는 `State`에 붙입니다. 예: `mod:BackgroundTransparency(alpha:Apply(q.Animate{ Time = 0.2 }))`

setter 자리에서 났는데 에러 줄이 quad 안의 파일을 가리키면, 스택 트레이스에서 setter를 부른 자기 줄을 찾습니다.

관련 항목: [`state:Apply(blocker)`](/reference/sugar/06-blocker/#stateapplyblocker), [Debounce·Throttle 공통 계약](/reference/sugar/03-debounce-throttle/#공통-계약), [Operator 공통 계약](/reference/sugar/02-operator/#공통-계약), [`q.Animate(info)`](/reference/roblox/06-tween-animate/#qanimateinfo)

### Quad0035

```
Context.Provider: name must be a string (got {typeof(name)})
```

`q.Context.Provider(name)`에 문자열이 아닌 이름을 넘겼습니다.

**이럴 때 납니다**

- `name`이 문자열도 `nil`도 아닐 때

**고치려면**

- 문자열을 넘기거나 `name`을 생략합니다.

`name`을 생략하는 것은 됩니다.

관련 항목: [`q.Context.Provider(name?)`](/reference/sugar/01-context/#qcontextprovidername)

### Quad0036

```
Context:{fnName}: key must be a Provider from Context.Provider() (got {typeof(provider)})
```

`Context`의 키 자리에 `Provider`가 아닌 값을 넘겼습니다.

**이럴 때 납니다**

- `ctx:Set`, `ctx:Get`, `ctx:Peek`의 `provider` 자리에 `q.Context.Provider()`로 만들지 않은 값을 넘길 때. 메시지의 `{fnName}`에는 부른 메서드 이름이 적힙니다.

**고치려면**

- `q.Context.Provider()`로 만든 키를 넘깁니다.

관련 항목: [`ctx:Set(provider, value)`](/reference/sugar/01-context/#ctxsetprovider-value)

### Quad0037

```
Context:Set: value for {tostring(provider)} must not be nil (absence is "not set")
```

`ctx:Set`의 값으로 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `ctx:Set(provider, nil)`처럼 `value`로 `nil`을 넘길 때

**고치려면**

- 값이 없다는 것은 `:Set`을 부르지 않는 것으로 나타냅니다. `nil` 대신 실제 값을 넘깁니다.
- 이미 `:Set`한 값은 지울 수 없습니다. 값은 그대로 남습니다.
- 값을 비우고 싶으면 필요한 키만 다시 `:Set`한 새 `q.Context()`를 만듭니다.

관련 항목: [`ctx:Set(provider, value)`](/reference/sugar/01-context/#ctxsetprovider-value)

### Quad0038

```
Context:Get: no value for {tostring(provider)} - the creator of this Context did not :Set it (use :Peek to test)
```

아무도 `:Set`하지 않은 키를 `ctx:Get`으로 읽었습니다.

**이럴 때 납니다**

- `ctx:Get(provider)`를 불렀는데 그 `Provider`에 아직 아무도 `:Set`하지 않았을 때

**고치려면**

- 읽기 전에 `ctx:Set`으로 값을 놓습니다.
- 없을 수도 있는 값이면 `:Get` 대신 `ctx:Peek(provider)`로 읽습니다.

관련 항목: [`ctx:Get(provider)`](/reference/sugar/01-context/#ctxgetprovider)

### Quad0039

```
{name}: {field} must be a non-negative number less than math.huge (got {if type(v) == "number" then tostring(v) else typeof(v)})
```

`Time`이나 `MaxTime`에 준 `State`가, 읽을 때 맞지 않는 값을 내놓았습니다.

**이럴 때 납니다**

- `Time`이나 `MaxTime`에 준 `State`의 값이 숫자가 아닐 때
- 그 값이 음수, NaN, `math.huge`일 때

이 검사는 만들 때가 아니라 값을 읽을 때 합니다. 그래서 에러가 나는 줄은 읽는 때에 따라 다릅니다.

| 읽는 때 | 에러가 나는 곳 |
|---|---|
| 값이 바뀌어 창을 열 때의 `Time`, 그리고 `MaxTime` | 그 `:Set` 줄 |
| `Flush` 뒤 창을 다시 열 때 | 그 `Flush` 줄 |
| 창이 끝나 다시 열 때 | 타이머 안 |

받은 값이 숫자면 메시지 꼬리에 그 값이 적힙니다. 예: `got -1`, `got inf`. 숫자가 아니면 타입이 적힙니다.

**고치려면**

- 그 `State`가 늘 0 이상의 유한한 숫자를 내놓게 합니다.

관련 항목: [`q.Debounce{...}`](/reference/sugar/03-debounce-throttle/#qdebounce)

### Quad0040

```
{name}: {field} is required (a number of seconds or a State<number>)
```

`q.Debounce`나 `q.Throttle`에 `Time`을 주지 않았습니다.

**이럴 때 납니다**

- 옵션 테이블에 꼭 있어야 하는 `Time`이 없을 때

**고치려면**

- `Time`에 초 단위 숫자나 `State<number>`를 넘깁니다.

관련 항목: [`q.Debounce{...}`](/reference/sugar/03-debounce-throttle/#qdebounce)

### Quad0041

```
{name}: {field} must be a non-negative number less than math.huge, or a State<number> (got {if type(t) == "number" then tostring(t) else typeof(t)})
```

만들 때 `Time`이나 `MaxTime`에 맞지 않는 값을 줬습니다.

**이럴 때 납니다**

- `Time`이나 `MaxTime`이 숫자도 `State`도 아닐 때
- 숫자인데 음수, NaN, `math.huge`일 때

받은 값이 숫자면 메시지 꼬리에 그 값이 적힙니다.

**고치려면**

- 0 이상의 유한한 숫자나 `State<number>`를 넘깁니다.

관련 항목: [`q.Debounce{...}`](/reference/sugar/03-debounce-throttle/#qdebounce)

### Quad0042

```
{name}: {field} must be a boolean (got {typeof(v)})
```

`Leading`이나 `Trailing`에 불리언이 아닌 값을 줬습니다.

**이럴 때 납니다**

- `Leading`이나 `Trailing`이 `boolean`도 `nil`도 아닐 때

**고치려면**

- `true`나 `false`를 주거나 생략합니다.

관련 항목: [`q.Debounce{...}`](/reference/sugar/03-debounce-throttle/#qdebounce)

### Quad0044

```
{name}: Handle is already filled - one Handle Ref per :Apply (make a new Ref, or drop Handle and use the factory's :Flush()/:Cancel() broadcast; a Ref with a non-nil default is rejected the same way)
```

이미 채워진 `Ref`를 `Handle`로 넘겼습니다.

**이럴 때 납니다**

- `Handle`로 넘긴 `Ref`가 이미 다른 `:Apply`의 제어 핸들로 채워져 있을 때
- `Handle`을 준 팩토리를 둘째 `State`에 `:Apply`할 때
- 기본값이 `nil`이 아닌 `Ref`를 줬을 때

`Ref` 하나는 `:Apply` 하나만 가리킬 수 있습니다.

**고치려면**

- 새 `Ref`를 새 팩토리와 함께 만듭니다. `Handle`은 팩토리의 옵션이라, 팩토리를 다시 쓰면 새 `Ref`가 붙지 않습니다.
- 여러 `:Apply`를 한꺼번에 다루려면 `Handle`을 빼고 팩토리의 `:Flush()`나 `:Cancel()`을 씁니다.

관련 항목: [제어 핸들(`GateHandle`)](/reference/sugar/03-debounce-throttle/#제어-핸들-gatehandle)

### Quad0045

```
{name}: options must be a table (got {typeof(opts)})
```

`q.Debounce`나 `q.Throttle`에 옵션 테이블이 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- 넘긴 옵션이 테이블이 아닐 때
- 옵션을 아예 주지 않았을 때

**고치려면**

- 옵션 테이블을 넘깁니다.

관련 항목: [`q.Debounce{...}`](/reference/sugar/03-debounce-throttle/#qdebounce)

### Quad0046

```
Throttle: MaxTime is Debounce-only (a throttle already passes every Time)
```

`q.Throttle`에 `MaxTime`을 줬습니다.

**이럴 때 납니다**

- `q.Throttle{...}`의 옵션에 `MaxTime`이 있을 때

**고치려면**

- `MaxTime`을 뺍니다. `Throttle`은 이미 `Time`마다 값을 내보냅니다.

`MaxTime`은 `q.Debounce`에서만 쓰는 옵션입니다.

관련 항목: [`q.Throttle{...}`](/reference/sugar/03-debounce-throttle/#qthrottle)

### Quad0047

```
{name}: Handle must be a Ref (got {typeof(opts.Handle)})
```

`Handle`에 `Ref`가 아닌 값을 줬습니다.

**이럴 때 납니다**

- `Handle` 옵션이 `Ref`가 아닐 때

**고치려면**

- `q.Ref<<QuadTypes.GateHandle?>>(nil)`을 넘깁니다.

관련 항목: [제어 핸들(`GateHandle`)](/reference/sugar/03-debounce-throttle/#제어-핸들-gatehandle)

### Quad0048

```
{name}: Leading and Trailing both false would pass nothing through
```

`Leading`과 `Trailing`이 둘 다 `false`가 되게 옵션을 줬습니다. 그러면 아무 값도 내보내지 못합니다.

**이럴 때 납니다**

- `Leading = false`와 `Trailing = false`를 같이 줄 때
- `q.Debounce`에 `Trailing = false`만 줄 때. `q.Debounce`는 `Leading`의 기본값이 `false`입니다.

**고치려면**

- 둘 중 하나는 `true`가 되게 합니다.
- `q.Debounce`에서 `Trailing = false`를 쓰려면 `Leading = true`를 같이 줍니다.
- 둘 다 주지 않고 기본값을 써도 됩니다.

`q.Throttle`에 `Trailing = false`만 주는 것은 됩니다. `q.Throttle`은 `Leading`의 기본값이 `true`입니다.

관련 항목: [옵션](/reference/sugar/03-debounce-throttle/#옵션)

### Quad0118

```
Operator.{name}: argument #{i} is nil
```

Operator 연산을 만들며 인자 자리에 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `Sum`, `Product`, `Min`, `Max`, `Clamp`, `Band`, `Bor`, `Bxor`, `Shl`, `Shr`의 `i`번째 인자가 `nil`일 때. 메시지의 `{name}`은 부른 연산의 이름입니다.

`nil` 자리를 건너뛰고 뒤 인자를 당겨 계산하지 않습니다. 자리마다 검사합니다.

**고치려면**

- 그 자리에 실제 값을 채웁니다. 숫자나 `State<number>`입니다.

관련 항목: [공통 계약](/reference/sugar/02-operator/#공통-계약)

### Quad0119

```
Operator.{name}: argument #{i} must be a {kind} or a State<{kind}> (got {typeof(a)})
```

Operator 연산의 인자로 맞지 않는 종류의 값을 넘겼습니다.

**이럴 때 납니다**

- 연산을 만드는 줄에서 `i`번째 인자가 `{kind}`도 `State<{kind}>`도 아닐 때. `{kind}`는 보통 `number`입니다.

**고치려면**

- 그 연산이 받는 종류의 값이나, 그 종류의 `State`를 넘깁니다.

관련 항목: [공통 계약](/reference/sugar/02-operator/#공통-계약)

### Quad0120

```
Operator.{name}: argument #{i} is a State whose current value is nil
```

인자로 넘긴 `State`의 지금 값이 `nil`입니다.

**이럴 때 납니다**

- 연산이 값을 계산할 때, 인자로 넘긴 `State`의 지금 값이 `nil`일 때
- 갓 만든 `store:Of(...)`나, 없는 키를 읽는 `Indexed`를 인자로 넘겼을 때 흔히 납니다.

**고치려면**

- 그 `State`가 늘 값을 갖게 합니다. 예: 기본값을 줍니다.
- `q.Operator.Alternative`로 `nil`을 먼저 걷어 냅니다.

관련 항목: [공통 계약](/reference/sugar/02-operator/#공통-계약)

### Quad0121

```
Operator.{name}: argument #{i} is a State whose current value must be a {kind} (got {typeof(v)})
```

인자로 넘긴 `State`의 지금 값이 맞지 않는 타입입니다.

**이럴 때 납니다**

- 인자로 넘긴 `State`의 지금 값이 `nil`은 아니지만 `{kind}`가 아닐 때

**고치려면**

- 그 `State`가 늘 맞는 타입의 값을 내놓게 합니다.

관련 항목: [공통 계약](/reference/sugar/02-operator/#공통-계약)

### Quad0122

```
Operator.{name}: the Apply target's current value must be a {kind} (got {typeof(v)})
```

`:Apply`를 받은 `State`의 지금 값이 맞지 않는 타입입니다.

**이럴 때 납니다**

- `state:Apply(...)`로 연산을 붙인 `State`의 값을 읽을 때, 그 값이 `{kind}`가 아닐 때

인자와 마찬가지로 `:Apply`를 받는 `State`의 값도 검사합니다.

**고치려면**

- `:Apply`를 받는 `State`가 늘 맞는 타입의 값을 갖게 합니다.

관련 항목: [공통 계약](/reference/sugar/02-operator/#공통-계약)

### Quad0124

```
Operator.Clamp: min must be <= max and neither NaN (got min {r[1]}, max {r[2]})
```

`Operator.Clamp(lo, hi)`의 경계가 맞지 않습니다.

**이럴 때 납니다**

- 경계를 읽을 때 `lo > hi`일 때
- `lo`나 `hi`가 NaN일 때. 흔히 `0/0`에서 나옵니다.
- 경계가 `State`라 잠깐 엇갈릴 때도 납니다.

**고치려면**

- `lo`와 `hi`를 내놓는 `State`들을 확인합니다. 경계를 읽는 때에 늘 `lo <= hi`이고 둘 다 NaN이 아니어야 합니다.
- 경계가 돌아온 뒤 저절로 다시 계산되는 것에 기대지 않습니다.

관련 항목: [`q.Operator.Clamp(lo, hi)`](/reference/sugar/02-operator/#qoperatorclamplo-hi), [`state:Compute(fn, ...deps)`](/reference/core/03-state/#statecomputefn-deps)

### Quad0125

```
Operator.Indexed: key must not be nil
```

`Operator.Indexed(key)`에 `nil` 키를 넘겼습니다.

**이럴 때 납니다**

- `Indexed`를 만들 때 `key`가 `nil`일 때

**고치려면**

- 실제 키 값을 넘깁니다.

관련 항목: [`q.Operator.Indexed<<V>>(key)`](/reference/sugar/02-operator/#qoperatorindexedvkey)

### Quad0126

```
Operator.Indexed: key must be a plain value, not a State (the key is not reactive)
```

`Operator.Indexed(key)`의 키로 `State`를 넘겼습니다.

**이럴 때 납니다**

- `key` 자리에 `State`를 넘길 때. 다른 연산은 모두 `T | State<T>`를 받아서 생기기 쉬운 실수입니다.

**고치려면**

- 키에는 평범한 값을 넘깁니다. `Indexed`의 키는 바뀌는 값을 따라가지 않습니다.

관련 항목: [`q.Operator.Indexed<<V>>(key)`](/reference/sugar/02-operator/#qoperatorindexedvkey)

### Quad0127

```
Operator.Indexed: value is not a table (got {typeof(t)}) - cannot read [{tostring(key)}]
```

`Indexed`를 붙인 `State`의 값이 테이블이 아닙니다.

**이럴 때 납니다**

- 값을 읽을 때, `:Apply`를 받은 `State`의 지금 값이 테이블이 아닐 때

**고치려면**

- `Indexed`를 붙인 `State`가 늘 테이블을 갖게 합니다.

관련 항목: [`q.Operator.Indexed<<V>>(key)`](/reference/sugar/02-operator/#qoperatorindexedvkey)

### Quad0128

```
Operator.Alternative: default must not be nil
```

`Operator.Alternative(default)`에 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `Alternative`를 만들 때 `default`가 `nil`일 때

**고치려면**

- 기본값으로 평범한 값이나 `State`를 넘깁니다.

관련 항목: [`q.Operator.Alternative(default)`](/reference/sugar/02-operator/#qoperatoralternativedefault)

### Quad0129

```
Operator.Alternative: the default State's current value is nil
```

`Alternative`의 기본값으로 넘긴 `State`의 지금 값이 `nil`입니다.

**이럴 때 납니다**

- `default`로 넘긴 `State`의 지금 값이 `nil`일 때. 예: 아직 채우지 않은 `store:Of(...)`

기본값 자리에는 실제 값이 있어야 합니다.

**고치려면**

- 그 `State`가 늘 값을 갖게 합니다.

관련 항목: [`q.Operator.Alternative(default)`](/reference/sugar/02-operator/#qoperatoralternativedefault)

### Quad0181

```
Source: cannot Set a Modifier as a Source value
Source: cannot hold a Modifier as a Source value
State: a Compute function returned a Modifier - State/Source cannot hold Modifiers
```

`Source`나 `State`의 값으로 `Modifier`를 넣었습니다.

**이럴 때 납니다**

- `source:Set(v)`, `source:SetIfChanged(v)`, `source:SetAndDispose(v)`에 `Modifier`를 넘길 때. 값은 바뀌지 않고, `:SetAndDispose`는 옛 값을 치우지도 않습니다.
- `q.Source(default)`의 처음 값으로 `Modifier`를 넘길 때
- `:Compute`의 계산 함수가 `Modifier`를 돌려줄 때
- `q.Operator.Alternative(default)`의 기본값이 `Modifier`일 때
- `q.Operator.Indexed(key)`가 읽어 낸 값이 `Modifier`일 때

Operator에서 났을 때도 메시지는 "Compute function"이라고 적힙니다.

**고치려면**

- `Modifier`가 아닌 평범한 값을 넣습니다.
- Operator에서 났다면 `Alternative`의 기본값이나, `Indexed`로 읽는 테이블 칸을 확인합니다.
- `Modifier`는 `:Apply`에 넘기는 값입니다.

관련 항목: [`q.Source(v)`](/reference/core/02-source/#qsourcev), [`source:Set(v)`](/reference/core/02-source/#sourcesetv), [`source:SetIfChanged(v)`](/reference/core/02-source/#sourcesetifchangedv), [`source:SetAndDispose(v)`](/reference/core/02-source/#sourcesetanddisposev), [`state:Compute(fn, ...deps)`](/reference/core/03-state/#statecomputefn-deps)

### Quad0183

```
State: dep #{i} is not a State/Source
```

`:Compute`나 `:Depend`의 `deps`에 `State`도 `Source`도 아닌 값을 넘겼습니다.

**이럴 때 납니다**

- `...deps` 중 하나가 `State`도 `Source`도 아닐 때

번호는 `:Compute`를 부른 값이 1번입니다. 그래서 `deps`의 첫째가 `#2`입니다.

**고치려면**

- 그 자리에 `State`나 `Source`를 넘깁니다.

관련 항목: [`state:Compute(fn, ...deps)`](/reference/core/03-state/#statecomputefn-deps), [`state:Depend(...)`](/reference/core/03-state/#statedepend)

### Quad0184

```
State: Compute fn is already running for this value - a dependency cycle (the fn reads its own value, directly or through a downstream State), a yield inside the fn, or an earlier read that threw (it runs again once an upstream changes)
```

`:Compute`의 계산 함수가 아직 도는 중이거나 에러를 낸 값을 다시 읽었습니다.

**이럴 때 납니다**

- 계산 함수가 자기 값을 읽을 때. 직접 읽어도, 이 값에서 만든 `State`를 거쳐 읽어도 납니다.
- 앞서 계산 함수가 에러를 냈고, 상류가 바뀌기 전에 그 값을 다시 읽을 때
- 계산 함수 안에서 yield하면 날 수 있습니다.

에러 뒤 그 값을 읽던 `Effect`는 더 불리지 않습니다.

**고치려면**

- 계산 함수가 자기 값을 읽지 않게 합니다.
- 계산 함수 안에서 yield하지 않습니다. [`q.debug`](/reference/core/01-quad-module/#qdebug)를 켜면 멈춘 계산 위에 새 계산이 시작될 때 경고 한 줄이 나옵니다.
- 앞서 난 에러가 원인이면 그 에러의 원인부터 고칩니다.
- 에러를 낸 계산 함수가 상류가 바뀐 뒤 다시 돌아 회복하는 것에 기대지 않습니다.

상류를 바꾸기 전까지 계속 나면, 계산 함수 안의 yield나 앞서 난 에러를 확인합니다.

에러 뒤 `:List`로 그린 목록이 길이 변화를 따라가지 않으면, 그 목록이 읽던 값에서 이 에러가 먼저 나지 않았는지 봅니다.

프로퍼티, `Animate`, Operator처럼 quad가 그 값을 대신 읽다가 나면, 에러 줄이 quad 안의 파일을 가리킵니다. [에러가 났을 때](/how-to/10-debugging-and-troubleshooting/#가리키는-줄이-엉뚱해-보일-때)를 봅니다.

관련 항목: [`state:Compute(fn, ...deps)`](/reference/core/03-state/#statecomputefn-deps)

### Quad0186

```
State: dep #{i + 1} is nil
```

`:Compute`나 `:Depend`의 `deps`에 `nil`을 넘겼습니다.

**이럴 때 납니다**

- `...deps`의 한 자리가 `nil`일 때

`nil` 자리를 건너뛰고 뒤 의존성을 당기지 않습니다. 그러면 뒤 의존성이 엉뚱한 자리에 들어가기 때문입니다.

번호는 `:Compute`를 부른 값이 1번입니다. 그래서 `deps`의 첫째가 `#2`입니다.

**고치려면**

- 그 자리를 실제 값으로 채우거나, 그 인자를 넘기지 않습니다.

관련 항목: [`state:Compute(fn, ...deps)`](/reference/core/03-state/#statecomputefn-deps), [`state:Depend(...)`](/reference/core/03-state/#statedepend)

### Quad0187

```
State: Compute fn must be a function (got {typeof(fn)})
```

`:Compute`에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `:Compute(fn, ...deps)`의 `fn`이 함수가 아닐 때

**고치려면**

- 함수를 넘깁니다.

관련 항목: [`state:Compute(fn, ...deps)`](/reference/core/03-state/#statecomputefn-deps)

### Quad0188

```
State: Gate setup must be a function (emit) -> onUpstreamEmit (got {typeof(setup)})
```

`:Gate`에 함수가 아닌 `setup`을 넘겼습니다.

**이럴 때 납니다**

- `:Gate(setup)`의 `setup`이 함수가 아닐 때

**고치려면**

- `(emit) -> onUpstreamEmit` 모양의 함수를 넘깁니다.

관련 항목: [`state:Gate(setup)`](/reference/core/03-state/#stategatesetup)

### Quad0189

```
State: Gate setup must return the onUpstreamEmit function
```

`:Gate`의 `setup`이 함수를 돌려주지 않았습니다.

**이럴 때 납니다**

- `:Gate(setup)`을 부르면 `setup`이 한 번 불립니다. 그 `setup`이 함수가 아닌 것을 돌려줄 때

**고치려면**

- `setup`이 함수를 돌려주게 합니다. 이 함수는 상류가 값을 내보낼 때마다 불립니다.

관련 항목: [`state:Gate(setup)`](/reference/core/03-state/#stategatesetup)

### Quad0190

```
State: Observer fn must be a function or nil (got {typeof(fn)}) - nil makes the always-observe utility
```

`:Observer`에 함수도 `nil`도 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `:Observer(fn)`의 `fn`이 함수도 `nil`도 아닐 때

**고치려면**

- 함수를 넘깁니다.

`fn`에 `nil`을 넘기는 것은 됩니다. 함수 없이 지켜보기만 하는 `Observer`가 됩니다.

관련 항목: [`state:Observer(fn)`](/reference/core/03-state/#stateobserverfn)

### Quad0191

```
State: Apply factory must be a function or an object with an __apply method (got {typeof(factory)})
```

`:Apply`에 함수도, `__apply` 메서드가 있는 객체도 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `:Apply(factory)`의 `factory`가 함수도 아니고 `__apply` 메서드도 없을 때

**고치려면**

- 함수를 넘기거나, `__apply`가 있는 객체를 넘깁니다. 예: `Blocker`, `q.Debounce{...}`, `q.Throttle{...}`

관련 항목: [`state:Apply(factory)`](/reference/core/03-state/#stateapplyfactory)

### Quad0192

```
State: State.Init(module) has not run for this quad instance
```

quad 모듈 인스턴스에 `State`가 아직 설치되지 않은 채로 쓰였습니다.

**이럴 때 납니다**

- 공개된 함수를 부르는 것으로는 닿는 길이 없습니다. quad 안의 순서를 확인하는 검사입니다.

**고치려면**

- 정해진 방법이 없습니다. 지금은 이 에러에 닿는 길이 없습니다.

관련 항목: [`q:RunInit(initFn)`](/reference/core/01-quad-module/#qruninitinitfn)

### Quad0193

```
Store: {what} must be a non-empty string (got {if name == "" then '""' else typeof(name)})
```

`Store`의 이름으로 문자열이 아니거나 빈 문자열을 썼습니다.

**이럴 때 납니다**

- `q.Store(defaults)`의 키가 문자열이 아니거나 빈 문자열일 때. 메시지의 `{what}`은 `key`입니다.
- `store:Of(name)`의 `name`이 문자열이 아니거나 빈 문자열일 때. 메시지의 `{what}`은 `Of name`입니다.

**고치려면**

- 비어 있지 않은 문자열 키를 씁니다.

관련 항목: [`q.Store(defaults)`](/reference/core/04-store/#qstoredefaults), [`store:Of<<U>>(name)`](/reference/core/04-store/#storeofuname)

### Quad0194

```
Store: "{name}" is a reserved store key
```

`Store`의 이름으로 예약된 이름을 썼습니다.

**이럴 때 납니다**

- `q.Store(defaults)`의 키나 `store:Of(name)`의 `name`이 `Of`, `Names`, 또는 `__`로 시작하는 이름일 때

**고치려면**

- 다른 이름을 씁니다. 예약된 이름은 [예약 키](/reference/core/04-store/#예약-키)에 있습니다.

관련 항목: [예약 키](/reference/core/04-store/#예약-키)

### Quad0195

```
Store: defaults must be a table of Sources (got {typeof(defaults)})
```

`q.Store`에 테이블이 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q.Store(defaults)`의 `defaults`가 테이블이 아닐 때

**고치려면**

- `{ name = Source, ... }` 모양의 테이블을 넘기거나 생략합니다.

`defaults`를 생략하는 것은 됩니다. 빈 `Store`가 됩니다.

관련 항목: [`q.Store(defaults)`](/reference/core/04-store/#qstoredefaults)

### Quad0196

```
Store: defaults must be a plain table without a metatable (a bare Source instead of { name = Source }?)
```

`q.Store`에 메타테이블이 달린 테이블을 넘겼습니다.

**이럴 때 납니다**

- `defaults`에 메타테이블이 달려 있을 때. 흔히 `Source` 하나를 테이블로 감싸지 않고 그대로 넘긴 경우입니다.

**고치려면**

- `Source`를 `{ name = source }` 꼴로 감싸 넘깁니다.

관련 항목: [`q.Store(defaults)`](/reference/core/04-store/#qstoredefaults)

### Quad0197

```
Store: defaults must be a plain { name = Source } table (got an AttrKey/Mapper descriptor)
```

`q.Store`에 `AttrKey`나 `Mapper`를 넘겼습니다.

**이럴 때 납니다**

- `defaults`가 평범한 테이블이 아니라 `AttrKey`나 `Mapper`일 때

**고치려면**

- 평범한 `{ name = Source }` 테이블을 넘깁니다.

관련 항목: [`q.Store(defaults)`](/reference/core/04-store/#qstoredefaults)

### Quad0198

```
Store: default for "{tostring(name)}" is not a Source (got {typeof(value)})
```

`q.Store`의 값 자리에 `Source`가 아닌 것을 넣었습니다.

**이럴 때 납니다**

- `q.Store(defaults)`의 값 하나가 `Source`가 아닐 때

이 검사는 `q.Store`로 만들 때만 합니다. `store:Of(name)`은 없는 이름이면 새 `Source`를 만들 뿐 이 에러를 내지 않습니다.

**고치려면**

- 값 자리를 `Source`로 채웁니다.

관련 항목: [`q.Store(defaults)`](/reference/core/04-store/#qstoredefaults)

### Quad0255

```
Context: takes no arguments (got {n} argument{if n == 1 then "" else "s"}) - create an empty Context and fill it with ctx:Set(provider, value)
```

`q.Context(...)`에 인자를 넘겼습니다.

**이럴 때 납니다**

- `q.Context({ [P] = v })`처럼 처음 값 테이블을 넘길 때. `Tag`, `Attr`, `Store`처럼 쓰려다 흔히 생깁니다.
- 인자를 하나라도 넘길 때. `nil` 하나도 인자 하나로 셉니다.

메시지의 `{n}`은 넘긴 인자의 수입니다.

**고치려면**

- `q.Context()`로 빈 `Context`를 만들고, `ctx:Set(provider, value)`로 채웁니다.

관련 항목: [`q.Context()`](/reference/sugar/01-context/#qcontext), [`Quad0038`](#quad0038)

### Quad0290

```
Marker.toState: expected a State (got {typeof(m)}) - normalize literals first: if type(v) == "string" then q.Source(v) else q.Marker.toState(v)
```

`q.Marker.toState(m)`에 `State`가 아닌 값을 넘겼습니다.

**이럴 때 납니다**

- `T | StateMarker<T>`로 받은 prop을, 리터럴인지 가르지 않고 그대로 넘길 때

**고치려면**

- `type(v)`로 리터럴을 먼저 가르고, 리터럴은 `q.Source(v)`로 감쌉니다.
- `State`인 갈래만 `q.Marker.toState`에 넘깁니다.

관련 항목: [`q.Marker.toState(m)`](/reference/core/03-state/#qmarkertostatem)

### Quad0291

```
Marker.toSource: expected a Source (got {…}) - the SourceMarker type already refuses this, so check the type first: look for a cast or an any that let it through; a slot the component writes needs a q.Source, not a :Compute result
```

`q.Marker.toSource(m)`에 `Source`가 아닌 값을 넘겼습니다.

**이럴 때 납니다**

- `q.Marker.toSource(m)`에 `Source`가 아닌 값을 넘길 때
- 흔히 캐스트로 타입 검사를 건너뛰고 `:Compute`로 만든 `State`를 넘긴 경우입니다. `SourceMarker<T>` 자리는 이런 `State`를 타입에서 거부합니다.

괄호 안에는 `:Compute`로 만든 `State`면 `a derived State`가, 아니면 받은 값의 타입이 적힙니다.

**고치려면**

- 타입 문제부터 확인합니다. 검사를 건너뛴 캐스트(`:: any`)나 `any` 값을 찾습니다.
- 그 prop에는 `q.Source(v)`를 넘깁니다.
- 값을 보여 주기만 하는 자리라면, 컴포넌트가 `StateMarker<T>`로 받게 합니다.

에러 줄은 `q.Marker.toSource`를 부른 줄입니다. 킷 위젯이라면 킷 파일의 줄이 나오니, 호출 스택에서 위젯을 부른 자기 줄을 찾습니다.

관련 항목: [`q.Marker.toSource(m)`](/reference/core/03-state/#qmarkertosourcem)

### Quad0292

```
Marker.toRef: expected a Ref (got {typeof(m)}) - pass a q.Ref, q.PreRef or q.PostRef
Marker.toRefOut: expected a Ref (got {typeof(m)}) - pass a q.Ref, q.PreRef or q.PostRef
Marker.toRefIn: expected a Ref (got {typeof(m)}) - pass a q.Ref, q.PreRef or q.PostRef
```

`q.Marker.toRef`, `toRefOut`, `toRefIn`에 `Ref`가 아닌 값을 넘겼습니다.

**이럴 때 납니다**

- 세 함수 중 하나에 `Ref`가 아닌 값을 넘길 때
- 세 마커 타입은 `Ref`가 아닌 값을 거부하므로, 흔히 캐스트나 `any`로 타입 검사를 건너뛴 경우입니다.

**고치려면**

- 검사를 건너뛴 캐스트(`:: any`)를 먼저 찾습니다.
- 그 자리에는 `q.Ref<<T>>(...)`, `q.PreRef`, `q.PostRef`로 만든 값을 넘깁니다.

관련 항목: [`q.Marker.toRef(m)`](/reference/core/07-ref/#qmarkertorefm--qmarkertorefoutm--qmarkertorefinm)

### 폐기된 번호

업데이트로 폐기되어 더는 나오지 않는 에러 번호입니다. 옛 번호를 만났다면 아래 목록에서 지금 쓰는 번호를 찾습니다.

<details>
<summary>폐기된 번호 목록</summary>

- <a id="quad0043"></a>**Quad0043** — 4.0.0부터 같은 실수는 [`Quad0018`](#quad0018)입니다. 옛 문구: `{self._name}: Apply target must be a State (got {typeof(state)})`
- <a id="quad0123"></a>**Quad0123** — 4.0.0부터 같은 실수는 [`Quad0018`](#quad0018)입니다. 옛 문구: `Operator.{name}: Apply target must be a State (got {typeof(self)})`
- <a id="quad0182"></a>**Quad0182** — 4.0.0부터 같은 실수는 [`Quad0181`](#quad0181)입니다. 옛 문구: `Source: cannot hold a Modifier as a Source value`
- <a id="quad0185"></a>**Quad0185** — 4.0.0부터 같은 실수는 [`Quad0181`](#quad0181)입니다. 옛 문구: `State: a Compute function returned a Modifier - State/Source cannot hold Modifiers`
- <a id="quad0261"></a>**Quad0261** — 이제 던지지 않습니다. 인자 수가 정해진 연산(`q.Operator.Clamp(lo, hi)`, `Shl(n)`, `Shr(n)`)에 넘친 인자는 다른 Lua 함수처럼 조용히 무시합니다. strict 타입 검사는 넘친 인자를 잡습니다. 이 번호는 다른 에러에 다시 쓰지 않습니다. 참고: [`q.Operator.Clamp(lo, hi)`](/reference/sugar/02-operator/#qoperatorclamplo-hi). 옛 문구: `Operator.{name}: takes {want} argument{if want == 1 then "" else "s"} (got {got})`

</details>
