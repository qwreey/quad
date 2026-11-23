---
format: 1
title: coderag 시범 결과를 보고, 다음으로 무엇을 넓힐까?
description: coderag 시범 결과를 보고, 다음으로 무엇을 넓힐까? 답 b) (라) @import 다이어트 먼저
status: archived; answered b) (라) @import 다이어트 먼저
id: Q11
urgency: soon
recommended: b
created: 2026-11-23T02:30:34.215Z
answered: 2026-11-23T02:32:11.351Z
answer: b
---

# Q11. coderag 시범 결과를 보고, 다음으로 무엇을 넓힐까?

## 맥락

**결과**(본문 불변, `audit/coderag-pilot-2026-11-23/REPORT.md`): 정리 전 문서만 본 신선한 sonnet이 쓴 보류 질문 24개 — 상위 3 적중 11 -> 17, 그중 conventions 0/6 -> 5/6, base 11/18 -> 12/18. base는 적중보다 덩어리 크기가 줄었다(30k->6.5k, 22k->5.9k, 49k 통째->3.9k). 놓친 base 문항은 답이 긴 문단·리스트 항목 안에 있는 것들.

**다음 갈래**
- (가) `summary:` 메타 줄 허용 — 리스트·표·코드로 시작하는 긴 절 ~70곳에 요약 한 줄(본문 추가지만 내용 변경은 아님). lint 경고가 사라지고, 검색 결과 줄에 그 절의 요점이 뜬다.
- (나) 같은 정리를 `research/`·폴더 README·`session-summary.md`로.
- (다) `audit/` 묶기(round13 203개 -> `audit/round13/`, `coderag records move`) + quad 분류 어휘(category).
- (라) @import 다이어트(conventions 66 KB 등 — q:doctor 진단 먼저).
- 작은 것: state-epoch-plan 펜스 결함 고치기(본문 한 줄), 절 단위 보관 후보 넷에 `status: archived`.

## 선택지

- a) (다)→(가)→(나)→(라) 순서
  audit가 검색 잡음의 대부분 — 먼저 묶으면 나머지 측정이 또렷해짐
- b) (라) @import 다이어트 먼저
  매 세션 비용이 가장 크고, conventions가 이제 검색으로 찾아짐이 확인됨
- c) (가)(나)만 — 기록 정리 계속
  구조 이동 없이 안전한 범위

**권장 b) (라) @import 다이어트 먼저**
conventions가 import 없이도 검색으로 5/6 찾아진다는 게 이번 시범의 가장 큰 근거라, 매 세션 66 KB를 줄이는 효과가 가장 바로 온다. 그 다음 audit 묶기.

## 답

b
