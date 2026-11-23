---
format: 1
title: docs/getting-started/21-wrap-up.md — 걷어 낸 근거 기록
description: docs/getting-started/21-wrap-up.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/getting-started/21-wrap-up.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 걷어 낸 부분의 원문(그대로), 그 자리에 둔 것(줄째 지웠으면 "(줄 지움)").

- 절 "화면을 내릴 때" — 원문:

  ````text
  <!-- 근거: 2026-09-14 mock 실측(저장소 내부 기록) — q.dispose(screen) 뒤 자리에 묶인 Observer는 멈추고 Effect cleanup 1회, :Subscribe()한 강한 구독은 계속 돈다(screen:Destroy()와 같은 결과) -->
  ````

  고친 뒤: (줄 지움)

- 절 "화면을 내릴 때" — 원문:

  ````text
  <!-- 근거: 2026-09-14 mock 실측(저장소 내부 기록) — Slot 원소 dispose는 위 문구로 에러, Extract 뒤엔 성공. [2026-09-17] State 자리의 현재 원소도 이제 같은 문구로 거부되고 `cur:Set(nil)` 뒤에 성공 — 정적 자식 소유권 자리 실측(저장소 내부 기록) -->
  ````

  고친 뒤: (줄 지움)
