---
format: 1
title: "세션 기록 — maid-ignoreme.luau GC 트릭 리뷰·수정"
description: "maid-ignoreme.luau의 GC 트릭을 리뷰하고 고친 뒤 주석을 정리하고 구문 검사를 돌린 짧은 세션의 스냅샷"
keywords: ["maid-ignoreme.luau", "AddInstance", "DisposeInstance", "childAliveMap", "isAlive", "luau-compile", "GetPropertyChangedSignal"]
kind: session
last_verified: 2026-11-10
session_id: 1212dd2e-c639-4282-8c1a-eb8bf20c9cf8
project: quad
project_root: ~/Projects/quad
source_transcript: ~/.claude/projects/-code-Projects-quad/1212dd2e-c639-4282-8c1a-eb8bf20c9cf8.jsonl
summarizer: haiku
verify: {items: 16, num_missing: 0, quote_bad: 0, cite_off: 0, cite_bad: 0, dropped: 0}
---

> 세션 1212dd2e 기록 · 기간 2026-10-12 11:42 ~ 2026-10-12 11:52 · 원본 트랜스크립트 ~/.claude/projects/-code-Projects-quad/1212dd2e-c639-4282-8c1a-eb8bf20c9cf8.jsonl
> 그 시점의 스냅샷이라 지금과 다를 수 있다. 결정이나 사실에 기대기 전에 현재 파일과 git log 로 확인한다.

# 세션 1212dd2e

## 2026-10-12 11:42–11:52 · backfill
id: 1212dd2e-1 · summary: maid-ignoreme.luau GC 트릭 리뷰, 수정, 주석 정리 및 구문 검사 수행 · note: L5–L124

### 요약
사용자가 quad의 GC 연결 트릭을 응용한 범용 Maid 구현(`maid-ignoreme.luau`)을 리뷰해 달라고 요청했습니다. 에이전트는 누수 계약 누락, 파괴된 Instance 재Add 좀비, 비-Instance 무시 문제를 지적했고, 사용자 지시에 따라 파일을 고쳤습니다. dedup을 윗단으로 올리고 주석을 정리했으며, 구문 검사는 통과했으나 Studio에서 실행해 보지는 않았습니다. (L5, L33, L49, L57, L60, L69, L76, L88, L102, L108, L116, L119)

### 사용자 지시와 정정
- "1 과 2 는 명시해줘. 3 같은 경우는 구현을 더 추가해야한다고 적으면 돼." (L57) — 누수 계약과 좀비 UB는 주석에 명시하고, 비-Instance 무시는 TODO로 적도록 한 지시
- "체이닝 안 먹는건 의도고" (L57) — `Add` 체이닝 미지원은 의도된 설계로 유지
- "재진입은 ub 로 두기로 하자" (L57) — `Clear` 재진입은 UB로 문서화
- "이미 있는건 dedup 쉬우니까. 이미 있는건 dedup 해줘. 윗단에서 하면 될듯." (L69) — dedup을 `Add` 윗단에서 처리
- "그냥 isAlive 는 모두 넣는걸로 둘까?" (L69) — 모든 child가 `isAlive`를 갖는 구조로 변경
- "그것도 문서화. 전체 주석좀 다듬어줘." (L90, L102) — 주석에서 "실측" 같은 외부 지식 출처 표현 제거, 장황한 설명 축약

### 결정
- 누수 계약은 "Add한 Instance는 Destroy로 끝나야 한다"로 명시하기로 함 (사용자 지시에 따름) (L57)
- 파괴된 Instance 재Add는 UB로 문서화하고 가드는 넣지 않음 (에이전트 제안을 에이전트가 적용, 사용자 지시 L57 "재진입은 ub" 범주) (L67)
- `isAlive`는 모든 child가 갖는 구조로 둠 (사용자 제안 L69, 에이전트 반영 L88)
- dedup은 "들어 있고 살아 있을 때"만 거르기로 함, 죽었지만 미GC 항목은 거르지 않음 (에이전트 판단, L88)
- `Remove`(파괴 없이 소유 포기)는 구현하지 않음 (에이전트 판단, L67)

### 바뀐 파일과 커밋
- /code/Projects/quad/maid-ignoreme.luau (L60, L76, L108)

### 실측 수치
없음

### 실패한 시도
- 없음

### 미해결과 다음 단계
- Studio에서 실행 검증 필요 (에이전트가 컴파일 확인만 함) (L88, L119)
- 비-Instance 타입(Connection, function, Tween 등) 지원 구현은 아직 없음, TODO 상태 (L57, L67)
- `Remove` 함수 필요 여부 미정 (사용자 응답 없음) (L67)
- `Clear` 없이 Maid를 놓는 경우는 현재 구조로 막을 수 없음, 필요하면 강참조 구조로 전환 검토 필요 (에이전트 제안, 사용자 채택 여부 미확인) (L49, L76)
