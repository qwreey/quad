---
format: 1
title: Ref 대기 슈거 이름 토론 — UnwrapWait
description: "Ref<T>의 '차 있으면 즉시, 비면 찰 때까지' 메서드 이름은 UnwrapWait — WaitUnwrap은 :Wait 접두와 문서의 ref:Wait():Unwrap() 합성처럼 읽혀 반대로 오해되고, WaitForValue는 엔진(Roblox) 관례에 기대며 Unwrap된 값임을 스스로 말하지 못한다"
---

# Ref 대기 슈거 이름 토론 (2026-11-24)

> 스냅숏 — 2026-11-24 시점. 나중에 고치지 않는다. 이름의 정본은 `quad-types/src/init.luau`의 `Ref` 타입과 `docs/reference/core/07-ref.md`의 `ref:UnwrapWait()` 절.

입장: P = 현재 제안 `WaitUnwrap` 지키기, Q = 바깥 관례(Roblox `WaitForChild`, await 류)로 바꾸기. 모델: sonnet 둘, 1라운드. 사용자 답(desk Q23): *"UnwrapWait이 나은것 같음. 특히 quad-base 는 어떤 엔진의 성향도 안 띄거든, 그 자체로 웹에 심기거나 gtk나 다른 백엔드 또한 차후 고려 대상이니까. WaitForValue 는 Value 가 unwrap 되었다는 점을 자가서술하지 못해. 그래서 UnwrapWait이 나은것 같음. Unwrap 쓰다가 자동완성으로 같이 뒤따라 오는것도 장점으로 보여"*

## 두 쪽이 확인한 사실 (메인이 원문 대조)

- `:Wait()`은 지금 값을 보지 않고 늘 다음 `:Set`을 기다리며 `self`를 돌려준다 — `docs/reference/core/07-ref.md` `ref:Wait` 절(409행), `quad-types/src/init.luau` 183행.
- 레퍼런스에 `ref:Wait():Unwrap()` 합성이 이미 있고, `:Set(nil)`에 깨어나면 던진다 — 같은 문서 429행. `WaitUnwrap`은 이 합성을 이어 붙인 이름처럼 읽히는데 동작은 반대(지금 값부터 보고, nil이면 계속 기다림). P가 찾은 것.
- Roblox `Instance:WaitForChild`는 "있으면 yield하지 않고, 없으면 생길 때까지" — 엔진 문서 `Instance.yaml` 2136·2156행. Q가 찾은 것.
- 반례: Roblox `InstanceHandle:Wait()`은 "이미 있으면 즉시" — `InstanceHandle.yaml` 207행. Roblox 안에서도 `Wait` = "다음 사건"이 보편은 아니다(Q가 인정).

## 갈린 것

| 쟁점 | P | Q | 채택 |
|---|---|---|---|
| `WaitUnwrap` 유지 | 약하게 지킴, 어순만 `UnwrapWait`로 바꾸자 | 바꾸자 | 바꾼다(두 쪽 다 약점 인정) |
| 무엇이 이름에 남아야 하나 | `Unwrap` 가족·`StripNil<T>` 반환 | "있으면 즉시" 계약(`WaitForChild` 꼴 `WaitForValue`) | `Unwrap` 쪽 — 사용자: quad-base는 엔진 성향이 없어야 하고, `WaitForValue`는 Unwrap된 값임을 말하지 못한다 |

## 나온 대안

- `UnwrapWait` — `Unwrap` 가족과 반환 타입이 이름에 남고, `Wait():Unwrap()`과 어순이 달라 겹침이 줄고, `Unwrap` 자동완성에 같이 뜬다. 무엇을 기다리는지는 이름에 없다. **채택.**
- `WaitForValue` — Roblox 개발자에게 계약이 읽힌다. 엔진(Roblox) 관례에 기대고, 반환이 `StripNil<T>`라는 것을 이름이 말하지 못한다. 메인 권고였으나 사용자 기각.
- `UnwrapOrWait`, `WaitFilled`/`WaitNonNil`, `Await`/`Expect`(Promise 계열), `WaitUntil` — 길거나, 새 어휘이거나, Promise 계약과 모양이 달라 접음.

## 반영

- `quad-base/src/Ref/init.luau` `RefImpl.UnwrapWait`(비어 있는데 yield할 수 없으면 `Quad0134`, 같은 실수라 번호 공유), `quad-types` `Ref`·`RefOut` 필드, `quad-base/test/spec.ref.luau` UW 절, 레퍼런스 `ref:UnwrapWait()` 절, 에러 문서 Quad0134, 시작하기 07장 3절, how-to 10, CHANGELOG [Unreleased] Added.
- 차 있을 때 코루틴 밖 호출: 허용(yield하지 않으므로). 계획서 열린 결정 3.
- 계획서는 `archive/surveys/2026-11-23-ref-wait-unwrap-plan.md`로 닫음.
