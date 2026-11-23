---
format: 1
title: docs/getting-started/13-functions.md — 걷어 낸 근거 기록
description: docs/getting-started/13-functions.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/getting-started/13-functions.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 걷어 낸 부분의 원문(그대로), 그 자리에 둔 것(줄째 지웠으면 "(줄 지움)").

- 절 "값을 돌려주는 팩토리" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — highlightColor(count, 10)을 BackgroundColor3에 꽂은 형태, (0,162,255) → 10에서 (255,190,0) → 3에서 다시 파랑; props.Watch — 왼쪽 카운터: 0 | 정리 | 왼쪽 카운터: 1 | 정리(파괴); Doubled — 0 → count:Set(21) 뒤 42, {}를 넘기면 위 에러 문구 -->
  ````

  고친 뒤: (줄 지움)

- 절 "컴포넌트에 팩토리를 넘기기" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — Start=5에서 run 5 | cleanup | run 6 | cleanup(파괴), Watch 없이 부르면 자식 수 그대로 -->
  ````

  고친 뒤: (줄 지움)

- 절 "4. 함수를 돌려주는 함수 — 커링" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — 0에서 10, count:Set(1) 뒤 11 -->
  ````

  고친 뒤: (줄 지움)

- 절 "4. 함수를 돌려주는 함수 — 커링" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — "카운트: 0 | 카운트: 1 | 카운트: 2" -->
  ````

  고친 뒤: (줄 지움)

- 절 "흔한 연산은 이미 있습니다 — `q.Operator`" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — 손으로 만든 Sum(10)과 q.Operator.Sum(10)이 같은 값(11, 15) -->
  ````

  고친 뒤: (줄 지움)

- 절 "흔한 연산은 이미 있습니다 — `q.Operator`" — 원문:

  ````text
  <!-- 근거: 2026-09-11 strict 실측(저장소 내부 기록) — highlightColor 등 함수 형태는 신 솔버 strict exit 0. [2026-09-27 정정] 아래 __apply 객체는 strict에서 `state: any`·반환 `any`로 주석할 때만 통과(무주석·`q.State<number>`·반환 타입 주석은 "None of the overloads" 거부) — 이 장은 nonstrict 전제라 그대로 둠. [2026-10-12] 3.3.0부터는 `:Apply`의 객체 팔 타입을 넓혀 네 형태(무주석·안쪽 콜백 주석·`state: q.State<number>`·`any`) 모두 strict를 통과한다(3.2.0에는 위 제약이 그대로) -->
  ````

  고친 뒤: (줄 지움)

- 절 "5. 이 함수들에는 규칙이 없습니다" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — Verbose면 Effect가 돌고, 아니면 None이 자리를 지킨다 -->
  ````

  고친 뒤: (줄 지움)
