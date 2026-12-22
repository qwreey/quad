---
title: "에러 코드 — Roblox: Tween·Animate"
description: "Tween/Animate가 던지는 에러"
---
항목마다 메시지 원문과 나는 때, 고치는 법을 적습니다. 메시지의 `{…}`는 실제 값이 들어갈 자리입니다. 번호로 찾으려면 [색인](/reference/errors/00-index/)을 봅니다.


### Quad0214

```
Animate: options must be a table, e.g. Animate{ Time = ... } (got {typeof(info)})
```

`q.Animate`에 옵션 테이블이 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q.Animate(info)`의 `info`가 테이블이 아닐 때

**고치려면**

- `q.Animate { Time = ... }` 모양으로 테이블을 넘깁니다.

옵션에 리터럴로 적은 값은 `q.Animate(info)`를 부른 줄에서 검사합니다. `State`로 준 옵션 값은 값을 감쌀 때마다 검사하고, 그때 나는 에러는 `q.Tween`의 번호입니다.

관련 항목: [`q.Animate(info)`](/reference/roblox/06-tween-animate/#qanimateinfo)

### Quad0227

```
Tween:Mapped: fn must be a function (got {typeof(fn)})
```

`tween:Mapped`에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `tween:Mapped(fn)`의 `fn`이 함수가 아닐 때

**고치려면**

- 목표 값을 받아 새 목표 값을 돌려주는 함수를 넘깁니다.

관련 항목: [`tween:Mapped(fn)`](/reference/roblox/06-tween-animate/#tweenmappedfn)

### Quad0256

```
Tween:{method}: wrap must be a function (got {typeof(wrap)})
```

`tween:Mapped`나 `tween:Wrapped`의 `wrap` 자리에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `tween:Mapped(fn, wrap)`의 둘째 인자가 함수가 아닐 때
- `tween:Wrapped(wrap)`의 `wrap`이 함수가 아닐 때

메시지의 `{method}`에는 `Mapped`나 `Wrapped`가 들어갑니다.

**고치려면**

- 콜백 핸들 `cb`를 받아 새 콜백 셋 `{ Started = …, Completed = …, Cancelled = … }`을 돌려주는 함수를 넘깁니다.
- 콜백을 바꿀 필요가 없으면 `Mapped`의 둘째 인자를 뺍니다.

관련 항목: [`tween:Wrapped(wrap)`](/reference/roblox/06-tween-animate/#tweenwrappedwrap) · [`tween:Mapped(fn)`](/reference/roblox/06-tween-animate/#tweenmappedfn)

### Quad0257

```
Tween:{method}: wrap must return a callback set table (got {typeof(set)})
```

`wrap` 함수가 콜백 셋 테이블을 돌려주지 않았습니다.

**이럴 때 납니다**

- `wrap(cb)`가 테이블이 아닌 값을 돌려줄 때
- 흔히 `return`을 빠뜨려 `nil`을 돌려줄 때

**고치려면**

- 새 콜백 셋 테이블을 돌려줍니다. `return cb:Map(function(f) return … end)`나 `return { Completed = … }`처럼 씁니다.

셋에 없는 필드는 콜백이 없는 것으로 칩니다.

관련 항목: [`tween:Wrapped(wrap)`](/reference/roblox/06-tween-animate/#tweenwrappedwrap) · [`tween:Mapped(fn)`](/reference/roblox/06-tween-animate/#tweenmappedfn)

### Quad0258

```
Tween callbacks:Map: g must be a function (got {typeof(g)})
```

콜백 핸들의 `cb:Map`에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `wrap` 안에서 `cb:Map(g)`의 `g`가 함수가 아닐 때

**고치려면**

- 원래 콜백 `f`를 받아 새 콜백이나 `nil`을 돌려주는 함수를 넘깁니다.

관련 항목: [`tween:Wrapped(wrap)`](/reference/roblox/06-tween-animate/#tweenwrappedwrap) · [`tween:Mapped(fn)`](/reference/roblox/06-tween-animate/#tweenmappedfn)

### Quad0243

```
Tween: {name} must be a number (got {typeof(v)})
```

숫자여야 하는 `Tween` 옵션에 숫자가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `Time`, `RepeatCount`, `DelayTime` 중 하나가 숫자가 아닐 때

메시지의 `{name}`에는 실제 필드 이름이 들어갑니다.

**고치려면**

- 숫자를 넘깁니다.

관련 항목: [`q.Tween(opts)`](/reference/roblox/06-tween-animate/#qtweenopts)

### Quad0244

```
Tween: Reverses must be a boolean (got {typeof(opts.Reverses)})
Tween: Dedup must be a boolean (got {typeof(opts.Dedup)})
```

불리언이어야 하는 `Tween` 옵션에 불리언이 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `Reverses`가 불리언이 아닐 때
- `Dedup`이 불리언이 아닐 때

**고치려면**

- `true`나 `false`만 넘깁니다.

관련 항목: [`q.Tween(opts)`](/reference/roblox/06-tween-animate/#qtweenopts)

### Quad0246

```
Tween: {name} must be a function (got {typeof(v)})
```

콜백 옵션에 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `Started`, `Completed`, `Cancelled` 중 하나가 함수가 아닐 때
- `q.Animate { … }`의 콜백 옵션에 `State`를 넣을 때. 콜백은 `State`로 줄 수 없고, `q.Animate`를 부른 줄에서 납니다.
- `tween:Mapped(fn, wrap)`나 `tween:Wrapped(wrap)`의 `wrap`이 돌려준 셋의 값이 함수가 아닐 때

메시지의 `{name}`에는 실제 필드 이름이 들어갑니다.

**고치려면**

- 함수를 넘깁니다. `(inst, prop, value)`를 받는 함수도, 인자를 무시하는 함수도 됩니다.

관련 항목: [`q.Tween(opts)`](/reference/roblox/06-tween-animate/#qtweenopts)

### Quad0247

```
Tween: Override must be "Cancel" or "Finish"
```

`Override`에 정해진 두 문자열 말고 다른 것을 넘겼습니다.

**이럴 때 납니다**

- `Override`가 `"Cancel"`도 `"Finish"`도 아닐 때

**고치려면**

- 두 문자열 중 하나만 넘깁니다.
- 생략하면 기본값 `"Cancel"`입니다.

관련 항목: [`q.Tween(opts)`](/reference/roblox/06-tween-animate/#qtweenopts)

### Quad0248

```
Tween: options must be a table, e.g. Tween{ Value = ... } (got {typeof(opts)})
```

`q.Tween`에 옵션 테이블이 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q.Tween(opts)`의 `opts`가 테이블이 아닐 때

**고치려면**

- `q.Tween { Value = ... }` 모양으로 테이블을 넘깁니다.

관련 항목: [`q.Tween(opts)`](/reference/roblox/06-tween-animate/#qtweenopts)

### Quad0249

```
Tween: Value is required
```

`Tween`을 목표 값 없이 만들었습니다.

**이럴 때 납니다**

- `opts.Value`가 `nil`일 때
- `tween:Mapped(fn)`의 `fn`이 `nil`을 돌려줄 때

**고치려면**

- `Value` 필드를 채웁니다. `Tween`은 목표 값 없이 만들 수 없습니다.

관련 항목: [`q.Tween(opts)`](/reference/roblox/06-tween-animate/#qtweenopts)

### Quad0250

```
Tween: Value must be a plain value, not a State (animate the State instead - state:Apply(Animate{...}) or state:Compute(function() return Tween{...} end))
```

`Tween`의 `Value`에 `State`를 넣었습니다.

**이럴 때 납니다**

- `opts.Value`로 `State`를 그대로 넘길 때

`Tween`의 필드는 모두 평범한 값이어야 합니다.

**고치려면**

- `State` 쪽에 `state:Apply(q.Animate { ... })`를 붙입니다.
- 또는 `:Compute` 안에서 `q.Tween { ... }`을 만들어 돌려줍니다.

관련 항목: [`q.Tween(opts)`](/reference/roblox/06-tween-animate/#qtweenopts)

### Quad0251

```
Tween: Value must be a plain value, not None or another Tween (emit None itself to release the property)
```

`Tween`의 `Value`에 `q.None`이나 다른 `Tween`을 넣었습니다.

**이럴 때 납니다**

- `opts.Value`로 `q.None`을 넘길 때
- `opts.Value`로 다른 `Tween`을 넘길 때

**고치려면**

- 프로퍼티를 비우려면 `Tween`으로 감싸지 말고 그 자리에 `q.None` 자체를 내보냅니다.
- 단, `q.None`은 엔진이 `nil` 쓰기를 받는 자리에서만 됩니다. `UICorner`, `UIPadding` 같은 줄임 키 자리와 객체 참조 프로퍼티가 그렇습니다.
- `Size`, `BackgroundTransparency`처럼 보간되는 프로퍼티는 엔진이 `nil`을 받지 않습니다. 되돌리려면 원하는 값으로 `Tween`을 다시 내보냅니다.

관련 항목: [`q.Tween(opts)`](/reference/roblox/06-tween-animate/#qtweenopts)

### Quad0253

```
Animate: CanAnimate must be a boolean or a State<boolean> (got {typeof(canAnimateOpt)})
```

`q.Animate`의 `CanAnimate`에 불리언도 `State`도 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `CanAnimate`가 `"no"`, `0`, 함수, `q.None`처럼 불리언도 `State`도 아닐 때

`q.Animate(info)`를 부른 줄에서 납니다. `State`로 준 경우는 [`Quad0254`](#quad0254)입니다.

**고치려면**

- `true`나 `false`, 또는 `State<boolean>`을 넘깁니다.
- 함수로 조건을 계산하려면 `reduceMotion:Compute(function(s) return not s:Get() end)`처럼 `State`로 만듭니다.

`nil`을 주는 것은 됩니다. 생략한 것과 같아서 늘 애니메이션합니다.

관련 항목: [`q.Animate(info)`](/reference/roblox/06-tween-animate/#qanimateinfo)

### Quad0254

```
Animate: CanAnimate State must hold a boolean or nil (got {typeof(canAnimate)})
```

`CanAnimate`로 준 `State`가 불리언이 아닌 값을 들고 있습니다.

**이럴 때 납니다**

- `CanAnimate`의 `State`가 불리언도 `nil`도 아닌 값을 든 채로 값을 감쌀 때

`Animate`를 붙인 `State`에 값을 `:Set`하는 줄이나, 그것을 처음 꽂는 줄에서 납니다. 옵션의 `State`만 바뀌어서는 다시 감싸지 않으므로, 나쁜 값은 다음에 값이 바뀔 때 드러납니다.

**고치려면**

- 그 `State`가 `true`나 `false`만 들게 합니다.

`nil`을 드는 것은 됩니다. 생략한 것과 같습니다.

관련 항목: [`q.Animate(info)`](/reference/roblox/06-tween-animate/#qanimateinfo)

### 폐기된 번호

업데이트로 폐기되어 더는 나오지 않는 에러 번호입니다. 옛 번호를 만났다면 아래 목록에서 지금 쓰는 번호를 찾습니다.

<details>
<summary>폐기된 번호 목록</summary>

- <a id="quad0245"></a>**Quad0245** — 4.0.0부터 같은 실수는 [`Quad0244`](#quad0244)입니다. 옛 문구: `Tween: Dedup must be a boolean (got {typeof(opts.Dedup)})`
- <a id="quad0252"></a>**Quad0252** — 4.0.0부터 같은 실수는 [`Quad0018`](/reference/errors/01-core-reactive/#quad0018)입니다. 옛 문구: `Animate: Apply target must be a State (got {…}) - put the Animate on the State that feeds the field: state:Apply(q.Animate{ ... })`

</details>
