# Naming Review 보고서: quad의 마커 복원 헬퍼 ("marker back to State")

- **작성 환경**: git worktree `/code/Projects/quad-agy/naming-marker-helper` (branch: `agy/naming-marker-helper`)
- **작성 기준일**: 2026-11-06
- **상태**: 완료 (미완 항목 없음)
- **성격**: 본 보고서의 모든 권고 및 명명안은 라이브러리 소유자의 결정을 돕기 위한 **제안**입니다.

---

## 1. 배경 및 문제 정의

quad의 컴포넌트 props는 반응형 값을 받을 때 공변성(covariance) 확보와 Luau 타입 체커 복잡도 한도("Code is too complex to typecheck") 회피를 위해 메소드가 없는 마커 타입인 `StateMarker<T>`를 사용합니다 (실측: `quad-types/src/init.luau:42-55`).
런타임에 이 prop에 들어오는 값은 호출자가 넘긴 실제 `State<T>`/`Source<T>` 인스턴스 그 자체이며 별도의 래퍼는 없습니다 (실측: `quad-base/src/State.luau:123-125`).

컴포넌트 본문에서 `:Compute()`, `:Get()` 등의 메소드를 사용하려면 마커 타입으로 좁혀진 prop을 다시 전체 타입인 `State<T>`로 복원해야 합니다. 현재 키트(devui 등)에서는 `(v :: any) :: State<T>`라는 안전하지 않은 캐스트를 사용하고 있어 제네릭 매개변수 `T`의 정적 타입 검증이 소실되는 문제가 있습니다 (실측: `docs/how-to/01-component-conventions.md:412`, `kits/roblox-devui/src/Combo.luau:378`).

이에 따라 다음 성격을 갖는 헬퍼가 필요합니다:
- Luau 시그니처: `<T>(m: StateMarker<T>) -> State<T>`
- 런타임: 동일 참조 반환 (identity; 새 노드나 구독 생성 없음)
- 런타임: `isState(m)` 브랜드 검증 (State가 아니면 예외 발생)
- 리터럴(원시 값) 래핑은 지원하지 않음 (`boolean | StateMarker<boolean>` 등은 사용자 수준에서 분기 처리)

---

## 2. 후보별 상세 평가 (Candidate Review)

### 1) `q.toState(m)`
- **문서를 읽지 않은 사용자의 예상 (한 줄)**: "임의의 원시 값(숫자, 불린 등)이나 마커를 받아 `State`로 감싸거나 변환(coercion)해 줄 것이다." (추정)
- **판정**: **bad** (제안)
  - **이유**: `toX`라는 명칭은 리터럴 값 래핑을 강하게 연상시키지만, 본 헬퍼는 리터럴 전달 시 런타임 브랜드 에러를 던지므로 사용자의 직관과 실제 동작이 정면 충돌합니다 (제안).
- **혼란 위험도**: **high**
  - **근거 및 이유**:
    1. **실제 키트 구현 사례 (실측)**: `kits/roblox-devui/src/Combo.luau:376-381`에서 키트 저자가 작성한 자체 헬퍼 `toState`는 `options: { T } | State<{ T }>`를 받아 일반 테이블이면 `q.Source(options)`로 감싸고 State면 그대로 반환하도록 구현되어 있습니다. 즉, quad 생태계 개발자의 직관에서 `toState`는 "리터럴 래핑을 포함하는 정규화 함수"로 이미 사용되고 있습니다.
    2. **Lua/웹 관례 충돌 (추정)**: Lua 표준 `tostring`, `tonumber` 및 Vue의 `toRef`, `toValue` 등은 다른 타입을 해당 타입으로 변환/승격시키는 역할을 합니다. 컴포넌트 개발자가 `q.toState(props.Disabled)`를 작성했다가 원시 불린이 들어왔을 때 런타임 크래시를 겪을 확률이 매우 높습니다.

### 2) `q.Marker.toState(m)`
- **문서를 읽지 않은 사용자의 예상 (한 줄)**: "`q.Marker`라는 전용 하위 시스템에 속한 마커 객체를 `State`로 변환해 주는 함수일 것이다." (추정)
- **판정**: **acceptable** (제안)
  - **이유**: 최상위 `q` 네임스페이스 오염을 방지하고 `q.Marker.toSlot` 등 후속 확장에 열려 있으나, 순수 타입 시스템 우회 장치인 "Marker"를 런타임 1급 네임스페이스로 승격시키는 부담이 있습니다 (제안).
- **혼란 위험도**: **medium**
  - **근거 및 이유**:
    1. **네임스페이스 관례 불일치 (실측)**: quad의 PascalCase 네임스페이스 중 호출 불가능한 테이블은 `q.Raw`, `q.Backend`, `q.Protocols`, `q.BrandPredicates`처럼 저수준 내부 배관용입니다 (`quad-base/src/init.luau:98-103`). 일반 컴포넌트 저자가 일상적으로 사용할 API로 비호출 네임스페이스를 노출하는 것은 기존 설계 결에 맞지 않습니다 (추정).
    2. `q.Source`, `q.Slot`, `q.Ref`, `q.Tag`, `q.Attr`, `q.Context` 등 대다수 PascalCase 심볼이 생성자/팩토리이므로, 사용자가 `q.Marker(...)`라는 가상의 생성자를 탐색하는 혼란을 겪을 수 있습니다 (추정).

### 3) `q.fromMarker(m)` (반려된 초안 — 기준선)
- **문서를 읽지 않은 사용자의 예상 (한 줄)**: "마커라는 래퍼 컨테이너 객체에서 내부의 State를 꺼내줄 것이다." (추정)
- **판정**: **bad** (제안)
  - **이유**: 라이브러리 소유자가 이미 명시적으로 기각("publishing something like fromMarker seems very bad")했으며, 런타임에 래퍼가 존재하지 않는 identity 연산임에도 래퍼 객체가 있는 듯한 거짓 멘탈 모델을 조장합니다 (제안).
- **혼란 위험도**: **medium ~ high**
  - **근거 및 이유**: quad 표면 전체에 `from*` 형태의 API 접두사는 전무하며 (실측: `quad-base/src/init.luau:116-154`), 마커라는 컴파일 전용 트릭을 최상위 런타임 API 이름에 박제하는 결함이 있습니다 (추정).

### 4) 추가 제안 후보: `q.asState(m)` (자매: `q.asSlot(m)`)
- **문서를 읽지 않은 사용자의 예상 (한 줄)**: "이미 존재하는 반응형/마커 참조를 `State`로 간주하여 타입 복원 및 브랜드 검증을 수행할 것이다." (추정) — `as`의 의미상 일반 원시 값을 State로 감싸줄 것이라 기대하지 않음.
- **판정**: **good** (강력 추천 제안)
  - **이유**: Luau의 타입 단언(`::`, 타 언어의 `as`)과 정확히 일치하며, 기존 술어인 `q.isState(x)`와 '판별(`is`) / 단언(`as`)'의 완벽한 쌍을 이룹니다. 새로운 노드 생성이나 리터럴 래핑이 아닌 '동일 객체의 타입 복원'이라는 본질을 가장 명료하게 전달합니다 (제안).
- **혼란 위험도**: **low**
  - **근거 및 이유**:
    1. **기존 quad 어휘와의 완벽한 조화 (실측)**: quad의 camelCase 유틸리티군(`q.isState`, `q.isSource`, `q.isSlot`, `q.isModifier`, `q.dispose`)과 형태적으로 일치합니다 (`quad-base/src/init.luau:116-133`).
    2. **오용 방지 (추정)**: `q.asState(true)`를 호출하여 예외가 발생하더라도, 개발자는 "불린 값을 State로 볼(as) 수는 없다"는 점을 즉시 이해합니다(`to`와 달리 변환을 요구한 것이 아니기 때문).
    3. 후속 `SlotMarker<T>` 지원 시에도 `q.asSlot(m)`으로 완벽히 대칭 확장됩니다.

### 5) 추가 대안 후보: `q.assertState(m)`
- **문서를 읽지 않은 사용자의 예상 (한 줄)**: "인자가 State인지 검증하고 통과하면 그대로 반환할 것이다." (추정)
- **판정**: **acceptable** (제안)
  - **이유**: 런타임 브랜드 체크 역할을 가장 직설적으로 표현하여 혼란 위험이 0에 가깝지만, 컴포넌트 본문에서 일상적으로 쓰기에는 어감이 다소 무겁습니다 (제안).
- **혼란 위험도**: **low**

---

## 3. 추천 이름 및 배치 (Recommendation)

### 최우선 추천 (제안)
- **이름 및 배치**: `q.asState(m)` (최상위 배치, camelCase 유틸리티)
- **시그니처**: `<T>(m: StateMarker<T>) -> State<T>`
- **배치 위치**: `q.isState` 바로 곁
- **선정 이유**:
  - `q.isState(x)` (동적 불린 확인) ↔ `q.asState(m)` (정적 제네릭 복원 + 런타임 브랜드 단언)의 대칭 구조.
  - 리터럴 래핑이나 새 노드 생성의 오해를 원천 차단.
  - 후속 `q.asSlot(m)`과의 일관성 확보.

### 차선 대안 1 (제안)
- **이름 및 배치**: `q.assertState(m)` (최상위 배치)
- **성격**: 리터럴 래핑에 대한 기대치를 조금의 여지도 남김없이 완전히 배제하고 싶을 때의 가장 안전한 대안.

### 차선 대안 2 (제안)
- **이름 및 배치**: `q.Marker.toState(m)` (네임스페이스 분리형 대안)
- **성격**: 최상위 `q`의 오염을 극도로 꺼려 네임스페이스 격리가 필수적이라고 판단될 때의 유일한 수용 가능안.

---

## 4. "Marker"라는 단어가 값 수준(value-level) 이름에 나타나야 하는가?

1. `StateMarker<T>`는 Luau 공변성과 솔버 부하 한계를 우회하기 위해 도입된 순수 컴파일 타임 장치이며, 런타임에는 래퍼 없이 원본 State가 그대로 전달됩니다 (실측: `quad-types/src/init.luau:42-55`, `quad-base/src/State.luau:123-125`).
2. 런타임에 실재하지 않는 개념인 "Marker"를 값 수준 API 이름(`fromMarker`, `q.Marker`)에 노출하면 사용자에게 "별도의 마커 객체가 런타임에 존재한다"는 거짓 멘탈 모델을 주입하게 됩니다 (추정).
3. 따라서 값 수준 API 이름에는 "Marker"를 일체 쓰지 않고, 대상 개념인 `State`를 중심으로 `asState`처럼 명명하는 것이 올바릅니다 (제안).
