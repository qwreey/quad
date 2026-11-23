---
format: 1
title: docs/how-to/10-debugging-and-troubleshooting.md — 걷어 낸 근거 기록
description: docs/how-to/10-debugging-and-troubleshooting.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/how-to/10-debugging-and-troubleshooting.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 그 줄의 원문(그대로), 고친 뒤의 줄(줄째 지웠으면 "(줄 지움)").

- 절: ### 함정 1: nil-hole — 숫자 키 자리에 구멍 내기

  원문:

  ```text
    꼬리 구멍은 우연히 통과합니다 — 선택적 값이 **전부** 빠져 `{ nil, nil, Text = "x" }`가 되면 숫자 부분이 비어 있어 잡을 것이 없으므로 에러 없이 지나갑니다(그래도 계약 밖 — [2026-09-27 mock 실측]).
  ```

  고친 뒤: 

  ```text
    꼬리 구멍은 우연히 통과합니다 — 선택적 값이 **전부** 빠져 `{ nil, nil, Text = "x" }`가 되면 숫자 부분이 비어 있어 잡을 것이 없으므로 에러 없이 지나갑니다(그래도 계약 밖).
  ```

- 절: ### 함정 6: `State<Store>`의 필드를 그냥 꺼내려 하기

  원문:

  ```text
    재귀적으로 풀립니다(단 strict 타입은 한 겹만 받아 `Text = which`처럼 타입 있는 자리에 놓으면 진단이 납니다 — `:: any`로 넘기거나 안쪽을 `Compute`로 펴세요, [2026-09-27 실측]). 문제는 `State`에 값의 필드를 꺼내는 dot-access가 없다는
  ```

  고친 뒤: 

  ```text
    재귀적으로 풀립니다(단 strict 타입은 한 겹만 받아 `Text = which`처럼 타입 있는 자리에 놓으면 진단이 납니다 — `:: any`로 넘기거나 안쪽을 `Compute`로 펴세요). 문제는 `State`에 값의 필드를 꺼내는 dot-access가 없다는
  ```

- 절: ## 3. 디버깅 체크리스트

  원문:

  ```text
  | **파생 State의 결과 타입(`--!strict`)** | 다른 값에 쓰이는 파생 State는 만드는 줄에 결과 타입을 적는다 — `local label: q.State<string> = count:Compute(...)`. 주석 없이 받은 `:Compute` 결과는 그 변수를 쓰는 이후 코드 전체가 **조용히 무검사**다(있어야 할 진단이 **안 뜨는** 것이 증상 — `label:NoSuchMethod()`를 일부러 넣어 봐도 조용하면 이 구멍). 콜백 파라미터·반환 타입 주석으로는 메워지지 않는다. `:Apply`는 타입을 유지하는 연산자(`Op.Sum`·`Op.Clamp` 등)면 구멍이 없고, 타입을 바꾸거나 자기 상태를 가진 팩토리(`Op.Not`·`Op.Indexed`·`q.Animate`·`q.Blocker`·`q.Debounce`·`q.Throttle`)면 같은 구멍이 있다([2026-09-27 실측]; [시작하기 04](../getting-started/04-reacting.md)의 접힌 설명) |
  ```

  고친 뒤: 

  ```text
  | **파생 State의 결과 타입(`--!strict`)** | 다른 값에 쓰이는 파생 State는 만드는 줄에 결과 타입을 적는다 — `local label: q.State<string> = count:Compute(...)`. 주석 없이 받은 `:Compute` 결과는 그 변수를 쓰는 이후 코드 전체가 **조용히 무검사**다(있어야 할 진단이 **안 뜨는** 것이 증상 — `label:NoSuchMethod()`를 일부러 넣어 봐도 조용하면 이 구멍). 콜백 파라미터·반환 타입 주석으로는 메워지지 않는다. `:Apply`는 타입을 유지하는 연산자(`Op.Sum`·`Op.Clamp` 등)면 구멍이 없고, 타입을 바꾸거나 자기 상태를 가진 팩토리(`Op.Not`·`Op.Indexed`·`q.Animate`·`q.Blocker`·`q.Debounce`·`q.Throttle`)면 같은 구멍이 있다([시작하기 04](../getting-started/04-reacting.md)의 접힌 설명) |
  ```
