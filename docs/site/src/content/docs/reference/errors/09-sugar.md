---
title: "에러 코드 — 슈거"
description: "Fallback/Traceback 슈거가 던지는 에러(버전 검사는 타입 시점 진단이라 번호가 없음)"
---
항목마다 메시지 원문과 나는 때, 고치는 법을 적습니다. 메시지의 `{…}`는 실제 값이 들어갈 자리입니다. 번호로 찾으려면 [색인](/reference/errors/00-index/)을 봅니다.


### Quad0099

```
{name}: base must be a function (got {typeof(base)})
```

`q.Fallback`이나 `q.Traceback`의 첫 인자로 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- `q.Fallback(base, onError)`나 `q.Traceback(base, onError)`를 만들 때 `base`가 함수가 아닐 때

메시지의 `{name}`에는 실제로 부른 쪽 이름인 `Fallback`이나 `Traceback`이 들어갑니다.

**고치려면**

- 감쌀 함수를 그대로 넘깁니다. 보통은 컴포넌트 함수입니다.

관련 항목: [공통 계약](/reference/sugar/05-fallback-traceback/#공통-계약)

### Quad0100

```
{name}: onError must be a function (got {typeof(onError)})
```

`q.Fallback`이나 `q.Traceback`의 두 번째 인자로 함수가 아닌 것을 넘겼습니다.

**이럴 때 납니다**

- 두 번째 인자 `onError`가 함수가 아닐 때

**고치려면**

- 에러가 났을 때 대신 쓸 결과를 만드는 함수를 넘깁니다.

관련 항목: [공통 계약](/reference/sugar/05-fallback-traceback/#공통-계약)
