---
format: 1
title: "`Split`의 두 자식을 `Children = Kids(a, b)` 대신 `First`와 `Second`로 받을까요?"
description: "`Split`의 두 자식을 `Children = Kids(a, b)` 대신 `First`와 `Second`로 받을까요? 답 a) First / Second"
status: archived; answered a) First / Second
id: Q34
urgency: soon
blocks: devplorer가 칸 분할을 쓰기 시작하기 전에 모양이 정해져야 해요
recommended: a
created: 2026-12-01T03:38:18.284Z
answered: 2026-12-01T04:38:08.979Z
answer: a
---

# Q34. `Split`의 두 자식을 `Children = Kids(a, b)` 대신 `First`와 `Second`로 받을까요?

## 맥락

- 지금: `Children = Kids(a, b)`예요. 하나나 셋을 넣어도 타입 검사는 통과하고, 실행하면 에러가 나요.
- Gemini와 Claude는 `First`/`Second`를, codex는 킷 관례대로 `Children`을 권했어요.
- `First`/`Second`면 개수 실수가 불가능해요. 처음 비율이 "First의 몫"이라는 것도 이름에서 읽혀요.
- 킷의 다른 컨테이너는 전부 `Children`이에요.

```luau
Devui.Split {
    Axis = "LeftRight", InitialRatio = 0.7,
    First = Devui.Pane { Children = inputBox },
    Second = Devui.Pane { Title = "Arguments", Children = argsPanel },
}
```

## 선택지

- a) First / Second
  개수 실수를 타입이 막아요. 킷의 Children 관례와는 달라져요.
- b) Children = Kids(a, b) 그대로
  킷 관례와 같아요. 개수 실수는 실행할 때 에러로 알려요.

**권장 a) First / Second**
'정확히 둘'은 이 부품만의 성질이라 모양으로 드러내는 쪽이 값져 보여요.

## 답

a
