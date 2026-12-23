---
title: "백엔드 프로바이더 규약"
description: "quad-base가 백엔드에 요구하는 주입 op 스무 개와 UseProvider 설치 계약. 새 백엔드를 만드는 사람을 위한 쪽"
---
이 쪽은 quad를 Roblox 밖의 플랫폼으로 옮기거나, 자기 백엔드를 만드는 사람을 위한 계약입니다. 백엔드가 심어야 하는 op, 각 op가 불리는 때, 돌려줘야 하는 것, 하면 안 되는 것을 적습니다.

참고할 소스는 셋입니다.

| 무엇 | 어디 |
|---|---|
| 주입 op의 타입 | `quad-types/src/init.luau`의 `Backend` 레코드. 이 목록의 단일 소스입니다. |
| Roblox 구현 | `quad-roblox/src/EngineOps.luau`, `quad-roblox/src/LifetimeHandle.luau` |
| 테스트용 mock 구현 | `quad-base/test/mock.luau` |

이 쪽의 항목: [다섯 묶음과 두 층](#1-아키텍처-개요-base와-provider의-분리) · [물리 트리 조작 `native*`](#2-물리-트리-조작-native) · [판정·훅·조회 op](#3-판정훅조회-op) · [`Brand()`](#31-자기-값-타입에-브랜드-붙이기--brand) · [생명주기 hold op](#4-생명주기-hold-op) · [메타데이터 op와 시간 op](#5-메타데이터-op와-시간-op) · [설치와 1슬롯 락](#6-프로바이더-설치와-1슬롯-identity-락) · [`q.Backend.provider`](#qbackendprovider) · [빈 슬롯](#7-슬롯이-비어-있으면-어떻게-되나)

---

## 1. 아키텍처 개요: Base와 Provider의 분리

`quad-base`는 값의 그래프, 값의 전파, `Slot`의 트리, 디스패치, 에러가 가리킬 줄을 맡습니다. 엔진에 대해서는 아무것도 모릅니다. 원소의 실제 타입조차 모르고, 판정이 필요하면 백엔드가 심은 술어를 부릅니다.

백엔드는 `quad:UseProvider(providerFn)`으로 설치됩니다. 프로바이더 함수가 하는 일은 둘입니다.

1. 받은 모듈의 `Backend`에 아래 주입 op를 심습니다.
2. 백엔드 고유 표면을 담은 확장 테이블을 돌려줍니다. `UseProvider`가 이것을 모듈에 병합합니다([§6](#6-프로바이더-설치와-1슬롯-identity-락)).

**`q.Backend`에 무엇이 사나**

답이 엔진의 사실에 따라 달라지는 op가 `q.Backend`에 삽니다. quad-base가 가진 데이터만으로 답이 나오면 `Backend`가 아닙니다. 브랜드 술어 `q.isX`와 자리 부기 `q.Bookkeeping`이 그런 예입니다.

`q.Backend`의 op는 두 층입니다.

| 층 | 묶음 | op | 심는 쪽 |
|---|---|---|---|
| 주입 op | 물리 트리 조작 (`native*`) | `nativeInsert` `nativeExtract` `nativeRemove` `nativeMove` `nativeSwap` `nativeDispose` | 백엔드 |
| 주입 op | 판정·훅·조회 op | `isInst` `onDestroying` `nativeClaim` `isClaimed` `nativeFindChild` | 백엔드 |
| 주입 op | 생명주기 hold op | `holdLifetime` `releaseLifetime` `isHeld` `isHeldBy` | 백엔드 |
| 주입 op | 메타데이터 op | `addTag` `removeTag` `setAttr` | 백엔드 |
| 주입 op | 시간 op | `setTimeout` `clearTimeout` | 백엔드 |
| 합성 op | 생명주기 프리미티브 | `bindLifetime` `unbindLifetime` `canBound` `canExecute` | quad-base. hold op 위에 짓습니다(§4). |

- 주입 op는 스무 개이고, 프로바이더가 구현해야 하는 것은 이것뿐입니다. 이 쪽의 §2~§5가 주입 op를 다룹니다.
- 백엔드는 `quad.Backend.nativeInsert = …`처럼 심고, quad는 `module.Backend.nativeInsert(…)`로 부릅니다.
- 심기 전까지 각 자리에는 에러를 내는 안내 스텁이 있습니다(§7).
- 앱 코드가 불러도 되는 것은 합성 op 넷과 `isClaimed`입니다. 그 표면은 [core/10](/reference/core/10-lifetime-sentinels/)에 있습니다.

**하면 안 되는 것**

- 합성 op를 구현하거나 덮어쓰지 않습니다. quad가 막지는 않지만 정의되지 않은 동작입니다.
- `_`로 시작하는 필드에 기대지 않습니다. quad-base 모듈의 `_slotInternal` 같은 필드는 안쪽 계약이라 예고 없이 바뀝니다.
- 기대도 되는 것은 이 쪽과 `quad-types`의 이름 있는 필드뿐입니다.
- `Timeout`의 `_native`처럼 백엔드가 자기 op 사이에서만 주고받는 값은 예외입니다. 그 백엔드 안에서는 자유롭게 씁니다.

**에러가 사용자의 줄을 가리키게 하기**

백엔드와 플러그인은 자기 quad-error 사본으로 네임스페이스를 만들지 않고, [`q.errorNamespace`](/reference/core/01-quad-module/#qerrornamespace) 하나를 씁니다. 사본마다 태그 맵이 갈리면 경계를 찾는 탐색이 끊기기 때문입니다.

- 공개 함수를 표면으로 태깅합니다. `q.errorNamespace.setFuncLevel(QuadTypes.ERROR_LEVEL_SURFACE, fn1, fn2, …)`입니다.
- 함수를 손으로 나열하지 말고, 다 지은 내보내기 테이블을 한 번 훑어 함수 필드를 태깅합니다. 새로 더한 함수가 빠지지 않습니다.
- 생성자가 돌려주는 객체의 메서드는 내보내기를 훑은 뒤에 생기므로, 그 생성자가 메서드를 만들 때 태깅합니다.
- 백엔드가 심는 op도 같은 네임스페이스에 태깅합니다. 빠뜨리면 그 아래에서 난 에러가 엉뚱한 줄을 가리킵니다.
- 잘못된 입력은 `q.errorNamespace.errorBeforeNearest(message, QuadTypes.ERROR_LEVEL_SURFACE)`로 던집니다. 검사가 공개 함수 몇 단계 안쪽에 있어도, 그 공개 함수를 부른 사용자의 줄을 가리킵니다.
- 던지는 헬퍼 자신은 태깅하지 않습니다. 태깅하면 에러가 그 헬퍼를 부른 자리를 가리킵니다.

태깅한 공개 함수 안에서 quad 자신이 던지는 에러도 그 함수를 부른 사용자의 줄을 가리킵니다. 예를 들어 잘못된 `Modifier`가 그 함수 안쪽 원소에 닿은 경우입니다.

**에러 메시지**

- `QuadNNNN`은 quad의 식별자입니다. 자기 메시지에는 붙이지 않고 자기 이름을 머리에 씁니다. 예: `MyKit.Slider: Max must be greater than Min`.
- 메시지는 사람이 읽는 진단이지 API가 아닙니다. 코드가 문구로 분기하지 않습니다(`string.find(err, "...")`). 실패를 코드에서 가르려면 부르기 전에 조건을 확인합니다.

**mock 백엔드**

테스트용 mock(`quad-base/test/mock.luau`)이 같은 계약을 모두 구현하고, 같은 `UseProvider` 경로로 설치됩니다. 계약이 실제로 어떻게 읽히는지 보려면 이 파일을 봅니다.

- mock은 quad의 계약을 검증하는 하네스이지 엔진 시뮬레이터가 아닙니다. 엔진의 동작은 quad 계약이 기대는 것만 흉내 냅니다.
- 그러니 mock에서 본 결과를 엔진의 동작으로 읽지 않습니다. 예를 들어 mock에는 레이아웃이 없고, 같은 값을 다시 대입했을 때의 변경 신호도 엔진과 다를 수 있습니다.
- 앱이나 컴포넌트 라이브러리를 엔진 없이 테스트할 소비자용 mock은 이것과 별개이고, 아직 공개되지 않았습니다([확장 03. Studio 없이 테스트하기](/extend/03-testing-with-a-provider/)).

---

## 2. 물리 트리 조작 (`native*`)

`Slot`의 트리가 원소를 넣고, 빼고, 옮길 때 부르는 op입니다.

```
nativeInsert  (target: any, offset: number, elements: { any }) -> ()
nativeExtract (target: any, offset: number, elements: { any }, newElements: { any }?) -> ()
nativeRemove  (target: any, offset: number, elements: { any }, newElements: { any }?) -> ()
nativeMove    (target: any, fromOffset: number, elements: { any }, toOffset: number) -> ()
nativeSwap    (target: any, offsetA: number, elementsA: { any }, offsetB: number, elementsB: { any }) -> ()
nativeDispose (element: any) -> ()
```

| op | 할 일 | Roblox 구현 |
|---|---|---|
| `nativeInsert` | `elements`를 `target` 아래에 넣습니다. | `element.Parent = target` 반복 |
| `nativeExtract` | `elements`를 트리에서 빼되 파괴하지 않습니다. `newElements`가 있으면 그 자리에 넣습니다. | `element.Parent = nil` 반복 |
| `nativeRemove` | `elements`를 트리에서 빼며 파괴합니다. `newElements`가 있으면 그 자리에 넣습니다. | `element:Destroy()` 반복 |
| `nativeMove` | 한 블록을 `fromOffset`에서 `toOffset`으로 옮깁니다. | 빈 함수(§2.1) |
| `nativeSwap` | 두 블록을 맞바꿉니다. | 빈 함수(§2.1) |
| `nativeDispose` | 트리 밖에 있는 값 하나를 파괴합니다. | `element:Destroy()` |

**인자를 읽는 법**

- 대상은 언제나 원소 배열로 오고, 개수는 `#elements`입니다.
- 배열로 넘기는 것은 Roblox의 자식이 순서 없는 집합이라, offset으로 인스턴스를 되찾을 수 없기 때문입니다.
- `offset`은 모두 0부터 세는 절대 offset입니다. 펼친 트리 전체의 좌표이고, 한 `Slot` 안의 인덱스가 아닙니다.
- 배치, 값의 전파, 파괴가 진행되는 도중에 넘어오는 `offset`은 참고값입니다. 계약은 최종 논리 `Offset`뿐입니다.
- `nativeMove`의 `fromOffset`은 옮기기 전, `toOffset`은 옮긴 뒤 블록 첫 원소의 offset입니다.
- `nativeSwap`의 두 offset은 둘 다 바꾸기 전의 값입니다. 두 블록의 원소 수가 다르면 사이의 원소가 그 차이만큼 밀립니다.

**교체는 한 번의 호출입니다**

교체와 Splice는 따로 op가 없습니다. `newElements`를 받은 `nativeRemove`(파괴하며 교체)나 `nativeExtract`(살려 두고 교체)가 그 일을 합니다. 빼기와 넣기를 한 호출로 받는 것은, 둘 사이에 인덱스가 어긋난 채 리플로우가 한 번 더 일어나지 않게 하려는 것입니다.

### 2.1 Roblox에서 `nativeMove`/`nativeSwap`이 no-op인 이유

Roblox 백엔드는 `offset` 인자를 모두 무시합니다. 자식이 보이는 순서는 `LayoutOrder`가 정하고, `Parent`에 붙은 순서와는 관계가 없기 때문입니다. 순서는 quad 쪽의 기록일 뿐입니다.

- 그래서 quad-roblox의 `nativeMove`와 `nativeSwap`은 빈 함수입니다. mock도 같습니다.
- 아무것도 하지 않는 op도 명시적으로 심어야 합니다. 심지 않으면 다른 op처럼 안내 스텁이 에러를 냅니다(§7).
- `.Parent`를 떼었다 다시 붙여 순서를 흉내 내지 않습니다. `AncestryChanged`가 다시 나고 깜빡이지만, Roblox에서는 보이는 것이 하나도 바뀌지 않습니다.

DOM처럼 자식의 순서가 실제 성질인 플랫폼이라면 이 둘을 실제로 구현하고, 그때 `offset` 인자를 씁니다.

---

## 3. 판정·훅·조회 op

원소를 다루지 않고, 판정하거나 훅을 걸거나 찾는 op 다섯입니다.

```
isInst          (value: any) -> boolean
onDestroying    (inst: any, fn: () -> ()) -> { Connected: boolean, Disconnect: (self: any) -> () }
nativeClaim     (inst: any) -> ()
isClaimed       (inst: any) -> boolean
nativeFindChild (inst: any, key: any, className: string?) -> any
```

**`isInst(value)`**

"이 값이 이 백엔드의 원소인가"에 답합니다. quad-base는 원소의 타입을 모르므로, 원소인지 가리는 일을 모두 이 술어에 맡깁니다.

- quad-roblox: `typeof(value) == "Instance"`
- mock: mock 인스턴스인가

**`onDestroying(inst, fn)`**

원소가 파괴될 때 `fn`을 부르는 훅입니다. quad-roblox 구현은 `inst.Destroying:Connect(fn)`입니다.

- `Connected` 필드와 `Disconnect` 메서드가 있는 연결 모양의 값을 돌려줍니다. `Effect`가 묶임을 풀 때 이것을 끊습니다.
- `Disconnect`는 콜론으로 부르고(`conn:Disconnect()`), 두 번 불러도 아무 일이 없어야 합니다.
- `fn`은 파괴하는 호출 안에서 불러도 되고, 뒤로 미뤄 불러도 됩니다. quad는 둘 다 견딥니다.

| 구현 | `fn`이 불리는 때 |
|---|---|
| Roblox, `SignalBehavior`가 Immediate | `Destroy()` 안에서 |
| Roblox, `SignalBehavior`가 Deferred | 다음 재개 지점에서 |
| mock | `Destroy()` 안에서. 미루는 쪽은 구현하지 않습니다. |

`fn`이 뒤로 미뤄져도, quad-roblox의 `isHeld`는 파괴되는 그 자리에서 `false`가 됩니다. `gcconn`은 언제나 그 자리에서 끊기기 때문입니다.

**`nativeClaim(inst)`**

원소 하나를 quad의 것으로 등록합니다.

- `q.Elem`이 인스턴스를 만든 직후, 그리고 `Claim`이 이미 있는 트리를 넘겨받을 때 원소마다 한 번 불립니다.
- 같은 원소를 두 번 등록하려 하면 던집니다. quad-roblox는 [`Quad0225`](/reference/errors/07-roblox/#quad0225)를 냅니다.
- 이미 파괴된 원소를 등록하는 것은 정의되지 않은 동작입니다. 가드하지 않아도 됩니다.
- quad-roblox는 여기서 GC 앵커 `gchold`와, 절대 발화하지 않는 시그널 연결 `gcconn`을 만듭니다.

**`isClaimed(inst)`**

"이 원소가 quad의 손에 닿았고, 지금도 살아 있는가"에 답합니다. 앱 코드도 물을 수 있습니다([core/10](/reference/core/10-lifetime-sentinels/#qbackendisclaimedinst)).

| 원소 | 돌려줄 것 |
|---|---|
| `nativeClaim`을 거친, 살아 있는 원소 | `true` |
| `nativeClaim`을 거치지 않은 원소 | `false` |
| quad가 파괴한 원소. 백엔드 쪽에서는 `nativeRemove`나 `nativeDispose`로 죽은 원소 | 그 즉시 `false`. 모든 백엔드가 지켜야 합니다. |
| quad 밖에서 엔진이 직접 파괴한 원소 | 엔진이 파괴를 그 자리에서 알려 주면, 그 즉시 `false` |

- 엔진이 파괴를 알려 주지 못하는 백엔드는, quad의 제거 경로에서 죽음을 약한 맵 등에 적어 셋째 줄을 지킵니다. 그 백엔드에서는 quad 밖 파괴 뒤의 결과가 정의되지 않으니, 사용자에게 `q.dispose`를 쓰라고 안내합니다.
- 파괴된 원소는 GC를 기다리지 않고 바로 `false`여야 합니다. 약한 기록만 보면 다음 GC까지 `true`로 읽혀, `Slot`이 파괴된 원소를 앉힙니다.
- 자동으로 등록해 주지 않습니다. `nativeClaim`을 거친 것만 `true`여야 `Claim`이 성립합니다.
- 싸게 만듭니다. 자식 하나마다 한 번 불립니다.

**`isClaimed`가 불리는 곳**

| 부르는 곳 | `false`일 때 |
|---|---|
| `Slot`이 원소를 받을 때 | 거부합니다([`Quad0219`](/reference/errors/07-roblox/#quad0219)). |
| 정적 자식 자리마다(`q.Elem "<Class>" { child }`) | 거부합니다([`Quad0219`](/reference/errors/07-roblox/#quad0219)). |
| `Claim`이 넘겨받을 트리를 훑을 때, 모든 인스턴스에 | 하나라도 `true`면 아무것도 등록하지 않고 거부합니다. |

quad-roblox 구현은 `nativeClaim`이 남긴 `gchold`가 있고, 그때 `ClassName` 변경 시그널에 건 `gcconn`이 아직 연결되어 있는지 봅니다. 이 연결은 발화하지 않고, 인스턴스가 파괴되면 엔진이 끊습니다. mock은 `Instance.new`로 만든 것을 처음부터 등록된 것으로 두고, `Instance.foreign`으로 만든 것을 밖의 인스턴스로 둡니다.

**`nativeFindChild(inst, key, className?)`**

매퍼의 키로 직계 자식을 찾습니다.

- 키가 무슨 뜻인지는 백엔드가 정합니다. Roblox는 `Name`이고, 웹이라면 id나 selector일 수 있습니다.
- 셋째 인자는 매퍼의 클래스 이름입니다. 이름은 맞지만 그 클래스가 아닌 자식이면 `nil`을 돌려줍니다.
- `nil`은 찾지 못한 것과 같이 취급되어, `Claim`이 "no child matched" 에러를 냅니다.
- quad-roblox: `inst:FindFirstChild(key)` 뒤에 `child:IsA(className)`
- mock: `ClassName` 비교

### 3.1 자기 값 타입에 브랜드 붙이기 — `Brand()`

백엔드가 자기 값 타입을 더할 때 쓰는 팩토리입니다. quad-roblox의 `Tween`처럼 디스패치가 알아봐야 하는 값에 붙입니다. quad-base가 `State`, `Slot`, `Tag`에 붙이는 것과 같은 도구입니다. quad-base 없이도 닿도록 `quad_types`가 런타임 값으로 내보냅니다(`require(quad_types).Brand()`).

| 호출 | 하는 일 |
|---|---|
| `local B = QuadTypes.Brand()` | 브랜드 하나를 만듭니다. 약한 키 집합 하나를 쥔 객체입니다. |
| `B:Register(x)` | `x`를 이 브랜드의 멤버로 등록합니다. 값을 만드는 팩토리가 부릅니다. |
| `B:Is(x)` | `x`가 등록된 멤버인지 답합니다. 던지지 않고, `nil`에는 `false`입니다. |
| `quad.BrandPredicates:Register(isX)` | 브랜드 술어 `isX`를 모듈에 등록합니다. `quad`는 설치 함수가 받은 모듈입니다. |

- 멤버 집합은 약한 키라, 값이 GC되면 항목도 사라집니다.
- 등록을 푸는 op와 "어느 브랜드인가"를 묻는 op는 없습니다.
- 브랜드를 붙였으면 모듈 표면에 `is<Brand>` 술어를 얹고, 그 술어를 `quad.BrandPredicates`에 등록합니다. `q.isTween`이 그 예입니다.
- 디스패치는 매치 실패 메시지와 props 검사에서, 모듈의 `is*` 필드 중 등록된 술어만 봅니다. 사용자가 붙인 `is*` 헬퍼를 브랜드로 오인하지 않기 위해서입니다.
- 등록된 술어에 걸린 값은 매치 실패 메시지에 브랜드 이름이 실리고, quad 값용 꼬리 문장을 받습니다.

등록을 빠뜨려도 동작은 같습니다. 다만 그 값의 매치 실패 메시지에 브랜드 이름이 없고 "프로바이더가 설치됐는지 확인하라"는 꼬리가 붙습니다. `q.Elem "Frame" (yourValue)`처럼 중괄호를 빠뜨린 호출도 막지 못합니다. 자세한 것은 [브랜드 술어](/reference/core/11-predicates/)와 [`Quad0076`](/reference/errors/02-dispatch-bookkeeping/#quad0076)에 있습니다.

**예시**

```luau
const QuadTypes = require("@game/ReplicatedStorage/roblox_packages/quad_types")
const SpringBrand = QuadTypes.Brand()

local function isSpring(x: any): boolean
	return SpringBrand:Is(x)
end

local function Spring(target: number)
	const self = { Target = target }
	SpringBrand:Register(self)
	return self
end

-- 설치 함수 안에서(모듈을 받는 자리)
q:AddPlugin(function(quad: any)
	quad.BrandPredicates:Register(isSpring)
	return { isSpring = isSpring }
end)

print(isSpring(Spring(1)), isSpring({ Target = 1 })) --> true false
```

---

## 4. 생명주기 hold op

"이 값은 저 원소가 사는 동안 살아 있어야 한다"를 지키는 일 중, 인스턴스 쪽의 기록을 맡는 op 넷입니다. Luau에는 ephemeron이 없어서 백엔드가 직접 구현합니다.

```
holdLifetime    (inst: any, value: any) -> ()
releaseLifetime (value: any) -> ()
isHeld          (value: any) -> boolean
isHeldBy        (value: any, inst: any) -> boolean
```

그 위의 `bindLifetime`, `unbindLifetime`, `canBound`, `canExecute`는 quad-base가 짓습니다. nil 검사, 거부 메시지, `Observer`와 `Effect`의 훅, 전역 구독 상태는 모두 quad-base에 있습니다.

**`holdLifetime(inst, value)`**

`value`를 `inst`에 묶습니다. 이것이 묶기의 확정입니다.

- `value`를 `inst`의 강한 참조 홀더에 넣습니다. `inst`가 사는 동안 `value`는 GC되지 않습니다.
- `value` 쪽에는 살아 있는지 판단할 근거를 약한 참조로 남깁니다. `isHeld`가 이것을 봅니다.
- quad-base는 자기 검사를 모두 통과한 뒤에 이것을 부르고, 이것이 돌아온 뒤에 값의 훅을 돌립니다.
- `inst`가 이 백엔드의 quad 원소가 아니면, 아무것도 쓰지 않고 던집니다.
- 메시지의 머리는 `bindLifetime:`으로 씁니다. 사용자가 부른 것은 `bindLifetime`이고, `holdLifetime`은 모릅니다.
- quad-roblox는 [`Quad0226`](/reference/errors/07-roblox/#quad0226)을 냅니다.
- 파괴된 인스턴스를 `isClaimed`처럼 바로 거부하지는 않고, `nativeClaim`이 남긴 기록이 있는지만 봅니다.
- 파괴 상태까지 보면, GC 전에 다시 등록된 파괴된 인스턴스가 끊기지 않는 연결을 얻어 영영 살아 있는 것으로 읽힙니다.
- mock도 같은 검사를 합니다. `Instance.foreign`으로 만든 것만 거부합니다.

**`releaseLifetime(value)`**

`holdLifetime`을 되돌립니다. 홀더에서 `value`를 빼고, 남긴 근거를 지웁니다.

- 묶여 있지 않은 값이면 아무것도 하지 않습니다.
- `inst`는 건드리지 않습니다.
- 뒤처리를 부르거나 안쪽 구독을 떼지 않습니다. 그 일은 quad-base의 `unbindLifetime`이 이것을 부르기 전에 끝냅니다.
- `nil` 검사는 quad-base가 하므로 여기에는 필요 없습니다.

**`isHeld(value)`**

`value`에 남긴 근거가 아직 살아 있는지 답합니다.

- 순수 술어입니다. 던지지 않고, `nil`에는 `false`를 돌려줍니다.
- 값이 전파될 때마다 불리므로 싸게 만듭니다.
- quad-roblox와 mock은 `holdLifetime`이 복사해 둔 `gcconn`의 `.Connected`를 봅니다. 인스턴스가 파괴되면 바로 `false`가 되고, 그 뒤 GC가 약한 항목을 치웁니다.

**`isHeldBy(value, inst)`**

`value`를 쥔 것이 바로 이 `inst`인지 답합니다. 순수 술어입니다. quad-base는 거부 메시지 하나를 고르는 데만 씁니다(`… already bound to this Instance (the same handle at two positions?)`).

**quad-base의 `bindLifetime`이 hold op를 부르는 순서**

| 순서 | 하는 일 | 던지면 |
|---|---|---|
| 1 | `inst`와 `value`의 nil 검사 | [`Quad0102`](/reference/errors/06-module-backend/#quad0102), [`Quad0103`](/reference/errors/06-module-backend/#quad0103) |
| 2 | 원시값 거부. 테이블, 함수, userdata만 받습니다. | [`Quad0265`](/reference/errors/06-module-backend/#quad0265) |
| 3 | `canBound`가 거짓이면 거부. 메시지 하나를 고르려고 `isHeldBy`를 부릅니다. | [`Quad0104`](/reference/errors/06-module-backend/#quad0104)(구독 중), [`Quad0232`](/reference/errors/06-module-backend/#quad0232)(이미 묶임) |
| 4 | 값의 묶기 전 훅 | 아무것도 남지 않습니다. |
| 5 | `holdLifetime` | 백엔드의 인스턴스 검사. 아무것도 남지 않습니다. |
| 6 | 값의 묶은 뒤 훅. `Observer`의 따라잡기, `Effect`의 `onDestroying` 연결입니다. | 값은 묶인 채 남습니다. |

- 값 쪽 검사(3)가 인스턴스 검사(5)보다 먼저 돕니다. 이미 다른 곳에 묶인 값을 quad 원소가 아닌 인스턴스에 넣으면 "already bound"가 납니다.
- 6은 사용자 콜백을 돌립니다. 거기서 던지는 것은 정의되지 않은 동작이고, quad는 pcall로 감싸지 않습니다.

`unbindLifetime(value)`는 nil과 원시값 검사, `Effect`의 `Destroying` 연결 끊기, `releaseLifetime` 순으로 돕니다. `canExecute(v)`는 `isHeld(v)`가 참이거나, `v`가 `Observer`나 `Effect`이면서 구독 중(`.Subscribed`)일 때 참입니다. `canBound(v)`는 그 반대입니다.

**하면 안 되는 것**

- hold op를 `Init` 때 지역 변수에 담아 두지 않습니다. 미리 담아 두면 나중에 심은 구현이 아니라 스텁을 계속 부릅니다.
- quad-base는 부를 때마다 `module.Backend.isHeld(v)`처럼 필드로 읽습니다. 백엔드도 자기 op를 부를 일이 있으면 같은 방식으로 읽습니다.

### 4.1 Roblox의 파괴 동작

Roblox에서 부모에 `:Destroy()`를 부르면, 엔진이 자손까지 파괴하고 각각의 `Destroying`을 발화합니다. quad가 파괴를 아는 통로는 `onDestroying` 하나이고, 서브트리의 `Effect` 뒤처리는 그 발화를 타고 불립니다.

이것은 Roblox 엔진의 동작이지, 백엔드에 부과된 계약이 아닙니다. "자손까지 파괴하라"는 주입 op는 없습니다. 자기 플랫폼의 파괴 동작이 다르면, `onDestroying`이 불리는 때가 그만큼 달라질 뿐입니다.

---

## 5. 메타데이터 op와 시간 op

### 5.1 `Tag`/`Attr`

`q.Tag`와 `q.Attr`의 핸들러가 부르는 op입니다.

```
addTag    (inst: any, names: { string }) -> ()
removeTag (inst: any, names: { string }) -> ()
setAttr   (inst: any, name: string, v: any) -> ()
```

- 태그 op는 이름 하나가 아니라 이름 배열을 받습니다. 웹 백엔드라면 `className`을 한 번에 다시 쓰는 편이 자연스럽기 때문입니다.
- Roblox에는 여럿을 한 번에 다는 API가 없어서, quad-roblox가 `CollectionService:AddTag`와 `:RemoveTag`를 반복해 부릅니다.
- `setAttr(inst, name, nil)`은 삭제입니다. 다른 플랫폼이라면 `nil`을 따로 처리합니다.
- Roblox의 `inst:SetAttribute(name, nil)`은 그대로 삭제라, quad-roblox는 위임만 합니다.
- 값과 이름의 검사는 백엔드의 몫입니다. quad-base는 `q.Attr({ … })`에서만 함수, 테이블, 빈 이름을 만들 때 거릅니다.
- `[q.AttrKey(name)] = v`와 `State`가 나중에 내보내는 값은 검사 없이 `setAttr`까지 옵니다.
- quad-roblox는 Roblox의 `SetAttribute`가 지원하지 않는 타입과 이름 규칙을 스스로 던지게 둡니다. mock은 테이블, 함수, 스레드만 거부하고 이름은 검사하지 않습니다.

### 5.2 시간 op

`q.Debounce`와 `q.Throttle`이 이 둘 위에 서 있습니다.

```
setTimeout   (func: () -> (), delay: number) -> Timeout
clearTimeout (timeout: Timeout) -> ()
```

- `Timeout`은 `{ __quadTimeout = true, _native = … }` 모양입니다. `_native`는 백엔드만 읽습니다.
- `clearTimeout`은 `__quadTimeout` 필드로 남의 값을 거릅니다. quad-roblox는 [`Quad0217`](/reference/errors/07-roblox/#quad0217)을 냅니다.
- 이미 불렸거나 취소된 `Timeout`에 `clearTimeout`을 부르면 아무 일도 하지 않습니다. Roblox의 `task.cancel`이 끝난 스레드에 조용히 넘어가는 것과 같습니다.

**`task.delay`와 인자 순서가 반대입니다**

quad는 `setTimeout(func, delay)`이고 Roblox는 `task.delay(delay, func)`입니다. quad-roblox는 순서를 뒤집어 부릅니다.

---

## 6. 프로바이더 설치와 1슬롯 identity 락

```luau
-- 설치 경로는 프로젝트 구성에 따라 다르다(시작하기 00장 참고)
const Quad = require("@game/ReplicatedStorage/roblox_packages/quad_base")
const QuadRoblox = require("@game/ReplicatedStorage/roblox_packages/quad_roblox").QuadRoblox
const q = Quad:UseProvider(QuadRoblox)
```

자기 백엔드의 프로바이더 함수는 이런 모양입니다.

```luau continue
const customWidgetNamespace = { -- 이 백엔드가 얹는 고유 표면
	Button = function(props: any): any
		return props
	end,
}

local function CustomProvider(quad: any)
	-- [1] 주입 op를 심는다(§2~§5 전부)
	quad.Backend.nativeInsert = function(target: any, _offset: number, elements: { any })
		for _, element in elements do
			element.Parent = target
		end
	end
	-- ... 나머지 19개 ...

	-- [2] 백엔드 고유 표면을 확장 테이블로 만든다
	const extension = {
		Widget = customWidgetNamespace,
	}

	-- [3] 이름과 버전을 적는다
	quad.Backend.provider = table.freeze({ name = "my-backend", version = "1.0.0" })

	return extension
end

local function OtherProvider(_quad: any)
	return {}
end

const custom = Quad.NewModule():UseProvider(CustomProvider)
print(custom:UseProvider(CustomProvider) == custom) --> true
print((pcall(function()
	custom:UseProvider(OtherProvider)
end))) --> false
```

**계약**

1. 모듈 인스턴스 하나에 프로바이더는 하나입니다. 자리를 차지하는 것은 프로바이더 함수의 identity입니다.
2. 같은 함수를 다시 넘기면 아무 일도 하지 않습니다. 보통은 require 캐시가 같은 함수를 주므로 그대로 통과합니다.
3. 다른 함수를 넘기면 던집니다([`Quad0213`](/reference/errors/06-module-backend/#quad0213)). 다른 백엔드든, 같은 백엔드의 다른 사본이나 버전이든 같습니다.
4. 자리는 프로바이더 함수가 무사히 돌아온 뒤에 차지됩니다. 설치 도중 던지면 자리는 비어 있으니, 원인을 고치고 다시 부를 수 있습니다.

락은 프로바이더가 아니라 `UseProvider` 안에 있습니다. 프로바이더가 가드를 빠뜨려도, 바깥에서 두 번 부르는 것은 막힙니다.

**확장 테이블의 병합**

- 돌려준 확장 테이블은 모듈에 키 단위로 병합됩니다(얕은 복사).
- 병합 뒤에는 `q.Elem`처럼 모듈에서 바로 꺼내 씁니다. 반환 타입이 교집합으로 합쳐지므로 캐스트가 필요 없습니다.
- quad-roblox의 확장(`RobloxExtension`)은 `Elem`, `Modifier`, `Spread`, `Mapper`, `OnChange`, `OnEvent`, `Out`, `ForClasses`, `Animate`, `Tween`, `isTween`입니다.

**맨 위 표면의 이름 여덟**

`Elem`, `Modifier`, `Spread`, `Mapper`, `OnChange`, `OnEvent`, `Out`, `ForClasses`는 quad-base가 이름을 정합니다.

- quad-base는 이 여덟 자리에 [`Quad0108`](/reference/errors/06-module-backend/#quad0108) 안내 스텁을 깔아 두고, 프로바이더가 확장 테이블로 덮어씁니다.
- 다른 백엔드도 같은 일을 하는 표면을 같은 이름으로 내면, 소비자 코드가 백엔드를 바꿔도 이름이 그대로입니다.
- 타입 없는 원재료 `q.Raw.Modifier`, `q.Raw.Spread`, `q.Raw.Mapper`는 quad-base에 있습니다. 타입이 붙은 표면은 그 위에 얹습니다.

**백엔드가 값의 층을 더할 때**

quad-base의 `ModifierFieldOut<T>`는 quad-base가 아는 층(`State`, `None`, `nil`)만 감쌉니다. 이것은 Modifier `Peek`의 반환과 setter 변환 함수의 `old`에 쓰입니다. quad-roblox의 `Tween<T>`처럼 백엔드에만 있는 값의 층은 quad-base가 알 수 없습니다.

- 백엔드의 타입이 붙은 표면에서는 백엔드가 그 층을 채웁니다.
- 타입 없는 `q.Raw.Modifier()`에서는 부르는 쪽이 그 층을 `T` 안에 넣어야 합니다. 이것을 그 백엔드의 문서에 밝힙니다([core/08](/reference/core/08-modifier/)).

**버전 패턴 문법**

`QuadRoblox`는 설치될 때 받은 quad-base의 `Version`을 자기 패턴과 맞춰 보고, 맞지 않으면 그 자리에서 던집니다([`Quad0228`](/reference/errors/07-roblox/#quad0228)). 패턴은 `type_version_check`의 문법이고, [`q:AssertProvider`](/reference/core/01-quad-module/#qassertprovidername-versionpattern)도 같은 문법으로 맞춰 봅니다.

1. 먼저 `|`로 나눕니다. 나뉜 대안 중 하나라도 맞으면 통과입니다.
2. 대안마다, 그리고 실제 버전도, `+` 뒤의 빌드 메타데이터를 버립니다.
3. 남은 것을 첫 `-`에서 core와 프리릴리즈 꼬리로 나눕니다.
4. 꼬리가 있고 없음은 패턴과 버전이 같아야 합니다. 꼬리 없는 패턴은 `"3.*.*"`를 포함해 rc 빌드를 받지 않고, 꼬리 있는 패턴은 릴리즈를 받지 않습니다.
5. core와 꼬리를 각각 `.`로 나눠 따로 맞춰 봅니다. 자리 개수가 다르면 맞지 않습니다.
6. 자리마다 아래 표대로 맞춰 봅니다.

| 패턴의 자리 | 맞는 것 |
|---|---|
| `*` | 무엇이든 |
| `N^` | `N` 이상의 숫자. `N`보다 크면 그 구간(core나 꼬리)의 뒤 자리는 보지 않고 통과합니다. 같으면 다음 자리로 갑니다. |
| 그 밖 | 글자가 정확히 같은 것. 꼬리의 `rc`, `beta` 같은 글자 자리가 여기에 듭니다. |

- `N^`의 `N`은 ASCII 10진 정수입니다. 16진, 지수, `inf`, `nan`, 부호, 공백은 정의되지 않습니다.
- `^` 앞이 숫자가 아니면(`x^`, `^` 하나) 그 자리는 맞지 않습니다.
- core의 하한을 넘어도 꼬리는 따로 맞춰 봅니다. `"3.3^.0^-rc.1^"`은 `3.4.0-rc.0`을 받지 않으니, 구간을 나누려면 `|`를 씁니다.

| 패턴 | 받는 버전 |
|---|---|
| `"3.*.*"` | 메이저 3의 릴리즈 전부. rc는 받지 않습니다. |
| `"3.2^.0^"` | 3.2.0 이상의 3.x 릴리즈 |
| `"3.3^.0^\|4.0^.0^"` | 3.3.0 이상의 3.x 릴리즈와 4.x 릴리즈. 메이저 여럿과 맞는 백엔드는 확인한 구간을 이렇게 나열합니다. |
| `"3.3.0-rc.2"` | 그 rc 하나 |
| `"3.3.0-rc.1^"` | 3.3.0의 rc.1 이후 rc |
| `"3.4.0\|3.4.0-rc.1^"` | 3.4.0 릴리즈와, 그 rc.1 이후 rc |

**하면 안 되는 것**

- 프로바이더 본문 안에서 `q:UseProvider(다른 것)`을 부르지 않습니다. "Roblox와 사내 확장"을 함께 얹으려면 확장을 `AddPlugin`으로 얹습니다.
- 설치 함수 안에서 yield하지 않습니다. quad-roblox에는 yield가 없습니다.
- 백엔드 팩토리를 `AddPlugin`으로 넘기지 않습니다. `AddPlugin`은 같은 병합을 하지만 락이 없습니다.

설치 중에 스택 오버플로가 나면, 프로바이더가 자기 자신을 `UseProvider`로 다시 부르지 않는지 봅니다. 핸들러가 두 번 등록된 것처럼 보이면, 설치 함수가 yield하는 동안 다른 스레드가 같은 설치를 부르지 않았는지 봅니다.

### `q.Backend.provider`

설치된 프로바이더가 자기 이름과 버전을 적어 두는 자리입니다.

```luau
provider: { read name: string, read version: string }?
```

- 함수가 아니라 데이터입니다. quad-base는 여기에 스텁을 두지 않으므로, 적지 않으면 `nil`입니다.
- [`q:AssertProvider(name, versionPattern)`](/reference/core/01-quad-module/#qassertprovidername-versionpattern)가 이 기록을 읽습니다. 킷 같은 소비자가 프로바이더 함수의 identity 대신 이름과 버전으로 확인하므로, 다른 패키지 사본끼리도 같은 프로바이더로 알아봅니다.
- 다른 op처럼 프로바이더 본문에서 적습니다. 설치가 성공했을 때만 남도록, 확장 테이블을 다 만든 뒤에 적습니다.
- `version`은 SemVer 문자열입니다. `AssertProvider`는 위의 패턴 문법으로 맞춰 봅니다.
- quad-roblox는 `{ name = "quad-roblox", version = <자기 버전> }`을 얼려서 적습니다.

**예시**

```luau
const provider = q.Backend.provider
if provider then
	print(provider.name) --> quad-roblox
end
```

---

## 7. 슬롯이 비어 있으면 어떻게 되나

quad-base는 주입 op 스무 자리 모두에 안내 스텁을 깔아 둡니다. 백엔드 없이 부르면 nil 호출로 죽지 않고, 부른 줄에서 이름이 박힌 에러가 납니다.

| 코드 | 때 |
|---|---|
| [`Quad0108`](/reference/errors/06-module-backend/#quad0108) | 심지 않은 op를 처음 부를 때. 메시지에 그 op의 이름이 들어갑니다(`quad: nativeInsert is not available - …`). |

이 스텁은 프로바이더가 덮어쓸 때까지만 그 자리에 있습니다. 백엔드가 op 하나를 빠뜨리면, 그 op를 처음 쓰는 순간 이름이 에러 메시지에 나옵니다. 다른 op를 조합해 대신 만들어 주는 폴백은 없습니다.

---

## 관련

- [core/10 생명주기와 센티널](/reference/core/10-lifetime-sentinels/): hold op 위에 quad-base가 짓는 `bindLifetime`, `unbindLifetime`, `canBound`, `canExecute`의 사용자 표면
- [extend/02 디스패치 핸들러 계약](/reference/extend/02-dispatch-handler-contract/): 이 op들을 부르는 핸들러 쪽의 계약
- [Quadnomicon Vol. 10](/quadnomicon/10-multi-backend-abstract-machine/): 이 경계를 왜 이렇게 그었는가
