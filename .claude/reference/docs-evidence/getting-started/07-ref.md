---
format: 1
title: docs/getting-started/07-ref.md — 걷어 낸 근거 기록
description: docs/getting-started/07-ref.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/getting-started/07-ref.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 걷어 낸 부분의 원문(그대로), 그 자리에 둔 것(줄째 지웠으면 "(줄 지움)").

- 절 "1. 상자 하나 놓기 — `q.Ref`" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — Ref가 채워지고 ClassName이 나온다 -->
  ````

  고친 뒤: (줄 지움)

- 절 "1. 상자 하나 놓기 — `q.Ref`" — 원문:

  ````text
  <!-- 근거: 2026-09-11 strict 실측(저장소 내부 기록, 3.4.0 전 — 생성 D 기준) — D.Frame { q.Ref(nil) }은 'Expected this to be … but got Ref<nil>'로 거부됨 -->
  ````

  고친 뒤: (줄 지움)

- 절 "2. 먼저 채워지는 상자 — `q.PreRef`와 `:Unwrap()`" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — 클릭 전 0, 클릭 후 0.5 -->
  ````

  고친 뒤: (줄 지움)

- 절 "2. 먼저 채워지는 상자 — `q.PreRef`와 `:Unwrap()`" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — 빈 Ref에 :Unwrap() -->
  ````

  고친 뒤: (줄 지움)

- 절 "3. 채워질 때 반응하기 — `:Callback`과 `:Wait`" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — 호출 순서 nil → TextButton -->
  ````

  고친 뒤: (줄 지움)

- 절 "3. 채워질 때 반응하기 — `:Callback`과 `:Wait`" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — coroutine.create/resume로 확인(task는 CLI에 없음). 빈 상자면 suspended로 대기하다 채워질 때 진행, 이미 차 있으면 즉시 통과. :Wait():Unwrap() 형태는 신 솔버 strict 실측 exit 0 -->
  ````

  고친 뒤: (줄 지움)

- 절 "3. 채워질 때 반응하기 — `:Callback`과 `:Wait`" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — 살아 있을 때 에러; Destroy 뒤 재사용은 통과(.Value는 죽은 옛 인스턴스); Destroy해도 안 비워짐; PreRef 일회용 -->
  ````

  고친 뒤: (줄 지움)

- 절 "4. 전부 끝난 뒤에 받는 상자 — `q.PostRef`" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — 자식 둘이 이미 붙은 채로, Parent는 아직 nil인 시점에 불린다 -->
  ````

  고친 뒤: (줄 지움)
