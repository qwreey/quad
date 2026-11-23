---
format: 1
title: S5 — 1.69.0 우회 걷기의 Studio 확인 프로브
description: priming 별칭(_Prime) 제거는 CLI(luau-lsp 1.70.1·luau-analyze 0.734)에서 안전 — Studio Script Analysis로 P1·P2를 돌려 확인한 뒤 브랜치 worktree-agent-a27c62ffcd41c5a9e(16b77538)를 병합
keywords: [type-version-check, priming, _Prime, CheckedQuad, Studio Script Analysis, 1.69.0]
---

# S5 — Studio 확인 프로브 (2026-11-23)

> Snapshot 2026-11-23. May differ from now; check current files and git log before relying on it.

브랜치 `worktree-agent-a27c62ffcd41c5a9e`(커밋 `16b77538`)가 `type-version-check`의 priming 별칭 `_Prime`과 그것을 보던 `scripts/type-surface-check.py`의 priming 게이트를 걷는다. CLI 측정(opus 에이전트): luau-lsp 1.70.1·luau-analyze 0.734에서 `_Prime` 없이도 틀린 패턴 진단이 뜬다. 1.69.0에서는 사라진다(원인 플래그 `LuauDoNotExportBrokenTypeFunction`이 1.69.0에만 있음, Studio 동기값은 `False`). `tag` 검사(그대로)와 Surface Deny 목록(걷을 항목 없음)은 코드를 바꾸지 않는다. 사용자 기준(desk Q3): Studio에서 작동하는가 — 그래서 병합은 아래 둘을 Studio에서 본 뒤.

## P1 — priming 없는 `CheckVersion` 직접 사용

ModuleScript `ReplicatedStorage.TVCProbe`에 브랜치의 `type-version-check/src/init.luau`(`_Prime` 없음)를 넣고 Script:

```lua
--!strict
local T = require(game.ReplicatedStorage.TVCProbe)
local ok1: T.CheckVersion<"3.1.4", "3.*.*"> = true
local bad1: T.CheckVersion<"3.0.0", "2.*.*"> = true
local bad2: T.CheckVersion<string, "3.*.*"> = true
local ctrl: number = "not a number"
```

기대: 3행 진단 없음, 4행 `type-version-check: version "3.0.0" does not match pattern "2.*.*"`, 5행 `expected a string literal type for the actual version`, 6행 타입 에러(음성 대조). 4·5행이 조용하고 6행만 뜨면 Studio엔 priming이 필요하다 — `_Prime`과 게이트를 되살린다.

## P2 — quad-types를 거친 `CheckedQuad`

브랜치를 quad-test에 싱크하고 그 `quad_types`를 require:

```lua
--!strict
local QuadTypes = require(--[[ quad-test의 quad_types 경로 ]])
type FakeQuad = { Version: "4.0.0" }
local q: FakeQuad = { Version = "4.0.0" }
local okc: QuadTypes.CheckedQuad<FakeQuad, "4.*.*"> = q :: any
local badc: QuadTypes.CheckedQuad<FakeQuad, "3.*.*"> = q :: any
local ctrl: number = "x"
```

기대: `okc` 진단 없음, `badc` `version "4.0.0" does not match pattern "3.*.*"`, `ctrl` 타입 에러.

## 결과 (2026-11-23, quad-test, Studio Script Analysis — `studio-analysis`로 읽음)

- P1: 3행 진단 없음, 4행 `type-version-check: version "3.0.0" does not match pattern "2.*.*"`, 5행 `expected a string literal type for the actual version`, 6행 음성 대조 타입 에러 — 기대대로.
- P2: `okc` 진단 없음, `badc` `version "4.0.0" does not match pattern "3.*.*"`, `ctrl` 타입 에러 — 기대대로.
- 그래서 priming 별칭과 그 게이트 제거를 병합했다(desk Q20 a). 프로브는 Studio에서 지웠다.
