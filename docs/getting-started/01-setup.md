---
title: "01. 프레임워크 설정하기"
description: "설정 모듈 하나에 q를 만들어 두고, 진입점에서 ScreenGui를 띄워 첫 글씨를 확인합니다"
---
# [시작하기] 01. 프레임워크 설정하기

> **대상 독자**: [00. 설치](./00-installation.md)를 끝낸 개발자  
> **목표**: 프로젝트에 quad 설정 모듈 하나와 화면 진입점 하나를 만들고, 화면에 글씨가 뜨는 것까지 확인하기

파일 두 개를 만듭니다.

- **설정 모듈**(`Quad.luau`)은 quad를 Roblox에 연결해 두는 ModuleScript입니다. 화면을 만드는 코드는 모두 이 모듈을 require해서 씁니다.
- **진입점**(`Main.client.luau`)은 플레이어가 접속하면 실행되는 LocalScript입니다. 여기서 화면을 만들어 띄웁니다.

---

## 1. 파일 만들기

| 탭 | 만들 파일 | 게임에서의 자리 |
|---|---|---|
| 설정 모듈 | `src/client/UI/Quad.luau` | ReplicatedStorage/Client/UI/Quad |
| 진입점 | `src/client/Main.client.luau` | StarterPlayerScripts/Main |

<!-- tabs: 설정 모듈, 진입점 -->
```luau
--!strict
-- 새 파일: ReplicatedStorage/Client/UI/Quad — 이 프로젝트의 quad 설정 모듈
const Quad = require("@game/ReplicatedStorage/roblox_packages/quad_base")
const QuadRoblox = require("@game/ReplicatedStorage/roblox_packages/quad_roblox").QuadRoblox
const QuadTypes = require("@game/ReplicatedStorage/roblox_packages/quad_types")

-- 자주 쓰는 타입을 다시 내보낸다 — 쓰는 쪽은 `q.State<number>`처럼 적는다
export type State<T> = QuadTypes.State<T>
export type Source<T> = QuadTypes.Source<T>
export type Slot<T> = QuadTypes.Slot<T>
export type StateData<T> = QuadTypes.StateData<T>
export type Provider<T> = QuadTypes.Provider<T> -- Context에 값을 담고 꺼낼 때 쓰는 타입(16장)
export type Context = QuadTypes.Context
export type Ref<T> = QuadTypes.Ref<T>
export type Observer = QuadTypes.Observer
export type Effect = QuadTypes.Effect

-- quad가 Roblox 인스턴스를 만들 수 있게 준비한다
return Quad:UseProvider(QuadRoblox)
```

```luau
-- 새 파일: StarterPlayerScripts/Main — 이 클라이언트의 화면 진입점
const Players = game:GetService("Players")

-- 실제 접속에서는 모듈이 아직 복제 중일 수 있으니 다 받을 때까지 기다린다
if not game:IsLoaded() then game.Loaded:Wait() end

const q = require("@game/ReplicatedStorage/Client/UI/Quad")

-- 만들 클래스마다 생성자를 파일 머리에 한 번 꺼내 둔다
const ScreenGui = q.Elem "ScreenGui"
const TextLabel = q.Elem "TextLabel"

const playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

const screen = ScreenGui { ResetOnSpawn = false } -- 리스폰 때 엔진이 이 화면을 지우지 않게

const hello = TextLabel {
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(240, 40),
    BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(255, 255, 255),
    TextSize = 18,
    Text = "Quad is running",
}
hello.Parent = screen

screen.Parent = playerGui
```

<!-- /tabs -->

**실행하면** 화면 한가운데에 흰 글씨로 `Quad is running`이 뜹니다. 여기까지 되면 설정은 끝났습니다.

---

## 2. 코드 살펴보기

### 설정 모듈

- 마지막 줄이 quad를 Roblox에 연결하고 `q`를 돌려줍니다.
- 화면 코드는 모두 이 모듈을 require해 `q`를 받습니다. 그래서 연결은 프로젝트에서 여기 한 번만 합니다.
- 가운데 타입들은 화면 코드에서 `q.State<number>`처럼 적으려고 다시 내보냅니다. 뒤 장에서 하나씩 나옵니다.

### 진입점

- 설정 모듈을 require해 `q`를 받습니다.
- `q.Elem "TextLabel"`은 그 클래스의 인스턴스를 만드는 생성자를 돌려줍니다. 쓸 클래스마다 파일 머리에 한 번 꺼내 둡니다.
- ScreenGui 하나를 만들어 PlayerGui에 붙이고, 그 아래에 라벨을 놓습니다.

다음 장부터는 이 진입점 파일에 코드를 더해 갑니다. [02장](./02-first-screen.md)에서는 hello 라벨을 카드로 바꿉니다.

---

## 더 알고 싶다면

- 화면 코드에 타입 검사 받기 — [01. 여러 화면에서 쓸 버튼 만들기](../how-to/01-component-conventions.md). 이 튜토리얼의 화면 코드는 Roblox 기본 모드(`--!nonstrict`)로 씁니다.
- `UseProvider`, `NewModule`, `AddPlugin`과 패키지 구성 — [레퍼런스: Quad 모듈](../reference/core/01-quad-module.md)
- 상태 로직을 Studio 없이 검사하기 — [확장 03. Studio 없이 테스트하기](../extend/03-testing-with-a-provider.md)
- 긴 require 경로를 짧은 이름으로 줄이기 — [Roblox: Require-by-String Aliases](https://devforum.roblox.com/t/require-by-string-aliases-now-available/5022154)
