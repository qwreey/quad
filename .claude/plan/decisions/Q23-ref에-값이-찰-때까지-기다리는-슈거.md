---
format: 1
title: Ref에 "값이 찰 때까지 기다리는" 슈거(ref:WaitUnwrap 등)를 넣을까?
description: Ref에 "값이 찰 때까지 기다리는" 슈거(ref:WaitUnwrap 등)를 넣을까? 권장 b) ref:WaitUnwrap()을 넣는다(차 있으면 즉시, nil이면 찰 때까지, StripNil<T>)
status: active
id: Q23
urgency: later
blocks: Ref 대기 슈거 여부
recommended: b
created: 2026-11-23T09:14:14.033Z
---

# Q23. Ref에 "값이 찰 때까지 기다리는" 슈거(ref:WaitUnwrap 등)를 넣을까?

## 맥락

**배경.** `ref:Wait()`은 "다음 `:Set` 한 번"을 기다립니다. `:Set(nil)`에도 깨어나서, 문서가 권하던 `if ref.Value then … else ref:Wait().Value end`는 `nil`을 받을 수 있었습니다. 이 관용구는 레퍼런스, how-to 10, base 기록, 소스 주석에 있었고, 모두 `while not ref.Value do ref:Wait() end`로 고쳤습니다(67b31aff).

**말씀하신 제안: `ref:WaitUnwrap()`.**
- 지금 값이 `nil`이 아니면 그 값을 즉시 돌려줍니다.
- `nil`이면 `nil`이 아닌 값이 담길 때까지 기다렸다가 그 값을 돌려줍니다. 반환 타입은 `:Unwrap()`과 같은 `StripNil<T>`입니다.
- 안은 while 루프 세 줄입니다.

**의미론 차이.** 짚으신 대로 `:Wait()`은 지금 값을 보지 않고 "다음 `:Set`"을 기다립니다. `:WaitUnwrap()`은 지금 값부터 봅니다. 이름에 `Unwrap`을 붙여 "`:Unwrap()`의 기다리는 판"으로 읽히게 하는 것이 의도입니다.

**같이 정할 것.** 이름(`WaitUnwrap`과 `UnwrapWait` 중), 그리고 이미 차 있을 때 코루틴 밖에서 불러도 되게 할지입니다. 차 있으면 yield하지 않기 때문입니다.

상세는 `.claude/research/ref-wait-unwrap-plan.md`에 있습니다.

**제 의견은 b입니다.** 제가 처음에는 슈거 없이 가자고 했습니다. 하지만 `Unwrap`의 짝으로 두면 새 개념이 아니라 이미 있는 이름의 변형이고, 틀린 관용구가 레퍼런스까지 들어갔던 것이 "틀리기 쉬운 모양"이라는 증거라 넣는 쪽이 낫다고 봅니다. 마이너 릴리스로 들어갈 수 있습니다(새 메서드, 깨는 변경 없음).

## 선택지

- a) 슴거 없이 while 관용구로 끝
  새 API 없음
- b) ref:WaitUnwrap()을 넣는다(차 있으면 즉시, nil이면 찰 때까지, StripNil<T>)
  Unwrap의 짝이라 새 개념이 아님. 틀리기 쉬운 모양을 없앰
- c) :Wait의 뜻을 '찰 때까지'로 바꾼다
  깨는 변경. Ref<T?>의 '다음 Set' 대기가 사라짐

**권장 b) ref:WaitUnwrap()을 넣는다(차 있으면 즉시, nil이면 찰 때까지, StripNil<T>)**
이미 있는 Unwrap의 기다리는 판이라 개념이 늘지 않습니다. 틀린 관용구가 레퍼런스까지 들어갔다는 것이 실제로 관측된 문제입니다.

## 코멘트

- 2026-11-23T09:15:52.614Z agent: 결정을 다듬음: 질문 고침, 배경 고침, 선택지 a, b, c 고침, 권장 a → b, 권장 이유 고침
