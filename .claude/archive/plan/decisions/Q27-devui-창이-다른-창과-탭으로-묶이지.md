---
format: 1
title: "devui: 창이 다른 창과 탭으로 묶이지 않게 하는 선택을 어떤 모양으로 줄까요?"
description: "devui: 창이 다른 창과 탭으로 묶이지 않게 하는 선택을 어떤 모양으로 줄까요? 답 a) 새 옵션 NoGroup을 둔다"
status: archived; answered a) 새 옵션 NoGroup을 둔다
id: Q27
urgency: soon
blocks: devplorer 명령 팔레트 창
recommended: a
created: 2026-11-30T06:40:43.931Z
answered: 2026-11-30T08:19:51.900Z
answer: a
---

# Q27. devui: 창이 다른 창과 탭으로 묶이지 않게 하는 선택을 어떤 모양으로 줄까요?

## 맥락

devplorer가 올린 요청이에요(피드백 파일의 "[2026-11-30] 창이 탭 묶음에 들지 않게 하는 선택이 없다").

**무슨 일인지**

- 명령 팔레트를 창으로 바꿨어요. 사용자: "창으로, 그런데 어디에 도킹 되지 않는 창이면 될것 같은데".
- `NoDock = true`로 가장자리 붙기는 막았는데, 다른 창 위에 끌어다 놓으면 여전히 탭으로 묶여요. 사용자: "도킹은 안 먹어도 창 끼리 합쳐지는건 되더라".

**킷 코드에서 확인한 것**

- 묶을 수 있는지는 `Window/Manager.luau`의 `groupable`이 정하고, 지금은 제목줄 없는 창(`NoTitleBar`)만 막아요.
- 헤더에도 "NoDock does not stop joining (it is edge docking only)"라고 적혀 있어요.

과거에 이 이름이나 동작을 논의하거나 기각한 기록은 `.claude/`에서 찾지 못했어요.

## 선택지

- a) 새 옵션 NoGroup을 둔다
  끌어 놓아도 묶이지 않고, 남도 이 창에 묶이지 않아요. 배치 가져오기도 같은 규칙이에요. NoDock의 뜻은 그대로라 기존 사용자에게 영향이 없어요.
- b) NoDock의 뜻을 붙기와 묶기 모두 막음으로 넓힌다
  옵션이 늘지 않고, 사용자가 기대한 뜻과도 맞아요. 대신 NoDock만 쓰던 기존 창의 동작이 바뀌어요.

**권장 a) 새 옵션 NoGroup을 둔다**
있던 동작을 바꾸지 않아요. 붙기는 막고 탭 묶기는 허용하려는 창이 있을 수 있어서, 둘을 따로 두는 쪽이 안전해요.

## 답

a
