---
title: "에러 코드 — Ref·Observer·Effect·훅"
description: "Ref/PreRef/PostRef/Observer/Effect/생명주기 훅이 던지는 에러"
---
항목마다 메시지 원문과 나는 때, 고치는 법을 적습니다. 메시지의 `{…}`는 실제 값이 들어갈 자리입니다. 번호로 찾으려면 [색인](/reference/errors/00-index/)을 봅니다.


### Quad0086

```
Effect: fn must return a cleanup function or nothing (got {typeof(cleanup)})
```

`Effect`의 `fn`이 뒤처리 함수도 `nil`도 아닌 것을 돌려줬습니다.

**이럴 때 납니다**

- `q.Effect(fn, ...)`의 `fn`이 숫자나 연결 객체 같은 값을 돌려줄 때

뒤처리 자리에는 함수 하나만 옵니다.

**고치려면**

- 정리할 것이 있으면 함수로 감싸 돌려줍니다. 연결 객체는 `return function() conn:Disconnect() end`처럼 감쌉니다.
- 정리할 것이 여럿이면 함수 하나로 묶습니다.
- 이 에러가 난 `Effect`는 `fn`이 에러를 낸 것과 같아서 다시 돌지 않습니다. 고친 뒤 새 `Effect`를 만듭니다.

관련 항목: [`q.Effect(fn, ...deps)`](/reference/core/05-observer-effect/#qeffectfn-deps)

### Quad0087

```
Effect: cannot bind an Effect from inside its own fn or cleanup
Observer: cannot bind an Observer from inside its own fn (or after its fn threw - a throw leaves the in-run flag up)
```

`fn`이나 뒤처리가 도는 동안, 그 `Effect`나 `Observer` 자신을 숫자 키 자리에 놓았습니다.

**이럴 때 납니다**

- `fn` 안에서 `q.Elem "Frame" { self }`처럼 자기 자신을 놓을 때
- `fn` 안에서 자기 인스턴스를 `q.dispose`한 뒤 자기 자신을 다른 자리에 놓을 때
- `:Unsubscribe()`가 부른 뒤처리 안에서 자기 자신을 놓을 때
- `fn`이나 뒤처리가 에러를 낸 뒤에, 그것을 다른 자리에 놓을 때
- [`Quad0086`](#quad0086)이나 [`Quad0263`](#quad0263)으로 멈춘 `Effect`를 놓을 때

**고치려면**

- 자기 자신은 `fn`과 뒤처리가 끝난 뒤에 놓습니다.
- 에러를 낸 뒤라면, 그 에러의 원인을 고치고 새로 만듭니다.

`fn` 안에서 새로 만든 것을 놓는 것은 됩니다.

관련 항목: [`q.Effect(fn, ...deps)`](/reference/core/05-observer-effect/#qeffectfn-deps) · [`state:Observer(fn)`](/reference/core/05-observer-effect/#stateobserverfn)

### Quad0088

```
Effect: cannot change subscription from inside fn or cleanup, or after this Effect's fn or cleanup has thrown - a thrown Effect stays dead; create a new one
Observer: cannot change subscription from inside its own fn (or after its fn threw - a throw leaves the in-run flag up)
```

`fn`이나 뒤처리가 도는 동안, 그 `Effect`나 `Observer` 자신을 구독했습니다.

**이럴 때 납니다**

- `Effect` 자신의 `fn`이나 뒤처리 안에서 `effect:Subscribe()`나 `effect:WeakSubscribe()`를 부를 때
- `Observer` 자신의 `fn` 안에서 `observer:Subscribe()`나 `observer:WeakSubscribe()`를 부를 때
- `fn`이나 뒤처리가 에러를 낸 뒤에 구독할 때
- [`Quad0086`](#quad0086)이나 [`Quad0263`](#quad0263)으로 멈춘 `Effect`를 구독할 때

**고치려면**

- 구독은 `fn`과 뒤처리 밖에서 합니다.
- 에러를 낸 뒤라면, 그 에러의 원인을 고치고 새로 만듭니다.

구독을 푸는 `:Unsubscribe()`와 `:WeakUnsubscribe()`는 `fn` 안에서 불러도 됩니다.

관련 항목: [`effect:Subscribe()`](/reference/core/05-observer-effect/#effectsubscribe) · [`effect:WeakSubscribe()`](/reference/core/05-observer-effect/#effectweaksubscribe) · [`state:Observer(fn)`](/reference/core/05-observer-effect/#stateobserverfn)

### Quad0089

```
Effect: already subscribed
Observer: already subscribed
```

이미 구독된 `Effect`나 `Observer`를 또 구독했습니다.

**이럴 때 납니다**

- `:Subscribe()`나 `:WeakSubscribe()`를 두 번 부를 때
- 강한 구독을 `:WeakSubscribe()`로 낮추려 할 때
- 약한 구독을 `:Subscribe()`로 올리려 할 때

**고치려면**

- 이미 구독 중이면 그대로 둡니다.
- 구독의 강약을 바꾸려면 `:Unsubscribe()`나 `:WeakUnsubscribe()`로 먼저 푼 뒤 다시 구독합니다.

관련 항목: [`effect:WeakSubscribe()`](/reference/core/05-observer-effect/#effectweaksubscribe) · [`observer:Subscribe()`](/reference/core/05-observer-effect/#observersubscribe) · [`observer:WeakSubscribe()`](/reference/core/05-observer-effect/#observerweaksubscribe)

### Quad0230

```
Effect: already bound to an Instance
Observer: already bound to an Instance
```

숫자 키 자리에 놓인 `Effect`나 `Observer`를 구독했습니다.

**이럴 때 납니다**

- 어떤 인스턴스의 자리에 놓인 것에 `:Subscribe()`나 `:WeakSubscribe()`를 부를 때

자리에 놓기와 구독은 한 핸들에 함께 쓸 수 없습니다.

**고치려면**

- 자리에 놓인 핸들은 그대로 둡니다.
- 구독이 필요하면 새 핸들을 만들어 처음부터 `:Subscribe()`나 `:WeakSubscribe()`로 씁니다.

관련 항목: [`effect:WeakSubscribe()`](/reference/core/05-observer-effect/#effectweaksubscribe) · [`observer:Subscribe()`](/reference/core/05-observer-effect/#observersubscribe) · [`observer:WeakSubscribe()`](/reference/core/05-observer-effect/#observerweaksubscribe)

### Quad0092

```
Effect: subscribed strongly; use :Unsubscribe()
Observer: subscribed strongly; use :Unsubscribe()
```

강하게 구독된 것을 `:WeakUnsubscribe()`로 풀려 했습니다.

**이럴 때 납니다**

- `:Subscribe()`로 구독한 `Effect`나 `Observer`에 `:WeakUnsubscribe()`를 부를 때

**고치려면**

- 강한 구독은 `:Unsubscribe()`로 풉니다.

관련 항목: [`effect:WeakUnsubscribe()`](/reference/core/05-observer-effect/#effectweakunsubscribe) · [`observer:WeakUnsubscribe()`](/reference/core/05-observer-effect/#observerweakunsubscribe)

### Quad0093

```
Effect: only a strongly subscribed Effect can be released with :Unsubscribe() - a weakly subscribed one must be released with :WeakUnsubscribe(), and one held only by a seat must be released by clearing that seat
Observer: only a strongly subscribed Observer can be released with :Unsubscribe() - a weakly subscribed one must be released with :WeakUnsubscribe(), and one held only by a seat must be released by clearing that seat
```

강하게 구독되지 않은 것에 `:Unsubscribe()`를 불렀습니다.

**이럴 때 납니다**

- 약하게만 구독된 것에 `:Unsubscribe()`를 부를 때
- 숫자 키 자리에만 놓인 것에 `:Unsubscribe()`를 부를 때
- 이미 `:Unsubscribe()`로 푼 것에 또 부를 때

**고치려면**

- 약한 구독은 `:WeakUnsubscribe()`로 풉니다.
- 강한 구독을 이미 풀었다면 다시 부르지 않습니다.
- 자리에만 놓인 것을 멈추려면, 그 자리를 쥔 `State`를 `:Set(nil)`하거나 `q.Backend.unbindLifetime(handle)`을 부릅니다.

자리에만 놓인 것에 `:WeakUnsubscribe()`를 부르면 에러는 나지 않지만, 아무것도 풀리지 않습니다.

관련 항목: [`effect:Unsubscribe()`](/reference/core/05-observer-effect/#effectunsubscribe) · [`observer:Unsubscribe()`](/reference/core/05-observer-effect/#observerunsubscribe)

### Quad0094

```
Effect: fn must be a function (got {typeof(fn)})
```

`q.Effect`에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q.Effect(fn, ...)`의 `fn`이 함수가 아닐 때

**고치려면**

- 함수를 넘깁니다.

관련 항목: [`q.Effect(fn, ...deps)`](/reference/core/05-observer-effect/#qeffectfn-deps)

### Quad0095

```
Effect: dep #{i} is nil
```

`q.Effect`가 지켜볼 값 중에 `nil`이 있습니다.

**이럴 때 납니다**

- `q.Effect(fn, ...deps)`의 `deps` 중 `i`번째가 `nil`일 때

**고치려면**

- 모든 자리를 실제 `State`, `Source`, `Ref`로 채웁니다.

관련 항목: [`q.Effect(fn, ...deps)`](/reference/core/05-observer-effect/#qeffectfn-deps)

### Quad0096

```
Effect: dep #{i} is not a State/Source/Ref
```

`q.Effect`가 지켜볼 수 없는 값을 넘겼습니다.

**이럴 때 납니다**

- `deps` 중 `i`번째가 `State`도, `Source`도, `Ref`도 아닐 때

**고치려면**

- `deps`에는 `State`, `Source`, `Ref`만 넘깁니다.

관련 항목: [`q.Effect(fn, ...deps)`](/reference/core/05-observer-effect/#qeffectfn-deps)

### Quad0098

```
Effect: Effect.Init(module) has not run for this quad instance
```

quad 안에서 `Effect`를 준비하는 순서가 어긋났습니다.

**이럴 때 납니다**

- 지금의 공개 표면에서는 이 에러에 닿는 호출이 없습니다.

**고치려면**

- 쓰는 사람의 코드가 닿는 경로가 없는 quad 안쪽의 검사입니다. 재현되면 알려 주세요.

관련 항목: [Observer / Effect](/reference/core/05-observer-effect/)

### Quad0101

```
{name}: fn must be a function (got {typeof(fn)})
```

생명주기 훅에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q.OnCreated(fn)`, `q.OnRendered(fn)`, `q.OnDestroyed(fn)`의 `fn`이 함수가 아닐 때

메시지의 `{name}`에는 실제로 부른 훅 이름이 들어갑니다.

**고치려면**

- 콜백 함수를 넘깁니다.

관련 항목: [공통 계약](/reference/sugar/04-lifecycle-hooks/#공통-계약)

### Quad0117

```
Observer: Observer.Init(module) has not run for this quad instance
```

quad 안에서 `Observer`를 준비하는 순서가 어긋났습니다.

**이럴 때 납니다**

- quad 모듈을 `New()`로 조립하는 정상 경로에서는 나지 않습니다.

**고치려면**

- quad 모듈을 `New()`로 조립하지 않고 안쪽 함수를 직접 부르고 있지 않은지 확인합니다.

관련 항목: [Observer / Effect](/reference/core/05-observer-effect/)

### Quad0130

```
Ref: cannot :Set from the coroutine that is waiting on this Ref, nor from one it resumed (Wait(thread) registered a {status} coroutine)
```

`Ref`를 기다리는 코루틴 안에서 그 `Ref`에 `:Set`을 불렀습니다.

**이럴 때 납니다**

- `ref:Wait(thread)`로 등록한 코루틴이 지금 `:Set`을 부르는 바로 그 코루틴일 때
- 등록한 코루틴이 지금 코루틴을 resume한 바깥 코루틴일 때

`:Set`은 기다리는 코루틴을 resume하는데, 실행 중인 코루틴은 resume할 수 없습니다.

인자 없는 `ref:Wait()`로 멈춘 코루틴은 멈춰 있는 동안 `:Set`을 부를 수 없으므로 이 에러와 상관이 없습니다.

**고치려면**

- `ref:Wait(thread)`에 지금 실행 중인 코루틴이나 그 바깥 코루틴을 등록하지 않습니다.
- `:Set`은 등록된 코루틴과 상관없는 코루틴에서 부릅니다.

그 `Ref`를 처음 꽂다가 이 에러가 나면, 메시지 앞의 `파일:줄`이 quad의 파일을 가리킵니다. [에러가 났을 때](/how-to/10-debugging-and-troubleshooting/#가리키는-줄이-엉뚱해-보일-때)를 봅니다.

관련 항목: [`ref:Set(value)`](/reference/core/07-ref/#refsetvalue)

### Quad0132

```
{surface}: callback must be a function (got {typeof(fn)})
```

`Ref`의 콜백 메서드에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `ref:Callback(fn)`, `ref:WeakCallback(fn)`, `ref:Uncallback(fn)`의 `fn`이 함수가 아닐 때

메시지의 `{surface}`에는 `Ref:Callback`처럼 실제로 부른 메서드 이름이 들어갑니다.

**고치려면**

- 콜백 함수를 넘깁니다.

관련 항목: [Ref](/reference/core/07-ref/)

### Quad0133

```
Ref: Wait(thread) argument must be a thread (got {typeof(thread)})
```

`ref:Wait`에 코루틴이 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `ref:Wait(thread)`의 인자가 `thread`가 아닐 때

**고치려면**

- 등록만 하려면 그 코루틴 값을 넘깁니다.
- 지금 코루틴을 멈추며 기다리려면 인자 없이 부릅니다.

관련 항목: [`ref:Wait(thread?)`](/reference/core/07-ref/#refwaitthread)

### Quad0134

```
Ref: Wait() must be called from a yieldable coroutine (pass a thread to register a waiter without yielding)
Ref:UnwrapWait: the Ref is empty and this is not a yieldable coroutine - call it from one (task.spawn) or check .Value first
```

yield할 수 없는 곳에서 `Ref`를 기다렸습니다.

**이럴 때 납니다**

- 인자 없이 `ref:Wait()`를 부른 곳이 yield할 수 없을 때
- 비어 있는 `Ref`에 `ref:UnwrapWait()`를 부른 곳이 yield할 수 없을 때
- yield할 수 없는 곳의 예: `__index` 같은 메타메서드 안, `table.sort`의 비교 함수 안

`ref:UnwrapWait()`는 `Ref`가 이미 차 있으면 멈추지 않으므로 이 에러가 나지 않습니다.

**고치려면**

- `task.spawn` 등으로 띄운, yield할 수 있는 코루틴 안에서 부릅니다.
- 또는 기다릴 `thread`를 넘겨 등록만 합니다.
- `ref:UnwrapWait()` 대신 `.Value`를 먼저 확인합니다.

관련 항목: [`ref:Wait(thread?)`](/reference/core/07-ref/#refwaitthread) · [`ref:UnwrapWait()`](/reference/core/07-ref/#refunwrapwait)

### Quad0135

```
Ref:Unwrap: the Ref is empty (Value is nil) - not filled yet, or never placed
```

비어 있는 `Ref`에 `ref:Unwrap()`을 불렀습니다.

**이럴 때 납니다**

- `.Value`가 아직 채워지지 않았을 때
- 그 `Ref`를 어느 자리에도 놓지 않았을 때

**고치려면**

- 차 있는 것이 확실한 자리에서만 씁니다. `PreRef`가 채워진 뒤의 이벤트 콜백이 그런 자리입니다.
- 그렇지 않으면 `.Value`를 직접 읽어 `nil`인지 확인합니다.

관련 항목: [`ref:Unwrap()`](/reference/core/07-ref/#refunwrap)

### Quad0136

```
{kind}: must be a literal array item - it reached array index {k} through a State/Store value, which the pre-pass cannot see
```

`PreRef`나 `PostRef`를 `State`나 `Store`에 담아 숫자 키 자리에 놓았습니다.

**이럴 때 납니다**

- `PreRef`나 `PostRef`가 직접 적힌 숫자 키 자리가 아니라, `State`나 `Store`의 값으로 숫자 키 자리에 올 때

메시지의 `{kind}`에는 `PreRef`나 `PostRef`가 들어갑니다.

**고치려면**

- 숫자 키 자리에 직접 놓습니다.

평범한 `Ref`는 `State`나 `Store`를 거쳐 숫자 키 자리에 와도 됩니다.

관련 항목: [숫자 키 자리에만 놓는다](/reference/core/07-ref/#숫자-키-자리에만-놓는다)

### Quad0263

```
Effect: fn re-ran {RERUN_LIMIT} times in one loop - the fn keeps setting one of its own deps (Source:Set propagates even an equal value; write with Source:SetIfChanged to skip it)
```

`Effect`의 `fn`이 자기가 지켜보는 값을 계속 `:Set`해서 끝나지 않았습니다.

**이럴 때 납니다**

- `fn`이 한 번의 흐름에서 `{RERUN_LIMIT}`번, 곧 1만 번을 다시 돈 뒤에도 또 돌아야 할 때
- `fn`이 자기 `deps`나 그 위의 값을 계속 `:Set`할 때
- 가장 흔한 원인은 조건 없이 같은 값을 되쓰는 `fn`입니다. `source:Set`은 같은 값을 넣어도 알립니다.

첫 실행이든, 구독한 뒤 어떤 `:Set`이 깨운 실행이든 같습니다. 에러는 첫 실행이면 `q.Effect` 줄을, 그 뒤의 실행이면 반복을 시작한 `:Set` 줄을 가리킵니다.

이 한도는 [`q.debug`](/reference/core/01-quad-module/#qdebug)와 상관없이 늘 켜져 있습니다.

**고치려면**

- 되쓰기를 [`dep:SetIfChanged(c)`](/reference/core/02-source/#sourcesetifchangedv)로 합니다. 값이 같으면 아무것도 하지 않아 반복이 끝납니다.
- 이 에러가 난 `Effect`는 `fn`이 에러를 낸 것과 같아서 다시 돌지 않습니다. 고친 뒤 새 `Effect`를 만듭니다.

값이 몇 번 만에 더 바뀌지 않게 되는 되쓰기는 됩니다.

관련 항목: [`q.Effect(fn, ...deps)`](/reference/core/05-observer-effect/#qeffectfn-deps) · [`source:SetIfChanged(v)`](/reference/core/02-source/#sourcesetifchangedv)

### 폐기된 번호

업데이트로 폐기되어 더는 나오지 않는 에러 번호입니다. 옛 번호를 만났다면 아래 목록에서 지금 쓰는 번호를 찾습니다.

<details>
<summary>폐기된 번호 목록</summary>

- <a id="quad0090"></a>**Quad0090** — 4.0.0부터 같은 실수는 [`Quad0088`](#quad0088)입니다. 옛 문구: `Effect: cannot change subscription from inside fn or cleanup, or after this Effect's fn or cleanup has thrown - a thrown Effect stays dead; create a new one`
- <a id="quad0091"></a>**Quad0091** — 4.0.0부터 같은 실수는 [`Quad0089`](#quad0089)입니다. 옛 문구: `Effect: already subscribed`
- <a id="quad0097"></a>**Quad0097** — 4.0.0부터 같은 실수는 [`Quad0068`](/reference/errors/02-dispatch-bookkeeping/#quad0068)입니다. 옛 문구: `Effect: must be an array item, not the value of a {typeof(k)} key`
- <a id="quad0109"></a>**Quad0109** — 4.0.0부터 같은 실수는 [`Quad0087`](#quad0087)입니다. 옛 문구: `Observer: cannot bind an Observer from inside its own fn (or after its fn threw - a throw leaves the in-run flag up)`
- <a id="quad0110"></a>**Quad0110** — 4.0.0부터 같은 실수는 [`Quad0088`](#quad0088)입니다. 옛 문구: `Observer: cannot change subscription from inside its own fn (or after its fn threw - a throw leaves the in-run flag up)`
- <a id="quad0111"></a>**Quad0111** — 4.0.0부터 같은 실수는 [`Quad0089`](#quad0089)입니다. 옛 문구: `Observer: already subscribed`
- <a id="quad0112"></a>**Quad0112** — 4.0.0부터 같은 실수는 [`Quad0092`](#quad0092)입니다. 옛 문구: `Observer: subscribed strongly; use :Unsubscribe()`
- <a id="quad0113"></a>**Quad0113** — 4.0.0부터 같은 실수는 [`Quad0088`](#quad0088)입니다. 옛 문구: `Observer: cannot change subscription from inside its own fn (or after its fn threw - a throw leaves the in-run flag up)`
- <a id="quad0114"></a>**Quad0114** — 4.0.0부터 같은 실수는 [`Quad0089`](#quad0089)입니다. 옛 문구: `Observer: already subscribed`
- <a id="quad0115"></a>**Quad0115** — 4.0.0부터 같은 실수는 [`Quad0093`](#quad0093)입니다. 옛 문구: `Observer: only a strongly subscribed Observer can be released with :Unsubscribe() - a weakly subscribed one must be released with :WeakUnsubscribe(), and one held only by a seat must be released by clearing that seat`
- <a id="quad0116"></a>**Quad0116** — 4.0.0부터 같은 실수는 [`Quad0068`](/reference/errors/02-dispatch-bookkeeping/#quad0068)입니다. 옛 문구: `Observer: must be an array item, not the value of a {typeof(k)} key`
- <a id="quad0137"></a>**Quad0137** — 4.0.0부터 같은 실수는 [`Quad0068`](/reference/errors/02-dispatch-bookkeeping/#quad0068)입니다. 옛 문구: `{kind}: must be an array item, not the value of a {typeof(k)} key`
- <a id="quad0231"></a>**Quad0231** — 4.0.0부터 같은 실수는 [`Quad0230`](#quad0230)입니다. 옛 문구: `Effect: already bound to an Instance`
- <a id="quad0234"></a>**Quad0234** — 4.0.0부터 같은 실수는 [`Quad0230`](#quad0230)입니다. 옛 문구: `Observer: already bound to an Instance`
- <a id="quad0235"></a>**Quad0235** — 4.0.0부터 같은 실수는 [`Quad0230`](#quad0230)입니다. 옛 문구: `Observer: already bound to an Instance`
- <a id="quad0262"></a>**Quad0262** — 이제 던지지 않습니다. `state:Observer(fn)`의 첫 호출 도중에 값이 바뀌어도, 그 자리에서 다시 돌지 않습니다. 그 변경은 핸들을 놓거나 구독할 때 한 번 반영되므로, 세어서 멈출 반복이 없습니다. 콜백이 자기가 지켜보는 값이나 그 원천을 되쓰지 않습니다. [`q.debug`](/reference/core/01-quad-module/#qdebug)를 켜면 그런 되쓰기가 경고 한 줄로 드러납니다. 이 번호는 다른 에러에 다시 쓰지 않습니다. 참고: [`state:Observer(fn)`](/reference/core/05-observer-effect/#stateobserverfn). 옛 문구: `Observer: the first run did not settle after 10000 re-runs - the fn keeps setting its own target (a Source propagates even an equal value; set only when the value differs)`

</details>
