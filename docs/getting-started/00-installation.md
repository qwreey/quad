---
title: "00. 설치"
description: "pesde와 Rojo로 Quad를 프로젝트에 깔고, 새 솔버 플래그와 권장 한도 플래그를 편집기와 CI에 넣습니다"
---
# [시작하기] 00. 설치

> **대상 독자**: Quad를 Roblox 프로젝트에 설치하려는 개발자  
> **목표**: 패키지를 내려받아 게임에 올리고, 타입 검사 플래그를 켜기

---

## 1. 설치 방법

| 설치 방법 | 추천 대상 | 필요한 도구 | 상태 |
|---|---|---|---|
| **1. pesde + Rojo** | Luau 패키지 매니저를 쓰는 프로젝트 | `pesde`, `rojo` | **제공 중** (4.0.0) |
| **2. Wally + Rojo** | 이미 Wally를 쓰고 있는 프로젝트 | `wally`, `rojo` | 미제공 |
| **3. Standalone `.rbxm`** | CLI 도구 없이 Studio만 쓰는 경우 | 없음 | 미제공 |

---

## 2. pesde + Rojo

[pesde](https://docs.pesde.dev/)는 패키지를 프로젝트 폴더에 내려받습니다. 내려받은 폴더는 Rojo로 게임에 동기화합니다.

### 1단계: 패키지 셋 추가

`pesde.toml`에 아래 셋을 적습니다. `pesde.toml`이 없으면 `pesde init`으로 만들고, 대상 환경은 `roblox`를 고릅니다.

```toml
[dependencies]
quad_base = { name = "qwreey/quad_base", version = "^4.0.0" }
quad_roblox = { name = "qwreey/quad_roblox", version = "^4.0.0" }
quad_types = { name = "qwreey/quad_types", version = "^4.0.0" }
```

이 의존성 셋은 각각 다음 역할을 합니다.

- **`quad_roblox`** — Roblox 백엔드입니다. `q.Elem`, `q.Modifier`가 여기서 옵니다.
- **`quad_base`** — 코어입니다. 01장의 설정 모듈이 require합니다. `quad_roblox`를 따라 들어오지 않으므로 직접 적습니다.
- **`quad_types`** — 타입만 든 패키지입니다. 이것도 [01장](./01-setup.md)의 설정 모듈이 require합니다.

나머지 패키지는 이 셋을 따라 들어옵니다.

의존성을 적는 법은 [pesde 문서](https://docs.pesde.dev/guides/dependencies/)에 있습니다. 셋의 버전은 맞춥니다. `quad_base`가 `quad_roblox`보다 낮으면 게임을 실행할 때 [`Quad0228`](../reference/errors/07-roblox.md#quad0228) 에러가 납니다.

그다음 패키지를 내려받습니다.

```bash
pesde install
```

패키지는 모두 `roblox_packages/` 폴더에 들어옵니다.

### 2단계: Rojo 프로젝트 맵 연결

패키지 폴더와 소스를 게임에 올립니다. 이 문서의 예제는 아래 배치를 씁니다.

```
src/client/UI/Quad.luau       → ReplicatedStorage/Client/UI/Quad   (설정 모듈, 01장)
src/client/UI/Counter.luau    → ReplicatedStorage/Client/UI/Counter (컴포넌트, 12장)
src/client/Main.client.luau   → StarterPlayerScripts/Main          (진입점, 01장)
roblox_packages/              → ReplicatedStorage/roblox_packages
```

`default.project.json`으로는 이렇게 적습니다.

```json
{
  "name": "MyQuadApp",
  "tree": {
    "$className": "DataModel",
    "ReplicatedStorage": {
      "$className": "ReplicatedStorage",
      "roblox_packages": { "$path": "roblox_packages" },
      "Client": {
        "$className": "Folder",
        "UI": { "$path": "src/client/UI" }
      }
    },
    "StarterPlayer": {
      "$className": "StarterPlayer",
      "StarterPlayerScripts": {
        "$className": "StarterPlayerScripts",
        "Main": { "$path": "src/client/Main.client.luau" }
      }
    }
  }
}
```

- **`roblox_packages/`는 폴더째 올립니다.** 안의 파일만 골라 올리면 require가 풀리지 않습니다.
- **위치와 이름은 바꿔도 됩니다.** 바꾸면 01장부터 나오는 `require("@game/ReplicatedStorage/roblox_packages/…")` 경로도 같이 바꿉니다.

### 3단계: 타입 검사 플래그

Quad의 타입은 Luau의 새 솔버로만 검사됩니다. 아래 플래그 넷을 편집기와 CI에 같은 값으로 넣습니다.

| 플래그 | 값 | 없으면 |
|---|---|---|
| `LuauSolverV2` | `true` | **필수.** quad 소스의 타입 검사가 실패합니다 — `TypeError: read keyword is illegal here` |
| `LuauTarjanChildLimit` | `160000` | 권장. 아래 한 가지 자리가 `Code is too complex to typecheck!`로 무너집니다 |
| `LuauSubtypingIterationLimit` | `100000` | 권장(위와 같이 넣습니다) |
| `LuauTypeInferIterationLimit` | `1000000` | 권장(위와 같이 넣습니다) |

한도 플래그 셋이 없어도 대부분의 코드는 검사됩니다. 없을 때 무너지는 것으로 확인된 자리는 조상 클래스 Modifier의 타입을 적은 자리 하나입니다.

- 지역 변수: `local m: Modifier<GuiObject> = q.Modifier "GuiObject" ()`
- 받는 자리: 파라미터 `m: Modifier<GuiButton>`

한도에 걸린 자리는 편집기에서 에러 없이 무너지는 경우가 많습니다. props 안에서 자동완성이 안 나오거나, 마우스를 올린 타입이 `*error-type*`으로 보입니다.

Studio의 스크립트 분석은 플래그를 바꿀 수 없습니다. Studio에서도 이 자리가 검사되게 하려면 지역 변수는 주석을 빼고, 받는 자리는 `ModifierInto<C>`([13장](./13-component-types.md))로 받습니다.

#### VS Code — Luau Language Server 확장

**Luau Language Server** 확장(`johnnymorganz.luau-lsp`) 1.70.1 이상을 씁니다. 프로젝트 루트의 `.vscode/settings.json`에 아래를 넣습니다.

```json
{
  "luau-lsp.platform.type": "roblox",
  "luau-lsp.fflags.enableNewSolver": true,
  "luau-lsp.fflags.override": {
    "LuauTarjanChildLimit": "160000",
    "LuauSubtypingIterationLimit": "100000",
    "LuauTypeInferIterationLimit": "1000000"
  }
}
```

- **`enableNewSolver`가 `LuauSolverV2`를 켭니다.** 나머지 셋은 `override`에 넣습니다.
- **`override`의 값은 문자열입니다.** `"160000"`처럼 따옴표로 감쌉니다.
- **워크스페이스 설정에 둡니다.** 저장소에 커밋하면 팀원 모두 같은 값으로 검사합니다.
- **Roblox 타입 정의와 sourcemap은 확장이 준비합니다.** sourcemap은 Rojo가 `PATH`에 있어야 만들어지고, 없으면 `@game/…` require가 풀리지 않습니다.
- 설정을 바꾼 뒤에는 창을 다시 로드합니다(명령 팔레트 → `Developer: Reload Window`).

적용됐는지는 01장의 설정 모듈을 만든 뒤 아래 한 줄로 확인합니다. Name 자리가 타입 에러로 잡히면 새 솔버가 켜진 것입니다.

```luau skip
q.Elem "Frame" { Name = 5 }
```

#### CI와 터미널 — `luau-lsp analyze`

같은 확장의 CLI인 `luau-lsp`로 검사합니다. 편집기와 달리 아래 둘을 직접 준비합니다.

- **Roblox 타입 정의 파일.** [luau-lsp 저장소의 globalTypes.d.luau](https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau)를 내려받습니다.
- **sourcemap.** `rojo sourcemap`으로 만듭니다. 없으면 `@game/…` require가 풀리지 않습니다.

```bash
rojo sourcemap default.project.json -o sourcemap.json

luau-lsp analyze \
  --flag:LuauSolverV2=true \
  --flag:LuauTarjanChildLimit=160000 \
  --flag:LuauSubtypingIterationLimit=100000 \
  --flag:LuauTypeInferIterationLimit=1000000 \
  --definitions=globalTypes.d.luau \
  --sourcemap=sourcemap.json \
  <검사할 파일들>
```

---

## 이해 점검

```quiz
# 타입 검사 한도에 걸릴 때

`local m: Modifier<GuiObject> = q.Modifier "GuiObject" ()` 한 줄에서 CLI 검사가 `Code is too complex to typecheck!`로 죽고, 나머지 코드는 멀쩡합니다. 무엇을 바꾸면 되나요?

- [ ] `LuauSolverV2=true`를 넣습니다
- [x] 한도 플래그 셋을 넣거나, 그 자리의 주석을 빼고 추론에 맡깁니다
- [ ] 조상 클래스로는 Modifier를 만들 수 없으니 `q.Modifier "Frame"`으로 바꿉니다

조상 클래스 Modifier를 주석에 적는 자리는 기본 한도를 넘는 것으로 확인된 자리라서, 한도 플래그를 넣거나 주석을 빼면 검사됩니다. 새 솔버가 꺼졌을 때 나는 에러는 `read keyword is illegal here`이고, 조상 클래스의 Modifier도 만들 수 있습니다.
```

---

## 더 알고 싶다면

- [레퍼런스: 설치와 프로바이더](../reference/roblox/01-install.md) — `quad-roblox`가 설치하는 것 전부
- [08. quad v1에서 v2로 옮기기](../how-to/08-migrating-from-v1.md) — v1 프로젝트의 툴체인을 바꿀 때
