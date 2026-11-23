---
format: 1
title: docs/getting-started/05-tag-attr.md — 걷어 낸 근거 기록
description: docs/getting-started/05-tag-attr.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/getting-started/05-tag-attr.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 걷어 낸 부분의 원문(그대로), 그 자리에 둔 것(줄째 지웠으면 "(줄 지움)").

- 절 "1. 이름표 붙이기 — `q.Tag`" — 원문:

  ````text
  **실행하면** 이 `Frame`이 `CollectionService`에 태그 `Card`로 잡힙니다.
  <!-- 2026-09-10 Studio 실측 -->
  ````

  고친 뒤:

  ````text
  **실행하면** 이 `Frame`이 `CollectionService`에 태그 `Card`로 잡힙니다.
  ````

- 절 "2. 이름표도 값에서 나올 수 있습니다" — 원문:

  ````text
  짝수에서 홀수로 넘어가는 클릭 한 번이 만드는 것은 `removeTag:Even` 하나뿐입니다.
  <!-- 2026-09-10 Studio 실측 -->
  ````

  고친 뒤:

  ````text
  짝수에서 홀수로 넘어가는 클릭 한 번이 만드는 것은 `removeTag:Even` 하나뿐입니다.
  ````

- 절 "2. 이름표도 값에서 나올 수 있습니다" — 원문:

  ````text
  <!-- 근거: 2026-09-21 mock 실측(저장소 내부 기록) — Set(2) 엔진 호출 0, Set(3) removeTag:Even 하나(addTag 없음), Set(5)(홀수→홀수) 0, Set(4)(홀수→짝수) addTag:Even 하나 -->
  ````

  고친 뒤: (줄 지움)

- 절 "3. 값 심기 — `q.Attr`" — 원문:

  ````text
  <!-- 근거: 2026-09-10 Studio 실측(Active/Kind/None 경로) + 2026-09-21 mock 실측(저장소 내부 기록) — Count가 count:Set을 따라가는 것 확인 -->
  ````

  고친 뒤: (줄 지움)

- 절 "3. 값 심기 — `q.Attr`" — 원문:

  ````text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — 그룹 Attr·BooleanAttr·AttrKey 세 경로 모두 바인딩된 State가 nil을 내놓으면 속성이 삭제된다 -->
  ````

  고친 뒤: (줄 지움)

- 절 "4. 붙인 것으로 찾기 — `QueryDescendants`" — 원문:

  ````text
  <!-- 2026-09-10 Studio 실측(Studio 버전 0.738) -->
  ````

  고친 뒤: (줄 지움)
