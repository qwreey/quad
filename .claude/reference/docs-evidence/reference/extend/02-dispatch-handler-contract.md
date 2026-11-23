---
format: 1
title: docs/reference/extend/02-dispatch-handler-contract.md — 걷어 낸 근거 기록
description: docs/reference/extend/02-dispatch-handler-contract.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/reference/extend/02-dispatch-handler-contract.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 그 줄의 원문(그대로), 고친 뒤의 줄(줄째 지웠으면 "(줄 지움)").

- 절: ## retractor

  원문:

  ```text
  같은 핸들러가 같은 자리를 계속 맡을 때는 아래 층을 건드리지 않습니다 — 앉아 있던 retractor에게 새 값을 넘겨 자기 전이를 하게 한 뒤, 그 한 층만 새 retractor로 교체합니다(그래서 **위임하는 래퍼는 어느 분기에서도 반드시 다시 위임해야 합니다** — 한 번 위임했다가 이번엔 위임하지 않기로 하면 깊은 층은 최종 철거까지 살아 남아 옛 값에 대한 구독과 부작용이 계속 돕니다(고아 — 버그). 그 층을 정말 걷어내야 하면 `q.Dispatch.retractFrom(inst, k, index + 1)`을 직접 부르세요; 내장 래퍼는 늘 위임하므로 해당 없음 — [2026-09-27 mock 실측]). 핸들러가 **바뀌면** 그 층과 그 아래를 전부 무르고(깊은 쪽부터) 새로 설치합니다.
  ```

  고친 뒤: 

  ```text
  같은 핸들러가 같은 자리를 계속 맡을 때는 아래 층을 건드리지 않습니다 — 앉아 있던 retractor에게 새 값을 넘겨 자기 전이를 하게 한 뒤, 그 한 층만 새 retractor로 교체합니다(그래서 **위임하는 래퍼는 어느 분기에서도 반드시 다시 위임해야 합니다** — 한 번 위임했다가 이번엔 위임하지 않기로 하면 깊은 층은 최종 철거까지 살아 남아 옛 값에 대한 구독과 부작용이 계속 돕니다(고아 — 버그). 그 층을 정말 걷어내야 하면 `q.Dispatch.retractFrom(inst, k, index + 1)`을 직접 부르세요; 내장 래퍼는 늘 위임하므로 해당 없음). 핸들러가 **바뀌면** 그 층과 그 아래를 전부 무르고(깊은 쪽부터) 새로 설치합니다.
  ```

- 절: ## 우선순위 밴드

  원문:

  ```text
  **동률에는 정의된 순서가 없습니다** — 같은 등록 순서면 매번 같지만(정렬이 결정적) 등록 순서가 이기는 것도 아니고, 무관한 priority의 핸들러가 하나 더 등록될 때마다 기존 동률의 순서가 다시 섞일 수 있습니다(나중에 붙은 플러그인 하나가 기존 두 핸들러의 승자를 조용히 바꿀 수 있음 — [2026-09-27 mock 실측]). `q.debug`가 참이면 등록 시점에 진단 줄이 출력됩니다(둘째 핸들러가 등록되는 순간 첫 동률 상대 하나만 — 이후 재배열은 알리지 않고, 등록 뒤에 켜면 0줄)(같은 버킷을 두고 경쟁할 수 있는 핸들러들 사이에서만 — 서로 다른 `keyType`을 선언한 둘은 애초에 같은 버킷에 없으므로 동률로 치지 않습니다). `debugOnly` 핸들러는 평소 핸들러와 따로 정렬되고 debug 스캔에서만 안정 병합되므로(동률이면 `debugOnly` 쪽이 먼저), 그것과의 동률은 debug에서만 의미가 있습니다.
  ```

  고친 뒤: 

  ```text
  **동률에는 정의된 순서가 없습니다** — 같은 등록 순서면 매번 같지만(정렬이 결정적) 등록 순서가 이기는 것도 아니고, 무관한 priority의 핸들러가 하나 더 등록될 때마다 기존 동률의 순서가 다시 섞일 수 있습니다(나중에 붙은 플러그인 하나가 기존 두 핸들러의 승자를 조용히 바꿀 수 있음). `q.debug`가 참이면 등록 시점에 진단 줄이 출력됩니다(둘째 핸들러가 등록되는 순간 첫 동률 상대 하나만 — 이후 재배열은 알리지 않고, 등록 뒤에 켜면 0줄)(같은 버킷을 두고 경쟁할 수 있는 핸들러들 사이에서만 — 서로 다른 `keyType`을 선언한 둘은 애초에 같은 버킷에 없으므로 동률로 치지 않습니다). `debugOnly` 핸들러는 평소 핸들러와 따로 정렬되고 debug 스캔에서만 안정 병합되므로(동률이면 `debugOnly` 쪽이 먼저), 그것과의 동률은 debug에서만 의미가 있습니다.
  ```

- 절: ## `q.Dispatch.listHandlers()`

  원문:

  ```text
  **반환** — 등록된 핸들러 전부를 우선순위 순으로 담은 **사본**(`table.clone`). `debugOnly` 핸들러도 `q.debug`와 무관하게 늘 들어 있습니다(각 항목의 `debugOnly` 필드로 가릴 수 있음). **[2026-09-26 기준]** 사본인 건 그 배열뿐입니다 — 안의 핸들러 테이블은 레지스트리에 실제로 앉은 항목 그 자체입니다. 읽기만 하세요: 예를 들어 돌려받은 항목의 `isHandlable`을 갈아 끼우면 그 자리에서 레지스트리의 핸들러가 바뀌고, 이후 그 우선순위로 오는 모든 매치에 영향을 줍니다(`q.Dispatch.getHandler` 사본도 같습니다).
  ```

  고친 뒤: 

  ```text
  **반환** — 등록된 핸들러 전부를 우선순위 순으로 담은 **사본**(`table.clone`). `debugOnly` 핸들러도 `q.debug`와 무관하게 늘 들어 있습니다(각 항목의 `debugOnly` 필드로 가릴 수 있음). 사본인 건 그 배열뿐입니다 — 안의 핸들러 테이블은 레지스트리에 실제로 앉은 항목 그 자체입니다. 읽기만 하세요: 예를 들어 돌려받은 항목의 `isHandlable`을 갈아 끼우면 그 자리에서 레지스트리의 핸들러가 바뀌고, 이후 그 우선순위로 오는 모든 매치에 영향을 줍니다(`q.Dispatch.getHandler` 사본도 같습니다).
  ```

- 절: ## `q.Dispatch.getHandler(inst, key, value)`

  원문:

  ```text
  인자 자체가 틀리면(`inst`가 `nil`, `key`가 `nil`) 매치 실패와는 다른 층 — `process`/`retractFrom`과 같은 검사(`checkInst`/`checkKey`)로 그 자리에서 즉시 던집니다(`Quad0072`/`Quad0074`). `getHandler`는 `process`/`retractFrom` 앞에 서는 다른 진입점이 없어, 이 검사가 없으면 `nil`/`nil` 인자가 그대로 `isHandlable`에 들어가 잎 모듈(예: quad-roblox의 `Reflection`)의 raw VM 에러가 됩니다. **[2026-09-26 기준]** `inst`가 `nil`이 아니지만 그 백엔드의 Instance 모양이 아닌 값(예: 빈 테이블)은 이 검사를 통과합니다 — 그 경우 `isHandlable`이 여전히 잎 모듈 에러를 낼 수 있고, `q.Dispatch`는 백엔드 무관 설계라 여기서 인스턴스 모양을 검증하지 않습니다.
  ```

  고친 뒤: 

  ```text
  인자 자체가 틀리면(`inst`가 `nil`, `key`가 `nil`) 매치 실패와는 다른 층 — `process`/`retractFrom`과 같은 검사(`checkInst`/`checkKey`)로 그 자리에서 즉시 던집니다(`Quad0072`/`Quad0074`). `getHandler`는 `process`/`retractFrom` 앞에 서는 다른 진입점이 없어, 이 검사가 없으면 `nil`/`nil` 인자가 그대로 `isHandlable`에 들어가 잎 모듈(예: quad-roblox의 `Reflection`)의 raw VM 에러가 됩니다. `inst`가 `nil`이 아니지만 그 백엔드의 Instance 모양이 아닌 값(예: 빈 테이블)은 이 검사를 통과합니다 — 그 경우 `isHandlable`이 여전히 잎 모듈 에러를 낼 수 있고, `q.Dispatch`는 백엔드 무관 설계라 여기서 인스턴스 모양을 검증하지 않습니다.
  ```

- 절: ## `q.Dispatch.drive(inst, flattened)`

  원문:

  ```text
  **동작** — props 테이블 하나를 요소에 통째로 적용하는 파이프라인입니다. 백엔드의 생성 경로(`q.Elem "Class" { ... }`)와 `Claim`이 같은 함수를 부릅니다. 이미 `q.Elem`이 만든 요소에 **다시** `drive(inst, { a, b })`를 부르면 숫자 키 자리 1, 2, …를 다시 처리합니다 — 거기 앉아 있던 것은 파괴가 아니라 **철거**됩니다(Effect는 그 자리에서 `cleanup(false)`, `OnDestroyed`는 조용히 풀려 영영 안 불림; 위 자리 교체 규칙 그대로 — [2026-09-27 mock 실측]). 자식을 덧붙이려면 처음부터 선언한 Slot에 `Add`하세요. 순서:
  ```

  고친 뒤: 

  ```text
  **동작** — props 테이블 하나를 요소에 통째로 적용하는 파이프라인입니다. 백엔드의 생성 경로(`q.Elem "Class" { ... }`)와 `Claim`이 같은 함수를 부릅니다. 이미 `q.Elem`이 만든 요소에 **다시** `drive(inst, { a, b })`를 부르면 숫자 키 자리 1, 2, …를 다시 처리합니다 — 거기 앉아 있던 것은 파괴가 아니라 **철거**됩니다(Effect는 그 자리에서 `cleanup(false)`, `OnDestroyed`는 조용히 풀려 영영 안 불림; 위 자리 교체 규칙 그대로). 자식을 덧붙이려면 처음부터 선언한 Slot에 `Add`하세요. 순서:
  ```

- 절: ## `q.Bookkeeping.setLength(ownerKey, i, len, anchor, element)`

  원문:

  ```text
  | `element` | `any?` | 이 자리에 놓인 요소 — 나중에 자리를 되짚기 위한 역맵에 기록됩니다. **한 요소는 한 owner에서 한 자리에만** 놓입니다 — 같은 요소를 두 자리에 넘기면 역맵이 마지막 자리만 기억해 앞 자리 길이 변경이 캐시를 무효화하지 못합니다(계약 위반, 정의되지 않은 동작 — [2026-09-27 mock 실측 — 관측, 계약 아님]) |

  **동작** — 자리 `i`의 길이를 등록합니다. `len`이 `State`면 그 상태를 구독해 값이 바뀔 때마다 뒤 자리들의 오프셋을 다시 계산하고, 상수면 같은 게이트를 한 번 통과합니다. 등록은 그 자리 **뒤** 자리들의 캐시만 무효화합니다 — 자리 `i` 자신의 오프셋은 앞 자리들의 합이라 바뀌지 않습니다.
  ```

  고친 뒤: 

  ```text
  | `element` | `any?` | 이 자리에 놓인 요소 — 나중에 자리를 되짚기 위한 역맵에 기록됩니다. **한 요소는 한 owner에서 한 자리에만** 놓입니다 — 같은 요소를 두 자리에 넘기면 역맵이 마지막 자리만 기억해 앞 자리 길이 변경이 캐시를 무효화하지 못합니다(계약 위반, 정의되지 않은 동작; 관측 — 계약 아님) |

  **동작** — 자리 `i`의 길이를 등록합니다. `len`이 `State`면 그 상태를 구독해 값이 바뀔 때마다 뒤 자리들의 오프셋을 다시 계산하고, 상수면 같은 게이트를 한 번 통과합니다. 등록은 그 자리 **뒤** 자리들의 캐시만 무효화합니다 — 자리 `i` 자신의 오프셋은 앞 자리들의 합이라 바뀌지 않습니다.
  ```

- 절: ## 예제 — 커스텀 값 타입 하나 붙이기

  원문:

  ```text
  이제 어떤 요소의 `"Note"` 자리에 `LogValue("hello")`가 놓이면 `mount Note = hello`가 찍힙니다. 같은 자리에 `LogValue("world")`가 오면 `unmount Note (retracting = false)` → `mount Note = world` 순으로, 그 자리가 `q.Dispatch.retractFrom`으로 철거되면 `unmount Note (retracting = true)`로 끝납니다(요소 `Destroy`는 retractor를 부르지 않고(아래), State가 `q.None`을 발행하면 `unmount (retracting = true)` 뒤에 이 예제의 `isHandlable`이 nil을 거부해 `Quad0076`이 납니다 — 165행의 nil 규칙 그대로; [2026-09-27 mock 실측]).

  숫자 키 자리를 맡는 핸들러라면 `process` 안에서 자리 등록을 반드시 해야 합니다 — 물리 요소를 하나 놓았다면 `q.Bookkeeping.claimOwnerAt(value, inst, key)`로 자리를 잡은 뒤 `q.Bookkeeping.setOffsetSource(inst, key, 오프셋소스)` 다음 `q.Bookkeeping.setLength(inst, key, 1)`(retractor에서는 `setEmpty` 뒤 `releaseOwner(value, inst)`), 아무것도 놓지 않았다면 `q.Bookkeeping.setEmpty(inst, key)`.
  ```

  고친 뒤: 

  ```text
  이제 어떤 요소의 `"Note"` 자리에 `LogValue("hello")`가 놓이면 `mount Note = hello`가 찍힙니다. 같은 자리에 `LogValue("world")`가 오면 `unmount Note (retracting = false)` → `mount Note = world` 순으로, 그 자리가 `q.Dispatch.retractFrom`으로 철거되면 `unmount Note (retracting = true)`로 끝납니다(요소 `Destroy`는 retractor를 부르지 않고(아래), State가 `q.None`을 발행하면 `unmount (retracting = true)` 뒤에 이 예제의 `isHandlable`이 nil을 거부해 `Quad0076`이 납니다 — 165행의 nil 규칙 그대로).

  숫자 키 자리를 맡는 핸들러라면 `process` 안에서 자리 등록을 반드시 해야 합니다 — 물리 요소를 하나 놓았다면 `q.Bookkeeping.claimOwnerAt(value, inst, key)`로 자리를 잡은 뒤 `q.Bookkeeping.setOffsetSource(inst, key, 오프셋소스)` 다음 `q.Bookkeeping.setLength(inst, key, 1)`(retractor에서는 `setEmpty` 뒤 `releaseOwner(value, inst)`), 아무것도 놓지 않았다면 `q.Bookkeeping.setEmpty(inst, key)`.
  ```

- 절: ## 한계와 주의

  원문:

  ```text
  - **`process`가 던지면 그 자리의 정리는 되돌릴 수 없습니다.** 엔진은 `process`를 `pcall`로 감싸지 않습니다(핫 패스이고, quad는 예외 이후의 부기 정합성을 보장하지 않습니다). 그 자리의 슬롯은 no-op 표식을 단 채 남고, 명시적 철거로도 복구되지 않습니다. **retractor가 던지면** 더 나쁩니다 — 슬롯이 비워지지 않아 그 키의 철거와 다른 핸들러로의 교체가 매번 같은 retractor를 다시 불러 다시 던지고, 위임한 얕은 층은 영영 철거되지 않습니다([2026-09-27 mock 실측 — 관측, 계약 아님] — 정의되지 않은 동작). **retractor 안에서 같은 `(inst, key)`에 `retractFrom`을 다시 부르는 것**(간접 재진입)도 정의되지 않은 동작입니다 — 체인 배열에 구멍이 생겨 `Quad0071`이 납니다.
  ```

  고친 뒤: 

  ```text
  - **`process`가 던지면 그 자리의 정리는 되돌릴 수 없습니다.** 엔진은 `process`를 `pcall`로 감싸지 않습니다(핫 패스이고, quad는 예외 이후의 부기 정합성을 보장하지 않습니다). 그 자리의 슬롯은 no-op 표식을 단 채 남고, 명시적 철거로도 복구되지 않습니다. **retractor가 던지면** 더 나쁩니다 — 슬롯이 비워지지 않아 그 키의 철거와 다른 핸들러로의 교체가 매번 같은 retractor를 다시 불러 다시 던지고, 위임한 얕은 층은 영영 철거되지 않습니다(정의되지 않은 동작; 관측 — 계약 아님). **retractor 안에서 같은 `(inst, key)`에 `retractFrom`을 다시 부르는 것**(간접 재진입)도 정의되지 않은 동작입니다 — 체인 배열에 구멍이 생겨 `Quad0071`이 납니다.
  ```

- 절: ## 한계와 주의

  원문:

  ```text
  - **이미 파괴된 인스턴스에 공개 `q.Dispatch.process`/`drive`를 직접 부르는 것은 정의되지 않은 동작입니다.** 입구에 생존 검사가 없어 핸들러가 전부 조용히 "성공"합니다 — `Event`는 영영 `Connected`로 남는 연결을 만들고, `OnChange`는 연결하고, 프로퍼티는 값을 쓰고, 숏핸드 키(`UICorner` 등)는 파괴된 부모 아래 새 관리 자식을 만듭니다([2026-09-27 mock 실측 — 관측, 계약 아님]). 사용자 코드는 이 경로에 닿지 않습니다 — 인스턴스가 죽으면 그 자리의 구독이 수명과 함께 풀려 이후 `Set`이 아무것도 건드리지 않습니다. 노출되는 건 확장 작성자가 이 함수들을 직접 부를 때뿐이니, 부르기 전에 인스턴스가 살아 있는지는 호출하는 쪽이 확인하세요.
  ```

  고친 뒤: 

  ```text
  - **이미 파괴된 인스턴스에 공개 `q.Dispatch.process`/`drive`를 직접 부르는 것은 정의되지 않은 동작입니다.** 입구에 생존 검사가 없어 핸들러가 전부 조용히 "성공"합니다 — `Event`는 영영 `Connected`로 남는 연결을 만들고, `OnChange`는 연결하고, 프로퍼티는 값을 쓰고, 숏핸드 키(`UICorner` 등)는 파괴된 부모 아래 새 관리 자식을 만듭니다(관측 — 계약 아님). 사용자 코드는 이 경로에 닿지 않습니다 — 인스턴스가 죽으면 그 자리의 구독이 수명과 함께 풀려 이후 `Set`이 아무것도 건드리지 않습니다. 노출되는 건 확장 작성자가 이 함수들을 직접 부를 때뿐이니, 부르기 전에 인스턴스가 살아 있는지는 호출하는 쪽이 확인하세요.
  ```
