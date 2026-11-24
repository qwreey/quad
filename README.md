<p align="center"><img src="./docs/site/src/assets/quad-logo.svg" alt="quad" width="360"></p>

# quad

**quad** is a DOMless UI renderer for Roblox: reactive state (`Store` / `State` / `Source`) bound straight to Instances, no virtual DOM, a pluggable dispatch engine, and an engine-agnostic core you can test without Roblox. Documentation is in Korean under [`docs/`](./docs/README.md); an English translation is planned after the Korean text has been reviewed by real users.

---

Roblox 엔진용 **DOMless UI 렌더러**입니다. 가상 DOM 없이 반응형 상태(`Store` / `State` / `Source`)를 Instance 프로퍼티에 직접 묶고, 특수 키 처리는 라이브러리 밖에서 확장할 수 있는 디스패치 엔진이 맡으며, 코어(`quad_base`)는 엔진 없이도 돕니다.

- **왜 이렇게 만들었나, 무엇을 포기했나**: [왜 Quad인가](./docs/overview/01-why-quad.md)
- **quad v1(2.x)을 쓰고 계시다면**: [quad v1에서 오는 분께](./docs/overview/02-from-v1.md) — v1은 `master` 브랜치에 그대로 있습니다.
- **처음 써보기**: [설치](./docs/getting-started/00-installation.md) → [프레임워크 설정](./docs/getting-started/01-setup.md) → [첫 화면](./docs/getting-started/02-first-screen.md) → [값이 흐르게 하기](./docs/getting-started/03-flowing-values.md) → … → [정리](./docs/getting-started/22-wrap-up.md)
- **전체 목차**: [docs/README.md](./docs/README.md) (Overview · Getting Started · How-To · API Reference · The Quadnomicon)

## 설치

패키지 매니저는 [pesde](https://pesde.dev)입니다. 직접 적을 패키지는 셋입니다 — `qwreey/quad_base`(코어), `qwreey/quad_roblox`(Roblox 백엔드), 그리고 `qwreey/quad_types`(타입 — 설정 모듈이 타입을 다시 내보내려면 직접 의존성이어야 링커가 생깁니다, [설치 문서](./docs/getting-started/00-installation.md)). 나머지 셋(`quad_roblox_types`·`quad_error`·`type_version_check`)은 의존성으로 따라 들어옵니다.

```toml
[dependencies]
quad_base = { name = "qwreey/quad_base", version = "^4.0.0" }
quad_roblox = { name = "qwreey/quad_roblox", version = "^4.0.0" }
quad_types = { name = "qwreey/quad_types", version = "^4.0.0" }
```

> **[2026-11-04 기준]** pesde 레지스트리에 `4.0.0`이 게시돼 있습니다(문서: <https://quad.qwreey.moe/>). 2.x는 v1(`master` 브랜치)의 번호입니다. Rojo 매핑(`roblox_packages` 하나)과 타입 검사 플래그(새 솔버 필수·한도 셋 권장)는 [설치 문서](./docs/getting-started/00-installation.md)를 보세요.

## 첫 줄

```luau
-- ScreenGui가 위치할 LocalScript (예: StarterPlayerScripts)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- 설치 경로는 프로젝트 구성에 따라 다르다(00-installation 2절의 Rojo 매핑에 맞출 것)
local Quad = require(ReplicatedStorage.roblox_packages.quad_base)
local QuadRoblox = require(ReplicatedStorage.roblox_packages.quad_roblox).QuadRoblox
local q = Quad:UseProvider(QuadRoblox) -- quad-roblox 백엔드 설치: q.Elem 등과 Tween/Animate가 생긴다
```

`Quad:UseProvider(QuadRoblox)` 전에는 `q.Elem`·`q.Modifier`·`q.OnChange` 같은 백엔드 표면과 `Tween`/`Animate`가 없습니다. 이어지는 카운터 컴포넌트는 [02. 첫 화면](./docs/getting-started/02-first-screen.md)부터 이어지는 장들에서 한 걸음씩 만듭니다.

## 변경 이력과 버전

[`CHANGELOG.md`](./CHANGELOG.md). SemVer를 따릅니다 — 3.x가 이 재작성(v2)의 안정화 구간이었고, 4.0.0부터 호환이 깨지는 변경은 메이저 버전에만 실립니다.

이 저장소 자체를 고치고 테스트를 돌리는 법은 [`CONTRIBUTING.md`](./CONTRIBUTING.md)를 보세요.

## 라이선스

[MIT](./LICENSE)
