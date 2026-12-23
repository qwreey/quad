---
title: "03. Studio 없이 테스트하기"
description: "상태 로직은 quad-base만으로 luau 명령에서 검사합니다. Observer·Effect의 수명과 Slot 조립까지 검사하려면 자기 프로바이더를 UseProvider로 설치합니다"
---
# [확장] 03. Studio 없이 테스트하기

> **대상 독자**: 상태 로직이나 화면 트리를 Studio를 켜지 않고 검사하려는 개발자  
> **다루는 개념**: `quad-base`만으로 상태 로직 검사, `q:UseProvider`로 자기 프로바이더 설치, `Quad.NewModule()`로 격리, `q:AssertProvider`와 `q.Backend.provider`, 묶이기 전의 `Observer`와 `q.Backend.bindLifetime`, `q.Dispatch.drive`로 트리 조립 검사

검사할 수 있는 범위는 세 단계입니다.

| 검사할 것 | 필요한 것 |
|---|---|
| 상태 로직 (`Source`, `Compute`, `Store`, `Blocker`) | `quad-base`만 있으면 됩니다. 1절 |
| `Observer`와 `Effect`의 수명, `Slot` 조립 | 프로바이더를 직접 붙입니다. 2절부터 |
| 실제 Roblox 프로퍼티, 이벤트, Tween | Studio에서 확인합니다 |

UI 버그가 첫 단계에서 재현되면 Studio를 열지 않아도 됩니다.

---

## 1. 상태 로직만 검사하기

`quad-base`는 Roblox 전역(`Instance`, `game`, `task`)을 쓰지 않습니다. 그래서 상태 로직은 `luau` 명령에서 그대로 돕니다.

`quad_base` 하나만 설치하는 `luau` 타깃 pesde 프로젝트를 따로 둡니다. 게임 프로젝트와 같은 워크스페이스에 두어도 됩니다.

```toml
# pesde.toml
name = "you/headless_demo"
version = "0.1.0"

[indices]
default = "https://github.com/pesde-pkg/index"

[target]
environment = "luau"

[dependencies]
quad_base = { name = "qwreey/quad_base", version = "^4.1.0" }
```

`pesde install`을 돌리면 `luau_packages/`가 생깁니다.

```
luau_packages/
├── quad_base.luau                              
└── .pesde/qwreey+quad_base/4.0.0/quad_base/src/...
```

둘 다 심볼릭 링크가 아닌 일반 파일이라 `luau` 명령이 그대로 따라갑니다.

게임 프로젝트(`environment = "roblox"`)의 `roblox_packages/`를 `luau` 명령에서 바로 require하는 것은 확인하지 않았습니다. 위처럼 `luau` 타깃 프로젝트를 따로 두는 것이 확인된 방법입니다.

```luau
const Quad = require("../luau_packages/quad_base")

const count = Quad.Source(0)
const isEven = count:Compute(function(c)
    return c:Get() % 2 == 0
end)

assert(count:Get() == 0, "초기값은 0")
assert(isEven:Get() == true, "0은 짝수")

count:Set(1)
assert(count:Get() == 1 and isEven:Get() == false, "파생 상태가 따라온다")
```

`Blocker`도 여기서 검사합니다. `Blocker`는 `state:Apply(blocker)`로 붙인 `State`만 막습니다. 막히는 것은 값이 아니라 아래로 가는 전파입니다.

```luau continue
const raw = Quad.Source(0)
const gate = Quad.Blocker()
const gated = raw:Apply(gate)

gate:On()
raw:Set(1)
raw:Set(2)
assert(gated:Get() == 2, "값은 늘 최신이다. 막히는 것은 아래로 가는 전파다")
gate:Off() -- 밀린 전파가 여기서 한 번 나간다
```

`Observer`와 `Effect`는 여기서 만들 수는 있습니다. `hp:Observer(fn)`은 만들어지는 순간 한 번 돕니다. 그 뒤 `hp:Set`을 부르면 [`Quad0108`](../reference/errors/06-module-backend.md#quad0108) 에러가 납니다. 프로바이더가 없어 수명을 물을 곳이 없기 때문입니다. 그다음을 검사하려면 2절로 갑니다.

---

## 2. 자기 프로바이더를 설치합니다

`Observer`, `Effect`, `Slot`은 인스턴스 수명에 묶여 동작합니다. 그래서 생명주기 op를 심는 프로바이더가 있어야 돕니다.

갖다 쓸 수 있는 공개 mock 패키지는 아직 없습니다. 지금은 자기 프로바이더를 직접 씁니다. 프로바이더가 채워야 하는 계약 전체는 [백엔드 프로바이더 규약](../reference/extend/01-backend-provider-contract.md)에 있습니다.

설치하는 곳은 하나입니다.

```luau skip
const q = Quad.NewModule():UseProvider(myProvider)
```

- `require(quad-base)`가 돌려주는 값은 이미 만들어진 기본 인스턴스입니다. 테스트마다 격리된 인스턴스가 필요하면 `Quad.NewModule()`을 씁니다.
- `UseProvider`는 모듈당 한 슬롯입니다. 같은 프로바이더 함수로 다시 부르면 아무 일도 하지 않습니다.
- 다른 프로바이더 함수를 넣으면 [`Quad0213`](../reference/errors/06-module-backend.md#quad0213) 에러가 납니다. 한 모듈이 두 백엔드를 섬길 수는 없습니다.

### strict에서 프로바이더의 반환 타입

자기 프로바이더 함수의 반환 타입을 `any`나 인덱서 테이블(`{ [any]: any }`)로 주석하지 않습니다.

`:UseProvider`는 `Self & P`를 돌려주고, `P`는 프로바이더의 반환 타입입니다. 그 자리가 `any`나 인덱서 테이블이면, 그 뒤의 모든 `q.<멤버>` 호출이 strict에서 이 에러로 죽습니다.

```text
Cannot call a value of type *error-type* in union
```

반환 타입을 `{}`나 구체 필드 테이블로 주석하면 문제없습니다. 실제 프로바이더도 문제없습니다.

### 테스트할 코드가 `q:AssertProvider`를 부른다면

컴포넌트 킷은 진입점에서 `q:AssertProvider(...)`로 백엔드를 확인합니다([01. quad 위에 라이브러리 얹기](./01-library-on-quad.md)). 이런 코드를 테스트하려면 프로바이더가 `q.Backend.provider`에 이름과 버전을 적어야 합니다. [`q:AssertProvider`](../reference/core/01-quad-module.md#qassertprovidername-versionpattern)와 [`q.Backend.provider`](../reference/extend/01-backend-provider-contract.md#qbackendprovider)를 보세요.

`"quad-roblox"`를 확인하는 킷을 테스트할 때는 그 이름을 빌려 쓴 가짜 프로바이더 대신 실제 quad-roblox 프로바이더를 씁니다.

---

## 3. 묶이기 전의 `Observer`는 변경에 발화하지 않습니다

프로바이더가 있는 채로도 헤드리스 테스트에서 가장 자주 걸리는 함정입니다. `Observer`는 등록하는 순간 한 번 발화합니다. 그 뒤의 변경은 인스턴스에 묶일 때까지 보류됩니다.

```luau skip
const hp = q.Source(100)
local runs = 0
const observer = hp:Observer(function()
    runs += 1
end)
assert(runs == 1, "등록 즉시 1회 발화한다")

hp:Set(90)
assert(runs == 1, "아직 아무 인스턴스에도 안 묶였다 — 변경은 보류된다")

q.Backend.bindLifetime(host, observer)   -- host는 이 백엔드가 소유한 인스턴스
assert(runs == 2, "묶는 순간 보류분이 한 번 재생된다")

hp:Set(80)
assert(runs == 3, "이후 변경은 그대로 발화")

q.dispose(host)                  -- quad가 관리하는 값을 버리는 정본 경로(밖에서 :Destroy()해도 결과는 같다)
hp:Set(70)
assert(runs == 3, "인스턴스가 죽으면 더 이상 발화하지 않는다")
```

[`q.Backend.bindLifetime`](../reference/core/10-lifetime-sentinels.md#qbackendbindlifetimeinst-value)은 값을 인스턴스 수명에 묶습니다. 테스트가 아닌 컴포넌트 코드에서는 이것을 직접 부르지 않습니다. `Observer`나 `Effect`를 props의 숫자 키 자리에 넣으면 quad가 그 인스턴스 수명에 묶어 줍니다.

---

## 4. 트리 조립을 물리 자식 수로 검사합니다

백엔드가 설치된 인스턴스라면 `Slot`의 재조정을 물리 자식 수로 직접 검사할 수 있습니다.

```luau skip
const data = q.Source({ { id = "a" }, { id = "b" } })
-- makeElement()는 이 백엔드가 만드는 원소, parent는 이 백엔드가 소유한 부모 인스턴스
const slot = q.Slot<<Instance>>():List(data, function(ctx: any): (any, any)
    if ctx.Item == q.KeyGone then
        return nil, ctx.UserData
    end
    return ctx.Prev or makeElement(), ctx.UserData
end, function(item)
    return item.id
end)

q.Dispatch.drive(parent, { slot })
assert(#parent:GetChildren() == 2, "두 원소가 붙었다")

data:Set({ { id = "b" } })
assert(#parent:GetChildren() == 1, "사라진 키의 원소는 파괴된다")
```

[`q.Dispatch.drive`](../reference/extend/02-dispatch-handler-contract.md#qdispatchdriveinst-flattened)는 props 테이블 하나를 원소에 통째로 적용합니다. `q.Elem`이 원소를 만들 때 이 함수를 부릅니다. 컴포넌트 코드에서 직접 부를 일은 없고, 안정된 테스트 API로 약속된 표면도 아닙니다.

Roblox 프로퍼티와 이벤트까지 태우려면 `quad-roblox`를 설치한 채, 반사(reflection) 조회와 `Instance.new`를 테스트용으로 갈아 끼워야 합니다. quad 저장소의 `quad-roblox/test/spec.*.luau`가 그 관용구를 보여 줍니다.

---

## 이해 점검

```quiz
# 생명주기에 묶이기 전의 Observer

프로바이더가 설치돼 있지만 아직 아무 인스턴스에도 묶이지 않은 `Observer`는 어떻게 동작하나요?

- [x] 등록 즉시 1회 발화하고, 묶이기 전의 변경은 보류됐다가 묶는 순간 한 번 재생됩니다
- [ ] 묶기 전에는 한 번도 발화하지 않다가, 묶는 순간부터 새 변경만 받습니다
- [ ] 묶인 인스턴스가 파괴된 뒤에도 변경을 계속 받습니다

인스턴스가 죽으면 그 뒤의 변경에는 더 이상 발화하지 않습니다. 실제 컴포넌트 코드에서는 `Observer`를 props의 숫자 키 자리에 넣으면 quad가 대신 묶어 줍니다. 프로바이더가 아예 없으면 1절 끝처럼 에러가 납니다.
```

```quiz
# `Blocker`가 막는 것

`raw:Apply(gate)`로 `gated`를 만들고 `gate:On()`한 뒤 `raw:Set(1)`, `raw:Set(2)`를 차례로 부르면 어떻게 되나요?

- [x] `gated:Get()`은 이미 `2`입니다. 막힌 것은 아래로 가는 전파뿐이고, `gate:Off()`에서 밀린 전파가 한 번 나갑니다
- [ ] `gated:Get()`은 `gate:Off()` 전까지 `0`에 머물고, 열면 `1`과 `2`가 차례로 전파됩니다
- [ ] `q.Blocker()`로 만들어 `:On()`하기만 하면 `raw`에서 파생된 모든 노드가 막힙니다

`Blocker`는 `state:Apply(blocker)`로 붙인 `State`만 막고, 값은 늘 최신입니다. 밀린 전파를 버리고 열려면 `gate:OffWithoutEmit()`을 씁니다.
```

---

## 관련

- [레퍼런스: 백엔드 프로바이더 규약](../reference/extend/01-backend-provider-contract.md) — 프로바이더가 채울 op, `UseProvider`의 한 슬롯
- [레퍼런스: 생명주기와 센티널](../reference/core/10-lifetime-sentinels.md) — `q.Backend.bindLifetime`, `q.dispose`
- [레퍼런스: 디스패치 핸들러 계약](../reference/extend/02-dispatch-handler-contract.md) — `q.Dispatch.drive`
- [01. quad 위에 라이브러리 얹기](./01-library-on-quad.md) — 킷 진입점의 `q:AssertProvider`
