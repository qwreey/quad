---
format: 1
title: docs/reference/sugar/05-fallback-traceback.md — 걷어 낸 근거 기록
description: docs/reference/sugar/05-fallback-traceback.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/reference/sugar/05-fallback-traceback.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 그 줄의 원문(그대로), 고친 뒤의 줄(줄째 지웠으면 "(줄 지움)").

- 절: ## 공통 계약

  원문:

  ```text
  경계 **밖**에서 만들어 안에 넘긴 `Ref`·`PreRef`·`PostRef`도 마찬가지입니다: 던지기 전에 처리된 자리에 놓였다면 반쯤 지어진 인스턴스에 이미 묶여(`Quad0232 bindLifetime: value is already bound to another Instance`) 그대로는 다시 쓸 수 없고, `PostRef`는 pre-pass가 닿은 뒤 던졌으면(던진 항목 뒤 자리도) 발화 없이 소진됩니다(`Quad0069`; 앞 자리 `PreRef` 콜백이 pre-pass 안에서 던진 경우만 뒤 `PostRef`가 살아남습니다). `Ref`는 그 고아 인스턴스(`ref.Value`로 잡힙니다)를 `q.dispose`하면 묶임이 풀려 같은 `Ref`로 다시 부를 수 있었습니다(관측 — 계약 아님, mock 확인 [2026-09-27 기준]); `PreRef`/`PostRef`는 일회용이라 dispose 뒤에도 소진된 채이니 새로 만드세요.
  ```

  고친 뒤: 

  ```text
  경계 **밖**에서 만들어 안에 넘긴 `Ref`·`PreRef`·`PostRef`도 마찬가지입니다: 던지기 전에 처리된 자리에 놓였다면 반쯤 지어진 인스턴스에 이미 묶여(`Quad0232 bindLifetime: value is already bound to another Instance`) 그대로는 다시 쓸 수 없고, `PostRef`는 pre-pass가 닿은 뒤 던졌으면(던진 항목 뒤 자리도) 발화 없이 소진됩니다(`Quad0069`; 앞 자리 `PreRef` 콜백이 pre-pass 안에서 던진 경우만 뒤 `PostRef`가 살아남습니다). `Ref`는 그 고아 인스턴스(`ref.Value`로 잡힙니다)를 `q.dispose`하면 묶임이 풀려 같은 `Ref`로 다시 부를 수 있었습니다(관측 — 계약 아님); `PreRef`/`PostRef`는 일회용이라 dispose 뒤에도 소진된 채이니 새로 만드세요.
  ```
