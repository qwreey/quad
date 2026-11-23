---
title: "01. 프레임워크 설정하기"
description: "설정 모듈 하나에 q를 만들어 두고, 진입점에서 ScreenGui를 띄워 첫 글씨를 확인합니다"
---
# [시작하기] 01. 프레임워크 설정하기

> **대상 독자**: [00. 설치](./00-installation.md)를 끝낸 개발자
> **목표**: 프로젝트에 quad 설정 모듈 하나와 화면 진입점 하나를 만들고, 화면에 글씨가 뜨는 것까지 확인하기

Quad를 쓰는 프로젝트는 보통 모듈 두 개로 시작합니다. 하나는 quad를 조립해 `q`를 돌려주는 **설정 모듈**이고, 다른 하나는 그 `q`로 화면을 띄우는 **진입점**입니다. 이 장에서 둘을 만들고, 다음 장부터는 그 위에 코드를 더해 갑니다.

---

## 1. 설정 모듈 — `ReplicatedStorage/Client/UI/Quad`

`src/client/UI/Quad.luau`를 만들고 아래를 넣습니다.

```luau
--!strict
-- 새 파일: ReplicatedStorage/Client/UI/Quad — 이 프로젝트의 quad 설정 모듈
const Quad = require("@game/ReplicatedStorage/roblox_packages/quad_base")
const QuadRoblox = require("@game/ReplicatedStorage/roblox_packages/quad_roblox").QuadRoblox
const QuadTypes = require("@game/ReplicatedStorage/roblox_packages/quad_types")

-- 자주 쓰는 타입을 여기서 다시 내보낸다 — 쓰는 쪽은 `q.State<number>`처럼 적으면 된다
export type State<T> = QuadTypes.State<T>
export type Source<T> = QuadTypes.Source<T>
export type Slot<T> = QuadTypes.Slot<T>
export type StateData<T> = QuadTypes.StateData<T>
export type Provider<T> = QuadTypes.Provider<T> -- Context의 열쇠 타입(15장) — UseProvider의 백엔드와는 이름만 같다
export type Context = QuadTypes.Context
export type Ref<T> = QuadTypes.Ref<T>
export type Observer = QuadTypes.Observer
export type Effect = QuadTypes.Effect

-- 백엔드 설치. 공통 플러그인이 있으면 같은 줄에 이어 붙인다:
--   Quad:UseProvider(QuadRoblox):AddPlugin(MyThemePlugin)
return Quad:UseProvider(QuadRoblox)
```

코드에 쓰인 `const`는 다시 대입할 수 없는 변수 선언입니다. `local`과 같은 자리에 쓰고, 나중에 다른 값을 넣을 수 없다는 점만 다릅니다. 이 문서는 재대입이 없는 자리에 `const`를 씁니다. `local`로 바꿔 읽어도 동작은 같습니다.

```luau
const Frame = q.Elem "Frame"   -- 이 이름은 이제 바뀌지 않는다
local n = 0     -- 이쪽은 바뀔 수 있다
```

맨 위의 `require` 세 줄은 패키지 셋을 가져옵니다. `quad_base`는 엔진을 모르는 코어이고, `quad_roblox`는 Roblox 백엔드이며, `quad_types`에는 타입만 들어 있습니다. 코어만으로는 Roblox `Instance`를 하나도 만들 수 없습니다. `q.Elem`, `q.Modifier`, `q.Spread`, `q.OnChange`, `Tween`, `Animate`처럼 Roblox에 닿는 기능은 모두 백엔드에서 옵니다.

마지막 줄 `Quad:UseProvider(QuadRoblox)`가 코어에 Roblox 백엔드를 설치합니다. `UseProvider`라는 이름의 Provider가 바로 이 백엔드입니다. 이 줄을 프로젝트에 **한 자리에만** 두는 것이 설정 모듈을 따로 만드는 이유입니다. 화면마다 같은 줄을 되풀이하지 않아도 되고, 백엔드와 플러그인 구성이 한 곳에만 적힙니다.

이 줄을 부르기 전의 `Quad`에는 백엔드가 없습니다. 그때 `Quad.Elem`이나 `Quad.OnChange`를 부르면 설치된 백엔드가 없다는 에러가 나고, `Quad.Tween`과 `Quad.Animate`는 `nil`입니다. 거꾸로 말하면 코어가 엔진을 모르기 때문에 같은 코어 위에 다른 백엔드를 붙일 수 있습니다. 헤드리스 테스트에서 mock 백엔드로 갈아 끼우는 자리도 이 한 줄입니다.

가운데의 `export type` 줄들은 자주 쓰는 타입 아홉을 다시 내보냅니다. 그래서 이 모듈을 require한 쪽은 `q.State<number>`처럼 `q.`을 붙여 타입을 씁니다. `UseProvider`가 돌려주는 값의 타입에도 백엔드 표면이 합쳐져 있어서, `q.Elem`과 `q.Tween`이 자동완성에 그대로 뜹니다. 타입들은 뒤 장에서 하나씩 나오니 지금은 이름만 보고 넘어가도 됩니다.

`Provider<T>`는 React의 `Context.Provider` 같은 컴포넌트가 아닙니다. Context에 값을 넣고 꺼낼 때 쓰는 열쇠의 타입이고, `UseProvider`와는 이름만 같습니다.

설정 모듈만 `--!strict`이고, 이 문서의 나머지 화면 코드는 Roblox 기본 모드인 `--!nonstrict`를 가정합니다. nonstrict에서는 타입 오류가 거의 보고되지 않으니, 타입 검사의 도움을 받고 싶은 파일은 `--!strict`으로 올리세요. 설정 모듈은 프로젝트 전체가 쓰는 타입이 나오는 자리라 처음부터 엄격하게 둡니다.

화면 코드를 strict로 올릴 때 붙일 타입 주석은 [01. 컴포넌트 경계 규약과 스타일 합성](../how-to/01-component-conventions.md)에 있습니다. props 타입은 4절에, 콜백 파라미터와 파생 결과의 타입은 6절에 나옵니다. 실제로 뜨는 진단 문구와 그 처방은 [08. quad v1에서 v2로 옮기기](../how-to/08-migrating-from-v1.md)의 7절 strict 체크리스트가 한 표로 모아 둡니다. 이관 문서에 있지만 항목 대부분은 v1과 상관없는 일반 진단이고, 이 튜토리얼 코드를 strict로 올리면 어디까지 통과하는지도 그 절 끝에 적혀 있습니다.

<details>
<summary><strong>문자열 <code>require</code>는 뭔가요?</strong></summary>

문자열 `require`는 Luau가 모듈을 경로 문자열로 가리키는 방식입니다. `./Counter`는 같은 폴더의 형제, `../`는 위 폴더, `@self/`는 자기 패키지 루트이고, `@game/`은 DataModel 루트에서 시작하는 경로입니다. 위 코드의 `@game/ReplicatedStorage/roblox_packages/quad_base`가 `@game/` 경로입니다.

`require(ReplicatedStorage.roblox_packages.quad_base)` 같은 인스턴스 경로도 동작합니다. 이 문서가 문자열 경로를 권하는 이유는 타입입니다. 인스턴스 경로는 복제가 덜 된 자식을 만나면 결국 `WaitForChild`를 거치게 되는데, `require(ReplicatedStorage:WaitForChild("roblox_packages"):WaitForChild("quad_base"))`의 반환은 `any`라서 자동완성도 타입 검사도 사라집니다. 문자열 경로는 타입이 그대로 살아 있습니다.

`.luaurc`의 `aliases`로 만든 별칭은 편집기와 툴링에서만 풀리고 엔진 런타임에서는 동작하지 않습니다. 그래서 이 문서는 `./`, `../`, `@self/`, `@game/`만 씁니다.

</details>

<details>
<summary><strong>다른 모듈에서 <code>UseProvider</code>를 또 부르면 어떻게 되나요?</strong></summary>

`require(quad-base)`가 돌려주는 값은 이미 만들어진 quad 인스턴스 하나입니다. Roblox의 `require` 캐시 덕분에 어느 ModuleScript에서 가져와도 같은 하나이고, 이것을 싱글턴이라고 부릅니다. 여러 모듈이 각자 `Quad:UseProvider(QuadRoblox)`를 불러도 같은 백엔드라면 두 번째부터는 아무 일도 하지 않습니다. 다른 백엔드를 넘길 때만 에러가 납니다. 그래서 같은 게임의 다른 라이브러리가 quad를 써도 그쪽의 `State`와 여기서 만든 `State`를 섞어 쓸 수 있습니다. 이것은 두 쪽이 같은 설치본의 패키지로 풀릴 때 이야기입니다. `quad_roblox` 사본이 다를 때는 [레퍼런스: `q:UseProvider`](../reference/core/01-quad-module.md#quseproviderproviderfn)를, `quad_base` 사본이 다를 때는 [사본 경계](../reference/core/11-predicates.md#사본-경계)를 보세요.

싱글턴과 따로 떨어진 인스턴스가 필요하면 이 모듈의 마지막 줄만 `Quad.NewModule():UseProvider(...)`로 바꿉니다. 다른 quad 소비자와 백엔드나 플러그인 구성을 나누고 싶지 않을 때, 또는 헤드리스 테스트에서 mock 백엔드를 붙일 때 씁니다. 새 인스턴스에는 백엔드가 들어 있지 않으니 설치는 이 줄에서 해야 하고, 나머지 코드는 그대로입니다. 세부는 [레퍼런스: Quad 모듈](../reference/core/01-quad-module.md)에 있습니다.

</details>

---

## 2. 진입점 — `StarterPlayerScripts/Main`

`src/client/Main.client.luau`를 만듭니다. 설정 모듈을 가져와 `ScreenGui`를 하나 띄우고, 잘 붙었는지 확인할 라벨을 하나 넣습니다.

```luau
-- 새 파일: StarterPlayerScripts/Main — 이 클라이언트의 화면 진입점
const Players = game:GetService("Players")

if not game:IsLoaded() then game.Loaded:Wait() end

const q = require("@game/ReplicatedStorage/Client/UI/Quad")

const playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

const screen = q.Elem "ScreenGui" { ResetOnSpawn = false } -- 리스폰 때 엔진이 이 화면을 지우지 않게

const hello = q.Elem "TextLabel" {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(240, 40),
    BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 18,
    Text = "Quad is running",
}
hello.Parent = screen

-- 마운트는 밖에서: `Parent`는 프로퍼티 자리에 못 넘긴다
screen.Parent = playerGui
```

**실행하면** 화면 한가운데에 흰 글씨로 `Quad is running`이 뜹니다. 여기까지 왔다면 설치와 배선이 끝난 것입니다.

<details>
<summary><strong><code>game.Loaded:Wait()</code> 줄은 왜 있나요?</strong></summary>

문자열 `require`는 대상이 아직 없으면 기다리지 않고 그 자리에서 실패합니다. 없는 대상을 가리키면 `error requiring "@game/ReplicatedStorage/LateModule": could not resolve child component "LateModule"` 같은 에러로 끝납니다.

Play Solo에서는 이 줄이 없어도 성공합니다. 서버와 클라이언트를 한 프로세스에서 돌리기 때문에 스크립트 첫 줄에서 이미 복제가 끝나 있고, `game:IsLoaded()`도 `true`입니다. 실접속 클라이언트는 코드를 네트워크로 받아 오므로 그 순서를 보장할 수 없습니다. 한 줄이면 그 불확실성이 없어지니 넣어 두기를 권합니다.

</details>

다음 장부터는 이 파일 안에서 계속 짭니다. [02장](./02-first-screen.md)에서는 `hello` 라벨을 지우고 그 자리를 카드로 바꿉니다.

---

## 이해 점검

```quiz
# 설정 모듈을 따로 두는 이유

이 장은 왜 `UseProvider` 줄을 진입점이 아니라 설정 모듈 `Quad` 안에 두나요?

- [ ] `quad_base`는 이름이 `Quad`인 모듈 안에서만 require할 수 있기 때문입니다
- [x] 백엔드 설치를 한 곳에 모아 두고, 화면 코드는 그 모듈만 require하게 하려는 것입니다
- [ ] `UseProvider`는 클라이언트 진입점에서 부르면 에러가 나기 때문입니다

설정 모듈이 백엔드를 설치한 `q`를 돌려주므로, 화면 코드는 그 모듈 하나만 require하면 됩니다. 구성이 바뀌어도 고칠 곳이 이 모듈 하나입니다.
```

```quiz
# `UseProvider` 줄이 하는 일

설정 모듈에서 `Quad:UseProvider(QuadRoblox)`를 빼고 `Quad`를 그대로 돌려주면, 진입점의 `q.Elem "ScreenGui"`는 어떻게 되나요?

- [ ] `quad_base`에 기본 Roblox 백엔드가 들어 있어서 그대로 `ScreenGui`가 만들어집니다
- [x] 설치된 백엔드가 없다는 에러가 납니다
- [ ] `q.Elem`이 아무것도 만들지 않는 빈 함수라서, 에러 없이 화면만 비어 있습니다

`quad_base`는 엔진을 모르는 코어라 `Instance`를 만들 줄 모릅니다. `q.Elem`은 Roblox 백엔드가 설치될 때 채워지는 자리라서, 설치 전에는 에러만 냅니다.
```

---

## 더 알고 싶다면

- [레퍼런스: Quad 모듈](../reference/core/01-quad-module.md) — `NewModule`, `UseProvider`, `AddPlugin`, `RunInit`
- [06. Roblox Studio 없이 헤드리스로 테스트하기](../how-to/06-headless-testing.md) — 설정 모듈의 그 한 줄을 mock 백엔드로 바꾸는 자리
