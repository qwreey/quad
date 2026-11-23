---
format: 1
title: 프로젝트 컨텍스트
description: "quad가 무엇이고 지금 어디까지 왔는지, 소스 트리와 테스트 실행의 함정(test.sh로만), 다시 조사하지 않을 죽은 접근, 옛 M2/M3 번호, .claude 폴더 한 줄 지도"
keywords: [project context, 프로젝트 개요, 폴더 구조, 문서 지도]
kind: guide
status: active
---

# 프로젝트 컨텍스트

루트 `CLAUDE.md`가 `@import` 한다. 폴더별 상세 색인은 각 폴더의 `README.md`가 소스다 — 여기선 가리키기만 한다.
2026-11-23 줄이기 전 전문(폴더별 경위 포함)은 `archive/project-context-2026-11-23.md`.

## 이 프로젝트가 뭔지

- Roblox에서 동작하는 DOMless UI 렌더러 **quad**를 처음부터 다시 짠다. 빠른 이터레이션보다 정확성·설계 정합성이 우선이고 작업 기간은 길게 잡는다.
- v2 초기 구현 구간(M0~M11)은 끝났다(게시 버전은 `CHANGELOG.md`). 그 구간의 원장과 옛 ROADMAP 본문은 `archive/v2-initial-implementation/`.
- 패키지는 `quad-base/`·`quad-roblox/`·`quad-types/`·`quad-roblox-types/`·`quad-error/`·`type-version-check/`, 킷은 `kits/`, 사용자 문서는 `docs/`(사이트 `docs/site/`) — 구성은 `base/architecture.md`의 소스 트리가 소스.
- 핵심 아키텍처(Store 책임 분리, `process`/`retract` 디스패치, Store/State/Source 온톨로지, Modifier, 컴포넌트=플레인 함수, 경계의 modifier/Ref 전달)는 `base/`에 확정돼 있다 — 먼저 `base/architecture.md`.

## 함정

- **테스트는 `./scripts/test.sh`로만 돌린다.** `luau` CLI가 심볼릭 링크를 못 타서(pesde 워크스페이스 링크가 전부 심볼릭) 그냥 돌리면 스모크가
  죽고 `luau-analyze`는 모듈을 `any`로 보고 조용히 통과한다(거짓 클린). 스크립트가 `scripts/relink.sh`로 실제 복사부터 한다.
- 폐기한 옛 v2 시도의 OOP 상속·커스텀 파서·Slot 스텁·`Pipe` copy-on-write 절충안은 확인된 죽은 접근이다 — 다시 조사하지 않는다
  (`base/bind-system-plan.md` "확정된 것" 절, 원문 `archive/quad2-try-research-findings-rejected.md`). v1·rbvm·tbox·Fusion·Vide 리서치도
  끝나 `base/`·`reference/`에 정리돼 있다 — 다시 조사하기 전에 거기부터 본다.
- **2026-08-24 이전에 쓰인 `session/`·`archive/`의 `M2`/`M3`는 옛 의미**(M2=디스패치, M3=반응형 — 그날 맞바뀜, 경위는
  `archive/question-resolved.md`의 "마일스톤 경계" 절).
- 착수 때 클론해둔 참고 레포(옛 `initreq/`)는 지웠다. 다시 봐야 하면 `.claude/README.md`의 해석표 sha로 레포 밖 스크래치에 클론한다.

## `.claude/` 지도

| 폴더 | 무엇 |
|---|---|
| `base/` | 확정된 설계(plan/done 개념 없음) |
| `reference/` | base가 근거로 인용하는 참고 자료와 결정의 근거 기록 |
| `research/` | 아직 착수 전, 사용자와 상의할 설계 논의 — 우선순위는 그 폴더 `README.md` 표 |
| `luau-test/` · `audit/` | 추론만으로 확정한 것을 미리 부딪혀 보는 스파이크(상태는 `STATUS.md`) · 실측 결과 기록 |
| `qa-request/` · `feedback/` | 구현 뒤 리뷰 원장과 외부 감사 진입점 · 실사용 피드백 |
| `session/` · `session-summary.md` | 세션 기록 원문 · 세션별 요약 색인(import 안 함) |
| `archive/` | 뒤집힌 설계 원문, 끝난 구간 원장, 줄이기 전 상시 문서 스냅숏 |
| `rules/` · `skills/` · `agents/` · `tools/` | 경로별 규칙 · 작업 절차 · 서브에이전트 정의 · `doc-check.py` 등 점검 도구 |
| `plan/` | desk 플러그인이 쓰는 지금 계획과 결정(답한 것은 `archive/plan/decisions/`) |
