# .claude/luau-test — M0 착수 전 실 Luau 기술검증 스파이크 모음

> **⚡ 지금 뭘 봐야 하는지부터 보려면 [`STATUS.md`](STATUS.md)** — 이
> README는 각 파일이 **무엇을 왜 검증하는지**(의도·배경)만 담고, 상태는
> **폴더 구조 + STATUS.md**가 소스.

**[2026-08-13 아홉 번째 세션] 폴더가 곧 상태** — 파일이 평평하게 21개
쌓여 있어 사람이 "지금 내가 볼 게 뭔지" 못 고르겠다는 사용자 지적으로
재편:

| 폴더 | 뜻 | 누가 처리 |
|---|---|---|
| `review-required/` | **설계가 걸림 — 사람 결정 필요**(**[2026-08-13 13차 세션] 현재 비어 있음** — 마지막 한 건이던 `08`이 해소돼 `done/`으로 감) | ⭐ 사용자 |
| `rewrite-required/` | 스파이크가 낡음 — 코드가 깨졌거나(`13`/`15`), **설계가 바뀌어 옛 모델을 검증 중**(`04`/`19`, 2026-08-13 14차 세션 하강 diff / `10`, **[2026-08-14 5차 세션]** `canExecute` 1-인자 재정정 / `05`, **[2026-08-14 8차 세션]** "emit은 항상 전파" 정정 → 재작성 통과했다가 **[2026-08-21]** 소스 에포크 채택으로 다시 합류) — `16`은 [2026-08-15] 통과로 `done/`에 갔다가 **[2026-08-25] Store 재설계로 `rewrite-required/`에 재합류**(`STATUS.md`); **[2026-08-29] `13`·`15`·`05`는 지금 `done/`에 있다**(`15`는 `H-176`으로 폐기, `05`는 `spec.state`/`spec.effect`가 대체 — 여기 나열은 폴더가 왜 생겼는지의 예시일 뿐, 현황은 `STATUS.md`) | 에이전트 |
| `not-run/` | CLI로 못 돌림(Studio 필요) — **[2026-08-14 5차 세션] 스파이크는 0건**(`10`이 `rewrite-required/`로 감), GC 헬퍼만 남음. **[2026-09-01]** Studio 몫도 MCP로 실행 가능해져 "못 돌림"은 CLI 한정 서술이 됐다 | 사용자 or 에이전트(MCP 직접 실행) |
| `done/` | 통과 or 판정 끝, 더 할 일 없음 | — |

**스파이크를 고치거나 돌렸으면 파일을 해당 폴더로 `git mv`하고 STATUS.md의
줄도 같이 옮길 것** — 그게 곧 상태 갱신이다. 아래 파일 목록의 경로는
폴더 접두어를 생략하고 파일명만 적음(옮겨 다니므로).


**[2026-08-09 이동]** 처음엔 레포 루트 `luau-ignoreme/`(git 자동 제외
폴더)에 만들었으나, 사용자가 직접 확인해볼 만한 검증 코드라 커밋해서
레포에 남기기로 함 — `.claude/luau-test/`로 옮기고 일반 추적 대상으로
전환(더 이상 `*-ignoreme*` gitignore 패턴에 안 걸림). 위치만 바뀌었을 뿐
내용/역할은 그대로 — 아직 M0가 공식 시작 전인 상태에서 미리 돌려보는
사전 검증 스파이크 모음.

## 왜 이게 필요한가

`.claude/base/`와 `ROADMAP.md` M0가 "추론만으로 확정하고 실제 Luau 코드로
부딪혀본 적 없는 것"으로 명시적으로 지목한 항목들, 그리고 이후 세션들에서
"M0/M2 스파이크 검증 목록에 추가됨"으로 흩어져 있던 항목들을 모아 각각
독립 실행 가능한 스크립트로 만들었음. **[2026-08-13 갱신]** 처음엔 이
환경에 `luau`/`luau-analyze` 바이너리가 없어 에이전트가 못 돌렸으나,
여섯 번째 세션에 바이너리가 생겨 **첫 실측이 끝남**. **[2026-09-01 갱신]**
Studio 전용마저 MCP `execute_luau`로 에이전트가 직접 돌릴 수 있게 됐다
(`10` 완주가 선례) — 이제 순수하게 "사람 손이 필요한" 실행 환경은 남지
않았다(한때 여기 "사용자 손이 필요한 건 Studio 전용뿐"이라 적혀 있었다).

각 파일 맨 위 주석에 다음이 전부 적혀있음: 뭘 검증하는지, 어느 base 문서/
ROADMAP 항목 근거인지, 어떻게 실행하는지, 실행 후 뭘 확인해야 하는지.

## 실행 환경 세 갈래

| 환경 | 필요한 것 | 해당 파일 |
|---|---|---|
| **순수 Luau CLI** (`luau`) | [luau-lang/luau 릴리즈](https://github.com/luau-lang/luau/releases)의 `luau` 인터프리터, 또는 `lune` | 01, 02, 03, 04, 05, 06(런타임 부분), 07, 11, 17, 18, 19, 20, 22, 27(-O2/--codegen 플래그 조합) |
| **Luau 타입체커** (`luau-analyze` 또는 `luau-lsp`) | 같은 릴리즈에 포함된 `luau-analyze`, 또는 `luau-lsp analyze`/에디터 인라인 진단 | 06(타입 부분), 08, 09, 12, 13, 14, 15, 16, 21, 23, 26, 28, 29, 30, 31, 32, 33 |
| **Roblox Studio** | 별도 계정으로 로그인(`HUMAN_TODO.md` 1번, `SAFETY.md` 준수). **[2026-09-01]** MCP 연결이 열려 사용자 수동 실행뿐 아니라 **에이전트가 `execute_luau`로 직접** 돌릴 수도 있음(`10` 완주가 첫 사례) | 10 |

**[2026-08-21 정정]** 이 표가 `21`/`22`/`23`을 빠뜨린 채 `13`을 "런타임 부분/
타입 부분"으로 쪼개 적고 있었다 — `13`의 런타임 절반은 2026-08-19에 `22`로
분리돼 나갔으므로 지금 `13`은 **순수 타입 스파이크**다. **각 파일이 어느
환경에서 도는지는 파일 맨 위 주석이 소스**이고, 이 표는 그걸 환경별로 묶어
보여주는 편의 색인일 뿐이다 — 파일이 늘면 여기도 같이 고칠 것.

**16은 특히 `type function`이라는 비교적 최근/계속 진화 중인 Luau 기능을
쓰므로, luau-analyze 버전이 오래되면 아예 문법 자체를 못 알아볼 수 있음**
— 그 경우는 실패가 아니라 "이 Luau 버전에서 type function 자체가 아직
지원 안 됨"이라는 별개의 신호이니 버전 정보와 함께 알려줄 것.

**12/13/14는 특히 `luau-lsp`로 확인해달라고 요청받은 것들** — `luau-analyze`도
같은 타입 솔버를 쓰므로 원리적으로는 같은 결과가 나와야 하지만, `luau-lsp`가
에디터에서 인라인으로 에러 위치/메시지를 보여줘서 "정확히 어느 표현식이
막히는지"를 확인하기 더 편함. sourcemap/Roblox 전역 타입 없이도 그대로
확인 가능하게 만들어뒀음(전부 순수 Luau 타입 문법만 씀).

로컬에 `luau`/`luau-analyze`가 없으면 위 GitHub 릴리즈에서 플랫폼에 맞는
바이너리를 받으면 됨. Roblox Studio 파일은 스크립트 내용을 그대로
`ServerScriptService`에 붙여넣은 `Script`로 만들어 Play(F5)하면 됨.

## 파일 목록 — 뭘 검증하는지 요약

| 파일 | 검증 대상 | 근거 문서 |
|---|---|---|
| `01-two-pass-array-hash-order.luau` | **[2026-08-31 폐기 — `done/`로 이동, `spec.drive.luau` 1번이 대체(상시 회귀)]** 배열 파트(children/Ref) 먼저, 해시 파트(프로퍼티/이벤트) 나중이라는 순회 계약 — 파일 자체는 폐기된 두 패스 구현(`F-4-1` 이전) 기준이라 역사로만 남음. 상태의 소스는 `STATUS.md` | `dispatch-core-plan.md` "props 순회 순서", ROADMAP M0-4 |
| `02-none-sentinel-vs-nil-holes.luau` | **[2026-08-09 커밋 f198fd9 반영해 전면 재작성]** 순서가 중요한 배열(PreRef pre-pass, sourceList)은 `None` 소진이 맞고, 순서가 안 중요하고 재사용이 필요한 배열(Ref 콜백/대기자)은 `nil`+슬롯 재사용이 맞다는 최종 구분 + `None`을 잘못 쓰면 배열이 무한정 자라는 버그의 정량적 재현 | `ref-plan.md` "왜 None이 아니라 nil인가"(2026-08-09 열한 번째 세션 최종 정정), ROADMAP M0-4 |
| `03-recursive-store-bind-dispatch.luau` | **[2026-09-01 폐기 — round13 §0 Q4 (a), `spec.statehandler.luau`(옛 `spec.storebind.luau`)가 실제 `StoreBind` 구현에서 대체(상시 회귀). 상태의 소스는 `STATUS.md`]** `process`/`retract` 재귀 재-dispatch 기본 모델, 우선순위 스캔 — 격리 근사라 역사로만 남음 | `dispatch-core-plan.md` "확정된 디스패치 모델", ROADMAP M0-3 |
| `04-dispatch-chain-retractFrom.luau` | **[2026-08-31 폐기 — `done/`로 이동, `spec.dispatch.luau`가 대체(`H-215` (a)), 잔여 `StoreBind` 경유 경로는 ROADMAP M4 mock 항목. 상태의 소스는 `STATUS.md`]** **[⚠️ 2026-08-13 열네 번째 세션: 하강 diff 확정으로 낡음 → `rewrite-required/`]** 아래는 옛 모델 기준 설명 — **[2026-08-13 감사에서 전면 재작성 + 파일명 변경]** 인덱스 기반 `chains`/`Dispatch.retractFrom`이 다단 재귀 위임에서 정확한지 — 3단 체인이 인덱스 1/2/3으로 안 겹치고 쌓이는지(= `State<State<T>>` **정상 동작**, UB 아님), 안/바깥 store 재발행 시 깊은 인덱스부터 정리되는지, hint가 target 인덱스에만 가는지 + **음성 대조군**: `chains:SetStrong`을 `handler.process` 뒤에 두면 최초 마운트에서 하위 retractor가 유실되는 버그 재현. 옛 버전은 핸들러 identity 기반 추적과 "중복 push 즉시 error" 가드를 검증했는데 그 가드는 다섯 번째 세션 재설계로 **없어져서** 설계와 정반대를 테스트하고 있었음 | `dispatch-core-plan.md` "Dispatch 체인"(2026-08-13 다섯 번째 세션 재설계) + 2026-08-13 감사 |
| `05-store-state-diamond-propagation.luau` | **[2026-08-29 폐기 — `done/`로 이동, `spec.state`/`spec.effect` 3번이 대체]** push-invalidate/pull-recompute가 다이아몬드 의존성에서 중복 재계산 없이 동작하는지. **[2026-08-19 재작성 → 2026-08-21 다시 `rewrite-required/`]** 2026-08-19엔 당시 모델("emit은 항상 전파, 중복 재계산은 `:Get()` 시점 캐시로만 막힘")로 짜서 통과했으나, **소스 에포크 비교 채택(`base/state-epoch-plan.md`)으로 다이아몬드 두 번째 통지가 접히게 되어** 핵심 assert가 정반대가 됨 — 이제 Observer는 변경당 **1회**만 울어야 한다. 상태의 소스는 `STATUS.md` | ROADMAP M0-1 |
| `06-component-boundary-nil-hole-props.luau` | `props.Modifier or None` 관용구가 컴포넌트 경계 nil-hole을 막는지 + `Params` 타입 체크 | `component-composition-plan.md` "필수 관용구", ROADMAP M0-5 |
| `07-relate-weak-table-gc.luau` | `Relate`의 lazy 서브테이블 생성 + weak-key GC가 실제로 동작하는지 | `relate-plan.md` "M2 착수 시 실측 확인"  **[2026-08-13 보강]** 4번 섹션 신설 — `_countEntries()`(테스트 전용) + weak-value canary로 **"inst가 죽으면 중첩 StrongMap 안의 payload까지 연쇄 GC되는가"를 직접 검증**(원래는 sanity check만 하고 헤더의 핵심 주장은 미검증이었음). 파일이 스스로 적어둔 "weak table 엔트리를 셀 표준 API가 없다"는 전제도 틀렸음 — outer가 `__mode="k"`라 GC 후 `pairs`에서 사라짐 |
| `08-type-source-satisfies-state.luau` (타입체크 전용) | `Source<T>`가 `State<T>`를 구조적으로 만족하는 제네릭 타입이 솔버에서 안전한지 | `base/source-state-plan.md` "Source가 State를 만족함", ROADMAP M0-2 |
| `09-type-modifier-overridden-subtype.luau` (타입체크 전용) | `FrameModifier <: GuiObjectModifier`처럼 서브타입 관계인 Modifier를 `Overridden`으로 섞을 때 타입이 통과하는지 | `modifier-plan.md` 9-2번, ROADMAP M7 |
| `10-roblox-studio-checks.server.luau` (Studio 전용) | **[✅ 2026-09-01 A 섹션 현행 모델 재작성 + Studio MCP 완주 — 전 항목 PASS, `done/`]** (A) `nativeClaim`(gcconn이 gchold+**inst** 캡처, Instance 생성 시점) 위의 `bindLifetime`/`unbindLifetime`/`canBound`/`canExecute` — 게이트 3케이스, BindData 복사 gcconn 단독 판정, weak 릴레이션 자기 정리, **userdata 동일성**(무claim inst는 트리에 살아있어도 1 GC 사이클에 userdata 수거 — claim의 존재 이유 실증), Instance weak key. (B) Attribute의 Instance 참조 — 지원하되 읽기는 **`InstanceHandle` 언랩**(`:Get()`, 미문서화 Studio Beta) 경유라는 발견. (C) CollectionService 태그/GetTagged 왕복 + Destroy 시 엔진 정리. 결과 전문은 `audit/spike10-full-run-2026-09-01.md` | `lifecycle-pattern.md` "`bindLifetime`/`canBound`/`canExecute`/`unbindLifetime` — 확정", `archive/canexecute-inst-arg-reversed.md`, `source-state-plan.md` "이중 바인딩 금지", `.claude/session-summary.md` 2026-08-06 세션, `debug-tooling-plan.md` |
| `11-modifier-illegal-value-error.luau` | **[2026-09-06 폐기 → `done/`]** M7 `spec.modifier`가 대체(`STATUS.md` `done/` 표). Modifier 필드에 Ref/PreRef/Observer/Effect/Slot/Modifier가 들어오면 즉시 error, State/Source가 확정하는 값이 Modifier면 즉시 error(2026-08-09 세션에 "UB"에서 전환된 규칙) | `modifier-plan.md` "Modifier 필드에 핸들러 계층 값(Ref/PreRef/PostRef/Observer/Effect/Slot/Modifier)이 들어오면 즉시 error" 절 + 7번 절 **⚠️ [2026-08-26 이동 → `rewrite-required/`, 8라운드 `H-122`/`H-123`]** 검증 코드의 Store 생성자가 **eager `Source(v)`** 모델을 박제하고 있다 — 명시적 초기화 확정(2026-08-25) 이후 **`defaults` 경로에선** Store가 `Source`를 만들지 않는다(동적 키 창구 `store:Of(name)`은 여전히 만든다 — 그래서 가드가 `Source` 생성자로 갔다). 재작성 지침은 `STATUS.md`의 `rewrite-required/` 표. |
| `12-type-attribute-generic-key-narrowing.luau` (타입체크 전용) | `[AttributeKey<<T>> "name"] = value`(구 `Attribute<<T>>`)처럼 제네릭 특수 키를 쓸 때 `value`의 타입이 실제로 `T`로 좁혀지는지 — base 문서 자신이 "미검증"이라 명시한 항목 | `attribute-plan.md` "[실측 필요, M0/M10]" (2026-08-09 열한 번째 세션 신설) |
| `13-type-ref-preref-subtype.luau` (타입체크 전용) | **[2026-08-19 재작성]** `PreRef<T>`/`PostRef<T>`가 `Ref<T>`를 구조적으로 만족하는지 — 원래 이 파일에 있던 런타임(B) 부분은 A의 더미 스텁이 실행을 막아 도달 불가였던 문제라 `22`로 분리, PostRef까지 확장 | `brand-plan.md`의 `Brand` 절(2026-08-09 열한 번째 세션 재정정), `ref-plan.md`의 "`PostRef`" 절 |
| `14-type-nilable-default-overload.luau` (타입체크 전용) | `Source(default)`/`Ref(default)`의 `default` 생략이 `T`가 nilable일 때만 안전하다는 캐비엇을, 함수 오버로드(교차 타입)로 실제로 타입 레벨에서 막을 수 있는지 | `source-state-plan.md` "State는 쓰기 대상이 아님" 절의 `default` 생략 캐비엇 |
| `15-type-compute-trailing-deps-typepack.luau` (타입체크 전용) | **[2026-08-28 폐기 — `done/`로 이동, M2 단위 2가 실제 선언에서 타입팩 형태를 기각(`round11.md` `H-176`)]** `:Compute(fn, ...)`의 trailing deps를 `fn`에 위치 인자(lazy State 핸들)로도 노출하는 확장, 최종 시그니처 `fn(self, previous?, ...deps)` — 이형(heterogeneous) 다중 deps를 제네릭 타입 팩(`U...`)으로 표현 가능한지, `previous?`가 팩 앞(정정된 순서)에서만 통과하고 팩 뒤(옛 순서)에서는 막히는지 | `source-state-plan.md` "trailing deps를 fn에 lazy positional 인자로도 노출" 절(2026-08-11 후속 세션, 순서는 같은 날 세 번째 세션에 정정) |
| `16-type-store-key-typefunction.luau` (타입체크 전용) | `Store<T>`가 `T`의 각 필드를 `Source`로 감싼 타입을 Luau `type function`(`types.newtable`/`:setproperty`/`ty:properties()`)으로 실제 합성 가능한지, 결과가 구조적으로 `Source<T>` 필드를 만족하는지. **[2026-08-15] 통과 → `done/`** — 원인은 설계가 아니라 `types.newfunction` API 버전 드리프트였음, `audit/types/type-recursive-issue-with-typeof/REPORT.md` 6-1절 | `typing-limits.md` "`store.key` 레코드 필드 타이핑" 절(2026-08-12 열일곱 번째 세션), `archive/surveys/2026-08-06-pre-implementation-audit.md` 1-10  **⛔ [2026-08-25 이동, `rewrite-required/`] 검증 대상이 폐기됐다** — `WrapStore`/`ProcessStoreType`로 결과 타입을 **합성**하는 접근 자체가 Store 재설계로 사라졌다(`base/store-plan.md`, 역전 원문은 `archive/store-value-field-redesign-withdrawn.md`). 재작성 지침은 `STATUS.md`가 소스 — **타입 함수 없는 평범한 레코드** 모양을 검증하고 음성 대조군에 **예약 키 충돌**(`CheckReservedKeys<keyof<T>>` — **[2026-08-26 `/code-review high`]** 옛 이름·배선 `CheckReserved<T>`는 `T`를 통째로 받아 실사용 `T`에서 아예 안 돈다, `H-112`)과 없는 키 접근, 그리고 **`Store<<{}>>()`(빈 `keyof`)** 를 넣을 것 — 상세 지침은 `STATUS.md`가 소스 |
| `17-modifier-index-tableclone-chaining.luau` | Modifier의 제네릭 `__index`+`table.clone` 체이닝 — 임의 필드 이름에 대해 즉석 setter가 만들어지는지, `table.clone`이 메타테이블을 참조로 공유해 여러 단계 clone에서도 체이닝이 안 끊기는지, 원본이 mutate 안 되는지, 형제 분기끼리 오염 안 되는지 | `modifier-plan.md` "런타임은 클래스별 코드 없이 base에 딱 하나만 있으면 됨" 절 + "`table.clone`의 정확한 동작 — 확인됨" 절(2026-08-12 열일곱 번째 세션), `archive/surveys/2026-08-06-pre-implementation-audit.md` 1-11 |
| `18-relate-mutual-cycle-gc.luau` | **[2026-08-13 신규]** 서로 다른 두 `Relate`가 서로의 키를 상대방의 강한 값으로 제공하는 상호 순환은 Luau에 ephemeron이 없어 GC가 못 푼다는 주장(지금까지 공식 문서 인용으로만 뒷받침됨) — 음성 대조군(순환 재현)과 양성 대조군(한쪽을 weak-value로 낮추면 풀리는지) 둘 다 실측 | `relate-plan.md` "위험한 패턴" 절(2026-08-12 열세/열네 번째 세션), `slot-plan.md`의 `kSlotMap`/`slotOwner`/`elementOwner` 실사례 |
| `19-ownership-refcount-relate-patterns.luau` | **[2026-09-06 폐기 → `done/`]** 세 섹션 전부 실물 spec이 대체(`STATUS.md` `done/` 표). **[2026-08-13 신규, 같은 날 B/C 전면 재작성 — 지금은 현행 설계 기준]** 세 소유권/참조카운트 알고리즘 검증. **A**: Tag `tagNameMap` 참조 카운트(여러 위치가 같은 이름을 겹쳐 가져도 마지막 홀더가 빠질 때만 실제 `RemoveTag`. 옛 `kTagMap`은 클로저 캡처로 대체돼 삭제됨). **B**: Attribute 이름 소유권 — 공개 `AttributeKey(name)` 캐시 + `Dispatch.process`의 인덱스 1 **점유 체크**가 충돌을 잡는지(옛 `rawNew`+`owners` 수동 레지스트리는 폐기). **C**: Slot 소유권 — nested 엄격 `claimOwner`(같은 owner 재클레임도 error) vs top-level `claimOwnerAt(inst,k)`(정확히 같은 자리 재발행만 no-op). **셋 다 음성 대조군 포함** — 옛 로직이 `Slot{a,a}`/`Frame{slot,slot}`을 조용히 통과시키는 걸 재현. **[2026-08-13 열네 번째 세션] 0-Z가 확정되며 B 섹션이 낡음 → `rewrite-required/`** — 이제 "그룹 전용 키 + `AttributeKeyHandler`의 이름 claim"을 검증해야 함(A/C는 그대로 유효) | `tag-plan.md` "메커니즘", `attribute-plan.md` "이름 소유권", `slot-plan.md` "요소 소유권" |
| `20-slot-splice-index-arithmetic.luau` | **[2026-08-13 신규]** `Slot:Splice(index, removeCount, ...newElements)`의 shift+recompute 1회 계산이, `Extract`/`Add` 반복으로 재현한 참조 구현과 항상 같은 결과를 내는지 — 제거/삽입 길이가 다를 때(delta 양수/음수) 뒤 요소가 밀리는 방향과 양을 헷갈리는 off-by-one 위험(이 프로젝트가 `Dispatch.recompute`에서 실제로 냈던 것과 같은 클래스의 버그)을 경계값 케이스로 검증 | `slot-plan.md` "확정" CRUD 표 + "`Splice` 신설" 절(2026-08-12 열다섯 번째 세션), `dispatch-core-plan.md`의 `recompute` off-by-one 수정 사례(2026-08-11 여섯 번째 세션) |
| `21-type-store-undeclared-key-rejected.luau` (타입체크 전용) | **[2026-08-19 신규]** `Store<{field: T}>`로 선언 안 된 이름에 dot-access하면 `type function`이 합성한 결과 타입(`ProcessStoreType`, `16`과 동일)에 그 프로퍼티가 없어 타입 시간에 거부되는지 — `store-plan.md`가 "아마 그럴 것"으로만 적어뒀던 걸 M0에서 실측. 통과: 미선언 키 접근 2건이 정확히 `TypeError`로 걸림 | `store-plan.md` "Store = Source들의 이름 붙은 모음" 절의 "[확인 요구, 2026-08-18 구현 전 QA]" 항목, `todos.md` 00번  **⚠️ [2026-08-25 이동, `rewrite-required/`]** `16`의 `ProcessStoreType`을 재사용하므로 같이 낡았다. **검증 대상(미선언 키는 타입 에러)은 그대로 유효**하고 새 모양에서도 성립함이 확인됐다(`store.nope` 거부) — 새 `Store<T>` 선언으로 바꿔 쓰기만 하면 된다 |
| `22-runtime-ref-preref-postref-brand.luau` | **[2026-08-19 신규]** 구 `13`의 런타임(B) 절반을 분리한 것 — `isPreRef`/`isPostRef`가 같은 층위의 배타적 형제(둘 다 `isRef`엔 `true`, 서로에겐 `false`)인지, Leaf 핸들러 흉내(`isRef(v) and not isPreRef(v) and not isPostRef(v)`)가 Ref/PreRef/PostRef 셋을 정확히 갈라내는지. **[2026-08-21] `rewrite-required/`로 이동** — 파일이 직접 구현해 쓰는 `Brand.set`/`Brand.get`이 인스턴스 브랜드 재작성으로 역전된 옛 API가 됐다(검증 대상 자체는 그대로 유효, 상태와 재작성 지침은 `STATUS.md`가 소스). **[2026-09-06 폐기 → `done/`]** M8 `spec.preref` 1절이 대체(`STATUS.md` `done/` 표) | `ref-plan.md`의 "`PostRef`" 절, `brand-plan.md`의 "⭐ 구현 — 인스턴스 브랜드" 절 |
| `23-type-quadtypes-checkversion-addplugin.luau` (타입체크 전용) | **[2026-08-19 신규, 같은 날 후속으로 재작성]** 실제 `quad-types`/`quad-base`/`type-version-check`를 `require`해서 `CheckedQuad<T, Pattern>`(글롭/캐럿 버전 패턴 체크, `type-version-check` 위에 얹힘)이 `AddPlugin<Self,P>` 체이닝과 맞물려 동작하는지 — 양성(버전 일치 + 2단 체이닝 + 이전 확장 필드 보존), 음성(버전 불일치 → 강제 참조 시점에 정확히 `TypeError`). `type function`을 거친 값은 패스스루라도 이후 제네릭 self 체이닝이 깨진다는 걸 이 스파이크가 재작성 과정에서 직접 발견. 재작성 과정에서 `export type function`(cross-package 필수)과 2개 이상 명시 제네릭 인스턴스화의 이중 꺾쇠(`Foo<<A,B>>`) 요구도 추가로 실측 확인 | `quad-types-plan.md`, `typing-limits.md` §6 |
| `26-type-apply-object-factory-overload.luau` (타입체크 전용) | `state:Apply(factory)`의 파라미터 타입 — 함수 팩토리와 `__apply` 객체 팩토리를 한 시그니처로 받을 때 유니온/오버로드/인덱서 중 어느 표기가 strict에서 `state:Apply(blocker)`(필드가 더 있는 객체)를 통과시키는지 | `archive/v2-initial-implementation/m2-implementation-round11.md` `H-179`(M2 단위 4 실측) |
| `27-error-walker-o2-codegen-coroutine.luau` | **[2026-09-01 신설, `H-250` (a)]** quad-error 워커의 미실측 전제 둘 — `-O2`/`--codegen` 아래서도 `debug.info(i, "f")`가 태그 함수 객체를 돌려주는가(로컬 직접 호출은 인라인돼 raise 자리 폴백이 발화하지만 quad의 태그 함수는 전부 테이블 경유 호출이라 전 플래그에서 태그 유지), 코루틴 경계에서 스택 걷기가 끊기는가. 4플래그 조합 실측 결과는 `STATUS.md` | `quad-error/src/init.luau` 헤더, `base/architecture.md` error 계약 절 |
| `30-type-onchange-array-descriptor.luau` (타입체크 전용) | **[2026-09-03 신설, `OnChange` 배열부 역전 착수 전]** 이름을 인자로 받는 팩토리 `OnChange(name, fn)`의 타이핑 경계 — 제네릭 `K`는 리터럴에서 싱글톤이 안 남고, 큰 싱글톤 유니언 `K &`·오버로드 교집합은 too complex; **`K & keyof<PropTypes>` + `index<PropTypes, K>`만 통과**하며 오타·콜백 타입·클래스 밖 이름을 잡고 무주석 파라미터까지 추론. `State<T>` 불변성 캐비엇(캐스트 경유). 기대 음성 NEG 4줄. 실물 규모는 `quad-roblox/test/spec.onchangetypes.luau` | `onchange-plan.md` "타이핑" 절, `typing-limits.md` 8.7절 |
| `31-type-union-subtyping-recursive-collision.luau` (타입체크 전용) | **[2026-09-04 신설, M7 단위 ④ 착수 전]** 새 솔버 유니언 서브타이핑 결함의 최소 재현(자기 타입 참조 함수 필드 + 유니언 멤버의 같은 이름 함수 필드 → 마커 불일치를 무시하고 통과)과 그 처방 위에서 성립하는 클래스 태그 마커·검사형 `As<Desc>()`·무검사 `As<<T>>()`·`Into<Class>` 인터페이스의 소형 타이핑, 그리고 교집합 Param `{ [number]: E } & Props`가 리터럴에서 성립하지 않는 증거. 기대 진단은 NEG 11줄뿐; **결함 재현 줄에 진단이 생기면 결함이 고쳐진 것**이라 `Apply` any 처방을 되돌릴 수 있다 | `modifier-plan.md` 11절, `typing-limits.md` 8.9절, `audit/studio/m7-unit4-as-modifier-2026-09-04.md` |
| `36-type-tween-engine-fields-precise.luau` (타입체크 전용) | **[2026-09-07 신설, round3 §9 `H-458`]** Tween 이동으로 정밀해진 엔진 타입 필드(`Info: TweenInfo?`/`Style: Enum.EasingStyle?`/`Direction: Enum.EasingDirection?`)의 음성 셋 — 스펙 그룹은 분석이 클린해야 해 음성을 둘 수 없다. defs 필수(`luau-lsp analyze --definitions=scripts/roblox-defs/globalTypes.d.luau`) |
| `35-type-state-marker-pv-arms.luau` (타입체크 전용) | **[2026-09-07 신설, Q1 결정 — 마커 적용 전 실측]** `34`의 마커를 생성 D 슬롯 모양에 넣었을 때 — `PV = T \| TweenData<T> \| StateMarker<T \| Tween<T>> \| None` 한 벌이 `State<m>`·`State<Tween<m>>`·정직한 `State<T \| Tween<T>>`·교집합 Tween 값(호출 인자 자리 포함)·변환 함수의 멤버 반환을 받고 음성 넷(`State<boolean>`·`State<T?>`·다른 멤버·`State<Tween<boolean>>`)만 거부하는가 — 기대대로(새·옛 솔버 동일). 실물 반영의 근거 | `typing-limits.md` 8.11절, 원장 §16 |
| `34-type-state-marker-covariance.luau` (타입체크 전용) | **[2026-09-07 신설, post-implementation round1 Q1 — 사용자 사고의 실측]** 입력 자리에 전체형 `State<T>` 대신 읽기 전용 마커 `{ read __quadState: true, read __quadValue: T }`를 쓰면 T에 공변인가, 메소드 붙은 실제 State 모양이 폭 서브타이핑으로 들어가는가, 다른 T·rw 필드는 거부되는가 — 기대 L1·L3·L5 에러, L2·L4·L6·L7 통과(새·옛 솔버 동일). **[같은 날 적용]** Q1 결정으로 실물이 됨(`35`가 슬롯 모양 실측) | `typing-limits.md` 8.11절, 원장 §4 Q1·§15·§16 |
| `33-type-tween-ctor-intersection-vs-setmetatable.luau` (타입체크 전용) | **[2026-09-06 신설, M11 단위 ①]** 제네릭 `__call` 콜러블 네임스페이스(`Tween{...}`)의 타입 선언 — 8.6절 규칙(`setmetatable<A, B>`)은 `T`가 `*error-type*`으로 오염돼 음성 셋을 전부 놓치고, 함수∩테이블 교집합은 셋 다 잡는다(`H-324`, 8.6절 조건부 예외의 근거) | `typing-limits.md` 8.6절, `tween-plan.md` "최종 타입" 절 |
| `32-type-ref-children-contravariant-marker.luau` (타입체크 전용) | **[2026-09-04 신설, M8 단위 ③ 착수 전]** children 유니언에서 `Ref<T>`의 클래스 소속을 어떻게 검사하나 — `Ref<Frame?>`를 직접 넣는 형은 실물 규모에서 8.9절 결함으로 새고(소형은 잡힘 — 헤더 참고), `Ref<T>`에 반공변 팬텀 필드 `read __quadRefAccepts: (T) -> ()`를 두고 유니언엔 `{ read __quadRefAccepts: (<Class>) -> () }`만 넣으면 상위 클래스 박스는 받고 형제·`Ref<nil>`은 거부. NEG 3줄 | `ref-plan.md`, round18 `H-321`, `typing-limits.md` 8.9절 |
| `28-type-class-param-shared-generic.luau` (타입체크 전용) | **[2026-09-02 신설, M5 단위 ② 착수 전]** `<Class>Param<E>` 공유 제네릭 — 같은 Param 타입을 `D.<Class>`(E=NewChild)와 `D.Mapper.<Class>`(E=NewChild\|MapperDescriptor)가 공유하고 리턴만 다른 구조가 실제 Luau에서 도는지(claim-plan §7-12가 luau-analyze 스파이크로 요구). 기대 음성 3건만 정확히 발생 — 디스크립터 children 거부/`Parent` 거부(`H-142` 타입판)/디스크립터≠Frame. 필드 유니언 구성은 자리표시자(round14 `H-298` 대기) | `claim-plan.md` §7-12·§9, `bind-system-plan.md` 인스턴스 생성 절 |
| `29-type-useprovider-extension-d.luau` (타입체크 전용) | **[2026-09-02 신설]** `H-305` (d′) — `UseProvider(RobloxProvider)` 뒤 `AddPlugin(SpringPlugin)` 체이닝을 거친 교집합에서 `q.D`(커링 `New`·별칭·중첩 Mapper)가 캐스트 없이 풀 타입인지 + 인자 타입 위반이 실제로 잡히는지(기대 음성 2건). `done/23`의 실전-P 확장판 | `module-lifecycle-plan.md`의 UseProvider 서술, round14 `H-305`, `typing-limits.md` 8.5절 |

## 공통 유틸리티

- `gc-trigger-helper.server.luau` — Roblox Studio(collectgarbage() 미노출
  환경)에서 GC 완료를 간접 관찰하는 `waitForGC()` 스니펫. Studio 기반
  스파이크(`10` 등)가 "GC가 끝날 때까지 기다렸다가 weak 참조가 사라졌는지
  확인"해야 할 때 그대로 복붙해서 쓸 것. 순수 luau CLI 스크립트(`07` 등)는
  `collectgarbage()`를 직접 부르면 되므로 이 헬퍼가 필요 없음 — 발견 경위는
  `audit/gcconn-trick-verification.md` 참고.

## 갱신 이력

**1차 (2026-08-09 저녁, `8169b90`~`5836c2d` 반영)**: 01/02/05/06/07/08/09는
검증 대상 API가 그대로였고, `03`/`04`에 참고 노트 추가, `10` Part A 갱신
(canBound/unbindLifetime 반영), `11` 신규 추가.

**2차 (2026-08-09 커밋 `f198fd9`, "중간검토(질문 모드)에서 발견된 설계
결함 다수 수정" 반영)** — 사용자가 직접 `.claude/base/` 전체를 훑으며
찾은 정정들 중 이 폴더(당시 `luau-ignoreme/`)에 영향 있는 것만:

- `02`: **전면 재작성.** 이전 버전은 "Ref 콜백/대기자 배열도 None으로
  소진해야 한다"고 잘못 적어뒀는데, 이게 실제로는 무한 성장 버그였음이
  드러나 `nil`로 되돌아감(순서가 안 중요하고 슬롯 재사용이 필요한
  배열은 `nil`, 순서가 중요한 배열(PreRef pre-pass/sourceList)은
  계속 `None` — 두 카테고리로 나눠 각각 재현).
- `12`/`13`/`14`: **신규 추가.** 사용자 요청으로 "타입 관련 실측 필요
  항목, 특히 luau-lsp로 확인해야 하는 것"을 새로 찾아 만듦 — Attribute
  제네릭 특수 키의 값 타입 narrowing(12), Ref/PreRef 구조적 서브타입 +
  `isRef`/`isPreRef` 재정정(13), Source/Ref의 nilable-default 캐비엇을
  오버로드로 막을 수 있는지(14). 셋 다 base 문서가 "미검증"/"실측 필요"
  로 스스로 표시해둔 지점이거나(12, 14) 이번 f198fd9에서 뒤집힌 결정
  (13)이라 기존 파일 중 커버하는 게 없었음.
- `01`/`03`~`11`(위 02 제외)은 f198fd9의 다른 변경(Slot CRUD 인덱스
  기준 전환, Source 리프 직접 바인딩 정상 경로 재확인, Dispatch 직접
  호출 UB 명시, Tag retract 전제 명시, Attribute 타입 파라미터화 확정
  등)과 대조해본 결과 검증 대상 API에 영향 없어 안 건드림.

**3차 (2026-08-09, 폴더 이동)**: `luau-ignoreme/` → `.claude/luau-test/`로
이동, git 추적 대상으로 전환. 내용 변경 없음 — 경로 참조하는 문구만
동기화.

**4차 (2026-08-11, `15` 신규)**: `:Compute(fn, ...)`의 trailing deps를
`fn`의 위치 인자로도 노출하는 확장(같은 날 두 번째 세션) — 이형 다중
deps의 제네릭 타입 팩 표현 가능 여부와 `previous?`를 팩 뒤에 붙일 수
있는지가 base 문서 자신이 "실측 필요"로 명시한 새 항목이라 추가.

**5차 (2026-08-11, 같은 날 세 번째 세션, `previous` 순서 정정)**:
4차에서 "previous를 팩 뒤에"로 적었던 순서가 틀렸음이 드러남 — Luau
값 레벨 `...`가 파라미터 리스트 맨 끝이어야 하는 것과 같은 제약으로
`previous?`는 deps 팩 **앞**(self 바로 다음)에 와야 함. `15`의 (C)를
"틀린 순서가 막히는지 보는 음성 대조군"으로 재정의하고, 정정된 순서를
검증하는 (D) 양성 대조군을 신규 추가 — 이제 진짜 불확실성은 (B)
이형 다중 deps의 제네릭 팩 표현 가능 여부 하나뿐.

**6차 (2026-08-12, 열일곱 번째 세션, `16`/`17` 신규)**: `archive/surveys/2026-08-06-pre-implementation-audit.md`
우선순위1의 마지막 두 항목(1-10 `store.key` 타이핑, 1-11 Modifier
`__index`+`table.clone` 트릭)이 이 세션에 설계 레벨로는 해소됐지만, 실제
Luau로 부딪혀본 적은 없다는 걸 핸드오버 점검 중 발견 — `16`(type function
스케치, 타입체크 전용)/`17`(제네릭 __index 체이닝, 런타임)로 신규 추가.
둘 다 이전까지 이 폴더 어디에도 커버 대상이 없던 완전히 새 항목.

**7차 (2026-08-13)**: `10`의 A 섹션 앞부분(ClassName 신호 미발화,
`Destroy()` 시 `Connection.Connected` 즉시 전환)을 사용자가 공식 파일이
아닌 자작 스크립트로 먼저 실측 — 결과는 `.claude/audit/
gcconn-trick-verification.md`에 정리(부분 확인, A-1/A-2/B/C는 아직 official
`10`으로 재확인 필요). 부수적으로 Studio에서도 GC 완료를 간접 관찰하는
기법을 발견해 `gc-trigger-helper.server.luau`로 분리, `07`의 "Studio에서
GC 검증 불가" 서술도 이에 맞춰 정정.

**8차 (2026-08-13)**: `18` 신규 추가 — 2026-08-12 열세/열네 번째 세션에서
`relate-plan.md`에 확정된 "두 `Relate` 상호 강참조 순환은 ephemeron 없이는
GC가 안 풂" 주장이 지금까지 공식 문서 인용으로만 뒷받침돼 있었고 실제
Luau로 재현해본 적이 없었던 갭 — `Slot`의 `kSlotMap`/`slotOwner` GC 수정
사례(session 13/14) 전체가 이 사례 하나에 기대고 있어 우선순위 있게 추가.

**9차 (2026-08-13)**: `.claude/session-summary.md` 세션 8~21(대부분 2026-08-12) 전체를 대상으로
"새 메커니즘 중 실 Luau로 안 부딪혀본 게 더 있는가"를 재점검 — Ref/Slot의
`Relate` diff 기반 retract(세션 8/9)는 03/04번이 이미 검증한 것과 같은
클래스의 재귀 dispatch/체인 로직이라 스킵. 반면 Tag 참조 카운트(세션 11/16)
+ Attribute `rawNew` 소유권(세션 10) + Slot `elementOwner` 소유권 판정
(세션 12, GC 쪽은 이미 18번이 커버)은 "여러 위치가 하나의 이름/자리를
공유"하는 셋 다 새로운 알고리즘 모양이라 `19` 하나로 묶어 신규 추가.
`Slot:Splice`(세션 15)는 순수 index 산술이지만 이 프로젝트가 같은 클래스
(`recompute` off-by-one)에서 실제 버그를 낸 전례가 있어 `20`으로 별도
신규 추가. 그 외(`Tag:Added`의 vararg→`string|{string}` 전환, Attribute의
"retract 완전 no-op" 재정정 등)는 단순 분기/타입 정리라 스파이크 불필요로
판단, 추가 안 함.

**10차 (2026-08-13)**: 사용자가 Haskell Monad/Applicative 리서치 중
`retractUnder`의 꼬리부터-cutoff 로직을 직접 되짚다가 "같은 키에서 핸들러가
재사용되면 문제 아닌가"를 제기 — 손으로 트레이싱해 `State<State<T>>`(store가
emit하는 값 자체가 또 State/Source)가 실제로 체인을 파손시킴을 확인
(`dispatch-core-plan.md` "확정된 디스패치 모델" 절 신규 항목). 기존 `04`가
정확히 이 시나리오(store-in-store)를 이미 스트레스 테스트로 다루고 있었지만,
`retract`가 print만 하는 no-op 스텁이라 자기-retract 버그의 실제 증상(구독이
조용히 끊기는 것)을 절대 드러낼 수 없었다는 사각지대도 같이 발견 —
`Dispatch.process`에 중복 핸들러 가드(push 전 체인에 같은 객체가 있으면
error)를 추가하고, `04`의 3~4단계를 "가드가 실제로 걸리는지 + 걸린 뒤에도
정상 복구되는지" 확인으로 재작성. `base/operator-plan.md`엔 별개로 nil 대체
콤비네이터 `Alternative` 후보를 신설(카탈로그에 이전엔 없었음).

**11차 (2026-08-13, 여섯 번째 세션) — 처음으로 실제 실행함.**
`luau`/`luau-analyze` 바이너리가 사용 가능해져, 2026-08-09 열두 번째 세션에
스파이크를 만들기 시작한 이래 **처음으로 돌려본 라운드**. 결과 전문은
`.claude/audit/luau-test-first-run-2026-08-13.md`. 요지:

- **런타임 8개 통과**(01/02/03/04/05/06/18/20) — 설계를 흔드는 결과 없음.
- **`04`가 이번 세션 감사에서 찾은 버그를 음성 대조군으로 재현** — 체인
  깊이가 3 대신 1로 무너지고, 죽은 store가 나중에 UI를 덮어쓰는 것까지
  실측됨. 감사→수정 사이클이 실측으로 닫힘.
- **`07`은 보강해야 실제 검증이 됐음** — 3번 섹션이 sanity check만 하고
  있었고 헤더의 핵심 주장(연쇄 GC)은 미검증이었음. 파일이 스스로 적어둔
  "weak table 엔트리를 셀 방법이 없다"는 전제가 틀렸음(outer가
  `__mode="k"`라 GC 후 `pairs`에서 그냥 사라짐) — `_countEntries()` +
  weak-value canary로 4번 섹션 신설, **GC-native 아키텍처의 핵심 전제가
  실측 확인됨**.
- **`18`이 `relate-plan.md`의 상호 순환 경고를 실증** — 추측이 아니라
  실제로 GC가 안 됨. `Slot`의 두-`Relate` 수정이 필수 조치였음이 입증.
- **`17` 크래시**(44행, 아무것도 검증 못 함), **`11`의 "다른 Modifier"
  케이스가 엉뚱한 이유로 통과** — 둘 다 스파이크 코드 결함, 수정 대상.
- 타입 스파이크(08/09/12/13/14/15/16)는 음성 대조군이 섞여 있어 헤더 의도와
  대조해야 판정 가능 — 별도 진행. `15`는 `SyntaxError`로 파싱 자체가
  안 되는 상태(= 아무것도 검증 못 함)인 것만 먼저 확정.

**12차 (2026-08-14, 다섯 번째 세션, `10` → `rewrite-required/`)**:
`bindLifetime`/`canExecute`/`unbindLifetime` 시그니처가 재정정되면서
(`canExecute`/`unbindLifetime`이 `inst`를 안 받는 1-인자, `.Subscribed`는
전역 `:Subscribe()` 전용이라 `bindLifetime`과 무관, 별도 predicate
`canBound` 폐기, gcconn/gchold는 Instance 생성 시점 생성) `10`의 A 섹션이
폐기된 모델을 검증하게 됨 — 코드 본문은 그대로 두고 헤더에 재작성 사유만
달아 이동. **A가 검증하려던 것 중 "ClassName 신호 미발화 / Destroy 시
Connected 즉시 전환"은 새 모델에서도 유효**(재작성 시 살릴 것). 정본은
`base/lifecycle-pattern.md`, 역전 경위는
`archive/canexecute-inst-arg-reversed.md`.

## 결과 확인 후 할 일

각 파일 결과를 알려주면, 실제로 걸리는 부분이 있는지 보고 필요하면
`.claude/base/` 문서를 그 자리에서 고침(ROADMAP.md M0 통과 기준 그대로:
"안 되면 여기서 관련 base/ 문서부터 고치고 재시도"). 특히:

- `08`/`09`가 luau-analyze에서 에러를 내면 어떤 정확한 에러 메시지인지가
  다음 타입 설계 방향(펼쳐 쓰기 vs `any` fallback)을 결정하는 데 중요함.
- `07`이 예상대로 GC가 안 되는 것처럼 보이면(90개 안 죽는 것 같으면),
  `collectgarbage("count")` 수치 변화를 같이 알려줄 것 — 정확한 판정이
  어려운 항목이라 참고 신호로만 쓸 것.
- `10`은 **[2026-08-14 다섯 번째 세션] A 섹션을 먼저 재작성해야 함**(현재
  `rewrite-required/`) — 아래 판정 기준은 재작성 후에 적용할 것.
  - `warn`이 실제로 뜨면(ClassName Changed가 발화함) gcconn 트릭 전체를
    재검토해야 하는 심각한 발견이니 바로 알려줄 것 — **[2026-08-13] 이
    조건은 이미 회피 확인됨**(`audit/gcconn-trick-verification.md`),
    재확인 불필요.
  - **[2026-08-14 열한 번째 세션 재정정, 2026-08-18 방향 정정]** 이중
    바인딩 게이트는 **`canBound(value)`**다(`if not canBound(v) then
    error(...) end` — `canBound` 참 = "지금 묶어도 됨") —
    `canExecute`는 State emit 전파 게이팅 전용으로 남고, `canBound`가
    별도 진입점으로 재도입됨(판정 로직은 비공개 헬퍼 하나를 공유하되
    **서로의 부정**, `lifecycle-pattern.md` "`canBound` vs `canExecute`"
    절). 판정 기준은 안 바뀜: `unbindLifetime(value)` 이후 같은 값을 다시
    `bindLifetime`할 수 있어야 하고(게이트가 `canBound` **참**이라
    통과), **`inst`가 Destroy된 뒤의 재바인딩도 명시적으로 허용**임
    (살아있는 바인딩만 막는 게 게이트의 의도). 이게 실패하면 이
    재분리 설계 자체를 재검토해야 함 — **아직 미확인.**
  - 새로 검증할 항목: `bindLifetime`이 `value` 쪽 릴레이션에 복사해둔
    gcconn만으로 `inst` 생존을 판정할 수 있는가(=`canBound`/`canExecute`가 `inst`
    없이 성립하는가), gcconn/gchold를 **Instance 생성 시점**에 만들 때
    클로저가 `inst`까지 캡처해 userdata 동일성이 유지되는가.
- `04`는 **[2026-08-13 여섯 번째 세션에 전면 재작성 — 옛 판정 기준 폐기]**
  두 시나리오를 연달아 돌림. **정상 설계**는 [1] 체인 깊이 3, [3] 옛 inner
  구독 0, [4] `STALE` 미반영이 기대값. **음성 대조군**은 [1] 깊이가 **1**로
  무너지고 [4]에서 `STALE`이 반영되는 게 기대값(= 버그가 재현돼야 정상).
  대조군이 정상 시나리오와 똑같이 나오면 스파이크 모델링이 실제 구현과
  어긋난 것이니 스파이크 쪽을 먼저 의심할 것. (옛 기준이던 "3단계에서
  error로 막혔는가"는 다섯 번째 세션이 그 가드 자체를 없애서 폐기됨.)
- `11`은 전부 PASS가 기대값 — FAIL이 하나라도 있으면 어느 케이스인지
  그대로 알려줄 것(특히 "변환 함수가 반환한 값" 케이스는 놓치기 쉬운
  경로라 실제 구현에서도 잘 짜였는지 중요한 신호).
- `02`의 Part B-2("None + table.insert" 대조군)가 실제로 배열 길이 1000까지
  자라는 게 확인되면 사용자가 찾은 버그가 정량적으로 재현된 것 — 반대로
  안 자란다면 정정 근거 자체를 재검토해야 하니 꼭 알려줄 것.
- `12`/`14`는 **어느 쪽으로 나와도 유용한 정보** — 통과하면 그 타입
  패턴을 실제 설계로 채택, 실패하면 `any`/정적 타입 패밀리로 fallback한다는
  각 파일의 결론 그대로 base 문서에 반영하면 됨. 정확한 luau-lsp 에러
  메시지(어느 줄, 어떤 문구)를 그대로 붙여서 알려주면 다음 문서 갱신이
  빠름.
- `13`은 A(타입)/B(런타임) 둘 다 확인해줄 것 — B의 assert가 실패하면
  Ref leaf 핸들러 설계(`isRef(v) and not isPreRef(v)` — [2026-09-01
  `H-278`] 소속은 M8의 `Ref/init.luau`) 자체가
  잘못 짜인 것이니 우선순위 높게 알려줄 것.
- `16`은 **어느 쪽으로 나와도 유용** — 통과하면 `store.key` 타이핑을 이
  type function 방식으로 그대로 채택, API 이름이 틀려서 막히면(`type
  function`이 비교적 새 기능이라 가능성 높음) 정확한 에러 메시지를 그대로
  알려줄 것 — 다음 시도의 API 이름을 고치는 데 바로 쓰임. 아예 이 Luau
  버전이 `type function` 자체를 지원 안 하면 그것도 알려줄 것(다른 대안
  필요).
- `17`은 전부 PASS가 기대값 — 특히 (B) 메타테이블 참조 동일성 assert가
  실패하면 M7 전체 설계("클래스별 런타임 코드 불필요")의 핵심 전제가
  무너지는 것이니 최우선으로 알려줄 것.
- `18`은 1번 섹션이 true/true, 2번 섹션이 false/false로 나와야 기대값 —
  둘 중 하나라도 다르면(특히 `warn`이 뜨면) `relate-plan.md` "위험한 패턴"
  절과 `slot-plan.md`의 `kSlotMap`/`slotOwner`/`elementOwner` GC 설계
  전체를 최우선으로 재검토해야 함(Slot GC 안전성의 유일한 근거였음).
- `19`는 전부 PASS가 기대값 — A 섹션이 FAIL이면 `tag-plan.md`의 참조
  카운트 알고리즘 자체를, C 섹션이 FAIL이면 `slot-plan.md`의 `elementOwner`
  설계를 최우선으로 재검토할 것. **[2026-08-13 판정 기준 정정]** C의 기대
  동작이 바뀌었음 — 예전의 "같은 owner 재클레임은 no-op"은 버그로 판정돼
  둘로 쪼개짐: **nested `claimOwner`는 같은 owner 재클레임도 error**(엄격),
  **top-level `claimOwnerAt(element,inst,k)`만** 정확히 같은 `(inst,k)`의
  재발행에서 `false`. 옛 문구를 그대로 적용하면 정상 동작(nested error)을
  실패로 오판함 — C가 깨지면 재귀 재emit마다 마운트된 서브트리 전체가
  파괴됐다 재생성되는 파괴적 버그로 직결됨.
- `20`도 전부 PASS가 기대값 — FAIL이 있으면 어느 케이스(특히 delta 부호가
  바뀌는 경계값)인지와 최종 배열/제거분이 어떻게 달랐는지 그대로 알려줄
  것, `Slot:Splice`의 shift 방향/양 계산에 off-by-one이 있다는 뜻이라
  `slot-plan.md` "확정" CRUD 표를 바로 고쳐야 함.
