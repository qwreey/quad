status: active

# quad-types 타입 모양 후속 — 보류 계획서

**상태: [2026-11-23] 3절 (1)·(3) 반영됨(desk Q17 a, 5절) — 4절은 열림.** 처음 상태: 착수 보류 — [2026-11-19 사용자 지시] 하네스 정리·마이그레이션 작업이 끝난 뒤 수행. 사용자: *"정리한 제안은 일단 정리&마이그레이션 작업 이후 수행할 수 있게 해당 부분을 작업은 당장 하진 말고 정리해둬줘"*. 3절 제안은 메인 의견이고, 사용자 결정은 5절에 있다.

## 1. 경위

2026-11-10 사용자가 quad-types를 읽고 메모를 남겼다(레포에 없는 스크래치 메모 — 내용은 이 절에 요약). 같은 날 "의미 변화 없는 정리"를 먼저 커밋했고(`0c2eef35` — region·`---` 문서 주석·`-- Ref:` 꼬리), 타입 모양 변경은 실측 뒤 따로 하기로 했다. 사용자 메모의 물음:

- `RefMarker`를 교집합 대신 평평한 레코드로.
- Blocker·TimedGate·Effect·Observer·Context 등의 self를 `<Self>` 제네릭이나 마커로 — "재귀가 없는 게 타입이 더 싼가", 점 호출 오용을 막을 수 있나, 플러그인 확장형이 체인을 타나.
- `StateData<T>`는 사실상 마커인가, 얼마나 쓰이나.
- `Apply`의 factory `(State<T>) -> U`가 왜 받아들여지나.
- 대화 중 추가(사용자): *"우리 메서드들은 read로 두지 않은데 이유가 있을까? 사실 지금은 Ref.Callback = ... 식으로 덮어쓰는게 되어버리지 않나"*.

## 2. 실측

opus 실측 에이전트, 격리 worktree(커밋 `ba447b08`). 결과·프로브·측정 도구는 `.claude/audit/types/type-shape-cost-2026-11-10/`에 있다(2026-11-19 main 반입 — 워크트리 정리로 근거가 사라지지 않게; 961줄짜리 변형 사본은 빼고 생성기 `gen_*.py`만 둠, 기준 파일은 `git show 436ae61e:quad-types/src/init.luau`).

방법: 변형마다 init.luau를 갈아 끼우고, test.sh와 같은 플래그로 실제 소비자 다섯 그룹(구 분석기, 신 솔버 엔진 무관, roblox, devui·material strict)과 스트레스 프로브를 돌렸다. 기준과 변형을 번갈아 5라운드 돌려 중앙값을 냈다. 잡음 수준은 ±3%. 스트레스 N은 메모리 상한 때문에 1500에서 300(항목 1)으로, 800(항목 5)으로 줄였다. 변형마다 test.sh 전체는 돌리지 않았다.

메인이 원자료(`results/ab35*.txt`, 대입 대조 파일)와 숫자를 맞춰 봤다(2026-11-10).

## 3. 제안 (메인 의견)

**(1) 메소드 필드를 `read`로 — 하자.** 지금은 `ref.Callback = f`, `src.Set = f`, `b.On = f`, `q.Source = f`가 무진단이다. 메소드 필드 75개를 `read`로 하면 대입이 "read-only"로 거부되고, 검사도 빨라진다. 두 번의 교차 A/B에서 devui가 −6~7%(범위가 겹치지 않음), material −3.5%, 엔진 무관 −6~7%였다. Ref 체인·PreRef 브랜드·교집합 State/Source·`setmetatable` Tag는 그대로 선다. 손볼 자리는 `quad-base/src/init.luau`의 `module.RunInit = function…`류 대입 다섯 곳뿐이고, 킷·quad-roblox는 0곳이다. `Quad`의 함수 필드 38개도 같이 하면 일관된다(비용은 더 줄지 않음). 생성 `<Class>Modifier` setter의 `read`화(Surface의 `setproperty` → `setreadproperty`)는 잡음 범위였고 무해하다. 이것까지 할지는 사용자 결정이다. CHANGELOG Changed 한 줄.

**(2) 자기 재귀 self는 유지.** 재귀를 걷어도 싸지지 않았다. 실제 소비자에서는 셋 다 잡음이었고, `:` 체인 스트레스에서 `<Self>`는 +15%, 마커 self는 +4%였다.
- `<Self>`: 플러그인 확장형 체인(`bx:On():Extra()`)이 통과하는 대신 점 호출에 틀린 receiver(`b.On(5)`, `e.Rerun(observer)`)를 전부 놓친다.
- 마커 self: 진단 문구는 짧아지지만 material `Button/Group.luau`의 좁혀진 Source `:Set` 세 곳을 깨뜨린다.
- 플러그인 확장 체인은 아직 필요해진 적이 없다.

**(3) `StateData<T>`는 남기고, `ObserverFn`의 `targetState`만 전체 `State<T>`로.**
- `Compute` 콜백 자리는 `StateData`여야 한다. 전체 State로 하면 무주석 콜백이 거부되고(§1② 재현, luau-lsp 1.70.1), 마커로 하면 `self:Get()`이 없다.
- `ObserverFn`은 `<U>` 제네릭이 아니라서 전체 State로 바꿔도 추론이 서고, 사용자가 `State<number>` 주석을 달 수 있게 된다. 지금은 반공변으로 거부된다.
- 메소드 self·`NumOp`·`Get` self를 마커로 바꾸는 것은 깨지지 않지만 소비자 이득이 잡음이라 하지 않는다.
- 미완: `Operator.Alternative` 기본값 팔을 전체 State로 바꾸는 경우.

**(4) `Apply` factory는 그대로.** 같은 인자의 재귀와 감싸지 않은 `U` 반환이라 §1 누수 조건 밖이다. 매개변수나 반환을 `State<U>`로 바꾼 판은 틀린 factory·결과를 조용히 통과시켰다.

**(5) `RefMarker` 평탄화는 선택.** 정확성은 대조군 13개에서 같고, 비용 차이는 1% 안쪽이다. 진단에 별칭 이름이 그대로 찍혀 짧아지는 것만 다르다. (1)과 묶어도 된다.

## 4. 재확인이 필요한 것 — 착수 전에

- **8.43 원인 서술.** 실측에서 `Quad`의 사본 간 대입은 `read`로도, `RunInit`·`AssertProvider`의 self를 `any`로 해도 "`Fallback`이 같은 글자인데 다르다"로 실패했다. 메인은 2026-11-10에 "다른 선언의 제네릭 함수 필드는 서브타입이 안 된다"로 8.43을 고치자고 제안했다. 그러나 2026-11-19 하네스 인계(A9)와 메인 최소 프로브(`local g2: <U>(U) -> U = g1`, 1.70.1)에서는 최소 꼴이 **통과**한다. 실패 조건은 아직 정해지지 않았다 — 큰 타입, `<Self>` 제네릭 메소드가 남은 탓일 수 있다. 8.43은 조건을 좁힌 뒤에 고친다. `research/kit-packaging-plan.md` 4.5절의 같은 서술도 같이 고친다.
- **곁가지 발견(지금 코드에도 있음).**
  - `Slot<Instance>`의 사본 간 대입 실패(`:Single`의 `<Item, UD>`).
  - 8.9 유니언 누수(`local e: Observer | TagMarker = effect` 무진단)가 1.70.1에서도 재현.
  - `setter<T>(s: Source<T>, v: T)`의 T 추론 실패(명시 `<<number>>`면 통과).
  - 무주석 `tag:Apply(function(t) … end)` 거부.
  - typing-limits에 기록만 할지는 착수 때 정한다.

## 5. 결정 기록

**[2026-11-23] desk Q17 = a** — 사용자: *"메인 의견대로(1 메소드만·3·나머지 유지)"*. 3절의 (1)은 메소드 필드만, (3)은 그대로, (2)·(4)·(5)는 하지 않는다. `Quad`의 비메소드 함수 필드 38개와 생성 `<Class>Modifier` setter의 `read`화는 하지 않았다(따로 고를 수 있게 남김).

한 일:
- `quad-types/src/init.luau`의 메소드 필드 75개를 `read`로 바꿨다. 2026-11-10 실측의 v5a 변형과 같은 집합이다(`self`를 받는 필드 전부, `Slot:List`·`:Single`, `StateData.Get`, `Quad`의 `RunInit`·`AddPlugin`·`UseProvider`·`GetOrCreate`·`AssertProvider` 포함, `Operator.Not` 제외). `Handler`·`Dispatch`·`Bookkeeping`·`Backend`의 함수 필드는 메소드가 아니라 그대로 뒀다.
- `ObserverFn<T>`의 `targetState`를 `State<T>`로 바꿨다. `Compute` 콜백 자리는 `StateData<T>` 그대로다.
- 깨진 자리는 예상대로 `quad-base/src/init.luau`의 다섯 곳(`function module.RunInit` 등)뿐이었다. 실측 때의 `module :: any` 캐스트 대신, 다섯 필드 타입을 `typeof(module.X)`로 받은 쓰기 가능한 뷰(`moduleMethods`)를 거쳐 정의한다. 이렇게 하면 정의가 계속 `Quad` 타입과 대조되고 매개변수 문맥 타입도 남는다. 킷·quad-roblox는 0곳이었다.
- 음성 검사는 `quad-roblox-types/test/surface/cases.luau`(surface-gate 고정물) 끝에 넣었다. `ref.Callback = f`, `src.Set = f`, `src.Observer = f`, `blocker.On = f`, `q.RunInit = f`가 NEG이고, `Observer`에 `State<number>` 주석을 단 콜백과 주석 없는 콜백이 OK, 틀린 값 타입이 NEG다. 대조군으로 바꾸기 전 타입을 넣으면 NEG 다섯이 빠지고 `State<number>` 주석 줄이 거부되는 것을 확인했다.
- `docs/reference`의 레코드 타입 목록에 같은 `read`와 `ObserverFn` 변경을 반영했다(사이트 사본은 `sync-docs.py`로). CHANGELOG `[Unreleased]` Changed에 두 줄.

재측정(devui·material strict, kits `run.sh`와 같은 명령, 각 3회 중앙값, 전후를 두 라운드 번갈아): devui 4.38s·4.48s → 4.16s·4.18s(약 −5~7%, 범위 겹치지 않음), material 7.78s·7.94s → 7.59s·7.59s(약 −2.5~4.5%). 2026-11-10 실측과 같은 방향과 크기다.

4절은 그대로 열려 있다(8.43 원인 좁히기와 곁가지 발견은 이 작업에 넣지 않았다).
