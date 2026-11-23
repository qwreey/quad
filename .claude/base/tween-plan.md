---
format: 1
title: Tween / 애니메이션 플러깅 (전부 확정 — `base/`로 승격)
description: Tween 정본 — `Tween<T>` 값 래퍼를 PropertyHandler가 소비, (inst,k) 기록의 상태 분기, `Animate` 콤비네이터, `Info`·Override(Cancel/Finish), `:Mapped`, Started/Completed/Cancelled 콜백. 트윈 동작을 물을 때 연다
keywords: [animation, 애니메이션, transition, 전환 효과, interpolation, 보간]
status: active
---
# Tween / 애니메이션 플러깅 (전부 확정 — `base/`로 승격)

> **[2026-10-20 — 3.4.0 표면]** 아래 quad-types `FieldOut<X>`와 "생성 D가 재별칭", `DeclarationMapper`는 3.3까지의 것이다. 지금은 quad-types `ModifierFieldOut<X>`와 quad-roblox `ModifierFieldOut<T> = T | TweenView<T> | StateView<T | TweenView<T>> | None`(`quad-roblox-types/src/types.luau`, 읽기 뷰인 이유는 `typing-limits.md` 8.39).

**상태**: base — **2026-08-10 세션에서 구조 전체가 재설계됨.** 기존
"`v`가 Store인 아무 `k`나 잡는 우선순위 최상위 Dispatch 핸들러" 모델은
`archive/surveys/2026-08-06-pre-implementation-audit.md` 1-1이 지적한 구조적 모호함("애니메이션
없는 일반 반응형 프로퍼티 바인딩도 결국 이름이 Tween인 파일을 거쳐가는가")을
명확히 답하지 못했음 — 대체된 새 모델(`Tween<T>`를 PropertyHandler가
소비하는 값-레벨 래퍼로 두는 것)이 이 모호함을 구조적으로 해소함, 아래
"새 모델" 절부터가 최종 소스. **구 모델(특수 bind key `[Tween(key,
tweenData...)] = storeValue`)은 `archive/tween-special-bind-key-reversed.md`로
이전됨** — 원문/역전 사유는 거기 보존, 이 문서는 새 모델만 서술.

**2026-08-12 세션에서 옵션 값 모양+override 정책 이름+`Animate` 콤비네이터
시그니처까지 전부 확정됨**(아래 "확정: `Tween{...}` 최종 모양"/"`Animate`
콤비네이터" 절), **같은 날 후속 논의에서 `Animate`의 호출 경로가
`:Compute` 직결 → `:Apply`로 정정됨**(아래 "왜 `:Apply`로 정정됐는가" 절,
`base/operator-plan.md`와 같은 근거). **같은 날 다섯 번째 후속
논의에서 마지막 남은 질문(자연완료 시 북키핑 정리 여부)도 "정리 안 해도
됨"으로 확정**(아래 "열린 질문" 절) — 이걸로 열린 설계 질문이 없어져
`research/`에서 `base/`로 승격.
`initValue`는 사용자가 필요해지면 직접 처리하기로 확정(에이전트 작업
범위에서 제외, 아래 해당 절 참고). 원본:
옛 raw-userinput.md(사용자 원본 브레인스토밍 — 2026-09-11 사용자 판단으로 삭제, 내용은 이 문서들에 전부 반영돼 있음) "트윈은 어떻게 할 것이냐" / "스토어 값은
항상 먼저 캐치한다" / "네임스페이스드 객체" 절. Fusion의 Tween/Spring이
반응 그래프 안에 있는 설계는 명시적 반면교사 — `reference/
comparison-fusion-vide.md`의 "Fusion" 절 마지막 불릿("Tween/Spring이
State그래프 안의 1급 노드") 참고.

## 확정된 방향: 트윈을 Store/반응 그래프 밖에 둔다 (변경 없음)

렌더 라이브러리가 트윈을 직접 구현하는 건 처음부터 디자인이 잘못된 접근 —
렌더링 엔진(Roblox `TweenService`)의 애니메이션 관리를 전혀 안 따르게 되기
때문. quad는 트윈을 반응 그래프에 1급 노드로 편입시키지 않고, 트윈 대상
값을 감싸는 얇은 값-레벨 래퍼(아래)로만 취급한다.

**왜 이게 중요한가(Fusion 리서치에서 확인된 근거)**: Fusion은 Tween/Spring을
`GraphObject`(1급 반응 노드, `timeliness="eager"`)로 만들어서 Computed의 입력으로
자유롭게 합성 가능하게 했지만, 그 대가로 (1) 매 프레임 틱하는 외부 클럭
소스(Stopwatch/ExternalTime)를 반응 그래프에 통합해야 했고, (2) eager 재계산
노드가 무효화/전파 로직과 경쟁하게 됐고, (3) 트윈-입력 간 별도의 교차 lifetime
체크 기계장치가 필요해졌다. quad가 트윈을 값-레벨 래퍼로 빼면 이 세 가지
복잡도를 전부 피할 수 있다 — 대신 트윈된 값이 Computed류의 추가 입력으로
자유롭게 합성되진 못한다는 걸 감수(Fusion 대비 유일한 손해, 아래 새 모델에서도
그대로 유지됨 — `Tween.Value`는 plain `T`만 받고 자체 반응 경로를 안 둠).

## 새 모델: `Tween<T>` 값-레벨 래퍼, PropertyHandler가 소비 (2026-08-10 세션, 핵심 재설계)

**동기**: 기존 모델("`k`는 무엇이든, `v`가 Store인 경우를 잡는 우선순위
매우 높은 핸들러")은 State/Source 언랩(범용 StateHandler)과 Tween(실제
애니메이션, 좁고 별개인 기능)을 같은 Dispatch 핸들러 하나로 뭉쳐서,
"`Frame { BackgroundColor3 = store.color }`처럼 애니메이션 없이 그냥
반응형으로만 바뀌길 원하는 흔한 케이스가 결국 이름은 Tween인 파일을
거쳐가는지"가 문서로 답이 안 됐음.

**해소**: State/Source 언랩(`StateHandler.luau` — **[2026-10-02 Q175]** 옛 `StoreBind.luau`에서 개명; **[2026-10-01]** 최상위, 옛 `Dispatch/StoreBind.luau`; 범용·엔진무관 —
`k`/`v`의 실제 타입과 무관하게 그냥 `isState(v)`만 보고 `realv`까지
재귀적으로 풀어냄)은 완전히 별개로 유지하고, **"이 값이 트윈 대상인가"는
최종 소비자(PropertyHandler)가 `realv`를 다 풀어낸 뒤 직접 판단**한다 —
별도 Dispatch 핸들러/우선순위 경쟁이 아니라, PropertyHandler 함수 내부의
평범한 분기.

```lua
Tween(opts: {Value: T, Time: number?, Style: Enum.EasingStyle?, ...}) -> Tween<T>
```

`Store({...})`와 같은 "`Type(args)`가 테이블 인자를 받는 팩토리" 컨벤션 —
Lua 문법상 `Tween{Value=target, Time=0.3}`처럼 괄호를 생략해 호출. 정확한
필드 목록은 아래 "확정: `Tween{...}` 최종 모양" 절 참고.

**PropertyHandler.process(inst,k,realv,index)의 새 로직** — `realv`는 이미
StateHandler가 State/Source 레이어를 전부 풀어낸 뒤의 값(그리고 이 함수는
계약대로 마지막에 no-op 클로저 `Void`(**[2026-08-28 `H-162`]**)를 반환 — 아래 "왜
`retract`가 더 이상 필요 없는가" 절):

1. `isTween(realv)`가 거짓이면 — 기존과 동일하게(아래 "3-상태 저장" 참고,
   `hasBeenSet` 여부만 갱신하고) 즉시 세팅.
2. `isTween(realv)`가 참이면 — 아래 "3-상태 저장" 절의 분기를 따름.

### `Tween{...}`의 모든 필드는 plain 값만 받음 — 내부에 별도 반응 경로를 안 둠

처음엔 `Tween.Value`도 `T | State<T>`를 받아야 하나(내부에 자체 Observer를
걸어 값이 바뀔 때마다 트윈을 재시작) 검토했으나 **불필요로 확정** — 이미
바깥 `:Compute`가 소스 State 변경마다 새 `Tween{Value=v,...}` 테이블을
통째로 재생성해 StateHandler 재귀 재-dispatch 경로를 타므로, `Tween` 값
내부에 또 다른 반응 경로를 만들 이유가 없음. "같은 일 하는 두 번째 경로를
만들지 않는다"는 이 프로젝트가 Effect의 deps/Ref의 대기 경로 등에서 이미
여러 번 적용한 원칙과 정확히 같은 결.

**2026-08-12 세션에서 이 원칙을 `Value` 하나가 아니라 `Tween{...}`의
모든 필드(`Time`/`Style`/`Direction`/`Info`/`Override` 등)로 확장** — 동적으로
바꾸고 싶은 필드가 있으면 `Value`와 동일하게 바깥 `:Compute`가 `Tween{...}`
테이블 자체를 새로 만들면 되므로, 개별 필드마다 `T | State<T>`를 받아주는
길을 열어줄 이유가 없음(일관성+"두 번째 경로 없음" 원칙 재적용). 이 논의
중 "`Blocker`로 감싼 State를 옵션 필드로 읽다가 블록 중이면 어떻게 되는가"도
검토됐으나, `base/blocker-plan.md`가 이미 **"`Blocker`는 emit 전파만
지연시키고 `:Get()`엔 전혀 영향 없음 — 블록 도중이라도 `:Get()`하면 항상
그 순간 다시 계산된 최신 값을 준다"**는 걸 크로스컷팅 원칙으로 확정해뒀으므로,
설령 다른 이유로 나중에 옵션 필드가 State를 받게 되더라도 이 문제 자체가
성립하지 않음(그 원칙 자체는 안 바뀜) — 지금은 옵션 필드가 plain만 받으므로
어차피 무관한 논의.

**`Tween<T>`의 정확한 필드 목록은 아래 "확정: `Tween{...}` 최종 모양" 절
참고.**

### 3-상태 저장 — `{Tween, Value, Source} | true | nil` (릴레이션 슬롯 하나로 `hasBeenSet` 통합)

**[2026-09-08 Q25 사용자 결정 — dedup은 값 비교, 슬롯의 `Source`는 폐기]** 절 제목의 `Source`는 옛 표기다(제목은
인용 안정성 때문에 그대로). 2026-09-07 Q12의 **객체 신원** 모델(Animate가 값·옵션이 같으면 이전 Tween 객체를
돌려주고, Property 핸들러가 `prev.Source == v`로 접는다)은 값 변환을 거치는 순간 깨졌다 — 숏핸드의 `Mapped`가
매번 새 객체를 만들어 `UICorner`/`UIPaddingOffset`에서 취소+재시작이 남았다(round3 §8 Q25). 사용자: *"정확히
내가 말 한 부분은 Animate 보다 위 계층인, 처리자인 프로퍼티 핸들러(소비자) 계층이긴 했음 … 신원 가지고는 한계가
보여서, Value 만 보는게 맞다고 봄 — Time/Style 등은 Animate 가 변경되어도 무시하던것 처럼, 비교 대상이 아니라
봄 … Dedup 필드가 Tween 에 있는것 맞고, dedup 메커니즘을 tween 하나에만 두는것도 동의함"*. 확정: (1) **비교는
소비자(Property 핸들러)가 목표 `Value`만** — 슬롯에 기록된 목표(`{ Value }`/`{ Tween, Value }`)와 들어온 Tween의
`Value`가 같으면 무동작(활성 트윈은 계속, 완료된 트윈은 재트리거 안 함); 옵션은 비교 대상이 아니다. (2) **`Dedup`은
Tween 값의 필드**(`Tween{ Value, Dedup = false }`, 기본 true) — `Animate`는 자기 `Dedup` 옵션을 다른 옵션처럼
그대로 실어 보낼 뿐이고 이전 객체 반환(`sameTween`)은 지웠다. 메커니즘은 하나. (3) 슬롯 필드 `Source`는 지웠다.
plain 슬롯(`true`)은 값을 기억하지 않으므로 거기 오는 Tween은 항상 재생된다(핫패스 할당 회피 — 의도). 값 동등은
엔진의 것(`UDim.new(0, 8)`끼리 같다)이라 숏핸드의 `Mapped` 사본도 접힌다. spec: `spec.tweenproperty` 7·8절,
`spec.shorthand` 7절, `spec.animate` 5절, `spec.tween` 7절.

**[2026-09-08 Q26 (a), 사용자 결정 — 넷째 상태]** Tween 값의 **첫 스냅**은 `true`가 아니라
`{ Value }`(엔진 트윈 없음)를 남긴다 — 위 값 비교가 첫 스냅 뒤에도 서서, "같은 값에서 같은 값으로" 가는 무의미한
엔진 트윈 한 번이 사라진다. 분기 3의 취소·Finish 스냅은 `prev.Tween`이 있을 때만(스냅 기록엔 취소할
것도 되돌릴 목표도 없다 — 프로퍼티가 이미 그 값). Q26이 함께 들었던 둘째 증상("None으로 껐다 같은
Tween으로 켜면 아무것도 안 쓴다")은 Q33 (a)로 None이 nil 쓰기 경로를 타며 슬롯이 `true`로 내려가
이미 사라졌다(round3 §12). plain 값의 첫 세팅은 그대로 `true`. spec은 `spec.tweenproperty` 8절.

**[2026-09-06 구현됨 — M11 단위 ②, round19]** `Handlers/Property.luau`의 `process`가
아래 분기 1~3 그대로다(슬롯은 install 스코프의 `quad.Relate()`, 키는 프로퍼티 이름).
override 정책의 **주체는 들어오는 값의 `Override`**(`H-328` — 슬롯엔 정책이 없다;
plain 값이 오면 Cancel과 같다). Studio 6/6(`audit/studio/m11-unit2-studio-2026-09-06.md`) —
첫 세팅 스냅·Cancel 이어가기·Finish 스냅·Tween→plain·기본값/`Info` 우선·Destroy 무해.

처음엔 "첫 세팅 여부(`hasBeenSet: boolean`)"와 "실행 중인 엔진 Tween
객체"를 별도 필드로 저장하려 했으나, **하나의 릴레이션 슬롯으로 통합** —
`relate:GetStrong(inst,k)`가 돌려주는 값의 3가지 상태(**[2026-09-08 Q26 (a)]** 넷째 상태가 하나 더 —
**`{Value: T}`(엔진 트윈 없음)**: Tween 값이 첫 세팅에서 스냅된 기록. `Tween` 필드가
없다는 것으로 진행 중 테이블과 구분하고, 분기 3의 취소·Finish 스냅은 `Tween`이 있을 때만 — 절 머리 참고):

- **`nil`** — 이 `(inst,k)`가 이번 `inst`에서 한 번도 process된 적 없음
  (첫 세팅).
- **`true`** — 최소 한 번 세팅된 적 있음(직전 값이 plain이었든 `Tween<T>`
  였든 무관), 지금은 활성 엔진 Tween 없음.
- **`{Tween: TweenBase, Value: T}` 테이블**(~~**[2026-09-07 Q12]** 셋째 필드 `Source`~~ — **[2026-09-08 Q25]** 신원 모델과 함께 폐기, 위 배너) — 지금 애니메이션이 진행 중, 새
  값을 처리하기 전에 먼저 정리해야 함. **2026-08-12 세션에서 정정**: 처음엔
  엔진 `TweenBase` 인스턴스 하나만 저장하면 된다고 봤으나, 아래 "확정:
  `Tween{...}` 최종 모양" 절의 `Tween.Finish` override 옵션(트윈을 목표값으로
  스냅 후 재시작)을 구현하려면 그 목표값을 알아야 하는데 로블록스
  `TweenBase`는 자신의 목표 PropertyTable을 역으로 노출하는 공식 API가 없음
  (`:Cancel()`이 값을 되돌리지 않는 것과 같은 이유) — 그래서 세팅 시점의
  `Value`도 같이 릴레이션 슬롯에 저장해야 함. `Value`는 로블록스 프로퍼티에
  쓰이는, lerp 가능한 원시값(테이블 aliasing 걱정 없음)이라 그대로 저장해도
  안전.

### 3-상태 저장의 분기

**분기**:

1. **`prev == nil`(첫 세팅)** — `realv`가 `Tween<T>`든 plain이든 무관하게
   **애니메이션 없이 즉시 `Value`(또는 plain 값)로 세팅**, 슬롯엔 plain이면 `true`,
   Tween이면 **[2026-09-08 Q26 (a)]** `{ Value }`(엔진 트윈 없음 — 같은 목표
   재발행이 값으로 접히도록) 저장. 엔진 기본값(예: Frame 기본 `Position`)에서 목표값으로 날아오는
   "첫 마운트 진입 애니메이션" 버그를 이걸로 방지.
2. **`prev == true`(세팅된 적 있음, 활성 트윈 없음) 또는 `{ Value }`(첫 스냅 기록 — 취소할 트윈 없음, **[2026-09-08 Q26 (a)]** 같은 분기; 단 Tween이 오면 그 전에 위 값 비교가 먼저 선다 — Q25)**:
   - `realv`가 plain 값 → 즉시 세팅, 슬롯은 `true` 유지.
   - `realv`가 `Tween<T>` → 이제 정상적으로 애니메이션 시작(현재 인스턴스
     프로퍼티 값에서 자연스럽게 출발), 슬롯에 새
     `{Tween=<새 엔진 객체>, Value=realv.Value}` 저장.
3. **`prev`가 `{Tween, Value}` 테이블(활성 트윈 있음 — `Tween` 필드가 있는 기록)**:
   - **먼저 override 정책(기본 `Tween.Cancel`, 아래 절)에 따라 이전 트윈을
     정리 — 반드시 그 정리가 끝난 뒤에 새 값을 세팅한다.** 순서가 뒤바뀌면
     이전 트윈의 다음 인터폴레이션 프레임이 방금 세팅한 값을 덮어쓸
     위험이 있음(엔진 트윈은 비동기로 계속 프로퍼티를 갱신 중이므로).
   - `Tween.Cancel`(기본)이면: `:Cancel()`만 호출 — 프로퍼티는 현재
     보간되던 값에 그대로 멈춰있음, 그 값 위에서 아래 이어감.
   - `Tween.Finish`면: `:Cancel()` 후 저장해뒀던 `prev.Value`로 즉시
     스냅(로블록스 `TweenBase`가 목표값을 역으로 안 알려주므로 우리가
     들고 있던 값 사용) — 이후 아래는 이 스냅된 값 위에서 이어감.
   - 정리 후: `realv`가 plain 값이면 즉시 덮어쓰기 + 슬롯 `true`. `realv`가
     `Tween<T>`면 (정리 결과 값에서) 새 트윈 시작 + 슬롯을 새
     `{Tween=<새 엔진 객체>, Value=realv.Value}`로 갱신.
   - Tween→plain 전환은 두 옵션 모두 "정리 후 즉시 덮어쓰기"로 수렴 —
     별도 5번째 옵션 불필요로 확정(2026-08-12 세션).

**GC-안전성은 기존과 동일** — `Relate`가 `inst`로 weak-keyed되어 있어
`inst`가 죽으면 이 슬롯(엔진 Tween 객체+`Value` 포함)도 별도 정리 로직
없이 같이 GC됨. **[정정, 2026-08-12 열한 번째 세션, 2026-08-13 다섯 번째
세션에 클로저 반환 계약으로 서술 갱신]** `process`가 반환한 클로저는 store
재발행마다 항상 불리지만(`dispatch-core-plan.md` 일반 retract 계약 절
정정분 — "거의 안 불림"이었던 원 서술은 틀렸음), PropertyHandler의
그 클로저는 몸체가 no-op이라 실질적으로 하는 일이 없음 — 아래 절 참고.

### 왜 `retract`가 더 이상 필요 없는가 — Dispatch 체인 관점의 결과적 단순화

기존 모델에선 "Tween 핸들러가 매치되어 애니메이션이 실행 중이었는데,
다음 값이 더 이상 Tween 대상이 아니게 되어 일반 PropertyHandler로
핸들러 *타입*이 바뀌는" 경우가 이 문제의 대표 예시였음. 새 모델에선
**매치되는 Dispatch 핸들러가 항상 PropertyHandler 하나뿐**(Tween 여부는
값 내부 분기일 뿐 핸들러 매치 자체엔 영향 없음) — "핸들러 *타입*이
바뀌는" 시나리오 자체가 Dispatch 레벨에서 사라짐. 트윈 취소/전환은 위
3-상태 저장 로직으로 PropertyHandler 내부에서 처리. (PropertyHandler의
`process`도 **반환값(retractor 클로저) 자체는 여전히 내놔야 함** —
"반환 생략 불가"는 예외 없는 일반 규칙 — **매번 불리긴 하지만** 몸체가
no-op이라 실질적 동작이 없음, 일반 프로퍼티는 애초에 "unset" 개념이
없어서. **[2026-08-13 다섯 번째 세션]** 예전엔 별도 `retract` 필드에
대한 규칙이었던 것이 반환값 규칙으로 자리만 옮겨온 것.)

### 타입 대수: `T' = T | Tween<T>` — Modifier/State/Source에 새 타입 기계 불필요

**[2026-09-08 사용자 결정 Q34 (a) — round3 §11]** `Tween` 팔은 **TweenService가 보간할 수 있는 타입에만** 붙는다
(number/boolean/CFrame/Rect/Color3/UDim/UDim2/Vector2/Vector2int16/Vector3 — 생성기 `TWEENABLE`). string·Instance·
Enum·Content·Font·Sequence류는 `T | StateMarker<T> | None`(Modifier setter는 `FieldP<T>`)이라 `Tween{...}`이 strict에서
막힌다(전엔 통과한 뒤 `TweenService:Create`가 던져 NOOP 마커가 남았다 — 탐사 B-3). 사용자: *"처음부터 트윈
불가능한건 타입 상 안 되어 오류가 나야하는게 맞아서"*, 타입 무게도 준다. 아래 서술의 `T' = T | Tween<T>`는 보간 가능
타입에 한한 것으로 읽을 것.

**[2026-09-06 실측 정정 — M11 단위 ① `H-326`/`H-327`]** **[2026-09-07 마커 — 사용자 결정]** 이 절의 한 멤버 모양은 **마커로 되살아났다** — 실물 `PVn = T | TweenData<T> | StateMarker<T | Tween<T>> | None`, setter `FieldV<T> = T | Tween<T> | StateMarker<T | Tween<T>> | None`(`typing-limits.md` 8.11; 정직한 `State<T | Tween<T>>`도 든다). 아래 "각각 나열"은 그 사이의 우회. 이 절의
`State<T | Tween<T>>` 한 멤버 모양은 새 솔버에서 성립하지 않는다 — `State<X>`가
불변이라 plain `State<T>`가 그 자리에 못 들어간다. 실물(생성 `D` 슬롯 유니언·
Modifier setter `Field<T>`)은 **`State<T>`와 `State<Tween<T>>`를 각각 나열**한다
(`T | State<T> | TweenData<T> | State<Tween<T>> | None` — 바깥 Tween은 데이터부
8.8절, 안쪽은 `Animate`가 돌려주는 타입과 글자 그대로 같아야 하는 전체형). 이
확장이 `DeclarationMapper` 인스턴스화를 "too complex"로 만들어 생성기는 프로퍼티
타입별 별칭 `PVn`으로 유니언을 한 번만 선언한다. "새 타입 기계 불필요"는
그대로다 — 멤버 나열이 늘었을 뿐.

지금 프로퍼티류 필드가 열려 있는 자리(Modifier setter, Ref, Store/Source
필드)는 전부 `T | State<T>` 모양 하나로 통일돼 있음. 여기서 "이 필드의
`T`" 자체를 `T' = T | Tween<T>`로 치환하면 ~~자동으로 `T | Tween<T> |
State<T | Tween<T>>`가 나옴~~ **[2026-09-06 정정]** 실물은 위 배너대로
`T | State<T> | TweenData<T> | State<Tween<T>> | None`(State 멤버 둘을 각각 나열 —
`State<X>` 불변성) — Modifier/State/Source/StateHandler 코드엔
`Tween` 인지 로직을 전혀 안 넣어도 됨(StateHandler는 원래도 페이로드 타입에
무관하게 `isState`만 보고 언랩하는 opaque한 구조였음). `Tween<T>`를 실제로
해석하는 코드는 여전히 PropertyHandler 하나에만 존재.

**핸들러 계층 UB 체크와도 안 부딪힘** — `Tween<T>`는 `Ref`/`Observer`/
`Slot`류처럼 dispatch 참가자(`process`를 가진 Handler에 매칭되는 값)가 아니라 `None`/
`Tag`처럼 순수 raw 데이터 값(별도 `TweenBrand`)이라, Modifier 필드/
`State<Modifier>`가 막는 "핸들러 계층 값" 규칙(`base/modifier-plan.md`)에
안 걸림 — 그 문서가 원래 Tween을 Slot/Tag/Attr와 같은 "dispatch
참가자" 그룹으로 분류해뒀던 건 부정확했던 것으로 이번에 정정(아래
"패키지 경계" 절 참고).

## `Animate` 콤비네이터 — 확정 (2026-08-12 세션)

**[2026-09-06 구현됨 — M11 단위 ③, round19 `H-334`]** `quad-roblox/src/Animate.luau`가
아래 의사코드 그대로(`RobloxExtension`으로 `q.Animate`). 타입만 정본과 다르다: factory는
`(self: any) -> State<Tween<any>>` — 정직한 `State<T | Tween<T>>`는 슬롯 유니언에서
"too complex"고, 제네릭 factory는 `:Apply`의 인자 자리에 못 들어간다(실측 넷은
`types.luau` 주석·원장). `CanAnimate = false`의 plain 반환은 그대로다.

**[2026-09-28 round13 Q104·Q115·Q116 (a) — 사용자 결정] 게이트 셋.** (1) factory는 대상이 State가 아니면
`Quad0018`로 거부한다(`mod:Apply`·`tag:Apply`·setter 변환 팔에서 quad 내부 VM 에러로 죽던 것 — setter 팔
blame은 `H-250` 제약으로 `Animate.luau`). (2) 아래 "각 필드가 `T | State<T>`"의 **예외** — 콜백 셋
(`Started`/`Completed`/`Cancelled`)은 State를 받지 않는다(타입·roblox/06대로; 리터럴 검증에서 `Quad0246`).
(3) `CanAnimate`는 리터럴이면 boolean(`Quad0253`), State면 푼 값이 boolean/nil(`Quad0254`, 실행 때).

**[2026-09-07 회신 3차 — 사용자 확정 셋]** (Q8 (a)) `Animate`의 Compute는 `nil`/`None`을 **그대로 통과**시킨다 —
Property 핸들러가 nil을 써서 해제한다(**[2026-09-08 Q33]** 옛 skip-defense는 역전 — 아래 `dispatch-core-plan.md` 캐비엇 참조; 옛 코드는 `Tween{ Value = None }`으로 엔진에
닿았다, `H-379`). (Q12) **`Dedup` 옵션**(`boolean | State<boolean>`, 기본 `true`): 목표 값과 옵션 전부가 이전
Tween과 같으면 **이전 Tween 객체를 그대로** 돌려주고, Property 핸들러는 같은 Tween 객체의 재발행을 신원
비교로 접어 활성 트윈을 건드리지 않는다(`H-391`의 취소+재시작 소멸). 완료된 트윈도 같은 목표로는 재트리거되지
않으므로 "펄스"가 필요하면 `Dedup = false`. **[2026-09-08 Q25로 대체]** 신원 모델은 폐기 — `Dedup`은 Tween
필드가 됐고 비교는 Property 핸들러가 `Value`만 본다("3-상태 저장" 절 머리 배너). 아래 인용은 Q12 당시 결정의 원문. 사용자: *"Animate 자체가 이전 Tween 값 비교와 이전 Tween 을 그대로
리턴하여 dedup 될 수 있다고 봄. Dedup: boolean 형태 하나를 놓고"*. (Q16 (b)) `Tween.validate`가 `Value`에
State를 거부한다 — 아래 "`Tween{...}`의 모든 필드는 plain 값만 받음" 절의 불변식을 생성 시점에 집행.
**[2026-09-07 밤 `H-463`·`H-464`]** 같은 게이트가 `None`과 중첩 `Tween`도 거부한다(해제는 `None` 자체를 발행). `Animate(info)`는
리터럴(비-State) 옵션을 그 자리에서 검증한다 — Compute 안의 lazy `Tween(opts)`가 검증하면 사용자 줄이 스택에 없어
`Animate.luau`를 blame했다; State 옵션은 실행마다 검증한다. 검증 본문은 `Tween.luau`의 `validateFields` 하나 — **[2026-09-08 `H-502`]** State 옵션 쪽은 Compute 안에서 nearest가 `Animate.luau` 자신이라(`H-464` 잔여, 2차 감사 I-1) `Animate`가 `validateFields(opts, errorBefore)`로 최외곽(사용자의 Get/Set 줄) blame으로 먼저 검증하고, 뒤의 `Tween(opts)`는 통과한다.

### `Animate`의 동기와 모양

**동기**: `Tween{Value=..., Style=..., ...}`을 매번 손으로 `:Compute` 안에서
조립하는 건, 값(`Value`)만 바뀔 뿐 옵션(`Style`/`Time`/`Override`...)은
거의 고정인 흔한 케이스에서 번거로움. `Animate`는 이 흔한 케이스만 감싸는
얇은 sugar — 다시 보니 매우 단순해서(사용자 표현: "생각해보니 엄청
간단하다") 다음 세션으로 미룰 이유가 없어 이번 세션에 바로 확정.

**모양**: `Tween`의 옵션(`Value` 제외 전부) + `Animate` 전용 필드
`CanAnimate`(아래 절) 하나를 더해서 받되, **각 필드가 `T | State<T>`를
받을 수 있음** — `Tween{...}` 자신의 필드는 plain만 받는 것과 대조적(위
"`Tween{...}`의 모든 필드는 plain 값만 받음" 절). 모순이 아님: `Animate`가
반환하는 함수 안에서 각 필드를 **`:Get()`으로 한 번 풀어 plain 값으로
만든 뒤에만** `Tween{...}`에 넘기므로, `Tween` 쪽 불변식(plain-only)은
그대로 유지됨.

```lua
local function resolve(v)
  if isState(v) then
    return v:Get()
  else
    return v
  end
end

-- Animate(info)는 factory(self) -> State를 반환 — :Apply 전용
-- (2026-08-12 세션 후속 논의로 :Compute 직결에서 정정됨, 아래
-- "왜 `:Apply`로 정정됐는가" 절 참고)
-- [2026-08-13 13차 세션] 아래 selfH:Get()이 의존하는 :Compute의
-- self-lazy-핸들 계약은 그대로 유지로 확정됨(구 question.md 0-Y 해소)
-- — 이 구현 그대로 유효. base/typing-limits.md 참고.
local function Animate(info)
  return function(self)
    return self:Compute(function(selfH, previous)
      local v = selfH:Get()
      if v == nil or v == None then return v end   -- Q8 (a): 해제는 하류(Property 핸들러의 nil 쓰기) 몫

      local canAnimate = resolve(info.CanAnimate)
      if canAnimate == nil then
        canAnimate = true   -- CanAnimate 생략 시 기본 애니메이션 활성
      end
      if not canAnimate then
        return v   -- Tween로 안 감쌈 — 그대로 plain 값 반환(애니메이션 우회)
      end

      return Tween{
        Value = v,
        Info = resolve(info.Info),
        Time = resolve(info.Time),
        Style = resolve(info.Style),
        Direction = resolve(info.Direction),
        RepeatCount = resolve(info.RepeatCount),
        Reverses = resolve(info.Reverses),
        DelayTime = resolve(info.DelayTime),
        Override = resolve(info.Override),
      }
      -- [2026-09-08 Q25] Dedup은 다른 옵션처럼 opts에 실릴 뿐(Dedup = resolve(info.Dedup)) —
      -- 이전 Tween 객체 반환(옛 Q12 `sameTween`)은 폐기, 값 비교는 Property 핸들러 몫
    end)
  end
end
```

`resolve`가 `and`/`or` 삼항 관용구가 아니라 `if-then-else`인 이유는
`base/architecture.md`의 "코드 스타일 — Luau 문법 관례" 절과 같음 —
`Override`/`CanAnimate` 등 필드가 `false`일 수 있는 값이면
`isState(v) and v:Get() or v` 식은 `v:Get()`이 falsy일 때 조용히
`v`(State 객체 자신)로 새는 버그가 됨.

### `CanAnimate: State<boolean> | boolean | nil`
— 애니메이션 자체를 켜고
끄는 필드, **생략(`nil`)이면 기본 `true`**(항상 애니메이션). `false`로
resolve되면 `Tween{...}`으로 안 감싸고 `self:Get()`을 그대로 반환 —
reduceMotion류 접근성 우회가 이 필드 하나로 바로 표현됨:

```lua
-- reduceMotion: State<boolean>
Position = mySource:Apply(Animate{
  Style = Enum.EasingStyle.Bounce,
  CanAnimate = reduceMotion:Compute(function(r) return not r:Get() end),
})
```

이 필드도 다른 옵션들과 동일하게 값 자체가 State로 바뀌는 것만으로는
재계산을 트리거하지 않음(`Value`가 실제로 바뀌는 다음 재계산 때 그
시점의 최신 `CanAnimate`가 자연히 반영) — 위 "`Style`/`Override` 등이
State여도..." 절과 같은 이유.

**필드 이름 케이싱 메모**: 대화 중엔 `canAnimate`(소문자 시작)로
나왔으나, 같은 옵션 테이블의 나머지 필드가 전부 `Value`/`Style`/`Time`
같은 PascalCase(Roblox 프로퍼티/`Tween` opts 관례를 그대로 따름)라 여기선
`CanAnimate`로 통일 — 이 필드 하나만 다른 케이싱을 쓸 특별한 이유가
없다고 판단(확정은 아님, 다음 세션에 뒤집혀도 비용 낮음).

### `Animate`가 `:Apply` 팩토리인 이유

**왜 `:Apply`로 정정됐는가(2026-08-12 세션 후속 논의)**: 처음엔 `Animate(info)`가
`:Compute(fn)`의 콜백 시그니처(`fn(self, previous?, ...deps)`)와 모양이
정확히 일치한다는 이유로 `state:Compute(Animate{...})`처럼 바로 넘기고
`:Apply` 경유를 "불필요한 한 겹"으로 보고 피했음. 이후 `research/
operator-plan.md`의 비슷한 콤비네이터(`Sum`/`Not` 등) 논의에서
재검토됨 — 결론은 반대: **재사용 가능한 이름 붙은 콤비네이터는 스타일이
아니라 정합성 때문에 `:Apply`가 맞음.**

- `Animate(info)` 자체는 옵션이 deps로 등록되지 않아(아래 절) 이 특정
  사례에서 `:Compute` 직결이 실제로 깨지진 않았지만, 같은 패밀리인
  `Sum(a,b,c)`류는 `local addTax = Sum(tax, shipping)`처럼 만들어서
  재사용하려는 순간 `:Compute` 직결이 실제로 깨짐(quad는 Vide식 암묵적
  자동 추적을 이미 기각해서, `tax`/`shipping`을 클로저로만 읽으면 그
  값이 바뀌어도 재계산이 안 트리거됨 — `:Compute`의 구독 목록은 오직
  그 호출문 자체의 trailing args로만 채워짐). `:Apply`는 factory가
  내부에서 `self:Compute(fn, tax, shipping)`을 스스로 다시 전달하므로
  이 문제가 없음. 상세 근거는 `base/operator-plan.md` "왜
  `:Apply`인가" 절 참고.
- **일관성**: "이 라이브러리가 제공하는 이름 붙은 콤비네이터는 항상
  `:Apply`로 붙인다"는 단일 규칙이, "`Animate`만 예외적으로 `:Compute`
  직결"보다 기억하기 쉬움 — `bind-system-plan.md`가 이미 `:Apply` 절에서
  `state:Apply(makeFormatter("ko-KR"))`를 커링 팩토리의 정석 예시로
  들어둔 것과도 맞음(오히려 원래 `Animate`의 `:Compute` 선택이 이
  기존 관용구에서 벗어난 예외였음).

**결론 — `Animate(info)`는 `factory(self) -> State`를 반환하고 항상
`:Apply`로 붙인다**(위 구현 코드 블록도 이렇게 갱신됨 — 내부에서
`self:Compute(...)`를 직접 호출):

```lua
-- 슈거로 충분한 흔한 케이스
Position = mySource:Apply(Animate{Style = Enum.EasingStyle.Bounce, Time = 0.3})
```

**`Style`/`Override` 등이 State여도 값 변경 자체가 재애니메이션을
트리거하지 않음 — 의도된 동작(이 부분은 `:Apply`로 바뀌어도 동일).**
`Animate{...}`가 반환한 factory 내부의 `self:Compute(fn)` 호출은
`selfH`(= `mySource`, `Value`가 될 State)가 바뀔 때만 다시 불림 —
`info.Style`이 State여도 이 내부 `:Compute`의 trailing deps로 안
넘어가므로 구독 목록에 안 걸림(`resolve`가 그냥 `fn` 본문 안에서
클로저로 읽을 뿐). 그래서 `Style`이 바뀌어도 그 자체로는 아무 일도 안
일어나고, 다음에 `Value`가 실제로 바뀔 때 그 시점의 최신 `Style`이
자연히 반영됨. 사용자가 직접 짚은 근거: "style 같은 게 바뀐다고 다시
애니메이션을 수행하는 경우는 없다" — 실사용 요구와 정확히 일치하는
동작이라 별도 트리거 배선이 오히려 불필요한 복잡도였을 것.

### 구 `useTween`(reduceMotion 우회) 스케치는 `CanAnimate` 필드로 대체됨
(위 "`CanAnimate`" 절) — 흔한 단순 토글은 그걸로 충분. 이전에 검토했던
전용 2-인자 시그니처(`Animate(cond, opts)`)는 안 씀 — `Animate(info)`는
조건 인자를 별도로 안 가지는 단일 진입점 유지. `CanAnimate`로 못 담는
더 복잡한 조건(값 자체를 다른 값으로 바꿔치기하는 등)이 생기면, `Animate`를
감싸는 평범한 `:Compute` 클로저로도 여전히 표현 가능 — 새 프리미티브
불필요:

```lua
Position = mySource:Apply(function(self)
  if someComplexCondition() then
    return self:Compute(function(h) return someOtherValue end)
  end
  return Animate{Style = Enum.EasingStyle.Bounce}(self)
end)
```

(`Animate{...}(self)`가 이제 plain 값이 아니라 `State`를 반환하므로,
탈출 분기도 똑같이 `self:Compute(...)`로 감싸 타입을 맞춰야 함 —
`:Apply`로 붙이는 factory는 항상 `State`를 반환해야 한다는 불변식.)

**base 프리미티브 아님 — 여전히 quad-roblox 유틸**(아래 "패키지 경계"
절) — ~~`Tween<T>` 값 타입만 base(옛 `quad-base/Tween.luau`, `isTween`은
**[2026-08-28]** 다른 술어와 같이 `Brand.luau`)에 있고~~ **[2026-09-07 정정]** `Tween` 값·브랜드·타입도 이제 quad-roblox다
("패키지 경계" 절 배너) — `Animate`는 같은 패키지의 `:Compute`/`Tween{...}`/`isState`를 조합한
편의 함수라 base 계약에 영향 없음(이 문장은 그때도 지금도 참).

## 초기 진입 애니메이션(`initValue`) — **에이전트 작업 범위 제외로 확정, 사용자가 직접 처리**

`initValue`는 여전히 미확정(2026-08-09 세션 결론 유지: "필요성 낮은
쪽으로 기움", 완전 폐기는 아님). "3-상태 저장"의 1번 분기(`hasBeenSet`)가
"첫 세팅은 무조건 애니메이션 없이 스냅"을 기본 동작으로 확정했으므로,
나중에 `initValue`(다이얼로그가 아래에서 위로 슬라이드-인하는 것처럼 첫
마운트에도 애니메이션을 원하는 경우)가 실제로 필요해지면 이 억제 동작을
어떻게 명시적으로 우회할지(예: 릴레이션 슬롯에 `nil` 대신 다른 초기
상태를 미리 심어두는 옵션)까지 같이 설계해야 함.

**2026-08-12 세션에서 확정**: 필요해지는 시점이 오면 **사용자가 직접
코드베이스+문서를 만짐** — Tween 정보가 부족한 에이전트가 다루기엔
`hasBeenSet` 억제 동작과의 상충 판단이 미묘하고, 반대로 Tween 자체가
다른 base 요소와 깊게 안 얽혀 있어(거의 전부 `Handlers/Property.luau`
한 파일 + 릴레이션 슬롯) 사용자가 직접 처리하는 데 범위상 문제가 없음.
에이전트는 이 항목을 임의로 착수하지 말 것.

## 패키지 경계 — `Tag`가 이미 밟은 것과 같은 분리 (2026-08-10 세션 확정)

**⭐ [2026-09-07 사용자 결정 — 역전] `Tween`은 통째로 quad-roblox의 값이다.** 옛 서술(아래
취소선)은 "값 타입은 엔진 무관이라 base"였는데, 옵션 어휘(`Time`/`Style`/`Direction`/
`RepeatCount`/`Reverses`/`DelayTime`)는 Roblox `TweenInfo.new`의 인자를 이름으로 푼 것이라
어휘 자체가 엔진 지식이고(`archive/surveys/2026-09-07-source-layout-plan.md` 2절 사실 확인), 사용자 논거는 셋 —
*"Tween 자체가 워낙 엔진의 지식인지라, 엔진 자체로 옮기고 싶어"*, *"이미 Animate 가 온전히
roblox 에 있다는 점으로 미루어 볼 때, 슈거의 실 구현체인 Tween 도 quad-roblox 에 있지 말아야할
이유가 없어"*, *"웹은 Transition 으로 이름도 다른데다가 … 한 css 프롭에 다른 프롭의 애니메이션을
담는거라 완전 다름. 공개 표면을 같이 두는 이점이 적어보여 — 웹은 Value 의 필요 부터 없거든"*.
그 계획의 절충안 (c)(엔진 어휘 검증만 이동)는 채택되지 않았다 — 사용자: *"전부 엔진 어휘가
되어야한다는 생각"*. 지금 배치:

- **quad-roblox**: `Tween.luau`(`install(module)` — 값 팩토리·검증·`Mapped`, `q.Tween`/`q.isTween`은
  `RobloxExtension`으로 실리고 모듈에도 직접 놓인다 — 형제 설치자와 base 진단 프로브가 본다),
  `Brand.luau`(`TweenBrand`·`isTween` — 브랜드 팩토리는 quad-types, `base/brand-plan.md`),
  `types.luau`(**[2026-11-05]** 지금은 `quad-roblox-types/src/types.luau`; `Tween<T>`/`TweenData<T>`/`TweenOptions<T>`/`TweenOverride`/`TweenConstructor` 정본 —
  엔진 타입 필드가 **정밀**하다: `Info: TweenInfo?`, `Style: Enum.EasingStyle?`, `Direction:
  Enum.EasingDirection?`; quad-types 시절 `any`였고 round19 Q3 (a)의 정밀 별칭은 `State<X>` 불변성
  `H-326`에 막혔었는데 정의가 하나뿐이면 그 불일치가 없다), `Handlers/Property.luau`(`isTween`
  분기 + 3-상태 슬롯 + override 정책), `Animate.luau`. 테스트도 `quad-roblox/test/spec.tween.luau`.
- **quad-types**: Tween이라는 이름이 없다. `FieldOut<X> = X | State<X> | None`만 두고 백엔드가
  `X = T | Tween<T>`를 넣는다(quad-roblox `types.luau` `FieldOut<T>`, 생성 D가 재별칭 — 전개형은
  이동 전과 같다; **[2026-10-20·11-05]** 지금은 `quad-roblox-types/src/types.luau`의 `ModifierFieldOut<T>` = `T | TweenView<T> | StateView<T | TweenView<T>> | None`, 읽기 뷰 — `typing-limits.md` 8.39).
- **quad-base**: Tween을 모른다. **[2026-09-08 Q27 사용자 결정]** `BRAND_PROBES`의 `"isTween"`
  문자열도 지웠다 — 프로바이더 브랜드의 계약은 **모듈 최상위 `is<Brand>` 필드**이고(`quad.isTween`),
  무매치 진단은 모듈에서 그런 필드를 스캔해 base 목록보다 먼저 시도한다(**[2026-10-01]** base 목록은 지워졌고 base 술어도 같은 등록 집합으로 닿는다 — 걸린 이름 전부·이름순, 등록된 Tween은 이제 "provider not initialized" 대신 quad 값 힌트; `brand-plan.md` Q27 절 배너)(Dispatch 등록 op 없음 — **[2026-09-28 round13 Q106 정정]** 다만 술어는 모듈 인스턴스의 `BrandPredicates`에 `:Register`해야 스캔에 든다, quad-roblox `RobloxFactory.luau`가 설치 때 `isTween`을 등록 — `brand-plan.md` Q27 절 배너; 사용자:
  *"isXXX를 최상위에 넣는게 관행인데, 각 프로바이더/플러그인 상 그냥 필드로 넣는게 맞는 계약같아서,
  Dispatch.addBrandProbe 같은게 필요한지는 의문임"*). `base/brand-plan.md` 구현 절.

~~- **quad-base**: `Tween.luau` — 값 타입(`Tween(opts)` 팩토리)만. 엔진 무관.
  **[2026-08-28]** `TweenBrand` 인스턴스와 `isTween` 술어는 다른 브랜드와 같이
  `Brand.luau`에 산다 — 이 파일은 거기 등록만.~~
- **quad-roblox**: `Handlers/Property.luau`(기존 프로퍼티 세팅 로직에
  `isTween` 분기 + 3-상태 릴레이션 저장 + override 정책 추가) +
  `Animate.luau`(편의 콤비네이터, 신규).
- **기존 `Handlers/Tween.luau`(독립 Dispatch 핸들러 파일) 자체는 더
  이상 필요 없음** — `base/architecture.md` 소스트리 갱신 완료.

## 확정: `Tween{...}` 최종 모양 (2026-08-12 세션)

### 옵션 값 모양 — `Info` 우선, 없으면 편의 필드로 폴백 (확정)

**[2026-09-06 Studio 실측 정정 — M11 단위 ② `H-333`]** 아래 *"별도 기본값 상수를
새로 정의할 필요 없음"*은 그대로는 불가능하다 — `TweenInfo.new`는 enum 자리의
**명시적 nil을 거부**한다(*"third argument expects Enum.EasingDirection input"*).
구현(`Handlers/Property.luau`의 `buildInfo`)은 빠진 필드를 엔진 기본값(아래 표의
값 그대로)으로 **명시해** 채운다 — 값의 소스는 여전히 엔진이고 코드는 그 사본이다.

Roblox의 `TweenInfo.new(time, easingStyle, easingDirection, repeatCount,
reverses, delayTime)`는 순수 포지셔널 생성자인데, Luau엔 named call
문법이 없어서 직접 쓰면 `TweenInfo.new(0.3, Enum.EasingStyle.Quad,
Enum.EasingDirection.Out)`처럼 각 인자가 뭘 뜻하는지 호출부만 보고 알기
어렵다. **두 경로를 동시에 지원하는 걸로 확정** — 비용 근거: 이미 만들어
재사용하려는 `TweenInfo`가 있으면 매번 새로 조립하지 않고 그대로 쓰는 게
더 싸고(재사용 최적화), 반대로 매번 값이 바뀌는 인라인 케이스는 개별
필드가 훨씬 편함(계속 바뀌는 `TweenInfo` 구조도 자연스럽게 허용됨):

- **`Info: TweenInfo?`** — 있으면 **그대로 사용**, 나머지 편의 필드는
  전부 무시.
- **`Info`가 없으면** 아래 편의 필드로 `TweenInfo.new(...)`를 조립.

편의 필드의 기본값은 **로블록스 `TweenInfo.new()` 자신의 기본값과 같다** —
~~별도 기본값 상수를 새로 정의할 필요 없음~~ **[2026-09-06 `H-333` 정정]** 명시적
nil을 엔진이 거부하므로 구현(`buildInfo`)이 아래 값을 직접 채워 넣는다(값의
소스는 엔진, 코드는 그 사본):

```lua
Time: number?             -- default 1
Style: Enum.EasingStyle?  -- default Enum.EasingStyle.Quad
Direction: Enum.EasingDirection?  -- default Enum.EasingDirection.Out
RepeatCount: number?      -- default 0
Reverses: boolean?        -- default false
DelayTime: number?        -- default 0
```

### override 정책 — `Tween.Cancel` / `Tween.Finish` 두 값으로 압축 (확정)

**[2026-09-06 `H-343` — 사용자 결정, 표기 정정]** 두 값은 **문자열 싱글톤** `"Cancel"` /
`"Finish"`다(`Override = "Finish"`) — 아래 `Tween.Cancel`/`Tween.Finish`는 옛 표기로 읽을 것.
사용자 원문: *"Numeric enum 아니고서야 보통 루아우는 singleton string인지라, 타입에서도
쉽게 처리되고 마커 필드도 필요 없이 `"..." | "..."` 하면 끝남. 어쩌면 언어 기능이 권유하는
바를 우리가 너무 무시하고 있었을지도. 이건 Priority나 ErrorLevel 같은거랑은 완전히 다른
거라서."* Fusion도 같은 관례(`timeliness: "lazy" | "eager"`). 부수 효과: `Tween`에 필드가
없어져 **순수 제네릭 함수**가 되고 8.6절 예외(`H-324`)가 소멸. frozen 마커 센티널은 슬롯에서
값을 사용자 데이터와 구분해야 하는 자리(`None`/`Detach`/`KeyGone`/`Processed*`)에만 남는다.

**[2026-09-06 `H-328`]** 정책의 **주체는 활성 트윈 위에 새로 들어오는 값의
`Override`**다 — 슬롯(`{ Tween, Value }`)엔 정책이 없다. plain 값이 들어오면
정책이 없어 `Cancel`과 같다(아래 "Tween→plain 전환" 수렴). 구현 배너는 "3-상태
저장" 절.

기존엔 4가지 옵션(멈춤/오버라이드/삭제후재시작/끝점이동후재시작)을 열어뒀으나,
다시 보니 로블록스 `TweenBase`가 애초에 진행 중인 트윈의 목표를 바꿔치기할
API가 없음(`:Play`/`:Pause`/`:Cancel`뿐, 인스턴스 재사용 불가) — 그래서
"오버라이드"와 "삭제 후 재시작"은 관찰 가능한 결과가 "현재 보간값에서
새로 시작"으로 멈춤(Cancel)과 완전히 동일, 구분할 실익이 없었음이 드러남.
실질적으로 구별되는 건 딱 두 갈래뿐:

- **`Tween.Cancel`(기본값)** — 새 트윈은 **현재 보간된 값**에서 자연스럽게
  이어감. 근거: Roblox `TweenService`의 `:Cancel()`은 프로퍼티를 되돌리지
  않고 그 자리에서 멈추기만 하므로, 대부분의 UI 애니메이션이 기대하는
  동작과 일치.
- **`Tween.Finish`** — 이전 트윈을 **목표값(`Value`)으로 스냅**시킨 뒤 그
  자리에서 새 트윈을 시작(기존 "끝점 이동 후 재시작"에 해당). 목표값은
  로블록스 API로 역산 불가능하므로 릴레이션 슬롯에 `{Tween, Value}`로
  같이 저장해뒀던 `Value`를 사용(위 "3-상태 저장" 절 참고).

필드 이름은 `Override`(기존 문서에서 계속 써온 "override 정책" 용어와
일치) — `Tween.Cancel`/`Tween.Finish`는 `Tween` 네임스페이스에 노출되는
sentinel 상수(구현 세부는 M11 착수 시, 문자열이든 전용 테이블이든 상관없이
동등성 비교만 되면 됨). Tween→plain 전환도 두 옵션 모두 "정리 후 즉시
덮어쓰기"로 수렴하므로 별도 5번째 옵션 불필요로 확정.

### 최종 타입

> **[2026-09-27 round13 E24]** 아래 블록은 2026-09-21 이전 모양이다 — `Started`/`Completed`/`Cancelled` 콜백 셋(docs-review 1-5, 2026-09-21 절)이 빠져 있다. 현재 시그니처는 `docs/reference/roblox/06-tween-animate.md`가 소스.

**[2026-09-06 구현됨 — M11 단위 ①, round19]** (**[2026-09-07 역전]** 값 타입 정본은 다음 날 quad-roblox로 옮겨졌고 엔진 타입 필드는 정밀해졌다 — 위 "quad-roblox" 배치 목록, 지금 자리는 `quad-roblox-types/src/types.luau`; 아래는 그 전 서술) 아래 스케치의 실물: 값 타입의
정본은 **quad-types**(`Tween<T>` = `TweenData<T>` & `{ Mapped }`, `TweenOptions<T>`
— 엔진 무관이라 `Info`/`Style`/`Direction` 자리는 `any`, 옵션 필드는 전부 `read`
`H-325`), `Override`는 문자열 싱글톤 `"Cancel" | "Finish"`(`H-343` — 처음의 frozen 마커
센티널 `H-323`은 폐기), 생성자는 **순수 제네릭 함수** `<T>(opts) -> Tween<T>`(8.6절 예외
`H-324`는 소멸), `Mapped`는
`typeof(named function)`(§1③). quad-roblox `Types.Tween<T>`는 quad-types 별칭
그대로 — `read Info: TweenInfo?` 정밀화는 `State<X>` 불변성 때문에 포기(`H-326`).

```lua
Tween(opts: {
  Value: T,
  Info: TweenInfo?,
  Time: number?,
  Style: Enum.EasingStyle?,
  Direction: Enum.EasingDirection?,
  RepeatCount: number?,
  Reverses: boolean?,
  DelayTime: number?,
  Override: ("Cancel" | "Finish")?,  -- default "Cancel" ([2026-09-06 H-343] 옛 표기 typeof(Tween.Cancel) | typeof(Tween.Finish))
  Dedup: boolean?,                   -- default true ([2026-09-08 Q25] 소비자가 목표 Value만 비교해 같으면 무동작; false = 항상 재생)
}) -> Tween<T>
```

## `Tween<T>:Mapped(fn)` — 값만 갈아끼운 새 `Tween`을 반환 (2026-08-20 구현 전 QA 4라운드 `UI-8` 신설, 이름은 2026-08-21 5라운드 확정)

> **[2026-09-28 round13 묶음 1 — 사용자 결정]** 둘째 인자 `wrap`(콜백 셋도 같은 사본에서 — 빠른 경로)과 짝 메소드 `tween:Wrapped(wrap)`(값 그대로, 콜백 셋만; 이름은 sonnet 두 시선 뒤 과거분사 관례로 사용자 확정)가 생겼다 — 콜백 절 머리 배너 (4), `research/tween-callback-structure.md` §8-1.

**동기**: `base/ui-shorthand-plan.md`의 숏핸드가 스칼라를 자식 프로퍼티 타입으로
감싸야 하는데(`UICorner = 8` → `CornerRadius = UDim.new(0, 8)`), 값이
`Tween<number>`면 그 변환을 **`Tween`을 벗기지 않고 `.Value`에만** 적용해야 한다.
그 문서가 `mapTweenValue(v, wrap)`라는 로컬 헬퍼로 적어뒀던 것을, 사용자 판정으로
**`Tween` 자신의 공개 메소드로 승격**한다: *"그냥 펑터 구조를 그대로 줘도
무방한듯. :Map 정도로써 새 Tween 을 새 관측된 Value 로 형성."*(이름은 이후
`Mapped`로 확정 — 아래 마지막 항목)

```lua
tween:Mapped(fn: (T) -> U): Tween<U>   -- opts를 clone하고 Value만 fn(Value)로 교체해 새 Tween 반환
```

- **타입이 안전하게 성립한다** — `Tween<T>`는 immutable raw 값이고 `Value` 외의
  필드는 값 타입과 무관한 옵션(`Time`/`Style`/…)이라, `Value`만 `U`로 바꾼
  `Tween<U>`를 만드는 건 타입 레벨에서 깨끗하다.
  - **⚠️ [단서, 2026-08-24 6라운드 손 트레이싱 `H-24` — 실측] 단 선언 방식이
    갈린다.** 이 시그니처는 `base/typing-limits.md` 1번이 지적한 재귀 제네릭
    누수(`Foo<T>` 안에서 `-> Foo<U>`)와 **글자 그대로 같은 모양**이라,
    인라인 제네릭 메소드로 선언하면 `luau-analyze`가 **진단 없이 조용히
    통과**시킨다(`Tween<string>`의 `.Value`를 `number`에 넣어도 안 잡힘).
    **구현 시 `typeof(named function)` 스타일(③)로 선언할 것** — 그러면 정상적으로
    잡힌다. 위 "타입이 안전하게 성립한다"는 *의미론상* 맞지만 *체커가 지켜준다*는
    뜻은 아니다.
- **`Tween<T>`가 immutable이라는 기존 확정과 일관** — `:Mapped`는 원본을 안 건드리고
  `table.clone` 후 `Value`만 교체해 `Tween(opts)`로 다시 만든다(`Tag`/`Modifier`의
  clone 체이닝과 같은 계열).
- **부수 효과 — 기본 `Tween` 정의를 만들어두고 재사용하는 패턴이 열린다.**
  `local FAST = Tween{Value = 0, Time = 0.15}` 같은 상수를 두고
  `FAST:Mapped(function() return targetPos end)`처럼 옵션만 재사용할 수 있다. 다만
  **사용 케이스가 넓지는 않을 것**으로 봄 — 어차피 내부 구현에 필요해서 만드는
  것이고, 외부에 보이는 게 무해하니 같이 공개하는 것뿐(사용자 판단).
- **✅ 이름 — `Mapped`로 확정(2026-08-21 구현 전 QA 5라운드 `TW-2`).**
  코퍼스의 `-ed` 관례("clone 후 즉시 확정된 값"은 `Added`/`Removed`/`Overridden`처럼
  과거분사, `base/source-state-plan.md`의 "네이밍 — `Compute`가 `-ed`가 아닌 이유"
  절)를 그대로 적용한 결과 — `Tween`은 lazy가 아니라 즉시 확정되는 raw 값이므로
  `Mapped`가 맞다(**사용자 확정**: *"Mapped 로 확정"*).

## 네임스페이스드 객체 (더 이상 유효한 관심사 아님)

기존 모델(핸들러가 대상을 이름으로 찾아야 하는 가능성)을 염두에 두고
열어뒀던 절 — 새 모델에서는 PropertyHandler가 `inst`를 항상 직접
받으므로(다른 모든 핸들러와 동일) 이 문제 자체가 성립하지 않음. 절 자체는
과거 기록으로만 남김, 실행할 내용 없음.

## 열린 질문 — 전부 해소됨

**2026-08-12 세션에서 옵션 값 모양/override 정책 이름/릴레이션 슬롯 저장
모양/`Animate` 콤비네이터 시그니처까지 전부 확정됨**, 마지막 남았던 아래
질문도 같은 날 다섯 번째 후속 논의로 확정됨.

> **[2026-08-13 열세 번째 세션, 해소]** 한때 여기 "0-Y는 예외"라는
> 캐비엇이 있었음 — `Animate`가 얹혀 있는 `factory(self)`의 lazy 핸들
> 계약이 열려 있다는 것이었는데, **그 계약이 그대로 유지로 확정**되어
> `Animate`의 시그니처/옵션 resolve 방식 모두 안 바뀜. 남은 Luau 쪽
> 한계(파생 State의 반환 타입 명시 바인딩 필요)는 `Animate`만의 문제가
> 아니라 전역 규약이므로 `base/typing-limits.md`가 담당.

### 자연 완료(Completed) 시 per-instance 북키핑 — 정리 안 해도 됨 (확정)

`archive/surveys/2026-08-06-pre-implementation-audit.md` 2-10번이 제기했던 질문. **결론:
Completed 이벤트를 구독해 3-상태 릴레이션 슬롯을 `true`로 되돌리는 등의
정리 로직은 만들지 않는다.**

**근거**: 이 정리를 하고 싶어지는 동기는 "인스턴스 초기 생성 시 프로퍼티가
유저가 원치 않는 값(예: `Position`이 기본 `UDim2.new(0,0,0,0)`)일 수 있어,
거기서 트윈이 시작되면 툭 튀어 보인다"는 문제인데 — 이건 이미 **"첫 세팅"
분기**(위 "3-상태 저장" 절의 `prev == nil` 케이스, 애니메이션 없이 즉시
세팅)가 처리하는 문제지, 자연완료와는 무관하다. 자연완료 상태는 반대로
**유저가 원한 목표값에 정확히 도달한 상태**(**[2026-09-07 4순회 캐비엇]**
`TweenInfo`의 `Reverses = true`면 정지값은 *시작값*이다 — 그래서 `Finish`가
`prev.Value`(목표값)로 스냅하는 것이고, 코드는 이 절의 축자 구현)이므로, 그 상태를 나타내는
북키핑(`{Tween, Value}`)을 안 지우고 남겨둬도 다음에 이 `(inst,k)`가 다시
process될 때 위 "3-상태 저장"의 `prev`가 `{Tween, Value}` 테이블 분기를
타는 것뿐 — override 정책(`Cancel`/`Finish`)이 정확히 이 케이스를 위해
이미 정의돼 있어 별다른 부작용이 없다. 게다가 `Value`는 항상 lerp 가능한
프리미티브(number/UDim/Vector 등, 테이블 aliasing 걱정이 있는 타입이
아님)라 참조를 계속 들고 있어도 메모리/정합성 문제가 없다. 이 상태에서
굳이 Completed 이벤트를 구독해 슬롯을 되돌리는 별도 장치를 추가하는 건
실질적 이득 없이 복잡도만 늘리는 오버엔지니어링으로 판단.

`initValue`(진입 애니메이션)는 별도 취급 — 위 해당 절 참고, **에이전트
작업 범위에서 제외, 필요해지면 사용자가 직접 처리**하기로 확정(질문
목록이 아님).

## [2026-09-17 사용자 결정 — round10 Q53 (a)] Tween 체인의 retractor — 철거 때 Cancel + 슬롯 비움

**⚠️ [2026-09-18 round11 Q65 — 사용자 결정, 아래 "슬롯 비움"은 철회] 기록은 (inst, k)에 인스턴스 수명 동안 산다 — 철거는 기록을 지우지 않는다.** 사용자: *"중요한건 그 프로퍼티 슬롯을 쓴 적 있냐이지 로직 트리를 탄 적 있냐 단위가 아닐 수 있다는 점이야. 초기 derive 경로를 궁금해 하는거니까. 프로퍼티 양(문자열 키)은 유한하기도 해서"*. `tweenSlots`는 원래 `(inst, k)` Relate라 자리는 맞았고, retractor가 철거 때 `nil`로 되돌리던 것이 "첫 설정 = 스냅"의 뜻을 "이 체인이 처음이냐"로 바꿔 놓았다 — 그 부산물이 Q65(핸들러 교체 (B) 갈래가 옛 retractor를 `retracting == true`로 불러 plain ↔ State·`None` 경유 뒤 다음 Tween이 스냅). 지금: 철거는 **진행 중 엔진 트윈이 있을 때만** `Cancel` 뒤 그 기록을 `true`로 내린다(Cancel 뒤 프로퍼티는 중간값이라 `Value`가 거짓이 되고 dedup이 그걸 믿으면 G-7 재발 — 사용자가 "내릴 이유가 있냐" 물어 이 근거로 `true` 확정); 진행 중이 아니던 `true`/`{ Value }`는 그대로(프로퍼티가 실제로 그 값을 쥐고 있어 `{ Value }`의 dedup도 참). 기록은 약한 inst 키와 함께 사라지고 키는 유한하다. 트레이드오프 하나: 핸들러 교체 중 트윈이 돌고 있었다면 새 Tween의 `Override = "Finish"`가 옛 목표로 스냅하지 못하고 중간값에서 이어간다(같은 핸들러 안의 교체는 그대로 Finish). 스펙 `spec.tweenproperty` 10(Q65 세 경로 + 취소 뒤 재선언), `spec.shorthand` 9 문구. 원문 `session/2026-09-18-01-round11-batch-reply.md`.

`Handlers/Property.luau`의 retractor는 ~~평범한 값엔 `Void` 그대로이지만(`H-135`: 프로퍼티는 되돌릴 게 없다), **Tween 값을 처리한 체인은**~~ **[2026-09-17 `H-547` 정정 — 아래 끝 절]** 모든 체인이 `(inst, k)`당 하나 캐시된 실제 retractor를 돌려준다(값 교체에는 여전히 되돌릴 게 없다 — `H-135`). 철거(`retracting == true` — `Dispatch.retractFrom`, 숏핸드 관리 자식 파괴 직전의 체인 철거)면 슬롯의 엔진 Tween을 `Cancel`하고 ~~3-상태 슬롯을 지운다(다음 체인은 "첫 설정 = 스냅"부터)~~ **[2026-09-18 Q65 정정 — 위 배너]** 그 기록만 `true`로 내린다(진행 중 트윈이 없던 기록은 그대로 — 기록은 인스턴스 수명 동안); 값 교체(`retracting == false`)면 아무것도 안 한다 — 이전 Tween을 Cancel할지 Finish-스냅할지는 **들어오는** Tween의 `Override`가 정하므로(`H-343`) `process`의 몫이고, 철거에는 들어오는 값이 없어 Cancel뿐이다(사용자 확인: *"프로퍼티의 retractor 가 retract 구간에서 tween 을 멈추는건 맞긴 한듯"*). 계기 둘(round10 탐사 C F6·G-7): 철거 뒤에도 엔진 Tween이 파괴된 관리 자식을 향해 돌았고(사용자 실기기: *"파괴된 인스턴스에 대한 tween 은 삭제되고, 코너는 갑자기 사라져"* — 파괴 전 취소가 옳다), 슬롯이 남아 철거 뒤 같은 타깃 Tween 재선언이 Q25 값 dedup에 통째로 먹혔다. 스펙 `spec.shorthand` 9.

**[2026-09-17 round11 `H-547` — 탐사 D′] retractor는 Tween을 거친 체인만이 아니라 모든 프로퍼티 체인이 돌려준다.** 체크포인트 리뷰의 "Tween을 거친 체인은 캐시된 retractor를 유지"는 `tweenRetractors:GetWeak(inst, k) or Void`로 구현됐는데 두 구멍이 있었다: (1) 그 weak 캐시의 유일한 강한 앵커로 적힌 `list[index].retractor`는 Dispatch가 `process`를 부르기 **전에** NOOP으로 갈아 두므로 `process` 안에서 GC가 한 번 돌면 `Void`로 강등 — 철거 때 Tween이 취소되지 않고 기록이 남아 다음 재구동이 애니메이션(재현: 프로퍼티 쓰기에 걸린 `OnChange` 콜백에서 GC; 콜백 없이도 증분 GC의 원자 단계가 그 자리에 올 수 있다); (2) Tween을 한 번도 안 거친 체인은 `true` 기록을 `Void`와 함께 남겨 철거 뒤 첫 Tween이 분기 1(스냅)을 건너뛰고 애니메이션 — 같은 `(inst, k)` 자리의 결과가 "직전 체인이 엔진 Tween을 태운 적 있나"라는 사용자가 모르는 이력에 갈렸다. ~~값 교체 경로(`Size = state`에서 `None` → Tween)는 retract가 아니라 들어오는 Tween의 `Override`가 정하는 Q53 설계 그대로라 발견이 아니다.~~ **[code-review 정정]** 그 전제가 틀렸다 — Dispatch의 (B) 갈래(같은 index의 **핸들러가 바뀔 때**: plain ↔ State, `None` ↔ 값)는 옛 retractor를 `retracting == true`로 부르므로 이제 그 자리의 3-상태 기록이 지워져 다음 Tween이 애니메이션 대신 스냅한다(27b8306은 애니메이션; `Size = 0` 뒤 `Source(Tween)`·`Size = state` 뒤 plain Tween·`None` → Tween 셋 다). retractor는 `retracting` 하나로 철거와 핸들러 교체를 못 가른다 — 처방은 **Q65**. 또 (1)의 증상 서술 중 "철거 때 Tween이 취소되지 않고"는 구성 불가다(Void가 나올 수 있던 plain 꼬리는 직전 분기 3이 이미 취소를 끝낸 뒤) — 실제 관측은 (2)와 같은 "기록 잔존 → 다음 Tween 애니메이션"뿐. 처방: 모든 경로가 `tweenRetractor(inst, k)`를 돌려준다(weak 캐시 + 수거되면 재발급 — 신원은 무관). 실행 측정(24표면 × N=50, Destroy 뒤 잔존 0/50)으로 철거 경로의 누수는 없다. 스펙 `spec.tweenproperty` 10.

## [2026-09-21 사용자 결정 — docs-review 1-5] 콜백 셋 `Started` / `Completed` / `Cancelled` — 발화 자리는 quad의 `Cancel`/`Play` 호출부, 엔진 시그널은 `Completed`에만

> **[2026-09-28 round13 묶음 1 — 사용자 결정, 이 절의 여러 문장을 고친다; 경위·실측은 `research/tween-callback-structure.md`]**
> (1) **인자 `(inst, prop, value)`** — 발화 때 읽는다(엔진 연결은 여전히 `rec`·`conn`만 포획, `rec.Tween.Instance`·`rec.Key`·`rec.Value`),
> 인자 없는 함수도 타입에 들어간다(신 솔버 실측). 아래 "인자 없음(사용자 결정 2)"는 **포획** 금지로 좁혀 유지된다. (2) **모으고 → 쓰고 →
> 부른다** — Property는 콜백을 슬롯 쓰기·`Play` 뒤 정해진 순서로 부르고, 앞선 콜백이 같은 자리를 대체했으면 뒤의 새 값 콜백은 생략(Q91
> (b) OLD-FIRST의 일반화) → ~~아래 `H-589` 문단의 `Started`·`Cancelled` 재진입 UB는 **Property 층에선 풀렸다**(예외: 마운트 중 첫 스냅의
> `Started` 안 `:Set` — StateHandler 등록 프레임, UB 유지)~~ **[2026-10-04 round14 Q163·Q164 정정 — 사용자 결정]** 다음 트윈을 잇는 자리는
> **`Completed`만** 정의(스냅이어도 — Q164 (a′)); `Started`·`Cancelled` 안 되쓰기는 정의되지 않음(교체 중엔 일관, 철거 중엔 State·화면이
> 갈리는 것이 관측됨 — 계약 아님), 끝나지 않는 `Completed` 연쇄도 정의되지 않음. 순서("모으고 → 쓰고 → 부른다")는 그대로. (3) **철거 창은 늘 `Cancelled`**(Q99 c — `H-581`의 철거 쪽 부분 역전; **[2026-11-04 사용자 결정]** 교체 창도 `Cancelled` — 끝남은 엔진 통지가 왔는가로만 정하고 `PlaybackState`를 동기로 읽지 않는다, 사용자: *"그냥 async 로 들어오는 event 로만 complete 여부를 판별한다 하면 가장 깔끔한것 같긴 하네"*), 시체 위 `retractFrom`은 콜백 무발화(Q82 (a) `isClaimed` 게이트). (4) `tween:Mapped(fn, wrap?)`·`tween:Wrapped(wrap)`
> (핸들 `cb` — 필드 셋 + `cb:Map(g)`; 변경 없는 셋이면 `Wrapped`는 원본을 돌려줌), 숏핸드는 마지막 키 대표(`ui-shorthand-plan.md` Q92
> 배너). 새 ID `Quad0256`~`0258`. 콜백 타입: 생성자 옵션은 `TweenCallback<T>`, 저장된 Tween·핸들·셋은 `TweenCallback<any>`(`T`를
> 반대 극성에 두면 `Tween<T>`가 불변이 되어 D 슬롯 유니언·`Mapped` 추론이 깨짐).

### 콜백 셋의 계기·모양·발화 자리

**계기**: `research/docs-review-2026-09-14.md` 1-5(문서 어디에도 "트윈 완료 신호가 없다"는 말이 없다) — 사용자: *"흔한 요소이고 breaking 없이
추가해줄 수 있는 부분임 … Tween 안에 OnCancelled 나 OnCompleted 를 넣고 … OnStarted 를 두어 OnCancelled 가 먼저 나고, OnStarted 가
난 다음, OnCompleted 가 나서 Dialog 의 Visible 을 트윈에 맞게 처리하는 방법이 가능한가 보고싶음"*, 실측 세 가지를 먼저 요구(연결 자동
해제 / 끝난 트윈의 Cancel / Deferred 순서). 실측은 `audit/tween/completed-2026-09-21/REPORT.md`(사실 1~8).

**모양**: `Tween{ …, Started = fn?, Completed = fn?, Cancelled = fn? }` — ~~전부 `() -> ()`, 인자 없음~~ **[2026-09-28]** 전부 `(inst, prop, value) -> ()`(인자 없는 함수도 됨). `Animate{…}`도 같은 세 필드를
받아 그대로 싣고(`FIELDS`), `:Mapped`는 복사한다. 추가라 BREAKING 아님. 이름은 sonnet 둘(외부자·내부자) 판정 뒤 사용자 결정 —
내부자: `On*` 접두는 이 코퍼스에서 "숫자 키 자리에 놓을 값을 만드는 팩토리"(`q.OnChange`·`q.OnCreated`)라 문자 키 필드에 쓰면 관용구
충돌, 맨 파스칼이 `Time`/`Override`와 결이 같다; 외부자: 엔진 `Completed`가 취소 때도 나서 `OnCompleted`는 오해를 산다 → 레퍼런스가
"자연 완료에만"을 한 줄로 닫는다. `Finished`는 `Override = "Finish"`와 나란히 서서 뺐다.

**발화 자리(`Handlers/Property.luau` 머리가 코드 소스)**:
- `Started` — quad가 `engineTween:Play()`를 부른 **직후 동기**. 스냅(첫 세팅·`Info` 없는 `Time == 0`)에서는 값을 쓴 뒤 `Completed` 직전.
- `Completed` — 엔진 `Completed` 시그널에서 `PlaybackState.Completed`일 때만. 연결은 첫 발화에서 스스로 끊고 레코드에 `Done`을
  세운다(사실 2: 끝난 트윈에 `Cancel`하면 엔진이 `Completed(Cancelled)`를 **한 번 더** 낸다). 스냅에서는 동기.
- `Cancelled` — quad가 **돌고 있던** 트윈에 `:Cancel()`을 부르는 그 자리(값 교체 branch 3·철거 retractor)에서 **동기**, `Done`이 아닐 **[2026-09-28 round13 묶음 1]** 지금은 슬롯 쓰기 뒤에 부르고, `Done` 조건은 교체(branch 3)에만 — 철거는 늘 `Cancelled`(Q99 c).
  때만. 엔진의 Cancelled 통지는 deferred라(사실 3) yield 없는 교체에서 새 트윈 `Started` **뒤에** 온다(사실 4 — 사용자가 우려한
  역전이 실재) → 쓰지 않는다.
- 순서 불변식: 교체 시 **이전 `Cancelled` → 새 `Started` → (나중) 새 `Completed`** **[2026-09-28]**(전부 슬롯 쓰기 뒤; **[2026-11-04]** 창 교체도 이전 `Cancelled`). Dedup 스킵은 무발화(트윈이 시작되지 않음).
- 연결은 값에 `Completed`나 `Cancelled`가 있을 때만 만든다 — 콜백 없는 트윈은 레코드 모양·GC 프로파일이 전과 같다.

**인자 없음(사용자 결정 2)** — 연결 클로저가 `inst`를 잡으면 레코드가 트윈을 쥐는 동안 인스턴스가 고정된다(사실 7·8: 약한 키
테이블은 ephemeron이 아니고, 트윈 객체가 살아 있으면 연결 클로저의 포획도 산다). 클로저는 `rec`·`v`·`conn`만 잡는다. 사용자:
*"visible 같은 경우 ref 경로가 아닌 프롭으로 설정된 source 경로를 타는게 맞음"* — GS 16이 그 모양(`flash` 원천)으로 가르친다.

**`CanAnimate = false`(사용자 결정 1 — (a))** — `Animate`가 콜백이 하나라도 있으면 `Tween{ Value, Time = 0, Dedup, 콜백들 }`을
돌려주고, Property 핸들러는 `Info` 없는 `Time == 0`을 **엔진 트윈 없는 스냅**으로 처리해 `Started`·`Completed`를 동기로 부른다(콜백이
없으면 전처럼 plain 값). 기각한 (b) "Animate가 Compute 안에서 직접 부름"은 프로퍼티가 써지기 전에 완료를 알리는 꼴.

### 콜백 셋의 철거

**철거** — ~~`stopRunning(rec)`: 연결 `Disconnect` → `Done`이 아니면 `Cancel` + `Cancelled`.~~ **[2026-09-28 round13 묶음 1]** `settle(rec)`: 연결 `Disconnect` → `Done`이 아니면 `Cancel`(콜백은 부르지 않고 돌려준다) → retractor가 기록을 고친 뒤 `Cancelled`(철거는 통지 대기 창이어도 늘 `Cancelled` — Q99 c, 시체면 무발화 — Q82). ~~파괴된 인스턴스에서 트윈이 끝까지 돌아
`Completed`를 내는 엔진 동작(사실 5·6)은 연결이 먼저 끊겨 콜백에 닿지 않는다.~~ **[2026-09-21 round12 `H-593` 정정]** 그 문장은 철거가
retractor를 거칠 때만 참이다 — **파괴 경로(`Destroy`/`q.dispose`/Slot 트리 파괴)는 프로퍼티 체인의 retractor를 돌리지 않는다**(Dispatch·
Bookkeeping 어디에도 `Destroying` 훅이 없다, GS 19 "`Destroy()`할 때도 이 되돌리기가 도나요?" 그대로). 그래서 콜백을 실은 트윈은 파괴된
인스턴스 위에서 끝까지 돌고 엔진은 `Completed` 통지를 그대로 보낸다(`Cancelled`는 안 온다). **[같은 날 저녁 Q71 닫힘 — 사용자 결정, `H-594`] 되돌리지 않고 무시한다**: `Completed` 연결이 `Backend.isClaimed(tween.Instance)`가 거짓이면 콜백을 안 부른다 — 사용자: *"isClaimed 를 통해서 완료 이후 inst 가 gcconn 이 disconnected 상태라면 무시할 수 있다고 봐. claim 이 안 돌면 tween 자체를 못 굴려서, 판정대상으로 쓸 수 있어. 되돌리지는 않지만, 무시할 수는 있는것 같음. defer 이여도 gcconn 판정 자체는 싱크로 돌거야"*. 근거 셋이 다 기실측이다: `Destroy`는 gcconn을 동기로 끊고(`H-548`·`H-574`), 프로퍼티 핸들러는 claim된 인스턴스에서만 돌며, 인스턴스는 `tween.Instance`로 읽어 클로저가 `inst`를 새로 잡지 않는다(엔진 트윈이 어차피 쥔다). 스펙 11 마지막 케이스(mock `Destroy` → `simulateCompleted` 무발화·무취소). 실기기 배선 확인은 여전히 rojo 재기동 뒤 사람 몫. **GC(사용자 후속 우려 *"두 클로저를 nil로 필드를 지워? … gc가 순환되지 않아서 inst/callback 이 gc되지 않는 문제가 없어?"*)**: 정착 자리 넷(자연 완료 핸들러·`stopRunning` 두 갈래·`H-594` 무시 갈래) 전부 `rec.Cb = nil`·`rec.Conn = nil`·`Disconnect`라 콜백과 포획은 정착 즉시 놓이고, 순환(레코드 ↔ 연결 클로저)은 연결이 끊기면 루트를 잃어 수거된다 — mock 프로브 다섯 경로 × 콜백 유무에서 콜백이 있어도 생존 집합이 같았다(`audit/tween/completed-2026-09-21/REPORT.md` 끝 절, `gc-probe.luau`). 잔여 하나(같은 날 밤 sonnet Studio 실측 `audit/tween/completed-2026-09-21/infinite-tween-probe.md`): 엔진은 트윈의 Lua 핸들을 붙잡지 않으므로 사슬을 살리는 건 콜백 연결뿐이다 — 콜백이 있으면 통지가 올 때까지(유한이면 `Time` 상한), 없으면 인스턴스 수거와 함께 끝. `RepeatCount = -1`은 파괴로 안 끊기고(`Parent = nil`도 동일) 핸들이 수거되면 더는 취소할 수 없어 엔진 작업이 영원히 남는다 — 레퍼런스 캐비엇 한 줄(파괴 전에 끊을 것).

### 콜백 셋 후속 판정과 검토 반영

**[2026-09-21 round12(Gemini 합본) 판정 — `archive/post-implementation-review/post-implementation-review-round12.md` 머리 배너가 소스]** (1) **`H-589`** 콜백 안
**[2026-09-28 — 이 문장의 순서 서술·UB 판정은 round13 이전 원문이다. 지금은 콜백이 슬롯 쓰기 **뒤**에 불리고(모으고→쓰고→부른다) Property 층 재진입은 UB가 아니다 — 위 절 머리 배너 (2)가 정본; **[2026-10-04 round14 Q163 정정]** 단 정의되는 것은 `Completed`로 다음 트윈을 잇는 것뿐이고 `Started`·`Cancelled` 안 되쓰기는 다시 정의되지 않음(관측만 — 배너 (2)의 정정); 아래 원문에서 유효한 것은 G-27 기각과 (3)(4)의 포인터뿐]** 같은 자리 재진입: `Started`·`Cancelled` 안에서 같은 프로퍼티에 묶인 State를 `:Set`하면 branch 3의 `Cancelled`가 이 호출의 슬롯 쓰기
**전에** 불리고 스냅의 `Completed`가 `Started` **뒤에** 따라오므로, 안쪽 `process`가 쓴 레코드를 바깥이 덮거나(G-23) 옛 `Completed`가 새
`Started` 뒤에 난다(G-26). 이건 `dispatch-core-plan.md`의 "같은 `(inst, k)`의 간접 재진입도 UB"(Q5 (a), 사용자: 재진입 게이트 안 둠) 그대로라
Gemini의 재진입 가드는 안 넣고 UB로 문서화 — 코드 머리·레퍼런스 roblox/06 한 문단("다음 트윈을 잇는 자리는 `Completed`" — 엔진 경로의
`Completed`는 `process` 밖, 스냅의 `Completed`는 슬롯 쓰기 뒤라 연쇄가 안전하다). (2) G-27(던지는 `Cancelled`가 `process`를 중단) —
Gemini 스스로 기각, 확인 기록; "슬롯이 영구 고착"은 틀렸다 — `Done`이 먼저 서므로 다음 쓰기의 `stopRunning(prev)`가 그냥 돌아오고 정상
진행한다. (3) 위 `H-593`·`Q71`(같은 날 저녁 닫힘 → `H-594` 무시 게이트). (4) `Q72`(cleanup 안 재해제)는 사용자 회신 (a) — core/05 한 줄.

**mock** — 가짜 트윈에 `Completed` 시그널(`Cancel`은 **동기로** `Cancelled`를 발화 — 엔진보다 엄격, quad가 먼저 끊었는지 검증) +
`simulateCompleted()`. 스펙: `spec.tweenproperty` 11, `spec.tween` 3·4, `spec.animate` 2, `spec.tweentypes`. **실기기 배선 미실측**
(rojo 세션이 내려가 있어 Studio 사본이 옛 코드 — 다음 Studio 세션에 한 번 돌릴 것; 엔진 사실 자체는 위 REPORT).

**[2026-09-21 체크포인트 code-review — 같은 날 반영, round11 원장 §8]** (1) **deferred 완료 창**: 엔진은 목표에 닿으면 `PlaybackState`를
먼저 바꾸고 `Completed`는 다음 재개점에 보내므로, 그 사이 동기 교체·철거가 오면 레코드엔 `Done`이 없어 취소로 처리됐다 → `stopRunning`이
`rec.Tween.PlaybackState == Completed`면 **완료로**(연결과 함께 죽는 통지 대신 그 자리에서 `Completed` 한 번) — 엔진 상태를 읽는 자리는
이 게이트뿐, 값의 진실은 여전히 프로퍼티(mock도 `PlaybackState`를 가진다). (2) **`Done` = settled**(완료 또는 취소): 콜백을 부르기 **전에**
세워 던지는 콜백이 레코드를 "진행 중"으로 남기지 못하게(다음 쓰기가 죽은 트윈을 또 취소·재발화하던 것). **[2026-10-02 사용자 결정 — 던진 뒤 서술은 관측으로만]** 이 순서는 비용이 없어 둘 뿐이고 던진 뒤의 상태를 약속하지 않는다(`architecture.md`의 "예외 안전성 계약" 절 목록 밖 — round13 E4가 던진 뒤 같은 옛 목표를 다시 보내면 `Dedup`에 먹혀 중간값에 머무는 반례를 실측했다). (3) **`Time == 0` 스냅 조건 좁힘**:
`Info` 없음 + `DelayTime`/`RepeatCount` 없음(0) + `Reverses` 아님일 때만 — 손으로 쓴 `Tween{ Time = 0, DelayTime = 1 }`이 조용히 동기 스냅되던
동작 변경을 막고, 순수 0초는 CHANGELOG Changed로 공표(엔진 경로와의 차이는 쓰기가 동기라는 것뿐). `Animate`의 `CanAnimate=false`+콜백은
다른 옵션을 싣지 않는다(모션 꺼짐 = 즉시, 레퍼런스에 명시). (4) `Cb`는 연결과 같은 게이트로만 두고 발화 뒤 `nil`(끝난 트윈의 클로저가 인스턴스
수명 동안 남지 않게). (5) Dedup 스킵 시 콜백은 **트윈을 시작시킨 값의 것**이 끝까지 — 의도된 동작, 레퍼런스 한 줄. (6) `zeroTime` + `Override =
"Finish"`는 Finish 스냅을 건너뛴다(같은 동기 호출 안 이중 쓰기 — Immediate 시그널에서 유령 값). 사용자 문항 하나: 아키텍처 "새 코드는
`const`" 원칙이 src에 한 번도 적용된 적 없음(round11 Q70).

**[2026-09-26 round13 E2-2]** 패딩 숏핸드(`UIPadding`/`UIPaddingOffset`)에 건 Tween 하나의
콜백이 값 하나에 네 번씩 불리는 것은 `H-630`(레퍼런스 캐비엇 반영). 그 창(완료 통지가 아직
안 온 사이 같은 자리가 재진입되는 경로)이 실제 결함일 수 있다는 진단은 **Q91**
(`post-implementation-review-round13.md`) — **[2026-09-28 닫힘]** 콜백 절 머리 배너.

**[2026-09-27 round13 Q91·Q92 검토 중 → 2026-09-28 닫힘 — 콜백 절 머리 배너, 구조 조사는 `research/tween-callback-structure.md`]** Q91 프로토타입은 `audit/round13/q91-proto/`(완료 통지가
`process` 안에서 불려 "Completed에서 다음 트윈 잇기"가 재진입이 되고 엔진 트윈이 고아가 되는 경로).
**Q92 추가** — 패딩 숏핸드의 콜백 4회를 한 번으로 줄일지(닫힘 — 마지막 키 대표로 한 번).
