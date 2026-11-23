---
format: 1
title: docs/reference/roblox/03-modifier-spread.md — 걷어 낸 근거 기록
description: docs/reference/roblox/03-modifier-spread.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/reference/roblox/03-modifier-spread.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 그 줄의 원문(그대로), 고친 뒤의 줄(줄째 지웠으면 "(줄 지움)").

- 절: ## `mod:<Field>(value)`

  원문:

  ```text
  없음), Tween 팔은 `Value`만 있는 뷰입니다. 타입 함수가 프로퍼티마다 만드는 표면에는 전체 `State<T>`·`Tween<T>` 타입을
  넣을 수 없어서입니다([2026-10-20 실측]). 3.3의 생성 타입은 전체형이었습니다. 다른 메소드가 필요하면 `q.isState(old)`로
  ```

  고친 뒤: 

  ```text
  없음), Tween 팔은 `Value`만 있는 뷰입니다. 타입 함수가 프로퍼티마다 만드는 표면에는 전체 `State<T>`·`Tween<T>` 타입을
  넣을 수 없어서입니다. 3.3의 생성 타입은 전체형이었습니다. 다른 메소드가 필요하면 `q.isState(old)`로
  ```

- 절: ## `mod:<Field>(value)`

  원문:

  ```text
  가드 `Quad0181`, `Ref`를 돌려주면 quad가 막지 못하는 정의되지 않은 동작입니다(관측, 계약 아님: 프로퍼티에 `Ref` 테이블이 쓰였습니다 —
  [2026-09-27 mock 실측]).

  ```
  Quad0057 Modifier: field "{key}" cannot hold a handler-layer value (Ref/Observer/Effect/Slot/Modifier/Spread/mapper descriptor)
  ```

  고친 뒤: 

  ```text
  가드 `Quad0181`, `Ref`를 돌려주면 quad가 막지 못하는 정의되지 않은 동작입니다(관측, 계약 아님: 프로퍼티에 `Ref` 테이블이 쓰였습니다 —
  ).

  ```
  Quad0057 Modifier: field "{key}" cannot hold a handler-layer value (Ref/Observer/Effect/Slot/Modifier/Spread/mapper descriptor)
  ```

- 절: ## `Modifier<C>` / `ModifierInto<C>` / `Spread<C>` / `SpreadInto<C>`

  원문:

  ```text
  `:As<Class>()`로 내려서 넘깁니다. [2026-10-20] 두 킷을 옮긴 실측에서 입력 자리에 메소드가 필요한 곳은 0곳이었습니다.
  ```

  고친 뒤: 

  ```text
  `:As<Class>()`로 내려서 넘깁니다.
  ```
