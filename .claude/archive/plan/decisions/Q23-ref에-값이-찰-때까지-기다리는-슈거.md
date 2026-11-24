---
format: 1
title: Ref 대기 슈거(b로 넣기로 함)의 이름 — WaitUnwrap, UnwrapWait, WaitForValue 중 무엇으로?
description: Ref 대기 슈거(b로 넣기로 함)의 이름 — WaitUnwrap, UnwrapWait, WaitForValue 중 무엇으로? 답 UnwrapWait이 나은것 같음. 특히 quad-base 는 어떤 엔진의 성향도 안 띄거든, 그 자체로 웹에 심기거나 gtk나 다른 백엔...
status: archived; answered UnwrapWait이 나은것 같음. 특히 quad-base 는 어떤 엔진의 성향도 안 띄거든, 그 자체로 웹에 심기거나 gtk나 다른 백엔...
id: Q23
urgency: soon
blocks: WaitUnwrap 슈거 구현과 07장 관용구 교체
recommended: c
created: 2026-11-23T09:14:14.033Z
answered: 2026-11-24T00:25:19.457Z
answer: UnwrapWait이 나은것 같음. 특히 quad-base 는 어떤 엔진의 성향도 안 띄거든, 그 자체로 웹에 심기거나 gtk나 다른 백엔드 또한 차후 고려 대상이니까. WaitForValue 는 Value 가 unwrap 되었다는 점을 자가서술하지 못해. 그래서 UnwrapWait이 나은것 같음. Unwrap 쓰다가 자동완성으로 같이 뒤따라 오는것도...
---

# Q23. Ref 대기 슈거(b로 넣기로 함)의 이름 — WaitUnwrap, UnwrapWait, WaitForValue 중 무엇으로?

## 맥락

넣는 것은 b로 정해졌습니다. 이름은 토론(sonnet 둘, 1라운드)으로 따져 봤습니다. P는 `WaitUnwrap`을 지키는 쪽, Q는 바꾸는 쪽입니다. 인용한 줄은 제가 원문에서 확인했습니다.

**두 쪽이 같이 인정한 약점: `WaitUnwrap`**
- **`Wait`로 시작합니다.** 같은 `Ref` 위의 `:Wait()`은 "지금 값을 안 보고 늘 다음 `:Set`"을 기다리고 `self`를 돌려줍니다(레퍼런스 07-ref, quad-types 183행). 새 메서드는 지금 값부터 보고 값을 돌려줍니다. 한 객체 위에서 `Wait`가 두 뜻이 됩니다.
- **문서에 이미 있는 합성과 겹칩니다.** 레퍼런스 429행에 `ref:Wait():Unwrap()`이 있고, 이것은 "다음 `:Set`을 기다렸다가 비어 있으면 던지는" 모양입니다. `WaitUnwrap`은 이 합성을 이어 붙인 이름처럼 읽히는데 동작은 반대입니다. P가 찾은 것이고, 이번 토론에서 가장 중요한 발견입니다.

**대안 둘**
- **`UnwrapWait`(P의 수정안).** 어순만 바꿔 "`:Unwrap()`인데 비면 던지지 않고 기다린다"로 읽힙니다.
  - 좋은 점: `Unwrap` 가족과 반환 타입(`StripNil<T>`)이 이름에 남습니다. 말씀하신 "unwrap을 그대로 써서"의 취지가 살고, `Wait():Unwrap()`과 어순이 달라 겹침이 줄어듭니다.
  - 아쉬운 점: "무엇을 기다리는지"가 이름에 없고, `Unwrap`의 "비면 던짐" 기대가 따라옵니다.
- **`WaitForValue`(Q의 제안).** Roblox의 `Instance:WaitForChild`를 빌린 이름입니다. 공식 문서에 "있으면 yield하지 않고, 없으면 생길 때까지 기다린다"고 적혀 있고, 확인했습니다. 계약이 이 메서드와 똑같고, Roblox 개발자는 모두 이 이름을 압니다. Rust tokio의 `wait_for`도 "현재 값을 먼저 보고 기다린다"입니다.
  - 좋은 점: 동작이 이름에서 읽힙니다. `WaitForChild`처럼 값을 돌려준다는 점도 맞습니다.
  - 아쉬운 점: `Unwrap`과의 연결이 사라져, 반환이 `StripNil<T>`라는 것은 문서가 알려야 합니다. 레포에 `WaitFor…` 꼴이 처음 생깁니다.
  - Q가 인정한 반례도 있습니다. Roblox `InstanceHandle:Wait()`은 "이미 있으면 즉시"입니다. Roblox 안에서도 `Wait` = "다음 사건"이 보편은 아닙니다.

**제 의견은 c(`WaitForValue`)입니다.** 이 메서드에서 가장 틀리기 쉬운 것은 "이미 차 있으면 즉시인가"이고, Roblox 개발자에게 그것을 가장 짧게 전하는 이름이 `WaitForChild` 꼴입니다. 반환 타입은 doc comment 한 줄이면 됩니다. `Unwrap` 가족을 더 중요하게 보시면 `UnwrapWait`가 차선입니다. 어느 쪽이든 doc comment 첫 줄에 "`:Wait()`과 달리 지금 값부터 본다"를 넣습니다.

**같이 정할 것.** 나중에 시간 제한(timeout) 인자를 받을 가능성이 있다면, `WaitForValue(timeout?)`가 `WaitForChild(name, timeOut?)`와 맞아서 c에 유리합니다.

## 선택지

- a) WaitUnwrap 그대로(문서 한 문장으로 구분)
  사용자 제안. Wait 접두와 Wait():Unwrap() 합성 오독은 문서로 막음
- b) UnwrapWait
  Unwrap 가족·반환 타입을 이름에 남기고, Wait():Unwrap()과 어순을 달리함
- c) WaitForValue
  Roblox WaitForChild 관례 — '있으면 즉시, 없으면 생길 때까지'가 이름에서 읽힘. 반환 타입은 문서로

**권장 c) WaitForValue**
가장 틀리기 쉬운 계약("차 있으면 즉시")을 Roblox 개발자가 이미 아는 WaitForChild 꼴로 전합니다. Unwrap 가족을 더 중시하면 b가 차선입니다.

## 코멘트

- 2026-11-23T09:15:52.614Z agent: 결정을 다듬음: 질문 고침, 배경 고침, 선택지 a, b, c 고침, 권장 a → b, 권장 이유 고침
- 2026-11-24T00:18:59.069Z user: 이름에 관해서는 토론을 붙여보는것 어때? qwreey-debate 스킬이 있어
- 2026-11-24T00:20:00.183Z agent: b로 받았습니다. 이름은 qwreey-debate로 토론을 붙였습니다. P는 현재 제안 WaitUnwrap을 지키는 쪽(Unwrap 가족임을 보이고 개념을 늘리지 않음), Q는 Roblox 개발자가 아는 관례(WaitForChild, await 류)를 따르는 이름으로 바꾸는 쪽입니다. sonnet 둘이 1라운드를 합니다. 결과가 오면 이 자리에 합성 표와 이름 문항을 올리겠습니다. 구현은 이름이 정해진 뒤에 합니다.
- 2026-11-24T00:21:44.899Z agent: 결정을 다듬음: 질문 고침, 배경 고침, 선택지 a, b, c 고침, 권장 b → c, 권장 이유 고침, 나중 → 곧, 기다리는 것 고침

## 답

UnwrapWait이 나은것 같음. 특히 quad-base 는 어떤 엔진의 성향도 안 띄거든, 그 자체로 웹에 심기거나 gtk나 다른 백엔드 또한 차후 고려 대상이니까. WaitForValue 는 Value 가 unwrap 되었다는 점을 자가서술하지 못해. 그래서 UnwrapWait이 나은것 같음. Unwrap 쓰다가 자동완성으로 같이 뒤따라 오는것도 장점으로 보여
