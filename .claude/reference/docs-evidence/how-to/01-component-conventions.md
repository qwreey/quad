---
format: 1
title: docs/how-to/01-component-conventions.md — 걷어 낸 근거 기록
description: docs/how-to/01-component-conventions.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/how-to/01-component-conventions.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 그 줄의 원문(그대로), 고친 뒤의 줄(줄째 지웠으면 "(줄 지움)").

- 절: ## 4. 자식을 받는 컴포넌트에 타입 붙이기

  원문:

  ```text
  옵셔널(`?`) 자리에 **전체형** `Slot<T>`/`Modifier<C>`/`Ref<T>`를 적으면 신 솔버가 타입 인자를 검사하지 않습니다 — `read Children: q.Slot<Instance>?`에 `q.Slot<<TextLabel>>()`처럼 다른 `T`의 값을 넘겨도 타입 검사가 통과합니다. 위처럼 마커(`SlotMarker<T>`·`ModifierInto<C>`·`RefInMarker<T>`)로 받으면 옵셔널 자리에서도 검사됩니다(luau-lsp 1.70.1 [2026-11-08 실측]). Luau 쪽 한계이고 런타임 가드는 그대로 돕니다(엔진에 안 맞는 값을 실제로 넣으면 그때 에러가 납니다).
  ```

  고친 뒤: 

  ```text
  옵셔널(`?`) 자리에 **전체형** `Slot<T>`/`Modifier<C>`/`Ref<T>`를 적으면 신 솔버가 타입 인자를 검사하지 않습니다 — `read Children: q.Slot<Instance>?`에 `q.Slot<<TextLabel>>()`처럼 다른 `T`의 값을 넘겨도 타입 검사가 통과합니다. 위처럼 마커(`SlotMarker<T>`·`ModifierInto<C>`·`RefInMarker<T>`)로 받으면 옵셔널 자리에서도 검사됩니다(luau-lsp 1.70.1 기준). Luau 쪽 한계이고 런타임 가드는 그대로 돕니다(엔진에 안 맞는 값을 실제로 넣으면 그때 에러가 납니다).
  ```

- 절: ## 4. 자식을 받는 컴포넌트에 타입 붙이기

  원문:

  ```text
  <!-- 근거: 2026-09-26 신 솔버 실측(저장소 내부 기록) -->
  ```

  고친 뒤: (줄 지움)

- 절: ### 자식 **배열**을 그대로 넘기지 않는 이유

  원문:

  ```text
  <!-- 근거: 2026-09-11 mock 실측(저장소 내부 기록) — 자식 3; strict 실측 exit 0 -->
  ```

  고친 뒤: (줄 지움)

- 절: ## 6. 재사용 로직 추출: Hook 규칙의 족쇄가 없는 팩토리

  원문:

  ```text
  Getting Started의 예제들은 Roblox 기본 모드(`--!nonstrict`)를 가정합니다. `--!strict`로 쓸 때 손이 더 가는 자리는 둘입니다 — **콜백 파라미터**(위 예제의 `q.StateData<number>`처럼 `:Compute`/`:Observer`의 파라미터에 주석)와 **파생 노드를 만드는 줄의 결과 타입**(`local isEven: q.State<boolean> = ...`). 이 둘은 진단을 없애기보다 **무검사 구멍을 막기** 위한 것입니다(주석 없는 `:Compute` 결과는 어떤 타입이든 받아 `Text`에 숫자를 넣어도 진단이 없습니다). 진단을 실제로 없애는 데 자주 필요한 것은 따로 있습니다 — props 테이블 타입(§4), `q.Slot<<Instance>>`와 `:List` 람다의 `ctx` 타입·반환 팩·keyFn 파라미터 타입([08 §7](./08-migrating-from-v1.md)), Store/Settings 열쇠 타입, `ref:Unwrap()`([2026-09-27 실측]). 자세한 캐비엇은 [레퍼런스: `State`](../reference/core/03-state.md)에 있습니다. `--!strict`에서 실제로 뜨는 진단과 그 처방을 한 표로 모은 것은 [08. quad v1에서 v2로 옮기기](./08-migrating-from-v1.md) §7에 있습니다 — 표지는 이관 문서지만 항목 대부분은 v1 고유가 아니라 quad 일반 진단입니다.
  ```

  고친 뒤: 

  ```text
  Getting Started의 예제들은 Roblox 기본 모드(`--!nonstrict`)를 가정합니다. `--!strict`로 쓸 때 손이 더 가는 자리는 둘입니다 — **콜백 파라미터**(위 예제의 `q.StateData<number>`처럼 `:Compute`/`:Observer`의 파라미터에 주석)와 **파생 노드를 만드는 줄의 결과 타입**(`local isEven: q.State<boolean> = ...`). 이 둘은 진단을 없애기보다 **무검사 구멍을 막기** 위한 것입니다(주석 없는 `:Compute` 결과는 어떤 타입이든 받아 `Text`에 숫자를 넣어도 진단이 없습니다). 진단을 실제로 없애는 데 자주 필요한 것은 따로 있습니다 — props 테이블 타입(§4), `q.Slot<<Instance>>`와 `:List` 람다의 `ctx` 타입·반환 팩·keyFn 파라미터 타입([08 §7](./08-migrating-from-v1.md)), Store/Settings 열쇠 타입, `ref:Unwrap()`. 자세한 캐비엇은 [레퍼런스: `State`](../reference/core/03-state.md)에 있습니다. `--!strict`에서 실제로 뜨는 진단과 그 처방을 한 표로 모은 것은 [08. quad v1에서 v2로 옮기기](./08-migrating-from-v1.md) §7에 있습니다 — 표지는 이관 문서지만 항목 대부분은 v1 고유가 아니라 quad 일반 진단입니다.
  ```

- 절: ### 값이든 State든 받는 prop — 본문에서 State 하나로

  원문:

  ```text
  헬퍼를 `T` 하나로 묶은 제네릭 판(`asState<T>(v: T | StateMarker<T>)`)은 만들지 마세요. State를 넘기는 호출에서 신 솔버가 그 State 자체를 `T`로 잡아(`T = State<number>`), 결과를 `q.State<number>`로 받는 줄이 타입 에러가 납니다 — 바로 아래 절의 제네릭 추론 문제와 같은 뿌리입니다([2026-10-20 실측, luau-lsp 1.70.1]). 리터럴을 가르는 `type(v)` 검사도 타입마다 다릅니다. 그래서 쓰는 타입마다 하나씩 두는 것이 정본입니다(쓰는 타입은 몇 안 됩니다 — 불린·숫자·문자열 정도).
  ```

  고친 뒤: 

  ```text
  헬퍼를 `T` 하나로 묶은 제네릭 판(`asState<T>(v: T | StateMarker<T>)`)은 만들지 마세요. State를 넘기는 호출에서 신 솔버가 그 State 자체를 `T`로 잡아(`T = State<number>`), 결과를 `q.State<number>`로 받는 줄이 타입 에러가 납니다 — 바로 아래 절의 제네릭 추론 문제와 같은 뿌리입니다(luau-lsp 1.70.1 기준). 리터럴을 가르는 `type(v)` 검사도 타입마다 다릅니다. 그래서 쓰는 타입마다 하나씩 두는 것이 정본입니다(쓰는 타입은 몇 안 됩니다 — 불린·숫자·문자열 정도).
  ```

- 절: ### 제네릭 컴포넌트의 타입 — 라이브러리 저자를 위한 레시피(`--!strict`)

  원문:

  ```text
  - **props 자리에 인라인으로 쓴 `:Compute`** — `q.Elem "TextLabel" { Text = n:Compute(function(self) … end) }`처럼 다른 호출에 넘기는 테이블 안에 콜백을 바로 쓰면, 콜백 안은 검사되지만 **돌려주는 값의 타입이 `Text`와 대조되지 않습니다**(숫자를 돌려줘도 조용합니다 — [2026-11-08 기준, luau-lsp 1.70.1]). 결과를 `local label: q.State<string> = n:Compute(…)`처럼 주석 단 지역 변수로 먼저 빼세요.
  ```

  고친 뒤: 

  ```text
  - **props 자리에 인라인으로 쓴 `:Compute`** — `q.Elem "TextLabel" { Text = n:Compute(function(self) … end) }`처럼 다른 호출에 넘기는 테이블 안에 콜백을 바로 쓰면, 콜백 안은 검사되지만 **돌려주는 값의 타입이 `Text`와 대조되지 않습니다**(숫자를 돌려줘도 조용합니다 — luau-lsp 1.70.1 기준). 결과를 `local label: q.State<string> = n:Compute(…)`처럼 주석 단 지역 변수로 먼저 빼세요.
  ```

- 절: ### 제네릭 컴포넌트의 타입 — 라이브러리 저자를 위한 레시피(`--!strict`)

  원문:

  ```text
  - **자식 배열 안에 인라인으로 쓴 콜백** — `q.Elem "Frame" { q.PreRef(nil :: Frame?):Callback(function(inst) … end) }`나 `count:Observer(function(t) … end)`는 [2026-11-08 기준, luau-lsp 1.70.1] 매개변수 타입이 추론되어 주석 없이도 검사됩니다. 예전 체커에서는 `unknown`으로 굳었으니, 그런 환경이면 `function(inst: Frame?)`, `function(t: q.StateData<number>)`처럼 적으세요.
  ```

  고친 뒤: 

  ```text
  - **자식 배열 안에 인라인으로 쓴 콜백** — `q.Elem "Frame" { q.PreRef(nil :: Frame?):Callback(function(inst) … end) }`나 `count:Observer(function(t) … end)`는 luau-lsp 1.70.1 기준으로 매개변수 타입이 추론되어 주석 없이도 검사됩니다. 예전 체커에서는 `unknown`으로 굳었으니, 그런 환경이면 `function(inst: Frame?)`, `function(t: q.StateData<number>)`처럼 적으세요.
  ```

- 절: ### 제네릭 컴포넌트의 타입 — 라이브러리 저자를 위한 레시피(`--!strict`)

  원문:

  ```text
  <!-- 근거: 2026-10-06 신 솔버 실측(저장소 내부 기록) — 위 두 컴포넌트와 사용 줄, 인라인 Compute·PreRef:Callback 주석형 통과, Option = 1 줄은 거부 -->
  ```

  고친 뒤: (줄 지움)
