---
title: "설치와 프로바이더"
description: "QuadRoblox 프로바이더 함수, UseProvider로 설치했을 때 생기는 것, RobloxExtension의 키, 타입 검사 설정"
---
`quad-base`는 엔진을 모릅니다. 인스턴스를 만들고 프로퍼티를 쓰고 이벤트에 붙는 일은 `quad-roblox` 백엔드가 합니다. 백엔드는 `UseProvider` 한 줄로 설치합니다.

| 하려는 것 | 항목 |
|---|---|
| 백엔드 설치 | [`QuadRoblox`](#quadroblox), [`Quad:UseProvider(QuadRoblox)`](#quaduseproviderquadroblox) |
| 설치하면 생기는 것과 타입 이름 | [`RobloxExtension`](#robloxextension) |
| 편집기와 CI의 타입 검사 | [타입 검사 설정](#타입-검사-설정) |

설치는 [시작하기 00장](/getting-started/00-installation/)과 [01장](/getting-started/01-setup/)에 있습니다.

:::note
이 폴더(`reference/roblox/`)의 모든 것은 `quad-roblox`를 설치한 뒤에만 있습니다. 설치하지 않은 모듈에서 `q.Elem`·`q.Modifier`·`q.Spread`·`q.Mapper`·`q.OnChange`·`q.OnEvent`·`q.Out`·`q.ForClasses`를 부르면 [`Quad0108`](/reference/errors/06-module-backend/#quad0108)이 납니다. `q.Tween`·`q.Animate`·`q.isTween`은 `nil`입니다.
:::

이 쪽의 예시는 아래 머리를 전제합니다.

```luau
-- 설치 경로는 프로젝트 구성에 따라 다르다(시작하기 00 참고)
const Quad = require("@game/ReplicatedStorage/roblox_packages/quad_base")
const QuadRoblox = require("@game/ReplicatedStorage/roblox_packages/quad_roblox").QuadRoblox
const q = Quad:UseProvider(QuadRoblox) -- q.Elem, q.Tween 같은 Roblox 표면이 생긴다
```

---

## `QuadRoblox`

`quad-roblox`의 프로바이더 함수입니다. `UseProvider`에 넘겨 백엔드를 설치합니다.

```luau
QuadRoblox: <T>(quad: T) -> RobloxExtension
```

`require("…/quad_roblox")`가 돌려주는 테이블의 `QuadRoblox` 필드입니다.

| 인자 | 설명 |
|---|---|
| `quad` | 백엔드를 설치할 `quad-base` 모듈. `UseProvider`가 넘겨줍니다. |

[`RobloxExtension`](#robloxextension)을 돌려줍니다. `UseProvider`가 이것을 모듈에 합칩니다.

**설치할 때 하는 일**

- 받은 모듈의 [`q.Version`](/reference/core/01-quad-module/#qversion)이 이 패키지가 요구하는 패턴에 맞는지 봅니다. 맞지 않으면 에러를 냅니다.
- 모듈에 Roblox 엔진의 동작을 채우고, 프로퍼티·자식·이벤트를 다루는 방법을 등록합니다. 채우는 자리의 전체 목록은 [백엔드 프로바이더 규약](/reference/extend/01-backend-provider-contract/)에 있습니다.

**받는 quad-base 버전**

| `quad-roblox` 빌드 | 받는 `quad-base` |
|---|---|
| 릴리즈 | 같은 메이저 안에서 하한 이상. 지금 패턴은 `"4.0^.0^"`(4.x에서 4.0.0 이상)입니다. 하한은 릴리즈마다 그 버전으로 올라갑니다. |
| 프리릴리즈(`4.1.0-rc.1` 등) | 같은 프리릴리즈 빌드 하나만 받습니다. |

`quad-base`가 프리릴리즈면 꼬리가 없는 패턴에 맞지 않습니다. 패턴 문법은 [백엔드 프로바이더 규약](/reference/extend/01-backend-provider-contract/#6-프로바이더-설치와-1슬롯-identity-락)에 있습니다.

**하면 안 되는 것**

- 직접 부르지 않습니다. 모듈이 아니라 프로바이더 함수입니다. `UseProvider`에 넘깁니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0228`](/reference/errors/07-roblox/#quad0228) | `quad-base` 버전이 패턴에 맞지 않을 때. `UseProvider`를 부른 줄을 가리킵니다. |

---

## `Quad:UseProvider(QuadRoblox)`

모듈에 `quad-roblox`를 설치합니다. `UseProvider` 자체는 [Quad 모듈](/reference/core/01-quad-module/#quseproviderproviderfn)에 있고, 여기서는 `QuadRoblox`를 넘겼을 때만 봅니다.

```luau
UseProvider: <Self, P>(self: Self, providerFn: (Self) -> P) -> Self & P
```

같은 모듈을 돌려줍니다. 타입이 `Self & P`라서 돌려받은 값에서는 `q.Elem`이 캐스트 없이 타입이 붙습니다. `Quad.Elem`으로도 같은 값에 닿지만 타입은 돌려받은 쪽에만 붙습니다.

**동작**

- 한 모듈에 프로바이더는 하나입니다.
- 같은 `QuadRoblox`로 다시 부르면 아무것도 하지 않습니다. 같은 패키지를 `require`하면 같은 함수가 옵니다.
- 다른 함수면 에러를 냅니다. 다른 백엔드든 같은 백엔드의 다른 사본이나 버전이든 같습니다.
- 모듈이 둘 필요하면 [`Quad.NewModule()`](/reference/core/01-quad-module/#qnewmodule)로 따로 만들어 각각 설치합니다.

**하면 안 되는 것**

- `AddPlugin`으로 `QuadRoblox`를 붙이거나 `quad-roblox` 안의 `RobloxFactory`를 직접 불러 설치하지 않습니다. 둘 다 지원하지 않습니다. `UseProvider`를 씁니다.
- [`Quad0213`](/reference/errors/06-module-backend/#quad0213)이 났는데 백엔드를 하나만 쓴다고 생각하면, `quad-roblox` 사본이 둘 `require`되고 있지 않은지 봅니다.

**에러**

| 코드 | 때 |
|---|---|
| [`Quad0213`](/reference/errors/06-module-backend/#quad0213) | 이미 다른 프로바이더가 설치된 모듈에 부를 때 |
| [`Quad0228`](/reference/errors/07-roblox/#quad0228) | `quad-base` 버전이 맞지 않을 때 |

**예시**

```luau continue
const other = Quad.NewModule():UseProvider(QuadRoblox)
const Label = other.Elem "TextLabel"

const label = Label { Text = "hi" }
print(label.Text) --> hi
```

---

## `RobloxExtension`

`QuadRoblox`가 돌려주고 `UseProvider`가 모듈에 합치는 테이블의 모양입니다.

```luau skip
export type RobloxExtension = {
	Elem: …, Modifier: …, Spread: …, Mapper: …,       -- 클래스를 먼저 받는 생성자(타입 함수가 계산)
	OnChange: …, OnEvent: …, Out: …,                 -- 숫자 키 자리에 놓는 것
	ForClasses: <M>() -> …,                          -- 같은 표면을 여러분의 클래스 맵으로
	Animate: AnimateFn,
	Tween: Types.TweenConstructor,
	isTween: (x: any) -> boolean,
}
```

| 키 | 무엇 | 항목 |
|---|---|---|
| `Elem` | 인스턴스 생성자. `q.Elem "Frame" {…}` | [Elem](/reference/roblox/02-elem/) |
| `Modifier` | 클래스별로 타입이 붙는 `Modifier` 생성자 | [Modifier와 Spread](/reference/roblox/03-modifier-spread/) |
| `Spread` | 원소 테이블 조각을 묶은 것 | [Modifier와 Spread](/reference/roblox/03-modifier-spread/#qspread-class-props) |
| `Mapper` | `Claim`에 쓰는 매퍼 | [Claim과 Mapper](/reference/roblox/04-claim-mapper/) |
| `OnChange` / `OnEvent` / `Out` | 프로퍼티 변경, 이벤트, 되쓰기 | [OnChange·OnEvent·Out](/reference/roblox/05-onchange/) |
| `ForClasses` | 위 일곱을 여러분의 클래스 맵으로 | [q.ForClasses](/reference/roblox/02-elem/#qforclassesmap) |
| `Animate` | `state:Apply`에 넘기는 트윈 | [Tween과 Animate](/reference/roblox/06-tween-animate/) |
| `Tween` | 값에 트윈을 거는 생성자 | [Tween과 Animate](/reference/roblox/06-tween-animate/) |
| `isTween` | 그 값이 `Tween`인지 보는 술어 | [Tween과 Animate](/reference/roblox/06-tween-animate/) |

**타입 이름**

`quad_roblox` 모듈은 타입도 내보냅니다. 정의는 별도 패키지 `quad_roblox_types`에 있고 `quad_roblox`가 그대로 다시 내보냅니다. 런타임 없이 타입만 필요한 라이브러리(킷 등)는 `quad_roblox_types`에 직접 의존합니다([설치](/getting-started/00-installation/)).

| 무리 | 이름 |
|---|---|
| 클래스를 인자로 받는 것 | `Props<C>` / `PropsHashPart<C>` / `PropsArrayItem<C>` / `MapperProps<C>` / `ElemCtor<C>` / `PropertyMap<C>`([02-elem](/reference/roblox/02-elem/#타입-이름--propsc--elemctorc--propertymapc)), `Modifier<C>` / `ModifierInto<C>` / `Spread<C>` / `SpreadInto<C>`([03-modifier-spread](/reference/roblox/03-modifier-spread/#modifierc--modifierintoc--spreadc--spreadintoc)) |
| 숫자 키 자리에 놓는 것 | `OnChangeDescriptor<K>` / `OnEventDescriptor<K>` |
| `Modifier` 필드의 값 | `ModifierField<T>` / `ModifierFieldOut<T>` |
| 트윈 | `Tween<T>` / `TweenData<T>` / `TweenOptions<T>` / `TweenOverride` / `TweenConstructor` / `AnimateInfo` / `AnimateFn` |
| 위 키들의 모양 | `RobloxExtension` |

```luau skip
local RobloxModule = require("@game/ReplicatedStorage/roblox_packages/quad_roblox")
local fade: RobloxModule.Tween<number> = q.Tween({ Value = 0, Time = 0.2 })
local function Button(props: { read Modifier: RobloxModule.ModifierInto<TextButton>? }): TextButton
```

---

## 타입 검사 설정

`quad-roblox`의 생성자, `Modifier`, `Spread`의 타입은 타입 함수가 클래스 타입에서 계산합니다. 그래서 Luau의 새 솔버가 필요합니다. 터미널에서는 이렇게 검사합니다.

```sh
luau-lsp analyze --flag:LuauSolverV2=true \
  --flag:LuauTarjanChildLimit=160000 \
  --flag:LuauSubtypingIterationLimit=100000 \
  --flag:LuauTypeInferIterationLimit=1000000 \
  --definitions=<globalTypes.d.luau 경로> \
  <검사할 경로>
```

| 플래그 | 없으면 |
|---|---|
| `LuauSolverV2=true` | 필수입니다. `read` 필드 자리가 `read keyword is illegal here`로, 타입 함수 선언이 `This syntax is not supported`로 실패합니다. |
| 한도 셋 | 권장입니다. 대부분의 코드는 기본 한도에서도 검사됩니다. 조상 클래스의 `Modifier` 타입을 적은 자리(`local m: Modifier<GuiObject> = …`, `Modifier<GuiButton>` 파라미터에 값 넘기기)는 `too complex`가 날 수 있습니다. |

**하면 안 되는 것**

- `--definitions`를 `luau-analyze`에 주지 않습니다. `luau-lsp`의 기능입니다.

아주 큰 모듈에서 걸리는 한도는 [Elem](/reference/roblox/02-elem/#qelem-class-props)의 "생성자는 파일 머리에서 꺼내 둡니다" 문단을 봅니다.

VS Code의 Luau Language Server 확장(`johnnymorganz.luau-lsp`)에서는 `.vscode/settings.json`의 `luau-lsp.fflags.enableNewSolver`와 `luau-lsp.fflags.override`로 같은 값을 넣습니다. Roblox 타입 정의는 확장이 받습니다. 설정 예시는 [시작하기 00장](/getting-started/00-installation/)의 3단계에 있습니다.

**더 알고 싶다면** — [시작하기 00장](/getting-started/00-installation/), 프로바이더가 채우는 자리 전부는 [백엔드 프로바이더 규약](/reference/extend/01-backend-provider-contract/), 까닭은 [Quadnomicon 10](/quadnomicon/10-multi-backend-abstract-machine/)
