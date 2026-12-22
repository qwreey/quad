---
title: 브랜드 술어
description: 값이 어떤 quad 타입인지 판정하는 is* 술어 표 — 참인 값, 포함 관계, 신원 판정의 예외
---
값이 어떤 quad 타입인지 알려 주는 함수들입니다. quad의 값은 만들어질 때 자기 종류에 등록되고, `is*` 술어는 그 등록을 봅니다. 필드 모양을 보지 않으니, 같은 모양으로 흉내 낸 테이블은 `false`입니다.

| 알고 싶은 것 | 항목 |
|---|---|
| 이 값이 `Source`인가, `Ref`인가 | [술어 표](#술어-표) |
| 두 술어가 함께 참일 수 있나 | [포함 관계](#포함-관계) |
| `q.None` 같은 값은 어떻게 판정하나 | [브랜드가 없는 값](#브랜드가-없는-값) |
| 자기 값 타입에 술어를 붙이려면 | [`q.BrandPredicates`](#qbrandpredicates) |
| 술어가 까닭 없이 `false`일 때 | [사본 경계](#사본-경계) |

이 쪽의 항목: [술어 표](#술어-표) · [포함 관계](#포함-관계) · [브랜드가 없는 값](#브랜드가-없는-값) · [`q.BrandPredicates`](#qbrandpredicates) · [사본 경계](#사본-경계)

```luau
-- 01장의 설정 모듈(시작하기 01 참고)
const q = require("@game/ReplicatedStorage/Client/UI/Quad")
```

---

## 술어 표

값 하나를 받아 그 종류면 `true`를 돌려줍니다.

```luau
isSource: (x: any) -> boolean
```

모든 술어가 이 모양입니다. `q.Backend.isInst`만 인자 이름이 `value`입니다.

**동작**

- 아무것도 바꾸지 않습니다.
- 어떤 값을 넘겨도 에러를 내지 않습니다. 등록되지 않은 테이블, `nil`, 숫자에는 `false`를 돌려줍니다.
- 값에서 종류 이름을 거꾸로 찾는 함수는 없습니다.

| 술어 | 참인 값 |
|---|---|
| `q.isEpoch(x)` | `q.Source(v)`, `q.Ref(v)`, `q.PreRef(v)`, `q.PostRef(v)`. `Revision`을 가진 값입니다. |
| `q.isSource(x)` | `q.Source(v)` |
| `q.isState(x)` | `q.Source(v)`, `:Compute`와 `:Depend`가 만든 `State`, `:Gate`가 만든 `State` |
| `q.isStore(x)` | `q.Store(defaults?)` |
| `q.isObserver(x)` | `state:Observer(fn)`이 돌려준 `Observer` |
| `q.isEffect(x)` | `q.Effect(fn, ...deps)`가 돌려준 `Effect` |
| `q.isBlocker(x)` | `q.Blocker()` |
| `q.isContext(x)` | `q.Context()` |
| `q.isProvider(x)` | `q.Context.Provider(name?)` |
| `q.isModifier(x)` | `q.Raw.Modifier(...)`, `q.Modifier "Class" (...)`, `Modifier.TypedFactory`로 만든 생성자의 결과. 타입이 붙었든 아니든 모두입니다. |
| `q.isRef(x)` | `q.Ref(v)`, `q.PreRef(v)`, `q.PostRef(v)` |
| `q.isPreRef(x)` | `q.PreRef(v)` |
| `q.isPostRef(x)` | `q.PostRef(v)` |
| `q.isMapperDescriptor(x)` | `q.Mapper "Class" (key)(props)`, `q.Raw.Mapper(name)(key)(props)` |
| `q.isSlot(x)` | `q.Slot(initial?)`, 그리고 반응형 자식을 감싸려고 quad가 만드는 `Slot` |
| `q.isTag(x)` | `q.Tag(...)`, `Tag.Merged(...)`, `tag:Added(...)`와 `tag:Removed(...)`의 결과 |
| `q.isAttr(x)` | `q.Attr(...)`, 그리고 `q.StringAttr`, `q.NumberAttr`, `q.BooleanAttr`가 만든 것 |
| `q.isAttrKey(x)` | `q.AttrKey(name)`, 그리고 `Attr` 그룹이 이름마다 쓰는 키 |
| `q.Backend.isInst(value)` | 백엔드가 요소로 치는 값. quad-roblox면 `Instance`입니다. |
| `q.isTween(x)` | `q.Tween { ... }` |

`q.isTween`은 quad-roblox를 설치해야 생깁니다. `q.Backend.isInst`는 백엔드를 설치하기 전에 부르면 [`Quad0108`](/reference/errors/06-module-backend/#quad0108)이 납니다. 나머지는 quad-base에 있습니다.

**예시**

```luau
const hp = q.Source(100)
print(q.isSource(hp), q.isState(hp), q.isEpoch(hp)) --> true true true

const fake = { Get = function() return 1 end }
print(q.isState(fake)) --> false
print(q.isState(nil)) --> false
```

---

## 포함 관계

세 술어는 다른 술어를 포함합니다. 값에 따라 갈라 쓸 때는 좁은 쪽을 먼저 묻습니다.

| 넓은 쪽 | 함께 참인 것 |
|---|---|
| `q.isState(x)` | `q.isSource(x)`. `Source`는 `State`이기도 합니다. |
| `q.isRef(x)` | `q.isPreRef(x)`, `q.isPostRef(x)`. `PreRef`와 `PostRef`는 함께 참일 수 없습니다. |
| `q.isEpoch(x)` | `Source`와 세 종류의 `Ref` 모두 |

그래서 한 값에 술어 여럿이 참일 수 있습니다. 디스패치 에러 메시지도 그 값에 참인 종류를 모두 이름순으로 싣습니다. `q.PreRef(nil)`이면 `brand: Epoch, PreRef, Ref`입니다([`Quad0076`](/reference/errors/02-dispatch-bookkeeping/#quad0076)).

**예시**

```luau
const ref = q.PreRef(nil)
print(q.isEpoch(ref), q.isRef(ref), q.isPreRef(ref), q.isPostRef(ref)) --> true true true false

local function describe(x: any): string
	if q.isSource(x) then
		return "Source"
	elseif q.isState(x) then
		return "State"
	end
	return "다른 값"
end

print(describe(q.Source(1))) --> Source
```

---

## 브랜드가 없는 값

아래 값에는 술어가 없습니다.

| 값 | 판정하는 법 |
|---|---|
| `q.None`, `q.Detach`, `q.KeyGone`, `q.MapperRoot` | `v == q.None`처럼 같은 값인지 비교합니다. `q.isNone` 같은 함수는 없습니다. |
| `q.Relate()`가 돌려주는 것, `q.Void` | 판정할 수단이 없습니다. |

---

## `q.BrandPredicates`

모듈이 브랜드 술어로 치는 함수들의 집합입니다. 백엔드나 플러그인이 자기 값 타입에 `is<Brand>` 술어를 붙일 때 여기에도 등록합니다.

```luau
BrandPredicates: Brand

export type Brand = {
	read Register: (self: Brand, x: any) -> (),
	read Is: (self: Brand, x: any) -> boolean,
}
```

모듈 인스턴스마다 하나씩 있습니다. 설치 함수가 받은 모듈에서 `quad.BrandPredicates:Register(isX)`로 등록합니다. `q.isTween`이 이렇게 등록된 첫 술어입니다.

**등록하면 달라지는 것**

- 디스패치 에러 메시지의 `brand: …`에 그 종류의 이름이 실립니다. 모듈의 `is*` 필드 가운데 이 집합에 등록된 함수만 봅니다.
- 등록된 술어에 걸린 값이 맞는 자리를 못 찾으면, 메시지 끝에 "프로바이더가 설치됐는지 확인하라"는 안내 대신 quad 값용 안내가 붙습니다.
- 중괄호를 빠뜨린 `q.Elem "Frame" (value)`를 에러로 막습니다.
- quad-base의 `q.isX` 술어도 `q.NewModule()`이 모듈을 만들 때 이 집합에 등록합니다.

**하면 안 되는 것**

- 등록을 빠뜨려도 동작은 같으니 놓치기 쉽습니다. 에러 메시지에 자기 값 타입의 이름이 안 실리면 등록을 확인합니다.
- 모듈에 붙인 평범한 헬퍼(`isEmpty`, `isMobile` 등)는 등록하지 않습니다. 등록하지 않은 `is*` 필드는 브랜드 술어로 치지 않습니다.

에러 메시지 끝에 원인 문장을 붙이는 것은 이 집합이 아니라 [`q.Protocols.DispatchHint`](/reference/extend/02-dispatch-handler-contract/#qprotocolsdispatchhint)입니다.

**더 알고 싶다면** — 백엔드가 지켜야 할 것은 [백엔드 프로바이더 계약](/reference/extend/01-backend-provider-contract/)

---

## 사본 경계

술어는 같은 quad-base 사본에서 만든 값만 알아봅니다. 프로젝트에 quad-base가 두 벌 설치되어 있으면, A 사본이 만든 `Source`는 B 사본의 `q.isSource`에서 `false`입니다. `q.Context.Provider`로 만든 프로바이더도 다른 사본에서는 같은 것으로 보이지 않습니다.

`q.NewModule()`로 만든 모듈 인스턴스는 여기 들지 않습니다. 한 사본에서 만든 인스턴스끼리는 서로의 값을 알아봅니다.

술어가 까닭 없이 `false`이거나 quad 값을 넘겼는데 [`Quad0076`](/reference/errors/02-dispatch-bookkeeping/#quad0076)이 나면, `quad_base` 사본이 둘인지 확인합니다.

**예시**

```luau
const other = q.NewModule()
print(other.isSource(q.Source(1))) --> true
```

---

## 관련

- [생명주기와 센티널](/reference/core/10-lifetime-sentinels/): 술어가 없는 센티널
- [Quad 모듈](/reference/core/01-quad-module/): 모듈 인스턴스와 프로바이더 설치
- 브랜드와 타입의 마커 필드가 왜 둘 다 있는지는 [Quadnomicon Vol. 4](/quadnomicon/04-covariant-markers/)
