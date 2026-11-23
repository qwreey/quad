---
format: 1
title: docs/reference/extend/01-backend-provider-contract.md — 걷어 낸 근거 기록
description: docs/reference/extend/01-backend-provider-contract.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/reference/extend/01-backend-provider-contract.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 그 줄의 원문(그대로), 고친 뒤의 줄(줄째 지웠으면 "(줄 지움)").

- 절: ## 4. 생명주기 hold op

  원문:

  ```text
  - **`holdLifetime(inst, value)`** — `value`를 `inst`의 강참조 홀더에 넣고(`inst`가 사는 동안 `value`가 GC되지 않게), `value` 쪽에는 자기 생존 판정 근거를 약참조로 남깁니다. 이것이 **커밋**입니다. quad-base는 자기 게이트(nil, `canBound`, 값의 바인드 전 훅)를 전부 통과시킨 뒤에야 이걸 부르고, 이게 돌아오면 값의 커밋 뒤 훅(`Observer`의 따라잡기, `Effect`의 `onDestroying` 연결)을 돌립니다. `inst`가 이 백엔드의 quad 소유 요소가 아니면 **아무것도 쓰지 않고 던지세요** — quad-roblox 문구는 `Quad0226 bindLifetime: this Instance is not claimed by quad …`(Instance가 아닌 키면 `owner must be an Instance claimed by quad (got {typeof(inst)})`)입니다(접두는 사용자가 부른 프리미티브 이름 `bindLifetime:`으로 — 사용자는 `holdLifetime`을 모릅니다). 순서 하나: quad-base의 값 쪽 게이트(nil, `canBound`)가 이 인스턴스 게이트보다 **먼저** 돕니다 — 이미 다른 곳에 묶인 값을 미claim 인스턴스에 넣으면 "already bound"가 납니다. mock도 같은 게이트를 가집니다(`Instance.new`는 태어날 때 claim된 것으로 두고 `Instance.foreign`만 미claim — **[2026-09-27]** 예전엔 여기서 lazy claim을 해 미claim 호스트가 조용히 통과했습니다). 파괴된 인스턴스를 `isClaimed`처럼 즉시 거부하지는 **마세요** — GC 전에 다시 claim된 시체가 영원히 살아 있는 gcconn을 얻는 구멍이 있어, 여기서는 셋업 유무만 봅니다.
  ```

  고친 뒤: 

  ```text
  - **`holdLifetime(inst, value)`** — `value`를 `inst`의 강참조 홀더에 넣고(`inst`가 사는 동안 `value`가 GC되지 않게), `value` 쪽에는 자기 생존 판정 근거를 약참조로 남깁니다. 이것이 **커밋**입니다. quad-base는 자기 게이트(nil, `canBound`, 값의 바인드 전 훅)를 전부 통과시킨 뒤에야 이걸 부르고, 이게 돌아오면 값의 커밋 뒤 훅(`Observer`의 따라잡기, `Effect`의 `onDestroying` 연결)을 돌립니다. `inst`가 이 백엔드의 quad 소유 요소가 아니면 **아무것도 쓰지 않고 던지세요** — quad-roblox 문구는 `Quad0226 bindLifetime: this Instance is not claimed by quad …`(Instance가 아닌 키면 `owner must be an Instance claimed by quad (got {typeof(inst)})`)입니다(접두는 사용자가 부른 프리미티브 이름 `bindLifetime:`으로 — 사용자는 `holdLifetime`을 모릅니다). 순서 하나: quad-base의 값 쪽 게이트(nil, `canBound`)가 이 인스턴스 게이트보다 **먼저** 돕니다 — 이미 다른 곳에 묶인 값을 미claim 인스턴스에 넣으면 "already bound"가 납니다. mock도 같은 게이트를 가집니다(`Instance.new`는 태어날 때 claim된 것으로 두고 `Instance.foreign`만 미claim). 파괴된 인스턴스를 `isClaimed`처럼 즉시 거부하지는 **마세요** — GC 전에 다시 claim된 시체가 영원히 살아 있는 gcconn을 얻는 구멍이 있어, 여기서는 셋업 유무만 봅니다.
  ```

- 절: ## 6. 프로바이더 설치와 1슬롯 identity 락

  원문:

  ```text
   락은 프로바이더가 아니라 `UseProvider` 안에 있으므로, 프로바이더 작성자가 가드를 빠뜨려도 **바깥에서 두 번 부르는 것**은 구조적으로 막힙니다. 막지 않는 것 둘(둘 다 정의되지 않은 동작 — 아래 결과는 관측, 계약 아님; [2026-09-27 mock 관측]): (1) 프로바이더 **본문 안에서** `q:UseProvider(다른 것)`을 부르면 슬롯이 아직 비어 있어 둘이 다 병합되고 슬롯엔 바깥 것만 남습니다 — "roblox + 사내 확장"을 한 프로바이더로 감싸려면 `UseProvider`를 안에서 부르지 말고 확장을 `AddPlugin`으로 얹으세요(자기 자신을 다시 부르면 상한 없이 재귀합니다); (2) 설치 함수는 **yield하지 마세요** — 표시는 성공 뒤에 남으므로 yield 중 다른 스레드가 같은 함수로 `UseProvider`/`AddPlugin`을 부르면 본문이 두 번 돌고 핸들러가 두 번 등록됩니다(quad-roblox 자체엔 yield가 없습니다). `AddPlugin`은 같은 병합을 하되 락이 없습니다 — 백엔드 팩토리를 `AddPlugin`으로 넘기는 것은 지원 대상이 아닙니다.
  ```

  고친 뒤: 

  ```text
   락은 프로바이더가 아니라 `UseProvider` 안에 있으므로, 프로바이더 작성자가 가드를 빠뜨려도 **바깥에서 두 번 부르는 것**은 구조적으로 막힙니다. 막지 않는 것 둘(둘 다 정의되지 않은 동작 — 아래 결과는 관측, 계약 아님): (1) 프로바이더 **본문 안에서** `q:UseProvider(다른 것)`을 부르면 슬롯이 아직 비어 있어 둘이 다 병합되고 슬롯엔 바깥 것만 남습니다 — "roblox + 사내 확장"을 한 프로바이더로 감싸려면 `UseProvider`를 안에서 부르지 말고 확장을 `AddPlugin`으로 얹으세요(자기 자신을 다시 부르면 상한 없이 재귀합니다); (2) 설치 함수는 **yield하지 마세요** — 표시는 성공 뒤에 남으므로 yield 중 다른 스레드가 같은 함수로 `UseProvider`/`AddPlugin`을 부르면 본문이 두 번 돌고 핸들러가 두 번 등록됩니다(quad-roblox 자체엔 yield가 없습니다). `AddPlugin`은 같은 병합을 하되 락이 없습니다 — 백엔드 팩토리를 `AddPlugin`으로 넘기는 것은 지원 대상이 아닙니다.
  ```
