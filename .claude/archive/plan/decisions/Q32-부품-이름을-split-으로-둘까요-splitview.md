---
format: 1
title: 부품 이름을 `Split`으로 둘까요, `SplitView`로 바꿀까요?
description: 부품 이름을 `Split`으로 둘까요, `SplitView`로 바꿀까요? 답 a) Split 그대로
status: archived; answered a) Split 그대로
id: Q32
urgency: soon
blocks: devplorer가 칸 분할을 쓰기 시작하기 전에 이름이 정해져야 해요
recommended: a
created: 2026-12-01T03:38:18.197Z
answered: 2026-12-01T04:38:08.979Z
answer: a
---

# Q32. 부품 이름을 `Split`으로 둘까요, `SplitView`로 바꿀까요?

## 맥락

- 세 계열 모두 `Devui.Split { }`이 "나눠라"라는 동사처럼 읽힌다고 했어요.
- codex와 Gemini는 바꾸자는 쪽, Claude는 그대로 둬도 된다는 쪽이었어요.
- 킷의 다른 부품(`Window`, `Tree`, `TabBar`)은 모두 명사예요.
- 도킹 창 분할도 같은 규칙으로 맞추기로 하셨어요. 그래서 같은 낱말이 맞다고 볼 수도 있어요.
- `Pane`은 셋 다 그대로 두자고 했어요.

## 선택지

- a) Split 그대로
  짧고, 창 분할과 같은 개념이라는 게 드러나요. 중첩해 쓸 때 덜 길어요.
- b) SplitView
  명사라서 부품 이름으로 읽혀요. SwiftUI와 VS Code 내부가 쓰는 이름이에요.

**권장 a) Split 그대로**
반반이에요. 중첩해서 여러 번 쓰는 이름이라 짧은 쪽에 조금 더 기울어요.

## 답

a
