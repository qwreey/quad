---
title: Quad 모듈
description: require한 quad-base가 곧 모듈 인스턴스 — 백엔드 설치(UseProvider), 킷이 받은 q 확인(AssertProvider, GetOrCreate), 확장(AddPlugin, RunInit), 독립 인스턴스(NewModule), 진단(q.debug)과 모듈 필드
---
`require`한 quad-base가 돌려주는 것은 이미 만들어진 모듈 인스턴스입니다. 그대로 `q.Source(...)`를 부르고, 백엔드는 [`:UseProvider`](#quseproviderproviderfn)로 설치합니다. 이 쪽에서는 그 모듈에 붙은 메서드와 필드를 다룹니다.

| 하려는 것 | 항목 |
|---|---|
| 백엔드 설치 | [`q:UseProvider`](#quseproviderproviderfn) |
| 킷이 넘겨받은 `q` 확인, 한 벌만 만들기 | [`q:AssertProvider`](#qassertprovidername-versionpattern), [`q:GetOrCreate`](#qgetorcreatekey-build), [`QuadMarker`](#quadmarker-타입) |
| 모듈에 기능 붙이기 | [`q:AddPlugin`](#qaddpluginpluginfn), [`q:RunInit`](#qruninitinitfn) |
| 개발 중 진단 켜기 | [`q.debug`](#qdebug) |
| 서로 독립된 모듈 하나 더 | [`q.NewModule()`](#qnewmodule) |

설치는 [시작하기 00장](/getting-started/00-installation/)에 있습니다.

이 쪽의 항목: [q.NewModule()](#qnewmodule) · [q.Raw](#qraw) · [q:RunInit(initFn)](#qruninitinitfn) · [q:AddPlugin(pluginFn)](#qaddpluginpluginfn) · [q:UseProvider(providerFn)](#quseproviderproviderfn) · [q:GetOrCreate(key, build)](#qgetorcreatekey-build) · [q:AssertProvider(name, versionPattern)](#qassertprovidername-versionpattern) · [q.Version](#qversion) · [q.debug](#qdebug) · [q.errorNamespace](#qerrornamespace) · [q.moduleIdentity](#qmoduleidentity) · [QuadMarker](#quadmarker-타입) · [q.Relate()](#qrelate)

```luau
-- 설치 경로는 프로젝트 구성에 따라 다르다(시작하기 00 참고)
const Quad = require("@game/ReplicatedStorage/roblox_packages/quad_base")
const QuadRoblox = require("@game/ReplicatedStorage/roblox_packages/quad_roblox").QuadRoblox
const q = Quad:UseProvider(QuadRoblox) -- q.Elem, q.Tween 같은 Roblox 표면이 생긴다
```

---

## `q.NewModule()`

다른 모듈과 상태를 나누지 않는 새 모듈 인스턴스를 만듭니다. 테스트나 격리된 서브시스템에 씁니다.

```luau
NewModule: () -> Quad
```

새 `Quad`를 돌려줍니다. 백엔드는 설치되어 있지 않습니다.

**동작**

- 백엔드가 없으니 `q.Elem`이나 구독처럼 백엔드가 필요한 것을 부르면 [`Quad0108`](/reference/errors/06-module-backend/#quad0108)이 납니다. 필요하면 `:UseProvider`로 설치합니다.
- 참조를 놓으면 인스턴스도 수거됩니다. 다만 그 인스턴스로 만든 Instance를 `Destroy`하지 않고 참조만 놓으면 둘 다 남습니다.
- `q.Void`, `q.Ref`, `q.Relate`, `q.Blocker`처럼 모듈 상태를 쓰지 않는 것은 인스턴스끼리 같은 값입니다. `q.Protocols.DispatchHint`도 같습니다.
- `q.Source`, `q.Effect`처럼 모듈 상태를 쓰는 것은 인스턴스마다 다른 함수입니다.

**인스턴스끼리 값을 섞지 마세요**

한 인스턴스에서 만든 값은 그 인스턴스에서만 씁니다.

| 섞은 것 | 보이는 것 |
|---|---|
| 한 인스턴스가 만든 `Observer`, `Effect`, `Slot`, `State`를 다른 인스턴스의 요소에 놓거나 그 인스턴스의 `q.dispose`에 넘김 | [`Quad0106`](/reference/errors/06-module-backend/#quad0106) |
| 다른 인스턴스의 `Debounce`나 `Throttle`을 `:Apply` | [`Quad0108`](/reference/errors/06-module-backend/#quad0108)이 나거나, 만든 쪽 인스턴스의 시계로 돕니다. |
| `Ref`, `Blocker`처럼 인스턴스끼리 같은 값을 두 인스턴스에 걸쳐 씀 | 검사하지 않지만 정의되지 않은 동작입니다. |
| `q.Effect(fn, 다른 인스턴스의 Source)`처럼 지켜보기만 이음 | 검사하지 않지만 정의되지 않은 동작입니다. |

프로젝트에 `quad_base` 사본이 둘 생기면 `Quad0106`이 아니라 다른 에러가 납니다. 사본이 다르면 서로의 값을 quad 값으로 알아보지 못하기 때문입니다. 아래 에러가 까닭 없이 나면 사본이 둘인지 먼저 의심합니다([술어](/reference/core/11-predicates/)의 사본 경계).

- [`Quad0076`](/reference/errors/02-dispatch-bookkeeping/#quad0076). 프로바이더를 확인하라는 안내가 붙지만 원인과 무관합니다.
- [`Quad0240`](/reference/errors/03-slot/#quad0240), [`Quad0142`](/reference/errors/03-slot/#quad0142), [`Quad0198`](/reference/errors/01-core-reactive/#quad0198)
- 프로퍼티 자리에서는 에러 없이 그 테이블이 그대로 엔진에 넘어갑니다.

**예시**

```luau continue
const isolated = Quad.NewModule()
print(isolated.Void == Quad.Void) --> true
print(isolated.Source == Quad.Source) --> false
```

---

## `q.Raw`

타입이 붙지 않은 Modifier, Spread, Mapper 생성자입니다. 백엔드가 `q.Modifier "Frame"`처럼 타입이 붙은 생성자를 만들 때 이것을 씁니다.

```luau
Raw: {
	Modifier: ModifierConstructor,
	Spread: (t: { [any]: any }) -> { read __quadSpread: true, Append: (self: any, other: any) -> () },
	Mapper: (className: string) -> (key: any) -> (props: any) -> MapperDescriptor,
}
```

앱 코드는 보통 백엔드가 주는 쪽을 씁니다([Modifier와 Spread](/reference/roblox/03-modifier-spread/)). `q.Raw`는 백엔드와 플러그인을 짜는 사람, 자기 Modifier 클래스를 정의하는 사람이 씁니다.

| 필드 | 하는 일 |
|---|---|
| `q.Raw.Modifier` | Modifier 생성자 묶음. `Overridden`, `TypedFactory`, `DefineSubtype`이 들어 있습니다. |
| `q.Raw.Spread(t)` | 요소 테이블처럼 적은 `t`로 Spread를 만듭니다. |
| `q.Raw.Mapper(className)` | 그 클래스의 Claim 매퍼 디스크립터를 만드는 함수를 돌려줍니다. |

**`q.Raw.Spread(t)`의 동작**

- `t` 안에 놓인 Spread는 그 자리에서 펼칩니다. 한 단계만 펼칩니다.
- 같은 키가 겹치면 먼저 자리 잡은 쪽이 이깁니다. `t`에 직접 적은 키가 가장 먼저입니다.
- `spread:Append(other)`는 다른 Spread만 받아 끝에 펼쳐 넣고, 아무것도 돌려주지 않습니다.
- 요소에 놓였거나 다른 Spread에 펼쳐진 Spread에 `:Append`하면 [`Quad0275`](/reference/errors/02-dispatch-bookkeeping/#quad0275)가 납니다.

---

## `q:RunInit(initFn)`

`initFn`을 이 모듈에서 한 번만 부릅니다. 서브시스템을 설치하는 함수에 씁니다.

```luau
RunInit: (self: Quad, initFn: (Quad) -> any) -> ()
```

| 인자 | 설명 |
|---|---|
| `initFn` | 이 모듈을 받아 무언가를 설치하는 함수 |

아무것도 돌려주지 않습니다. `initFn`이 돌려준 것을 모듈에 합치지도 않습니다. 합치려면 [`:AddPlugin`](#qaddpluginpluginfn)을 씁니다.

**동작**

- 같은 모듈에 같은 `initFn`을 다시 넘기면 아무것도 하지 않습니다. 다른 모듈에서는 다시 부릅니다.
- 그래서 서브시스템은 자기가 쓰는 다른 서브시스템을 `module:RunInit(InitOther)`로 직접 부르면 됩니다. 설치 순서를 따지지 않아도 되고, 서로를 부르는 순환이 있어도 끝없이 돌지 않습니다.

**하면 안 되는 것**

- `initFn`이 에러를 낸 모듈을 계속 쓰지 않습니다. 같은 `initFn`으로 다시 불러도 아무것도 하지 않아, 반쯤 설치된 채로 남습니다. 모듈을 새로 만듭니다.

**예시**

```luau continue
local runs = 0
local function InitCounter(_module)
	runs += 1
end

const m = Quad.NewModule()
m:RunInit(InitCounter)
m:RunInit(InitCounter) -- 두 번째는 아무것도 하지 않는다
print(runs) --> 1
```

---

## `q:AddPlugin(pluginFn)`

`pluginFn`이 돌려준 테이블의 필드를 모듈에 합칩니다.

```luau
AddPlugin: <Self, P>(self: Self, pluginFn: (Self) -> P) -> Self & P
```

| 인자 | 설명 |
|---|---|
| `pluginFn` | 모듈을 받아, 더할 필드를 담은 테이블을 돌려주는 함수 |

같은 모듈을 돌려줍니다. 새로 만들지 않고 받은 모듈에 그대로 합칩니다. 타입은 `Self & P`라 이어서 부를 수 있습니다.

**동작**

- 한 단계만 합칩니다. 같은 필드가 있으면 나중 플러그인이 덮어씁니다.
- 같은 `pluginFn`을 다시 넘기면 아무것도 하지 않습니다. 여러 스크립트가 각자 설치해도 한 번만 돕니다.
- `pluginFn`이 도중에 에러를 냈으면, 다시 부를 때 처음부터 돕니다.
- 플러그인이 안에서 다른 플러그인을 설치하는 것은 됩니다.

**이미 있는 필드를 덮을 때**

막지 않습니다. 코어 부품을 일부러 갈아 끼우는 플러그인도 있기 때문입니다. [`q.debug`](#qdebug)가 켜져 있으면 덮을 때 한 줄을 출력합니다.

- 알리는 것은 `pluginFn`이 돌려준 테이블이 덮는 필드뿐입니다. `pluginFn` 안에서 모듈에 직접 대입한 필드는 알리지 않습니다.
- `:AddPlugin`을 부를 때 한 번 보니, `q.debug`는 그보다 먼저 켭니다.

**하면 안 되는 것**

- 플러그인 둘이 서로를 설치하게 하지 않습니다(A가 B를, B가 A를).
- 백엔드는 이것으로 설치하지 않습니다. [`:UseProvider`](#quseproviderproviderfn)를 씁니다.
- 모듈을 만들고 버리는 코드(테스트 하네스 등)에서 `pluginFn`을 `q`를 붙잡은 인라인 클로저로 두지 않습니다. 모듈이 수거되지 않습니다. 받은 인자만 쓰는 최상위 함수로 둡니다.
- `_`로 시작하는 모듈 필드(`_slotInternal` 등)를 읽거나 덮어쓰는 코드에 기대지 않습니다. 공개 표면이 아니라 예고 없이 바뀝니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0210`](/reference/errors/06-module-backend/#quad0210) | `pluginFn`이 함수가 아닐 때 |
| [`Quad0209`](/reference/errors/06-module-backend/#quad0209) | `pluginFn`이 테이블을 돌려주지 않을 때. 모듈을 고치기만 하고 돌려주는 것을 잊는 일이 흔합니다. 더할 것이 없으면 빈 테이블을 돌려줍니다. |

**예시**

```luau continue
local function doublePlugin(_self)
	return {
		Double = function(_selfArg, v: number)
			return v * 2
		end,
	}
end

const m2 = Quad.NewModule():AddPlugin(doublePlugin)
print(m2:Double(21)) --> 42
```

---

## `q:UseProvider(providerFn)`

백엔드를 설치합니다. `providerFn`이 모듈의 빈 자리를 채우고, 돌려준 표면을 모듈에 합칩니다.

```luau
UseProvider: <Self, P>(self: Self, providerFn: (Self) -> P) -> Self & P
```

| 인자 | 설명 |
|---|---|
| `providerFn` | 백엔드의 프로바이더 함수. quad-roblox는 `QuadRoblox`입니다. |

같은 모듈을 돌려줍니다. 타입이 `Self & P`라 여기서부터 `q.Elem`, `q.Tween` 같은 백엔드 표면이 타입에 실립니다.

**동작**

- 한 모듈에 프로바이더는 하나입니다.
- 같은 함수로 다시 부르면 아무것도 하지 않습니다. 같은 패키지를 `require`하면 같은 함수가 오므로 보통의 재호출은 그대로 지나갑니다.
- 다른 함수면 에러를 냅니다. 다른 백엔드든 같은 백엔드의 다른 사본이나 버전이든 같습니다.
- `providerFn`이 도중에 에러를 내면 설치되지 않은 채로 남아 다시 시도할 수 있습니다.
- quad-roblox는 설치할 때 [`q.Version`](#qversion)이 자기가 요구하는 패턴에 맞는지 봅니다.

**하면 안 되는 것**

- 모듈을 만들고 버리는 코드에서 `providerFn`을 `q`를 붙잡은 인라인 클로저로 두지 않습니다. `:AddPlugin`과 같은 까닭으로 모듈이 수거되지 않습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0212`](/reference/errors/06-module-backend/#quad0212) | `providerFn`이 함수가 아닐 때 |
| [`Quad0209`](/reference/errors/06-module-backend/#quad0209) | `providerFn`이 테이블을 돌려주지 않을 때 |
| [`Quad0213`](/reference/errors/06-module-backend/#quad0213) | 이미 다른 프로바이더가 설치되어 있을 때 |
| [`Quad0228`](/reference/errors/07-roblox/#quad0228) | (quad-roblox) quad-base 버전이 맞지 않을 때. 부른 줄을 가리킵니다. |

**예시**

```luau continue
const q2 = q:UseProvider(QuadRoblox) -- 같은 함수라 아무것도 하지 않는다
print(q2 == q) --> true
```

---

## `q:GetOrCreate(key, build)`

`key`의 값을 이 모듈에서 처음 한 번만 `build(q)`로 만들고, 그 뒤로는 같은 값을 돌려줍니다. 컴포넌트 킷처럼 `q`를 넘겨받아 쓰는 쪽을 위한 것입니다.

```luau
GetOrCreate: <Self, T>(self: Self, key: any, build: (Self) -> T) -> T
```

| 인자 | 설명 |
|---|---|
| `key` | 열쇠. nil이 아닌 아무 값입니다. 보통 `build` 함수 자신이나 문자열을 씁니다. |
| `build` | 그 열쇠의 값이 아직 없을 때, 이 모듈을 받아 값을 만드는 함수 |

그 열쇠로 처음 만든 값을 돌려줍니다.

`:RunInit`은 한 번만 부르고 값을 돌려주지 않습니다. 이것은 만든 값을 기억해 두고 돌려줍니다. 킷의 모듈을 `q`를 받는 함수로 만들면, 형제 모듈이 서로를 `require("./Common")(q)`로 불러도 같은 `q`에서는 한 벌만 만들어집니다.

**동작**

- 기억해 두는 곳은 그 모듈 안입니다. 모듈을 놓으면 같이 수거됩니다. 기억한 값이 그 모듈을 붙잡고 있어도 그렇습니다.
- `q.NewModule()`로 만든 다른 모듈은 따로 기억합니다.
- `build`가 에러를 내면 그 에러가 그대로 나가고, 같은 열쇠로 다시 시도할 수 있습니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0282`](/reference/errors/06-module-backend/#quad0282) | `key`가 nil일 때 |
| [`Quad0283`](/reference/errors/06-module-backend/#quad0283) | `build`가 함수가 아닐 때 |
| [`Quad0284`](/reference/errors/06-module-backend/#quad0284) | `build`가 직접, 또는 형제 모듈을 거쳐 자기 열쇠를 다시 찾을 때. 그 값을 쓰는 일은 `build`가 끝난 뒤 도는 함수 안으로 옮깁니다. |
| [`Quad0285`](/reference/errors/06-module-backend/#quad0285) | `build`가 nil을 돌려줄 때 |

**예시**

```luau
-- 킷의 모듈 하나. 같은 q로 몇 번을 불러도 같은 테이블을 돌려준다
local function build(q)
	const Frame = q.Elem "Frame"
	local function Panel(props)
		return Frame(props)
	end
	return { Panel = Panel }
end

return function(q)
	return q:GetOrCreate(build, build)
end
```

게임에 설치된 킷 사본이 둘이어도 같은 `q`에서 한 벌을 쓰게 하려면, 사본마다 같은 문자열 열쇠를 넘깁니다(`q:GetOrCreate("my_kit_7", build)`). 열쇠에 킷의 호환 세대를 넣어, API가 다른 사본끼리는 섞이지 않게 합니다.

---

## `q:AssertProvider(name, versionPattern)`

받은 `q`에 필요한 백엔드가 설치되어 있는지 확인하고, 아니면 에러를 냅니다. `q`를 넘겨받는 킷이 설치하지 않고 확인만 할 때 씁니다.

```luau
AssertProvider: (self: Quad, name: string, versionPattern: string) -> ()
```

| 인자 | 설명 |
|---|---|
| `name` | 필요한 프로바이더 이름. quad-roblox는 `"quad-roblox"`입니다. |
| `versionPattern` | 받아들일 프로바이더 버전. [`q.Version`](#qversion)과 같은 패턴 문법입니다(`"4.0^.0^"`). |

아무것도 돌려주지 않습니다.

프로바이더 함수가 아니라 프로바이더가 적어 둔 [`q.Backend.provider`](/reference/extend/01-backend-provider-contract/#qbackendprovider)의 이름과 버전으로 비교합니다. 그래서 킷이 가진 프로바이더 패키지 사본과 게임이 설치한 사본이 달라도 같은 프로바이더로 알아봅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0286`](/reference/errors/06-module-backend/#quad0286) | 인자가 문자열이 아닐 때 |
| [`Quad0287`](/reference/errors/06-module-backend/#quad0287) | 프로바이더가 설치되어 있지 않을 때. 게임의 설정 모듈에서 `q:UseProvider(...)`를 부른 뒤 `q`를 넘겨야 합니다. |
| [`Quad0288`](/reference/errors/06-module-backend/#quad0288) | 프로바이더 이름이 다를 때 |
| [`Quad0289`](/reference/errors/06-module-backend/#quad0289) | 프로바이더 버전이 패턴에 맞지 않을 때 |

**예시**

```luau skip
-- 킷의 진입 함수
return function(q)
	q:AssertProvider("quad-roblox", "4.0^.0^")
	return q:GetOrCreate("my_kit_7", build)
end
```

---

## `q.Version`

이 quad-base 사본의 버전 문자열입니다.

```luau
Version: "4.1.0"
```

타입이 그 문자열 하나라 타입 검사에서도 값이 보입니다. 백엔드는 `:UseProvider` 때 이 값을 자기 패턴과 맞춰 봅니다.

**패턴과 맞춰 보는 법**

| 버전의 꼬리 | 맞춰 볼 때 |
|---|---|
| `+build.7` 같은 빌드 꼬리 | 양쪽 다 무시합니다. |
| `-rc.1` 같은 프리릴리즈 꼬리 | 버전과 패턴에 꼬리가 있고 없음이 같아야 합니다. 꼬리 없는 패턴은 rc를 받지 않고, 꼬리 있는 패턴은 릴리즈를 받지 않습니다. |

둘 다 받으려면 `|`로 나열합니다(`"3.4.0|3.4.0-rc.1^"`). 패턴 문법 전체는 [백엔드 프로바이더 규약](/reference/extend/01-backend-provider-contract/)에 있습니다.

---

## `q.debug`

켜면 개발 중의 실수를 알려 줍니다. 기본값은 `false`입니다.

```luau
debug: boolean
```

켜서 보는 것은 두 가지입니다.

| | 하는 일 | 동작이 바뀌나 |
|---|---|---|
| 진단 줄 | 한 줄을 출력하고 그대로 계속합니다. | 바뀌지 않습니다. |
| 비용이 드는 검사 | 그 자리에서 에러를 냅니다. | 꺼져 있으면 검사하지 않습니다. |

**진단 줄**

`print`로 찍고, `[quad debug] `로 시작합니다. 에러가 아니라서 `QuadNNNN` 번호가 없습니다. 정의되지 않은 동작을 정의된 동작으로 바꾸지 않고, 보여 주기만 합니다.

부르는 순간 한 번 보는 것입니다. `q.debug`를 먼저 켜 둡니다.

| 때 | 더 보기 |
|---|---|
| `q.Dispatch.addHandler`에 같은 우선순위의 핸들러가 이미 있을 때 | [디스패치 핸들러 계약](/reference/extend/02-dispatch-handler-contract/) |
| [`q:AddPlugin`](#qaddpluginpluginfn)이 이미 있는 필드를 덮을 때 | |
| 옵션 테이블에 모르는 키(오타, 옛 이름)가 있을 때. `q.Debounce`, `q.Throttle`, `slot:List`·`slot:Single`의 `opts`, `q.Tween`, `q.Animate`가 대상입니다. 모르는 키는 꺼져 있을 때와 똑같이 무시됩니다. | |
| `q.Tween`이나 `q.Animate`에 `Info`와 `Time`, `Style`, `Direction`, `RepeatCount`, `Reverses`, `DelayTime`을 함께 줬을 때. `Info`가 이기고 나머지는 무시됩니다. `q.Animate`의 `Info`가 `State`면, 그 값이 nil이 아닌 동안 무시된다고 알립니다. | [Tween과 Animate](/reference/roblox/06-tween-animate/) |
| [`q.Claim`](/reference/roblox/04-claim-mapper/)의 자식 디스크립터 키가 문자열이 아니거나, 루트 디스크립터에 적은 키가 무시될 때 | |

값이 쓰일 때마다 보는 것입니다. 켠 뒤의 실행부터 봅니다.

| 때 | 줄의 머리 |
|---|---|
| 숫자 키 자리에만 놓는 것(`Ref`, `PreRef`, `PostRef`, `Observer`, `Effect`, `Slot`, `Tag`, `Attr`)을 문자 키의 값으로 적었을 때. 같은 요소의 같은 키는 한 번 알립니다. | |
| `:Compute`의 `fn` 안에서 `:Set`이나 `:Emit`을 불렀을 때. 같은 `Source`는 한 번 알립니다. | `Source: Set/Emit inside a Compute fn` |
| `:Compute`의 `fn`이 yield해 멈춘 사이 같은 값의 계산이 다시 시작될 때 | `State: Compute fn entered while an earlier run of this node has not returned` |
| `Observer`의 `fn`이 도는 사이 같은 `Observer`에 변경이 다시 왔을 때. `fn`이 자기가 지켜보는 값을 되썼다는 뜻입니다. `Observer`마다 한 번 알립니다. | `Observer: a change reached this Observer while its own fn was running` |
| `q.Debounce`나 `q.Throttle`이 값을 내보내는 중에, 그 알림을 받은 함수 안에서 같은 게이트의 `handle:Cancel()`이나 `handle:Flush()`를 불렀을 때. 부를 때마다 알립니다. | `Debounce: handle:Cancel() was called from a callback this gate's own flush reached` |
| quad가 맡지 않은 Instance에 props를 적용할 때(`q.Elem "Class" { … }`, `q.Dispatch.drive`, `q.Dispatch.process`). 파괴된 것과 quad가 만들지 않은 것이 여기 듭니다. 키마다 알립니다. | `Dispatch: process on an instance that is not claimed by quad` |
| 놓인 Instance가 파괴된 `Slot`에 넣고 빼기를 부를 때. 부를 때마다 알립니다. | `Slot: CRUD on a Slot whose host Instance is no longer claimed by quad` |

표의 마지막 세 줄은 정의되지 않은 동작입니다. 알림이 보이면 고칩니다([06-slot](/reference/core/06-slot/#죽은-slot과-마운트-규칙)).

`Observer` 줄은 props 자리에 놓인 `State`에도 적용됩니다. 그 값을 적는 동안 불린 함수(`Ref`나 `Tween`의 함수, 이벤트 연결)가 그 `State`를 되쓰면 알립니다. 정의된 되쓰기 둘은 알리지 않습니다.

- `q.Out`이나 `OnChange`로 엔진이 바뀐 프로퍼티를 다시 올려 보내는 것
- `Tween`의 `Completed`에서 다음 트윈을 잇는 것. `Started`와 `Cancelled`에서 되쓰면 알립니다.

규칙은 [`state:Observer(fn)`](/reference/core/05-observer-effect/#stateobserverfn)의 "Observer는 최종 소비자입니다" 문단에 있습니다. `Slot`의 자리 계산을 거쳐 돌아오는 고리는 알리지 않습니다.

**비용이 드는 검사**

자주 도는 자리라 꺼 두면 검사하지 않습니다. 꺼진 채로는 멈추지 않고 넘어가거나, 나중에 엉뚱한 자리에서 에러가 납니다. 까닭을 모를 에러나 스택 오버플로가 나면 켜 봅니다. 켜는 시점은 상관없고, 켠 뒤의 실행부터 검사합니다.

| 코드 | 때 | 꺼져 있어도 잡는 것 |
|---|---|---|
| [`Quad0077`](/reference/errors/02-dispatch-bookkeeping/#quad0077) | 디스패치 핸들러의 `process`가 함수가 아닌 것(`true`, 숫자, 테이블)을 돌려줄 때 | `nil` |
| [`Quad0070`](/reference/errors/02-dispatch-bookkeeping/#quad0070) | `State`에 담은 값을 따라가면 자기에게 돌아올 때(`a:Set(b); b:Set(a)`, `s:Set(s)`). props 자리와 `Slot` 원소 자리에서 봅니다. | |
| [`Quad0083`](/reference/errors/02-dispatch-bookkeeping/#quad0083) | 중괄호를 잊은 `q.Elem "Frame" (value)`의 `value`가 메타테이블 없는 백엔드 값일 때 | 메타테이블이 있는 값과 quad-base의 값 |
| [`Quad0143`](/reference/errors/03-slot/#quad0143) | `slot:List`의 `data` 배열에 배열이 아닌 키가 덧붙어 있을 때 | 배열 부분이 빈 딕셔너리 |
| [`Quad0269`](/reference/errors/03-slot/#quad0269) | `slot:List`의 `data` 중간에 nil 구멍이 있을 때 | |
| [`Quad0270`](/reference/errors/03-slot/#quad0270) | `q.Slot({ … })`의 `initial` 중간에 nil 구멍이 있을 때 | |
| [`Quad0173`](/reference/errors/03-slot/#quad0173) | `Slot`을 자기 자신이나 조상 `Slot`에 원소로 넣을 때 | |
| [`Quad0170`](/reference/errors/03-slot/#quad0170) | `Slot`의 생성자 `initial`이나 `Splice` 한 번에 같은 값이 두 번 있을 때. `State`는 담긴 값이 아니라 `State` 자신으로 비교합니다. | 둘째 값을 넣는 순간 나지만, 앞 원소는 이미 들어가 있습니다. |
| [`Quad0220`](/reference/errors/07-roblox/#quad0220) | (quad-roblox) Instance를 자기 자신이나 자기 자손의 자식으로 놓을 때 | 엔진의 circular reference 에러가 대신 나지만, 그 요소는 믿고 쓸 수 없습니다. |

**예시**

```luau
q.debug = true
```

---

## `q.errorNamespace`

quad-base가 에러를 낼 때 사용자의 줄을 가리키게 하는 에러 네임스페이스입니다. 백엔드와 플러그인이 자기 에러에 씁니다.

```luau
errorNamespace: ErrorNamespace
-- Namespace = {
--   setFuncLevel: (level: number, ...any) -> (),
--   getFuncLevel: (func: any) -> number,
--   getFirstMatch: (level: number) -> number,
--   getNearestMatch: (level: number) -> number,
--   errorAt: (content: any, level: number) -> never,
--   errorBefore: (content: any, level: number) -> never,
--   errorAtNearest: (content: any, level: number) -> never,
--   errorBeforeNearest: (content: any, level: number) -> never,
-- }
```

- quad-base의 공개 함수가 여기에 자기를 적어 두고, 에러를 낼 때 그 기록으로 quad의 줄을 건너뛰어 사용자의 줄을 가리킵니다.
- 같은 사본의 모든 모듈 인스턴스가 이 값 하나를 같이 씁니다.

**하면 안 되는 것**

- 백엔드와 플러그인은 자기 quad-error 사본으로 네임스페이스를 새로 만들지 않습니다. 이 값을 받아 자기 함수를 적습니다. 따로 만들면 에러가 사용자의 줄을 찾지 못합니다.

**에러 메시지는 사람이 읽는 진단이지 API가 아닙니다.**

문구는 예고 없이 다듬어질 수 있습니다. 코드가 문구로 갈라지게 하지 않습니다(`string.find(err, "...")` 금지). 실패를 코드에서 가르려면 부르기 전에 조건을 확인합니다. 레퍼런스가 문구를 싣는 것은 검색해서 원인을 찾으라는 뜻입니다.

**더 알고 싶다면** — [백엔드 프로바이더 규약](/reference/extend/01-backend-provider-contract/), 라이브러리에서 쓰는 법은 [실전 레시피 11](/extend/01-library-on-quad/)

---

## `q.moduleIdentity`

이 모듈 인스턴스를 가리키는 표식입니다. 내용 없는 빈 테이블이고, 인스턴스마다 하나이며 서로 다릅니다.

```luau
read moduleIdentity: {}
```

- 모듈을 붙잡지 않습니다.
- quad-base는 `Observer`, `Effect`, `Slot`, `State`가 자기 인스턴스의 것인지 이것으로 가립니다([`q.NewModule()`](#qnewmodule)의 "인스턴스끼리 값을 섞지 마세요").
- 백엔드나 플러그인이 자기 값에 같은 검사를 하려면, 값이 사는 곳에 이것을 붙여 두고 비교합니다. 평범한 테이블이면 필드로 둡니다. 메타테이블에 두면 값마다 칸이 들지 않습니다. 필드를 붙일 수 없는 userdata는 [`q.Relate()`](#qrelate)로 붙입니다.

**예시**

```luau
const Impl = {}
Impl.__index = Impl
Impl._moduleIdentity = q.moduleIdentity -- 값마다가 아니라 메타테이블에 한 번

local function assertOwn(value)
	if value._moduleIdentity ~= q.moduleIdentity then
		error("MyPlugin: value belongs to another quad instance", 2)
	end
end
```

---

## `QuadMarker` (타입)

라이브러리가 게임의 `q`를 받는 자리에 적는 타입입니다.

```luau no-run
export type QuadMarker = { read __quadModule: true } -- quad-types
```

모든 quad 모듈 인스턴스가 이 필드를 가지므로(4.1.0부터는 실행 중에도 있습니다) 어떤 `q`든 그대로 들어갑니다.

- `Quad` 타입으로 받지 않습니다. 게임과 라이브러리가 서로 다른 `quad_types` 사본에서 타입을 얻으면, 같은 타입인데도 대입이 실패합니다. 필드 하나짜리 마커는 사본이 달라도 맞습니다.
- 받은 뒤에는 `__quadModule == true`를 확인하고, 전체 타입으로 한 번 캐스트한 뒤 [`q:AssertProvider`](#qassertprovidername-versionpattern)로 백엔드를 확인합니다. 전체 모양은 [실전 레시피 11](/extend/01-library-on-quad/)의 "라이브러리의 진입점" 절에 있습니다.
- `__quadModule`이라는 필드 이름에 기대지 않습니다. 타입은 `QuadMarker`라는 이름으로 씁니다.

---

## `q.Relate()`

요소와 키에 값을 매다는 표를 만듭니다. 요소가 사라지면 그 요소에 매단 값도 함께 사라집니다.

```luau
Relate: () -> Relate
-- Relate = {
--   SetStrong: (self: Relate, inst: any, key: any, value: any) -> (),
--   GetStrong: (self: Relate, inst: any, key: any) -> any?,
--   SetWeak:   (self: Relate, inst: any, key: any, value: any) -> (),
--   GetWeak:   (self: Relate, inst: any, key: any) -> any?,
-- }
```

- `inst`는 언제나 약하게 쥡니다. 요소가 수거되면 그 요소의 항목이 모두 사라집니다.
- `Strong`과 `Weak`는 값을 강하게 쥘지 약하게 쥘지만 정합니다.
- quad가 요소마다 상태를 매다는 데 쓰는 것이고, 같은 일이 필요한 확장에서도 씁니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0138`](/reference/errors/06-module-backend/#quad0138) | `inst`가 nil일 때 |
| [`Quad0139`](/reference/errors/06-module-backend/#quad0139) | `key`가 nil일 때 |

**예시**

```luau
const rel = q.Relate()
const host = q.Elem "Frame" {}

rel:SetStrong(host, "meta", { label = "hello" })
print(rel:GetStrong(host, "meta").label) --> hello
```

`q.Void`(아무것도 하지 않는 함수)도 같은 무리로 모듈에 실려 있습니다([생명주기와 센티널](/reference/core/10-lifetime-sentinels/#qvoid)).

---

## 관련

- [시작하기 00장](/getting-started/00-installation/): 두 패키지를 require하고 백엔드를 설치하기까지
- [생명주기와 센티널](/reference/core/10-lifetime-sentinels/): 백엔드가 없는 모듈에서 나는 에러
- [백엔드 프로바이더 규약](/reference/extend/01-backend-provider-contract/): 프로바이더가 채워야 하는 자리 전체
- [Roblox 설치](/reference/roblox/01-install/): `QuadRoblox`가 싣는 표면
