---
format: 1
title: docs/getting-started/08-observer-effect.md — 걷어 낸 근거 기록
description: docs/getting-started/08-observer-effect.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/getting-started/08-observer-effect.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 걷어 낸 부분의 원문(그대로), 그 자리에 둔 것(줄째 지웠으면 "(줄 지움)").

- 절 "1. 값이 바뀔 때 화면 밖에서 — `:Observer`" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — 라벨을 Destroy한 뒤 :Set(2)는 안 찍힌다(로그 0,1) -->
  ````

  고친 뒤: (줄 지움)

- 절 "1. 값이 바뀔 때 화면 밖에서 — `:Observer`" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — 로그 0,1,2 뒤 Set(nil)하면 Set(3)은 안 찍힌다 -->
  ````

  고친 뒤: (줄 지움)

- 절 "2. 정리가 필요한 일 — `q.Effect`" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — run0 / run0,clean0,run1 / +clean1 / 이후 Set에 변화 없음 -->
  ````

  고친 뒤: (줄 지움)

- 절 "2. 정리가 필요한 일 — `q.Effect`" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — State<Effect?> 자리를 B로 갈아 끼우면 A cleanup이 한 번 돈다(A run0/clean/run1 → swap → B run1, A cleanup → …) — 넷째 자리 -->
  ````

  고친 뒤: (줄 지움)

- 절 "3. 화면 안쪽을 바꾸고 싶다면 — `Effect`가 아니라 값으로" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — (0,162,255) → 10에서 (255,190,0) → 3으로 내리면 다시 (0,162,255) -->
  ````

  고친 뒤: (줄 지움)

- 절 "4. `Ref`를 의존성으로 걸기" — 원문:

  ````text
  <!-- mock 실측 2026-09-11: GuiService를 { SelectedObject = nil } 셰임으로 대체 — count를 의존성으로 건 판에서 10에서 select, 11에서 cleanup 뒤 다시 select, 3에서 unselect, 파괴 때 unselect. Studio 실측은 사람 몫 -->
  ````

  고친 뒤: (줄 지움)

- 절 "4. `Ref`를 의존성으로 걸기" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — isBig 의존 버전: 1에서 run(false) 다시(파이프는 값이 같아도 통지를 내려보낸다), 10에서 select, 11에서 unselect 뒤 다시 select, 3에서 unselect, 12에서 select 뒤 Destroy로 unselect -->
  ````

  고친 뒤: (줄 지움)

- 절 "4. `Ref`를 의존성으로 걸기" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — Effect를 버튼 앞에 두면 첫 실행이 empty, 상자가 채워지며 has로 한 번 더 돈다 -->
  ````

  고친 뒤: (줄 지움)

- 절 "1. 값이 바뀔 때 화면 밖에서 — `:Observer`" — 원문:

  ````text
  넣어도 [2026-11-08 기준, luau-lsp 1.70.1] `target`의
  ````

  고친 뒤:

  ````text
  넣어도 luau-lsp 1.70.1 기준으로 `target`의
  ````
