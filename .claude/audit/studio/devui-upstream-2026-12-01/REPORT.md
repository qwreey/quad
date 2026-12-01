---
format: 1
title: devui 상향 변경 Studio 실측 (바깥 누름·메뉴바 자르기·닫힌 탭 하한·NoGroup·CloseOnEscape·터치 끌기)
description: "여섯 항목 모두 계약대로 동작했다. 결함은 경미한 하나다. 바깥 누름을 먹은 뒤 떼기를 기다리는 동안 막이 주인 창 전체를 덮어, 그 사이의 두 번째 누름이 콜백 없이 먹힌다. 휠은 막을 통과한다"
---

# devui 상향 변경 Studio 실측

> 스냅숏 — 2026-12-01 시점. 나중에 고치지 않는다.

- 실측은 opus 서브에이전트가 quad-test(PlaceId 105962699098904)의 Play(Client)에서 했다. 이 파일은 그 보고를 메인이 옮겨 적은 것이다.
- 대상 커밋은 `62e1a04d`(터치 끌기)와 `4516fe5a`(desk Q25~Q29)다.

## 환경

- `studio-sync consumer-kits.project.json --place quad-test`로 싱크했다. Studio의 `Manager` 소스 길이는 138341바이트로 레포와 같았다.
- 프로브는 Play 안에서 `ScreenGui`(ZIndexBehavior Sibling, DisplayOrder 50)와 따로 만든 `WindowManager.new()`로 띄웠다.
- `user_mouse_input` 좌표는 GUI 좌표(AbsolutePosition과 같은 공간)였다.

## 1. 바깥 누름 (`OnOutsidePress` / `ConsumeOutsidePress`)

- **기본(먹지 않음): 확인.**
  - 바깥 단추를 누르면 콜백 1, 단추의 Down/Up/Activated가 1씩이다.
  - 창이 아닌 곳을 누르면 포커스는 그대로다.
- **`ConsumeOutsidePress = true`: 확인.** 막 `WindowOutsideCatcher`가 ZIndex 5에 (-2000,-2000) 5036x4576으로 깔렸다.
  - 아래 창 단추를 누르면 Down, Up, Activated가 모두 0이다(5초 안에 뗐을 때).
  - `gameProcessed`는 누를 때와 뗄 때 모두 true다.
  - 콜백은 정확히 1번이고, 콜백 안에서 읽은 `Focused`는 이미 false다.
  - 어느 창도 포커스를 받지 않고, 뗀 뒤 막이 걷힌다.
  - 창이 아닌 단추와 게임 화면도 먹힌다.
  - 다음 누름은 그대로 간다(한 번만 먹음).
- **오른쪽 단추로 막을 누름: 확인.** 콜백 1, 아래 단추 RDown 0, 포커스가 풀린다.
- **5초 상한: 문서대로.** 5초 넘게 누르고 있다 떼면 아래 단추에 MouseButton1Up이 1 온다(Activated는 0).
- **호버: 막에서 멈춘다**(관찰).
- **휠: 막을 통과한다**(관찰). 막이 깔린 채로 아래 창 ScrollingFrame의 `CanvasPosition`이 (0,0)에서 (0,200)으로 움직였다.
- **결함(경미): 떼기를 기다리는 동안 막이 주인 창 전체를 덮는다.**
  - 읽은 값: 왼쪽 단추를 누른 채로 막 5, 주인 표면 5, 주인 데코레이션 4, 손잡이 6이었다.
  - 주인 창의 단추, 내용, 제목줄 세 점 모두 `GetGuiObjectsAtPosition`의 맨 위가 막이었다. 같은 ZIndex에서 엔진이 막을 위에 놓았다.
  - 재현 절차:
    1. `ConsumeOutsidePress = true` 창에 포커스를 준다.
    2. 다른 창 단추 위에서 왼쪽 단추를 누른 채 유지한다.
    3. 주인 창 단추에 오른쪽 클릭을 넣는다.
  - 결과: 그 단추의 `MouseButton2Down`이 0이고 `OnOutsidePress`도 다시 불리지 않는다.
  - 대조: 아무것도 누르지 않은 상태의 같은 오른쪽 클릭은 RDown 1이다.
  - 보이는 모습은 바뀌지 않는다(막이 투명).
  - 두 번째 누름은 마우스 다른 단추나 두 번째 손가락으로만 생긴다.

## 2. `MenuBar` 자르기: 확인

- 폭 200 창에서 바는 `ClipsDescendants = true`다. Tools(258..301)는 창 끝 300에서 잘리고, Help와 Extra는 보이지 않는다.
- 잘린 Help 자리의 `GetGuiObjectsAtPosition` 결과는 Overlay 층 하나뿐이고, 눌러도 메뉴가 열리지 않는다.
- File을 연 채 그 자리를 누르면 메뉴만 닫힌다.
- Tools 드롭다운은 258..441로 창 밖까지 온전히 그려지고, 항목이 골라진다.
- 잘린 제목 위로 호버해도 메뉴가 바뀌지 않는다.

## 3. 닫힌 탭 하한: 확인 (떠 있는 묶음만)

- F를 E(MinSize 400x300)에 묶고 E를 닫자 묶음이 157x147까지 줄었다.
- `E.Open:Set(true)`를 하자 400x300이 됐고, 왼쪽 위 (100,60)은 그대로였으며 E가 선택됐다.
- 그 뒤 다시 줄이면 400x300에서 멈춘다.

## 4. `NoGroup`: 확인

- G(NoGroup)를 H의 제목줄, 가운데, 왼쪽 20% 띠에 놓아도 미리보기가 없고 묶이거나 나뉘지 않는다.
- H를 G의 제목줄, 가운데에 놓아도 같다.
- G는 빈 왼쪽 끝에 붙는다(Width 250).
- G가 붙은 끝에 H를 놓으면 합쳐지지도 붙지도 않고 H는 떠 있다.
- 대조: 평범한 창끼리는 묶인다.

## 5. `CloseOnEscape`: 확인

- `false`면 Escape가 와도 Dialog와 Confirm이 열린 채이고 `OnResult`가 불리지 않는다.
- 기본값에서는 Dialog가 닫히고(`OnClose` 1), Confirm은 `OnResult(false)`가 1번 온다.
- 관찰: Studio Play에서 Escape를 누르면 매번 `GuiService.MenuIsOpen`이 true가 된다. 기본 대화 상자에서는 닫히는 것과 Roblox 메뉴가 열리는 것이 같은 누름에서 함께 일어난다.

## 6. 터치 끌기: 확인 (Device Simulator 에뮬레이션)

- Edit에서 `SetDeviceAsync("ipad_10th_generation")`을 한 뒤 Play하면 `TouchEnabled`가 true가 되고, `user_mouse_input`이 Touch로 들어온다.
- 붙은 손잡이 H1에서 H2로 터치로 끌었다.
  - H1은 begin 1, move 74, end 1이고 H2는 begin 0이다.
  - H2의 `InputBegan`에는 Touch가 상태 Change로 실제로 왔다. 수정이 전제한 엔진 동작이 재현됐다.
- 터치로 창 제목을 끌어 이웃 두 창 위를 지나 빈 곳에 놓았다.
  - 끈 창만 옮겨졌다.
  - 이웃 창은 위치, 포커스, ZIndex가 그대로이고 묶음도 생기지 않았다.
- 마우스로 같은 손잡이 끌기도 정상이다(H1 begin 1, move 77, end 1, H2 0).

## 못 본 것

- 3번: 붙은(docked) 묶음의 패널 너비 하한과 다시 열기.
- 4번: `NoGroup`의 배치 가져오기 경로.
- 막 위의 가운데 단추 누름과 멀티 터치. 입력 도구가 만들지 못한다.
- 실기기 터치. 시뮬레이터의 한 손가락 에뮬레이션만 봤다.

## 뒤처리

- Studio는 Edit로 돌려놓았다.
- 프로브는 Play 안에서만 만들었고 지웠다.
- Device Simulator는 default로 되돌렸다.
- 싱크로 들어간 `ReplicatedStorage.kits`는 그대로 두었다.
