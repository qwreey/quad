---
title: "에러 코드 — 반응형 코어"
description: "Source/State/Store/Blocker/Context/Operator/Debounce·Throttle/Gate가 던지는 에러"
---
각 절은 `### QuadNNNN` — 메시지 원문(자리표시자는 `{…}`), 언제 나는가, 어떻게 고치는가. 번호로 찾으려면 [색인](/reference/errors/00-index/).


### Quad0017

`Blocker: Policy emit must be a function (got {typeof(emit)})` — `quad-base/src/Blocker.luau`

- **언제**: `blocker:Policy(emit)`을 직접 부를 때 `emit`이 함수가 아닌 경우. `state:Apply(blocker)`를 쓰면 언제나 함수를 넘기므로 그 경로에서는 나지 않습니다.
- **고치려면**: 게이트의 `setup`이 넘겨준 `emit` 함수를 그대로 넘기세요.
- **참고**: [`blocker:Policy(emit)`](/reference/sugar/06-blocker/#blockerpolicyemit)

### Quad0018

`Blocker: Apply target must be a State (got {typeof(state)})` — `quad-base/src/Blocker.luau`

`{self._name}: Apply target must be a State (got {typeof(state)})` — `quad-base/src/Debounce.luau`

`Operator.{name}: Apply target must be a State (got {typeof(self)})` — `quad-base/src/Operator.luau`

`Animate: Apply target must be a State (got {…}) - put the Animate on the State that feeds the field: state:Apply(q.Animate{ ... })` — `quad-roblox/src/Animate.luau`

- **언제**: `blocker:__apply(x)`를 직접 불러 `x`에 `State`가 아닌 값을 넘겼을 때. `state:Apply(blocker)`는 언제나 그 `State` 자신을 넘기므로 그 경로에서는 나지 않습니다.
- **언제**: `factory:__apply(x)`를 직접 불러 `x`에 `State`가 아닌 값을 넘겼을 때(`factory`는 `Debounce{...}`/`Throttle{...}`가 돌려준 값). `state:Apply(factory)`는 언제나 그 `State` 자신을 넘기므로 그 경로에서는 나지 않습니다.
- **언제**: Operator 콤비네이터가 `State`가 아닌 대상에 붙을 때 — `q.Tag(...):Apply(q.Operator.Not)`나 `modifier:Apply(q.Operator.Bnot)`처럼 `Tag`/`Modifier`의 `:Apply`에 넘기거나, `q.Operator.Not(5)`처럼 콤비네이터(또는 `q.Operator.Sum(1)`이 돌려준 함수)를 직접 불러 State가 아닌 값을 넘긴 경우입니다. `state:Apply(...)`로 붙이면 대상은 언제나 그 `State`라 나지 않습니다.
- **언제**: `q.Animate{ … }`가 돌려준 팩토리를 `State`가 아닌 것에 붙였을 때 — `mod:Apply(q.Animate{…})`·`tag:Apply(q.Animate{…})`·Modifier setter의 변환 함수 자리(`mod:BackgroundTransparency(q.Animate{…})` — 그 필드가 비었거나 평범한 값일 때; 필드가 이미 State면 거부되지 않고 State 안의 State가 되는 정의되지 않은 동작). 괄호 안은 `Modifier`·`Tag`나 받은 값(setter 자리면 필드의 옛 값)의 타입입니다.
- **고치려면**: `State`에 `state:Apply(...)`로 붙이세요 — `__apply`나 콤비네이터를 직접 부르지 말고, `Modifier`·`Tag`의 `:Apply`로 넘기지도 마세요. Modifier 필드를 애니메이션하려면 그 필드에 흘리는 `State` 쪽에 붙입니다: `mod:BackgroundTransparency(alpha:Apply(q.Animate{ Time = 0.2 }))`. setter 변환 함수 자리에서 난 경우 blame 줄은 여러분의 줄이 아니라 `Animate.luau`를 가리킬 수 있습니다(그 자리는 태그 없는 클로저를 거칩니다) — 스택 트레이스에서 여러분의 setter 호출을 찾으세요.
- **참고**: [`state:Apply(blocker)`](/reference/sugar/06-blocker/#stateapplyblocker), [Debounce·Throttle 공통 계약](/reference/sugar/03-debounce-throttle/#공통-계약), [Operator 공통 계약](/reference/sugar/02-operator/#공통-계약), [`q.Animate(info)`](/reference/roblox/06-tween-animate/#qanimateinfo)

### Quad0035

`Context.Provider: name must be a string (got {typeof(name)})` — `quad-base/src/Context.luau`

- **언제**: `q.Context.Provider(name?)`에 준 `name`이 문자열이 아닐 때(생략은 허용됩니다).
- **고치려면**: 문자열이거나 생략(`nil`)으로 두세요.
- **참고**: [`q.Context.Provider(name?)`](/reference/sugar/01-context/#qcontextprovidername)

### Quad0036

`Context:{fnName}: key must be a Provider from Context.Provider() (got {typeof(provider)})` — `quad-base/src/Context.luau`

- **언제**: `ctx:Set`/`ctx:Get`/`ctx:Peek`의 `provider` 자리에 `q.Context.Provider()`로 만든 값이 아닌 것을 넘겼을 때. `{fnName}`은 실제로 부른 메소드 이름입니다.
- **고치려면**: `q.Context.Provider()`로 만든 키를 넘기세요.
- **참고**: [`ctx:Set(provider, value)`](/reference/sugar/01-context/#ctxsetprovider-value)

### Quad0037

`Context:Set: value for {tostring(provider)} must not be nil (absence is "not set")` — `quad-base/src/Context.luau`

- **언제**: `ctx:Set(provider, value)`의 `value`로 `nil`을 넘겼을 때 — 부재는 애초에 `:Set`을 하지 않는 것으로 표현합니다.
- **고치려면**: 지우려는 의도라면 `:Set`을 아예 부르지 마세요 — `nil` 대신 실제 값을 넘기세요. 이미 `:Set`한 값을 되돌리는 것은 지원하지 않습니다(값이 그대로 남음) — 필요한 키만 다시 `:Set`한 새 `q.Context()`를 만드세요.
- **참고**: [`ctx:Set(provider, value)`](/reference/sugar/01-context/#ctxsetprovider-value)

### Quad0038

`Context:Get: no value for {tostring(provider)} - the creator of this Context did not :Set it (use :Peek to test)` — `quad-base/src/Context.luau`

- **언제**: `ctx:Get(provider)`를 불렀는데 그 `Provider`에 아직 아무도 `:Set`하지 않았을 때.
- **고치려면**: 먼저 `:Set`을 부르거나, 없을 수도 있는 값이면 `:Get` 대신 `ctx:Peek(provider)`를 쓰세요.
- **참고**: [`ctx:Get(provider)`](/reference/sugar/01-context/#ctxgetprovider)

### Quad0039

`{name}: {field} must be a non-negative number less than math.huge (got {if type(v) == "number" then tostring(v) else typeof(v)})` — `quad-base/src/Debounce.luau`

- **언제**: `Time`(또는 `MaxTime`)에 바인딩한 `State`가 읽히는 시점에 내놓은 값이 숫자가 아니거나 음수/NaN/`math.huge`일 때. 받은 값이 숫자면 꼬리에 그 값(`got -1`·`got inf`)이, 아니면 타입이 실립니다. 생성 시점이 아니라 **읽는 시점**에 검사합니다 — `MaxTime`과 신호가 여는 창의 `Time`은 그 `:Set` 줄에서, `Flush` 뒤 다시 여는 창은 `Flush` 줄에서, 창 끝 통과 뒤 다시 여는 창은 타이머 콜백 안에서 던집니다(던진 뒤의 게이트 상태는 [Debounce/Throttle](/reference/sugar/03-debounce-throttle/#qdebounce)의 옵션 게이트 문단 — 관측, 계약 아님).
- **고치려면**: 그 `State`가 항상 0 이상의 유한한 숫자를 내놓게 하세요.
- **참고**: [`q.Debounce{...}`](/reference/sugar/03-debounce-throttle/#qdebounce)

### Quad0040

`{name}: {field} is required (a number of seconds or a State<number>)` — `quad-base/src/Debounce.luau`

- **언제**: `Debounce{...}`/`Throttle{...}`에 필수 옵션인 `Time`을 아예 안 줬을 때.
- **고치려면**: `Time`에 초 단위 숫자나 `State<number>`를 넘기세요.
- **참고**: [`q.Debounce{...}`](/reference/sugar/03-debounce-throttle/#qdebounce)

### Quad0041

`{name}: {field} must be a non-negative number less than math.huge, or a State<number> (got {if type(t) == "number" then tostring(t) else typeof(t)})` — `quad-base/src/Debounce.luau`

- **언제**: 옵션 생성 시점에 `Time`/`MaxTime`이 `State`도 숫자도 아니거나, 숫자인데 음수/NaN/`math.huge`일 때(무한 창은 `Flush` 없이는 영원히 보류하므로 거부합니다). 받은 값이 숫자면 꼬리에 그 값이 실립니다.
- **고치려면**: 0 이상의 유한한 숫자나 `State<number>`를 넘기세요.
- **참고**: [`q.Debounce{...}`](/reference/sugar/03-debounce-throttle/#qdebounce)

### Quad0042

`{name}: {field} must be a boolean (got {typeof(v)})` — `quad-base/src/Debounce.luau`

- **언제**: `Leading`/`Trailing` 옵션에 `boolean`도 `nil`도 아닌 값을 줬을 때.
- **고치려면**: `true`/`false` 중 하나로 주거나 생략하세요.
- **참고**: [`q.Debounce{...}`](/reference/sugar/03-debounce-throttle/#qdebounce)

### Quad0044

`{name}: Handle is already filled - one Handle Ref per :Apply (make a new Ref, or drop Handle and use the factory's :Flush()/:Cancel() broadcast; a Ref with a non-nil default is rejected the same way)` — `quad-base/src/Debounce.luau`

- **언제**: `opts.Handle`로 넘긴 `Ref`가 이미 다른 `:Apply` 호출의 제어 핸들로 채워져 있을 때(또는 기본값이 `nil`이 아닌 `Ref`를 애초에 줬을 때) — 하나의 `Ref`는 하나의 `:Apply`만 가리킬 수 있습니다.
- **고치려면**: 새 `Ref`를 **새 팩토리와 함께** 만들거나(`Handle`은 팩토리 옵션이라 팩토리를 재사용하면 새 `Ref`가 붙지 않습니다), `Handle`을 빼고 팩토리의 `:Flush()`/`:Cancel()` 브로드캐스트를 쓰세요.
- **참고**: [제어 핸들(`GateHandle`)](/reference/sugar/03-debounce-throttle/#제어-핸들-gatehandle)

### Quad0045

`{name}: options must be a table (got {typeof(opts)})` — `quad-base/src/Debounce.luau`

- **언제**: `q.Debounce{...}`/`q.Throttle{...}`에 넘긴 옵션 자체가 테이블이 아닐 때(안 준 경우 포함).
- **고치려면**: 옵션 테이블을 넘기세요.
- **참고**: [`q.Debounce{...}`](/reference/sugar/03-debounce-throttle/#qdebounce)

### Quad0046

`Throttle: MaxTime is Debounce-only (a throttle already passes every Time)` — `quad-base/src/Debounce.luau`

- **언제**: `q.Throttle{...}`에 `MaxTime`을 줬을 때 — `Throttle`은 이미 매 `Time`마다 통과시키므로 `MaxTime` 개념이 없습니다.
- **고치려면**: `MaxTime`을 빼세요(그 옵션은 `Debounce`에서만 유효합니다).
- **참고**: [`q.Throttle{...}`](/reference/sugar/03-debounce-throttle/#qthrottle)

### Quad0047

`{name}: Handle must be a Ref (got {typeof(opts.Handle)})` — `quad-base/src/Debounce.luau`

- **언제**: `Handle` 옵션에 `Ref`가 아닌 값을 줬을 때.
- **고치려면**: `q.Ref<<QuadTypes.GateHandle?>>(nil)`을 넘기세요.
- **참고**: [제어 핸들(`GateHandle`)](/reference/sugar/03-debounce-throttle/#제어-핸들-gatehandle)

### Quad0048

`{name}: Leading and Trailing both false would pass nothing through` — `quad-base/src/Debounce.luau`

- **언제**: 기본값을 적용한 결과 `Leading`과 `Trailing`이 둘 다 `false`가 될 때 — 그러면 아무 신호도 하류로 통과하지 못합니다. `q.Debounce`는 `Leading`의 기본값이 `false`라서 `Trailing = false` 하나만 줘도 여기에 해당합니다(`q.Throttle`은 `Leading`의 기본값이 `true`).
- **고치려면**: 적어도 하나는 `true`가 되게 하세요 — `Debounce`에서 `Trailing = false`를 쓰려면 `Leading = true`를 같이 주세요(둘 다 기본값을 건드리지 않는 것도 방법입니다).
- **참고**: [옵션](/reference/sugar/03-debounce-throttle/#옵션)

### Quad0118

`Operator.{name}: argument #{i} is nil` — `quad-base/src/Operator.luau`

- **언제**: `Sum`/`Product`/`Min`/`Max`/`Clamp`/`Band`/`Bor`/`Bxor`/`Shl`/`Shr` 같은 커링 콤비네이터를 만들 때 `i`번째 인자가 `nil`일 때 — 자리마다 검사하므로 조용히 사라져 뒤 인자를 당겨오지 않습니다. `{name}`은 실제로 부른 콤비네이터 이름입니다.
- **고치려면**: 그 자리에 실제 값(숫자나 `State<number>`)을 채우세요.
- **참고**: [공통 계약](/reference/sugar/02-operator/#공통-계약)

### Quad0119

`Operator.{name}: argument #{i} must be a {kind} or a State<{kind}> (got {typeof(a)})` — `quad-base/src/Operator.luau`

- **언제**: 커링 콤비네이터를 만드는 줄에서 `i`번째 인자가 기대하는 값 종류(`kind`, 보통 `number`)도 그 `State<kind>`도 아닐 때.
- **고치려면**: 숫자(또는 다른 콤비네이터가 요구하는 타입)나 그 타입의 `State`를 넘기세요.
- **참고**: [공통 계약](/reference/sugar/02-operator/#공통-계약)

### Quad0120

`Operator.{name}: argument #{i} is a State whose current value is nil` — `quad-base/src/Operator.luau`

- **언제**: 인자로 넘긴 `State`의 **현재값**을 읽는 시점(연산이 도는 시점)에 그 값이 `nil`일 때 — 갓 만든 `store:Of(...)`나 없는 키를 읽은 `Indexed` 등이 원인일 수 있습니다.
- **고치려면**: 그 `State`가 항상 값을 갖게 하거나(기본값), `Operator.Alternative`로 먼저 nil을 걷어내세요.
- **참고**: [공통 계약](/reference/sugar/02-operator/#공통-계약)

### Quad0121

`Operator.{name}: argument #{i} is a State whose current value must be a {kind} (got {typeof(v)})` — `quad-base/src/Operator.luau`

- **언제**: 인자로 넘긴 `State`의 현재값이 `nil`은 아니지만 기대하는 타입(`kind`)이 아닐 때.
- **고치려면**: 그 `State`가 항상 올바른 타입의 값을 내놓게 하세요.
- **참고**: [공통 계약](/reference/sugar/02-operator/#공통-계약)

### Quad0122

`Operator.{name}: the Apply target's current value must be a {kind} (got {typeof(v)})` — `quad-base/src/Operator.luau`

- **언제**: `state:Apply(factory)`의 대상 `State` 자신의 현재값을 읽는 시점에 그 값이 기대하는 타입(`kind`)이 아닐 때 — 인자와 마찬가지로 `:Apply`를 받는 State의 값도 검사합니다.
- **고치려면**: `:Apply`하는 State가 항상 올바른 타입의 값을 갖게 하세요.
- **참고**: [공통 계약](/reference/sugar/02-operator/#공통-계약)

### Quad0124

`Operator.Clamp: min must be <= max and neither NaN (got min {r[1]}, max {r[2]})` — `quad-base/src/Operator.luau`

- **언제**: `Operator.Clamp(lo, hi)`의 경계를 읽는 시점에 `lo > hi`이거나 둘 중 하나가 `NaN`(흔히 `0/0`)일 때 — 반응형 경계가 한 프레임 엇갈리는 경우도 포함됩니다.
- **고치려면**: `lo`/`hi`를 내놓는 State들의 관계를 확인해, 경계를 읽는 시점에 `lo <= hi`이고 둘 다 `NaN`이 아니게 하세요.
- **관측(계약 아님)**: 경계가 한 프레임만 엇갈린 경우라면 지금은 경계가 돌아온 다음 세대에 그 노드가 다시 계산됩니다 — 던진 계산 함수가 새 세대에 다시 도는 것은 지금 구현의 결과이지 약속이 아닙니다([State](/reference/core/03-state/#statecomputefn-deps)).
- **참고**: [`q.Operator.Clamp(lo, hi)`](/reference/sugar/02-operator/#qoperatorclamplo-hi)

### Quad0125

`Operator.Indexed: key must not be nil` — `quad-base/src/Operator.luau`

- **언제**: `Operator.Indexed<<V>>(key)`를 만드는 즉시 `key`가 `nil`일 때.
- **고치려면**: 실제 키 값을 넘기세요.
- **참고**: [`q.Operator.Indexed<<V>>(key)`](/reference/sugar/02-operator/#qoperatorindexedvkey)

### Quad0126

`Operator.Indexed: key must be a plain value, not a State (the key is not reactive)` — `quad-base/src/Operator.luau`

- **언제**: `key` 자리에 `State`를 넘겼을 때 — 다른 콤비네이터들이 전부 `T | State<T>`를 받으므로 자연스러운 실수지만, `Indexed`의 키는 반응형이 아니라 그렇게 넘기면 조용히 `t[<State 객체>]`(항상 nil)를 읽습니다.
- **고치려면**: 키에는 plain 값을 넘기세요.
- **참고**: [`q.Operator.Indexed<<V>>(key)`](/reference/sugar/02-operator/#qoperatorindexedvkey)

### Quad0127

`Operator.Indexed: value is not a table (got {typeof(t)}) - cannot read [{tostring(key)}]` — `quad-base/src/Operator.luau`

- **언제**: 읽는 시점에 `:Apply`한 State의 현재값이 테이블이 아닐 때.
- **고치려면**: `Indexed`를 붙인 State가 항상 테이블 값을 갖게 하세요.
- **참고**: [`q.Operator.Indexed<<V>>(key)`](/reference/sugar/02-operator/#qoperatorindexedvkey)

### Quad0128

`Operator.Alternative: default must not be nil` — `quad-base/src/Operator.luau`

- **언제**: `Operator.Alternative(default)`를 만드는 즉시 `default`가 `nil`일 때.
- **고치려면**: 기본값(plain 값이나 State)을 넘기세요.
- **참고**: [`q.Operator.Alternative(default)`](/reference/sugar/02-operator/#qoperatoralternativedefault)

### Quad0129

`Operator.Alternative: the default State's current value is nil` — `quad-base/src/Operator.luau`

- **언제**: `default`로 넘긴 `State`의 현재값이 `nil`일 때(예: 아직 안 채운 `store:Of`) — 기본값 자리에는 실제 값이 있어야 합니다.
- **고치려면**: 그 `State`가 항상 값을 갖게 하세요.
- **참고**: [`q.Operator.Alternative(default)`](/reference/sugar/02-operator/#qoperatoralternativedefault)

### Quad0181

`Source: cannot Set a Modifier as a Source value` — `quad-base/src/Source.luau`

`Source: cannot hold a Modifier as a Source value` — `quad-base/src/Source.luau`

`State: a Compute function returned a Modifier - State/Source cannot hold Modifiers` — `quad-base/src/State.luau`

- **언제**: `source:Set(v)`·`source:SetIfChanged(v)`·`source:SetAndDispose(v)`의 `v`로 `Modifier`(`:Apply`용 값)를 넘겼을 때(`SetIfChanged`는 값을 비교하기 전에, `SetAndDispose`는 쓰기 전에 검사하므로 값도 옛 값도 그대로입니다) — `Source`/`State`는 값 자리에 `Modifier`를 담을 수 없습니다.
- **언제**: `q.Source(default)`를 만들 때 초기값으로 `Modifier`를 넘겼을 때.
- **언제**: `:Compute`의 계산 함수가 `Modifier` 값을 반환했을 때. Operator 콤비네이터도 내부에서 같은 계산 노드를 쓰므로, `q.Operator.Alternative(default)`가 `Modifier`인 기본값을 내놓거나 `q.Operator.Indexed(key)`가 읽어 낸 값이 `Modifier`일 때도 이 메시지가 납니다(메시지는 "Compute function"이라고 말합니다).
- **고치려면**: `Modifier`가 아닌 평범한 값을 주세요(`Set`의 값, 초기값, 계산 함수의 반환 — Operator라면 `Alternative`의 기본값이나 `Indexed`로 읽는 테이블 칸). `Modifier`는 `:Apply`에 넘기는 것입니다.
- **참고**: [`q.Source(v)`](/reference/core/02-source/#qsourcev), [`source:Set(v)`](/reference/core/02-source/#sourcesetv), [`source:SetIfChanged(v)`](/reference/core/02-source/#sourcesetifchangedv), [`source:SetAndDispose(v)`](/reference/core/02-source/#sourcesetanddisposev), [`state:Compute(fn, ...deps)`](/reference/core/03-state/#statecomputefn-deps)

### Quad0183

`State: dep #{i} is not a State/Source` — `quad-base/src/State.luau`

- **언제**: `:Compute`나 `:Depend`에 넘긴 후행 의존성 중 하나가 `State`도 `Source`도 아닐 때. 번호는 리시버가 1번이라, 후행 의존성의 첫 자리가 `#2`입니다.
- **고치려면**: 그 자리에 `State`나 `Source`를 넘기세요.
- **참고**: [`state:Compute(fn, ...deps)`](/reference/core/03-state/#statecomputefn-deps) · [`state:Depend(...)`](/reference/core/03-state/#statedepend)

### Quad0184

`State: Compute fn is already running for this value - a dependency cycle (the fn reads its own value, directly or through a downstream State), a yield inside the fn, or an earlier read that threw (it runs again once an upstream changes)` — `quad-base/src/State.luau`

- **언제**: 계산 함수가 자기 자신의 값을 직접·간접(하류 State를 거쳐)으로 읽는 의존성 순환일 때, 또는 직전 계산이 던진 뒤 같은 세대(상류가 그 사이 움직이지 않음)에서 다시 읽을 때. 계산 함수 안의 yield는 정의되지 않은 동작이고, 그때 이 에러가 나는 자리(멈춘 사이 다른 코루틴이 같은 세대의 같은 노드를 읽을 때)는 UB에서의 현재 관측일 뿐 계약이 아닙니다.
- **고치려면**: 계산 함수가 자기 자신을 순환 참조하지 않게 하고, 계산 함수 안에서 yield하지 마세요(정의되지 않은 동작 — [`q.debug`](/reference/core/01-quad-module/#qdebug)를 켜면 멈춘 계산 위에 새 계산이 시작될 때 경고 한 줄이 나옵니다). 직전 계산이 던진 것이 원인이면 그 예외의 원인을 고치세요.
- **관측(계약 아님)**: 돌아오지 않는 코루틴이 계산하다 멈춘 노드는 상류가 바뀔 때까지 이 에러가 됩니다. 직전 계산이 던진 노드는 상류 값을 고쳐 `:Set`하면(새 세대) 지금은 다시 계산됩니다 — 다시 계산되는 것은 그 노드뿐이고, 던질 때 그 값을 읽던 `:List` 원소의 Slot은 `Length` 발행이 멈춘 채일 수 있습니다(그 값을 읽던 `Effect`가 죽는 것은 [`q.Effect`](/reference/core/05-observer-effect/#qeffectfn-deps)의 계약입니다; [State 레퍼런스](/reference/core/03-state/)).
- **참고**: [`state:Compute(fn, ...deps)`](/reference/core/03-state/#statecomputefn-deps) · quad 내부(프로퍼티 바인딩·`Animate`·Operator 등)가 그 State를 읽다 나면 `파일:줄` 접두가 quad 파일을 가리킵니다 — [디버깅 부록](/how-to/10-debugging-and-troubleshooting/)의 알려진 한계 3

### Quad0186

`State: dep #{i + 1} is nil` — `quad-base/src/State.luau`

- **언제**: `:Compute`나 `:Depend`의 후행 의존성 자리(`...deps`)에 `nil`을 넘겼을 때 — 자리를 그냥 건너뛰면 뒤 의존성이 앞으로 밀려 잘못된 위치에 들어가므로, 조용히 사라지지 않고 에러입니다. 번호는 리시버가 1번이라, 후행 의존성의 첫 자리가 `#2`입니다.
- **고치려면**: 그 자리를 실제 값으로 채우거나, 그 vararg 자체를 넘기지 마세요.
- **참고**: [`state:Compute(fn, ...deps)`](/reference/core/03-state/#statecomputefn-deps) · [`state:Depend(...)`](/reference/core/03-state/#statedepend)

### Quad0187

`State: Compute fn must be a function (got {typeof(fn)})` — `quad-base/src/State.luau`

- **언제**: `:Compute(fn, ...deps)`의 `fn` 자리가 함수가 아닐 때.
- **고치려면**: 함수를 넘기세요.
- **참고**: [`state:Compute(fn, ...deps)`](/reference/core/03-state/#statecomputefn-deps)

### Quad0188

`State: Gate setup must be a function (emit) -> onUpstreamEmit (got {typeof(setup)})` — `quad-base/src/State.luau`

- **언제**: `:Gate(setup)`의 `setup` 자리가 함수가 아닐 때.
- **고치려면**: `(emit) -> onUpstreamEmit` 모양의 함수를 넘기세요.
- **참고**: [`state:Gate(setup)`](/reference/core/03-state/#stategatesetup)

### Quad0189

`State: Gate setup must return the onUpstreamEmit function` — `quad-base/src/State.luau`

- **언제**: `:Gate(setup)`이 생성 시 딱 한 번 불렸는데, `setup`이 함수가 아닌 것을 반환했을 때.
- **고치려면**: `setup`이 상류 emit마다 불릴 클로저(함수)를 반환하게 하세요.
- **참고**: [`state:Gate(setup)`](/reference/core/03-state/#stategatesetup)

### Quad0190

`State: Observer fn must be a function or nil (got {typeof(fn)}) - nil makes the always-observe utility` — `quad-base/src/State.luau`

- **언제**: `:Observer(fn)`의 `fn` 자리가 함수도 `nil`도 아닐 때.
- **고치려면**: 콜백 함수를 넘기거나, 값 없이 그냥 관측만 하려면 `nil`을 넘기세요.
- **참고**: [`state:Observer(fn)`](/reference/core/03-state/#stateobserverfn)

### Quad0191

`State: Apply factory must be a function or an object with an __apply method (got {typeof(factory)})` — `quad-base/src/State.luau`

- **언제**: `:Apply(factory)`의 `factory` 자리가 함수도, `__apply` 메소드를 가진 객체도 아닐 때.
- **고치려면**: 함수를 넘기거나 `__apply`를 구현한 객체(`Blocker`, `Debounce`/`Throttle` 등)를 넘기세요.
- **참고**: [`state:Apply(factory)`](/reference/core/03-state/#stateapplyfactory)

### Quad0192

`State: State.Init(module) has not run for this quad instance` — `quad-base/src/State.luau`

- **언제**: quad 모듈 인스턴스에서 `State` 서브시스템이 아직 `RunInit`으로 설치되지 않은 채로 그 설치물을 찾을 때 던지는 내부 불변조건 검사입니다. 이 검사를 부르는 곳은 `Source` 서브시스템의 설치 하나뿐이고, 그 설치가 바로 앞에서 `State`를 먼저 설치하므로 현재 공개 표면에서 이 조건에 닿는 호출은 없습니다.
- **고치려면**: (문서 미정 — 현재 도달 경로가 없습니다)
- **참고**: [`q:RunInit(initFn)`](/reference/core/01-quad-module/#qruninitinitfn)

### Quad0193

`Store: {what} must be a non-empty string (got {if name == "" then '""' else typeof(name)})` — `quad-base/src/Store.luau`

- **언제**: `{what}`은 생성자에서 `key`, `:Of`에서 `Of name`입니다 — `q.Store(defaults)`의 키나 `store:Of(name)`의 `name`이 문자열이 아니거나 빈 문자열일 때.
- **고치려면**: 비어 있지 않은 문자열 키를 쓰세요.
- **참고**: [`q.Store(defaults)`](/reference/core/04-store/#qstoredefaults) · [`store:Of<<U>>(name)`](/reference/core/04-store/#storeofuname)

### Quad0194

`Store: "{name}" is a reserved store key` — `quad-base/src/Store.luau`

- **언제**: `q.Store(defaults)`의 키나 `store:Of(name)`의 `name`으로 예약된 이름(`Of`, `Names`, `__`로 시작하는 이름)을 썼을 때.
- **고치려면**: 다른 이름을 쓰세요 — 예약 목록은 [예약 키](/reference/core/04-store/#예약-키)를 보세요.
- **참고**: [예약 키](/reference/core/04-store/#예약-키)

### Quad0195

`Store: defaults must be a table of Sources (got {typeof(defaults)})` — `quad-base/src/Store.luau`

- **언제**: `q.Store(defaults)`의 `defaults`가 테이블이 아닐 때(생략은 허용 — 빈 Store가 됩니다).
- **고치려면**: `{ name = Source, ... }` 모양의 테이블을 넘기거나 아예 생략하세요.
- **참고**: [`q.Store(defaults)`](/reference/core/04-store/#qstoredefaults)

### Quad0196

`Store: defaults must be a plain table without a metatable (a bare Source instead of { name = Source }?)` — `quad-base/src/Store.luau`

- **언제**: `q.Store(defaults)`에 메타테이블이 달린 테이블(`Source` 하나를 감싸는 테이블 없이 그대로 넘긴 경우 등)을 넘겼을 때.
- **고치려면**: `Source`를 `{ name = source }` 꼴로 감싸 넘기세요.
- **참고**: [`q.Store(defaults)`](/reference/core/04-store/#qstoredefaults)

### Quad0197

`Store: defaults must be a plain { name = Source } table (got an AttrKey/Mapper descriptor)` — `quad-base/src/Store.luau`

- **언제**: `q.Store(defaults)`에 `AttrKey`/`Mapper` 같은 브랜드 값을 넘겼을 때 — 평범한 `{ name = Source }` 테이블이 아닙니다.
- **고치려면**: 평범한 `{ name = Source }` 테이블을 넘기세요.
- **참고**: [`q.Store(defaults)`](/reference/core/04-store/#qstoredefaults)

### Quad0198

`Store: default for "{tostring(name)}" is not a Source (got {typeof(value)})` — `quad-base/src/Store.luau`

- **언제**: `q.Store(defaults)`의 값 자리가 `Source`가 아닐 때 — 생성자에서만 검사합니다(`store:Of(name)`은 없는 이름에 새 `Source`를 만들 뿐 이 검사를 거치지 않습니다).
- **고치려면**: 값 자리를 `Source`로 채우세요.
- **참고**: [`q.Store(defaults)`](/reference/core/04-store/#qstoredefaults)

### Quad0255

`Context: takes no arguments (got {n} argument{if n == 1 then "" else "s"}) - create an empty Context and fill it with ctx:Set(provider, value)` — `quad-base/src/Context.luau`

- **언제**: `q.Context(...)`에 인자를 하나라도 줬을 때 — 흔히 `Tag`·`Attr`·`Store`처럼 초기값 테이블을 넘기려는 `q.Context({ [P] = v })`. 전에는 인자를 조용히 버려 나중에 `:Get(P)`에서 [`Quad0038`](#quad0038)로 죽었습니다. `{n}`은 넘긴 인자 개수입니다(`nil` 하나도 1로 셉니다).
- **고치려면**: `q.Context()`로 빈 가방을 만들고 `ctx:Set(provider, value)`로 채우세요.
- **참고**: [`q.Context()`](/reference/sugar/01-context/#qcontext)

### Quad0290

`Marker.toState: expected a State (got {typeof(m)}) - normalize literals first: if type(v) == "string" then q.Source(v) else q.Marker.toState(v)` — `quad-base/src/init.luau`

- **언제**: `q.Marker.toState(m)`에 `State`가 아닌 값을 넘겼을 때. 흔히 `T | StateMarker<T>`로 받은 prop을 리터럴인지 가르지 않고 그대로 넘긴 경우입니다.
- **고치려면**: 리터럴 갈래를 먼저 처리하고(`type(v)`로 가르고 `q.Source(v)`로 감싸기) State 갈래만 넘기세요.
- **참고**: [`q.Marker.toState(m)`](/reference/core/03-state/#qmarkertostatem)

### Quad0291

`Marker.toSource: expected a Source (got {…}) - the SourceMarker type already refuses this, so check the type first: look for a cast or an any that let it through; a slot the component writes needs a q.Source, not a :Compute result` — `quad-base/src/init.luau`

- **언제**: `q.Marker.toSource(m)`에 Source가 아닌 값을 넘겼을 때. `SourceMarker<T>` 자리는 파생 State를 타입에서 거부하므로, 보통은 호출자가 캐스트로 검사를 건너뛰고 `:Compute` 결과를 넘긴 경우입니다.
- **고치려면**: 타입 문제부터 확인하세요 — 이 값은 `SourceMarker<T>` 자리에서 이미 타입 에러였을 것이므로, 검사를 건너뛴 캐스트(`:: any`)나 `any` 값을 찾으세요. 그 prop에는 `q.Source(v)`를 넘기고, 값을 보여 주기만 하는 자리라면 컴포넌트가 `StateMarker<T>`로 받아야 합니다.
- **어느 줄을 가리키나**: 이 에러는 `q.Marker.toSource`를 부른 줄을 가리킵니다. 킷 위젯이라면 킷 파일의 줄이 나오니, 호출 스택에서 위젯을 부른 자기 줄을 찾으세요(타입이 막는 실수라 따로 막지 않습니다 — 2026-11-06 결정).
- **참고**: [`q.Marker.toSource(m)`](/reference/core/03-state/#qmarkertosourcem)

### Quad0292

`Marker.toRef: expected a Ref (got {…}) - pass a q.Ref, q.PreRef or q.PostRef` — `quad-base/src/init.luau` (`toRefOut`·`toRefIn`도 같은 번호, 함수 이름만 다름)

- **언제**: `q.Marker.toRef`·`toRefOut`·`toRefIn`에 Ref가 아닌 값을 넘겼을 때. 세 마커 타입은 Ref가 아닌 값을 거부하므로, 보통은 캐스트나 `any`로 타입 검사를 건너뛴 경우입니다.
- **고치려면**: 그 자리에는 `q.Ref<<T>>(...)`(또는 `PreRef`·`PostRef`)로 만든 값을 넘기세요. 검사를 건너뛴 캐스트(`:: any`)를 먼저 찾으세요.
- **참고**: [`q.Marker.toRef(m)`](/reference/core/07-ref/#qmarkertorefm--qmarkertorefoutm--qmarkertorefinm)

### 폐기된 번호

업데이트로 폐기되어 더는 나오지 않는 에러 번호입니다. 옛 번호를 만났다면 아래 목록에서 지금 쓰는 번호를 찾으세요.

<details>
<summary>폐기된 번호 목록</summary>

- <a id="quad0043"></a>**Quad0043** — 4.0.0부터 같은 실수는 [`Quad0018`](#quad0018)입니다. 옛 문구: `{self._name}: Apply target must be a State (got {typeof(state)})`
- <a id="quad0123"></a>**Quad0123** — 4.0.0부터 같은 실수는 [`Quad0018`](#quad0018)입니다. 옛 문구: `Operator.{name}: Apply target must be a State (got {typeof(self)})`
- <a id="quad0182"></a>**Quad0182** — 4.0.0부터 같은 실수는 [`Quad0181`](#quad0181)입니다. 옛 문구: `Source: cannot hold a Modifier as a Source value`
- <a id="quad0185"></a>**Quad0185** — 4.0.0부터 같은 실수는 [`Quad0181`](#quad0181)입니다. 옛 문구: `State: a Compute function returned a Modifier - State/Source cannot hold Modifiers`
- <a id="quad0261"></a>**Quad0261** — 이제 던지지 않습니다. 인자 수가 정해진 연산자 팩토리(`q.Operator.Clamp(lo, hi)`, `Shl(n)`, `Shr(n)`)에 넘친 인자를 잠깐 거부했다가, 다른 Lua 함수처럼 조용히 무시하는 동작으로 되돌렸습니다(strict 타입 검사는 넘친 인자를 잡습니다). 이 번호는 다른 에러에 다시 쓰지 않습니다. 참고: [`q.Operator.Clamp(lo, hi)`](/reference/sugar/02-operator/#qoperatorclamplo-hi). 옛 문구: `Operator.{name}: takes {want} argument{if want == 1 then "" else "s"} (got {got})`

</details>
