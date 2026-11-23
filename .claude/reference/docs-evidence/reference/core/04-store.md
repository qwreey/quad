---
format: 1
title: docs/reference/core/04-store.md — 걷어 낸 근거 기록
description: docs/reference/core/04-store.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/reference/core/04-store.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 그 줄의 원문(그대로), 고친 뒤의 줄(줄째 지웠으면 "(줄 지움)").

- 절: ## `q.Store(defaults)`

  원문:

  ```text
    틀린 항목이 여럿이어도 에러는 **하나만** 납니다. 어느 항목의 어느 문구가 나는지는 테이블 순회(해시) 순서가 정해 **정해져 있지 않습니다** — 같은 내용의 테이블로 여러 번 만들어도 매번 다를 수 있습니다([2026-09-27 mock 실측]). 하나를 고쳤더니 다른 문구가 새로 나면 남은 항목도 같이 확인하세요.
  ```

  고친 뒤: 

  ```text
    틀린 항목이 여럿이어도 에러는 **하나만** 납니다. 어느 항목의 어느 문구가 나는지는 테이블 순회(해시) 순서가 정해 **정해져 있지 않습니다** — 같은 내용의 테이블로 여러 번 만들어도 매번 다를 수 있습니다. 하나를 고쳤더니 다른 문구가 새로 나면 남은 항목도 같이 확인하세요.
  ```

- 절: ## `q.Store(defaults)`

  원문:

  ```text
  - `table.clone(store)`로 만든 사본은 Store가 아닙니다 — `q.isStore`가 거짓이고, `q.Attr`에 넘기면 `Quad0010`으로 거부됩니다([2026-09-27 mock 실측]). 같은 모양의 Store가 하나 더 필요하면 `q.Store`로 새로 만드세요.
  ```

  고친 뒤: 

  ```text
  - `table.clone(store)`로 만든 사본은 Store가 아닙니다 — `q.isStore`가 거짓이고, `q.Attr`에 넘기면 `Quad0010`으로 거부됩니다. 같은 모양의 Store가 하나 더 필요하면 `q.Store`로 새로 만드세요.
  ```

- 절: ## 예약 키

  원문:

  ```text
  `Of`, `Names`, 그리고 **`__`(밑줄 둘)로 시작하는 모든 이름**은 store 필드 이름으로 쓰지 마세요 — 생성자와 `:Of`가 거부합니다(그 두 문 밖에서 `store.__x = v`처럼 직접 대입하는 것까지 막지는 않습니다 — 그 결과도 보장하지 않습니다: `store.x = 5`처럼 Source가 아닌 값을 직접 넣으면 `store:Of("x")`가 그 값을 그대로 돌려주고, `store.Of = …`는 메소드를 가려 `store:Of(...)`가 죽고, `store.hp = nil`로 지운 뒤 `:Of("hp")`는 **새** Source를 만들어 옛 Source를 구독하던 Compute와 조용히 갈라집니다. strict가 유일하게 통과시키는 직접 대입인 `store.hp = q.Source(7)`(같은 타입의 다른 Source로 교체)도 결과는 `nil` 삭제와 같아서, 옛 Source를 구독하던 Compute와 먼저 만든 `q.Attr(store)`는 옛 Source에 조용히 남습니다([2026-09-27 실측]). `tostring(store)`만은 어떤 키가 섞여도 던지지 않습니다). 앞의 둘은 메소드 이름이고, `__` 접두는 타입 검사용 팬텀 필드(`__reservedCheck` 등) 자리입니다.
  ```

  고친 뒤: 

  ```text
  `Of`, `Names`, 그리고 **`__`(밑줄 둘)로 시작하는 모든 이름**은 store 필드 이름으로 쓰지 마세요 — 생성자와 `:Of`가 거부합니다(그 두 문 밖에서 `store.__x = v`처럼 직접 대입하는 것까지 막지는 않습니다 — 그 결과도 보장하지 않습니다: `store.x = 5`처럼 Source가 아닌 값을 직접 넣으면 `store:Of("x")`가 그 값을 그대로 돌려주고, `store.Of = …`는 메소드를 가려 `store:Of(...)`가 죽고, `store.hp = nil`로 지운 뒤 `:Of("hp")`는 **새** Source를 만들어 옛 Source를 구독하던 Compute와 조용히 갈라집니다. strict가 유일하게 통과시키는 직접 대입인 `store.hp = q.Source(7)`(같은 타입의 다른 Source로 교체)도 결과는 `nil` 삭제와 같아서, 옛 Source를 구독하던 Compute와 먼저 만든 `q.Attr(store)`는 옛 Source에 조용히 남습니다. `tostring(store)`만은 어떤 키가 섞여도 던지지 않습니다). 앞의 둘은 메소드 이름이고, `__` 접두는 타입 검사용 팬텀 필드(`__reservedCheck` 등) 자리입니다.
  ```
