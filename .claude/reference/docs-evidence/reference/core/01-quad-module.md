---
format: 1
title: docs/reference/core/01-quad-module.md — 걷어 낸 근거 기록
description: docs/reference/core/01-quad-module.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/reference/core/01-quad-module.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 그 줄의 원문(그대로), 고친 뒤의 줄(줄째 지웠으면 "(줄 지움)").

- 절: ## `q.NewModule()`

  원문:

  ```text
  - 인스턴스는 참조를 놓으면 수거됩니다. 모듈을 키로 삼는 전역 맵이 인스턴스를 붙잡지 않습니다 — 단 그 인스턴스가 만든 Instance를 `Destroy` 하지 않은 채 참조만 놓으면 그 Instance의 체인이 모듈의 클로저를 붙들어 둘 다 남습니다("quad가 만든 Instance는 `Destroy`로만 회수" 계약의 귀결 — [2026-09-27 mock 실측]; `Destroy`하면 둘 다 수거).
  ```

  고친 뒤: 

  ```text
  - 인스턴스는 참조를 놓으면 수거됩니다. 모듈을 키로 삼는 전역 맵이 인스턴스를 붙잡지 않습니다 — 단 그 인스턴스가 만든 Instance를 `Destroy` 하지 않은 채 참조만 놓으면 그 Instance의 체인이 모듈의 클로저를 붙들어 둘 다 남습니다("quad가 만든 Instance는 `Destroy`로만 회수" 계약의 귀결; `Destroy`하면 둘 다 수거).
  ```

- 절: ## `q:UseProvider(providerFn)`

  원문:

  ```text
  - 프로바이더 함수는 모듈을 약한 키로 하는 테이블에 값으로 남습니다 — `AddPlugin`과 같은 이유로, `providerFn`이 그 모듈(`q`) 자체를 캡처한 인라인 클로저면 모듈이 수거되지 않습니다(Luau에는 키가 죽으면 값도 놓는 ephemeron 테이블이 없어 순환이 끊기지 않습니다 — [2026-09-27 mock 실측]은 `AddPlugin` 쪽이고, 프로바이더는 같은 저장 모양입니다). 모듈을 만들고 버리는 코드(테스트 하네스)에서는 인자로 받는 모듈만 쓰는 최상위 함수로 두세요.
  ```

  고친 뒤: 

  ```text
  - 프로바이더 함수는 모듈을 약한 키로 하는 테이블에 값으로 남습니다 — `AddPlugin`과 같은 이유로, `providerFn`이 그 모듈(`q`) 자체를 캡처한 인라인 클로저면 모듈이 수거되지 않습니다(Luau에는 키가 죽으면 값도 놓는 ephemeron 테이블이 없어 순환이 끊기지 않습니다 — 확인한 것은 `AddPlugin` 쪽이고, 프로바이더는 같은 저장 모양입니다). 모듈을 만들고 버리는 코드(테스트 하네스)에서는 인자로 받는 모듈만 쓰는 최상위 함수로 두세요.
  ```
