---
format: 1
title: docs/reference/core/08-modifier.md — 걷어 낸 근거 기록
description: docs/reference/core/08-modifier.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/reference/core/08-modifier.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 그 줄의 원문(그대로), 고친 뒤의 줄(줄째 지웠으면 "(줄 지움)").

- 절: ## `mod:<Field>(value)`

  원문:

  ```text
  | 함수 | **변환**입니다. 지금 값이 평범한 값이면 그 값을 인자로 지금 불러 결과를 저장하고, `State`면 `old:Compute(fn)`으로 파생 State를 만들어 반응성을 유지합니다 — 이 갈래에서는 `Compute`가 lazy라 setter 시점에 `fn`이 돌지 않고 첫 읽기(마운트)까지 미뤄집니다: `fn`이 던지거나 핸들러 층 값을 돌려주는 실수도 setter 줄이 아니라 마운트 줄(또는 이후 `:Set`)에서 드러납니다([2026-09-27 mock 실측]) |
  | `nil` | 그 필드가 결과에서 **사라집니다**(가방에 아예 없음) — `mod:X(if c then v else nil)`처럼 조건부로 넘겨도 strict에서 그대로 됩니다 |
  ```

  고친 뒤: 

  ```text
  | 함수 | **변환**입니다. 지금 값이 평범한 값이면 그 값을 인자로 지금 불러 결과를 저장하고, `State`면 `old:Compute(fn)`으로 파생 State를 만들어 반응성을 유지합니다 — 이 갈래에서는 `Compute`가 lazy라 setter 시점에 `fn`이 돌지 않고 첫 읽기(마운트)까지 미뤄집니다: `fn`이 던지거나 핸들러 층 값을 돌려주는 실수도 setter 줄이 아니라 마운트 줄(또는 이후 `:Set`)에서 드러납니다 |
  | `nil` | 그 필드가 결과에서 **사라집니다**(가방에 아예 없음) — `mod:X(if c then v else nil)`처럼 조건부로 넘겨도 strict에서 그대로 됩니다 |
  ```
