---
format: 1
title: docs/getting-started/11-slot.md — 걷어 낸 근거 기록
description: docs/getting-started/11-slot.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/getting-started/11-slot.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 걷어 낸 부분의 원문(그대로), 그 자리에 둔 것(줄째 지웠으면 "(줄 지움)").

- 절 "1. 자리 하나 잡아 두기" — 원문:

  ````text
  <!-- 근거: 2026-09-26 신 솔버 실측(저장소 내부 기록) -->
  ````

  고친 뒤: (줄 지움)

- 절 "5. 전체에서 몇 번째인지가 필요할 때" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — slotB.Offset 4, B2 LayoutOrder 6, slotA에 A4를 더 넣으면 7 -->
  ````

  고친 뒤: (줄 지움)

- 절 "6. 하나만 갈아 끼우기 — State를 자리에 놓기" — 원문:

  ````text
  <!-- 근거: 2026-09-14 mock 실측(저장소 내부 기록) — cur:Set(b) 뒤 a.Parent nil, q.dispose(a) 성공 -->
  ````

  고친 뒤: (줄 지움)

- 절 "6. 하나만 갈아 끼우기 — State를 자리에 놓기" — 원문:

  ````text
  <!-- mock 실측 2026-10-01: cur:SetAndDispose(b) 뒤 a 파괴·b가 자리에, cur:SetAndDispose(nil) 뒤 b 파괴·자리 빔 -->
  ````

  고친 뒤: (줄 지움)

- 절 "6. 하나만 갈아 끼우기 — State를 자리에 놓기" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — 자리의 State는 옛 StoreBind(지금 StateHandler)가, 벗겨진 인스턴스는 InstanceChild가 맡는다; 부기는 offset 1/2로 정상. 옛 서술(내부 OwnsElements=false :Single)은 Slot의 요소로 State를 넣을 때에만 맞는 것이었다 -->
  ````

  고친 뒤: (줄 지움)

- 절 "6. 하나만 갈아 끼우기 — State를 자리에 놓기" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — 1 / 2 "A" / 2 "B" / 1, A는 파괴 안 됨; 떼어진 A는 Parent nil, 다시 Set하면 돌아온다 -->
  ````

  고친 뒤: (줄 지움)
