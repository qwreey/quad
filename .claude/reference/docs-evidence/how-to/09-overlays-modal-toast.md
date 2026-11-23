---
format: 1
title: docs/how-to/09-overlays-modal-toast.md — 걷어 낸 근거 기록
description: docs/how-to/09-overlays-modal-toast.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/how-to/09-overlays-modal-toast.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 그 줄의 원문(그대로), 고친 뒤의 줄(줄째 지웠으면 "(줄 지움)").

- 절: ## 2. 열림을 상태로

  원문:

  ```text
  <!-- 근거: 2026-09-26 신 솔버 실측(저장소 내부 기록) -->
  ```

  고친 뒤: (줄 지움)

- 절: ## 2. 열림을 상태로

  원문:

  ```text
  <!-- mock 실측 2026-10-01: 열기 → 다시 열기(첫 모달 파괴·새 모달이 자리에) → 확인(닫힌 모달 파괴·자리 빔), Activated 안에서 자기 모달을 파괴해도 에러 없음 -->
  ```

  고친 뒤: (줄 지움)

- 절: ## 6. 화면을 다시 지어도 죽지 않는 기본 레이어

  원문:

  ```text
  <!-- mock 실측 2026-10-20: require 시점 레이어를 죽은 뒤 다시 넣으면 Quad0219; get()은 화면이 죽은 뒤 새 레이어를 주고, 옛 레이어의 닫기 함수는 에러 없이 no-op, 새 레이어에서 열고 닫기 정상, 부모만 nil이 된 레이어도 죽은 것으로 판정 -->
  ```

  고친 뒤: (줄 지움)

- 절: ## 7. 바깥을 누르면 닫기

  원문:

  ```text
  <!-- mock 실측 2026-10-20: 잡이의 Activated가 OnDismiss를 부름; 좌표 판정은 사각형 안 누름에 침묵·밖 누름에 close, 팝업 dispose 뒤 InputBegan 연결 수가 원래대로 -->
  ```

  고친 뒤: (줄 지움)

- 절: ## 8. Escape는 맨 위 하나만

  원문:

  ```text
  <!-- mock 실측 2026-10-20: 둘을 올리면 연결 하나, processed·TextBox 포커스 중 Escape 무시, Escape가 위에서부터 하나씩 닫고 Effect cleanup이 스택에서 내림, 비면 연결 끊김, 빈 dismiss를 올린 항목이 아래를 가림 -->
  ```

  고친 뒤: (줄 지움)

- 절: ## 2. 열림을 상태로

  원문:

  ```text
  `activeModal`을 다른 값으로 갈아 끼우면 **옛 인스턴스는 파괴되지 않고 트리에서 떼어지기만 합니다**([시작하기 11 §6](../getting-started/11-slot.md#6-하나만-갈아-끼우기--state를-자리에-놓기)) — 그래서 위 코드는 `:Set` 대신 [`:SetAndDispose`](../reference/core/02-source.md#sourcesetanddisposev)를 씁니다. 새 값을 앉혀 전파가 끝난 뒤 옛 값을 `q.dispose`로 파괴하므로, 닫을 때(`nil`)는 방금 닫힌 모달이, 하나가 떠 있는 동안 `openConfirmDialog`를 다시 부르면 먼저 떠 있던 모달이 정리됩니다(처음 열 때처럼 옛 값이 `nil`이면 지울 것이 없어 그냥 넘어갑니다). `:Set`만 쓰면 열 때마다 떼어진 모달이 하나씩 남습니다 — [2026-09-27 mock 실측]. 그래서 매번 새로 만드는 이 모양은 열 때마다 확실히 버릴 생각이 있을 때 씁니다.
  ```

  고친 뒤: 

  ```text
  `activeModal`을 다른 값으로 갈아 끼우면 **옛 인스턴스는 파괴되지 않고 트리에서 떼어지기만 합니다**([시작하기 11 §6](../getting-started/11-slot.md#6-하나만-갈아-끼우기--state를-자리에-놓기)) — 그래서 위 코드는 `:Set` 대신 [`:SetAndDispose`](../reference/core/02-source.md#sourcesetanddisposev)를 씁니다. 새 값을 앉혀 전파가 끝난 뒤 옛 값을 `q.dispose`로 파괴하므로, 닫을 때(`nil`)는 방금 닫힌 모달이, 하나가 떠 있는 동안 `openConfirmDialog`를 다시 부르면 먼저 떠 있던 모달이 정리됩니다(처음 열 때처럼 옛 값이 `nil`이면 지울 것이 없어 그냥 넘어갑니다). `:Set`만 쓰면 열 때마다 떼어진 모달이 하나씩 남습니다. 그래서 매번 새로 만드는 이 모양은 열 때마다 확실히 버릴 생각이 있을 때 씁니다.
  ```

- 절: ## 6. 화면을 다시 지어도 죽지 않는 기본 레이어

  원문:

  ```text
  앱이 이 `layer`를 자기 `ScreenGui`에 넣었다가 그 화면을 버리고(디버그 창 닫기, 리스폰 때 엔진이 지우는 화면) 다시 지으며 같은 `layer`를 또 넣으면, 레이어는 이미 옛 화면과 함께 파괴된 뒤라 그 자리에서 막힙니다 — [2026-10-20 mock 실측].
  ```

  고친 뒤: 

  ```text
  앱이 이 `layer`를 자기 `ScreenGui`에 넣었다가 그 화면을 버리고(디버그 창 닫기, 리스폰 때 엔진이 지우는 화면) 다시 지으며 같은 `layer`를 또 넣으면, 레이어는 이미 옛 화면과 함께 파괴된 뒤라 그 자리에서 막힙니다.
  ```

- 절: ## 6. 화면을 다시 지어도 죽지 않는 기본 레이어

  원문:

  ```text
  - **`q.OnDestroyed` 플래그만으로는 모자랍니다.** Roblox 기본 설정(Deferred 시그널)에서는 `Destroying` 처리기가 `Destroy()`가 돌아온 **뒤에** 돕니다([백엔드 프로바이더 규약](../reference/extend/01-backend-provider-contract.md)의 `onDestroying` 항목). 그래서 `oldGui:Destroy(); buildUi()`를 한 흐름에 하면 플래그가 아직 거짓이라 죽은 레이어를 다시 내줍니다. `Destroy()`는 부모를 그 자리에서 떼므로 "붙은 적이 있는데 지금 부모가 없다"는 즉시 보입니다 — 두 킷이 이 판정을 씁니다. 대신 **레이어를 일부러 떼었다 다시 붙이는 쓰임은 가정하지 않습니다**(떼는 순간 죽은 것으로 칩니다). [2026-10-20 기준] Deferred에서의 순서는 이 문서가 직접 실측하지 않았고 킷 소스의 판단을 옮긴 것입니다 — mock은 시그널을 동기로 배달합니다.
  ```

  고친 뒤: 

  ```text
  - **`q.OnDestroyed` 플래그만으로는 모자랍니다.** Roblox 기본 설정(Deferred 시그널)에서는 `Destroying` 처리기가 `Destroy()`가 돌아온 **뒤에** 돕니다([백엔드 프로바이더 규약](../reference/extend/01-backend-provider-contract.md)의 `onDestroying` 항목). 그래서 `oldGui:Destroy(); buildUi()`를 한 흐름에 하면 플래그가 아직 거짓이라 죽은 레이어를 다시 내줍니다. `Destroy()`는 부모를 그 자리에서 떼므로 "붙은 적이 있는데 지금 부모가 없다"는 즉시 보입니다 — 두 킷이 이 판정을 씁니다. 대신 **레이어를 일부러 떼었다 다시 붙이는 쓰임은 가정하지 않습니다**(떼는 순간 죽은 것으로 칩니다). Deferred에서의 순서는 이 문서가 직접 실측하지 않았고 킷 소스의 판단을 옮긴 것입니다 — mock은 시그널을 동기로 배달합니다.
  ```

- 절: ## 7. 바깥을 누르면 닫기

  원문:

  ```text
  | 열기 버튼을 다시 눌러 닫기 | 잡이가 열기 버튼도 덮고 있어 그대로 닫힙니다 | 누르는 순간 닫히고, 떼는 순간 열기 버튼의 `Activated`가 다시 열 수 있습니다 — 열기 버튼 영역도 "안쪽"으로 치세요 [2026-10-20 기준 미실측] |
  ```

  고친 뒤: 

  ```text
  | 열기 버튼을 다시 눌러 닫기 | 잡이가 열기 버튼도 덮고 있어 그대로 닫힙니다 | 누르는 순간 닫히고, 떼는 순간 열기 버튼의 `Activated`가 다시 열 수 있습니다 — 열기 버튼 영역도 "안쪽"으로 치세요(실행으로 확인하지 않은 판단입니다) |
  ```

- 절: ## 7. 바깥을 누르면 닫기

  원문:

  ```text
  **잡이를 쓰면 팝업 표면도 클릭을 막아야 합니다.** Roblox에서 GUI 클릭을 막는 것은 `GuiButton`뿐이고, 평범한 `Frame`·`CanvasGroup`은 `Active = true`여도 클릭을 아래 버튼으로 흘립니다(material 킷 Studio 실측 2026-10-08). 그래서 팝업 안의 버튼 아닌 곳을 누르면 그 누름이 잡이에 닿아 팝업이 닫힙니다. material은 표면의 **직속 자식**으로 투명 `TextButton`(`ClickSink` — `Size = UDim2.fromScale(1, 1)`, `ZIndex = 0`, `Selectable = false`, `Text = ""`)을 하나 깔아 막습니다. 표면 자신이 `UIListLayout`·`UIPadding`으로 자식을 늘어놓으면 그 버튼도 줄 하나로 끼므로, 그럴 땐 내용을 안쪽 Frame으로 한 번 감싸세요. 이 자식의 이름을 `InputSink`로 짓지 마세요 — 같은 이름의 엔진 프로퍼티(`GuiObject.InputSink`, Roblox 0.742)가 있어 `surface.InputSink`가 자식 대신 프로퍼티를 돌려줍니다(그 프로퍼티는 2026-10-08 Play 실측에서 효과가 없었다는 것이 킷의 기록입니다).
  ```

  고친 뒤: 

  ```text
  **잡이를 쓰면 팝업 표면도 클릭을 막아야 합니다.** Roblox에서 GUI 클릭을 막는 것은 `GuiButton`뿐이고, 평범한 `Frame`·`CanvasGroup`은 `Active = true`여도 클릭을 아래 버튼으로 흘립니다. 그래서 팝업 안의 버튼 아닌 곳을 누르면 그 누름이 잡이에 닿아 팝업이 닫힙니다. material은 표면의 **직속 자식**으로 투명 `TextButton`(`ClickSink` — `Size = UDim2.fromScale(1, 1)`, `ZIndex = 0`, `Selectable = false`, `Text = ""`)을 하나 깔아 막습니다. 표면 자신이 `UIListLayout`·`UIPadding`으로 자식을 늘어놓으면 그 버튼도 줄 하나로 끼므로, 그럴 땐 내용을 안쪽 Frame으로 한 번 감싸세요. 이 자식의 이름을 `InputSink`로 짓지 마세요 — 같은 이름의 엔진 프로퍼티(`GuiObject.InputSink`, Roblox 0.742)가 있어 `surface.InputSink`가 자식 대신 프로퍼티를 돌려줍니다(그 프로퍼티는 2026-10-08 Play 실측에서 효과가 없었다는 것이 킷의 기록입니다).
  ```

- 절: ## 7. 바깥을 누르면 닫기

  원문:

  ```text
  **어느 쪽이든 가리킴(hover)은 막지 못합니다.** 엔진은 `MouseEnter`/`MouseLeave`를 덮여 있는 요소에도 보냅니다 — 잡이나 버튼이 위에 있어도 아래 요소의 hover 표시가 반응합니다(devui 킷 Studio 확인 2026-10-20). devui는 이걸 "그 점에서 위에 있는 요소 목록을 위에서부터 걸어, 그 요소가 클릭을 받는 것(`GuiButton`·`TextBox`·`Active`인 `GuiObject`)보다 먼저 나오는가"로 다시 판정합니다. 목록은 `PlayerGui:GetGuiObjectsAtPosition(x, y)`가 위에서부터 줍니다 — 사각형 비교보다 정확한 세 번째 좌표 판정이지만 `PlayerGui` 아래의 `ScreenGui`에서만 됩니다(플러그인 위젯처럼 `PlayerGui`가 없는 곳에서는 devui의 hover 재판정은 엔진의 답을 그대로 두고, 창 포커스의 "누른 곳이 팝업 위인가" 판정만 팝업 사각형 목록으로 물러섭니다).
  ```

  고친 뒤: 

  ```text
  **어느 쪽이든 가리킴(hover)은 막지 못합니다.** 엔진은 `MouseEnter`/`MouseLeave`를 덮여 있는 요소에도 보냅니다 — 잡이나 버튼이 위에 있어도 아래 요소의 hover 표시가 반응합니다. devui는 이걸 "그 점에서 위에 있는 요소 목록을 위에서부터 걸어, 그 요소가 클릭을 받는 것(`GuiButton`·`TextBox`·`Active`인 `GuiObject`)보다 먼저 나오는가"로 다시 판정합니다. 목록은 `PlayerGui:GetGuiObjectsAtPosition(x, y)`가 위에서부터 줍니다 — 사각형 비교보다 정확한 세 번째 좌표 판정이지만 `PlayerGui` 아래의 `ScreenGui`에서만 됩니다(플러그인 위젯처럼 `PlayerGui`가 없는 곳에서는 devui의 hover 재판정은 엔진의 답을 그대로 두고, 창 포커스의 "누른 곳이 팝업 위인가" 판정만 팝업 사각형 목록으로 물러섭니다).
  ```

- 절: ## 8. Escape는 맨 위 하나만

  원문:

  ```text
  - **devui** — 스택이 없습니다. `Combo`의 목록과 `Menu`의 루트 메뉴가 열릴 때마다 자기 `InputBegan` 연결을 걸고, 팝업의 `OnClose`에서 끊습니다. Escape 한 번은 콤보 목록 하나를, 또는 하위 메뉴까지 포함한 메뉴 사슬 전체를 닫습니다(사슬은 루트 하나가 듣습니다). 서로 독립된 팝업 둘이 동시에 열려 있으면 연결마다 Escape를 받으므로 함께 닫힙니다 — [2026-10-20 기준] 킷 소스를 읽은 판단이고 실행으로 확인하지는 않았습니다.
  ```

  고친 뒤: 

  ```text
  - **devui** — 스택이 없습니다. `Combo`의 목록과 `Menu`의 루트 메뉴가 열릴 때마다 자기 `InputBegan` 연결을 걸고, 팝업의 `OnClose`에서 끊습니다. Escape 한 번은 콤보 목록 하나를, 또는 하위 메뉴까지 포함한 메뉴 사슬 전체를 닫습니다(사슬은 루트 하나가 듣습니다). 서로 독립된 팝업 둘이 동시에 열려 있으면 연결마다 Escape를 받으므로 함께 닫힙니다 — 킷 소스를 읽은 판단이고 실행으로 확인하지는 않았습니다.
  ```

- 절: ## 8. Escape는 맨 위 하나만

  원문:

  ```text
  `release`를 감싸지 않고 `return EscapeStack.push(…)`로 바로 돌려주면 `--!strict`에서 막힙니다 — cleanup의 타입이 `(dying: boolean) -> ()`이라 인자 없는 `() -> ()` 함수 값은 들어가지 않습니다(그 자리에 바로 쓴 `function() … end`는 문맥으로 타입이 잡혀 통과합니다; [2026-10-20 실측, luau-lsp 신 솔버]).
  ```

  고친 뒤: 

  ```text
  `release`를 감싸지 않고 `return EscapeStack.push(…)`로 바로 돌려주면 `--!strict`에서 막힙니다 — cleanup의 타입이 `(dying: boolean) -> ()`이라 인자 없는 `() -> ()` 함수 값은 들어가지 않습니다(그 자리에 바로 쓴 `function() … end`는 문맥으로 타입이 잡혀 통과합니다; luau-lsp 신 솔버 기준).
  ```

- 절: ## 7. 바깥을 누르면 닫기

  원문:

  ```text
  **잡이를 쓰면 팝업 표면도 클릭을 막아야 합니다.** Roblox에서 GUI 클릭을 막는 것은 `GuiButton`뿐이고, 평범한 `Frame`·`CanvasGroup`은 `Active = true`여도 클릭을 아래 버튼으로 흘립니다. 그래서 팝업 안의 버튼 아닌 곳을 누르면 그 누름이 잡이에 닿아 팝업이 닫힙니다. material은 표면의 **직속 자식**으로 투명 `TextButton`(`ClickSink` — `Size = UDim2.fromScale(1, 1)`, `ZIndex = 0`, `Selectable = false`, `Text = ""`)을 하나 깔아 막습니다. 표면 자신이 `UIListLayout`·`UIPadding`으로 자식을 늘어놓으면 그 버튼도 줄 하나로 끼므로, 그럴 땐 내용을 안쪽 Frame으로 한 번 감싸세요. 이 자식의 이름을 `InputSink`로 짓지 마세요 — 같은 이름의 엔진 프로퍼티(`GuiObject.InputSink`, Roblox 0.742)가 있어 `surface.InputSink`가 자식 대신 프로퍼티를 돌려줍니다(그 프로퍼티는 2026-10-08 Play 실측에서 효과가 없었다는 것이 킷의 기록입니다).
  ```

  고친 뒤: 

  ```text
  **잡이를 쓰면 팝업 표면도 클릭을 막아야 합니다.** Roblox에서 GUI 클릭을 막는 것은 `GuiButton`뿐이고, 평범한 `Frame`·`CanvasGroup`은 `Active = true`여도 클릭을 아래 버튼으로 흘립니다. 그래서 팝업 안의 버튼 아닌 곳을 누르면 그 누름이 잡이에 닿아 팝업이 닫힙니다. material은 표면의 **직속 자식**으로 투명 `TextButton`(`ClickSink` — `Size = UDim2.fromScale(1, 1)`, `ZIndex = 0`, `Selectable = false`, `Text = ""`)을 하나 깔아 막습니다. 표면 자신이 `UIListLayout`·`UIPadding`으로 자식을 늘어놓으면 그 버튼도 줄 하나로 끼므로, 그럴 땐 내용을 안쪽 Frame으로 한 번 감싸세요. 이 자식의 이름을 `InputSink`로 짓지 마세요 — 같은 이름의 엔진 프로퍼티(`GuiObject.InputSink`, Roblox 0.742)가 있어 `surface.InputSink`가 자식 대신 프로퍼티를 돌려줍니다(그 프로퍼티는 Play에서 효과가 없었습니다).
  ```
