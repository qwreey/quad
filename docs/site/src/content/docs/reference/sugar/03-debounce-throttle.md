---
title: "Debounce / Throttle"
description: "시간 기반 전파 게이트의 옵션·제어 핸들·브로드캐스트와 주입 시간 op 의존"
---
값이 빠르게 여러 번 바뀔 때, 알림을 시간으로 걸러 덜 보냅니다. 검색창에 글자를 칠 때마다 검색하지 않고 입력이 멈춘 뒤 한 번만 하거나, 스크롤 위치가 바뀔 때마다 그리지 않고 일정 시간에 한 번만 그릴 때 씁니다.

`state:Apply`로 붙이고, 돌려받은 `State<T>`를 꽂거나 지켜봅니다.

```luau skip
const settled: q.State<string> = search:Apply(q.Debounce { Time = 0.3 })
```

**언제 무엇을 쓰나**

| 원하는 것 | 쓰는 것 | 예 |
|---|---|---|
| 값이 멈춘 뒤 한 번 | `q.Debounce { Time = t }` | 입력이 멈추고 0.3초 뒤에 검색 |
| 첫 값은 바로, 그 뒤로는 멈춘 뒤 한 번 | `q.Debounce { Time = t, Leading = true }` | 첫 입력에 바로 반응하고, 이어진 입력은 끝난 뒤 한 번 |
| 첫 값만 바로, 멈출 때까지 나머지는 버림 | `q.Debounce { Time = t, Leading = true, Trailing = false }` | 연타의 첫 번만 받기 |
| 멈춘 뒤 한 번, 멈추지 않아도 `m`초 안에는 한 번 | `q.Debounce { Time = t, MaxTime = m }` | 계속 치는 동안에도 1초마다 임시 저장 |
| `t`초에 많아야 한 번, 첫 값은 바로 | `q.Throttle { Time = t }` | 스크롤, 드래그 |
| `t`초에 많아야 한 번, 첫 값만 받고 나머지는 버림 | `q.Throttle { Time = t, Trailing = false }` | 버튼 연타 막기 |

둘의 다른 점은 하나입니다. `Debounce`는 값이 바뀔 때마다 기다리는 시간을 처음부터 다시 셉니다. 그래서 값이 계속 바뀌면 계속 기다립니다. `Throttle`은 기다리는 시간을 다시 세지 않습니다. 그래서 값이 계속 바뀌어도 `Time`마다 알림이 나갑니다.

이 쪽에서 창은 알림을 붙잡아 두는 `Time`초 동안을 말합니다.

**백엔드가 필요합니다**

둘 다 quad-base에 있지만 시간을 재려면 백엔드가 있어야 합니다. quad-roblox는 `task.delay`와 `task.cancel`로 잽니다. 백엔드를 설치하지 않은 모듈에서는 처음 값이 바뀔 때 [`Quad0108`](/reference/errors/06-module-backend/#quad0108)이 납니다.

이 쪽의 항목: [공통 계약](#공통-계약) · [`q.Debounce{...}`](#qdebounce) · [`q.Throttle{...}`](#qthrottle) · [옵션](#옵션) · [제어 핸들](#제어-핸들-gatehandle) · [`handle:Flush()`](#handleflush) · [`handle:Cancel()`](#handlecancel) · [팩토리 브로드캐스트](#팩토리-브로드캐스트-timedgate) · [`factory:Flush()`](#factoryflush) · [`factory:Cancel()`](#factorycancel) · [예제](#예제)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
-- 설정 모듈이 다시 내보내지 않는 타입(QuadTypes.GateHandle)을 쓸 때
const QuadTypes = require("@game/ReplicatedStorage/roblox_packages/quad_types")
```

이 쪽의 예시는 시간이 흐르는 것을 `task.delay`로 흉내 냅니다. `task.delay(0.1, f)`는 0.1초 뒤에 `f`를 부릅니다.

---

## 공통 계약

`q.Debounce { ... }`와 `q.Throttle { ... }`는 `:Apply`에 넘길 팩토리를 돌려줍니다.

**`:Apply`할 때마다**

- `:Apply` 한 번에 따로 도는 게이트 하나가 생깁니다. 자기 시계를 따로 가집니다.
- 그래서 팩토리 하나를 여러 `State`에 붙이면, 서로의 시간에 영향을 주지 않습니다.

**값과 알림**

- 붙잡는 것은 알림입니다. 값은 붙잡지 않습니다.
- 창이 열려 있는 동안에도 `:Get()`은 최신 값을 돌려줍니다.
- 창 안에서 값이 여러 번 바뀌면, 창이 끝날 때 알림이 한 번 나가고 지켜보는 쪽은 마지막 값을 읽습니다.

**같은 때에 온 신호**

- `Throttle`(`Leading = true`)에 같은 때 값이 두 번 바뀌면, 첫째는 바로 나가고 둘째는 창이 끝날 때 나갑니다.
- 창이 끝나는 때와 같은 때 바뀐 값이 창 안에 드는지는 엔진에 달렸습니다. 거기에 기대지 않습니다.

**하면 안 되는 것**

- 알림 횟수에 기대지 않습니다. 값에 기댑니다. 게이트 뒤에 게이트를 이으면, 값을 읽지 않는 `Observer`가 새 값 없이 알림을 한 번 더 받을 수 있습니다([`Blocker`](/reference/sugar/06-blocker/#blockeroff)와 같습니다).
- 알림을 받는 `Observer` 안에서 게이트 위쪽 값을 `:Set`하지 않습니다. 되써야 하면 `Effect`를 씁니다. `Effect`가 되쓴 값은 다시 같은 규칙으로 걸러집니다.
- quad는 에러를 붙잡아 게이트를 되돌리지 않습니다. 알림을 받은 쪽이 에러를 낸 뒤의 게이트 동작에 기대지 않습니다. `Leading` 게이트가 첫 값을 한 번 바로 내보내지 않으면, 앞서 난 에러가 있는지 확인합니다.

**언제 수거되나**

- 게이트를 놓으면, 마지막으로 값이 바뀐 뒤 늦어도 `Time`의 두 배 안에 수거됩니다.
- 위쪽 값이 `Time`보다 촘촘하게 계속 바뀌면 그동안은 수거되지 않습니다.
- `RunService`처럼 계속 바뀌고 모듈 내내 사는 값에 게이트를 붙였으면, 화면을 버릴 때 [`handle:Cancel()`](#handlecancel)을 부릅니다. `q.OnDestroyed`에서 부르면 됩니다.

**`tostring`**

`tostring(q.Debounce { Time = 0.3 })`은 `Debounce(Time=0.3)`입니다.

---

## `q.Debounce{...}`

값이 멈춘 뒤에 알림을 보내는 팩토리를 만듭니다.

```luau
Debounce: (opts: DebounceOptions) -> TimedGate

export type DebounceOptions = {
	read Time: number | StateMarker<number>,
	read Leading: boolean?, -- 기본 false
	read Trailing: boolean?, -- 기본 true
	read MaxTime: (number | StateMarker<number>)?,
	read Handle: RefInMarker<GateHandle?>?,
}
```

| 인자 | 설명 |
|---|---|
| `opts` | 옵션 테이블. 각 옵션은 [옵션](#옵션)에 있습니다. |

`:Apply`에 넘길 팩토리를 돌려줍니다. `state:Apply(factory)`는 값이 같은 `State<T>`를 돌려주니, 받는 줄에 타입을 적습니다.

**알림이 나가는 때**

| 옵션 | 알림 |
|---|---|
| 기본 | 값이 바뀐 뒤 `Time`초 동안 더 바뀌지 않으면 한 번 |
| `Leading = true` | 창이 닫혀 있을 때 바뀌면 바로 한 번. 창 안에서 또 바뀌었으면 멈춘 뒤 한 번 더 |
| `Leading = true, Trailing = false` | 창이 닫혀 있을 때 바뀌면 바로 한 번. 창 안에서 바뀐 것은 버립니다. |
| `MaxTime = m` | 위에 더해, 멈추지 않아도 붙잡기 시작한 뒤 `m`초가 되면 한 번 |

창 안에서 값이 바뀌면 창이 그때부터 다시 `Time`초 열립니다.

**예시**

```luau
const search = q.Source("")
const settled: q.State<string> = search:Apply(q.Debounce { Time = 0.3 })
settled:Observer(function(target)
	print(`검색: "{target:Get()}"`)
end):Subscribe()
--> 검색: ""

search:Set("q")
task.delay(0.1, function() search:Set("qu") end)
task.delay(0.2, function() search:Set("qua") end)
task.delay(1.0, function() search:Set("quad") end)
-- 0.5초: 0.2초에 친 뒤로 0.3초 동안 멈췄다
--> 검색: "qua"
-- 1.3초
--> 검색: "quad"
```

---

## `q.Throttle{...}`

`Time`초에 많아야 한 번 알림을 보내는 팩토리를 만듭니다.

```luau
Throttle: (opts: ThrottleOptions) -> TimedGate

export type ThrottleOptions = {
	read Time: number | StateMarker<number>,
	read Leading: boolean?, -- 기본 true
	read Trailing: boolean?, -- 기본 true
	read Handle: RefInMarker<GateHandle?>?,
}
```

| 인자 | 설명 |
|---|---|
| `opts` | 옵션 테이블. `Debounce`와 같고 `MaxTime`만 없습니다. |

`:Apply`에 넘길 팩토리를 돌려줍니다.

**알림이 나가는 때**

| 옵션 | 알림 |
|---|---|
| 기본 | 창이 닫혀 있을 때 바뀌면 바로 한 번. 창 안에서 또 바뀌었으면 창이 끝날 때 한 번 |
| `Leading = false` | 창 안에서 바뀐 것을 창이 끝날 때 한 번 |
| `Trailing = false` | 창이 닫혀 있을 때 바뀌면 바로 한 번. 창 안에서 바뀐 것은 버립니다. |

창 안에서 값이 바뀌어도 창은 다시 열리지 않습니다. 창이 끝나며 알림이 나가면, 그때부터 새 창이 열립니다.

**예시**

```luau
const scroll = q.Source(0)
const shown: q.State<number> = scroll:Apply(q.Throttle { Time = 0.32 })
shown:Observer(function(target)
	print("그리기:", target:Get())
end):Subscribe()
--> 그리기: 0

-- 0.1초마다 여덟 번 바뀐다
for i = 1, 8 do
	task.delay(i * 0.1, function()
		scroll:Set(i * 10)
	end)
end
--> 그리기: 10
--> 그리기: 40
--> 그리기: 70
--> 그리기: 80
```

0.1초에 바뀐 10은 바로 나갑니다. 그 뒤로는 0.42초, 0.74초, 1.06초에 창이 끝나며 그때의 마지막 값이 나갑니다.

---

## 옵션

| 옵션 | Debounce 기본값 | Throttle 기본값 | 설명 |
|---|---|---|---|
| `Time` | 꼭 줍니다 | 꼭 줍니다 | 창의 길이(초). 숫자나 `State<number>` |
| `Leading` | `false` | `true` | 창이 닫혀 있을 때 바뀐 값을 바로 내보낼지 |
| `Trailing` | `true` | `true` | 창이 끝날 때 붙잡아 둔 것을 내보낼지 |
| `MaxTime` | nil | 없는 옵션 | 멈추지 않아도 이 시간 안에는 내보냅니다. 숫자나 `State<number>` |
| `Handle` | nil | nil | 게이트를 손으로 다룰 [제어 핸들](#제어-핸들-gatehandle)을 받을 `Ref` |

모르는 키는 에러 없이 무시합니다. [`q.debug`](/reference/core/01-quad-module/#qdebug)를 켜면 모르는 키를 한 줄로 알려 줍니다.

**`Time`**

- 음수, NaN, `math.huge`는 받지 않습니다.
- `0`은 받습니다. 다만 바로 나가지 않고, Roblox에서는 다음 프레임 즈음에 나갈 수 있습니다.

**`Leading`과 `Trailing`**

- 기본값을 채운 뒤 둘 다 `false`면 에러입니다. 아무것도 나가지 않기 때문입니다.
- `Debounce`는 `Leading`의 기본값이 `false`라서, `Trailing = false`만 주면 에러입니다. `Leading = true`를 함께 줍니다.

**`MaxTime`**

- `Debounce`에만 있습니다. `Throttle`에 주면 에러입니다.
- 붙잡아 둔 것이 있고 `Trailing`이 `true`일 때만 셉니다. `Trailing = false`면 아무 일도 하지 않고, 값을 읽지도 검사하지도 않습니다.
- 내보낸 시점이 아니라 그다음 붙잡은 값부터 셉니다. 그래서 값이 쉬지 않고 바뀌면 실제 간격은 `MaxTime`에 그 틈이 더해집니다. 0.1초마다 바뀌고 `MaxTime = 1`이면 1.0초에서 1.1초 사이입니다.
- `MaxTime`으로 내보낸 뒤에는 창을 다시 `Time`만큼 열지 않습니다. 그래서 `MaxTime`이 `Time`보다 짧으면 간격도 `Time`보다 짧아집니다. `MaxTime = 0`이면 값이 바뀔 때마다 다음 타이머 때 나갑니다.

**`Time`과 `MaxTime`에 `State<number>`를 주면**

- 지켜보지 않고, 필요할 때 읽습니다.
- `Time`은 창을 열 때마다 읽습니다. 값이 바뀌어 창을 열 때, 창이 끝나 다시 열 때, `Flush` 뒤입니다.
- `MaxTime`은 값이 바뀔 때마다 읽습니다.
- 이미 재고 있는 시간은 그대로 갑니다. 바꾼 값은 다음에 여는 창부터 씁니다.

**`Handle`**

- `q.Ref<<QuadTypes.GateHandle?>>(nil)`을 넘깁니다.
- `--!strict`에서 다른 타입의 `Ref`(예: `q.Ref<<Frame?>>(nil)`)는 타입 에러입니다([Ref를 받는 자리](/reference/core/07-ref/#ref를-받는-자리--마커와-뷰)).

**에러**

옵션 에러는 `q.Debounce`나 `q.Throttle`을 부른 줄에서 납니다. 메시지의 이름 자리는 부른 쪽에 따라 바뀝니다.

| 코드 | 때 |
|---|---|
| [`Quad0045`](/reference/errors/01-core-reactive/#quad0045) | `opts`가 테이블이 아닐 때 |
| [`Quad0040`](/reference/errors/01-core-reactive/#quad0040) | `Time`이 없을 때 |
| [`Quad0041`](/reference/errors/01-core-reactive/#quad0041) | `Time`이나 `MaxTime`이 음수, NaN, `math.huge`이거나 숫자도 `State`도 아닐 때 |
| [`Quad0042`](/reference/errors/01-core-reactive/#quad0042) | `Leading`이나 `Trailing`이 불리언이 아닐 때 |
| [`Quad0047`](/reference/errors/01-core-reactive/#quad0047) | `Handle`이 `Ref`가 아닐 때 |
| [`Quad0048`](/reference/errors/01-core-reactive/#quad0048) | `Leading`과 `Trailing`이 둘 다 `false`일 때 |
| [`Quad0046`](/reference/errors/01-core-reactive/#quad0046) | `Throttle`에 `MaxTime`을 줄 때 |
| [`Quad0039`](/reference/errors/01-core-reactive/#quad0039) | `Time`이나 `MaxTime`에 준 `State`의 값이 읽는 때에 맞지 않을 때 |
| [`Quad0018`](/reference/errors/01-core-reactive/#quad0018) | `:Apply`를 부른 것이 `State`가 아닐 때 |
| [`Quad0044`](/reference/errors/01-core-reactive/#quad0044) | 이미 채워진 `Handle`을 넘겨 `:Apply`할 때 |

`Quad0039`가 나는 줄은 읽는 때에 따라 다릅니다.

| 읽는 때 | 에러가 나는 곳 |
|---|---|
| 값이 바뀌어 창을 열 때 | 그 `:Set` 줄 |
| `Flush` 뒤 창을 다시 열 때 | 그 `Flush` 줄 |
| 창이 끝나 다시 열 때 | 타이머 안. Roblox에서는 `task`의 에러 출력으로 보입니다. |

`Time`이나 `MaxTime`에 넘긴 `State`가 음수나 nil이 되지 않게 합니다. quad는 이 에러를 붙잡아 게이트를 되돌리지 않습니다.

**예시**

`MaxTime`은 값이 멈추지 않아도 알림을 내보냅니다.

```luau
const typed = q.Source(0)
const saved: q.State<number> = typed:Apply(q.Debounce { Time = 0.3, MaxTime = 0.75 })
saved:Observer(function(target)
	print("임시 저장:", target:Get())
end):Subscribe()
--> 임시 저장: 0

-- 0.1초마다 열다섯 번 바뀐다
for i = 1, 15 do
	task.delay(i * 0.1, function()
		typed:Set(i * 10)
	end)
end
-- 0.85초: 0.1초부터 붙잡은 지 0.75초
--> 임시 저장: 80
-- 1.65초: 0.9초부터 붙잡은 지 0.75초
--> 임시 저장: 150
```

`MaxTime`이 없으면 1.8초에 `150` 한 번만 나갑니다.

---

## 제어 핸들 (`GateHandle`)

`Handle` 옵션에 넘긴 `Ref`에는 `:Apply`하는 그 자리에서 제어 핸들이 담깁니다. 화면에 꽂을 때가 아닙니다. `ref:Unwrap()`으로 꺼내 씁니다.

```luau
export type GateHandle = {
	read Flush: (self: GateHandle) -> (),
	read Cancel: (self: GateHandle) -> (),
}
```

**하면 안 되는 것**

- `Ref` 하나는 `:Apply` 하나에만 씁니다. 팩토리를 여러 `State`에 붙이며 같은 `Handle`을 넘기면 둘째 `:Apply`에서 [`Quad0044`](/reference/errors/01-core-reactive/#quad0044)가 납니다.
- 처음 값이 nil이 아닌 `Ref`도 같은 에러가 납니다.

게이트 여럿을 한꺼번에 다루려면 `Handle` 대신 [팩토리 브로드캐스트](#팩토리-브로드캐스트-timedgate)를 씁니다.

---

## `handle:Flush()`

붙잡아 둔 알림을 지금 내보냅니다.

```luau
Flush: (self: GateHandle) -> ()
```

아무것도 돌려주지 않습니다.

**동작**

- 붙잡아 둔 것이 있으면 지금 내보내고, 창을 지금부터 다시 엽니다.
- 붙잡아 둔 것이 없으면 아무것도 하지 않습니다. 열린 창도 그대로 둡니다.

**하면 안 되는 것**

- 이 게이트가 내보낸 알림을 받는 함수 안에서, 같은 게이트의 `Flush`나 `Cancel`을 부르지 않습니다. 팩토리 브로드캐스트로 불러도 같습니다. 그 함수 밖에서 부릅니다.
- [`q.debug`](/reference/core/01-quad-module/#qdebug)를 켜면 이런 호출을 한 줄로 알려 줍니다. 동작은 그대로입니다.

**예시**

```luau
const search = q.Source("")
const handle = q.Ref<<QuadTypes.GateHandle?>>(nil)
const settled: q.State<string> = search:Apply(q.Debounce { Time = 0.3, Handle = handle })
settled:Observer(function(target)
	print(`검색: "{target:Get()}"`)
end):Subscribe()
--> 검색: ""

search:Set("quad")
handle:Unwrap():Flush() -- 0.3초를 기다리지 않는다
--> 검색: "quad"
handle:Unwrap():Flush() -- 붙잡은 것이 없어 아무것도 하지 않는다
```

---

## `handle:Cancel()`

붙잡아 둔 알림을 버리고 창을 닫습니다.

```luau
Cancel: (self: GateHandle) -> ()
```

아무것도 돌려주지 않습니다.

**동작**

- 알림은 나가지 않습니다.
- 값은 그대로라 `:Get()`은 최신 값을 돌려줍니다. 버리는 것은 알림입니다.
- 그다음 바뀐 값은 처음처럼 걸러집니다.

이 게이트가 내보낸 알림을 받는 함수 안에서 부르지 않습니다([`handle:Flush()`](#handleflush)와 같습니다).

**예시**

```luau
const search = q.Source("")
const handle = q.Ref<<QuadTypes.GateHandle?>>(nil)
const settled: q.State<string> = search:Apply(q.Debounce { Time = 0.3, Handle = handle })
settled:Observer(function(target)
	print(`검색: "{target:Get()}"`)
end):Subscribe()
--> 검색: ""

search:Set("quad")
handle:Unwrap():Cancel()
print(settled:Get()) --> quad
-- 0.3초가 지나도 알림은 나가지 않는다
```

---

## 팩토리 브로드캐스트 (`TimedGate`)

`q.Debounce`와 `q.Throttle`이 돌려준 팩토리에도 `Flush`와 `Cancel`이 있습니다. 그 팩토리로 만든 게이트 모두에 한꺼번에 부릅니다.

```luau
export type TimedGate = {
	read Flush: (self: TimedGate) -> (),
	read Cancel: (self: TimedGate) -> (),
	read __apply: (self: any, state: any) -> any,
}
```

팩토리는 자기가 만든 게이트를 붙잡아 두지 않습니다. 게이트를 놓으면 목록에서도 빠집니다.

---

## `factory:Flush()`

그 팩토리로 만든 게이트 모두에 [`handle:Flush()`](#handleflush)를 부릅니다.

```luau
Flush: (self: TimedGate) -> ()
```

**예시**

```luau
const gate = q.Throttle { Time = 0.5, Leading = false }
const x = q.Source(0)
const y = q.Source(0)
const shownX: q.State<number> = x:Apply(gate)
const shownY: q.State<number> = y:Apply(gate)

local calls = 0
shownX:Observer(function()
	calls += 1
end):Subscribe()
shownY:Observer(function()
	calls += 1
end):Subscribe()
calls = 0

x:Set(10)
y:Set(20)
print(calls) --> 0
gate:Flush() -- 0.5초를 기다리지 않는다
print(calls) --> 2
```

게이트 둘에 하나씩 알림이 나갔습니다. 어느 게이트가 먼저인지는 정해져 있지 않습니다.

---

## `factory:Cancel()`

그 팩토리로 만든 게이트 모두에 [`handle:Cancel()`](#handlecancel)을 부릅니다.

```luau
Cancel: (self: TimedGate) -> ()
```

**예시**

```luau
const gate = q.Debounce { Time = 0.3 }
const x = q.Source(0)
const shownX: q.State<number> = x:Apply(gate)
shownX:Observer(function(target)
	print("x:", target:Get())
end):Subscribe()
--> x: 0

x:Set(10)
gate:Cancel()
-- 0.3초가 지나도 알림은 나가지 않는다
print(shownX:Get()) --> 10
```

---

## 예제

검색창 하나에 디바운스를 붙이고, 엔터를 치면 기다리지 않고 바로 검색합니다. 입력이 1초 넘게 이어지면 그사이에도 한 번 검색합니다.

```luau
const searchInput = q.Source("")
const handle = q.Ref<<QuadTypes.GateHandle?>>(nil)
const debounced: q.State<string> = searchInput:Apply(q.Debounce {
	Time = 0.3,
	MaxTime = 1.0,
	Handle = handle,
})

const box = q.Elem "TextBox" {
	Text = searchInput,
	FocusLost = function(enterPressed: boolean)
		if enterPressed then
			handle:Unwrap():Flush()
		end
	end,

	debounced:Observer(function(target)
		print("검색:", target:Get())
	end),
}
```

---

## 관련

- [Ref](/reference/core/07-ref/): `Handle`이 받는 `Ref`와 [`ref:Unwrap()`](/reference/core/07-ref/#refunwrap)
- [Blocker](/reference/sugar/06-blocker/): 시간 대신 손으로 알림을 붙잡을 때
- [네트워크·입력 브리지](/how-to/04-network-and-input-bridge/): 바깥 이벤트를 `Source`로 들여올 때
- [2.x에서 옮겨오기](/how-to/08-migrating-from-v1/)
