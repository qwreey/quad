---
format: 1
title: docs/how-to/06-headless-testing.md — 걷어 낸 근거 기록
description: docs/how-to/06-headless-testing.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/how-to/06-headless-testing.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 그 줄의 원문(그대로), 고친 뒤의 줄(줄째 지웠으면 "(줄 지움)").

- 절: ## 3. 백엔드가 필요한 것 — 공개 mock은 아직 없습니다

  원문:

  ```text
  > **strict 한 줄** — 자기 프로바이더 함수의 **반환 타입을 `any`나 인덱서 테이블(`{ [any]: any }`)로 주석하지 마세요.** `:UseProvider`는 `Self & P`를 돌려주므로(`P`가 프로바이더 반환 타입) 그 뒤 모든 `q.<멤버>` 호출이 strict에서 `Cannot call a value of type *error-type* in union`으로 죽습니다(`{}`·구체 필드 테이블·실 프로바이더는 문제없음 — [2026-09-27 실측]). 이 저장소의 `mock.luau` 프로바이더(`mockProvider`)는 `{}`로 주석돼 있어 본보기로 그대로 옮겨도 됩니다.
  ```

  고친 뒤: 

  ```text
  > **strict 한 줄** — 자기 프로바이더 함수의 **반환 타입을 `any`나 인덱서 테이블(`{ [any]: any }`)로 주석하지 마세요.** `:UseProvider`는 `Self & P`를 돌려주므로(`P`가 프로바이더 반환 타입) 그 뒤 모든 `q.<멤버>` 호출이 strict에서 `Cannot call a value of type *error-type* in union`으로 죽습니다(`{}`·구체 필드 테이블·실 프로바이더는 문제없음). 이 저장소의 `mock.luau` 프로바이더(`mockProvider`)는 `{}`로 주석돼 있어 본보기로 그대로 옮겨도 됩니다.
  ```
