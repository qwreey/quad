---
format: 1
title: "devui: 대화 상자에 Esc로 닫히지 않게 하는 선택을 줄까요?"
description: "devui: 대화 상자에 Esc로 닫히지 않게 하는 선택을 줄까요? 답 a) OpenDialog와 OpenConfirm에 CloseOnEscape(기본 참)를 둔다"
status: archived; answered a) OpenDialog와 OpenConfirm에 CloseOnEscape(기본 참)를 둔다
id: Q28
urgency: later
blocks: devplorer 확인 창의 Esc
recommended: a
created: 2026-11-30T06:40:51.877Z
answered: 2026-11-30T08:19:51.900Z
answer: a
---

# Q28. devui: 대화 상자에 Esc로 닫히지 않게 하는 선택을 줄까요?

## 맥락

devplorer가 올린 요청이에요(피드백 파일의 "[2026-11-30] 확인 창의 Esc를 끌 선택이 없다").

**무슨 일인지**

- devplorer는 명령 팔레트에서 Esc를 쓰지 않기로 했어요. 사용자: "아무리 생각해도 ESC 는 안 쓰는게 나아보이네. 지금 캡쳐 에이전트가 계속 메뉴 창에 멈춰서 내가 풀어주고 있거든."
- 게임에서는 Esc가 Roblox 메뉴도 열어요.
- 팔레트 자신의 Esc는 걷었는데, 킷의 확인 창(`Devui.OpenDialog`)은 여전히 Esc로 닫혀요.

**킷 코드에서 확인한 것**

- `Dialog.luau`의 `OpenDialog`가 Esc 연결(`PopupParts.onEscape`)을 늘 걸어요. 끄는 선택이 없어요.
- 메뉴와 검색 목록도 같은 `onEscape`를 써요.

과거에 논의하거나 기각한 기록은 찾지 못했어요.

## 선택지

- a) OpenDialog와 OpenConfirm에 CloseOnEscape(기본 참)를 둔다
  요청한 자리만 풀어요. 기본 동작은 그대로예요.
- b) 메뉴와 검색 목록까지 같은 선택을 둔다
  Esc를 쓰는 팝업 전체에 일관돼요. 지금 요청은 대화 상자뿐이라 범위가 넓어져요.
- c) 두지 않는다
  devplorer는 화면 안내에서 Esc만 빼고 그대로 써요. 아팠던 정도는 낮다고 적혀 있어요.

**권장 a) OpenDialog와 OpenConfirm에 CloseOnEscape(기본 참)를 둔다**
실제로 요청이 나온 자리만 여는 게 맞아요. 메뉴와 검색 목록은 불편하다는 사람이 나오면 같은 이름으로 넓히면 돼요.

## 답

a
