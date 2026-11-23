---
format: 1
title: docs/reference/core/03-state.md — 걷어 낸 근거 기록
description: docs/reference/core/03-state.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/reference/core/03-state.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 그 줄의 원문(그대로), 고친 뒤의 줄(줄째 지웠으면 "(줄 지움)").

- 절: ## `state:Compute(fn, ...deps)`

  원문:

  ```text
  <!-- 근거: 2026-09-27 mock 실측(저장소 내부 기록) -->
  ```

  고친 뒤: (줄 지움)

- 절: ## `state:Compute(fn, ...deps)`

  원문:

  ```text
  - 인자 검증: `Quad0187 State: Compute fn must be a function (got {typeof(fn)})` / `Quad0186 State: dep #{i + 1} is nil` / `Quad0183 State: dep #{i} is not a State/Source`. 번호는 **리시버가 1번**이라, 후행 의존성의 첫 자리가 `#2`입니다. 검사는 `nil`을 먼저 전부 보고 그다음 타입을 보므로 `a:Depend(5, nil)`은 `#2`가 아니라 `dep #3 is nil`을 냅니다(`Effect`는 자리 순서대로 한 번에 봅니다 — `q.Effect(fn, nil, 5)`는 `Quad0095 Effect: dep #1 is nil`, `q.Effect(fn, 5, nil)`은 `Quad0096 Effect: dep #1 is not a State/Source/Ref` — [2026-09-27 mock 실측]).

  **strict 캐비엇** — 반환이 `State<U>`로 온전히 추론되지 않는 자리가 있어, **파생 노드를 만드는 줄에는 결과 타입을 주석**하는 것이 이 코퍼스의 관례입니다. 또 `...deps`가 `...any`이므로 콜백 안에서 의존성 파라미터에 타입 주석을 다세요.
  ```

  고친 뒤: 

  ```text
  - 인자 검증: `Quad0187 State: Compute fn must be a function (got {typeof(fn)})` / `Quad0186 State: dep #{i + 1} is nil` / `Quad0183 State: dep #{i} is not a State/Source`. 번호는 **리시버가 1번**이라, 후행 의존성의 첫 자리가 `#2`입니다. 검사는 `nil`을 먼저 전부 보고 그다음 타입을 보므로 `a:Depend(5, nil)`은 `#2`가 아니라 `dep #3 is nil`을 냅니다(`Effect`는 자리 순서대로 한 번에 봅니다 — `q.Effect(fn, nil, 5)`는 `Quad0095 Effect: dep #1 is nil`, `q.Effect(fn, 5, nil)`은 `Quad0096 Effect: dep #1 is not a State/Source/Ref`).

  **strict 캐비엇** — 반환이 `State<U>`로 온전히 추론되지 않는 자리가 있어, **파생 노드를 만드는 줄에는 결과 타입을 주석**하는 것이 이 코퍼스의 관례입니다. 또 `...deps`가 `...any`이므로 콜백 안에서 의존성 파라미터에 타입 주석을 다세요.
  ```

- 절: ## `state:Gate(setup)`

  원문:

  ```text
  - 유보 중에 새로 만든 하류 `Observer`·`Effect`는 첫 실행에서 최신 값을 읽지만 유보된 통지는 받은 적이 없으므로, 게이트가 배치를 내려보낼 때 **같은 값으로 한 번 더** 돕니다(둘이 같습니다 — [2026-09-30 mock 실측]).
  - 게이트 위에 게이트를 얹을 수 있습니다. 위쪽 게이트가 내려보낸 배치는 참조로 들고 있지 않고 풀어서 자기 집합에 합칩니다.
  ```

  고친 뒤: 

  ```text
  - 유보 중에 새로 만든 하류 `Observer`·`Effect`는 첫 실행에서 최신 값을 읽지만 유보된 통지는 받은 적이 없으므로, 게이트가 배치를 내려보낼 때 **같은 값으로 한 번 더** 돕니다(둘이 같습니다).
  - 게이트 위에 게이트를 얹을 수 있습니다. 위쪽 게이트가 내려보낸 배치는 참조로 들고 있지 않고 풀어서 자기 집합에 합칩니다.
  ```

- 절: ## `q.Marker.toSource(m)`

  원문:

  ```text
  - **전체형 Source를 넘길 때**: `SourceMarker<T>` 타입의 prop은 `T`가 추론되지만, 전체형 `Source<T>` 변수를 `q.Marker.toSource(src)`에 바로 넘기면 [2026-11-08 기준, luau-lsp 1.70.1] `T` 추론이 실패합니다(`toState`·`toRef*`는 됩니다). 이미 Source를 쥐고 있으면 변환할 필요가 없으니 그대로 쓰고, 꼭 거쳐야 하면 `q.Marker.toSource<<T>>(src)`처럼 적으세요.
  ```

  고친 뒤: 

  ```text
  - **전체형 Source를 넘길 때**: `SourceMarker<T>` 타입의 prop은 `T`가 추론되지만, 전체형 `Source<T>` 변수를 `q.Marker.toSource(src)`에 바로 넘기면 luau-lsp 1.70.1 기준 `T` 추론이 실패합니다(`toState`·`toRef*`는 됩니다). 이미 Source를 쥐고 있으면 변환할 필요가 없으니 그대로 쓰고, 꼭 거쳐야 하면 `q.Marker.toSource<<T>>(src)`처럼 적으세요.
  ```
