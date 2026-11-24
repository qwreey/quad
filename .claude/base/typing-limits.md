---
format: 1
title: "타입 시스템의 한계와 그 대응 — quad 전역 규약"
description: "Luau 타입 체커가 quad 설계에 못 해주는 것과 그 우회 규약 — 재귀 제네릭, 타입 함수, 복잡도 한도, 마커 타입, 체커 버전별 실측(8.x). 새 타입·API 설계 전에 볼 것"
keywords: [type checker limits, 타입 에러 우회, new solver, 신 솔버, covariance, complexity limit]
status: active
---
# 타입 시스템의 한계와 그 대응 — quad 전역 규약

> **⚠️ [2026-09-15 사실 정정 — 8.21]** 이 문서의 "구 솔버(`luau-analyze`)·신 솔버(`luau-lsp`)" / "두 솔버" 표기는 **둘 다 신 솔버**였다 — `luau-analyze` 0.734는 기본값이 신 솔버이고(`--solver=old`만 구 솔버), 진짜 구 솔버는 `read` 필드를 거부해 quad 타입을 못 읽는다. 그 표기는 "Luau 빌드 두 벌(luau 0.734 CLI / luau-lsp 1.69.0 내장 release 729)"로 읽을 것. **[같은 날 사용자 결정] 전제는 신 솔버다** — *"구솔버는 요즘 버려, 켜는게 standard 라서 신 솔버 기준으로 가면 될것 같아 … 두 솔버 모두 충족하는 타입을 만들 방법이 없고 … index/keyof 나 type function 도 신 솔버 없이 못 써"*. 구 솔버 호환은 목표가 아니다(설치 문서 3단계가 이미 `LuauSolverV2=true`를 요구).

**이 문서는 "Luau 타입 시스템이 quad 설계에 대해 못 해주는 것"을 한
군데 모은 확정 문서입니다.** 각 한계마다 (a) 정확히 무엇이 안 되는가,
(b) 그래서 우리가 코드/문서에서 뭘 해야 하는가, (c) 언제/어떻게 풀릴
전망인가를 적습니다.

**왜 따로 모으는가**: 이 한계들은 여러 `base/` 문서에 흩어져 각자
캐비엇으로 붙어 있었고, 그러다 보니 (1) 새 API를 설계할 때 같은 벽에
매번 새로 부딪히고, (2) "이건 우리 설계 문제인가 Luau 문제인가"를
매번 다시 판정하고, (3) 나중에 Luau가 고쳐줬을 때 **어디를 되돌려야
하는지** 알 수 없었습니다. 2026-08-13 열세 번째 세션에 가장 큰 한 건
(아래 1번)이 확정되면서 같이 정리했습니다.

---

## 0. 대전제 — Luau의 한계를 우회하려고 타입/API를 비틀지 않는다

**[2026-08-13 확정, 사용자]**

> "지금으로써 quad 프로젝트가 타입을 비틀어 해당 시도를 하는 건 전혀
> 적합하지 않고, 이것은 상위의 Luau의 현 한계다. RFC와 해당 이슈
> 해결의 수혜를 받게 될 때 해결될 이슈로써, 당장 우리가 할 수 있는
> 바 없다."

이 원칙이 아래 모든 항목에 우선합니다. 구체적으로:

- **API의 자연스러운 모양을 타입 사정으로 바꾸지 않는다.** 리액티브
  파생값 API가 `Compute<U>(...) -> State<U>` 모양인 건 본질이고,
  Luau가 지금 그걸 못 다룬다고 해서 반환 타입을 `any`로 열거나,
  API를 다른 모양으로 재설계하거나, 제네릭을 포기하고 타입별 코드를
  생성하는 건 **전부 하지 않습니다.**
- **이유는 "게을러서"가 아니라 "그게 더 비싸서"입니다.** 지금 비틀어
  놓으면 (a) 비튼 만큼 복잡도와 사용자 인체공학 손해가 영구히
  남고, (b) Luau가 고쳐졌을 때 자동으로 수혜를 받는 게 아니라 비튼
  걸 되돌리는 별도 마이그레이션이 필요해집니다. 아래 1번의 실측이
  이걸 구체적으로 보여줍니다 — **지금 그대로 두면 Luau 쪽 수정만으로
  코드 변경 없이 풀립니다.**
- **대신 반드시 하는 것**: (1) 한계를 이 문서에 명시, (2) 사용자
  코드가 취해야 하는 관례를 명시, (3) 추적 링크(RFC/이슈)를 남겨
  나중에 되돌릴 지점을 알 수 있게 함.

**예외**: 그 한계를 우회하는 방법이 *비트는 게 아니라 그냥 더 나은
설계*인 경우엔 당연히 채택합니다(아래 1번의 "쪼개기"가 실제로 그런
사례 — 코드 생성 없이 타입 선언 두 개로 끝나고, 나중에 Luau가
고쳐져도 손해가 없음).

### ⭐⭐ [2026-08-25 신설, 사용자] 타입 함수는 **진단을 띄우는 데까지만** 쓴다

**사용자 확정**: *"어쩌면 타입함수는 타입이 못 잡는 문제를 에러로 띄우기
위한 정도 이상으로 가지 않는게 이로울 수도 있습니다."*

- **허용**: 타입이 못 잡는 오용을 **컴파일 타임 에러로 만드는** 용도.
  `type-version-check`의 `CheckVersion`(버전 불일치를 사람이 읽을
  메시지로), Store의 `CheckReservedKeys`(예약 키 충돌)가 그 사례다
  (**[2026-08-26 이름·인자 정정, 8라운드 `H-112`]** 옛 이름은 `CheckReserved`
  였고 `T`를 통째로 받았는데, 그 배선은 실사용 `T`에서 아예 안 돈다 — `T`에
  실리는 `Source<T>`가 §1 누수로 `*error-type*`을 품기 때문. 지금은
  `keyof<T>`만 받는다). 둘 다 **검증만 하고 결과 타입을 만들지 않는다**
  (**[2026-08-26 재정정, `/code-review high`]** 여기 *"둘 다 `T`를 검증만 하고
  그대로 통과시키고"*라고 이어졌는데, `CheckReservedKeys`에 대해선 **양쪽 다
  거짓**이다 — `T`가 아니라 `keyof<T>`를 받고, `T`를 통과시키는 게 아니라
  `types.singleton(true)`를 팬텀 필드에 돌려준다. 이 §0이 "무엇이 합법적인
  타입 함수인가"의 소스라, 그대로 읽으면 `H-112`가 **유효한 Store 전부에
  스퓨리어스 에러**를 낸다고 실측한 그 `CheckReserved<T>` 배선을 다시
  도출하게 된다).
  `error()`가 아니라 `print(...)` + `return types.never`를 쓴다. **[2026-11-19 정정]** `error()`로 낸 메시지도 호출부에 보인다(`'F' type function errored at runtime: … <메시지>`와 `never` 축소 진단 두 줄) (2026-11-19 실측 — luau-lsp 1.70.1과 최신 Studio Script Analysis가 같은 결과, 사용자 결정 desk Q3로 최소 버전 1.70.1) — `print`+`never`가 여전히 권고인 이유는 진단이 한 줄로 깔끔해서다.
- **안 함**: **접근 타입/결과 타입을 합성**하는 용도.
- **왜**: 그 선을 넘으면 §6이 실측한 함정(합성을 거친 값은 이후 제네릭
  self 체이닝이 조용히 깨짐)과 §5가 폐기한 한계(바깥 별칭 참조 불가 — **[2026-11-19 정정]** 바깥 *타입 별칭*은 참조된다, 제네릭 별칭은 `Box(t)`로 부른다; 안 되는 것은 바깥 지역 변수 (2026-11-19 실측 — luau-lsp 1.70.1과 최신 Studio Script Analysis가 같은 결과, 사용자 결정 desk Q3로 최소 버전 1.70.1),
  메소드 self 파라미터 불변)를 그대로 떠안는다.
- **⚠️ `index<>`/`keyof<>`도 타입 함수다** — Luau가 predefine해둔 것일
  뿐 성질은 같다(**사용자 지적**: *"구현을 뜯어보면, 루아우에서
  프리디파이닝한 타입함수임. 타입함수가 가지는 고질적 문제를 그대로
  가져요."*). 실제로 2026-08-25에 `WrapStore`를 버리고 그쪽으로 갈아탔다가
  **같은 날 철회**했다 — 그 조합의 `Self` 제네릭을 거치면 **콜백 파라미터
  추론이 깨진다**(평범한 레코드 필드에선 정상, 실측 대조).
  경위는 `archive/store-value-field-redesign-withdrawn.md`.

---

## 1. ⭐ 재귀 제네릭이 다른 타입 인자로 자기를 반환하면 타입 안전성이 조용히 사라짐

**실측 근거: `audit/types/type-recursion-issue/`**(REPORT.md + `spikes/`의 재현
스파이크 — 개수는 폴더가 소스). 이게 이 문서에서 가장 크고, 가장 넓게
영향을 주는 항목입니다.

### 무엇이 안 되는가

`Compute<U>(self: State<T>, fn) -> State<U>`처럼 **자기 자신과 같은
이름의 재귀 타입을, 자기 타입 파라미터(`T`)와 다른 인자(`U`)로 다시
감싸서 반환**하면, 반환 타입이 실제로는 해소되지 않고 Luau 내부의
`Unifiable<Error>`로 **조용히** 샙니다.

**"조용히"가 핵심입니다** — 컴파일 에러가 나서 막히는 게 아니라,
진단 0건으로 통과한 뒤 그 결과에 대한 타입 체크만 사라집니다:

```lua
local s = n:Compute(function(x) return tostring(x:Get()) end) -- s는 State<string>이어야 함
local wrong: number = s:Get()   -- ❌이어야 하는데 에러 안 남
```

`luau-analyze` / `luau-analyze --annotate` / `luau-lsp`(새 솔버)
세 경로 전부 동일 — 도구 문제가 아니라 Luau 자체의 현 한계입니다.

### 정확한 경계 (오해 방지 — 이것들은 멀쩡함)

실측으로 좁힌 결과 **"제네릭을 감싸서 반환하는 것" 자체는 문제가
아닙니다.** 아래는 전부 정상 작동합니다:

| 패턴 | 상태 |
|---|---|
| 같은 인자로만 재귀(`-> State<T>`, `U` 없음) | ✅ 정상 |
| 재귀 아닌 컨테이너에 담아 반환(`-> Box<U>`) | ✅ 정상 |
| 감싸지 않고 그대로 반환(`-> U`) | ✅ 정상 |
| 콜백 **파라미터**의 타입 추론 | ✅ 정상(아래 "쪼개기" 적용 시) |
| 콜백 **안**의 로직(원본 값을 어떻게 다루는지) | ✅ 정상 |
| 명시 주석 **이후** 다운스트림 전체 | ✅ 정상 |
| **자기 이름을 다른 인자로 감싸 반환**(`State<T>` → `State<U>`) | ❌ **이것만** |

즉 구멍은 정확히 **"그 한 줄이 진짜 그 타입을 만드는가"** 하나로
좁혀집니다.

**[2026-09-03 실측 각주, M6 `Slot<T>` 타입(round15 `H6-18`)]** 위 표의 첫 행
"같은 인자로만 재귀"에는 **상호 재귀 alias 그룹**도 포함된다 —
`Slot<T>` ↔ `SlotElement<T> = T | State<T> | Slot<T>`(**[2026-09-07 마커 — 사용자 결정]** 지금은 입력 `SlotElement<T> = T | StateMarker<T> | SlotMarker<T>` / 출력 `SlotItem<T> = T | State<T> | Slot<T>` 둘, 8.11)는 정상이다. 단 그
그룹 안에서 **메소드 제네릭을 인자로 받는 alias**(`SlotUpdateFn<Item, T, UD>`를
`List: <Item, UD>(…)` 안에서 쓰는 형태)는 "Recursive type being used with
different parameters"로 **거부**된다(에러 — 조용한 손실은 아님). 처방은 그
alias를 메소드 시그니처에 인라인하는 것(`quad-types/src/init.luau`의 `Slot<T>`).

### 그래서 우리가 하는 것 — ① 명시적 타입 바인딩 강제

**파생 State를 만드는 자리마다 결과 타입을 `:` 주석으로 명시합니다.**

```lua
-- ✅ 이렇게
local label: State<string> = count:Compute(function(c) return tostring(c:Get()) end)

-- ❌ 이렇게 두면 이후 코드 전체의 타입 체크가 사라짐
local label = count:Compute(function(c) return tostring(c:Get()) end)
```

주석이 그 한 줄의 RHS를 검증해주진 않지만(그게 위의 구멍),
**다운스트림에는 정확히 바인딩됩니다** — 실측으로 확인:
잘못된 사용(`local bad: number = label:Get()`)도, 없는 메소드
호출(`label:NoSuchMethod()`)도 정상적으로 에러가 납니다. 그래서
"한 줄만 못 믿고 나머지 코드베이스 전체는 안전"한 상태가 됩니다.

이건 **API 문서/예제/튜토리얼에도 그대로 반영해야 하는 관례**입니다
(사용자가 무주석으로 쓰면 조용히 타입 안전성을 잃으므로) —
`archive/surveys/2026-08-06-documentation-plan.md`/`archive/surveys/2026-08-06-documentation-content-map.md`가
문서 작성에 들어갈 때 이 관례를 초심자 트랙에 넣을 것.

### 그래서 우리가 하는 것 — ② 타입 선언은 "데이터부/메소드부" 쪼개기

위 1번과 별개로, **콜백 파라미터가 무주석일 때 추론이 안 되는 문제**는
진짜로 풀립니다. 원인은 "로컬 제네릭 `U`를 가진 메소드가 자기를
재귀 참조하는 타입의 필드로 선언돼 있다"는 것이고, 그 필드가 참조하는
self 타입에서 자기 자신(`Compute`)을 빼면 됩니다:

```lua
export type StateData<T> = {
	Get: (self: StateData<T>) -> T,   -- 자기 자신만 재참조(Compute를 모름)
}
export type State<T> = StateData<T> & {
	Compute: <U>(self: StateData<T>, fn: (self: StateData<T>) -> U) -> State<U>,
	-- self / 콜백 파라미터 둘 다 StateData<T>를 가리킴
}
```

- 이러면 `state:Compute(function(s) return s:Get() * 2 end)`가
  **무주석으로 통과**하고, `s`에 대한 타입 체크도 진짜로 살아있습니다
  (없는 필드 접근하면 정상적으로 에러남).
- **코드 생성이 필요 없습니다.** `State<T>`는 여전히 진짜 제네릭이고,
  손으로 쓰는 타입 선언이 하나 늘 뿐입니다. (한때 검토했던 "T별로
  구워서 인라이닝"은 채택 안 함 — 0번 대전제 위반이고, 제네릭을
  없애버려서 나중에 Luau가 고쳐져도 수혜를 못 받음.)
- **[2026-08-29 M2 단위 4 실측] `:Apply`의 파라미터는 교집합 오버로드로 선언한다** —
  `(<U>(self, fn: (State<T>) -> U) -> U) & ((self, obj: { __apply: (any, any) -> any }) -> any)`.
  유니온 하나(`((State<T>) -> U) | { __apply: … -> U }`)로 두면 `Blocker`처럼 필드가
  더 있는 객체가 제네릭 `U` 자리에서 너비 서브타이핑을 못 받아 `state:Apply(blocker)`가
  strict에서 막힌다(인덱서 `[string]: any`로 열어도 같다 — `luau-test/done/26-*`).
  객체 쪽 반환이 `any`라 결과는 명시 주석(①과 같은 관례). `archive/v2-initial-implementation/m2-implementation-round11.md` `H-179`.
- **캐비엇**: 콜백이 받는 `s`는 `StateData<T>`라 `Compute`/`With`가
  없습니다. 콜백 안에서 다시 `s:Compute(...)`를 부르는 자리
  (`:Apply`의 factory가 대표적)는 이 방식으로 못 풀고
  `function(self: State<T>)`처럼 파라미터 주석이 필요합니다 —
  다만 `:Apply`는 이미 "이름 붙인 재사용 팩토리"를 권장하는 자리라
  (`tween-plan.md`의 `Animate`, `base/operator-plan.md`의
  `Sum`류) 그런 팩토리는 최상위 함수 선언이라 자연히 주석을 답니다.

### 그래서 우리가 하는 것 — ③ 선언 스타일: 인라인 대신 `typeof(named function)`

**[2026-08-15 추가, 근거: `audit/types/type-recursive-issue-with-typeof/REPORT.md`]**
①②와 별개로 추가 검증된 **선언 스타일 규약**입니다 — ①의 "명시 바인딩
강제" 원칙을 대체하지 않고, 그 위에 얹히는 보강입니다.

재귀 메소드(`Compute` 등)를 타입 안에 **인라인 제네릭 시그니처로 직접
쓰지 않고**, 이름 붙은 top-level 함수로 선언한 뒤 `typeof(그함수)`로
필드 타입만 참조하면:

```lua
-- ✅ 이렇게 (인라인 대신 이름 붙은 함수 + typeof)
local function Compute<T, U>(self: State<T>, func: (State<T>) -> U): State<U>
	return nil :: any
end
type State<T> = {
	Get: typeof(Get),
	Compute: typeof(Compute),
}

-- ❌ 이렇게 두면 반환 타입이 `Unifiable<Error>`로 샘(①이 다루는 원래 문제)
type State<T> = {
	Get: (self: State<T>) -> T,
	Compute: <U>(self: State<T>, func: (State<T>) -> U) -> State<U>,
}
```

**LHS 명시 주석 없이도 다운스트림이 정확히 타이핑됩니다** — 체이닝
깊이 50, 타입이 바뀌는 체이닝(number→boolean→string→number), 콜백
안에서 self를 다시 호출하는 중첩까지 전부 실측 확인(위 REPORT `2`~`3`절).
비용 없음(50단 체이닝 `luau-analyze` 0.02초 안팎, hover 타입 크기도
깊이와 무관하게 일정).

**바뀌지 않는 것**:
- **콜백 파라미터는 여전히 명시 주석 필요**(`function(a0: State<T>)`) —
  ②의 "쪼개기"가 다루던 문제는 별개이고, `typeof`가 대신 풀어주지
  않습니다. 무주석이면 자유 타입 변수(`a0: unknown`에 가까움).
  **[2026-08-15 추가 확인, `audit/types/type-recursive-issue-try-callback/`]**
  사용자 요청으로 이 캐비엇을 뚫을 방법이 있는지 type function/메타테이블/
  오버로드/제네릭 디폴트 등 20개 formulation으로 재시도했으나 quad의
  `state:Compute(fn)` 단일 호출 모양을 유지한 채로는 여전히 못 뚫음(REPORT
  TL;DR 참고). 부수적으로 원인 이해가 한 단계 더 정확해짐 — 이 실패는
  "재귀 자기참조 특유의 문제"가 아니라 **"제네릭이 관여하는 함수 호출의
  인자로 넘긴 함수 리터럴엔 Luau가 컨텍스트 타입을 전파하지 않는다"**는
  더 일반적인 한계임(재귀가 전혀 없는 `Map<T,U>(arr:{T}, fn:(T)->U)`류
  콜백도 무주석이면 동일하게 샘). 재귀는 이 위에 얹혀 실패 양상을
  "완전 무주석"에서 "구조적 duck-typing 오염"(정상 호출조차 타입에러)으로
  악화시키는 부가 요인. `T`를 명시 중간 변수로 먼저 고정하거나 재사용
  가능한 monomorphize 헬퍼 함수를 거치면 실제로 추론이 살아나는 것도
  확인했지만(재귀형·quad 실제 계약·중첩 self 호출까지 검증), 둘 다
  `state:Compute(fn)`(콜론 호출 = `state.Compute(state, fn)` 단일 호출)을
  "먼저 특수화된 함수를 얻고 그걸 다시 호출하는" 2단계 체인으로 바꿔야만
  작동해 0번 대전제로 채택 안 함.
  **[2026-08-15 후속 조사, 같은 폴더 REPORT 11번 절]** `/code-review`
  지적으로 이중 꺾쇠 명시 인스턴스화(`state:Compute<<T,U>>(fn)`, 코퍼스에
  `store:Of<<T>>`류로 존재하는 문법 — 당시 예시였던 `AttrKey<<T>>`는
  2026-09-03에 제네릭을 벗었다)도 재검토 — **leaf(비-중첩)
  호출에 한해 콜백 파라미터 무주석 추론이 실제로 성립하고 sound함을
  확인**(②쪼개기 + `Get` 필드의 명시 `read` modifier + 매 호출 T·U 전부
  명시가 함께 필요, 셋 중 하나라도 빠지면 스퓨리어스 진단이나 duck-typing
  함정으로 되돌아감). 이 역시 **채택 안 함** — 매 호출마다 이미 self로부터
  결정되는 `T`까지 중복 명시해야 하고 `U`(콜백을 쓰기도 전에 그 반환
  타입)를 미리 선언해야 하는 부담이 지금의 "파라미터에 타입 하나만
  주석" 관례보다 크고, `:Apply` 중첩 자기호출(§1②가 이미 캐비엇 건 자리)엔
  여전히 안 통해 규칙이 하나로 안 줄고 오히려 둘로 늘어나며, 부분
  인스턴스화(`<<U만>>`)는 이름이 아니라 선언 순서로 바인딩돼 이 재귀형에서
  아예 내부 에러로 깨짐. 상세 근거·모든 formulation은 REPORT 11번 절.
- **명시 LHS 오타입 그 줄 자체는 여전히 못 잡습니다**(`wrong: State<boolean>
  = test:Compute(...)`처럼 대입 줄 자체에 틀린 타입을 달면 그 줄은
  통과 — 다운스트림에서만 잡힘). ①이 이미 명시한 구멍과 정확히 같은
  종류로, **이 규약이 그 구멍을 메워주지 않습니다** — "명시 바인딩
  관례를 완화할 수 있다"는 뜻이 절대 아닙니다.
- **옛 솔버는 ③의 `typeof(Compute)` 선언 자체를 거부합니다**(①이 이미
  겪는 것과 같은 문제 — `--solver=old`에서 "Recursive type being used
  with different parameters"로 선언 시점에 막힘, 실측:
  `type-recursive-issue-with-typeof/spikes/
  19-oldsolver-crosscheck-rejects-typeof.luau`). ③을 관례로 채택해도
  §9의 "M0 실착수 때 실제 에디터 환경(`luau-lsp`)에서 새 솔버 확정"
  전제는 그대로 유효 — ③이 이 요구사항을 없애주지 않습니다.

**시도했지만 채택 안 함 — `setmetatable<{...}, {__index: typeof(...)}>`**:
콜백 파라미터 자동 추론까지 노리고 `Modifier`의 `__index`+`table.clone`
체이닝(§7)과 같은 계열로 확장을 시도했으나, quad의 실제 계약(콜백이
self 핸들 자체를 받음)에서 **콜백 반환 타입이 self의 원래 T와 다르면
(= `Compute`가 존재하는 이유 그 자체) 올바른 대입에도 모순되는 진단
두 개가 동시에 남는 Luau 0.733 솔버 버그**를 만남 — `setmetatable`
없이 순수 `typeof`만 쓰면 같은 시나리오가 깨끗이 통과하므로, `typeof`
자체가 아니라 `setmetatable` 경로 특정 문제로 좁혀짐. 최소 재현
9줄: REPORT 5-3절.

### 영향 범위

| API | 선언 스타일 | 파라미터 추론 | 반환 타입 안전성(LHS 무주석 시) |
|---|---|---|---|
| `state:Compute(fn)` | 인라인 + 쪼개기 | 쪼개기로 자동 해결 | ❌ 명시 바인딩 필요 |
| `state:Compute(fn)` | `typeof(named fn)`(③) | 콜백 파라미터 명시 주석 필요 | ✅ 무주석이어도 안전(다운스트림) |
| `state:With(...)` | 인라인 + 쪼개기 | 쪼개기로 해결(이형 dep 포함) | ❌ 명시 바인딩 필요 |
| `state:Apply(factory)` | 인라인 | factory 파라미터 주석 필요 | ❌ 명시 바인딩 필요 |
| `Effect(fn, ...deps)` | — | 해당 없음(자유 함수) | 해당 없음(반환이 재귀 타입 아님) |
| `state:Observer(fn)` | — | 해당 없음(로컬 제네릭 없음) | 해당 없음(`Observer` 반환) |
| `tween:Mapped(fn)` | 인라인 제네릭 메소드 | — | ❌ **조용히 통과**(아래 `H-24`) |
| `tween:Mapped(fn)` | `typeof(named fn)`(③) | 콜백 파라미터 명시 주석 필요 | ✅ 안전 |

**⭐ [2026-08-24 추가, 6라운드 손 트레이싱 `H-24` — 실측] `Tween<T>:Mapped`가
이 표에서 빠져 있었다.** 확정된 시그니처 `tween:Mapped(fn: (T) -> U): Tween<U>`는
위 1번이 *"이것만"* 문제라고 못박은 모양(`Foo<T>` 안에서 `-> Foo<U>`)과 **글자
그대로 같은데**, 이 문서도 `base/tween-plan.md`도 그 사실을 몰랐다(양쪽 grep 0건).

실측:
```lua
--!strict
export type Tween<T> = { Value: T, Mapped: <U>(self: Tween<T>, fn: (T) -> U) -> Tween<U> }
local t = (nil :: any) :: Tween<number>
local mapped = t:Mapped(function(x: number) return tostring(x) end)
local wrong: number = mapped.Value   -- Tween<string>.Value는 string → 에러여야 정상
```
`luau-analyze` → **진단 0건**(조용히 통과). 같은 검사를 ③(`typeof(named function)`
선언)으로 바꾸면 `TypeError: Expected this to be 'number', but got 'string'`으로
**정상적으로 잡힌다** — 즉 **기존 완화책이 그대로 통하는데 아무도 적용을
지시하지 않고 있었다.** 새 설계 결정은 필요 없다.

(§6의 `type function`을 거친 값과는 다른 문제다 — `Mapped`는 `type function`을
안 거치는 순수 제네릭 메소드다. 같은 각도로 최근 확정 표면을 훑어봤고
`state:Gate(setup)`/`EpochMap`/`Effect`는 **전부 이 패턴이 아니라 무관**했다 —
셋 다 제네릭 self를 다른 타입 인자로 반환하지 않는다.)

`state:With(...)`/`state:Apply(factory)`도 원리상 ③으로 같은 이득을
받을 것으로 예상되나(둘 다 `Compute`와 같은 "재귀 자기 반환" 모양),
**아직 개별 실측은 안 함** — 실제로 base pseudocode에 ③을 반영할 때
같이 확인할 것.

**`Effect`/`Observer`는 이 문제와 무관합니다** — 한때 0-Y가 "같은
lazy 핸들 계약을 공유하니 같이 걸린다"고 서술했으나 실측 결과 아니었음
(각각 자유 함수라서, 그리고 로컬 제네릭 반환이 없어서).

### 언제 풀리는가 — 지금 그대로 두면 자동으로 풀림

- **Luau RFC**: [`relax-recursive-type-restriction`](https://rfcs.luau.org/relax-recursive-type-restriction.html)
  — 완화 근거로 "This pays for itself in the considerable gain in
  expressivity gained for users of the type system"을 명시. RFC가
  직접 드는 "지금은 거부되는" 예시가 `Promise<T>.andThen:
  <U>(self: Promise<T>, callback: (T) -> Promise<U>) -> Promise<U>`로,
  **우리 `Compute`와 글자 그대로 같은 모양**입니다.
- **완화 메커니즘은 순수 내부 변경**("타입 별칭을 진짜 type function처럼
  취급해 lazy expansion") — **사용자 문법 변경 없음.** 즉 지금 우리가
  쓰는 선언 그대로 두면, Luau 쪽이 고쳐지는 순간 **코드 변경 없이**
  올바르게 풀립니다.
- **추적**: [`luau-lang/luau#2380`](https://github.com/luau-lang/luau/issues/2380)
  ("Allow recursive generic types to differ", 2026-08-13 기준 열려
  있음). 이게 닫히면 이 절의 ①(명시 바인딩 강제)을 재검증하고,
  불필요해지면 관례를 풀 것.
- **참고 — 옛 솔버는 이 패턴을 선언 시점에 거부**했습니다(`--solver=old`).
  새 솔버는 선언을 받아주지만 위처럼 조용히 새는 중간 상태입니다.
  즉 RFC의 완화가 **선언 검사까지는 들어왔고 인스턴스화까지는 아직**인
  것으로 보입니다.

### 미리 대비해 둘 것 — 없음

RFC가 순수 내부 변경이고 우리 선언이 이미 그 대상 모양이므로,
"미래에 자연히 등록되도록 플레이스홀더를 심어두는" 종류의 작업은
**필요 없다는 게 실측 결론**입니다. 오히려 지금 뭔가 심어두는 게
0번 대전제 위반입니다.

---

## 2. `Modifier.Overridden`의 서브타입 합성은 정적 체크 포기

**근거: `luau-test/done/09-type-modifier-overridden-subtype.luau`**

`FrameModifier`가 `GuiObjectModifier`의 서브타입이어야 자연스러운데,
필드 setter 메소드의 반환 타입이 각각 자기 자신이라 같은 이름 필드끼리
반환 타입이 갈려 구조적 서브타이핑이 깨집니다 — 실측으로 재현 확인.

**우리가 하는 것**: `Modifier.Overridden`의 시그니처를 `(...: any): any`류로
느슨하게 열어 정적 체크를 포기(fallback이 정상 작동함도 같이 확인됨).
상세는 `base/modifier-plan.md` 9-2번 절.

---

## 3. `AttrKey<<T>>` 제네릭 키의 값 타입 narrowing은 안 됨

**근거: `luau-test/done/12-type-attribute-generic-key-narrowing.luau`**

`[AttrKey<<T>> "name"] = value`에서 `T`가 이름별로 고정되지 않고
호출마다 독립 추론돼 narrowing이 전혀 강제되지 않음 — 실측으로 "안 됨"
확정.

**우리가 하는 것**: `base/attribute-plan.md`가 이미 예비해둔 fallback을
채택 — 정적 체크가 필요하면 `BooleanAttr` 같은 **타입 패밀리**가
유일하게 믿을 수 있는 경로. **[2026-09-03 종결]** 그 결론이 표면으로 굳었다:
`AttrKey`는 제네릭을 벗고 무타입 프리미티브가 됐고, 패밀리는 배열부
슈가 `BooleanAttr(name, value: boolean | State<boolean> | None)`로
타입을 시그니처에서 진다(`attribute-plan.md` 머리 배너, round16 `H10-15`).

---

## 4. `Source(default)`/`Ref(default)`의 nilable 캐비엇은 타입으로 못 막음

**근거: `luau-test/done/14-type-nilable-default-overload.luau`**

`default` 생략이 `T`가 nilable일 때만 안전하다는 캐비엇을 함수
오버로드(교차 타입)로 막으려던 스케치는, 의도한 오용은 정확히 막지만
**정상 nilable 사용례까지 같이 막아** 채택 불가.

**우리가 하는 것**: 타입으로 강제하지 않고 문서 경고(UB)로 유지 —
`base/bind-system-plan.md`의 해당 절. 새 설계 결정이 필요한 항목은
아님(대안이 이미 존재).

---

## 5. `store.key` 레코드 필드 타이핑 — ⛔ 이 접근은 폐기됨 (2026-08-25)

> **⭐⭐ [2026-08-25 폐기] `WrapStore`/`ProcessStoreType`로 결과 타입을
> **합성**하는 접근 자체가 사라졌습니다.** 지금 Store는 **타입 함수를 안
> 쓰고** 타입 인자에 `Source<T>`를 직접 써서 **평범한 레코드**로
> 타이핑합니다(같은 날 `index<>`/`keyof<>` + 팬텀 필드로 가는 안을
> 넣었다가 위 §0 원칙에 따라 철회했습니다 —
> `archive/store-value-field-redesign-withdrawn.md`) —
> `base/store-plan.md`의 "`store.key` 레코드 필드 타이핑" 절이 소스,
> 뒤집힌 원문은 `archive/store-value-field-redesign-withdrawn.md`.
> 아래는 그 접근이 살아 있던 동안의 실측 기록이고, **`type function`
> 자체의 성질**(API 시그니처, 재귀 호출 한계)은 여전히 유효합니다.
>
> **왜 폐기됐나**(7라운드 `H-75`/`H-76` 실측): (1) 합성 결과가 **평평하면**
> `store.key:Compute(무주석 콜백)`이 깨진다 — 아래 1번의 ②쪼개기를
> `type function` **안에서도** 해야 한다는 뜻인데 그게 문서 어디에도
> 없었다. (2) `type function`은 **바깥 타입 별칭을 참조하지 못해**(**[2026-11-19 정정: 지금 체커는 참조한다 — §0 정정 참고]**)
> `Source<T>` 전 표면을 구조적으로 중복 작성해야 하고, **메소드 self
> 파라미터가 불변**이라 필드 하나만 어긋나도 `store.key`가 `State<T>`
> 파라미터 자리에 안 들어간다. 스파이크 `16`은 그 대입을 한 번도
> 해보지 않았다.

**[2026-08-15 확정, 근거: `luau-test/rewrite-required/16-type-store-key-typefunction.luau`,
`audit/types/type-recursive-issue-with-typeof/REPORT.md` 6-1절 — 폐기 전 기록]**

`Store<T>` → `{[K]: Source<V>}` 합성을 Luau `type function`으로 하는
설계(`archive/surveys/2026-08-06-pre-implementation-audit.md` 1-10)는 그 시점 **설계와 실측 둘 다
확정**이었습니다. 원래 스파이크가 깨졌던 이유는 설계 문제가 아니라
**`types.newfunction`의 API 버전 드리프트**였습니다 — 시그니처가
`(parameters: {head: {type}?, tail: type?}, returns: {head: {type}?,
tail: type?}?, generics: {type}?): type`로 parameters/returns 둘 다
**레코드**를 받는데, 원래 스파이크는 배열(`{ ty }`)을 그대로 넘기고
있었습니다. self 파라미터는 `types.newtable()`이 돌려주는 **뮤터블
핸들 자기 자신**을 그대로 참조하면 됩니다(나중에 `setproperty`로
채워도 핸들이라 소급 반영됨).

수정 후 `ProcessStoreType<{ty:string, count:number}>`가 정확히
`{ty: Source<string>, count: Source<number>}` 구조를 만족하고, 음성
대조군(틀린 타입 `Get`/`Set`, 존재하지 않는 메소드) 전부 정확히
에러납니다. 에러 메시지도 `t1 where t1 = { Get: (t1) -> string, ... }`처럼
`<Cycle>` 없이 한 단계로 표기돼 아래 1번의 `typeof` 간접참조보다
오히려 읽기 쉽습니다.

**참고 — 1번(재귀 제네릭 반환 leak)과의 관계**: `type function`으로
`Compute<U>: State<U>`처럼 **자기 자신을 재귀 호출**하는 것(1번 문제
자체를 이 메커니즘으로 우회하는 것)은 별도로 시도해봤으나 막다른
길이었습니다 — 제네릭 인자가 아직 구체화되지 않은 채로 type function이
자기 자신을 호출하면 `stack overflow`로 즉시 크래시합니다(type
function은 구체 타입에 대해서만 동작하는 실행 모델이라, RFC가 별칭에
주려는 "진짜 lazy expansion"과 다름 — `types` 라이브러리에 지연 적용을
표현하는 API 자체가 없음). 이 항목(레코드 필드 합성)과 1번은 **서로
다른 문제**이고, `type function`이 도와주는 건 이쪽뿐입니다. 상세는
`audit/types/type-recursive-issue-with-typeof/REPORT.md` 6-2절.

---

## 6. `type function`을 거친 값은 이후 제네릭 self 메소드 체이닝이 조용히 깨짐

**[2026-08-19 신설, 근거: `quad-types-plan.md`, 실측 `luau-test/23`]**

### 무엇이 안 되는가

값의 **정적 타입**이 한 번이라도 `type function`을 거치면(설령 그
`type function`이 입력을 그대로 반환하는 순수 패스스루라도), 그 뒤
그 값에 **제네릭 self 파라미터를 쓰는 메소드**(`<Self, P>(self: Self,
...) -> Self & P`류, `AddPlugin`이 실제 사례)를 부르면 진단이 조용히
깨집니다:

```lua
type function CheckVersion(t: type): type
	return t -- 순수 패스스루 — 재구성 없음
end

local checked: CheckVersion<Quad> = ... -- 여기까진 정상
local extended = checked:AddPlugin(somePlugin) -- 여기서 깨짐:
-- TypeError: Expected this to be exactly 'P & Self', but got 'P & Self'
-- (양쪽이 글자 그대로 같은, 의미 없는 진단)
```

**핵심은 "재구성"이 아니라 "이력"입니다** — `types.newtable()`로 새로
조립한 타입만 문제인 게 아니라, `return t`로 원본을 그대로 돌려줘도
똑같이 깨집니다. 값이 `type function` 호출을 거쳤다는 사실 자체가
이후 제네릭 self 추론을 방해하는 것으로 보입니다(정확한 내부 메커니즘은
미상 — 솔버가 type function 출력을 "불투명한" 타입으로 취급해 self
단일화에 필요한 정보를 잃는 것으로 추정됨).

### 그래서 우리가 하는 것

검증/변형용 `type function`은 **원본 타입을 절대 반환하지 않는다** —
성공 시에도 트리비얼한 마커(`types.singleton(true)` 등)만 반환하고,
그 결과를 원본과 **완전히 격리된 별도 필드**로만 노출합니다:

```lua
-- ✅ 원본 T는 type function을 한 번도 안 거침
type CheckedQuad<T, Pattern> = T & { __versionCheck: CheckVersion<T, Pattern> }

local checked: CheckedQuad<Quad, "0.0.0"> = ...
local _ = checked.__versionCheck -- 강제 평가(아래 캐비엇 참고)
local extended = checked:AddPlugin(somePlugin) -- 안 깨짐 — checked의 T 부분은 순수함
```

`quad-types-plan.md`의 "`CheckedQuad<T, Pattern>`" 절에 전체 배선과 실측
과정이 있습니다 — ①`error()` 대신 `print`+`types.never`, ②검증은 함수
본문 로컬 타입 별칭이 아니라 리턴/필드 타입 표현식 자체에 박아 넣어야
호출부마다 재평가됨, ③(이 항목) 원본을 절대 반환하지 않고 별도 필드로
격리, 세 가지가 함께 필요합니다. **[2026-08-19 후속]** 실제 버전 매칭
로직(`CheckVersion`)은 quad에 종속되지 않은 별도 패키지
`type-version-check`로 분리됐지만, 이 항목이 다루는 "패스스루도 이력만으로
오염된다" 함정과 그 회피(별도 가상 필드 격리)는 그대로 유효합니다.

### 언제 마주치는가

`AddPlugin`처럼 **제네릭 self 파라미터**를 쓰는 메소드가 있는 타입에,
`type function` 기반 검사/변형을 적용하려는 모든 자리 — quad에서는
지금 `quad-types`의 `CheckedQuad<T, Pattern>`이 유일한 실사례지만, 앞으로
비슷한 "타입 레벨 게이트 + 체이닝 가능한 API" 조합을 설계할 때마다 재발할
수 있는 일반 패턴입니다. 아래 §8 체크리스트에 항목 추가.

---

## 7. 성립이 확인된 것 (안심해도 되는 것)

한계만 모아두면 "타입이 다 안 되는구나"로 오독되기 쉬워서 같이 적습니다.
아래는 **실측으로 통과 확인**된 것들이라 다시 의심하지 말 것:

- **`Source<T>`가 `State<T>`를 구조적으로 만족**(서브타입으로 그대로
  넘길 수 있음) — `luau-test/done/08`. 단 **단방향 의존을
  유지해야 함**(`State<T>`가 `Source`를 참조하면 안 됨 — 두 제네릭
  별칭의 상호 재귀는 솔버가 취약한 패턴. **[2026-09-03 범위 한정]** 이
  경고는 **서브타입 호환이 걸린 쌍**에 한한다 — 같은 인자로만 도는 순수
  데이터 조합의 상호 재귀 그룹(`Slot<T>` ↔ `SlotElement<T>`)은 정상, §1
  "정확한 경계" 각주와 §8 8번).
- **`PreRef<T>`가 `Ref<T>` 자리에 대입 가능** — `luau-test/13` A섹션.
  **[2026-08-14 아홉 번째 세션] `PostRef<T>`도 완전히 같은 관계**(같은
  `Ref` 런타임 재사용, 브랜드 태그만 다름 — `base/ref-plan.md`의
  "`PostRef`" 절) — `13`은 지금 `rewrite-required/`라 재작성할 때
  `PostRef`도 같이 커버할 것.
- **Modifier의 제네릭 `__index` + `table.clone` 체이닝** — `luau-test/done/17`.
- **콜백 파라미터/본문의 타입 체크**(1번의 쪼개기 적용 시) — 진짜
  살아있음. **⚠️ [2026-08-25 경계 명시, 7라운드 `H-96`] 단 trailing deps가
  붙으면 dep 파라미터엔 주석이 필요하다** — deps가 0개면 콜백 파라미터가
  무주석으로 추론되지만, `:Compute(fn, a, b)`처럼 trailing deps가 붙는
  순간 그 dep 파라미터들은 해소되지 않아 `Consider annotating the return`이
  뜬다. ②쪼개기가 푸는 범위 **밖**이다.
- **명시적 제네릭 인스턴스화 `f<<T>>(...)`가 값 호출부에서 동작**한다
  — 콜론 메소드에서도 된다(**[2026-08-25 실측]**, 7라운드 `H-73`이
  "문법이 없다"고 단정했던 것을 뒤집음). 자세한 건
  `base/store-plan.md`의 "타입 추론 문제" 절.
- **⭐ [2026-08-25 실측] 싱글톤 보존 — 타입 후보 중에 싱글톤이 있으면
  `string`으로 안 뭉개진다.** `index<>`/`keyof<>` 기반 키 타이핑 전체가
  이 성질에 기대고 있어서 따로 확인했다:

  | 선언 | `f("bbb")`의 `T` | 진단 |
  |---|---|---|
  | `f<T>(input: T): T` | `string` ❌ 뭉개짐 | 없음 |
  | `f<T>(input: T & string): T` | `unknown` ❌ | 없음 |
  | `f<T>(input: T & ""): T` | `"bbb"` ✅ | **에러**(교집합이 빔) |
  | **`f<T>(input: T \| "" \| string): T`** | `"bbb"` ✅ | **없음** ✅ |
  | **`f<T>(input: T & ("A" \| "B")): T`** | `"B"` ✅ | 범위 밖이면 정확히 걸림 ✅ |

  **[2026-08-25] 다만 quad는 이 성질에 기대는 설계를 채택하지 않았다** —
  `K & keyof<...>` 기반 Store 타이핑은 같은 날 철회됐다(위 §0). 아래는
  Luau 자체의 성질로만 기록해둔다. 사용자 관찰:
  *"K& 를 걸고 유니온 스트링을 걸면, K 가 싱글톤으로써, string 으로
  뭉개지지 않고 전해진다."* 대조 전량은
  `audit/types/type-store-index-keyof/REPORT.md`.
- **⛔ 타입 레벨 `__call`은 죽은 경로다**(**[2026-08-25 실측]**) — `self`를
  못 받고(`Argument count mismatch`), `typeof(f<<T>>)`로 타입 인자를
  실어 나르는 것도 실패한다. 그래서 콜러블 팩토리는 `__call`이 아니라
  **지정된 필드**로 자기를 노출한다(`base/source-state-plan.md`의
  "`state:Apply(factory)`" 절).

---

## 8. 새 타입/API를 설계할 때 체크리스트

1. **자기 이름을 다른 타입 인자로 감싸 반환하는가?**(`Foo<T>` 안에서
   `-> Foo<U>`) → 1번 한계에 걸림. 설계를 바꾸지 말고(0번 대전제),
   메소드를 인라인 대신 이름 붙은 함수 + `typeof`로 선언(1번 ③)하고,
   그래도 명시 바인딩 관례는 그대로 문서에 같이 적을 것 — ③은 ①을
   대체하지 않음. **⚠️ ③은 반환 타입 안전성(LHS 무주석 다운스트림)만
   고쳐줍니다 — 콜백 파라미터 자동 추론이 같이 필요하면 이것만으론
   부족하니 바로 아래 2번도 같이 볼 것.**
2. **로컬 제네릭을 가진 메소드가 재귀 타입의 필드인가?** → 콜백
   파라미터 자동 추론이 필요하면 1번의 "쪼개기"(`XxxData<T>` /
   `Xxx<T>` 분리)를, 반환 타입 안전성이 우선이면 1번 ③(`typeof`)을
   적용할 것 — 필요하면 병행 가능(개별 검증은 아직 안 됨, 위 "영향
   범위" 표 참고). **`setmetatable<{...}, {__index: typeof(...)}>`로
   확장해 두 이득을 한 번에 얻으려 하지 말 것** — quad의 self-핸들
   콜백 계약에서 솔버 버그를 만남(1번 ③의 "시도했지만 채택 안 함"
   참고). **콜백 파라미터 무주석 자동 추론 자체가 필요하면**(쪼개기로
   해결 안 되는 자리, 예: `:Apply`의 factory) `audit/
   type-recursive-issue-try-callback/`이 전방위로 재시도했지만
   quad가 채택할 만한 방법은 못 찾음(REPORT 결론) — 지금은 명시 주석
   관례를 유지할 것.
3. **제네릭 키로 값 타입을 좁히려 하는가?** → 3번, 안 됨. 타입
   패밀리를 쓸 것.
4. **서브타입 관계인 두 타입을 합성하려 하는가?** → 2번, 메소드 반환
   타입이 갈리면 깨짐.
5. **타입으로 오용을 막으려 하는가?** → 4번 사례처럼 정상 사용례까지
   막는 경우가 흔함. 막기 전에 정상 사용례를 반드시 같이 테스트할 것.
6. **위 어디에도 안 걸리는데 안 되는 것 같다** → `luau-test/`에
   스파이크를 추가하고 실측할 것. **추론만으로 "된다/안 된다"를
   확정하지 말 것** — 이 문서의 항목 중 여러 개가 "된다고 믿었다가
   실측에서 뒤집힌" 것들입니다.
7. **`type function`으로 검사/변형한 값에 제네릭 self 메소드
   (`<Self,P>(self:Self,...)`류)를 나중에 부를 계획인가?** → 6번 한계에
   걸림. 그 `type function`이 원본 타입을 조금이라도 반환하면(패스스루
   포함) 안 됨 — 검사 결과는 원본과 절대 안 섞이는 별도 필드로 격리하고,
   원본 타입 자체는 `type function`을 아예 거치지 않게 할 것.
8. **[2026-09-03 신설, `H6-18`] 상호 재귀 alias 그룹(`Slot<T>` ↔
   `SlotElement<T>`류) 안에서 메소드 제네릭(`<Item, UD>`)을 인자로 받는
   alias를 따로 뽑았는가?** → "Recursive type being used with different
   parameters"로 **거부**된다. 그 시그니처는 메소드 자리에 인라인할 것
   (§1 "정확한 경계" 각주).
9. **[2026-09-04 신설, M7 단위 ④] 자기 타입을 참조하는 함수 필드를 가진
   테이블을 유니언 슈퍼타입에 대조하는가?** → 유니언의 어느 멤버가 **같은
   이름의 함수 필드**를 가지면 새 솔버가 다른 필드의 불일치를 무시하고
   통과시킨다(8.9절). 마커로 소속을 검사하려면 그 테이블의 함수 필드에서
   자기 참조를 빼거나(`Apply: (self: any, factory: (any) -> U)`), 이름 충돌을
   생성기 게이트로 막을 것.

10. **[2026-09-04 신설, M8 단위 ①, round18 `H-317`] nominal 하위 타입(교집합
   마커 — `PreRef<T> = Ref<T> & { read __quadPreRef: true }`)이 있는 타입의 self
   반환 메소드는 `<Self>(self: Self, …) -> Self`로** — 반환을 `Ref<T>`로 고정하면
   첫 체이닝에서 마커가 증발한다. `RefMethods<Self, T>` 별칭으로 빼는 형태는
   8번의 재귀 별칭 인자 한계에 걸리므로 메소드 자리의 제네릭으로 둔다.
> **실측 방법 주의**: `luau-analyze`가 진단 0건이어도 타입이 제대로
> 해소됐다는 뜻이 아닙니다(1번이 정확히 그 사례). **`luau-analyze
> --annotate`로 추론된 실제 타입을 눈으로 확인**하고, 가능하면
> "일부러 틀린 타입에 대입해서 진짜 에러가 나는지" 음성 대조군을
> 같이 둘 것.

---

## 8.5. 대형 생성 타입은 체커의 `LuauTarjanChildLimit`(기본 10000)을 넘는다

> **[2026-10-20 — 3.4.0]** 이 절의 대상(생성 `Declaration`·`DeclarationMapper`·`DeclarationModifier`)은 지워졌다. 3.4.0 표면의 한도 상황은 8.40.

**[2026-09-06 보강 — round20 `H-337`]** 한도 플래그는 증상별로 다르다: GuiObject 계열
10클래스의 Param/Modifier에 숏핸드 키 넷을 얹자 `export type D`가 "too complex"였고,
Tarjan·TypeInfer 상향은 무효, **`LuauSolverConstraintLimit`**(기본값 작음)을 100만으로
올리면 클린(1.9s, 음성 5/5 유지) — `scripts/test.sh` 넷째 플래그였다(**[2026-09-07 마커, round3 `H-435`]** 8.11로 슬롯 유니언이 줄자 이 플래그 없이 클린이라 test.sh에서 제거 — 다시 나면 되살린다). 8.8절의 "올리면
지점만 옮겨감"은 재귀 메소드 테이블을 유니언에 넣었을 때(M7 ③)의 관측이고, `State<T
| Tween<T>>` 멤버(M11 `H-334`)는 이 플래그로도 안 풀렸다 — 증상마다 한 번씩 재봐야 한다.

**[2026-09-02 실측, `H-305` (d′) 반영 중]** 생성된 `export type D`/
`DeclarationMapper`(31클래스 × `<Class>Param<E>` 인스턴스화, 클래스당 필드 40~60개 ×
4-유니언)는 **별칭 선언이 존재하는 것만으로**(참조 안 해도) luau-lsp/새
솔버가 `Internal error: Code is too complex to typecheck!`를 낸다. 이분
실측: 별칭을 클래스별 소형 별칭으로 쪼개 합성해도 **무효**(총 정규화
작업량 동일), 한도 플래그 중 **`LuauTarjanChildLimit`만이 유효 레버**
(`LuauTypeInferRecursionLimit`/`IterationLimit`/`NormalizeCacheLimit`은
무효). `scripts/test.sh`가 quad-roblox 그룹에 `40000`을 실어 전 그룹
클린·1.2s대(성능 무해). **[2026-09-04 M7 단위 ③]** 클래스별 `<Class>Modifier`
(재귀 setter 수십 개)가 클래스 수만큼(소스는 `quad-roblox/dump/api-surface.json`)
+ `DeclarationModifier` 별칭이 더해져 40000을 다시 넘김 →
**160000**(4.3s대, 무해). 별칭 존재 비용은 클래스 수 × 멤버 수에 비례하므로
생성 표면이 늘 때마다 이 값을 재실측할 것. 부수 관측 하나: 그 교집합 결과 타입
(`Quad & RobloxExtension`)을 `any` 파라미터로 흘리는 클로저 추론은
한도를 더 올려도(200000) 안 풀린다 — 경계에서 `:: any` 캐스트 한 번이
정답(`spec.robloxfactory.luau`의 주석 달린 자리). 에디터(luau-lsp) 쪽도
같은 한도를 쓰므로 증상이 나면 `.vscode/settings.json`의 fflags에 같은
키를 얹을 것(9번의 솔버 설정 항목과 같은 자리 — **[2026-09-03 기준]
아직 안 얹음**, 사용자 결정: 문서화만 해두고 에디터에서 실제로 아프면
그때). **증상이 나면 이렇게** — `scripts/test.sh`가 싣는 값 그대로:

```json
"luau-lsp.fflags.override": {
	"LuauTarjanChildLimit": "160000",
	"LuauSubtypingIterationLimit": "100000",
	"LuauTypeInferIterationLimit": "1000000"
}
```

(셋째는 8.9절 — 상위 클래스 Modifier 캐스트 자리·상위 팩토리 `Apply` 자리. 둘째는 8.7절 — Color3/string 콜백의 `OnChange` 유니언 대조. Studio의
스크립트 분석기는 플래그를 못 만지므로 거기선 같은 진단이 떠도 실행엔
영향 없다.)

---

## 8.6. 콜러블 테이블은 함수∩테이블 교집합이 아니라 `setmetatable<A, B>`로 선언한다

> **[2026-11-06 재실측 — 이 절 끝 문단이 정정]** 아래 1·2번의 "제네릭 이중 통과"·"내부 인과는 미규명"은 원인이 밝혀졌고(함수∩테이블을 솔버가 never로 봄), "잔여 구멍(`__call` 인자 무검사)"은 luau-lsp 1.70.1에서 닫혔다. 결론(`setmetatable` 형)은 그대로다.

**[2026-09-02 실측·사용자 확정(`H10-3`/`H10-4` (d)), 2026-09-03 통합 반영]**
`__call` 메타테이블 기반 콜러블 네임스페이스(`Tag(...)` + `Tag.Merged`)를
`((...string) -> Tag) & { Merged: … }` **교집합**으로 선언하면 두 가지가
깨진다 — Luau 값 모델에서 함수∩테이블은 **무거주**(값의 원시 타입은
하나뿐이고 콜러블 테이블은 어디까지나 테이블)라서다:

1. **값 캐스트 붕괴**(`H10-4`) — 실값의 `:: Quad` 리터럴 캐스트가
   `"because the types are unrelated"`로 실패.
2. **제네릭 추론 오염**(`H10-3`) — 그 필드를 실은 `T`가 제네릭 이중
   통과(`QuadRoblox(QuadRoblox(...))`류)를 거치면 `q` 전체가
   `Type 'nil' does not have key`로 무너짐(재현 조건이 좁아 워크트리
   4패키지 오버레이 A/B로만 격리됨 — 내부 인과는 미규명, 격리만 완료).

**처방**: 솔버의 자기 표기 **`setmetatable<{Merged: …}, {__call: …}>`**
(또는 판정 동일한 `typeof(setmetatable(...))`) — 참인 주장(메타테이블
달린 테이블)이라 값이 거주하고, 캐스트·제네릭 통과 전부 클린(오버레이
A/B 실측). 실사용은 `quad-types`의 `TagConstructor`/`AttrConstructor`.
**잔여 구멍 하나**: `__call` 경유 **호출의 인자 타입만 무검사**
(`q.Tag(123)` 조용히 통과 — 반환 타입·필드 오타는 검사됨, luau-lsp
1.69.0·luau-analyze 판정 일치). 옛 `@metatable` 표기는 소스 문법이
아니다(SyntaxError — 프린터 전용). 결정 경위·사용자 인용은
`session/2026-09-02-03-h10-3-setmetatable-decision.md`.

**[2026-09-06 실측 — M11 단위 ① `H-324`, `luau-test/done/33`; 같은 날 `H-343`으로 quad에선
소멸]** `__call`이 **제네릭**이면 `setmetatable<A, B>` 형은 쓸모가 없다 — `Tween{ Value = 1 }`의
`T`가 `*error-type* | number`로 추론돼 다른 `T`의 슬롯 대입·옵션 필드·`Mapped` 결과 오타입을
전부 놓친다(위 "잔여 구멍"이 인자만이 아니라 제네릭 결과까지 번진다). 함수∩테이블 교집합 +
모듈 쪽 이중 캐스트로 한때 우회했으나, **`Override`를 문자열 싱글톤으로 바꾸자 `Tween`에
필드가 없어져 순수 제네릭 함수가 됐다**(`H-343`) — 규칙: **콜러블 테이블의 `__call`은
비제네릭으로만 두고(Tag/Attr/Modifier), 제네릭 생성자엔 필드를 얹지 말 것**(옵션
enum은 문자열 싱글톤 `"a" | "b"`로 — Fusion 관례와 같다).

**[2026-11-06 재실측 — luau-lsp 1.70.1, `audit/types/ref-marker-h10-3-2026-11-06/`] H10-3의 정체와 잔여 구멍.**
(1) **잔여 구멍은 닫혔다** — `setmetatable` 형의 `__call` 인자가 이제 검사된다(실물 `q.Tag(123)` 거부; `q.Attr`는 의도된
`...any`). (2) **H10-3은 "제네릭 이중 통과"가 아니었다** — 솔버가 함수∩테이블 교집합을 값 없는 타입(never)으로
다루는 것이 원인이다(교집합 값을 `local s: string = mk()`에 넣어도 진단이 없고, 호출 자리만 정상 검사된다). 그 필드를
품은 레코드는 솔버가 정규화하는 순간 통째로 무너진다 — 정규화 자리는 둘: 주석 없는 지역 둘의 `a == b` 정제(뒤의
`a.x`가 `Type 'nil' does not have key` — 9월의 `again == q and q.bindLifetime` 줄이 이것이었다)와 `<Self>` 제네릭
메소드 풀이("Self의 하한·상한이 같은데 호환되지 않는다"). 9월 트리를 복원해 1.69.0·1.70.1 둘 다 재현했고, 지금 트리에서
콜러블 넷을 교집합 + `:: any` 캐스트로 바꾸면 `spec.getorcreate`와 두 킷의 `q:GetOrCreate`가 깨진다. 제네릭 `__call` +
필드의 교집합도 같은 두 증상이다. 그래서 **이중 캐스트를 감수해도 교집합은 못 쓴다**(사용자 질문 "정확한 타이핑은
교집합이 맞아 보인다"에 대한 실측 답, 2026-11-06). (3) **제네릭 생성자에 필드를 얹으면 명시 인스턴스화가 막힌다** —
교집합은 "explicitly instantiating an overloaded function type", `setmetatable` 형은 "…a table with a `__call` metamethod"가
지원되지 않는다(게다가 `setmetatable` 형은 암묵 추론에서도 T를 잃는다). 그래서 `q.Ref.asOut` 같은 모양은 어느 표기로도
`q.Ref<<T>>(...)`를 깨뜨린다 — 위 규칙(제네릭 생성자엔 필드를 얹지 않는다)은 그대로다.

---

## 8.7. 이름을 인자로 받는 팩토리의 타이핑은 `K & keyof<Map>` + `index<Map, K>`로 — 큰 싱글톤 유니언·오버로드 교집합은 안 된다

**[2026-09-03 실측, `OnChange(name, fn)` 역전 — `luau-test/done/30-*`,
실물 규모는 `quad-roblox/test/spec.onchangetypes.luau`]** "이름 문자열 +
그 이름에 달린 타입의 콜백"을 받는 팩토리(`OnChange("Position", fn)`)를
검증하려던 실측에서 갈린 것:

1. **제네릭 `K`에 리터럴을 묶으면 싱글톤이 안 남는다** —
   `f<K>(name: K)`에 `"Position"`을 주면 `K = string`. 반환 타입의
   `Name: K`가 싱글톤 유니언과 대조될 수 없다. 인라인 테이블 리터럴
   `{ Name = "Position" }`을 기대 타입 아래 두어도 같다(양방향 추론이
   싱글톤을 못 지킨다).
2. **큰 싱글톤 유니언을 `K &`로 교차하면 "Code is too complex"** —
   `name: K & ("A" | "B" | … 235개)`는 자리표시자 규모에선 통과하고 실물
   규모에서 죽는다(정규화). 이름·타입 쌍을 **오버로드 교집합**으로 찍는
   것도 37개부터 죽는다.
3. **⭐ 되는 것: `name: K & keyof<Map>`, `fn: (index<Map, K>) -> ()`** —
   `keyof<>`가 같은 235-유니언인데도 `index<>`와 짝이면 통과한다. 이름 오타
   (`Property '"Positon"' does not exist`)와 콜백 파라미터 타입 불일치가
   호출 자리에서 잡히고, ~~**무주석 콜백의 파라미터가 추론된다**(`index<>`가
   파라미터 타입을 직접 만들어 주므로 — §7·`type-recursive-issue-try-callback/`
   의 "제네릭 콜백 인자에 컨텍스트가 안 흐른다"의 예외)~~.
   **[2026-10-16 정정 — 사용자 VSCode 관측 + LSP 하네스, `audit/types/decl-typefn-probe-2026-10-16/`]** 예외가 아니다 —
   무주석 콜백은 **검사만** 된다: 본문 사용으로 `v`의 타입이 먼저 굳고, 그 뒤 콜백 전체가 `(index<…>) -> ()`와 대조돼
   잘못 쓰면 `function(v)` 자리에 `Expected this to be 'boolean', but got 'string'`이 뜬다(멤버를 거친 오용도 같음).
   **문맥 타입은 파라미터로 흘러들지 않는다** — `v` hover는 `unknown`, `v.` 자동완성 없음(luau-lsp 1.70.1, Studio도 이벤트
   쪽 같은 모양). 편집기 도움이 필요하면 주석을 달 것. 흘러드는 꼴은 커리(`OnChange("Visible")(function(v) … end)`) — 첫
   호출이 K를 정해 둘째 호출의 fn 자리가 구체 함수 타입이 된다(같은 audit 4-g). 맵에서 이름이
   클래스마다 다른 타입이면 `any`로 찍을 것 — `index<>`가 유니언을 주면
   주석 콜백이 반공변으로 거부된다.
4. **클래스 소속은 생성자 쪽 유니언으로** — `{ Name: "Position", Callback:
   (UDim2) -> () } | …`(클래스당 수십 멤버)를 `E`에 넣으면 클래스 밖 이름이
   생성자 자리에서 거부된다. 다만 **Color3/string처럼 멤버가 많은 타입의
   콜백은 `LuauSubtypingIterationLimit` 기본 한도를 넘는다** — 유일하게
   유효한 레버가 이 플래그(5만이면 클린, `scripts/test.sh`가 10만을 실음;
   `Simplification`/`Reasoning`/`SolverConstraint`/`SubtypingRecursion`/
   `TypeSimplificationIteration`/`CartesianProduct` 한도는 무효, 멤버의
   `Callback`을 `any`나 `read`로 바꿔도 무효). 클래스 밖 이름의 음성 경로엔
   이 플래그를 얹어도 "too complex" 잡음이 에러와 함께 붙는다 — 에러 자체는
   난다. 8.5절과 같이 에디터(luau-lsp) fflags에도 같은 키가 필요할 수 있다
   (**[2026-09-03 기준] 아직 안 얹음**).
5. **`State<T>`는 `Set` 파라미터 때문에 불변** — `Source<{Name: "Visible",
   …}>`는 `State<FrameOnChange>`에 안 맞는다. 클래스 유니언으로 캐스트해
   만든다(`q.Source(OnChange(...) :: FrameOnChange)`). **[2026-09-07 마커 — 사용자 결정]** `<Class>Elem`의 팔이 `StateMarker<FrameOnChange>`가 되면서(8.11) 캐스트 없이도 공변으로 든다 — `State<Ref>`의 `:: FrameRefMarker` 캐스트도 같이 불필요(`spec.componenttypes`). 반응형 자식
   `q.Source(frame)` vs `State<Instance>`도 같은 규칙이다(선행 한계 —
   `q.Source(frame :: Instance)`).

---

## 8.8. 재귀 메소드 테이블 타입은 유니언에 직접 넣지 말고 마커로 — `{ read __quadModifier: true }`(무타입) / 클래스 태그 문자열 유니언

**[2026-09-04 실측, M7 단위 ③ — round17 `H-313`]** 클래스별 `<Class>Modifier`
(자기 타입을 반환하는 setter 40~60개짜리 재귀 테이블 타입)를 children 원소
유니언 `<Class>Elem`에 직접 넣으면, 큰 클래스(`ScrollingFrame`/`ImageLabel`/
`SurfaceGui`)의 `D.<Class> :: (Param<Elem>) -> Class` **캐스트 자리에서
"Code is too complex"** — 한도 플래그 15종(`SolverConstraintLimit`을 올리면
지점만 옮겨감) 전부 무효 — **8.5절의 `LuauTarjanChildLimit`도 이 증상엔 안
듣는다**(그 절은 별칭 존재 비용, 이건 유니언 정규화 비용 — 별개). 유니언 멤버 셋(`<Class>OnChange`, 디스크립터 테이블
수십 개)까지는 8.7절대로 버티지만 **재귀 메소드 테이블**은 정규화 비용이
다르다.

**처방**: 유니언엔 **마커 타입**만 넣고(`H-300`의 `None` 마커와 같은 관례,
런타임 값에도 실제 필드), 클래스별 타입은 폭 서브타이핑으로 통과시킨다. 같은
이유로 `<Class>Modifier`끼리의 구조적 서브타이핑은 애초에 안 선다(§2, 스파이크
`09`). **[2026-09-04 단위 ④ 갱신]** 마커는 이제 **클래스 태그**다 — 무타입
base는 `{ read __quadModifier: true }`(`QuadTypes.ModifierMarker`, `NewChild` — **[2026-10-20 3.4.0]** 이 `NewChild` 팔은 삭제, `base/surface-plan.md` 3절),
클래스별 `<Class>Elem`은 조상 체인 문자열 유니언 `{ read __quadModifier: "Frame"
| "GuiObject" | … }` 한 멤버. 이걸로 잃었던 children 자리의 **클래스 소속
검사**가 돌아왔다(`H-313` 닫힘) — 단, 그 검사가 실제로 서려면 8.9절의 처방
(`Apply` 비재귀화)이 같이 필요하다. 실물 규모 실측: 문자열 마커 유니언 자체는
현행과 같은 2.9s·too complex 0.

## 8.9. 재귀 함수 필드 + 유니언 멤버의 같은 이름 메소드 = 유니언 검사가 조용히 통과한다 — `Apply`는 `any`, setter 이름은 게이트

**[2026-09-06 8.8·8.5 보강 — M11 단위 ① `H-326`/`H-327`]** **[2026-09-07 마커 — 사용자 결정]** 아래 (1)~(3)의 "State 멤버 둘을 각각 나열"·"멤버별 팔"은 **8.11의 마커로 대체됐다**(입력 자리는 `StateMarker<T | Tween<T>>` 한 팔) — 불변성 자체는 사실이고 전체형이 서는 자리(출력·`self`)엔 그대로 적용된다. (1) 새 솔버 `State<X>`는
**불변**이다 — `State<T | Tween<T>>` 하나로 `State<T>`를 받을 수 없고, 슬롯의
`State<X>` 멤버는 `:Compute`/`Animate`가 돌려주는 타입과 X가 글자 그대로 같아야
한다(정밀판 별칭·데이터부 전부 거부). 그래서 생성 `D`와 `Field<T>`는 State 멤버
둘을 각각 나열한다. (2) 같은 유니언을 수백 자리에 인라인하면(멤버 하나 추가만으로)
`DeclarationMapper` 인스턴스화가 "too complex" — `LuauTarjanChildLimit` 640000·
`TypeInferRecursionLimit`·`CheckRecursionLimit`·`SolverRecursionLimit`·
`NormalizeCacheLimit`·`TypeInferTypePackLoopLimit` 전부 무효(실측). **프로퍼티 타입별
별칭 하나(`type PVn = …`)로 유니언을 한 번만 선언**하면 1.8s에 클린 — 한도 플래그가
아니라 선언 횟수가 문제였다. (3) 미리 만든 옵션 테이블 변수를 `{ Time: number? }`
파라미터에 넘기면 가변 필드 불변성으로 거부 — 읽기만 하는 옵션 타입은 필드를
`read`로(`H-325`). (4) **`:Apply`에 넘기는 콤비네이터 factory는 `self: any`여야
한다**(`H-334`, M11 단위 ③) — `factory: (State<T>) -> U` 자리에 제네릭 함수 값
`<T>(State<T>) -> …`은 못 들어가고, `self: State<any>`도 불변성으로 거부된다;
`Animate`는 `(self: any) -> State<Tween<any>>`(교차-T 음성 하나만 잃음 — **[2026-09-27 round13 E24 정정]** 실제로는 `:Apply` 결과가 무검사(8.29·§1)라 보간 불가 슬롯(`Name`·`FontFace`·`TextXAlignment`)에 `src:Apply(Animate{})`를 놓아도 통과한다 — Q34의 "타입 에러" 약속은 plain `q.Tween{}` 경로에만 성립). `State<T |
Tween<T>>`를 슬롯 유니언에 넣는 건 어디든 too complex.

**[2026-09-04 실측, M7 단위 ④ — `luau-test/done/31`, `audit/studio/m7-unit4-as-modifier-2026-09-04.md`]**
새 솔버(luau-lsp 1.69.0)의 유니언 서브타이핑 결함. 규칙:

> 서브타입 테이블에 **자기 타입을 참조하는 함수 필드**가 있고, 슈퍼타입
> 유니언의 어느 멤버가 **같은 이름의 함수 필드**를 가지면, 다른 필드(마커
> 싱글톤 등)가 불일치해도 검사가 **통과**한다.

```lua
type MarkA = { read __quadModifier: "A" }
type Xn = { Zed: (self: Xn) -> number, Other: (self: Xn) -> string }
type R3 = { read __quadModifier: "B", Zed: (self: R3) -> number }
local v: Xn | MarkA = r3   -- 에러가 나야 하는데 조용히 통과
```

재귀 없는 충돌(`Zed: () -> number`)·충돌 없는 재귀·문자열 필드끼리의 충돌
(OnChange 디스크립터의 `Name`)·단일 테이블 슈퍼타입은 전부 정상 거부 — 조건
둘이 **동시에** 있어야 샌다. 한도 플래그가 아니라 판정 결함이라 플래그로 못
고친다.

**quad에 걸린 자리**: (**[2026-09-07 5순회 `H-400`]** 하나 더 — 생성 `D.Modifier.<Class>(...)`의
인자 유니언 `(<Class>Modifier | { [string]: any })`: 각 팔 단독으론 거부하는 값(형제 클래스
Modifier·Source·Ref·AttrKey·Attr)이 유니언에선 무진단 통과. 런타임 `construct`가
태그를 안 보고 병합하므로 형제 Modifier는 drive 시점 리플렉션 에러, 나머지는 construct SURFACE
에러 — 전부 시끄럽다. `{ [string]: any }` 팔 제거는 원장 §11 갈래) children 유니언엔 `Tag.Apply`·`State.Apply`가 있고, 생성
`<Class>Modifier.Apply`가 `(self: X, factory: (X) -> U)`로 재귀였다 — 그래서 8.8절의
클래스 태그 마커를 넣어도 형제 클래스 Modifier가 통과했다(`self: any`만 바꿔도
factory 인자의 재귀만으로 샌다).

### 8.9의 처방과 인접 실측

**처방(사용자 확정)**:
1. `Apply: <U>(self: any, factory: (any) -> U) -> U` — 재귀 포기. 주석 붙인
   팩토리는 그대로 타입드, 무주석은 `any`(현행에서도 무주석은 에러였다).
   **[2026-09-27 round13 E14 정정]** "주석 붙인 팩토리는 그대로 타입드"는 틀렸다 —
   `mod:Apply(factory)`는 인자도 결과도 검사되지 않는다(8.29). 검사가 서는 자리는
   결과를 주석 단 변수에 담을 때뿐.
2. **생성기 게이트**: setter 이름이 children 유니언 멤버의 함수 필드(defs의
   `Instance`/`Object` 메소드, quad-types의 `State`/`StateData`/`Tag`/`Attr`/
   **`Slot`**의 **함수 필드**(`name: (`/`name: <` — 데이터 필드 `Offset`/`Length`는
   제외, `Offset`은 UIGradient의 실제 setter), `Callback`)와 겹치면 `SystemExit` —
   구멍이 조용히 다시 열리지 않게. **[2026-09-07 기준]** 충돌 0. **[2026-09-07 0순회
   `H-364`·1순회 `H-369`]** `Slot`은 `NewChild` 합류(`H-351`)로 뒤늦게 게이트에 들어갔고,
   수확 정규식은 `re.M` 없이 돌아 주석 줄 뒤 필드(`State`의 `Compute`/`Observer`/`Gate`/
   `Apply` — 이 절이 말하는 재귀 함수 필드 그 자체)를 조용히 놓치고 있었다; **[3순회
   `H-381`]** 정규식은 다중행 시그니처의 파라미터 이름도 필드로 수확하므로 타입 본문의
   depth-0 스캐너로 교체(오탐 0) — 소스는 `scripts/gen-d.py`의 게이트 블록(여기 열거는 요약).
3. 스파이크 `31`의 "결함" 줄에 진단이 생기면 결함이 고쳐진 것 — 그때 1을
   되돌릴 수 있다.

**인접 실측들에서 확정된 사실**(같은 세션의 `luau-test/31`, 그리고 M8 단위 ③의
`32`):
- `As` 문자열 인자형(`K & keyof<Descendants>` + `index<>`, 8.7절 형태)과 오버로드
  교집합은 하위 40종짜리 선언에서 too complex — 한도 플래그 10종 무효. 검사형
  캐스트는 **클래스별 메소드** `As<Desc>: (self) -> <Desc>Modifier`로만 선다.
- 상위 클래스 Modifier 타입(조상 클래스 전부 — 개수는 `modifier-plan.md` 11절이 소스) + 하강 메소드는 `LuauTypeInferIterationLimit`
  (기본 20000)을 넘긴다 — 캐스트 자리와 상위 팩토리를 `Apply`에 넘기는 자리.
  50만이면 0건, **100만으로 핀**(`scripts/test.sh`). 상향 메소드(`TextLabel` →
  `GuiObject`)까지 넣으면 상호 참조 순환으로 3.1s → 8.5s — 안 넣는다.
- `Into<Class> = { As<Class>: (self: any) -> … }`의 `self`는 `any`여야 한다 —
  인터페이스 타입을 self로 두면 반공변 때문에 실제 Modifier가 안 들어온다.
- **교집합 Param은 성립하지 않는다**: `{ [number]: E } & SharedProps & …`는
  리터럴이 conjunct마다 따로 대조돼 인덱서 conjunct가 문자열 키를 거부하고
  `{}`는 `{number}`로 추론된다 — 공유 props 호이스팅은 평면 인라인 유지(검사
  비용도 차이 없음 — 중복은 소스 부피일 뿐).
- 새 솔버에서 `type(x) == "function"`으로 좁힌 변수는 최상위 `function` 타입이
  돼 **호출이 막힌다** — 검사용 변수와 호출용 변수를 갈라 둘 것(`spec.d`).
- **[2026-09-04 M8 단위 ③, round18 `H-321`] 제네릭 메소드(`<Self>(self: Self, v: T)
  -> Self`)를 평범한 함수 타입에 대조하면 파라미터 반공변이 검사되지 않는다** —
  `{ read Set: (self: any, v: Frame?) -> any }` 단일 타입에 `Ref<TextLabel?>`가
  통과(실측). 그래서 `Ref<T>`의 `Set`은 클래스 검사에 못 쓰고, **비제네릭·유니언
  어디와도 이름이 안 겹치는 팬텀 함수 필드** `read __quadRefAccepts: (T) -> ()`(옛 이름 — 2026-11-06부터 `__quadRefIn`, 8.42)에
  T를 반공변 자리로 구워 둔다(런타임 값 `Void`). 클래스별 마커
  `{ read __quadRefAccepts: (<Class>) -> () }` — 상위 박스 통과·형제·`Ref<nil>`
  거부. 사용자 표현: *"non-lazy type 으로 T 비교자를 넣어 굽는다"*. 소형 재현
  (`luau-test/32`)은 직접 멤버 케이스를 잡아 버려 실물 규모를 대표하지 못했다 —
  이 절의 규칙은 실물 `<Class>Elem` 위에서 재는 것이 정본.

---

**[2026-09-07 8.9 보강 — 핸드오버 리뷰 `H-353`/`H-354`]** (3) 프로퍼티 값이 **유니언
타입**이면(지금은 숏핸드 `UICorner: number | UDim` 하나) `State<number | UDim>` 한
팔로는 `Source(8)`도 `Source(UDim)`도 못 받는다 — (1)의 불변성 그대로. 생성기는
유니언 타입에 대해 전체 유니언 팔(`State<t>`/`TweenData<t>`/`State<Tween<t>>`)을
**유지한 채** 멤버마다 `State<m>`/`TweenData<m>`/`State<Tween<m>>` 팔을 **추가**하고
(`PV73` 11팔 — **[0순회 `H-363`]** 전체 팔을 빼면 `Tween({ Value = v })`, `v: number | UDim`이
거부된다), Modifier setter는 `FieldV<number> | FieldV<UDim> | Field<number | UDim>`
— 값 팔은 멤버별, **변환 함수 팔은 전체 유니언 하나**(**[0순회 `H-362`]** `Field<number> |
Field<UDim>`로 쪼개면 무주석 람다가 number 팔로 문맥 타이핑돼 `modifier-plan.md` 4절의
`old` 관용구(UDim 반환·`typeof(old) == "UDim"` 분기)가 strict에서 깨진다). 별칭 `SHFn`
하나로 13자리에 실린다. `LuauSolverConstraintLimit=1000000` 아래서 "too complex" 없음(실측 — 그 플래그는 2026-09-07 마커 뒤 제거됨, 8.11). (4) strict에서
타입드 `Slot`을 만드는 관용구는 **`q.Slot() :: QuadTypes.Slot<Instance>` 캐스트뿐**
— 생성자 `<T>(initial: { SlotElement<T> }?)`는 `T`가 `T | State<T> | Slot<T>` 안쪽이라
인자에서 추론되지 않고, `nil :: { SlotElement<Instance> }?`·`{} :: {…}`·`local s:
Slot<Instance> = q.Slot()`는 전부 "too complex" 또는 불일치(배열 타입 불변). 근거·
측정은 `archive/post-implementation-review/post-implementation-review-round1.md`.

## 9. 미해결 / 추적 중

- **[2026-08-19 설정 완료]** 에디터(`luau-lsp`)의 솔버 설정 — `luau-analyze`
  CLI는 새 솔버가 기본값이지만 `luau-lsp`는 **옛 솔버가 기본값**
  (`LuauSolverV2=false`)이라 같은 코드에 다른 진단이 남. `luau-lsp`
  바이너리(1.69.0)를 직접 설치해 `luau-lsp analyze
  --flag:LuauSolverV2=true/false`로 실측 — 새 솔버가 필요하다는 결론
  재확인, `quad/.vscode/settings.json`에 `"luau-lsp.fflags.enableNewSolver":
  true`를 반영·커밋 완료(`tbox`도 같은 설정 확인). 실제 VSCode 세션에서
  이 설정이 반영되는지 육안 확인만 사람 몫으로 남음(`HUMAN_TODO.md` 6번).
- **`luau-lang/luau#2380`** — 닫히면 1번 관례 재검증(③ 포함).
- **`state:With(...)`/`state:Apply(factory)`에 1번 ③(`typeof`) 개별
  실측** — `Compute`에서만 확인됐고, base pseudocode에 실제로 반영할
  때 같이 확인할 것.
- **`setmetatable`+`typeof(genericFn<<T>>())` 조합의 모순 진단
  버그**(1번 ③ "시도했지만 채택 안 함") — quad는 이 formulation을
  안 쓰기로 해서 quad 쪽에서 더 팔 필요는 없지만, Luau 0.733의 실제
  솔버 버그로 보이므로 이미 알려진 이슈인지 확인 후 업스트림 제보
  검토(최소 재현 9줄, `audit/types/type-recursive-issue-with-typeof/spikes/
  08-metatable-BUG-contradictory-diagnostics.luau`).

## 8.10. `index<>`로 만든 파라미터 타입은 연산자 앞에서 `unknown`이다 (2026-09-07 7순회 `H-428`)

`OnChange("BackgroundTransparency", function(v) print(v + 1) end)` — `v`는 `index<PropTypesRead, K>`(2026-09-07 Q19 — 읽기 표면)로
`number`가 되지만, 무주석 람다 안에서 **연산자**를 만나면 타입 함수가 줄어들기 전에 연산자 제약이
풀려 `Operator '+' could not be applied to operands of types unknown and number`(test.sh 플래그 셋
실측). 검사 방향(`local s: string = v` → `Expected 'number', got 'string'`)과 멤버 접근은 흐른다.
**규칙**: `index<>` 파라미터에 연산자를 쓰려면 주석을 단다. `luau-test/done/30`의 음성 대조군은
연산자가 없어 이걸 못 잡았다.


## 8.11. 읽기 전용 마커 필드는 T에 공변이다 — 입력 자리는 `StateMarker<T>`/`SlotMarker<T>`, 전체형 `State<T>`/`Slot<T>`는 출력·`self`에만 (2026-09-07, 스파이크 `34`·`35`, 사용자 결정 적용)

> **⭐ [2026-09-15 원칙으로 규격화 — 사용자 결정] 입력 자리 = 마커, 출력 자리 = 전체형.** 사용자가 quad에 **건네는** 값(함수 매개변수, 옵션 레코드 필드, 사용자 콜백의 **반환**)은 재귀 구조가 없는 마커(`StateMarker<T>` 등)로 받는다. quad가 사용자에게 **건네는** 값(반환, 사용자 콜백의 **인자**, `read` 필드)과 메소드 수신자 `self`만 전체형 `State<T>`/`Source<T>`를 쓴다 — 거기선 사용자가 메소드를 부르므로 자동완성이 필요하다. 근거 셋(사용자·실측): (1) 복잡도 예산 — 전체형 대조는 재귀 메소드 구조 비교라 한도를 사용자 게임 코드와 나눠 쓴다(사용자: *"사용자는 이 라이브러리만 가지고 게임을 만들진 않을것임"*; 선례 이 절 — 11팔 → 4팔·4.96s → 3.41s), (2) 입력 자리엔 자동완성이 의미 없다(사용자: *"유저 출력부가 아니고, 자동완성이 의미 없어져서"*), (3) 마커엔 펼칠 재귀가 없어 8.21(선언 순서에 따른 무진단 에러 타입) 부류가 끼어들 자리가 없다 — 전체형이 남는 출력 자리는 8.21의 끌어올리기 규칙이 지킨다. **게이트:** `scripts/type-surface-check.py`(test.sh)가 공개 타입 파일에서 입력 극성 자리의 `State<`/`Source<`를 잡는다 — 함수 매개변수 목록 중첩 수의 홀짝으로 판정하는 휴리스틱(사용자: *"좀 휴리스틱하긴 하지만, 우리로썬 최선이고 타입 표면은 항상 변화하는 부분도 아니야 … 이건 산문이 아니라 코드래밸이라"*), 예외는 줄에 `type-surface: allow`와 이유.

**⭐ [2026-09-07 밤 확장 — 사용자 제안 *"None, Tag, Attribute, Observer, EffectHandle 들도 전부 사실 marker
구조로 가도 될것 같아"*, `archive/surveys/2026-09-07-source-layout-plan.md` 10-2]** 마커 가족이 T 없는 값 타입으로도 넓어졌다 —
`TagMarker`/`AttrMarker`/`ObserverMarker`/`EffectHandleMarker`(`None`은 처음부터 마커, `H-300`). 규칙은
같다: 입력 자리(`NewChild`의 직접 팔과 `StateMarker<…>` 안의 팔, Tag `names` 자리의 `TagNames`, `Tag.Merged`)는
마커, 출력·`self`는 전체형, 런타임 값은 `Impl.__quadX = true`로 필드를 실제로 갖는다(`__index`, 무비용). 이득:
메소드가 든 전체형이 유니언에 앉지 않으니 8.8/8.9의 함수 필드 게이트가 닿을 멤버가 줄고 검사 예산도 준다
(사용자: *"타입 체크 비용을 아끼기 위해 마커만 두는것도 괜찮아보임"*). 필드·별칭 이름은 기존 `__quad<Type>`/
`<Type>Marker` 패턴을 따른 메인 작명(사후 확인). quad-types 파일은 같은 날 "마커·센티널 위 / 값·핸들 타입 가운데 /
`Quad` 표면 아래"로 순수 재배치됐다(10-3).

**⭐ [2026-09-07 적용 — 사용자 결정 *"공변성/불변성 문제를 해결하기 위한 작업을 시작해볼래?"*, 원장
`archive/post-implementation-review/post-implementation-review-round1.md` §16]** 이 절의 실측이 실물이 됐다. **승인의 범위(round3 Q24)**: 사용자가
승인한 것은 **방향**(입력 자리 = 마커 + T)과 **순수 팬텀 허용**이고, 별칭 이름(`SlotItem`·`FieldOut`)·`NewChild` 팔 모양·
`LuauSolverConstraintLimit` 제거는 **메인 제안**이다 — 아래 "[2026-09-07 마커 — 사용자 결정]" 배너들도 같은 구분으로 읽을 것. **규칙**: 값을 *받는*
자리(children 유니언 `NewChild`·`<Class>Elem`, 생성 D 슬롯 `PVn`·이벤트 슬롯, Modifier setter `FieldV<T>`,
Slot 요소 자리 `SlotElement<T>`, `Slot:List`/`Single`의 데이터, `AttrSugar`, `Animate` 옵션,
`Dispatch.setLength`)는 마커 `StateMarker<T> = { read __quadState: true, read __quadStateValue: T }` /
`SlotMarker<T>`를 요구하고, 값을 *돌려주는* 자리·`self`·`Peek` 반환·변환 함수의 `old`(`FieldOut<T>`)·
Slot 출력(`SlotItem<T>`)은 전체형이다. 마커 필드는 `StateData<T>`/`Slot<T>` 자신에도 들어 있어(런타임
`Impl.__quadState = true`/`Slot_mt.__quadSlot = true`, `__quad*Value`는 **순수 팬텀**) 실제 값이 폭
서브타이핑으로 든다. **팬텀 규칙(**[2026-09-07 사용자 확정]** 순수 팬텀 허용 — *"런타임 값에 없는 팬텀 괜찮아. 실제로 그래도 되는 부분은, 값이 싸다면 그래도 좋아"*(값을 둘 수 있고 싸면 두고, 못 두면 팬텀으로 둔다 — H-300의 "값에도"는 원칙이지 필수가 아니다))**. **결과(실측)**: `PVn`이 `T | TweenData<T> | StateMarker<T | Tween<T>> | None` 네 팔로
통일(`PV73` 11팔·`SHF0` 소멸 — **[2026-09-09 정정]** 같은 날 저녁 Q34 (a)로 `TweenData` 팔이 보간 가능 타입에만 남아 지금 생성 파일은 세 팔 `T | StateMarker<T> | None`이 기본(74 슬롯 중 10개만 네 팔, `PV73`은 `number | UDim` 각각에 팔이 붙어 다섯). 이 문장은 마커 도입 시점 실측), `State<Frame>`·`State<Instance?>`·`State<Slot<Frame>>`·`State<number | UDim>`·
정직한 `State<T | Tween<T>>`(8.9 (1)의 `H-334`가 포기한 팔)·캐스트 없는 `State<Ref<Frame?>>`(8.7 캐비엇 5)가
전부 들어가고, 음성 아홉(State<number> 자식·형제 Ref의 State·`State<Modifier>`·`State<UDim2?>`를 `Size`에·
`Slot<Frame>`에 State<TextLabel> 요소 등)은 그대로 거부. quad-roblox 타입 검사 4.96s → 3.41s,
`LuauSolverConstraintLimit` 플래그 불필요(test.sh에서 제거). **캐비엇(round3 Q22, 사용자 확정 2026-09-07 — 그대로)**: 중첩 Slot을 `Get`/`Extract`로 꺼낸 값의 타입 `Slot<T>`는 **상한**이다 — `Slot<Frame>`을 `Slot<Instance>`에 넣었다 꺼내면 `Slot<Instance>`로 보이고 그 핸들로 `Add(folder)`가 통과한다(런타임은 요소 클래스를 안 가린다). 실제 요소 타입을 아는 사용자가 캐스트로 지킨다 — Java의 `Object`처럼(*"진짜 데이터 넣는 방법을 아는 유저가 cast 한다가 일반적"*). **바뀌지 않은 것**: `q.Slot()` 캐스트 없는 생성
(`H-354`)은 생성자 `T` 추론 문제라 그대로; 8.9의 setter 이름 게이트는 State가 유니언 멤버에서 빠졌어도
그대로 둔다(넓은 쪽이 안전). 아래는 결정 전 실측 원문.

사용자 사고(2026-09-07 회신): *"'입력받는 곳'에 대해서는 마커 필드와 내부 구조 T 하나만 보존하는 마커 타입을
써도 되지 않나 … 구조적으로 확장된 타입은 잘 받기 때문에 … 진짜 State<T>의 method 같은건 유저가 쓰는 부분에
있어서 들어갈 뿐"*. 전체형 `State<T>`는 `Set(T)`/`Get(): T`가 양쪽 위치라 불변(8.9·`H-326`/`H-327`/`H-353` —
`State<number>`가 `State<number | UDim>` 자리에 못 들어가 `PV73`이 11팔), `Slot<T>`도 같아 strict 생성은
캐스트 관용구(`H-354`)다.

`luau-test/done/34-type-state-marker-covariance.luau`(새 솔버·옛 솔버 결과 동일):
1. `{ read __quadState: true, read __quadValue: T }`는 **T에 공변** — `Marker<number>` → `Marker<number | string>` 통과.
   읽기·쓰기 필드(`__quadValue: T`)면 불변(대조군 에러) — `read`가 핵심.
2. 메소드가 붙은 실제 State 모양(`Get`/`Set`/`Compute` + 마커 필드 둘)의 값이 그 마커 자리에 **폭 서브타이핑으로
   들어간다** — 입력 자리는 마커만 요구해도 전체형 값을 받는다.
3. 다른 T는 여전히 거부(`Marker<number>` ← `StateReal<string>` 에러) — 마커가 검사력을 잃지 않는다.
4. 제네릭 소비자 `take<T>(m: Marker<T>): T`가 T를 복원한다(`number` 추론).

함의(결정 아님): `NewChild`·`PVn`의 `State<X>`/`Slot<X>` 팔을 마커로 바꾸면 유니언 타입 자리의 멤버별 팔 나열
(`H-353`/`H-362`)이 필요 없어지고 8.5/8.9의 예산이 줄 가능성 — 단 **생성 D 규모에서 재야 한다**(한도 플래그·
`spec.shorthandtypes` 양·음성 유지). 값 타입에 마커 필드 둘이 들어가는 quad-types 표면 변경이라 결정 뒤 별도 단위.
8.8의 `ModifierMarker`·스파이크 `32`의 반공변 팬텀 `__quadRefAccepts`(옛 이름, 지금 `__quadRefIn`)와 같은 계열(팬텀 필드로 변성을 고르는 것).

## 8.12. 큰 생성 파일 안에서의 제네릭 별칭 전개는 솔버 제약 한도를 넘긴다 — `FieldOut<T>`는 `types.luau`에서 별칭하고 D는 재별칭만 (2026-09-07 실측)

**증상**: Tween을 quad-roblox로 옮기며(`tween-plan.md` "패키지 경계" 절) 생성 D의
`FieldOut<T>`를 `QuadTypes.FieldOut<T | Tween<T>>`로 바꾸자 `export type D`(31클래스 Param
인스턴스화 자리, `D/init.luau` 끝의 `return function(quad): D`)가 **"Code is too complex to
typecheck"** — `LuauSolverConstraintLimit`를 크게 올리면 통과하므로 제약 *수*의 문제다(그 플래그는
2026-09-07 마커 작업이 뺐고 "다시 나면 그때 되살릴 것"이었으나, 원인을 찾아 플래그 없이 닫았다).
인라인 유니언(`T | Tween<T> | QuadTypes.State<T | Tween<T>> | QuadTypes.None`)도 같다. 정밀 엔진 타입
(`TweenInfo`/`Enum.*`)이나 quad-types 쪽 정의 위치는 무관(각각 되돌려도 실패 — 이분 탐색).

**통과하는 모양**: 같은 전개를 **quad-roblox `types.luau`가 `export type FieldOut<T> =
QuadTypes.FieldOut<T | Tween<T>>`로 만들고 D는 `type FieldOut<T> = Types.FieldOut<T>`로 재별칭만**
한다(생성기 `emit`이 그렇게 찍는다). 옛 모양(`QuadTypes.FieldOut<T>` — 외부 모듈 별칭을 T 하나로
인스턴스화)도 같은 이유로 통과했던 것. 즉 **외부 모듈의 별칭을 단순 인자로 인스턴스화하는 건 싸고,
D 파일 안에서 유니언을 새로 조립하거나 유니언 인자로 인스턴스화하는 건 Field/Peek가 쓰이는 수백
자리마다 제약을 만든다.** 8.5(Tarjan)·8.9(iteration)와 같은 계열의 예산 문제이며, 생성 파일에 새
별칭을 넣을 땐 "전개는 D 밖(types.luau)에서, D는 재별칭"을 기본으로 할 것. 실측 명령:
`luau-lsp analyze`(test.sh 플래그 그대로) — 실패는 1.2s 만에 나고, 통과 전체는 3s대.

## 8.13. 신 솔버(`luau-lsp --flag:LuauSolverV2`)는 함수 인자 테이블 리터럴 안의 인라인 무주석 `:Compute`를 못 푼다; 테이블 인덱서는 불변이라 `{ E }` 변수는 `<Class>Param<E>`가 아니다 (2026-09-08 round8 3차 M 실측)

> **[2026-11-08 재측정 — luau-lsp 1.70.1, 전체 감사]** 이 절의 "파라미터가 풀리지 않는다/`unknown`으로 굳는다"는 1.70.1에서 더 나지 않는다 — 함수 인자 테이블 리터럴 안의 인라인 `:Compute`와 숫자 키 자리의 인라인 `:Observer`·`PreRef:Callback` 모두 무주석 매개변수가 추론되어 안의 오용이 잡힌다. 남는 구멍은 **인라인 `:Compute`의 반환 타입이 그 프로퍼티와 대조되지 않는 것**(숫자를 `Text`에 돌려줘도 조용하다) — 그래서 "주석 단 지역 변수로 빼라" 권고는 그대로다. 사용자 문서(시작하기 05·08, how-to 01·02)는 같은 날 고쳤다.

> **[2026-10-20 — 3.4.0 실측, luau-lsp 1.70.1]** 클래스 먼저 표면의 요소 테이블에서는 이 진단이 나지 않는다(`q.Elem "Frame" { Size = n:Compute(function(h) … end) }` 깨끗). 대신 §1이 그대로 드러난다 — 인라인·파라미터 주석·바인딩 주석(`local c: State<UDim2> = n:Compute(…)`)·꺼내 둔 변수 어느 꼴이든 **틀린 반환 타입(UDim2 자리에 숫자)이 통과**하고, 평범한 `Source<number>`를 놓은 자리만 잡힌다. 사용자 문서 how-to 08 표 첫 행이 이 서술. **같은 날 갈라 잼(사용자 질문 "luau-lsp 버전을 올린 영향인가")**: 표면 둘(3.3 생성 D — 커밋 `04e5bdcd` 임시 worktree / 3.4.0) × luau-lsp 둘(1.69.0 / 1.70.1) 네 칸 모두 B·C·D(주석 있는 꼴)는 통과, E만 에러 — 구멍은 표면·버전과 무관한 §1. 갈린 것은 인라인 무주석 A 하나로, 1.69.0에서만 8.13 진단이 나고(표면 무관) 1.70.1에서 사라졌다 — 그 진단의 기대 타입도 `-> number`(소스 쪽)라 원래 프로퍼티 대조가 아니었다.

- **인라인 `:Compute`**: `q.Declaration.Frame({ ZIndex = n:Compute(function(h) return h:Get() + 1 end) })`가 strict + 신 솔버에서 TypeError(*"Expected
  `(StateData<number>, number?, ...any) -> number` but got `<a>(t1) -> add<a, number>` … `Get` is a read-only property"*). 함수 **인자로 넘기는 테이블
  리터럴 안**에서만 깨진다 — typed 파라미터·주석 대입(`local t: Rec = {...}`)·`:With`/`:Gate`/`:Apply`/`:Mapped` 인라인은 통과. ~~children 배열 자리~~ **[2026-09-27 round13 S6 정정]** children(숫자 키) 자리도 똑같이 깨진다 — `D.Frame({ q.Tag("Card"), count:Compute(function(c) … end) })`(GS 05)와 배열부에 직접 넣은 `state:Compute(function(c) … return D.TextLabel({…}) end)` 둘 다 named field와 같은 "Get is a read-only property" 에러(`audit/round13/s6-inline-compute/iso-g-*`·`iso-h-*`). 자리가 아니라 **인라인 `:Compute` 호출 자체**가 관건. 처방은 파라미터 타입 주석(`c: q.StateData<number>`) 또는 지역 변수 추출 — 단 Instance를 돌려주며 `nil` 분기가 있는 콜백은 지역 변수로 빼도 `Expected TextLabel, got nil`이라 반환형 주석(`function(c): TextLabel?`)까지 필요(`iso-h-*-after2`; **[2026-09-27 S10]** 실 문서 사례는 GS 14 §4 `:Single` 콜백 — 안쪽 `o:` 주석과 무관하게 이 두 에러가 나고 수정 전부터 그랬다, `audit/round13/s10-snippet-recheck/probe-gs14-min.luau`). **곁가지(원인 미규명)**: `n:Compute(function(s, previous, d) … end, doubled)`처럼 파라미터 셋 + 후행 dep의 무주석 Compute(GS 19:64)는 테이블 밖 평범한 대입에서도 결과 State가 무제약 타입이 돼(`local x: string = total`이 통과) 그 뒤 인라인 사용의 에러가 조용히 사라진다 — 8.13이 없어서가 아니라 앞선 추론 실패 때문(`gs20-laziness.luau`·`iso-f-total-type.luau`). **[같은 날 P-S6b로 닫힘 — 별개 구멍이 아니라 §1 그 자체]**: 무주석으로 받은 `:Compute` 결과는 파라미터 수·dep 유무·주석 여부와 **무관하게 전부** 에러 타입이다(quad 없는 최소 재현 매트릭스 `audit/round13/s6b-compute-hole/min-matrix.luau` — 변수는 "재귀 반환의 타입 인자가 `T`와 다른가" 하나; 같은 GS 19의 `doubled`(파라미터 하나·dep 없음)도 똑같이 무제약). 8.13 에러는 **리시버 타입이 살아 있을 때**(Source·주석 달린 State)만 뜨고, 리시버가 무주석 Compute 결과면 그 위의 호출은 통째로 무검사 — GS 19를 고친다면 바인딩 주석(`local total: q.State<number> =`)과 `s:` 주석을 같이. 처방 후보 다섯 중 통과하는 것은 바인딩 주석뿐(§1① 규칙 그대로; 단 RHS 콜백은 여전히 무검사). 곁 효과 하나(어느 항목에도 없던 관측): 후행 dep 파라미터 `d`는 `...any`에서 오므로 `any`고, 반환식에 `d:Get()`이 산술로 섞이면 `U = any`가 된다(비재귀 `Box<U>` 대조에서 확인) — quad-types `...any` 설계("콜백 안 dep 파라미터에 주석")를 어겼을 때의 비용이며 지금은 §1이 가려 관측되지 않는다. 문서 전수: 후행 dep을 넘기는 `:Compute` 12건 중 11건이 무주석 바인딩(core/03:91만 주석), 후행 dep 없는 것까지 합치면 무주석 바인딩 45줄·주석 14줄 — round13 `Q105`.
  `luau-analyze`(구 솔버)는 통과라 `test.sh`는 못 보고 사용자 에디터는 본다. §1②의 "무주석으로 통과"는 이 자리엔 해당 없음. 우회: 별도 문장으로
  빼서 `local lbl: State<string> = n:Compute(...)`. 순수 Luau 최소 재현은 실패(`Box<T>` 모사는 신 솔버에서도 클린) — quad의 `StateData`/`State`
  분리 + `previous: U?` + `...any` 조합 특유일 가능성, 원인 미확정. **[2026-10-06 원인 확인 — `audit/types/consumer-type-surface-2026-10-06/` F1]** 뿌리는
  quad 모양이 아니라 luau-lsp 1.69.0(Luau release 729)의 순수 Luau 한계다: **다른 호출의 인자인 테이블 리터럴 안에서 호출에 넘긴 람다는 기대 함수
  타입으로 매개변수가 정해지지 않고**, 본문 사용에서 구조 타입이 추론된다(`take({ cb(function(inst) … end) })` — 테이블이 인자가 아니거나 테이블이
  없으면 통과; 순수 재현 `probes/pure`의 repro_inline_lambda_pure). 같은 파일이 luau-analyze 0.734에서는 통과해 더 새 Luau에서 고쳐졌을 가능성이
  높다(quad 실물로는 미확인 — 그 CLI에 Roblox defs가 없다). 그 위에 quad의 `Get: (self: StateData<T>) -> T`가 겹쳐 에러가 된다 — 추론된
  람다 `self`(`{ read Get: (t1) -> a }`)를 실제 `StateData<T>`가 만족하지 못한다(`self` 자리가 반공변). `Get`의 `self`만 `any`로 바꾸면 F1이
  풀리는 것까지 쟀으나(대가: `self:Get()`을 그대로 돌려주는 무주석 람다의 결과 무검사) **사용자 결정(2026-10-06): 타입은 바꾸지 않고 luau-lsp를
  기다린다**(`feedback/consumer-kits-2026-10-05.md` 회신 블록 — "(a-최소)는 메인 권고대로 안 함") — 처방은 그대로 `self` 주석(아래 8.36). 부수: 같은 자리 인라인 `:Gate`의 `emit()` 무인자 호출도 시그니처 추론을 깨뜨린다.
- **인덱서 불변성**: `local kids: { Instance } = {...}; q.Declaration.Frame(kids)`는 `{ Instance }`(정확히 `{ FrameElem }`이어도)가 `FrameParam<FrameElem>`의
  `[number]: E`와 불변 관계라 TypeError(유니언 56팔을 나열하는 50줄 메시지). 통하는 형태: `q.Declaration.Frame({ table.unpack(kids) })`, 개별 나열, 변수를 처음부터
  `FrameParam<FrameElem>`으로 선언. 미리 만든 props 변수(`{ Name = "a" }`)도 같은 뿌리로 막히나 `local p: FrameParam<FrameElem> = {...}` 선언으로 통과.
  관용구 확정은 round8 §11 Q44.
- 같은 실측의 나머지와 결정(**[2026-09-08 회신, round8 §17]**): 무인자 `Store()`의 strict TypeError(`T` unknown → `keyof<unknown>`)는
  **`H-508`** 오버로드 교집합 `(() -> Store<{}>) & (<T>(T) -> Store<T>)`로 닫음(스파이크: 두 솔버에서 무인자·`{}`·필드·예약 키 진단 전부 정상,
  런타임 무변경; 생성자 함수엔 기본 타입 파라미터 문법이 없어 `<T = {}>`는 불가). `store:Of(name)` **무주석은 `Source<any>`** — 설계대로
  주석 필수(`Of<<T>>("x")` 또는 `local x: Source<T> = st:Of("x")`), Q46 (a) 문서화. 컴포넌트 경계 별칭은 **재노출하지 않는다** — 사용자 확정
  Q45 (c): *"직접 require D해서 타입 필요하면 직접 꺼내는 걸로 … 재노출 상태로 인해 모듈 자체가 너무 더렵혀짐"*, 사용자 문서는
  `require("…/D")` 경로를 안내한다. Q44는 (a) 관용구 문서화(위 인덱서 불변 항목).

## 8.14. `StripNil<T>` 타입 함수로 nil을 벗길 수 있다; 제네릭 함수 값·`StateData<any>` self는 `Apply`의 함수 오버로드 자리에 안 들어간다 (2026-09-08 실측)

- **`Ref:Unwrap()`의 반환 타입.** `<U>(self: Ref<U?>) -> U`로 nil을 벗기려 하면 구·신 솔버 모두 `unknown`이 된다(스파이크). 대신
  `type function StripNil(t)`(유니언 성분에서 `nil`을 빼고 `types.unionof`로 재조립, 성분 하나면 그것)을 `quad-types`에 두고
  `Unwrap: (self: Ref<T>) -> StripNil<T>`로 선언하면 양쪽 솔버가 `number?` → `number`, `(number | string)?` → `number | string`,
  nil 없는 `T`는 그대로 준다. 신 솔버는 타입 함수 본문도 검사하므로 `local comps: { type } = {}`처럼 지역 테이블에 주석이 필요하다.
- **`Operator.Not`의 타입.** `state:Apply(Operator.Not)`에서 `Not`을 `<T>(self: StateData<T>) -> State<boolean>`(제네릭 함수 값)로
  두면 `Apply`의 함수 오버로드(`<U>(self, factory: (State<T>) -> U) -> U`)에 안 들어가고, `(self: StateData<any>) -> …`도 안
  들어간다(구 솔버 "None of the overloads … compatible"). `(self: any) -> State<boolean>`만 통과 — 인자 `T`를 쓰지 않는 단항
  콤비네이터는 self를 `any`로. 숫자 콤비네이터(`NumOp = (self: StateData<number>) -> State<number>`)는 그대로 들어간다.

## 8.15. 타입드 `Indexed` 콤비네이터(`state:Apply(Operator.Indexed<<Theme>>("Primary"))` → `State<string>`)는 지금 솔버로 못 만든다 (2026-09-08 실측, 사용자 제안)

**[2026-09-10 개명]** `Operator.Index`는 사용자 결정 (b)로 `Operator.Indexed`가 됐다(소비자가 없을 때 이름을 갈라 둠 — 픽 함수를 받는 일반형 `Indexer`를 나중에 따로 두기 위해, `ROADMAP.md` 백로그). 아래 본문의 `Index<<…>>` 표기는 스파이크 당시 이름 그대로다.

사용자 제안: 테마처럼 키로 값을 꺼내는 파생이 흔하니 `Apply(Index<<Type>>("key"))`가 타입드로 되면 좋겠다. 스파이크 여섯(구·신 솔버 동일):
- 네임스페이스 **필드** 타입 `Index: <T, K>(key: K) -> (self: StateData<T>) -> State<index<T, K>>` — 리터럴 인자의 `K`가 `string`으로 넓혀져
  `index<Theme, string>` 실패. `key: K & (string | "")`·`key: K | ""`·`key: K & keyof<T>`(사용자 힌트 둘 + OnChange 실측 관용구)로 `K`는 싱글턴으로
  살아나지만(`"Primary" <: 'a`, 오타 "Nope"도 keyof가 잡음) **반환 자리**의 `index<T, K>`는 그 경계 제네릭을 못 풀어 "Property
  ("Primary" <: 'a) does not exist". 별칭 반환·`typeof(로컬 함수)`·로컬 별칭 호출 전부 같다. OnChange가 통과한 건 `index<PropTypes, K>`가
  같은 호출의 **파라미터** 자리였기 때문 — 반환 자리엔 안 통한다.
- **State 메소드** 형태 `Index: <K>(self: StateData<T>, key: K & keyof<T>) -> State<index<T, K>>` — 호출 자리는 정확(`theme:Index("Size")`
  → `State<number>`, 오타 잡힘)하지만 `State<T>` 자체에 `keyof<T>`가 들어가 **테이블이 아닌 모든 `T`**(`State<string>`·`State<number>`)가
  "Type 'string' does not have keys"로 죽는다 — 결과 타입이 재귀적으로 그 메소드를 갖기 때문. 조건부 타입이 없어 못 가린다.
- 로컬 **함수 선언** `local function Index<T, K>(key: K)`는 직접 호출에선 통과하지만 `Quad` 표면은 필드라 쓸 수 없다.
결론(사용자 결정, 같은 밤): **결과 타입을 호출자가 직접 주는 `Operator.Indexed<<V>>(key)`**(`(key: any) -> (self: any) -> State<V>`)로 구현 —
*"실제 인덱스 결과에 해당하는걸 Index<T>(k) 에 넣게 하는게 나을지도. 나중에 무주석 추론 가능해지면 그 때 옮기는게 나아보여."* 키에서
추론하는 형태는 그때 다시(백로그).
부수(round9 둘째 리뷰): `state:Apply(Operator.*)`의 **결과**를 엉뚱한 타입에 대입해도 에러가 안 난다 — `:Compute` 결과 타입이 `State<T>`
순환 타입 안에서 억제되는 기존 한계라(손으로 반환 타입을 적은 인라인 팩토리는 잡힌다), 인자 쪽 검사만 실질이다. `spec.operator`의
`local x: State<number> = …` 주석은 문서 가치이지 단언이 아니다(`spec.context`의 `Get`/`Unwrap`은 실제로 단언한다).

## 8.16. 생명주기 훅의 요소 타입 `I`는 명시적 타입 인자로만 채워진다 — `q.OnCreated<<Frame>>(fn)`; 콜백 파라미터 주석은 신 솔버에서 죽는다 (2026-09-09 실측)

`quad-types`의 `OnCreated: <I>(fn: (inst: I, ref: PreRef<I?>) -> ()) -> PreRef<I?>`(`OnRendered` 동일)에서 `I`를 콜백 쪽 주석
`q.OnCreated(function(inst: Frame) … end)`으로 채우면 신 솔버(`luau-lsp --flag:LuauSolverV2=true`, test.sh 플래그·defs 동일)가 그 호출 줄에서
`Type functions do not currently support types of the form '*error-type*'`를 넷 낸다(구 솔버 `luau-analyze`도 같은 에러 — docs 2차 검증 실측) — 반환 `PreRef<I?>`의 `I`가 콜백 주석에서 역추론되지
않아 error-type이 되고, 그 위의 타입 함수(`StripNil` 등)가 그걸 거부하는 모양. 명시적 타입 인자 `q.OnCreated<<Frame>>(function(inst) … end)`는
클린(같은 파일에서 두 형태를 나란히 두고 실측). 로컬에 주석을 다는 우회(`local h: QuadTypes.PreRef<Frame?> = q.OnCreated(...)`)도 실패
(docs 재작성 에이전트 실측). 스펙 `spec.hooks`는 무주석 `q.OnCreated(function() end)`만 써서 이 구멍을 안 밟았다. `quad-types`의 그 주석은
같은 날 정정했고, 사용자 문서(docs-ignoreme reference/04·skills)는 `<<Class>>` 형태로 통일. 발견 경위: docs-ignoreme 재작성 중(2026-09-09,
`session/2026-09-09-01-docs-polish.md`).

**[2026-09-27 round13 H-632]** 위 문단은 "콜백 파라미터에 타입 주석을 붙였을 때"의 에러만 말한다 — 완전 무주석 콜백(`q.OnCreated(function(inst) end)`)은
이 에러를 **안 낸다**. `I`가 타입 인자로 채워지지 않은 채 조용히 통과하고, `inst`는 특화 타입을 얻지 못해 그 콜백 안에서 자동완성이 안 뜬다(스펙
`spec.hooks`가 안 밟은 이유가 바로 이 무주석 형태를 썼기 때문이었다는 뜻). how-to 08 §7 체크리스트가 이 관측을 반영해 두 행으로 갈렸다.

## 8.17. 테이블 타입의 인덱서는 하나뿐이라 `[AttrKey]` 해시 키를 `<Class>Param`에 따로 못 단다 — 키 유니언 확장은 되지만 값은 children 유니언에 대조된다 (2026-09-09 스파이크, 사용자 결정 "안 함")

`D.Frame({ [q.AttrKey("Hp")] = hp })`는 strict 신 솔버에서 에러 둘 — 키 `Expected this to be 'number', but got 'AttrKeyObject'`, 그리고 값이 배열부 원소
타입 `E`(children 유니언)에 대조돼 `State<number>` 거부. 스파이크(사본에서 test.sh 플래그 그대로): (a) 인덱서 둘은 `SyntaxError: Cannot have more than one table
indexer`; (b) `Param & { [AttrKey]: V }` 교집합은 평범한 배열 리터럴조차 못 들어감; (c) AttrKey를 문자열 계열로 바꿔도 계산된 문자열 키는 같은 에러이고 `[string]`
인덱서를 두면 배열부가 `Unexpected array-like table item`으로 죽음(게다가 런타임 표현은 브랜드 객체라 `_newUncachedKey` 불변식과 충돌); (d) 생성자를 오버로드
`((ChildrenParam) -> T) & ((AttrsParam) -> T)`로 가르면 테이블 리터럴 인자에 대해 양성까지 "None of the overloads … compatible"(`H-508`의 Store 오버로드는
테이블 리터럴 자리가 아니라 통했던 것). **살아남은 모양은 `[number | AttrKeyObject]: E`뿐** — 키·값 도메인은 독립 검사라 키 에러만 사라지고 값은 `:: any`
(V1'; 정밀도 손실 0, 시간 무변화, `AttrKeyObject`에 순수 팬텀 `read __quadAttrKey: true`를 얹어야 아무 `{ Name: string }` 테이블이 새는 걸 막음). 값까지
`E | AttrSlot`로 열면(V2) 배열부 음성 10 중 7 손실(맨 문자열·숫자·Color3가 자식으로 합법), 엔진 값만(V2b)이면 2 손실·스칼라는 여전히 캐스트. `Attr/Key.luau`
헤더가 AttrKey를 "패밀리가 못 덮는 엔진 타입용"으로 못박아 스칼라는 `StringAttr` 등의 몫이라 V2b가 그 서술과 겹친다. **사용자 결정: 안 함**(`attribute-plan.md`
2026-09-09 항목).

## 8.18. type function 안에서 `pcall`은 쓸 수 없고, luau-lsp는 **다른 모듈에서 export된 type function을 아예 평가하지 않는다** (2026-09-10 실측)

> **⚠️ [2026-11-19 정정 — 사용자 결정 desk Q3: 최소 luau-lsp 1.70.1]** 1.70.1과 최신 Studio Script Analysis에서는 type function 안 `pcall`이 된다(에러를 잡고 다른 갈래를 돌려준다 — 같은 날 최소 프로브). 아래 "pcall 불가"는 1.69.0 한정 관측이다. 그 위에 선 우회(`type-version-check`의 `tag` 선검사, `quad-roblox-types` Surface의 Deny 목록)는 지금도 동작하므로 그대로 두고, 걷을지는 따로 재 본다. 사용자 기준: *"기준은 roblox studio 에서 그것이 작동하느냐가 되어야 한다 … 공식이 업데이트 했다면 우리 또한 그 공식 버전에 맞게 최소 버전을 올리더라도 무방함"*.
>
> **[2026-11-23 재측정 — CLI 근거, Studio 확인 전]** luau-lsp 1.70.1(모든 FFlag 켬)과 luau-analyze 0.734에서, 음성 대조(일부러 낸 타입 에러)와 1.69.0 대조를 같이 둔 프로브로: (1) `tag` 선검사와 `pcall` 판은 맞는 패턴 진단 0·틀린 패턴·비리터럴 인자 진단이 두 도구에서 글자까지 같다 — `tag` 판이 더 짧고 의도한 경우만 잡아 그대로 둔다(1.69.0은 `pcall` 판에 `Unknown global 'pcall'`과 "not supported in type functions"를 낸다). (2) 프라이밍(`type _Prime`)을 지워도 소비자 자리(직접 `CheckVersion<…>`, quad-types `CheckedQuad`를 거친 것 둘 다)의 틀린 패턴 진단이 난다 — `LuauDoNotExportBrokenTypeFunction`이 1.70.1 바이너리에 없다(1.69.0엔 있다; 같은 프로브를 1.69.0으로 돌리면 진단 0). Studio 동기값은 그 플래그가 `False`(2026-11-23 clientsettingscdn). 그래서 `_Prime`과 `type-surface-check.py`의 프라이밍 게이트를 걷었다(8.22). (3) Surface Deny 표는 이 한계의 우회가 아니었다 — 표를 통째로 비워도 47개 클래스 표면이 1.69.0·1.70.1 모두 선다(`base/surface-plan.md`의 "위험 하나" 항목). 최종 판정은 Studio Script Analysis 확인 뒤.

`type-version-check`의 `CheckVersion`이 `actual:value()`를 `pcall`로 감싸고 있었다. luau-lsp 1.69.0(신 솔버)은 그 줄에 `Unknown global 'pcall'`을 내고 함수 평가를 건너뛰었고(일부러 틀린 패턴에도 진단 0), 같은 파일의 단독 type function에서는 `pcall`이 "this function is not supported in type functions"로 죽는다(2026-09-09 에이전트 실측). **처방**: `pcall` 대신 `t.tag == "singleton"`으로 먼저 보고 `:value()`를 부른다 — 2026-09-10 사용자 결정("릴리즈 전엔 언젠간 쳐내야할 것")으로 적용. 적용 뒤 `luau-analyze`(0.734, 구·신 솔버 모두)는 `CheckVersion<"3.0.0", "2.*.*">`에 `types.never` 진단과 `print` 메시지를 정상으로 낸다.

그런데 **luau-lsp 1.69.0은 적용 뒤에도 `CheckVersion`을 평가하지 않는다.** 원인을 좁히니 우리 코드가 아니다 — 한 줄짜리 `export type function Echo(t) return types.singleton(t:value()) end`를 다른 파일에 두고 `local a: M.Echo<"q"> = 5`를 검사하면 `luau-analyze`는 `Expected "q", got number`를 내지만 luau-lsp `analyze`는 진단 0이다(같은 파일 안의 type function은 luau-lsp도 정상 평가 — `print`·`types.never`·런타임 에러 전부 보인다). 즉 **모듈 경계를 넘는 type function은 luau-lsp에서 조용히 무효**다. 따라서 편집기에서 `CheckedQuad` 컴파일 타임 게이트는 여전히 안 보이고, 런타임 게이트(`UseProvider`의 버전 검사)가 정본이라는 사실은 그대로다. luau-lsp 버전을 올릴 때 이 프로브(`Echo` 두 파일)를 다시 돌려 보면 된다.

**⚠️ [2026-09-16 정정 — 위 둘째 문단은 틀렸다.]** "모듈 경계를 넘는 type function은 luau-lsp에서 조용히 무효"는 우리 검사 명령의 **FFlag 구성**이 만든 관측이었다. 원인은 플래그 하나 — `LuauDoNotExportBrokenTypeFunction`. `luau-lsp analyze`는 옵션 없이 부르면 **모든 FFlag를 켠 채** 돈다(`--help`: *"--no-flags-enabled: do not enable all Luau FFlags by default"*), 그 상태에서 이 플래그가 `true`라 **정의 모듈이 자기 type function을 한 번도 인스턴스화하지 않으면 그 함수가 수출되지 않아** 소비자 쪽 `M.Fn<…>`이 진단 없이 `*error-type*`이 된다. Luau 컴파일 기본값과 Roblox 동기값(2026-09-16 clientsettingscdn)은 둘 다 `false`이고, VSCode 확장은 `--no-flags-enabled` + 동기값으로 서버를 띄우므로 **실사용자(VSCode 확장·Studio)에겐 이 문제가 없다** — `CheckedQuad` 편집기 게이트도 그쪽에선 2026-09-10 이후 줄곧 동작하고 있었다. 실측 경위·이분탐색은 `audit/studio/d-factory-studio-probe-2026-09-16/REPORT.md`. 재현: `luau-lsp analyze --flag:LuauSolverV2=true --flag:LuauDoNotExportBrokenTypeFunction=false <소비자 파일>`이면 같은 바이너리가 정상 진단을 낸다. **규칙(8.22)**: 수출하는 type function은 정의 모듈 안에서 한 번 인스턴스화해 둔다("프라이밍") — 그러면 이 플래그가 켜져도(앞으로 기본값이 될 수 있다 — "전부 켬"에 든 플래그는 개발 중 동작이다) 소비자가 임의 인자로 쓸 수 있다(인스턴스화 한 번이 함수 전체를 열고, 인자는 달라도 된다 — 실측). ~~test.sh의 analyze는 그대로 "전부 켬"으로 둔다 — 프라이밍 누락을 미리 잡는 조기 경보다.~~ **[같은 날 code-review 정정]** 그 구성은 경보가 아니다 — 프라이밍 없는 함수의 오용은 소비자 쪽이 `*error-type*`으로 조용히 흡수돼 exit 0이다(실측; `CheckVersion`이 며칠간 미프라이밍인 채 통과한 것이 증거). 기계 규칙으로 대체: `scripts/type-surface-check.py`가 소스 폴더의 `export type function F`마다 같은 파일에 `F<` 인스턴스화가 있는지 검사한다(test.sh 게이트).

## 8.19. 제네릭 팔이 든 함수 오버로드(교집합)는 신 솔버가 제네릭 팔을 고르지 못한다 — `Slot:Single`은 한 시그니처로 (2026-09-11 실측)

`Slot:Single`을 `:List`처럼 `<Item, UD>`로 바꾸면서(D10, 사용자 확정) `updateFn` 생략 슈거만 `Item = T`로 묶고 싶어
`((self, state: T? | StateMarker<T?>, updateFn: nil?, opts?) -> Slot<T>) & (<Item, UD>(self, state: Item? | StateMarker<Item?>, updateFn: (…) -> (any, UD?), opts?) -> Slot<T>)`
두 팔을 교집합으로 뒀다(순서 양쪽 다 시도). 결과(luau-lsp 1.69, `LuauSolverV2`): 매핑 `updateFn`을 주는 호출이 *"None of the overloads for function that accept 3 arguments are compatible"*로 죽고, "Available overloads"에 제네릭 팔이 나열되긴 하나 선택되지 않는다. 비제네릭 팔만 있는 교집합(`Apply`의 두 팔)은 되므로, 실패 조건은 **팔 하나가 메소드 제네릭인 것**. 한 시그니처 `Single: <Item, UD>(self, state: Item? | StateMarker<Item?>, updateFn: (… )?, opts?)`로 두면 양성 넷(매핑·identity·리터럴+opts·`:List` 대조군, `quad-roblox/test/spec.slottypes.luau`) 전부 통과하고, 그 대가로 identity 슈거에 원소가 아닌 State(`Source<string?>`)를 넘기는 오용을 타입이 못 잡는다 — 런타임 가드(`Slot: this backend cannot mount this value`)가 잡으므로 수용. ~~`Item?` 형태의 파라미터 추론은 문제 없었다(`Source<string?>` → `Item = string`)~~ **[2026-09-27 round13 E33 정정]** 틀렸다 — 매핑 `updateFn`을 주는 호출은 타입 인자를 명시(`sl:Single<<string, nil>>(…)`)하거나 `ctx`를 `Item = any`로 주석해야만 통과한다: 무주석 람다는 `ctx`가 `unknown`으로 굳고, `ctx`를 `Item = string`으로 정확히 주석하면 *"No valid instantiation could be inferred for generic type parameter Item"*(`Item?` 팔이 넘긴 State 자체를 `Item`의 하한으로 잡음). 게이트 `spec.slottypes.luau` 24행이 바로 `Ctx<any, number>` 모양이라 이 결함을 못 봤다. `:List`는 같은 무주석 람다로 통과(대조군). 재현 `audit/round13/e33-reference-signatures/probe_single3.luau`; 처방은 round13 `Q121`.

## 8.20. `<<I>>`로 고정한 생명주기 훅 콜백 안에서 `inst:GetChildren()`의 반환이 `unknown`이 된다 (2026-09-11 실측, GS 08 작성 중)

`q.OnRendered<<Frame>>(function(inst) print(#inst:GetChildren()) end)`가 신 솔버 strict에서 `Operator '#' could not be applied to operand of type unknown`. 같은 식이 최상위나 `PostRef<Frame?>`의 `:Callback` 콜백에서는 통과하고, 같은 콜백 안의 `inst.Size`·`inst.ClassName`·`inst:FindFirstChildOfClass(...)`도 통과한다 — **제네릭 파라미터 `I`로 들어온 인스턴스의 배열 반환 메소드만** 걸린다. 우회는 지역 변수 주석 `const kids: { Instance } = inst:GetChildren()`(**[2026-09-27 E27 정정]** GS 훅 장(지금 09장)이 한때 그 형태였으나 `d3790cdc`에서 주석을 지워 지금 `09-lifecycle-hooks.md` 98행은 무주석 `const kids = inst:GetChildren()`이고 strict에서 이 진단이 그대로 난다 — GS는 nonstrict 전제라 방치, `audit/round13/e27-gs-chain/probe-09-inline-hooks-strict.luau`. 부수 관측: 생성자 테이블 안에서는 `q.OnCreated<<Frame>>`의 콜백 파라미터도 `Frame`으로 고정되지 않고 구조 추론된다 — 테이블 밖에선 `Frame`으로 잡힘(`probe-09-standalone-hooks-strict.luau`)). `reference/sugar/04-lifecycle-hooks.md`의 예제는 `inst.Size`/`inst.ClassName`이라 지금은 안 걸리지만, 자식 순회 예제를 넣을 때 같은 벽 — 8.16과 같은 뿌리(훅의 `I`는 타입 인자로만 채워진다)로 보이나 원인은 좁히지 않았다.

## 8.21. 비균일 재귀 제네릭보다 **앞에 선언된** 별칭이 그걸 인스턴스화하면 그 참조가 통째로 에러 타입(any)이 된다 — `State`/`Source`는 파일 앞쪽에, 참조하는 별칭은 그 뒤에 (2026-09-15 실측, **신 솔버 전용**)

증상: quad-types에서 `DebounceOptions`/`ThrottleOptions`(당시 `Time: number | State<number>`)와 `Operator` 블록(`NumOp` 등 반환 `State<number>`)이 `State<T>` 정의보다 먼저 선언돼 있어, `q.Debounce({ Time = "x" })`·`Time = true`가 통과하고 `s:Apply(q.Operator.Sum(1))` 결과가 무엇에든 대입됐다(`luau-analyze` 0.734와 `luau-lsp` 1.69.0 판정 동일 — **⚠️ 둘 다 신 솔버다**, 아래 정정). `State`를 안 쓰는 옆 필드(`Leading: boolean?`)는 정상 진단.

조건 둘이 **동시에** 성립할 때만 샌다(require 없는 최소 재현): (1) 참조하는 별칭이 대상 제네릭보다 파일에서 먼저 선언, (2) 대상이 **비균일 재귀**(`Compute: <U>(self: S<T>, …) -> S<U>`처럼 다른 타입 인자로 자기를 반환 — §1의 그 모양). 뒤로 옮기거나 균일 재귀(`-> S<T>`만)면 진단된다. 같은 파일 안에서도 새고, 필드를 읽어 `boolean`에 대입해도 진단 0 — 필드 타입 자체가 에러 타입이다. §1은 "그 메소드의 반환만 에러 타입"까지였고, 이건 그 확장이다.

조치(사용자 결정 — 공개 표면 (32) 후속): `FieldOut`/`State`/`Source` 정의를 `StateData` 바로 뒤로 끌어올림(블록마다 내리는 대신 — 앞으로 생길 앞선 참조까지 덮음) + 입력 자리인 옵션 `Time`/`MaxTime`은 `StateMarker<number>`로(8.11 입력 자리 마커 규약; 출력부가 아니라 자동완성 손실 없음). 실측: 옵션 오값 진단, 진짜 State 통과, `Operator` 직접 호출·`Alternative` 반환 정상, 타입 검사 시간 변화 없음. 정적 스캔으로 남은 앞선 참조 셋(`RefCallback`→`Ref`, `SlotItem`→`Slot`은 균일 재귀라 안전; `FieldOut`→`State`는 실측 무해). **규칙: 비균일 재귀 제네릭(`State`/`Source`)을 참조하는 별칭은 그 정의 뒤에 둘 것.** 남은 무진단 `s:Apply(q.Operator.Not)`은 이 건이 아니라 8.14(`self: any` 함수의 `Apply` 오버로드 해소).

**⚠️ 정정 — "두 솔버"는 둘 다 신 솔버였다(같은 날 소스 조사·실측).** `luau-analyze` 0.734의 기본값은 신 솔버다(`--help`: *"--solver={new|old}: selects which typechecker to use (defaults to the new solver)"*; `luau-lang/luau@3fc82b1:CLI/src/Analyze.cpp:143`). 진짜 구 솔버(`--solver=old`)는 이 코퍼스의 `read` 필드를 *"read keyword is illegal here"*로 거부한다(quad-types+quad-base 229건). `read`를 뗀 사본으로 재면 구 솔버엔 **이 순서 의존이 없다** — 대신 비균일 재귀 자리에 "Recursive type being used with different parameters."를 보이게 띄운다.

**왜 순서가 영향을 주나(신 솔버 내부 경로 — opus 소스 조사, `luau-lang/luau@3fc82b1`=0.734; luau-lsp 1.69.0이 쓰는 release 729 `@6e9b580`도 같은 로직 확인):**
- **구 솔버엔 순서 문제가 없다** — 블록을 검사하기 전에 문장을 의존성 순으로 재정렬한다(`Analysis/src/TypeInfer.cpp:497` `toposort`, 타입 참조도 간선 — `Analysis/src/TopoSortStatements.cpp:287`). 비균일 재귀는 본문 안의 그 자리에서만 `RecursiveRestraintViolation`으로 에러 타입이 되고 진단이 뜬다(`TypeInfer.cpp:6086-6088`).
- **신 솔버는 재정렬 없이 제약을 만들어진 순서대로 푼다.** 제약 생성기가 별칭 뼈대를 등록한 뒤(`Analysis/src/ConstraintGenerator.cpp:911`·`:937`) 문장 순서대로 본문을 풀며, 제네릭 참조(`SC<number>`)마다 `TypeAliasExpansionConstraint`를 쌓는다(`:4232`·`:4238`). 앞에 선언된 `OptsC` 안의 `SC<number>` 확장이 SC 본문 안의 `SC<T>`·`SC<U>` 확장보다 **먼저** 큐에 들어가고, 솔버는 벡터 앞에서부터 돈다(`ConstraintSolver.cpp:538`).
- 확장을 처리할 때 **무한 확장 가드**가 별칭 본문을 훑어, 아직 확장 안 된 같은 별칭 참조의 인자가 자기 제네릭 매개변수와 다르면 무한 타입으로 판정하고 **바깥 확장 전체를 `errorType`으로** 묶는다(`ConstraintSolver.cpp:1448-1454`, 판정 `:376-378`). `OptsC`의 확장이 먼저 돌 때 `Compute`의 `SC<U>`는 아직 대기 중이고 `U ≠ T`라 가드가 오판한다 → `SC<number>` 통째가 에러 타입.
- 뒤에 선언하면 멀쩡한 이유: 그땐 SC 본문 확장이 이미 끝나 `SC<T>`는 본문에, `SC<U>`는 error에 묶였고, 가드 방문자는 묶인 타입을 건너뛴다(`skipBoundTypes = true`, `:339`) — 손상은 `Compute` 반환 한 곳(§1)만 남는다. 균일 재귀는 인자가 항등이라 가드가 걸릴 일이 없다. 실패는 캐시되지 않아(캐시 쓰기는 성공 경로 끝 `:1559`) 같은 파일 뒤쪽의 `SC<number>`는 멀쩡하다.
- **진단이 사라지는 이유:** 가드는 즉시 보고하지 않고 `invalidTypeAliases`에 적어 두는데(`:1454`), 보고는 TypeChecker2가 별칭 문장을 감싸는 스코프에서 부모 쪽으로만 찾는다(`TypeChecker2.cpp:1315`, `Scope.cpp:253`) — 기록된 스코프(`OptsC` 정의 스코프·`<U>` 서명 스코프)가 그 경로 밖이라 아무것도 안 뜬다.
- 판별 재현(스크래치 `/code/Projects/quad-scratch/luau-order-probe/`, 레포 밖): SC 앞의 **함수 매개변수 주석**도 샌다(별칭 전용 아님); 앞 별칭이 SC 뒤에 선언된 비제네릭 `SCN = SC<number>`를 거치면 안전; 이미 풀린 다른 모듈의 `M.SC<number>`는 안전; `Compute`가 다른 이름의 별칭을 거쳐 자기를 반환하면 가드(별칭 신원 비교)가 못 잡아 누수 없음 + 재귀 진단이 보임. 미완: 제약 처리 순서를 무작위화하는 `randomizeConstraintResolutionSeed`(CLI 미노출)로의 판별.
- 업스트림: 정확히 이 증상의 이슈는 못 찾음 — 인접 #921(구 솔버 순서 의존, icebox), #1438(신 솔버 재귀 에러), #2380, RFC "Relax the recursive type restriction". 새로 보고할 만한 버그로 보임(보고 여부는 사용자).

**실무 규칙(보강 — 입력 자리는 애초에 8.11의 마커 원칙과 `scripts/type-surface-check.py` 게이트가 막는다):** 비균일 재귀 제네릭 별칭은 그걸 인스턴스화하는 **모든 별칭·주석보다 먼저** 선언하거나 다른 모듈에서 가져와 쓸 것 — 신 솔버가 앞선 확장을 무한 타입으로 오판해 통째로 에러 타입으로 만들고 진단도 내지 않는다.

## 8.22. 수출하는 type function은 정의 모듈에서 한 번 인스턴스화해 둘 것(프라이밍); 클래스 타입 데이터는 체커마다 다르고 읽기 전용 표시는 어디에도 없다 (2026-09-16 실측 — 생성 `Declaration` 팩토리화 조사)

> **⚠️ [2026-10-20 뒤집힘 — 3.4.0]** 아래 "결정(사용자, 2026-09-16): 지금의 생성 `Declaration`이 stable 표면이다"는 2026-10-16 사용자 결정("이전 D는 포기하자")으로 뒤집혔고 3.4.0에서 생성 `Declaration`은 지워졌다 — 표면은 타입 함수(`base/surface-plan.md`). 프라이밍·체커마다 다른 클래스 데이터 관측은 그대로 유효하다.

생성 `Declaration`(5250줄)을 Luau type function으로 대체할 수 있는지 luau-lsp 1.69.0(핀 defs)·사용자 VSCode(확장 — 정의 파일은 확장이 받는 globalTypes PluginSecurity 판, 레포 밖)·Studio 셋에서 실측했다(팩·결과 `audit/studio/d-factory-studio-probe-2026-09-16/`, 결정 `session/2026-09-16-01-d-typefunction-measurement.md`). 남기는 사실:

- ~~**프라이밍 규칙**~~ **[2026-11-23 걷음 — 8.18 둘째 배너]** luau-lsp 1.70.1에는 그 플래그가 없어 프라이밍 없이도 수출된다(1.69.0 대조로 확인); `type-version-check`의 `_Prime`과 `type-surface-check.py`의 게이트를 지웠다. 옛 서술: 8.18 정정 참고. `export type function F(...)`를 두는 모듈은 `type _Prime = F<…>` 같은 인스턴스화를 하나 둔다(`export`는 불필요하고 공개 이름만 늘린다 — code-review 실측)(`type-version-check`에 2026-09-16 적용). 이 세션이 만들 뻔한 팩토리 생성기 출력에도 같은 규칙이 든다.
- **type function은 extern(클래스) 타입을 걸어 올라갈 수 있다**: `cls:properties()`(그 레벨만), `cls:readparent()`, `tostring(cls)`가 클래스 이름. `:name()`·`:parent()`는 없다. `types.newtable`의 props 인자는 `{[type]: {read: type?, write: type?}}`(optional 주석이 아니면 본문 검사가 거부), ~~`types.optional`은 없다~~(**[2026-11-19 정정]** 있다 (2026-11-19 실측 — luau-lsp 1.70.1과 최신 Studio Script Analysis가 같은 결과, 사용자 결정 desk Q3로 최소 버전 1.70.1); 옛 우회: `unionof(t, singleton(nil))`).
- **체커 동작은 세 환경이 같다** — 진단 문구 글자까지, 테이블 키 자동완성(type function이 만든 테이블에서도 뜬다 — LSP completion 실측 79필드), 재귀 Modifier 체이닝, 프라이밍 플래그 반응까지. **다른 것은 타입 정의 데이터다**: `Frame` 체인의 프로퍼티 수가 핀 defs 1>50>15>0>55>5 / 사용자 VSCode defs 1>45>11>0>53>5 / Studio 1>55>16>0>58>6. Hidden `Transparency`가 최신 defs엔 없고, Studio `keyof<Frame>`엔 deprecated `BackgroundColor`·`DataCost`가 있으며, 이벤트가 defs에선 `Connect`를 가진 테이블·Studio에선 `extern:RBXScriptSignal`(단 `index<index<Frame,"MouseEnter">,"Connect">`는 Studio에서도 `(func: (x: number, y: number) -> ()) -> RBXScriptConnection`으로 정직), `FontFace`가 한쪽은 extern·한쪽은 테이블.
- **type function API의 extern 세부(Studio 실측, 사용자 회신)**: `readproperty`는 **테이블 전용**("expected self to be either a table, but got extern") — extern 멤버는 `properties()`를 돌아 찾는다(`RBXScriptSignal` extern은 `Connect`/`ConnectParallel`/`Once`/`Wait`를 함수로 주고, `Connect`의 `parameters().head`는 `{self: RBXScriptSignal, 콜백}` — **콜백은 2번째로 리눅스 테이블 경로와 같다**, Studio 재실행으로 확정). 이벤트 콜백 추출은 세 환경 공통으로 "`properties()`에서 `Connect` → `head[2]`". 인스턴스화된 extern 시그널의 `readparent()`는 **같은 이름의 원형**(`RBXScriptSignal`)을 돌려주므로 체인 루프는 이름이 아니라 깊이 상한·신원으로 끊는다. Studio의 `properties()`는 메소드(`SetTextFromInput`)·Deprecated/Hidden(`Font`·`FontSize`·`TextWrap`·`TextColor`)·읽기 전용(`TextBounds`·`TextFits`·`ContentText`)을 한 목록에 해시 순으로 준다(TextButton 자기 레벨 29개; 사용자 VSCode defs는 23개 — Deprecated 쪽이 없다).
- **읽기 전용 표시는 어느 환경에도 없다** — `AbsoluteSize`·`ClassName`이 셋 다 `rw`. ReadOnly/NotScriptable/보안/태그는 API 덤프에만 있고(`H-295`), 타입 데이터에서 파생하는 표면은 그 정책을 **생성 데이터로 따로** 받아야 한다(현 스코프에서 드롭 이름 46개, 클래스 간 이름 충돌은 `Scale` 하나 — `gen-d.py` 덤프 실측).
- **결정(사용자, 2026-09-16)**: 지금의 생성 `Declaration`이 **stable 표면**이다 — 세 환경에서 같은 표면·같은 진단을 냈고 Studio에선 "too complex"도 없다(리눅스 CLI만 한도 플래그 셋이 필요). 클래스 매개 type function 경로(`ModifierOf<Class>`류)는 **unstable 경로**로 따로 열 수 있고 언제든 바뀔 수 있다 — 목적은 gen을 필수가 아니게 두고 필요한 표면만 만들며 D의 줄 수를 줄이는 것이지 1급 대상이 아니다(ROADMAP 백로그). §6(type function을 거친 값의 제네릭 self 체이닝)은 그 경로를 만들 때 다시 본다. **같은 날 후속(docs-review 2-2)**: stable 확정의 첫 결과로 루트 재수출 블록에 `<Class>Modifier`/`Into<Class>`/`<Class>Elem`이 들어갔다(9/15의 "바뀌지 않을 것만" 유보가 풀림).

## 8.23. 이벤트 콜백 자리의 파라미터 수 부족은 타입 에러가 아니다; `store:Of<<T>>`·`Peek<<T>>`·`As<<T>>`는 무검사 캐스트다 (2026-09-16 round10 탐사 D)

`D.Frame { MouseEnter = function(x) end }`(기대 `(number, number) -> ()`)와 `function() end`는 Luau 함수 서브타이핑(적은 인자를 받는 함수는 많은 인자를 받는 함수 타입의 서브타입 — 초과 인자는 버려지는 호출 관례) 때문에 진단 0이다. 파라미터 타입이 다르거나 **더 많으면** 잡힌다. quad 결함이 아니라 언어 성질 — 레퍼런스 roblox/02 이벤트 절에 적었다. `store:Of<<T>>(name)`는 `name`을 `keyof<T>`로 좁히지 않고 `T`도 자유 제네릭이라 실제 필드 타입과 대조하지 않는다(`Peek<<T>>`/`As<<T>>`와 같은 계열) — 레퍼런스 core/04에 명시.

## 8.24. `any`를 인덱스한 무주석 로컬을 `~= nil`로 좁히면 `*error-type* | ~nil`이 돼 호출이 거부된다 — 콜백 로컬엔 타입을 적을 것 (2026-09-21 실측, 신 솔버)

`local cb = v[name]`(`v: any`, `name: string`) 뒤에 `if cb ~= nil then cb() end`를 쓰면 luau-lsp 신 솔버(Roblox defs 유무 무관)가
`Cannot call a value of type *error-type* in union: *error-type* | ~nil`을 낸다. 같은 자리를 `local cb: (() -> ())? = v[name]`으로
주석하거나, `local cb: any = v[name]; if cb then (cb :: any)() end`처럼 truthiness로 좁히거나, `(v :: { [string]: (() -> ())? })[name]`으로
캐스트하면 통과한다(스크래치 다섯 변형 중 무주석 `~= nil`만 실패). 계기: `Handlers/Property.luau`의 Tween 콜백 발화 헬퍼
(`Started`/`Completed`/`Cancelled`, docs-review 1-5). 규칙: **`any`에서 꺼낸 함수 로컬은 호출 전에 함수 타입을 적는다.**

## 8.25. 왼쪽이 교집합인 값은 구조 타입 하나에 대조할 때 **모든 조각**이 만족해야 한다 — `Source<T>`를 "마커 + `{ read Set }`"로 받을 수 없다 (2026-09-21 실측, 신 솔버; **원인 서술은 2026-10-06 정정 — 아래 배너**)

> **[2026-10-06 정정 — 원인 서술과 "유일한 답" 결론; 근거 `audit/types/consumer-type-surface-2026-10-06/`의 "이미 알려진 한계와의 구분" 절]** 아래 표의 관측(다섯 모양 중 넷이 `q.Source("")`를 거부)은 그 조사의 원본 트리에서도 재현됐다(`probes/real/real_825` — 세 줄 그대로 실패). 그러나 **원인은 "교집합 조각을 따로 대조"가 아닐 가능성이 높다**: `StateData`·`State`·`Source`의 메소드를 `read` + 수신자 `self: any`로 바꾼 사본(`cov`)에서는 비제네릭 두 모양(`{ read Set: (self: any, value: string) -> any }`, `StateMarker<string> & { read Set: … }`)이 `q.Source("")`를 받고 음성(주석 단 `State<string>`, `q.Source(5)`)은 계속 거부했다. 즉 실제 원인은 **`Source`의 수신자 `self: Source<T>`가 목표의 `self: any`와 반공변 자리에서 맞지 않는 것**으로 보인다(제네릭 모양 `<T>(… M<T> & { read Set })`의 실패는 8.36의 A1 — 교집합 + 반공변 `T`). 결론의 "전체형 `Source<T>`가 유일한 답"도 반례가 있다 — 원본 타입 그대로에서 `self: never`로 적은 평평한 쓰기 마커(`{ read __quadState: true, read __quadStateValue: T, read Get: (self: never) -> T, read Set: (self: never, v: T) -> any }`)가 `q.Source`를 받고 파생 State·다른 `T`를 거부했다(`probes/real/real_never`, 어긋남 0). 다만 그 모양을 공개 타입으로 내는 갈래는 **사용자가 기각**했고(2026-10-06 — *"일시적 타입을 제공하는 꼴 같아서 … source 에만 선택적으로 이걸 풀어준다는건 다른 곳도 나도 해줘요 하고 나올 이유가 충분해"*), `q.Out`의 `src` 자리는 전체형 `Source<T>`(+ `type-surface: allow`) 그대로다 — 이 정정은 원인 기록이지 표면 변경이 아니다. 메인이 직접 다시 돌리지는 않았다(조사 결과 파일 `probes/results.txt` 대조).

**계기**: `q.Out(name, src)`(되쓰기 슈거, `archive/surveys/2026-09-21-upward-flow-plan.md` 8절)의 `src` 자리를 8.11 규칙대로 마커로 받되 "쓸 수 있는
값"만 통과시키려고 `StateMarker<T> & { read Set: (self: any, value: T) -> any }`로 적었더니 `q.Source("")`를 넘기는 양성 호출이
거부됐다. 에러가 조각별로 난다 — *"Expected `{ read Set: … }` but got `StateData<string>`"*, *"… but got t1(State 본체)"* — 즉
`Source<T> = StateData<T> & State-part & { Revision, Set, Emit }`의 각 조각을 목표 `{ read Set }`에 따로 대조하고 하나라도 실패하면
거부한다. 부분 타이핑 이론의 "교집합은 어느 한 조각이 만족하면 된다"와 반대다. 스크래치로 다섯 모양을 대조(양성 `q.Source("")`,
음성 주석 붙인 `State<string>`, 값 타입 오류 `q.Source(5)`):

| 모양 | 양성 | 음성 거부 | 값 타입 오류 잡음 |
|---|---|---|---|
| `Source<index<PTR, K>>` 전체형 | 통과 | 거부(`Set` 없음) | 잡음 |
| `{ read Set: (any, T) -> any }` 단독 | **거부** | — | — |
| `StateMarker<T> & { read Set }` | **거부** | — | — |
| `{ __quadState, __quadStateValue, read Set }` 한 테이블 | **거부** | — | — |
| `<S>(…, src: S & { read Set })` | **거부** | — | — |

> **[2026-11-06 범위 — 같은 날 예외도 걷힘]** 이 결론은 quad 자신의 표면(`q.Out`의 `OutFn` 예외)에 대한 것이었는데, 같은 날 `q.Out`의 `src`도 `SourceMarker<T>`로 바뀌어 예외가 걷혔다(8.42 — 막혔던 것은 "마커 + `Set`" 모양이지 마커 자체가 아니었다). 아래 결론은 옛 서술이다. 라이브러리 저자 props의 쓰는 자리는 8.41의 `SourceMarker<T>`(불변) + `q.Marker.toSource`가 정본이다.

**결론**(2026-09-21 원문 — "유일한 답"은 위 배너가 정정: `self: never` 평평 마커도 통과하나 사용자가 공개 타입으로 기각했으므로 공개 표면에선 여전히 전체형): 쓸 수 있는 값을 입력 자리에서 요구해야 하면 전체형 `Source<T>`가 유일한 답이다 — `type-surface-check.py`에 `type-surface: allow`로
예외를 달고 이유를 적는다(첫 사례 `quad-roblox/src/init.luau`의 `OutFn`). 비용은 인자가 늘 `Source<T>` 별칭 인스턴스라 구조 전개가 아닌
별칭 대조로 끝나 8.11이 걱정한 재귀 예산을 거의 안 쓴다. **주의**: 음성 시험에 `src:Compute(function(s) return s:Get() end)`처럼 무주석
콜백의 결과를 쓰면 안 된다 — §1의 무주석 파라미터 추론 실패로 결과가 에러 타입이 돼 무엇이든 통과한다(이번 스크래치가 처음 그렇게 잘못
짜였다). 음성은 `(nil :: any) :: State<string>`처럼 주석으로 만들 것.

## 8.26. 옵셔널(유니언) 자리의 자기 재귀 메소드를 가진 제네릭 테이블은 신 솔버가 타입 인자를 검사하지 않는다 — `Slot<Instance>?`·`Modifier?`·`Ref?` 등 (2026-09-26 실측, round13 E7)

**최소 재현**(quad 없이): `type Box<T> = { read V: T, Put: (self: Box<T>, v: T) -> () }`에 대해 `local function G1(b: Box<number>?) end`을
`G1((nil :: any) :: Box<string>)`으로 불러도 진단이 0이다(luau-analyze 0.734·luau-lsp 1.69.0 둘 다 동일 — 재현 파일
`.claude/audit/round13/e7-types-probe.luau`의 `box2.luau` 블록). 조건은 **자기 재귀 메소드**(`Put`의 시그니처가 `self: Box<T>`로 자기 타입을
받음)와 **옵셔널(유니언) 파라미터 자리**가 **동시**일 때뿐이다 — 자기 재귀 메소드가 없는 `Box4<T> = { Put: (v: T) -> () }`는 옵셔널이든
아니든 정상 거부되고, 자기 재귀 메소드가 있어도 **비옵셔널 직접 매개변수**(`function R1(r: q.Ref<Frame?>) end`)나 `State<number>?`/`Source<number>?`
(같은 옵셔널 자리인데도, 아래 "대조" 참고) 자리는 정상 거부된다.

**quad 표면에서 걸리는 자리**(실측): [how-to 01 §4](../../docs/how-to/01-component-conventions.md#4-자식을-받는-컴포넌트에-타입-붙이기)의
`Children: q.Slot<Instance>?`(`q.Slot<<TextLabel>>()`가 통과), [시작하기 11 §1](../../docs/getting-started/11-slot.md#1-자리-잡아-두기--qslot)의
같은 모양, [how-to 09 §2](../../docs/how-to/09-overlays-modal-toast.md#2-열림을-상태로) `Modal`의 `Children`, `read Modifier: TextButtonModifier?`
(다른 클래스 `Modifier`가 통과), `read Ref: q.Ref<TextButton?>?`, `DebounceOptions`/`ThrottleOptions`의 `read Handle: Ref<GateHandle?>?`(**[2026-11-06]** `RefInMarker<GateHandle?>?`로 바뀌어 해소, 8.42). **[2026-11-08]** 문서 쪽 자리(how-to 01 §4·09 §2의 `Children`, how-to 01의 `Modifier`·`Ref`)도 마커(`SlotMarker`·`ModifierInto`·`RefInMarker`)로 바뀌어 닫혔다 — 마커는 옵셔널 자리에서도 검사된다(전체 감사 실측). 시작하기 11은 입문이라 전체형을 두고 캐비엇에 마커를 가리킨다.

**대조**(정상 거부됨): 비옵셔널 자리, 직접 매개변수, `State<number>?`/`Source<number>?`(원인은 좁히지 않았다 — `Box2<T> = { read V: T }`처럼
자기 재귀 메소드가 아예 없는 모양과 같은 결과라는 정도만 확인).

Luau 쪽 한계라 quad 결함이 아니고, 처방은 미정이다 — 상류 보고 여부는 **Q86**(`qa-request/post-implementation-review-round13.md` 표 — `question.md`에는 없다). 지금은 위 세 문서 + 레퍼런스
`sugar/03-debounce-throttle.md`의 `Handle` 옵션에 캐비엇만 넣었다(런타임 가드는 그대로 돈다).


## 8.27. 제네릭 K에 의존하는 type function이 `Source<any>`로 줄어드는 자리는 통과하지 못한다 — 직접 쓴 `Source<any>`는 통과한다 (2026-09-26 스파이크, luau-lsp 1.69.0 신 솔버; round13 Q87)

`q.Out`의 `src: Source<index<PropTypesRead, K>>`에서 생성 맵의 값이 `any`인 이름(클래스 간 충돌 여섯 — `CanvasSize`/`Color`/`Offset`/`Padding`/`Style`/`Transparency`)은 올바른 `Source<UDim2>`를 넘겨도 23건 진단으로 거부된다(`Expected this to be exactly …` — `Source`의 불변 T 자리마다 한 번). 좁혀 본 결과(`audit/round13/q87-spike/candidates/`의 mini 프로브): `Source<index<P, "A">>`(비제네릭, 주석 시점에 이미 `any`)·`<K>(…, Source<any>)`·`<K>(…, Source<Id<any>>)`·K 의존이지만 `any`가 아닌 결과는 통과하고, **`<K>(K & keyof P, Source<index<P, K>>)`에서 `P.A`가 `any`인 경우와 `index<{ A: Source<any> }, K>`처럼 type function이 `Source<any>` 전체를 내는 경우만 실패**한다. 추론(미확정): 보류된 type function 적용을 상대로 기록된 "같은가" 대조가 `any`로 줄어든 뒤에도 실패로 남고, 직접 쓴 `Source<any>`만 `any` 특례를 탄다.

부수 관측 둘: (1) **교집합 오버로드**(`OutFn = F1 & F2`)에서는 K가 문자열 싱글턴으로 추론되지 않고 `string`으로 넓어져(`Property 'string' does not exist on type 'PropTypesRead'`, 반환 `Desc<string>`) 비충돌 이름까지 D 문맥에서 실패한다 — 8.25의 마커+`{ read Set }`도 오버로드 층에서 먼저 막힌다. (2) 생성기가 충돌 이름에 `any` 대신 유니언(`UDim2 | Vector2`)을 내면 불변 `Source<T>` 때문에 `Source<UDim2>`가 들어가지 않고, `OnChange` 콜백은 반공변이라 `(Color3) -> ()`가 `(Color3 | ColorSequence) -> ()` 자리에 들어가지 않아 `spec.onchangetypes`가 회귀한다.

**통과하는 모양**(긍정 열·부정 일곱 전부 기대대로, 생성 `PropTypesRead` 무변경): 충돌 이름 여섯만 클래스별 `Source` 유니언으로 적은 보조 맵을 `& { [string]: never }`로 닫고 `index<…, K> | Source<index<PropTypesRead, K>>` 합집합 팔로 받는 것(스파이크 C4, 진단 9 → 부정 각 1). 그룹 타입 검사 시간 차이는 잡음 범위(orig 3748~3796ms vs C4 3723~3774ms). 그 맵은 생성기가 아는 지식의 사본이라 어디에 둘지(생성 파일 vs `init.luau` 인라인)는 Q87의 결정 — 채택 전까지 `OutFn`은 그대로다.

## 8.28. luau-lsp에 한도 플래그 셋을 빼면 생성 `Declaration`이 "Code is too complex"로 무너져 그 타입을 쓰는 호출부의 특정 진단이 조용히 사라진다 — 배치/단독과 무관 (2026-09-27 T1 실측, luau-lsp 1.69.0)

> **[2026-10-20 — 3.4.0]** 생성 `Declaration`은 지워졌다. 3.4.0 표면의 한도 플래그 상황은 8.40.

`scripts/test.sh`의 quad-roblox 게이트 명령(`--flag:LuauSolverV2=true --flag:LuauTarjanChildLimit=160000 --flag:LuauSubtypingIterationLimit=100000 --flag:LuauTypeInferIterationLimit=1000000 --definitions=scripts/roblox-defs/globalTypes.d.luau`)에서 한도 플래그 셋을 빼면 옛 `quad-roblox/src/Declaration/init.luau` 자체에 `TypeError: Internal error: Code is too complex to typecheck!`가 여러 줄 뜨고, how-to 08 §7 17행 재현(`D.TextLabel({ Text = 42 })`)의 TypeError가 **통째로 사라진다**(18행 `Op.Sum` 비숫자는 남음) — 단독 실행에서도 같다. 에러 타입으로 무너진 뒤 하위 검사가 스킵되는 Luau 일반 동작으로 추정(소스 미확인).

반면 **게이트 명령 그대로**(플래그 포함)는 파일 수·전체 진단 수(219까지)·파일 위치(앞/중간/뒤)·D-heavy 필러 추가 어느 조건에서도 진단 소실이 없었다 — 세 게이트(luau-analyze quad-base·luau-lsp quad-base·luau-lsp quad-roblox) 모두. S2가 보고한 "배치 0/단독 정확" 비대칭은 재현되지 않았고(S2의 정확한 명령·나머지 프로브를 복원할 수 없어 원인 미확정 — 플래그 조합 차이가 가장 유력), 이 항목이 확인한 것은 방향이 반대인 별개 함정이다. 규칙은 `conventions.md` 2026-09-08 항목에 한 줄: **임시 프로브·스윕은 test.sh 플래그를 그대로 복사한다.**

## 8.29. 선언된 테이블 타입의 제네릭 함수 필드는 `U`가 인자도 결과도 제약하지 않는다 — `mod:Apply(factory)`는 무검사 (2026-09-27 round13 E14 실측, luau-lsp 1.69.0·luau-analyze 0.734 공통)

`Apply: <U>(self: any, factory: (any) -> U) -> U`를 **타입 별칭 안에 선언된 함수 필드**로 두면, `:`로 부르든 `.`로 부르든 `U`가 결과를 제약하지 않는다 — `D.Modifier.Frame():Apply(Boldify)`(TextButton으로 주석 단 팩토리)·`local z: number = D.Modifier.TextButton():Apply(Boldify)`·`D.Frame({ D.Modifier.TextButton():Apply(Boldify) })` 전부 진단 0. 대조군: 같은 값을 `local v: R.TextButtonModifier`에 담으면 거부된다. quad 없는 최소 재현은 `audit/round13/e14-types5.luau` — 자유 함수이거나 **추론된** 테이블의 제네릭 함수는 정상적으로 잡히고, 선언된 테이블 타입의 필드만 이렇다. 8.9 처방 1의 "주석 붙인 팩토리는 그대로 타입드"·roblox/03의 "주석을 달아야 클래스 검사가 살아난다"는 이 실측으로 정정했다. 8.15 "부수"가 `state:Apply` 결과 무검사를 Compute 순환 타입 탓으로 적었는데 이쪽이 더 일반적인 원인일 수 있다 — **[P-S6b 정정]** 적어도 `Compute`에는 해당하지 않는다(비재귀 `Box<U>` 대조에서 `U`는 정상 추론 — `Compute`의 무검사는 §1의 반환 래핑이지 `U` 추론 실패가 아님; `Apply` 쪽은 미확인). 상류 보고 후보(Q86과 같은 묶음).

## 8.30. 생성자 테이블의 숫자 키 자리에 인라인으로 넣은 무주석 `state:Observer(function(t) … end)`는 `t`가 `unknown`으로 굳는다 — 8.13의 이웃, `t: StateData<T>` 주석이 처방 (2026-09-27 round13 E15 실측, luau-lsp 1.69.0 신 솔버)

> **[2026-11-08 재측정 — luau-lsp 1.70.1, 전체 감사]** 이 절의 "파라미터가 풀리지 않는다/`unknown`으로 굳는다"는 1.70.1에서 더 나지 않는다 — 함수 인자 테이블 리터럴 안의 인라인 `:Compute`와 숫자 키 자리의 인라인 `:Observer`·`PreRef:Callback` 모두 무주석 매개변수가 추론되어 안의 오용이 잡힌다. 남는 구멍은 **인라인 `:Compute`의 반환 타입이 그 프로퍼티와 대조되지 않는 것**(숫자를 `Text`에 돌려줘도 조용하다) — 그래서 "주석 단 지역 변수로 빼라" 권고는 그대로다. 사용자 문서(시작하기 05·08, how-to 01·02)는 같은 날 고쳤다.

같은 코드를 독립 문장으로 쓰면 `local n: number = t:Get()`(t는 `State<string>`)가 잡히는데(`audit/round13/e15-probe-types-iso2.luau` J7), `D.Frame { …, count:Observer(function(t) … end) }`처럼 **children 자리에 인라인**이면 같은 줄이 진단 없이 통과한다(J1 — 검사가 꺼진 것). 값에 `#`·산술을 쓰면 `Operator '#' could not be applied to operand of type unknown`으로 거부된다(I2~I4). Source든 주석 붙은 `q.State<string>`(Compute·Debounce 결과)든 같다. `t: q.StateData<string>` 주석이면 정상(J5); `Effect`의 클로저 읽기는 정상(J6). 8.13이 "children 배열 자리는 통과"라 적은 것은 인라인 `:Compute`에 한한 관측이었다 — Observer 콜백은 그 자리에서 파라미터 타입을 잃는다. 원인은 좁히지 않았다(그 자리의 팔 유니언(`NewChild`)에 대한 문맥 타이핑 실패로 추정 — 미확인). **[2026-10-06 원인 추정 — `audit/types/consumer-type-surface-2026-10-06/` A5b·F1]** 8.13과 같은 뿌리로 보인다(F1과 같은 재현 모양; Observer 자체의 순수 Luau 재현 파일은 없음) — 다른 호출(`D.Frame(...)`)의 인자인 테이블 리터럴 안에서 호출(`:Observer`·`:Callback`)에 넘긴 람다는 기대 타입으로 매개변수가 정해지지 않는 luau-lsp 1.69.0의 순수 Luau 한계(같은 람다를 독립 문장·`return`·함수 인자로 두면 통과). `PreRef:Callback`의 무주석 매개변수(소비자 킷 A5b)도 같고, `Callback`을 어떤 모양(제네릭·비제네릭·`read`+`self: any`)으로 선언해도 순수 Luau에서 똑같이 재현됐다는 조사 기록이 있어(스크래치 — 재현 파일은 남기지 않음) quad 타입 모양으로는 못 풀 것으로 본다. 8.13 F1 문단처럼 같은 순수 재현이 luau-analyze 0.734에서는 통과 — 더 새 Luau에서 고쳐졌을 가능성(quad 실물 코드로는 미확인). 처방은 그대로 매개변수 주석(아래 8.36). 문서는 이 모양을 `print`로만 써서 드러나지 않았고(core/05·GS 08·how-to 02), `H-677`로 주석을 달았다.

## 8.31. 숫자 키 자리에 `q.Source(q.PreRef(…))`·`q.Source(q.PostRef(…))`·`q.Source(q.OnCreated(…))`를 넣어도 strict 신 솔버가 통과한다 — 런타임은 항상 `Quad0136` (2026-09-27 round13 E16 실측, luau-lsp 1.69.0)

PreRef/PostRef가 `Ref`의 하위 타입이라 숫자 키 자리의 `State<Ref>` 팔을 그대로 탄다(`audit/round13/e16-probe-types.luau` — 같은 파일의 대조 줄 `local _c: number = st`는 에러라 파일이 실제로 검사됨). 런타임 가드(`Quad0136 PreRef: must be a literal array item - it reached array index … through a State/Store value, which the pre-pass cannot see`)가 잡으니 조용히 틀리는 것은 아니지만, 타입이 약속하는 "PreRef/PostRef는 리터럴 자리만"이 State 포장 한 겹에 뚫린다. E7의 구멍 목록에는 없던 아홉째. 타입에서 막으려면 `NewChild`의 State 팔에서 `Ref`를 하위 타입 배제하는 장치가 필요한데 Luau엔 부정 타입이 없다 — 기록만.

## 8.32. 문서가 "정상 지원"이라 한 중첩 `State<State<T>>`를 strict가 타입 있는 모든 자리에서 거부한다 — 런타임 언랩과 타입 표면의 어긋남 (2026-09-27 round13 E23 실측, luau-lsp 1.69.0 신 솔버)

문자 키 프로퍼티(GS 20 §2 `Text = which` 원문 모양)·숫자 키 자식·setter 체인·중첩된 Store 필드·State를 돌려주는 Compute 자리에서 `State<State<T>>`(`State<State<Tag/Slot/Ref>>` 포함)가 거부되고, `q.Slot { q.Source(q.Source(f)) }`는 "too complex"다(`audit/round13-e23-probe-types*.luau` T1·T1b·T4·T11·T12·T15~T17·T19). 통과하는 자리는 `sl:Add(…)`·`:Single(…)`(인자가 넓음)과 `q.Modifier{…}`/`D.Modifier.<Class>{…}` 테이블 형태(`H-673`의 무검사)뿐. 원인으로 보이는 것은 마커 `__quadStateValue: T`가 한 겹이라는 점 — 타입에서 중첩을 받으려면 새 타입 장치가 필요하다(기록만). GS 20·SKILL.md §2.2·how-to 10 함정 6에 "런타임 지원, strict는 한 겹 — `:: any`" 캐비엇을 달았다(`H-718`).

## 8.33. nonstrict에서도 `table.clone(props.Rows:Get())`이 "Argument count mismatch"를 낸다 (2026-09-27 round13 E27 실측)

GS 14 §3(`15-lists.md` 181행) `const nextRows = table.clone(props.Rows:Get())`이 신 솔버 **nonstrict**에서 `Argument count mismatch` 진단을 낸다 — GS 전체 nonstrict 검사에서 유일한 진단. quad 없이 한 줄(`table.clone(f())` 꼴, `audit/round13/e27-gs-chain/probe-14s3/pure4.luau`)로 재현되므로 Luau 추론 한계로 보이나 원인은 좁히지 않았다(추정). 우회는 지역 변수로 받기(`const rows = props.Rows:Get(); table.clone(rows)`) — 문서엔 반영하지 않았다(Q105 배치와 같이 볼 것).

## 8.34. 하네스가 `quad-base/src`와 `quad-types/src`를 섞어 require하면 제네릭 `ctx` 주석이 든 `:List` 예제가 전부 strict에서 죽는다 — 타입 신원이 두 `quad_types` 파일로 갈림 (2026-09-27 round13 E31 실측)

스크래치 하네스가 `quad-base/src`(그 안의 `luau_packages/quad_types`)와 `quad-types/src`를 따로 require하면 `Slot:List`의 `ctx: q.ListCtx<…>` 같은 주석이 *"No valid instantiation … Item"*으로 죽는다 — SKILL §4.2·recipes §2·core/06 예제·`spec.slottypes` 몸통까지 전부(같은 이름의 타입이 서로 다른 파일에서 와 신원이 다름; `relink.sh` 2.5단계가 잡는 "중첩 사본 둘" 문제와 같은 뿌리). 한 설치본(`quad-roblox/luau_packages` 한 벌)으로 돌리면 통과(`audit/round13/e31-skill-walkthrough/probe-req1~3`). 실사용자 환경(pesde 설치)엔 해당 없음. **스크래치 하네스는 한 `luau_packages` 벌에서만 require할 것** — ~~S10·E27 하네스는 s10-config 사본으로 한 벌을 썼으므로~~ **[2026-09-27 E56 정정]** S10·E27의 `s10-config.luau`·`strict-mod/Quad.luau`는 `quad-base/src`와 `quad-types/src`를 직접 require해 **섞은 판**이었다 — 다만 한 벌로 바꿔도 bare 진단 자리가 같고 반환 팩만 다는 경로도 섞은 판에서 클린이라 결과엔 영향이 없었다(`audit/round13/e56-gs-strict-path/probes/mixed/`), 그러므로 그 판정은 유효(E31이 의심한 "S10 오판"은 GS 14 §4가 한 벌 하네스에서도 같은 진단이라 성립하지 않음).



## 8.35. `:UseProvider(p)`에 넘기는 프로바이더의 반환 타입이 `any`/`{ [any]: any }`면 그 뒤 모든 `q.<멤버>` 호출이 strict에서 `*error-type* in union`으로 죽는다 (2026-09-27 round13 E70 실측)

`quad-types/src/init.luau` 653의 `UseProvider: <Self, P>(self: Self, (Self) -> P) -> Self & P`가 프로바이더 반환 `P`를 교집합에 넣으므로, `P`가 `any`나 인덱서 테이블이면 `Self & P`의 모든 멤버 접근이 오류 타입 유니언이 된다. `{}`·구체 필드 테이블(`{ Foo: number }`)·실 `QuadRoblox`는 진단 0(`audit/round13/e70-howto-examples/probes/strict-useprovider.luau`). 이 저장소의 `quad-base/test/mock.luau` 645 `mockProvider(quad: any): { [any]: any }`가 정확히 그 모양이고, how-to 06이 이걸 본보기로 권하므로 06 §3에 한 줄 경고를 넣었다(`H-826`). `mockProvider` 주석 자체를 바꿀지는 `Q153`(테스트 코드 변경 — 사용자 결정). 솔버 수준 원인은 좁히지 않았다.

## 8.36. 라이브러리 저자 레시피 — 제네릭 컴포넌트의 State props는 `StateMarker<T>`로 받고 본문에서 캐스트한다 (2026-10-06 사용자 결정, `audit/types/consumer-type-surface-2026-10-06/`)

> **[2026-11-06 대체 — 8.41]** 아래 1번의 캐스트는 `q.Marker.toState(props.Value)`로(같은 값, `T` 검사), 2번의 "쓰는 자리도 `StateMarker<T>` + 캐스트"는 `SourceMarker<T>`(불변, 파생 State를 타입에서 거부) + `q.Marker.toSource`로 바뀌었다. 끝 문단의 material `Radio.ValueSource<T>`는 그 뒤 지워졌다. 3~5번은 그대로다.

**계기**: 첫 소비자 킷 둘(`feedback/consumer-kits-2026-10-05.md` A1·A2·F1·A5b)이 값의 타입을 제네릭으로 받는 컴포넌트(`RadioButton<T>`·`Combo<T>`)를
만들자 신 솔버가 `T`를 못 추론했다(*"No valid instantiation … at least: X | nil, at most: X"*) — A1. 원인(조사): **교집합 + 그 안에서 `T`가 불변·반공변
자리에 서는 것**의 조합. quad와 무관한 순수 Luau 재현이 있다(`{ read v: T } & { read f: (T) -> () }`, `{ v: T } & {}`를 받는 제네릭이 같은 에러 — 같은
멤버를 한 테이블에 두면 통과; `probes/pure`의 repro_a1_pure, luau-lsp 1.69.0·luau-analyze 0.734 공통 — 업스트림 보고감). quad에서는 `State<T> = StateData<T> & {…}`와
`StateData`의 `Get: (self: StateData<T>) -> T`(읽기·쓰기 필드라 불변, `self`가 `T`를 반공변 자리에)가 그 조합이다 — `State`의 메소드 다섯을 지워도 그대로.
A2(`State<EnumItem>` 자리에 `Source<Enum.EasingStyle>` 거부)는 같은 멤버가 만드는 불변성. 8.11의 마커는 공변이고 교집합이 아니라 이 조건에 안 걸린다.

**사용자 결정(2026-10-06, 같은 회신 블록의 "타입(A1·A2) 회신")** — (a) `State`/`Source` 모양 변경(공변·평탄)은 기각(`state:Apply` 결과 무검사 회귀 등),
**(b) 평평한 쓰기 마커를 새 공개 타입으로 내는 것도 기각**: *"일시적 타입을 제공하는 꼴 같아서 … marker 를 만들게 된 것에서는 타입 검사의 시간을 줄이자라는
목표도 있었기 때문이야. 그리고 marker 는 cast 할 수 있는 형태다라고 정의했지 어디까지 노출할것이냐를 정의하지도 못했어 … 지금은 cast 해서 내부적으로
source 로 바꿔 써야하지 않나 싶어. 그게 정본같음. 정확히 문제는 우리에게서 안 나왔고 luau 의 최적화와 타입 문제에서 나온거고, luau 가 바뀌면 변경되어야할
부분인데 그러면 무조건 breaking changes 가 없으면 과거의 잔재를 못 지우게 될 것 같아"*. **정본은 (c) 문서 레시피** — 새 공개 타입 없음:

1. **읽기만 하는 State props는 `StateMarker<T>`로 받는다.** `T`가 추론되고 넓은 자리(`StateMarker<EnumItem>`에 `q.Source(Enum.EasingStyle.Quad)`)에도
   들어간다. 본문에서 메소드가 필요하면 ~~`local v = (props.Value :: any) :: q.State<T>` 캐스트 한 줄~~ `q.Marker.toState(props.Value)`(위 배너). 마커는 quad의 입력 자리(`Text = props.Value`)에 그대로
   넘어간다(probes/real의 real_marker 전부 통과).
2. ~~**쓰는 자리도 `StateMarker<T>`로 받고 본문에서 `Source<T>`로 캐스트**, 필요하면 입구에서 `q.isSource`로 확인한다. **대가**: 파생 State(`:Compute` 결과)가
   그 자리에 들어와도 타입이 못 잡는다 — 공개 문서에 명시한다.~~ → 지금은 `SourceMarker<T>` + `q.Marker.toSource`(위 배너, 8.41).
3. **F1** — 프롭 자리(다른 호출의 인자인 테이블 안)에 인라인으로 쓴 `:Compute`의 콜백 `self`는 주석한다(`function(self: q.StateData<number>) … end`) — 8.13.
4. **A5b** — 자식 배열 안에 인라인으로 쓴 `PreRef:Callback`·`:Observer` 콜백의 매개변수도 주석한다(`function(inst: Frame?) … end`) — 8.30.
5. **keyFn** — 제네릭 함수 안에서 `Slot:List`에 넘길 key 함수 매개변수는 `(T, number) -> any`로 적는다. 이것은 A1 가족이 아니다 — 매개변수가 적은 **함수 값**
   (`(T) -> string`)은 매개변수가 더 많은 함수 타입 자리(`((T, number) -> any)?`)에 비제네릭으로도 안 들어가는 순수 Luau 규칙이다(람다 리터럴은 맞춰져 통과;
   `probes/pure`의 repro_arity_pure).

공개 문장은 how-to 01의 "제네릭 컴포넌트의 타입 — 라이브러리 저자를 위한 레시피" 소절. material 킷의 손수 만든 뷰 타입(옛 `Radio.ValueSource<T>`)은 2026-11-06에 `SourceMarker<T>`로 바뀌어 없어졌다.

## 8.37. `state:Apply`의 객체 팔은 `{ read __apply: any }`다 — 사용자가 쓴 `__apply` 테이블이 strict에 들어가게 (2026-10-12 round14 P6, round13 Q144 (a))

`Apply`의 객체 팔을 `{ __apply: (self: any, state: any) -> any }`로 적었을 때, 사용자가 시작하기 13장대로 쓴 `{ __apply = function(self, state) … end }`는
`state`가 무주석이든 `State<number>`든 반환에 타입이 붙으면 "None of the overloads"로 거부됐다(통과하는 것은 `self: any, state: any`·반환 `any`뿐 — round13
E56). 무주석 매개변수를 가진 함수 값은 제네릭 함수라 `any` 매개변수 함수 자리에 안 들어가는 것이 뿌리다(8.14의 이웃). 프로브(luau-lsp 1.69.0 신 솔버):
`read __apply: (self: any, state: any) -> any`와 `read __apply: (...any) -> ...any`는 여전히 거부(뒤의 것은 선언 팩토리 `Blocker`·`Debounce`까지 거부),
**`read __apply: any`는 네 모양 전부와 선언 팩토리 셋(`Blocker`·`Debounce`·`Animate`)을 받는다.** 이 팔은 원래도 인자·결과가 `any`라 검사하던 것이 없었으므로
잃는 것은 "`__apply`가 함수가 아닌 표"를 타입이 못 잡게 되는 것뿐이고(런타임 `Quad0191`이 잡는다), 넓히기만 하므로 BREAKING이 아니다. `__apply`는 공개 프로토콜
훅이라(2026-10-06 `__` 규약) 사용자 구현이 타입을 통과하는 것이 그 계약의 일부다 — "Luau 한계를 우회하는 공개 타입을 두지 않는다"와 부딪히지 않는다(새 타입이
아니라 기존 팔의 넓힘). 게이트: `quad-roblox/test/spec.componenttypes.luau`의 `_applyObjects`. 결과 State의 타입이 `any`인 것(8.29의 무검사)은 그대로다.

## 8.38. luau-lsp 1.70.1에서 새로 걸리는 꼴 셋 — 레포 핀을 1.69.0에서 올리며 밟음 (2026-10-20 실측)

3.4.0 단위 0 뒤 핀을 1.70.1로 올리자(사용자 동의, `archive/surveys/2026-10-20-release-3.4.0-plan.md` 4절) 1.69.0이 통과시키던 자리가 셋 걸렸다. 고친 방법이 곧 레시피다.
1. **고의 오용 스펙의 정적 거부가 늘었다** — `q.Tag(123)`, `q.Tag({ "a", nil, "c" })`, `Operator.Band(Source(nil :: any))`(`Source<any>`를 `StateData<number>` 자리에서 거부). 런타임 게이트를 재는 줄이라 `:: any` 캐스트(이미 쓰던 관용구).
2. **재대입되는 옵셔널 함수 업밸류를 `~= nil`로 좁혀 부르면 "Cannot call a value of type `((GuiObject) -> ()) & ~nil` in union"** — 지역 사본으로 옮겨도 같다. 옵셔널 대신 아무 일도 안 하는 기본 함수로 둔다(material `Dialog.luau`).
3. **제네릭 함수 `live<T>` 안의 인라인 람다 `return true`가 바깥의 `T`와 대조된다**("Expected this to be 'T', but got 'boolean'") — 람다를 제네릭 함수 밖 지역 함수로 꺼낸다(material `test/spec.progress.luau`).

## 8.39. 타입 함수 안에서는 전체 `QuadTypes.State<T>`를 쓸 수 없다 — Modifier 변환 함수 `old`·`Peek`의 State·Tween 팔은 읽기 뷰 (2026-10-20 3.4.0 단위 6 실측, luau-lsp 1.70.1)

클래스 먼저 표면(`base/surface-plan.md`)의 타입 함수가 Modifier setter의 변환 함수 `old`(그리고 `Peek` 반환)를 프로퍼티마다 만들 때, 3.3 생성 D처럼 "저장된 그대로"의 전체형 `QuadTypes.State<T | Tween<T>>`를 넣으면 그 자리가 `*error-type*`으로 깨졌다 — 메소드가 든 큰 재귀 타입을 타입 함수 안에서 조립하는 경로의 한계로 보이나 좁히지 않았다. 처방: `quad-roblox-types/src/types.luau`의 읽기 뷰 `StateView<X> = { Get: (any) -> X, __quadState… }`·`TweenView<T> = { Value: T, __quadTween… }`로 팔을 만든다(`ModifierFieldOut<T> = T | TweenView<T> | StateView<T | TweenView<T>> | None`). `old:Get()`은 되고 `:Compute` 등은 타입에 없다 — 필요하면 `q.isState(old)` 뒤 캐스트(문서 `docs/reference/roblox/03-modifier-spread.md`). round3 Q23 (a)의 "전체형"에서 한 걸음 물러난 것이라 사용자 보고 항목이다(`session/2026-10-20-01-spread-add-crud.md` §13).

## 8.40. 3.4.0 표면은 한도 플래그 없이 검사된다 — 단, 조상 클래스 `Modifier<C>`를 주석으로 비교하는 자리는 기본 한도에서 too complex (2026-10-20 단위 7 실측, luau-lsp 1.70.1)

8.28(생성 `Declaration`이 한도 셋 없이 무너짐)의 3.4.0 판. Luau 기본값과 Studio 동기값(`LuauSolverConstraintLimit=1500`) 둘 다에서 킷 둘(src·gallery·test·stories) strict 진단 0건. **[2026-11-05 정정 — 8.41]** 킷 둘의 "진단 0건"은 재현되지 않았다 — 같은 HEAD 계열에서 devui `init.luau` 4건, material `Text.luau`·`init.luau` 30건이 too complex였다(4.0.0에도 있었다). 원인과 처방은 8.41. quad-roblox 스펙은 두 자리만 too complex였고 원인은 한 꼴이다 — **조상(추상) 클래스 Modifier의 타입을 주석에 적고 값을 그 자리로 넘길 때**(`local gui: Modifier<GuiObject> = q.Modifier "GuiObject" ()`, 파라미터 `m: Modifier<GuiButton>`에 값 넘기기). 구체 클래스(`Modifier<Frame>`·`<TextButton>`), 입력 마커 `ModifierInto<C>`, 무주석 추론은 깨끗(프로브). 따로 만들어진 사본끼리 큰 `As<Desc>` 트리를 구조 비교하는 비용이라 2026-10-20 M3("추상 클래스 Modifier를 표기가 다른 주석 자리로 넘기면 too complex")의 남은 한 칸이다. 대응: 설치 문서를 "새 솔버 필수, 한도 셋 권장"으로 고치고 그 한 꼴을 피하라고 적었다(Studio는 플래그를 못 바꾼다). `scripts/test.sh`와 킷 `test/run.sh`의 한도 셋은 유지 — quad-roblox 스펙이 그 꼴을 일부러 쓴다. 근본 처방(조상 클래스 Modifier의 As 트리 줄이기 등)은 새 메커니즘이라 사용자 몫.

## 8.41. 킷의 too complex는 큰 표를 통째로 다루는 자리에서 난다 — 입력 자리는 마커, 통짜 연산은 캐스트로 끊는다 (2026-11-05 실측, luau-lsp 1.70.1)

계기: 8.40의 "킷 strict 진단 0건"이 재현되지 않았다(한도 플래그 없이·Studio 값 모두 devui 4건, material 30건). 사용자 진단: 킷 Props가 입력 자리에 전체형 `State<T>`(`Disabled: (boolean | State<boolean>)?`)를 써서 8.11 규칙을 어겼다. 격리 스파이크로 고치며 쟀다(경위 `research/kit-packaging-plan.md` 4.5절 뒤 2026-11-05 결정 문단).

- **재는 법**: 건수만으로는 효과가 안 보여 "too complex 없이 통과하는 최소 `LuauTypeInferIterationLimit`"을 이분 탐색했다(기본값 20000, 오차 약 ±400). 세 한도 플래그 중 이 값만 건수를 0으로 만든다.
- **입력 자리 마커(약 420곳)**: 필요 한도 devui 28156→19206, material 63026→48523. devui 4건이 0건이 됐다. 소비자 에러도 짧아졌다(`Text = 42`가 약 720자 → 약 125자, `'StateMarker<string> | string'`). `Children`에 다른 T의 `Slot`이 이제 거부된다(8.26 구멍 하나).
- **남은 두 자리는 마커와 무관한 통짜 연산**: material `Text.luau`의 `q:GetOrCreate(build, build)`(빌드 결과에 `Modifier` 체인 셋이 든 표를 제네릭에 맞추는 비용, 26건)와 `init.luau`의 `Util.tagSurface(Material)`(킷 표 전체를 `...: any`에 넘김, 4건). 각각 `(q :: any):GetOrCreate(...)`, `Util.tagSurface(Material :: any)`로 끊었다 — 반환 주석이 타입을 정하므로 잃는 검사가 없다. devui도 `Util.tagSurface(Devui :: any)`(여유 4%여서). 캐스트 뒤 필요 한도는 devui 13231, material 16027.
- **소비자 비용은 쓰는 경로만큼이다**: 위젯 19개를 루트로 받아 쓰는 갤러리·스토리 파일은 한도를 1500까지 낮춰도 그 파일 자체에 too complex가 없었다(낮은 한도에서는 킷 모듈이 먼저 무너져 타입이 뭉개지므로 확정은 기본값까지). 필드 접근은 표 크기와 무관하고, 호출은 그 위젯 Props와의 비교만 소비자 예산에 잡힌다. 그래서 하위 경로 require(pesde는 지원하지 않는다)가 없어도 한도 문제는 아니다. 남는 위험은 소비자가 킷 표를 통째로 `...: any`·제네릭에 넘기는 경우뿐이다.
- **`Style`/`Theme`를 마커로 받는 것은 효과가 없었다**(필요 한도 그대로, `Style = 1`의 에러는 원래 `'Style?'`로 짧다) — 넣지 않았다(메인 권고, 사용자가 캐스트·마커·`fromMarker`로 진행하라고 한 2026-11-05 답에 이의 없음).
- **[2026-11-08 감사 실측 캐비엇]** `q.Marker.toSource`에 전체형 `Source<T>` 변수를 넘기면 T 추론이 실패한다(마커 타입 prop·`<<T>>` 명시는 통과, `toState`·`toRef*`는 전체형에서도 통과) — 원인은 읽기·쓰기 팬텀 `__quadSourceValue`의 불변 대조로 추정, 좁히지 않음. 레퍼런스 core/03에 캐비엇. 타입 모양을 바꾸는 처방은 사용자 결정.
- **쓰는 자리는 `SourceMarker<T>`(2026-11-06 사용자 결정, 불변)** — 처음엔 `Source<T>` 전체형으로 남겼다가(마커로 바꿔도 material 필요 한도 48633→42423, too complex 그대로) 경위를 다시 보니 10월 6일의 정본이 "SourceMarker를 받고 Source로 캐스트"였다(그날 기각된 것은 마커에 `{ read Set }`을 붙이는 모양 — `feedback/consumer-kits-2026-10-05.md`). 그 캐스트가 `q.Marker.toSource`다. 모양 실측(quad-roblox·킷 환경, 실제 Enum):
  - **평평한 판**(`StateMarker` 필드 + `read __quadSource: true`)은 공변이라 `SourceMarker<EnumItem>`이 `Source<Enum.EasingStyle>`을 받고(쓸 수 없는 값을 `Set`할 수 있다), 킷 `RadioButton`·`SelectableOption`이 `<<T>>` 없이 `Value = q.Source("x"), Option = 1`을 통과시켰다(T가 `string | number`로 넓어짐).
  - **교집합 판**(`StateMarker<T> & { read __quadSource: true }`)은 `Source<any>`를 받지만 정상 제네릭 사용을 "No valid instantiation"으로 거부했다 — 기각.
  - **불변 판**(+ 읽기·쓰기 팬텀 `__quadSourceValue: T`, `Source<T>`에도 같은 팬텀) — 넓히기·제네릭 불일치를 거부하고, 킷 게이트 셋이 그대로 exit 0이었다(새 `<<T>>` 0곳). 대가: 일부 꼴에서 추론이 안 돼 `<<T>>`나 `q.Source<<T>>(...)`가 필요하다(사용자: 경계는 받는 쪽이 정하고 호출자가 `Source<<>>()`로 준다). `Source<any>`는 구체 `T` 자리에서 거부된다(8.25 계열로 추정). 신 솔버의 제네릭 추론은 같은 의미의 호출도 변수에 담았는지·props 안에 바로 썼는지에 따라 판정이 갈렸다 — 주장 하나를 한 꼴로만 재지 말 것.
- **본문의 마커 → State**: `q.Marker.toState(m)`(4.1.0, `T` 검사 + 브랜드 검사 `Quad0290`). `(m :: any) :: State<T>`는 T를 검사하지 않는다.

## 8.42. Ref 입력 자리 — 방향별 마커 셋과 뷰 둘, 팬텀은 함수 모양으로 (2026-11-06 사용자 결정, luau-lsp 1.70.1)

**설계(사용자)**: Ref는 읽고 쓰는 상자라 전체형 `Ref<T>`는 불변이 정확하다. quad처럼 넣어 주기만 하는 자리(반공변)와
사용자 정의 팩토리처럼 읽기만 하는 자리(공변)가 둘 다 정당하므로 둘 다 필요하고, 읽고 쓰는 자리는 둘을 합친 불변 마커를
쓴다(예: Context로 실어 나른 Ref). State/Source가 마커 하나로 되는 것과 다른 것은 Ref의 성질 때문이다. 정의는
`quad-types`의 `RefOutMarker`/`RefInMarker`/`RefMarker`/`RefOut`/`RefIn`, 변환은 `q.Marker.toRef`/`toRefOut`/`toRefIn`
(`Quad0292` 공유). 뷰 변환을 `q.Ref.asOut`처럼 Ref 생성자에 두는 안은 8.6 2026-11-06 문단 (3)으로 불가.
측정 원문: `audit/types/input-marker-asymmetry-2026-11-06/`(프리미티브 전수 조사, Ref 뷰 실측), `audit/types/ref-marker-h10-3-2026-11-06/`.

**실측으로 정해진 모양**:
1. **팬텀은 둘 다 함수 모양** — `__quadRefOut: () -> T`(공변), `__quadRefIn: (T) -> ()`(반공변). Out 팬텀을 `read
   __quadRefOut: T`로 두면 T가 nil을 포함할 때(Ref 슬롯은 거의 늘 `T?`) 신 솔버가 **없는 읽기 전용 필드를 nil로 읽어**
   `State`나 `{}`까지 통과시킨다 — 그래서 StateMarker도 값 팬텀과 따로 `__quadState: true`를 둔다. 필드 이름이 갈라져야
   교집합 `RefMarker = RefOutMarker & RefInMarker`의 추론도 선다(같은 필드 하나를 둘이 쓰면 그 필드가 오버로드가 되어
   `toRefIn`/`toRef`의 T가 `never`로 떨어졌다). 마커에 `read Value: T` 같은 실제 멤버를 두지 않는다 — 10-06에 기각한
   `{ read Set }`과 같은 종류(사용자).
2. **뷰의 메소드는 비제네릭 + `read` + 자기 참조 없음**(반환·콜백 `ref`는 `any`). `<Self>` 제네릭 메소드는 매개변수를
   "exactly"로 비교해 뷰를 다시 불변으로 만들고, `read` 없는 메소드 필드는 읽기·쓰기라 불변 비교되며, 반환을 `RefOut<T>`로
   적으면 같은 T도 거부되고 8.26 구멍이 다시 열린다. RefIn의 반공변은 `Set`만으로는 서지 않는다(8.9 재현) — 팬텀이 세운다.
3. **전체형 `Ref`의 `Unwrap`은 `self: any`** — 유일한 비제네릭 자기 참조 메소드(`self: Ref<T>`)였고, 그것 때문에
   "옵셔널 매개변수(`RefOut<T>?`)에 그 자리에서 만든 Ref를 넘기면 같은 T도 거부"가 났다(순수 Luau로 재현 — 타입 함수
   `StripNil` 무관, 기대 타입이 유니언일 때 인라인 호출 결과를 맞추는 솔버 결함으로 보임). 부작용: `Ref<nil>`이
   `RefOut<Frame?>`에서 거부로 굳는다 — `Ref<nil>`은 없는 것으로 둔다(사용자 동의).
4. **판정**: 세 마커와 두 뷰 모두 옵셔널 자리에서도 형제 클래스를 거부한다(8.26 구멍은 전체형 `Ref`에서만 열림). 전체
   Ref는 세 마커와 두 뷰에 캐스트 없이 들어간다 — 그래서 `q.Marker.toRefOut(ref)`가 전체 Ref에도 자연스럽다(사용자).
   비용: 필드 하나당 반복 수가 전체형 약 150, 마커·뷰 약 33(R=8에서 998 대 45). Context에 담을 때 마커와 전체형은
   판정·비용이 같고 틀린 값의 진단만 1~2줄 대 약 20줄.

**같은 날 함께 바꾼 입력 자리**(같은 조사 — 판정은 같고 진단·예산만 좋아짐): `q.Out`의 `src`(`SourceMarker` —
8.25의 막힘은 "마커 + Set" 모양이었다), Operator `NumArg`(`StateMarker`; `Alternative`의 기본값은 마커로 바꾸면
`T`를 Source 자체로 잡아 정상 호출이 깨져 제외, `type-surface: allow`), `Attr.Merged`/`Overridden`(`AttrMarker`),
커스텀 Modifier `ModifierField<T>`의 Tween 팔(`TweenView<T>`). `scripts/type-surface-check.py`의 토큰은 `State`/`Source`에
`StateData`/`Ref`/`PreRef`/`PostRef`/`Slot`/`Modifier`/`Tween`을 더했다(`StateData<`가 `NumArg`를 놓쳤다). 킷 `src`까지
넓히는 것은 보류 — 시험 실행에서 15건이 나왔는데 대부분 콜백 타입 별칭의 매개변수(사용자에게 건네는 값, 출력)를 입력으로
읽는 휴리스틱 오탐이고, 콜백 반환의 전체형 State 몇 건만 진짜다. 휴리스틱을 고친 뒤에 넓힌다.

## 8.43. 다른 패키지 사본의 `Quad` 타입은 대입되지 않는다 — 라이브러리 진입점은 `QuadMarker` (2026-11-10 실측·사용자 결정, luau-lsp 1.70.1)

**실측**(신 솔버 strict, quad-roblox 그룹 한도 플래그): 게임 `q`(`Quad:UseProvider(QuadRoblox)`)를 `QuadTypes.Quad & RobloxExtension` 매개변수에 넘기면, 그 타입을 **같은** `quad_types`·`quad_roblox_types` 사본에서 만든 경우 진단 0이고, **다른** 사본(킷의 `luau_packages`)에서 만든 경우 *"Expected property `Fallback` of the 1st parameter of property `AssertProvider` to be exactly `<Ok, Err, A...>…` but got `<Ok, Err, A...>…`"*처럼 글자가 같은 타입끼리 실패한다. `AssertProvider`의 `self: Quad`가 `Quad`를 자기 자신에 대해 불변으로 만들어 정확한 같음을 요구하고, 서로 다른 선언에서 온 제네릭 함수는 같다고 판정되지 않는다. 사용자 진단: *"제네릭과 컴포넌트(& |) 문제일듯 … 공변/불변성으로 하한 상한 찾다가 터지는거거든"*(최소 꼴 `const t: <S>(S&S)->S = (nil :: any) :: (<S>(S&S)->S)`). `read` 필드 하나짜리 마커 매개변수엔 다른 사본 q가 진단 없이 들어간다(대조군 숫자·브랜드 없는 테이블은 에러).


> **⚠️ [2026-11-19 — 원인 서술 미확정]** "서로 다른 선언에서 온 제네릭 함수는 같다고 판정되지 않는다"는 최소 꼴(`local g2: <U>(U) -> U = g1`)에서 재현되지 않는다(1.70.1·Studio 통과). 2026-11-10 실측(`research/quad-types-shape-plan.md` 4절)에서는 메소드 필드를 `read`로 하거나 일부 self를 `any`로 해도 사본 간 대입이 실패했으니, 조건은 큰 자기 재귀 타입 쪽에 있다 — 좁히기 전까지 원인은 미확정, 결정(`QuadMarker`)은 그대로다.
**결정**: 라이브러리 진입점은 `QuadTypes.QuadMarker = { read __quadModule: true }`로 받고(모듈 런타임 필드도 있음), 브랜드를 런타임으로 확인한 뒤 전체 타입으로 한 번 캐스트한다 — 경위는 `research/kit-packaging-plan.md` 4.5절 끝 문단, 문서는 `docs/how-to/11-library-on-quad.md`. 고정물은 `quad-roblox-types/test/surface/cases.luau`의 QuadMarker OK·NEG.
