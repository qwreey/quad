---
format: 1
title: quad-types 타입 모양 후속(보류 계획서) 다섯 제안을 어떻게 할까?
description: quad-types 타입 모양 후속(보류 계획서) 다섯 제안을 어떻게 할까? 답 a) 메인 의견대로(1 메소드만·3·나머지 유지)
status: archived; answered a) 메인 의견대로(1 메소드만·3·나머지 유지)
id: Q17
urgency: later
recommended: a
created: 2026-11-23T04:04:11.076Z
answered: 2026-11-23T04:06:14.284Z
answer: a
---

# Q17. quad-types 타입 모양 후속(보류 계획서) 다섯 제안을 어떻게 할까?

## 맥락

`research/quad-types-shape-plan.md` 3절, 실측 근거는 `audit/types/type-shape-cost-2026-11-10/`. 메인 의견:
- **(1) 메소드 필드를 `read`로** — 지금 `ref.Callback = f`, `src.Set = f` 같은 덮어쓰기가 무진단(사용자가 처음 짚은 것). 75개 필드, 검사도 devui −6~7%·material −3.5% 빨라짐. 손볼 곳은 `quad-base/src/init.luau` 대입 다섯 곳. `Quad` 함수 필드 38개·생성 setter까지 할지는 따로.
- **(2) 자기 재귀 self 유지** — 걷어도 싸지지 않고, 점 호출의 틀린 receiver를 놓치게 됨.
- **(3) `StateData`는 남기고 `ObserverFn`의 `targetState`만 전체 `State<T>`로** — 사용자가 `State<number>` 주석을 달 수 있게 됨.
- **(4) `Apply` factory 그대로.**
- **(5) `RefMarker` 평탄화는 선택** — 진단 문구만 짧아짐.
- 착수 전에 8.43 원인 서술 재확인(최소 꼴은 1.70.1에서 통과 — 실패 조건 미확정)과 곁가지 발견 넷을 typing-limits에 적을지 정함.
- (1)(3)은 공개 타입이 바뀌므로 CHANGELOG Changed와 다음 릴리즈(4.1.0)에 실림.

## 선택지

- a) 메인 의견대로(1 메소드만·3·나머지 유지)
  덮어쓰기 구멍을 막고 빨라지며 손볼 곳이 적음
- b) a + Quad 함수 필드·생성 setter까지 read
  일관성
- c) 아직 보류

**권장 a) 메인 의견대로(1 메소드만·3·나머지 유지)**
(1)은 실제 구멍이고 비용도 줄어든다. 범위를 넓혀도 더 싸지지 않으니 처음엔 메소드 필드만.

## 답

a
