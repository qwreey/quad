---
format: 1
title: "coderag 효용 시범: base/ + conventions.md에 헤딩 정리·프론트매터를 넣고 전후로 검색 품질을 잴까?"
description: "coderag 효용 시범: base/ + conventions.md에 헤딩 정리·프론트매터를 넣고 전후로 검색 품질을 잴까? 답 a) 제안대로 시범(base/ + conventions)"
status: archived; answered a) 제안대로 시범(base/ + conventions)
id: Q10
urgency: soon
blocks: coderag 시범 착수
recommended: a
created: 2026-11-23T02:08:46.853Z
answered: 2026-11-23T02:12:09.537Z
answer: a
---

# Q10. coderag 효용 시범: base/ + conventions.md에 헤딩 정리·프론트매터를 넣고 전후로 검색 품질을 잴까?

## 맥락

**지금 상태 실측(프론트매터 24/637)**: 헤딩이 잘 잡힌 곳은 정확(typing-limits 8.18·8.43을 1위로, 절 크기 ~2k). 문제 셋 —
- 덩어리가 너무 큼: slot-plan CRUD 절 23k, dispatch-core-plan 절 22k, debounce-throttle-plan 파일 통째 49k, base/README 45k, session-summary 122k. 하위 절이 `**볼드**`라 coderag가 절로 안 봄.
- 정본이 스냅숏에 밀림: "킷 버전 bump-kit"에 conventions.md가 안 나옴(헤딩 없는 규칙 목록, kind unknown).
- 같은 세션 기록 두 개가 같은 절을 두 번 냄.

**시범 안**
1. 기준선: 정답 위치를 아는 질문 ~20개로 상위 3 적중률과 덩어리 토큰 크기, haiku doc-locator 끝에서 끝까지.
2. base/(37파일)·conventions.md: 프론트매터(title·description·keywords·kind·status) + 큰 절을 헤딩으로 쪼개기 + 볼드 절을 같은 글자의 헤딩으로. 본문 문장은 안 바꿈 — "헤딩·프론트매터 밖 줄 불변" 기계 확인, doc-check ERROR 0(있는 헤딩 이름은 안 바꿈 — 절 인용이 깨지므로). opus 에이전트 파일 묶음별 병렬, 메인이 diff 보고 병합.
3. 같은 질문으로 재측정 -> research/·폴더 README·session-summary로 넓힐지 결정. 스냅숏은 본문 불변이라 순위는 kind/status로 — 시범 결과 보고 정함.

되돌리기: 프론트매터는 블록 삭제, 헤딩 정리는 coderag와 무관하게 남는 이득.

## 선택지

- a) 제안대로 시범(base/ + conventions)
  가장 많이 읽히는 정본부터, 전후 수치로 판단
- b) base/만
  conventions는 매 세션 import라 따로 보고 싶을 때
- c) 시범 없이 .claude 전체
  토큰 여유, 한 번에

**권장 a) 제안대로 시범(base/ + conventions)**
효용을 수치로 먼저 보면 넓힐 때 무엇을 고쳐야 하는지(헤딩 크기 기준, kind 순위)가 정해진다.

## 답

a
