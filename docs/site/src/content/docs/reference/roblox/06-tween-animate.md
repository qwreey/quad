---
title: "Tween과 Animate"
description: "값에 트윈을 거는 q.Tween, State의 값마다 트윈을 거는 :Apply(q.Animate), 프로퍼티에 트윈이 왔을 때의 동작(첫 세팅, Dedup, Override, 콜백)"
---
`q.Tween { … }`은 "이 값으로 움직여라"를 값 하나로 만든 것입니다. 프로퍼티 자리에 평범한 값 대신 놓으면 quad가 TweenService의 트윈으로 재생합니다. `q.Animate { … }`는 `State`의 값이 바뀔 때마다 그 값을 `Tween`으로 감싸는 [`:Apply`](/reference/core/03-state/) 함수입니다.

| 하려는 것 | 항목 |
|---|---|
| 값마다 옵션을 정해 움직이기 | [`q.Tween(opts)`](#qtweenopts) |
| 옵션은 두고 값만 바꾸기 | [`tween:Mapped(fn)`](#tweenmappedfn) |
| 콜백만 바꾸기 | [`tween:Wrapped(wrap)`](#tweenwrappedwrap) |
| 값이 `Tween`인지 보기 | [`q.isTween(x)`](#qistweenx) |
| 옵션이 늘 같은 `State`를 움직이기 | [`q.Animate(info)`](#qanimateinfo) |
| 프로퍼티에 `Tween`이 왔을 때 무엇이 되는가 | [프로퍼티에서의 동작](#프로퍼티에서의-동작) |

쓰는 법은 [시작하기 18장](/getting-started/18-animation/)에 있습니다. 옵션의 이름이 Roblox `TweenInfo`의 것이라 셋 다 `quad-roblox`가 설치합니다.

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
const RobloxModule = require("@game/ReplicatedStorage/roblox_packages/quad_roblox") -- Tween<T> 타입
```

---

## `q.Tween(opts)`

값 하나와 움직일 옵션을 담은 `Tween<T>`를 만듭니다.

```luau skip
export type TweenConstructor = <T>(opts: TweenOptions<T>) -> Tween<T>

export type TweenOverride = "Cancel" | "Finish"
export type TweenOptions<T> = {
	read Value: T,                       -- 필수. 평범한 값이어야 한다
	read Info: TweenInfo?,               -- 있으면 아래 편의 필드를 모두 무시한다
	read Time: number?,
	read Style: Enum.EasingStyle?,
	read Direction: Enum.EasingDirection?,
	read RepeatCount: number?,
	read Reverses: boolean?,
	read DelayTime: number?,
	read Override: TweenOverride?,       -- 기본 "Cancel"
	read Dedup: boolean?,                -- 기본 true
	read Started: TweenCallback<T>?,
	read Completed: TweenCallback<T>?,
	read Cancelled: TweenCallback<T>?,
}

export type TweenCallback<T> = (inst: Instance, prop: string, value: T) -> ()
```

| 옵션 | 설명 |
|---|---|
| `Value` | 움직여 갈 값. 평범한 값만 받습니다. |
| `Info` | `TweenInfo`. 주면 편의 필드(`Time`, `Style`, `Direction`, `RepeatCount`, `Reverses`, `DelayTime`)를 무시합니다. |
| 편의 필드 | `Info`가 없을 때 `TweenInfo.new`로 모읍니다. 빠진 자리는 엔진의 기본값입니다. |
| `Override` | `"Cancel"`(기본) 또는 `"Finish"`. 뜻은 [교체 순서와 `Override`](#프로퍼티에서의-동작)에 있습니다. |
| `Dedup` | 기본은 켜짐입니다. `false`면 같은 목표라도 다시 재생합니다. |
| `Started`, `Completed`, `Cancelled` | `(inst, prop, value)`를 받는 함수. 인자가 필요 없으면 `function() … end`로 적어도 됩니다. 불리는 때는 [프로퍼티에서의 동작](#프로퍼티에서의-동작)에 있습니다. |

얼려 둔 `Tween<T>`를 돌려줍니다. 넘긴 옵션 테이블은 복사하므로, 나중에 그 테이블을 고쳐도 만든 값은 그대로입니다.

**동작**

- `Info` 없이 `Time = 0`이고 `DelayTime`, `RepeatCount`, `Reverses`가 없거나 0이나 거짓이면 트윈을 만들지 않고 값을 그 자리에서 씁니다. 콜백은 [첫 세팅](#프로퍼티에서의-동작)과 같은 규칙으로 불립니다.
- 모르는 옵션 키는 무시합니다. `--!strict`도 테이블 리터럴의 남는 키는 잡지 못합니다. `q.debug = true`면 모르는 키를 한 줄로 알려 줍니다([`q.debug`](/reference/core/01-quad-module/#qdebug)).
- `Info`, `Style`, `Direction`은 만들 때 검사하지 않습니다. 타입을 우회한 값은 엔진이 에러를 냅니다.
- `q.debug = true`면 `Info`와 편의 필드를 같이 준 것도 한 줄로 알려 줍니다.
- `tostring(tween)`은 `Tween(10, 0.3s)`처럼 목표 값과 `Time`을 보여 줍니다. `Info`를 줬으면 `Tween(10, Info)`입니다.
- 콜백 셋이 언제, 몇 번, 어떤 순서로 불리는지는 Unstable입니다. SemVer가 보증하지 않습니다([안정성](/reference/00-index/#안정성)).

**하면 안 되는 것**

- `Value`에 `State`를 넣지 않습니다. `State`를 움직이려면 [`state:Apply(q.Animate { … })`](#qanimateinfo)를 붙이거나, `:Compute` 안에서 `q.Tween`을 만들어 돌려줍니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0248`](/reference/errors/08-roblox-tween/#quad0248) | 옵션이 테이블이 아닐 때 |
| [`Quad0249`](/reference/errors/08-roblox-tween/#quad0249) | `Value`가 없을 때 |
| [`Quad0243`](/reference/errors/08-roblox-tween/#quad0243) | `Time`, `RepeatCount`, `DelayTime`이 숫자가 아닐 때 |
| [`Quad0244`](/reference/errors/08-roblox-tween/#quad0244) | `Reverses`나 `Dedup`이 불리언이 아닐 때 |
| [`Quad0247`](/reference/errors/08-roblox-tween/#quad0247) | `Override`가 `"Cancel"`도 `"Finish"`도 아닐 때 |
| [`Quad0246`](/reference/errors/08-roblox-tween/#quad0246) | `Started`, `Completed`, `Cancelled`가 함수가 아닐 때 |
| [`Quad0250`](/reference/errors/08-roblox-tween/#quad0250) | `Value`가 `State`일 때 |
| [`Quad0251`](/reference/errors/08-roblox-tween/#quad0251) | `Value`가 `q.None`이거나 다른 `Tween`일 때. 프로퍼티를 비우려면 `q.None` 자체를 넣습니다. |

**예시**

```luau continue
const open = q.Source(false)

const transparency: q.State<RobloxModule.Tween<number>> = open:Compute(function(self: q.StateData<boolean>): RobloxModule.Tween<number>
	return q.Tween({
		Value = if self:Get() then 0 else 0.8,
		Time = 0.25,
		Style = Enum.EasingStyle.Quart,
		Direction = Enum.EasingDirection.Out,
		Override = "Finish",
	})
end)

const panel = q.Elem "Frame" { BackgroundTransparency = transparency }
print(panel.BackgroundTransparency) --> 0.8
print(tostring(transparency:Get())) --> Tween(0.8, 0.25s)
-- 처음 쓰는 값은 움직이지 않고 바로 찍힌다. open:Set(true)부터 움직인다
```

**더 알고 싶다면** — [시작하기 18장 1절](/getting-started/18-animation/#1-값을-감싸는-qtween)

---

## `tween:Mapped(fn)`

옵션은 그대로 두고 `Value`만 `fn(Value)`로 바꾼 새 `Tween`을 돌려줍니다.

```luau
Mapped: <T, U>(self: TweenData<T>, fn: (T) -> U, wrap: ((cb: TweenCallbackHandle) -> TweenCallbacks)?) -> Tween<U>
```

| 인자 | 설명 |
|---|---|
| `fn` | 원래 값을 받아 새 값을 돌려주는 함수 |
| `wrap` | 주면 콜백 셋도 같은 사본에서 바꿉니다. 뜻은 [`tween:Wrapped`](#tweenwrappedwrap)와 같습니다. |

새 `Tween<U>`를 돌려줍니다. 원래 것은 그대로입니다.

**동작**

- 콜백은 그대로 옮깁니다. 콜백이 받는 `value`는 바뀐 값입니다.
- 결과를 다시 검사합니다. `fn`이 `nil`을 돌려주면 `Quad0249`가 납니다.
- 옵션을 상수로 두고 값만 갈아 끼울 때 씁니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0227`](/reference/errors/08-roblox-tween/#quad0227) | `fn`이 함수가 아닐 때 |
| [`Quad0249`](/reference/errors/08-roblox-tween/#quad0249) | `fn`이 `nil`을 돌려줄 때 |

**예시**

```luau continue
const FADE = q.Tween({ Value = 0, Time = 0.15 })

const shown = FADE:Mapped(function(v: number): number
	return 1
end)
print(tostring(FADE), tostring(shown)) --> Tween(0, 0.15s) Tween(1, 0.15s)
```

---

## `tween:Wrapped(wrap)`

값은 그대로 두고 콜백 셋만 바꾼 새 `Tween`을 돌려줍니다. Unstable입니다. 콜백 셋의 정의에 따라 함께 바뀔 수 있습니다([안정성](/reference/00-index/#안정성)).

```luau
Wrapped: <T>(self: TweenData<T>, wrap: (cb: TweenCallbackHandle) -> TweenCallbacks) -> Tween<T>

export type TweenCallbacks = {
	read Started: TweenCallback<any>?,
	read Completed: TweenCallback<any>?,
	read Cancelled: TweenCallback<any>?,
}
export type TweenCallbackHandle = TweenCallbacks & {
	Map: (self: TweenCallbacks, g: (f: TweenCallback<any>) -> TweenCallback<any>?) -> TweenCallbacks,
}
```

| 인자 | 설명 |
|---|---|
| `wrap` | 원래 콜백 셋을 보는 `cb`를 받아 새 콜백 셋을 돌려주는 함수. 한 번 불립니다. |

`cb`로 할 수 있는 것은 이렇습니다.

| | 무엇 |
|---|---|
| `cb.Started`, `cb.Completed`, `cb.Cancelled` | 원래 함수. 없으면 `nil`입니다. |
| `cb:Map(g)` | 있는 콜백마다 `g(f)`를 적용한 새 셋 |

새 `Tween<T>`를 돌려줍니다. 돌려준 셋이 원래와 같은 함수들이면 원래 것을 돌려줍니다.

**동작**

- `wrap`이 돌려준 셋이 새 `Tween`의 콜백 전부입니다. 빠뜨린 콜백은 없어지고, 원래 없던 콜백을 붙일 수도 있습니다.
- 같은 `Tween`을 여러 프로퍼티에 걸면 콜백도 프로퍼티마다 불립니다. 한 번만 받으려면 `prop`으로 거릅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0256`](/reference/errors/08-roblox-tween/#quad0256) | `wrap`이 함수가 아닐 때 |
| [`Quad0257`](/reference/errors/08-roblox-tween/#quad0257) | `wrap`이 테이블이 아닌 것을 돌려줄 때 |
| [`Quad0258`](/reference/errors/08-roblox-tween/#quad0258) | `cb:Map`의 `g`가 함수가 아닐 때 |
| [`Quad0246`](/reference/errors/08-roblox-tween/#quad0246) | 돌려준 셋의 값이 함수가 아닐 때 |

**예시**

```luau continue
const fade = q.Tween({
	Value = 0,
	Time = 0.2,
	Completed = function(_inst, prop, _value)
		print("완료", prop)
	end,
})

-- 두 프로퍼티에 걸되, 완료는 BackgroundTransparency에서만 알린다
const once = fade:Wrapped(function(cb)
	return cb:Map(function(f)
		return function(inst, prop, value)
			if prop == "BackgroundTransparency" then
				f(inst, prop, value)
			end
		end
	end)
end)

const label = q.Elem "TextLabel" { BackgroundTransparency = once, TextTransparency = once }
--> 완료 BackgroundTransparency
```

---

## `q.isTween(x)`

그 값이 `Tween`인지 봅니다.

```luau
isTween: (x: any) -> boolean
```

`Tween`이면 `true`를 돌려줍니다. 모양이 같은 평범한 테이블은 `false`입니다([술어](/reference/core/11-predicates/)).

`State`가 담은 값을 직접 읽어 갈라야 하는 드문 자리에서 씁니다.

**예시**

```luau continue
print(q.isTween(q.Tween({ Value = 0 })), q.isTween({ Value = 0 })) --> true false
```

---

## `q.Animate(info)`

`State`의 값이 바뀔 때마다 그 값을 `Tween`으로 감싸는, `:Apply`에 넘기는 함수를 만듭니다.

```luau skip
export type AnimateFn = (info: AnimateInfo) -> (self: any) -> State<Tween<any>>

export type AnimateInfo = {
	-- Tween의 옵션과 같되(Value 제외), 각 자리에 State도 온다
	read Info: (TweenInfo | StateMarker<TweenInfo>)?,
	read Time: (number | StateMarker<number>)?,
	read Style: (Enum.EasingStyle | StateMarker<Enum.EasingStyle>)?,
	read Direction: (Enum.EasingDirection | StateMarker<Enum.EasingDirection>)?,
	read RepeatCount: (number | StateMarker<number>)?,
	read Reverses: (boolean | StateMarker<boolean>)?,
	read DelayTime: (number | StateMarker<number>)?,
	read Override: (TweenOverride | StateMarker<TweenOverride>)?,
	read CanAnimate: (boolean | StateMarker<boolean>)?, -- 기본 true
	read Dedup: (boolean | StateMarker<boolean>)?,
	read Started: TweenCallback<any>?,   -- Tween에 그대로 실린다(State 불가)
	read Completed: TweenCallback<any>?,
	read Cancelled: TweenCallback<any>?,
}
```

| 옵션 | 설명 |
|---|---|
| `q.Tween`과 같은 이름 | `Value`를 뺀 옵션. 콜백 셋 말고는 `State`로 줄 수 있습니다. |
| `CanAnimate` | `false`면 감싸지 않고 값을 그대로 내보냅니다. 모션 줄이기 설정에 씁니다. 생략하면 늘 움직입니다. |

`:Apply`에 넘길 함수를 돌려줍니다. `state:Apply(q.Animate { … })`는 새 `State`를 돌려줍니다.

**결과는 `Tween` 값의 State입니다.** 그 `State`의 `:Get()`은 원래 값(`number`, `Color3` 등)이 아니라 그 값을 목표로 든 `Tween`입니다(`State<Tween<T>>`). 프로퍼티 자리에 꽂는 데만 씁니다.

**동작**

- 다시 감싸는 것은 원래 `State`의 값이 바뀔 때뿐입니다. 옵션의 `State`가 바뀌면 다음 값부터 새 옵션이 쓰입니다.
- 그래서 `CanAnimate`를 꺼도 이미 도는 끝나지 않는 트윈(`RepeatCount = -1`)은 멈추지 않습니다. 원래 `State`에 값을 다시 `:Set`하면 같은 값이어도 멈춥니다.
- `CanAnimate`가 거짓이어도 콜백이 하나라도 있으면 `Time = 0`인 `Tween`으로 내보냅니다. 값은 바로 찍히고 `Started`와 `Completed`가 그 자리에서 불립니다. `DelayTime` 같은 다른 옵션은 싣지 않습니다.
- `nil`과 [`q.None`](/reference/core/10-lifetime-sentinels/#qnone)은 감싸지 않고 그대로 내보냅니다.
- 값이 바뀔 때마다 새 `Tween`을 만듭니다. 같은 목표를 다시 재생하지 않는 것은 [`Dedup`](#프로퍼티에서의-동작)입니다.
- 리터럴로 준 옵션은 `q.Animate(info)`를 부른 줄에서 검사합니다. `State`로 준 옵션은 값을 감쌀 때마다 검사합니다.

**하면 안 되는 것**

- 결과 `State`에서 다시 `:Compute`하지 않습니다. 함수가 `Tween`을 받습니다. "거의 투명한가" 같은 값은 `Animate`를 붙이기 전의 `State`에서 만듭니다.
- `attempt to compare table < number` 같은 에러가 나면, `Animate`를 붙인 `State`에서 `:Compute`하고 있지 않은지 봅니다.
- `Modifier`나 `Tag`의 `:Apply`에 넘기지 않습니다. `State`의 `:Apply`에만 씁니다.
- `Modifier` setter의 변환 함수 자리에 넘기지 않습니다. 필드가 이미 `State`를 들고 있으면 에러 없이 지나갑니다. 그 필드에 흘리는 `State` 쪽에 `:Apply(q.Animate { … })`를 붙입니다.

**`--!strict`에서**

- 사슬이 주석 없는 인라인 `:Compute`에서 시작하면 결과 타입을 검사하지 않습니다. `local fade: State<number> = src:Compute(…):Apply(q.Animate { … })`처럼 틀린 주석도 지납니다([실전 레시피 01장 5절](/how-to/01-component-conventions/#5---strict에서-더-적는-타입)).

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0214`](/reference/errors/08-roblox-tween/#quad0214) | 옵션이 테이블이 아닐 때 |
| [`Quad0246`](/reference/errors/08-roblox-tween/#quad0246) | 콜백을 `State`로 줄 때. `q.Animate(info)` 줄에서 납니다. |
| [`Quad0253`](/reference/errors/08-roblox-tween/#quad0253) | `CanAnimate`가 불리언도 `State`도 아닐 때(`"no"`, `0`, 함수 등) |
| [`Quad0254`](/reference/errors/08-roblox-tween/#quad0254) | `CanAnimate`의 `State`가 불리언이 아닌 값을 들 때. 그 값으로 감쌀 때 납니다. `nil`은 생략과 같습니다. |
| [`Quad0018`](/reference/errors/01-core-reactive/#quad0018) | `State`가 아닌 것의 `:Apply`에 넘길 때. 비었거나 평범한 값을 든 `Modifier` 필드의 변환 자리에 넘길 때도 납니다. |

**예시**

```luau continue
const alpha = q.Source(0)
const reduceMotion = q.Source(false)

const animated = alpha:Apply(q.Animate({
	Time = 0.3,
	CanAnimate = reduceMotion:Compute(function(self: q.StateData<boolean>): boolean
		return not self:Get()
	end),
}))
const box = q.Elem "Frame" { BackgroundTransparency = animated }
print(tostring(animated:Get())) --> Tween(0, 0.3s)

reduceMotion:Set(true)
alpha:Set(0.5) -- 모션을 껐으니 감싸지 않고 바로 쓴다
print(q.isTween(animated:Get()), box.BackgroundTransparency) --> false 0.5
```

**더 알고 싶다면** — [시작하기 18장 2절](/getting-started/18-animation/#2-옵션이-늘-같을-때--applyqanimate---)

---

## 프로퍼티에서의 동작

프로퍼티에 `Tween`이 오면 quad는 그 인스턴스의 그 프로퍼티마다 마지막 목표를 기억해 두고, 그것을 보고 무엇을 할지 정합니다.

**첫 세팅은 스냅합니다**

quad가 그 인스턴스의 그 프로퍼티를 처음 쓸 때는 값이 `Tween`이어도 움직이지 않고 `Value`를 바로 씁니다. 화면에 처음 나타나는 순간에 진입 애니메이션이 돌지 않습니다.

```luau continue
const size = q.Source(q.Tween({ Value = 0.5, Time = 0.3 }))
const frame = q.Elem "Frame" { BackgroundTransparency = size }
print(frame.BackgroundTransparency) --> 0.5
-- 다음 :Set부터 움직인다
```

**같은 목표는 다시 재생하지 않습니다 — `Dedup`**

들어온 `Tween`의 `Value`가 기억해 둔 목표와 같으면 아무것도 하지 않습니다. 도는 트윈은 계속 돌고, 끝난 트윈을 다시 재생하지도 않습니다.

- `Value`만 견줍니다. `Time`, `Style` 같은 옵션은 견주지 않습니다.
- 엔진의 `==`로 견줍니다. `UDim.new(0, 8)` 두 개는 같습니다.
- 평범한 값이 쓰인 자리에는 기억한 목표가 없어, 거기 온 `Tween`은 늘 재생됩니다.
- 건너뛴 `Tween`의 콜백은 불리지 않습니다. 끝까지 가는 콜백은 그 트윈을 실제로 시작한 `Tween`의 것입니다.
- `q.Tween { …, Dedup = false }`로 끄면 같은 목표라도 매번 다시 시작합니다.

**같은 목표를 보냈는데 움직이지 않을 때**

- 기억한 목표는 프로퍼티의 실제 값이 아닙니다. 사용자의 드래그나 코드의 직접 대입으로 프로퍼티가 바뀐 뒤 같은 목표를 보내면 돌아가지 않습니다. 이런 자리에는 `Dedup = false`를 줍니다([끌어다 놓으면 제자리로 돌아가는 카드](/how-to/04-network-and-input-bridge/#끌어다-놓으면-제자리로-돌아가는-카드)).
- `Reverses = true` 트윈도 같습니다. 끝나면 시작값에 서 있지만 기억한 목표는 끝값이라, 같은 목표로 두 번째부터는 건너뜁니다.
- 같은 목표로 다시 보냈는데 움직이지 않으면, 그 사이에 프로퍼티를 quad 밖에서 바꾸지 않았는지 봅니다.

**교체 순서와 `Override`**

도는 트윈은 새 값을 쓰기 전에 취소합니다. 그다음 들어오는 `Tween`의 `Override`를 봅니다.

| `Override` | 뜻 |
|---|---|
| `"Cancel"`(기본) | 지금 위치에서 이어 새 트윈을 시작합니다. |
| `"Finish"` | 앞선 트윈의 목표로 먼저 옮긴 뒤 새 트윈을 시작합니다. |

평범한 값이 들어오면 취소만 하고 그 값을 씁니다.

**자리가 철거될 때는 진행 중인 트윈만 취소합니다 — 기록은 남습니다**

숏핸드 `UICorner`를 `nil`로 내리거나 [`q.Dispatch.retractFrom`](/reference/extend/02-dispatch-handler-contract/#qdispatchretractfrominst-key-index)으로 자리를 치우면, 그 자리에서 돌던 트윈을 취소합니다. 들어오는 값이 없으니 `Override`는 보지 않고, 값은 그 자리에서 멈춥니다.

| 그 뒤 같은 자리에 `Tween`이 오면 | |
|---|---|
| 처음 쓰는 것으로 치는가 | 치지 않습니다. 움직입니다. |
| 취소할 때 목표에 못 미쳤으면 | 그 목표를 잊습니다. 같은 목표를 다시 보내도 재생합니다. |
| 취소할 때 이미 목표에 있었으면 | 목표를 기억합니다. 같은 목표는 건너뜁니다. |

**시작·완료·취소를 알립니다 — `Started` / `Completed` / `Cancelled`**

세 콜백은 `(inst, prop, value)`를 받습니다. 트윈이 도는 인스턴스, 프로퍼티 이름, 그 `Tween`의 목표 값입니다.

| 콜백 | 불리는 때 |
|---|---|
| `Started` | 트윈을 재생한 직후, 같은 줄에서. 스냅(첫 세팅, `Info` 없는 `Time = 0`)이면 값을 찍은 뒤 `Completed` 바로 앞에 |
| `Completed` | 트윈이 끝까지 갔을 때만. 엔진이 완료를 알리는 때에 불립니다. 스냅이면 같은 줄에서 |
| `Cancelled` | `Completed` 전에 새 값이 와서 교체될 때나 자리가 철거될 때, 같은 줄에서. 이미 `Completed`를 받은 트윈은 아무것도 받지 않습니다. |

- 끝났는지는 `Completed`가 나왔는가로만 정합니다. 프로퍼티가 목표에 닿았어도 `Completed` 전에 교체되면 `Cancelled`입니다.
- 교체 순서는 늘 앞선 `Cancelled`, 새 `Started`, 나중에 새 `Completed`입니다.
- 같은 목표라 건너뛴 `Tween`은 아무것도 부르지 않습니다.
- 콜백은 quad가 그 자리를 기억해 둔 뒤에 불립니다. 다만 `Started` 안에서 읽은 프로퍼티는 아직 움직이기 전 값입니다.

**숏핸드와 여러 프로퍼티**

- [숏핸드 키](/reference/roblox/02-elem/#숏핸드-키-넷)에 건 `Tween`의 콜백은 값 하나에 한 번, `(숏핸드를 건 인스턴스, "UICorner" 같은 숏핸드 키, 여러분이 준 값)`으로 불립니다. 네 숏핸드가 모두 같습니다.
- 같은 `Tween`이나 `State`를 프로퍼티 둘 이상에 직접 걸면 프로퍼티마다 한 번씩, 각자의 `prop`으로 불립니다. 한 번만 받으려면 `prop`으로 거르거나 [`tween:Wrapped`](#tweenwrappedwrap)로 감쌉니다.

**인스턴스가 먼저 파괴되면**

- 돌던 트윈은 끊기지 않고 파괴된 인스턴스 위에서 끝까지 돕니다.
- `Cancelled`도 `Completed`도 불리지 않습니다. 파괴된 인스턴스의 자리를 `q.Dispatch.retractFrom`으로 치워도 트윈만 끊기고 콜백은 불리지 않습니다.
- 콜백과 그 함수가 잡은 값은 트윈이 끝나거나 끊길 때 놓입니다.
- 끝나지 않는 트윈(`RepeatCount = -1`)은 파괴로 끊기지 않습니다. 파괴하기 전에 값을 바꾸거나 자리를 철거해 끊습니다.

**다음 트윈을 잇는 자리는 `Completed`입니다.** `Completed` 안에서 같은 자리에 꽂힌 `State`를 `:Set`해 다음 트윈을 이어도 됩니다. 스냅(첫 세팅, `CanAnimate = false`, `Info` 없는 `Time = 0`)이어도 그 쓰기가 마지막으로 남습니다.

**끝나지 않는 `Completed` 연쇄는 정의되지 않습니다.** `Completed`에서 값을 뒤집어 다음 트윈을 잇기를 끝없이 되풀이하지 않습니다. 계속 도는 애니메이션은 `RepeatCount = -1, Reverses = true`로 엔진에 맡깁니다.

**콜백이 던지면** 에러는 그 콜백을 부른 줄(값을 바꾼 `:Set` 등)에서 납니다. 그 뒤 그 자리가 어떻게 될지는 정해져 있지 않습니다.

**하면 안 되는 것**

- `Started`나 `Cancelled` 안에서 같은 자리를 다시 쓰지 않습니다. 다음 트윈은 `Completed`에서 잇습니다.
- 모션을 끌 수 있는 곳에서 `Completed`로 이으려면 끝나는 조건을 두거나, 다음 쓰기를 `task.defer`나 `task.spawn`으로 콜백 밖에 뗍니다.
- 모션을 껐을 때만 스택 오버플로가 나면, `Completed`에서 끝없이 다음 트윈을 잇고 있지 않은지 봅니다.
- 콜백이 던진 뒤의 그 자리에 기대지 않습니다. 트윈이 중간값에 멈춰 있으면 앞서 콜백이 에러를 내지 않았는지 봅니다.
- 받은 `inst`를 오래 쥐지 않습니다. 콜백이 인자를 받는다고 인스턴스의 수명이 늘지는 않습니다. 오래 필요한 값은 [`Source`를 거쳐 프로퍼티로 흘립니다](/getting-started/18-animation/#1-1-끝났을-때-알기--startedcompletedcancelled).
- `q.Out`을 같은 프로퍼티에 걸지 않습니다([`q.Out`](/reference/roblox/05-onchange/#qout-class-name-src)).

**예시**

```luau continue
const target = q.Source(q.Tween({
	Value = 0.2,
	Time = 0.3,
	Started = function()
		print("시작 0.2")
	end,
	Completed = function()
		print("완료 0.2")
	end,
}))
const card = q.Elem "Frame" { BackgroundTransparency = target }
--> 시작 0.2
--> 완료 0.2

target:Set(q.Tween({
	Value = 0.8,
	Time = 0.3,
	Started = function()
		print("시작 0.8")
	end,
}))
--> 시작 0.8
```

**더 알고 싶다면** — [시작하기 18장](/getting-started/18-animation/), [`q.Elem`의 문자 키](/reference/roblox/02-elem/#문자-키--프로퍼티와-이벤트)(Tween을 받는 프로퍼티), [다크 테마와 라이트 테마](/how-to/05-theme-and-dynamic-styling/)
