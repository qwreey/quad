---
format: 1
title: docs/reference/sugar/02-operator.md — 걷어 낸 근거 기록
description: docs/reference/sugar/02-operator.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/reference/sugar/02-operator.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 그 줄의 원문(그대로), 고친 뒤의 줄(줄째 지웠으면 "(줄 지움)").

- 절: ## 공통 계약

  원문:

  ```text
  | `:Apply` 대상이 State가 아님 | **`:Apply` 하는 줄**(커링 팩토리를 `Op.Sum(1)`처럼 부른 뒤 넘긴 경우. `tag:Apply(Op.Not)`처럼 단항 팩토리가 다른 `:Apply` 소유자 안에서 불리면 그 소유자의 내부 파일이, 커링 안쪽 팩토리를 `Op.Sum(1)(5)`처럼 직접 부르면 `Operator.luau`가 blame됩니다 — [2026-09-27 기준]) | `Quad0018 Operator.Sum: Apply target must be a State (got table)` |
  ```

  고친 뒤: 

  ```text
  | `:Apply` 대상이 State가 아님 | **`:Apply` 하는 줄**(커링 팩토리를 `Op.Sum(1)`처럼 부른 뒤 넘긴 경우. `tag:Apply(Op.Not)`처럼 단항 팩토리가 다른 `:Apply` 소유자 안에서 불리면 그 소유자의 내부 파일이, 커링 안쪽 팩토리를 `Op.Sum(1)(5)`처럼 직접 부르면 `Operator.luau`가 blame됩니다) | `Quad0018 Operator.Sum: Apply target must be a State (got table)` |
  ```

- 절: ## 공통 계약

  원문:

  ```text
  **한 번 읽을 때 둘 이상이 동시에 틀렸으면 어느 에러가 나는지는 연산마다 다릅니다.** `Clamp`는 경계를 먼저 봐서, 대상 값이 `nil`이고 경계도 역전돼 있으면 `Quad0124`입니다. `Sum`/`Product`/`Min`/`Max`와 비트 연산은 대상을 먼저 봐서, 대상 값과 인자 State의 값이 둘 다 `nil`이면 `Quad0122`입니다([2026-09-27 mock 실측]). 에러 하나를 고쳤더니 다른 에러가 새로 나는 것은 이 순서 때문일 수 있습니다.
  ```

  고친 뒤: 

  ```text
  **한 번 읽을 때 둘 이상이 동시에 틀렸으면 어느 에러가 나는지는 연산마다 다릅니다.** `Clamp`는 경계를 먼저 봐서, 대상 값이 `nil`이고 경계도 역전돼 있으면 `Quad0124`입니다. `Sum`/`Product`/`Min`/`Max`와 비트 연산은 대상을 먼저 봐서, 대상 값과 인자 State의 값이 둘 다 `nil`이면 `Quad0122`입니다. 에러 하나를 고쳤더니 다른 에러가 새로 나는 것은 이 순서 때문일 수 있습니다.
  ```

- 절: ## 공통 계약

  원문:

  ```text
  **연산자를 이어 붙인 체인에서 안쪽이 던지면, 바깥의 인자만 바꿔서는 풀리지 않습니다.** 안쪽 연산자가 읽는 시점에 던진 뒤 바깥 연산자의 인자 State만 `:Set`하면, 바깥이 다시 읽는 안쪽 노드는 아직 같은 세대라 원래 원인 대신 `Quad0184`가 납니다 — 던진 노드는 **자기** 상류가 바뀌어야 다시 돕니다([`state:Compute`](../core/03-state.md#statecomputefn-deps)의 규칙 그대로). 관측(계약 아님): 안쪽 연산자의 대상이나 인자를 고쳐 `:Set`하면 지금은 회복됩니다 — 던진 노드가 새 세대에 다시 도는 것은 지금 구현의 결과이지 약속이 아닙니다([2026-09-27 mock 실측]). 아래 [`Clamp`](#qoperatorclamplo-hi)의 경계 역전이 가장 흔한 예입니다.
  ```

  고친 뒤: 

  ```text
  **연산자를 이어 붙인 체인에서 안쪽이 던지면, 바깥의 인자만 바꿔서는 풀리지 않습니다.** 안쪽 연산자가 읽는 시점에 던진 뒤 바깥 연산자의 인자 State만 `:Set`하면, 바깥이 다시 읽는 안쪽 노드는 아직 같은 세대라 원래 원인 대신 `Quad0184`가 납니다 — 던진 노드는 **자기** 상류가 바뀌어야 다시 돕니다([`state:Compute`](../core/03-state.md#statecomputefn-deps)의 규칙 그대로). 관측(계약 아님): 안쪽 연산자의 대상이나 인자를 고쳐 `:Set`하면 지금은 회복됩니다 — 던진 노드가 새 세대에 다시 도는 것은 지금 구현의 결과이지 약속이 아닙니다. 아래 [`Clamp`](#qoperatorclamplo-hi)의 경계 역전이 가장 흔한 예입니다.
  ```

- 절: ## 공통 계약

  원문:

  ```text
  **부호 있는 0과 무한대.** `0`과 `-0`처럼 값이 같은 두 수 사이에서는 앞 피연산자(대상 쪽)가 남습니다 — 대상이 `0`이고 인자가 `-0`이면 `Min`은 `0`, 대상이 `-0`이고 인자가 `0`이면 `-0`이고, 대상 `-0`에 `Clamp(0, 1)`을 걸면 `-0`입니다. `Sum`/`Product`는 결과가 `NaN`이 되는 것(`inf`와 `-inf`의 합, `0`과 `inf`의 곱)을 막지 않습니다([2026-09-27 mock 실측]).

  **산술·비트 연산자는 숫자 전용입니다.** `Sum`/`Product`/`Min`/`Max`/`Clamp`와 `Band`~`Shr`는 인자뿐 아니라 **`:Apply`를 받는 State의 값도** 숫자여야 합니다. `UDim2`나 `Color3` 같은 타입에 쓰면 타입 검사에서 `None of the overloads for function that accept 2 arguments are compatible.`로 막힙니다 — 그런 연산은 `state:Compute`로 직접 쓰십시오. 값 타입을 가리지 않는 것은 `Not`·`Alternative`·`Indexed` 셋입니다.
  ```

  고친 뒤: 

  ```text
  **부호 있는 0과 무한대.** `0`과 `-0`처럼 값이 같은 두 수 사이에서는 앞 피연산자(대상 쪽)가 남습니다 — 대상이 `0`이고 인자가 `-0`이면 `Min`은 `0`, 대상이 `-0`이고 인자가 `0`이면 `-0`이고, 대상 `-0`에 `Clamp(0, 1)`을 걸면 `-0`입니다. `Sum`/`Product`는 결과가 `NaN`이 되는 것(`inf`와 `-inf`의 합, `0`과 `inf`의 곱)을 막지 않습니다.

  **산술·비트 연산자는 숫자 전용입니다.** `Sum`/`Product`/`Min`/`Max`/`Clamp`와 `Band`~`Shr`는 인자뿐 아니라 **`:Apply`를 받는 State의 값도** 숫자여야 합니다. `UDim2`나 `Color3` 같은 타입에 쓰면 타입 검사에서 `None of the overloads for function that accept 2 arguments are compatible.`로 막힙니다 — 그런 연산은 `state:Compute`로 직접 쓰십시오. 값 타입을 가리지 않는 것은 `Not`·`Alternative`·`Indexed` 셋입니다.
  ```
