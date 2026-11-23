---
format: 1
title: docs/reference/errors/05-tag-attr.md — 걷어 낸 근거 기록
description: docs/reference/errors/05-tag-attr.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/reference/errors/05-tag-attr.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 그 줄의 원문(그대로), 고친 뒤의 줄(줄째 지웠으면 "(줄 지움)").

- 절: ### Quad0002

  원문:

  ```text
  <!-- 근거: 2026-09-27 실측(저장소 내부 기록) -->
  ```

  고친 뒤: (줄 지움)

- 절: ### Quad0002

  원문:

  ```text
  <!-- 근거: 2026-09-27 mock 관측(저장소 내부 기록) -->
  ```

  고친 뒤: (줄 지움)

- 절: ### Quad0016

  원문:

  ```text
  <!-- 근거: 2026-09-27 mock 실측(저장소 내부 기록) -->
  ```

  고친 뒤: (줄 지움)

- 절: ### Quad0200

  원문:

  ```text
  <!-- 근거: 2026-09-27 mock 실측(저장소 내부 기록) -->
  ```

  고친 뒤: (줄 지움)

- 절: ### Quad0004

  원문:

  ```text
  - **언제**: `q.Attr.Merged(...)`에 넘긴 여러 `Attr` 값이 같은 속성 이름을 중복해서 선언할 때. 내부 헬퍼 `flattenArg`가 `overwrite=false`로 `Store`나 평범한 테이블을 펼치다 같은 이름을 만나는 분기도 같은 번호이지만, [2026-11-04 기준] 공개 표면 중 그 조합에 닿는 호출은 없습니다 — `q.Attr.Merged`/`q.Attr.Overridden`은 인자를 `Attr` 값으로만 제한하고, 생성자 `q.Attr(...)`는 항상 `overwrite=true`로 부릅니다.
  ```

  고친 뒤: 

  ```text
  - **언제**: `q.Attr.Merged(...)`에 넘긴 여러 `Attr` 값이 같은 속성 이름을 중복해서 선언할 때. 내부 헬퍼 `flattenArg`가 `overwrite=false`로 `Store`나 평범한 테이블을 펼치다 같은 이름을 만나는 분기도 같은 번호이지만, 공개 표면 중 그 조합에 닿는 호출은 없습니다 — `q.Attr.Merged`/`q.Attr.Overridden`은 인자를 `Attr` 값으로만 제한하고, 생성자 `q.Attr(...)`는 항상 `overwrite=true`로 부릅니다.
  ```
