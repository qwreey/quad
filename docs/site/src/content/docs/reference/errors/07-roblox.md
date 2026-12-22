---
title: "에러 코드 — Roblox: Elem·Claim·핸들러"
description: "D.*/Mapper/Claim/Property/Event/OnChange/Out/숏핸드가 던지는 에러"
---
항목마다 메시지 원문과 나는 때, 고치는 법을 적습니다. 메시지의 `{…}`는 실제 값이 들어갈 자리입니다. 번호로 찾으려면 [색인](/reference/errors/00-index/)을 봅니다.


### Quad0215

```
setTimeout: func must be a function (got {typeof(func)})
```

백엔드의 시간 op `setTimeout`에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `setTimeout(func, delay)`의 `func`가 함수가 아닐 때

`Debounce`와 `Throttle`이 안에서 이 op를 씁니다.

**고치려면**

- 함수를 넘깁니다.

관련 항목: [백엔드 프로바이더 계약, "5. 메타데이터 op와 시간 op"](/reference/extend/01-backend-provider-contract/)

### Quad0216

```
setTimeout: delay must be a non-negative number (got {if type(delay) == "number" then tostring(delay) else typeof(delay)})
```

`setTimeout`의 지연 시간에 0 이상의 숫자가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `setTimeout(func, delay)`의 `delay`가 숫자가 아닐 때
- `delay`가 NaN일 때
- `delay`가 음수일 때

**고치려면**

- 0 이상의 숫자를 넘깁니다.

관련 항목: [백엔드 프로바이더 계약, "5. 메타데이터 op와 시간 op"](/reference/extend/01-backend-provider-contract/)

### Quad0217

```
clearTimeout: timeout must be a Timeout from setTimeout (got {typeof(timeout)})
```

`clearTimeout`에 `setTimeout`이 돌려준 핸들이 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `clearTimeout(timeout)`의 `timeout`이 `setTimeout`이 돌려준 `Timeout` 핸들이 아닐 때

**고치려면**

- `setTimeout`이 돌려준 값을 그대로 넘깁니다.

관련 항목: [백엔드 프로바이더 계약, "5. 메타데이터 op와 시간 op"](/reference/extend/01-backend-provider-contract/)

### Quad0218

```
Event: handler for "{k}" must be a function (got {typeof(v)})
```

이벤트 이름 키에 함수가 아닌 값을 적었습니다.

**이럴 때 납니다**

- `q.Elem "<Class>" { EventName = v }`에서 `v`가 함수도, `q.None`도, `nil`도 아닐 때

**고치려면**

- 콜백 함수를 적습니다.
- 연결을 끊으려면 `q.None`이나 `nil`을 적습니다.

관련 항목: [Elem — 문자 키](/reference/roblox/02-elem/#문자-키--프로퍼티와-이벤트)

### Quad0219

```
Dispatch: this Instance is not claimed by quad - build it with q.Elem or take it over with Claim first (an Instance made by another quad module instance also counts as not claimed here, and so does a destroyed one - a destroyed Instance cannot be reused)
Slot: this element is not claimed by quad - build it with q.Elem or take it over with Claim first (an Instance made by another quad module instance also counts as not claimed here, and so does a destroyed one - a destroyed Instance cannot be reused)
```

quad가 만들지도 맡지도 않은 Instance를 자식 자리나 `Slot`에 놓았습니다.

**이럴 때 납니다**

- 숫자 키 자리에 `Instance.new`나 다른 라이브러리가 만든 Instance를 놓을 때
- 다른 quad 모듈 인스턴스가 만든 Instance를 놓을 때
- 이미 파괴된 Instance를 놓을 때
- 위와 같은 Instance를 `Slot`의 원소로 넣을 때

quad는 언제 사라지는지 지켜볼 수 없는 값을 받지 않습니다.

**고치려면**

- `q.Elem "<Class>" { ... }`로 만든 Instance를 놓습니다.
- 밖에서 만든 Instance는 먼저 [`Claim`](/reference/roblox/04-claim-mapper/#qclaiminst-desc)으로 맡기고 놓습니다. quad가 대신 맡지 않습니다.
- 파괴된 Instance는 다시 쓸 수 없습니다. 새로 만듭니다.

관련 항목: [Elem — 숫자 키](/reference/roblox/02-elem/#숫자-키--자식과-디스크립터) · [Slot — 원소 대수](/reference/core/06-slot/#원소-대수--넣는-자리와-꺼내는-자리의-타입이-다르다) · [`Claim`](/reference/roblox/04-claim-mapper/)

### Quad0220

```
Dispatch: cannot place an Instance inside itself or one of its own descendants (that would be a cycle)
```

Instance를 자기 자신이나 자기 자손 아래에 자식으로 놓았습니다.

**이럴 때 납니다**

- [`q.debug`](/reference/core/01-quad-module/#qdebug)가 켜져 있을 때, Instance를 자기 자신의 숫자 키 자리에 놓을 때
- 같은 때에 Instance를 자기 자손의 숫자 키 자리에 놓을 때

`q.debug`를 끄면 이 에러 대신 Roblox 엔진의 `… would result in circular reference` 에러가 납니다. 엔진 에러는 quad가 자리를 잡은 뒤에 나므로, 그 뒤의 그 원소는 바르게 다뤄진다고 약속하지 않습니다.

**고치려면**

- 순환이 생기지 않게 트리 구조를 바꿉니다.

관련 항목: [Elem — 숫자 키](/reference/roblox/02-elem/#숫자-키--자식과-디스크립터)

### Quad0221

```
OnChange: property name must be a non-empty string
```

`q.OnChange`의 프로퍼티 이름 자리에 비어 있지 않은 문자열을 넘기지 않았습니다.

**이럴 때 납니다**

- `q.OnChange "Class" "Name" (fn)`의 `"Name"`이 문자열이 아닐 때
- `"Name"`이 빈 문자열일 때

**고치려면**

- 비어 있지 않은 프로퍼티 이름 문자열을 넘깁니다.

관련 항목: [`q.OnChange "Class" "Name" (fn)`](/reference/roblox/05-onchange/#qonchange-class-name-fn)

### Quad0222

```
OnChange: callback for "{name}" must be a function (got {typeof(fn)})
```

`q.OnChange`의 콜백 자리에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q.OnChange "Class" "Name" (fn)`의 `fn`이 함수가 아닐 때

**고치려면**

- `(newValue) -> ()` 모양의 함수를 넘깁니다.

관련 항목: [`q.OnChange "Class" "Name" (fn)`](/reference/roblox/05-onchange/#qonchange-class-name-fn)

### Quad0223

```
Out: property name must be a non-empty string
```

`q.Out`의 프로퍼티 이름 자리에 비어 있지 않은 문자열을 넘기지 않았습니다.

**이럴 때 납니다**

- `q.Out "Class" "Name" (src)`의 `"Name"`이 문자열이 아닐 때
- `"Name"`이 빈 문자열일 때

**고치려면**

- 비어 있지 않은 프로퍼티 이름 문자열을 넘깁니다.

관련 항목: [`q.Out "Class" "Name" (src)`](/reference/roblox/05-onchange/#qout-class-name-src)

### Quad0224

```
Out: "{name}" needs a Source to write back into (got {got})
```

`q.Out`에 값을 써 넣을 수 있는 `Source`가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q.Out "Class" "Name" (src)`의 `src`가 `Source`가 아닐 때
- `:Compute`의 결과처럼 읽기만 하는 `State`를 넘길 때. 이때 `{got}`은 `"a read-only State (a :Compute result?)"`로 나옵니다.

**고치려면**

- `Source`를 넘깁니다.

관련 항목: [`q.Out "Class" "Name" (src)`](/reference/roblox/05-onchange/#qout-class-name-src)

### Quad0225

```
nativeClaim: Instance is already claimed by quad
```

이미 quad가 맡은 Instance를 백엔드 op `nativeClaim`으로 또 맡겼습니다.

**이럴 때 납니다**

- 백엔드 op `nativeClaim`을 직접 불러 같은 Instance를 두 번 넘길 때
- 파괴된 Instance를 메모리에서 사라지기 전에 다시 맡길 때

`q.Claim`을 두 번 부르거나 quad가 만든 Instance를 `q.Claim`에 넘기면 이 번호가 아니라 [`Quad0029`](/reference/errors/06-module-backend/#quad0029)가 납니다.

**고치려면**

- 이미 quad가 맡은 Instance를 다시 맡기지 않습니다.

관련 항목: [백엔드 프로바이더 계약, "3. 판정·훅·조회 op"](/reference/extend/01-backend-provider-contract/)

### Quad0226

```
bindLifetime: this Instance is not claimed by quad - it was not created or claimed through quad, or it has already been destroyed (a destroyed Instance cannot be reused)
bindLifetime: owner must be an Instance claimed by quad (got {typeof(inst)})
```

quad가 가지지 않은 Instance에 수명이 묶이는 값을 묶으려 했습니다.

**이럴 때 납니다**

- `q.Backend.bindLifetime(inst, value)`의 `inst`가 quad 밖에서 만들어졌을 때
- `inst`가 이미 파괴됐을 때
- `inst`가 Instance가 아닐 때. 평범한 테이블이나 문자열 키를 넘기면 둘째 줄의 메시지가 납니다.
- `q.Dispatch.process`로, quad가 만들지도 맡지도 않은 Instance의 자리에 `Effect`처럼 수명이 묶이는 값을 놓을 때
- `q.Backend.holdLifetime`을 그런 Instance에 직접 부를 때
- [`q.Bookkeeping.setLength`](/reference/extend/02-dispatch-handler-contract/#qbookkeepingsetlengthownerkey-i-len-anchor-element)에 `State` 길이를 넘기며 `anchor`를 빼고, `ownerKey`가 `Slot`일 때. 둘째 줄의 메시지가 납니다.

`bindLifetime`을 직접 부르지 않았어도 메시지는 `bindLifetime`을 말합니다.

**고치려면**

- quad가 만들었거나 `q.Claim`으로 맡긴, 아직 살아 있는 Instance에만 값을 놓거나 묶습니다.
- 밖에서 만든 Instance는 먼저 `q.Claim`으로 맡깁니다.
- `setLength`라면, `ownerKey`가 `Slot`일 때 `anchor`에 그 `Slot`이 붙은 실제 Instance를 넘깁니다.

관련 항목: [`q.Backend.bindLifetime(inst, value)`](/reference/core/10-lifetime-sentinels/#qbackendbindlifetimeinst-value)

### Quad0228

```
quad-roblox: requires a quad-base matching version pattern '{VERSION_PATTERN}' (got '{tostring(q.Version)}')
```

`q:UseProvider`에 넘긴 quad-base와 quad-roblox의 버전이 맞지 않습니다.

**이럴 때 납니다**

- `q:UseProvider(QuadRoblox)`를 부른 quad-base의 `Version`이 이 quad-roblox가 요구하는 버전 패턴에 맞지 않을 때
- quad-base가 `4.1.0-rc.1` 같은 프리릴리즈인데, quad-roblox가 그 프리릴리즈를 정확히 적지 않았을 때

메시지의 `{VERSION_PATTERN}`은 이 quad-roblox에 박힌 패턴이고, `{tostring(q.Version)}`은 넘어온 quad-base의 실제 버전입니다.

**고치려면**

- quad-base와 quad-roblox의 버전을 맞춥니다. 패턴은 같은 메이저에서 하한 이상의 릴리즈 빌드를 받고, 하한은 버전을 올릴 때마다 패치까지 올라갑니다.
- quad-base가 프리릴리즈면 그 rc를 정확히 적은 quad-roblox 빌드를 씁니다. 문법은 [설치](/reference/roblox/01-install/#quadroblox)에 있습니다.

관련 항목: [`QuadRoblox`](/reference/roblox/01-install/#quadroblox)

### Quad0278

```
{fn}: the first argument must be a class name string (got {if name == "" then '""' else typeof(name)})
Modifier: the first argument must be a class name string (got {if name == "" then '""' else typeof(name)}) - base's untyped constructor is q.Raw.Modifier(...) since 3.4.0
```

클래스를 먼저 받는 생성자에 클래스 이름 문자열을 먼저 넘기지 않았습니다.

**이럴 때 납니다**

- `q.Elem`, `q.Modifier`, `q.Spread`, `q.Mapper`, `q.OnChange`, `q.OnEvent`, `q.Out`의 첫 인자가 문자열이 아닐 때
- 첫 인자가 빈 문자열일 때
- `q.ForClasses`가 돌려주는 같은 이름의 생성자에서도 같습니다.

메시지의 `{fn}`에는 그 생성자 이름이 들어갑니다. `q.Modifier`에서는 둘째 줄처럼 꼬리가 붙습니다.

없는 클래스 이름은 이 에러로 잡히지 않습니다. 실행 중에는 문자열인지만 보므로, 타입 검사가 먼저 잡고 실행 중에는 엔진이 그 클래스를 만나는 `Instance.new`나 시그널 조회에서 엔진 에러가 납니다.

**고치려면**

- 클래스 이름 문자열을 먼저 넘깁니다. `q.Elem "Frame" { … }`처럼 씁니다.

### Quad0279

```
OnEvent: event name must be a non-empty string
```

`q.OnEvent`의 이벤트 이름 자리에 비어 있지 않은 문자열을 넘기지 않았습니다.

**이럴 때 납니다**

- `q.OnEvent "Frame" (name)`의 `name`이 문자열이 아닐 때
- `name`이 빈 문자열일 때

**고치려면**

- 비어 있지 않은 이벤트 이름 문자열을 넘깁니다. `q.OnEvent "Frame" "MouseEnter" (fn)`처럼 씁니다.

### Quad0280

```
OnEvent: callback for "{name}" must be a function (got {typeof(fn)})
```

`q.OnEvent`의 콜백 자리에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q.OnEvent "Frame" "MouseEnter" (fn)`의 `fn`이 함수가 아닐 때

**고치려면**

- 그 이벤트의 인자를 받는 함수를 넘깁니다.

### Quad0281

```
{fn}: each stage takes one argument - write q.{fn} "Class" "Name" (…) (3.3's q.{fn}(name, …) form is gone)
{fn}: each stage takes one argument - write q.{fn} "Class" {shape}
```

한 번에 인자 하나씩 받는 생성자에 인자를 둘 이상 넘겼습니다.

**이럴 때 납니다**

- `q.OnChange`, `q.Out`, `q.OnEvent`의 클래스 단계나 이름 단계에 인자를 둘 이상 넘길 때. 첫째 줄의 메시지가 납니다.
- 흔히 3.3의 꼴 `q.OnChange("Text", fn)`을 그대로 둔 코드일 때
- 손으로 옮기다 클래스만 앞에 붙인 `q.OnChange "TextLabel" ("Text", fn)`일 때
- `q.Elem("Frame", props)`처럼 `q.Elem`, `q.Modifier`, `q.Spread`, `q.Mapper`의 클래스 단계에 인자를 둘 이상 넘길 때. 둘째 줄의 메시지가 납니다.

이 검사가 없으면 넘긴 인자가 버려지고, 한참 뒤 엉뚱한 자리에서 다른 에러가 납니다.

**고치려면**

- 클래스, 이름, 콜백을 차례로 따로 부릅니다. `q.OnChange "TextLabel" "Text" (fn)`처럼 씁니다.
- `q.Elem` 같은 생성자는 클래스를 먼저 따로 부릅니다. `q.Elem "Frame" { … }`처럼 씁니다.
- 옛 코드는 `scripts/migrate-3.4.py`로 옮길 수 있습니다.
