# 스파이크 상태판 — **폴더가 곧 상태**

> 마지막 갱신: **2026-09-07(3건)** — ⓪ 신규 `36`(Tween 엔진 필드의 정밀 타입 — `H-458`, quad-roblox 이동 뒤 `Info: TweenInfo?`류가 정확히 잡히는지, 음성 셋) `done/` 직행; ⓪ 신규 `34`(읽기 전용 마커 필드의 T 공변성 — 전체형 `State<T>`/`Slot<T>` 불변의 우회, post-implementation round1 Q1)·`35`(같은 마커를 생성 D 슬롯 모양에 — 양성 전부·음성 넷 기대대로) `done/` 직행; 같은 날 사용자 결정으로 **실물 적용**(`typing-limits.md` 8.11). 직전 갱신 **2026-09-06(4건)** — ⓪′ `11`(modifier 불법 값 error) **폐기 → `done/`**(사용자 확정 — M7 `spec.modifier`가 대체); ⓪ 신규 `33`(제네릭 `__call` 콜러블의 타입 선언 —
> `setmetatable` 형은 `T` 오염으로 음성을 놓치고 교집합은 잡는다, `H-324`) `done/`
> 직행; ① `19`(소유권/참조카운트 Relate 패턴) **폐기
> → `done/`**, 재작성 안 함: B 섹션 재작성 지침의 검증 대상(그룹 전용 키 +
> 이름 claim, 음성 둘)은 M10의 `quad-base/test/spec.attribute.luau` 6·7절이
> 실물에 대고 실측하고(그룹↔그룹 같은 이름 케이스는 2026-09-06에 6절에 추가),
> A(Tag 참조 카운트)는 `spec.tag` 4·6절, C(Slot `claimOwner`/`claimOwnerAt`)는
> `spec.slot` 16·22·23절이 덮는다 — 감사 2라운드 발견, 메인 판단(사용자 사후
> 확인 대상). ② `22`(Ref/PreRef/PostRef 브랜드 런타임) **폐기 →
> `done/`**, 재작성 안 함: 재작성 지침이 요구한 전부(`isPreRef`/`isPostRef`
> 배타 + 둘 다 `isRef` + 다중 태깅 `:is`)를 M8 단위 ①의
> `quad-base/test/spec.preref.luau` 1절이 실제 `Brand.luau`에 대고 상시
> 회귀로 실측한다 — `01`/`04`/`05`/`15`와 같은 패턴(2026-09-06 감사 1라운드
> 발견, 메인 세션 판단 — 사용자 사후 확인 대상). 직전 갱신 **2026-09-04** — 신규 `32`(children 자리 `Ref<T>` — 직접
> 멤버는 실물 규모에서 새고 반공변 팬텀 마커 `__quadRefAccepts: (T) -> ()`가
> 클래스 검사를 준다) `done/` 직행; 같은 날 `31`(새 솔버 유니언 서브타이핑 결함 +
> 클래스 태그 마커/`As<Class>`/`Into` 최소형 + 교집합 Param 불성립) `done/`
> 직행. 직전 갱신 **2026-09-03** — 신규 `30`(`OnChange(name, fn)` 배열부
> 디스크립터 타이핑 — `K & keyof`/`index<>` 형태만 통과, 무주석 추론까지)
> `done/` 직행. 직전 갱신 **2026-09-02** — 신규 `28`(`<Class>Param<E>` 공유 제네릭이
> `D.<Class>`/`D.Mapper.<Class>` 두 소비자를 통과 — claim-plan §7-12·§9가
> 요구한 스파이크) `done/` 직행: 기대 음성 3건(디스크립터 children 거부·
> `Parent` 거부·디스크립터≠Frame)만 정확히 발생, 필드 유니언 자체는
> round14 `H-298` 대기라 자리표시자. 직전 갱신 **2026-09-01(2건)** — ① Studio MCP 연결(HUMAN_TODO 1번 해소)
> 직후 **`10`을 A 섹션 현행 모델 재작성 후 완주** — 전 항목 PASS,
> `rewrite-required/` → `done/`. 결과 전문·발견 둘(무claim inst userdata
> 1사이클 수거 = `nativeClaim` 전제 실증 / Attribute Instance 참조는
> `InstanceHandle` 언랩 경유)은 `audit/spike10-full-run-2026-09-01.md`가
> 소스. ② M4(round13 §0 Q4 (a) 사용자 확정)가 `03`을
> 닫음: `quad-base/test/spec.statehandler.luau`(**[2026-10-02 Q175]** 옛 `spec.storebind.luau`)가 같은 질문(재귀 종료·
> `None`→`nil` 핸드오프·우선순위 스캔)을 실제 `StoreBind` 구현에서 상시
> 회귀로 실측하므로 **통과 → 폐기**(파일은 `done/`에 그대로, 그 행 참고).
> 직전 갱신 **2026-08-31** — M3 단위 1이 `01`을 닫음: 재작성이 물어야 했던
> 언어 동작(일반화 `for`의 배열→해시 순서)을 `quad-base/test/spec.drive.luau`
> 1번이 상시 회귀로 실측하므로 **폐기 → `done/`**, 재작성 안 함(round12 brief
> §6 사용자 승인). **같은 날 `04`도 폐기 → `done/`**(`H-215` (a) 사용자 확정 —
> `spec.dispatch.luau`가 체인 계약을 실측, 잔여인 실제 `StoreBind` 경유
> 재귀 재발행은 `archive/v2-initial-implementation/roadmap.md` M4 mock 테스트 항목이 짐). 직전 갱신 **2026-08-29** — M2 구현이 스파이크 셋을 닫음: `05`(다이아몬드,
> `spec.state`/`spec.effect` 3번이 대체)·`15`(타입팩, `H-176` 기각 실측) **폐기 →
> `done/`**, 신규 `26`(`:Apply` 교집합 오버로드, `H-179`) `done/` 직행, "만들어야 할
> 스파이크"의 중간 State GC(`spec.state` 11번)·`CheckedQuad` 재실행(`23`) 닫힘 —
> 각 행의 날짜 표기가 소스. 직전 갱신 2026-08-26(8라운드 `H-122`/`H-123`으로
> `11`이 `done/` → `rewrite-required/`). 그 전 갱신: **2026-08-21** — `Brand`가 **인스턴스 브랜드**로 전면
> 재작성되면서(`base/brand-plan.md`) 옛 `Brand.set`/`Brand.get`을 직접 구현해
> 쓰던 `22`가 `done/` → `rewrite-required/` 이동(검증 대상인 `isRef`/`isPreRef`
> 포함 관계 자체는 그대로). 같은 날 `Epoch`/`EpochMap` 승격도 있었으나 그건
> 이미 `rewrite-required/`에 있는 `05`의 지침에 반영돼 있다. 직전 갱신도
> 같은 날 — QA 4라운드 `F-4-1`로 `Dispatch.drive`의
> props 순회가 **단일 일반화 `for`**로 정정되면서, 두 루프 버전을 검증하던
> `01`이 낡아 `done/` → `rewrite-required/` 이동(검증 대상인 순서 계약
> 자체는 그대로). 같이 **만들어야 할 스파이크** 절 신설 — 아직 파일이
> 없는 실측 항목(중간 State GC — **[2026-08-24]** 같이 나열돼 있던 `R-11`의
> `table.insert` 구멍 재사용은 6라운드 `H-7`로 **전제가 사라져 폐기**됐다)을
> 여기 모은다. 직전 갱신은 2026-08-19 — 신규 `quad-types` 패키지(`CheckedQuad<T, Pattern>`
> 버전 패턴 체크 + `AddPlugin<Self,P>` 체이닝) 검증용 `23` 신규 추가 →
> `done/` 직행, 같은 날 후속으로 `type-version-check` 분리에 맞춰 재작성.
> 그 과정에서 `type function`을 거친 값은 패스스루라도 이후
> 제네릭 self 체이닝이 깨진다는 새 Luau 함정을 발견(`typing-limits.md`
> §6로 승격). 직전 갱신은 같은 날 — `13`을 타입 전용/런타임 두 파일로 분리
> (A의 더미 스텁이 B 실행을 막던 문제 해결) + PostRef까지 확장, 런타임
> 절반은 신규 `22`로 분가 → 둘 다 `done/`. 직전 갱신은 같은 날 —
> M0/M1 스캐폴딩을 처음 실제로 짜보는 과정에서 `05`를 현행 모델("emit은
> 항상 전파, 재계산만 캐시로 dedup")로 재작성해 통과 → `rewrite-required/`
> → `done/` 이동, `todos.md` 00번이 요구하던 "Store 미선언 키 타입 에러"
> 확인도 신규 스파이크 `21`로 완료 → `done/` 직행. 직전 갱신은
> 2026-08-15 — `16`이 `types.newfunction` API 버전 드리프트
> (배열이 아니라 `{head=..., tail=...}` 레코드를 받음) 수정으로 통과,
> `rewrite-required/` → `done/` 이동. 근거:
> `audit/types/type-recursive-issue-with-typeof/REPORT.md` 6-1절.
> 직전 갱신은 2026-08-14(**"emit은 항상 전파"** 정정으로 `05`가 옛 모델을
> 검증 중이라 `rewrite-required/`로 이동 —
> `archive/invalidate-dedup-propagation-reversed.md`). 직전 갱신은 같은 날 **다섯 번째 세션**(`bindLifetime`/`canExecute`/
> `unbindLifetime` 재정정으로 `10`이 옛 모델을 검증하고 있어
> `rewrite-required/`로 이동 — 이제 `not-run/`에는 스파이크가 없고 헬퍼만
> 남음). 직전 갱신은 2026-08-13 열네 번째 세션(하강 diff 재디스패치 확정으로
> `04`/`19` 이동).
> 첫 실측은 여섯 번째 세션 — 상세 결과는 `.claude/audit/luau-test-first-run-2026-08-13.md`.
> 실행법: `luau <파일>` (런타임) / `luau-analyze <파일>` (타입 전용).

**[2026-08-13 열세 번째 세션] `review-required/`가 비었습니다** — 마지막
한 건이던 `08`이 해소돼 `done/`으로 갔습니다. **[2026-08-14 다섯 번째 세션]
`not-run/`의 유일한 스파이크였던 `10`도 `rewrite-required/`로 갔습니다** —
지금 남은 건 전부 에이전트가 먼저 재작성해야 할 일(`rewrite-required/`)이고,
`not-run/`엔 스파이크가 아닌 헬퍼 하나만 있습니다.

| 폴더 | 뜻 | 개수 | 누가 처리 |
|---|---|---|---|
| `review-required/` | **설계가 걸림 — 사람 결정 필요** | **0** | ⭐ 사용자 |
| `rewrite-required/` | 스파이크가 낡음(코드가 깨졌거나, 설계가 바뀌어 옛 모델을 검증 중) | 2 | 에이전트 |
| `not-run/` | 이 환경에서 못 돌림(Studio 전용) | 0(+헬퍼 1) | 사용자 or MCP 연결 후 에이전트 |
| `done/` | 통과 or 판정 끝, 더 할 일 없음 | 32 | — |

**⚠️ [2026-08-25 신설] 타입 스파이크는 `./scripts/test.sh`가 하는 리링크를
먼저 거쳐야 한다.** `luau` CLI가 심볼릭 링크를 못 타는데(디렉토리·파일 둘
다) pesde의 워크스페이스 링크가 전부 심볼릭이라, 실제 패키지를 `require`하는
스파이크(`23` 등)는 리링크 없이는 **의도한 진단 대신 링크 실패 진단**이
뜬다 — 게다가 `luau-analyze`는 그걸 **조용히 통과**시키기도 한다(모듈을
`any`로 떨어뜨림). `scripts/relink.sh`를 돌린 뒤 확인할 것. 경위는
7라운드 `H-78`.

**폴더를 옮기는 게 곧 상태 갱신** — 스파이크를 고치거나 돌렸으면 파일을
해당 폴더로 `git mv`하고 아래 표의 줄도 같이 옮길 것. 파일별 "무엇을 왜
검증하는가"는 `README.md`가 담당(이 파일은 상태만).

---

## ⭐ `review-required/` — 사람 결정 필요 (0건, 비어 있음)

**[2026-08-13 열세 번째 세션] 마지막 한 건이 해소됐습니다.**
`08-type-source-satisfies-state.luau`가 남겨뒀던 잔여 케이스(`State<T>`가
자기 자신을 다른 타입 인자로 재귀 참조하면 막힘)는 **Luau의 현 한계로
확정**되어 quad가 설계로 풀 대상이 아님이 정해졌고(구 `question.md`
0-Y 해소), 스파이크는 `done/`으로 이동했습니다. 당시 검토됐던 "구울 때
인라이닝" 방향은 **채택 안 함**.

- 지금 유효한 규약: **`base/typing-limits.md`**
- 실측 근거 전문(스파이크 다수 포함 — 개수는 `spikes/` 폴더가 소스):
  `audit/types/type-recursion-issue/`

`15`도 같은 계약을 다루지만 **스파이크 자체가 파싱 실패**라
`rewrite-required/`에 그대로 둠 — 재작성 대상이지 사람 결정 대상이
아님(계약 자체는 위에서 이미 확정됨).

## 🟠 `rewrite-required/` — 스파이크가 낡음

(개수는 위 표와 폴더가 소스 — 여기서 다시 세지 않는다. 예전엔 이 제목이
개수를 들고 있다가 실제와 어긋난 적이 있다.)

**[2026-08-13 열네 번째 세션] 앞의 두 건은 "코드가 깨진" 게 아니라 "설계가
바뀐" 경우** — `question.md` 0-A/0-Z 확정으로 재디스패치가 **하강 diff**가
되면서, 이 둘이 검증하던 전제(선행 `retractFrom` + 4-인자 힌트 + 인덱스
점유 체크)가 더 이상 설계가 아님. 통과 상태로 `done/`에 두면 **옛 모델을
"검증됨"으로 오독하게 되므로** 옮김. 새 정본은
`base/dispatch-core-plan.md`/`base/attribute-plan.md`.

**[2026-08-14 다섯 번째 세션 합류 → 2026-09-01 해소] `10`** — A 섹션이
폐기된 모델을 검증 중이라 여기 있었는데, Studio MCP 연결이 열리면서
"재작성해도 이 환경에서는 못 돌린다"는 전제가 사라졌다 — 현행 모델로
재작성 후 **같은 날 MCP로 완주(전 항목 PASS), `done/`로 이동**(상단 배너·
`done/` 표의 그 행, 결과는 `audit/spike10-full-run-2026-09-01.md`).

**[2026-08-21 신설 — 2026-08-29·2026-08-31에 해소됨]** `01`과 `05`가 이때
합류했었다 — 둘 다 같은 "설계가 바뀐" 유형(통과 상태로 `done/`에 두면 `01`은
구현이 안 하는 두 루프 순회를, `05`는 이제 접히는 중복 통지가 안 접힌다는
것을 "검증됨"으로 오독). **지금은 둘 다 여기 없다** — `05`는 2026-08-29에,
`01`은 2026-08-31에 각각 spec이 대체하며 폐기·`done/` 이동(아래 `done/` 표의
각 행이 소스).

**⭐ [2026-08-26, 8라운드 `H-122`/`H-123`] `11-modifier-illegal-value-error`가
합류했다** — 그 파일의 Store 생성자가 **eager `Source(v)` 모델**을 코드로
박제한 채 `done/`에서 "통과" 상태로 앉아 있었다. 명시적 초기화 확정
(2026-08-25) 이후 Store는 `Source`를 만들지 않으므로, 그대로 두면 옛 모델을
"검증됨"으로 오독하게 된다. 재작성 지침은 위 표의 그 행.

**⭐ [2026-08-26, 8라운드 `H-115`/`H-112`] `16`/`21` 재작성 때 넣을 것** —
`base/store-plan.md`의 최종형 실측 표가 `audit/types/type-store-index-keyof/`를
출처로 인용하는데 **그 폴더에 최종형 결합을 도는 파일이 없다**(대부분 철회된
재설계 대상). 재작성이 최종형(`Store<T> = T & {Of, Names, __reservedCheck}`,
필드가 `Source<T>`)과 **`CheckReservedKeys<keyof<T>>` 배선**을 같이 담으면
그 출처 문제가 닫힌다. 그 폴더의 `02`/`06`은 최종형에서도 유효한 측정이니
버리지 말 것. **그리고 `Store<<{}>>()`(무인자, `keyof<{}>`)를 대조군으로
반드시 넣을 것** — `/code-review high`(2026-08-26)가 지적한 미실측 자리다.
`H-83`이 무인자 생성을 유효하다고 확정했는데 `H-112`의 실측은 키가 있는 `T`로만
돌았고, `keyof<{}>`가 빈 유니온인지 에러인지에 따라 **무인자 Store 전체가
스퓨리어스 타입 에러**를 받을 수 있다.

**[2026-08-25] `16`과 `21`이 합류** — Store 재설계로 **검증 대상 자체가
폐기**됐다. `WrapStore`/`ProcessStoreType`로 결과 타입을 **합성**하는
접근이 사라졌다 — 지금은 **타입 함수를 안 쓰고** 타입 인자에 `Source<T>`를
직접 써서 평범한 레코드로 짓는다(`base/store-plan.md`). 같은 날
`index<>`/`keyof<>` + 팬텀 필드 안을 넣었다가 `typing-limits.md` §0 원칙에
따라 철회한 경위는 `archive/store-value-field-redesign-withdrawn.md`. 발단은 7라운드
`H-75`/`H-76` 실측이다 — 평평한 합성이면 `store.key:Compute(무주석
콜백)`이 깨지고, `type function`이 바깥 타입 별칭을 참조하지 못해 구조를
통째로 중복 작성해야 하며 메소드 self 파라미터가 불변이라 필드 하나만
어긋나도 대입이 실패한다. **`21`의 검증 대상(미선언 키는 타입 에러)은
그대로 유효**하고 새 모양에서도 성립함이 확인됐다.

**[2026-08-21 후속] `22`도 같은 이유로 합류** — `Brand`가 **인스턴스
브랜드**로 전면 재작성되면서(`base/brand-plan.md`) 이 스파이크가 직접 구현해
쓰는 `Brand.set`/`Brand.get`/`XxxTag`가 **역전된 옛 API**가 됐다
(`archive/brand-shared-registry-reversed.md`). **검증 대상 자체는 그대로
유효하다** — `isPreRef`/`isPostRef`가 서로 배타적 형제이고 둘 다 `isRef`엔
`true`라는 포함 관계는 재작성 후에도 안 바뀌었다. 옮기는 이유는 결론이
틀려서가 아니라, 통과 상태로 `done/`에 두면 **구현자가 그 파일의 `Brand`
구현을 참고 모델로 오독**하기 때문이다.

| 파일 | 상태 | 무엇을 고쳐야 하나 |
|---|---|---|
| `16-type-store-key-typefunction.luau` | 옛 접근 기준으로는 ✅ 통과였음 | **[2026-08-25] 검증 대상이 폐기됨** — `WrapStore`/`ProcessStoreType` 합성 자체가 사라졌다. **재작성 지침**: 타입 함수 없는 평범한 레코드 모양(`base/store-plan.md`의 "`store.key` 레코드 필드 타이핑" 절)을 검증하고, 음성 대조군에 **예약 키 충돌**(`CheckReservedKeys<keyof<T>>`가 `types.never`로 무너뜨리는지 — **[2026-08-26 `H-112`]** 인자가 `T`가 아니라 `keyof<T>`다)과 **없는 키 접근**을 포함할 것 |
| `21-type-store-undeclared-key-rejected.luau` | 옛 접근 기준으로는 ✅ 통과였음 | `16`의 `ProcessStoreType`을 재사용하므로 같이 낡음. **검증 대상(미선언 키가 타입 에러)은 그대로 유효**하다 — 새 `Store<T>` 선언으로 바꿔 쓰기만 하면 된다(`store:Of("nope")`이 거부되는 것도 같이 넣을 것) |

## ⚪ `not-run/` — 이 환경에서 못 돌림

**[2026-08-14 다섯 번째 세션] 스파이크는 0건** — 유일했던 `10`이
`rewrite-required/`로 갔음(**[2026-09-01]** 이후 재작성·완주돼 지금은
`done/`). 남은 건 헬퍼 하나뿐. **[2026-09-01] Studio MCP 연결이 열려서
"이 환경에서 못 돌림"이라는 이 폴더의 전제 자체가 약해졌다** — Studio
전용 스파이크도 이제 `execute_luau`로 에이전트가 직접 돌릴 수 있다
(`10` 완주가 첫 사례, GC 대기는 청크 분할로).

| 파일 | 이유 |
|---|---|
| `gc-trigger-helper.server.luau` | 스파이크가 아니라 **헬퍼** — Studio에 `collectgarbage()`가 없어서 GC를 강제 트리거하는 기법. `10`을 돌릴 때 같이 씀(2026-09-01 완주 실측에서 실사용 — 매 대기 2~3 epoch에 끝남) |

## ✅ `done/` — 통과 or 판정 끝

(개수는 위 표와 폴더가 소스 — 여기서 다시 세지 않는다.)

**[2026-09-06 기준] 지금 `done/`에 있는 런타임(비타입) 스파이크는
`01`/`02`/`03`/`04`/`05`/`06`/`07`/`10`/`11`/`17`/`18`/`19`/`20`/`22`**(`10`은 Studio
전용 — 2026-09-01 MCP 완주로 합류, `11`/`19`/`22`는 2026-09-06 폐기 합류) — `11`은 2026-08-26에
`rewrite-required/`로 나갔고(위 표), `01`/`03`/`04`/`05`/`11`/`19`/`22`는 "통과"가 아니라
spec 대체 폐기 상태다(각 행 참고 — `03`은 통과로 들어와 있다가 2026-09-01에
폐기로 판정), 나머지는 전원 통과(crash 0 / FAIL 0). 나머지는 타입
스파이크다.
**[2026-08-21] `22`는 여기서 빠졌다** — `Brand` 인스턴스 브랜드 재작성으로
파일이 쓰는 `Brand.set`/`Brand.get`이 옛 API가 되어 `rewrite-required/`로
이동(검증 대상 자체는 유효, 위 표의 재작성 지침 참고).
**[2026-08-21 정정]** 여기 "런타임 12개"라고 적혀 있었는데, 그 산술이 이미
`rewrite-required/`로 나간 `04`/`10`/`19`까지 포함한 옛 총계에서 이어져 온
것이라 실제와 안 맞았다(두 번째 `/code-review high` 발견). — **[열네 번째 세션] `04`/`19`는
검증 대상 설계가 바뀌어 `rewrite-required/`로 이동했고, [2026-08-19]
`05`는 현행 모델로 재작성해 잠시 돌아왔다가 **[2026-08-21] 소스 에포크
채택으로 다시 나갔으며**, 신규 `22`(구 `13` 런타임 절반, PostRef까지
확장)가 합류**:

| 파일 | 확인된 것 |
|---|---|
| `27-error-walker-o2-codegen-coroutine.luau` | ✅ **[2026-09-01 신설, `H-250` (a) — 루트에서 4플래그 조합(기본/`-O2`/`--codegen`/둘 다) 전부 실측 ALL PASS]** quad-error 워커의 미실측 전제 둘을 닫음. **발견 하나**: `-O2`는 **로컬 직접 호출** 태그 함수를 인라인해 태그가 안 보이고 raise 자리 폴백이 발화한다(섹션 1이 양쪽 결과를 관측·출력). 단 quad의 태그 함수는 전부 **테이블 경유 호출**(`q.Dispatch.*`/`h.process`/`quad.bindLifetime`/ns.error* 자신)이라 인라이너가 callee를 못 풀고 — 섹션 2·3이 그 모양은 전 플래그에서 태그가 보임을 단언. **⇒ 부하 지지 규칙: 태그는 테이블 경유로 호출되는 함수에만**(`quad-error` 헤더·`architecture.md` error 계약 절에 명문화). 코루틴은 문서 예상 그대로 — 안쪽 스택 태그는 정상, 리주머 쪽 태그는 안 보여 raise 자리 폴백(섹션 4). 스파이크는 실물 `quad-error`를 require(무의존이라 가능), 기대 라인은 `debug.info` 동적 캡처(하드코딩 없음 — 처음 하드코딩 버전이 편집마다 깨졌다). **주의: 계측이 대상을 교란한다** — 관측 함수 몸통에 `debug.info`를 넣거나 함수를 pcall에 값으로 넘기면 인라이닝이 사라져 관측 불능(파일 주석에 박제) |
| `26-type-apply-object-factory-overload.luau` (타입체크 전용) | ✅ **[2026-08-29 M2 단위 4]** `state:Apply(factory)`의 파라미터 타입은 **교집합 오버로드**(함수 팩토리 제네릭 `U` / `__apply` 객체 `any` 반환) — 유니온 하나는 필드가 더 있는 객체(`Blocker`)를 못 받는다. 기대 진단 2건(음성 대조군)만 — 근거: `archive/v2-initial-implementation/m2-implementation-round11.md` `H-179`, `quad-types/src/init.luau` `State<T>.Apply` |
| `04-dispatch-chain-retractFrom.luau` | **[2026-08-31 폐기 → `done/`로 이동, 재작성 안 함 — `H-215` (a) 사용자 확정]** M3 단위 1의 `quad-base/test/spec.dispatch.luau`(12절)가 재작성 지침의 검증 대상 — 하강 diff (A)/(B), 3-인자 `retractFrom`, 각 레벨이 자기 값을 받는 것, `SetStrong` 순서 음성 대조군 — 을 실제 구현에 대고 실측한다. **잔여 몫 하나**(실제 `StoreBind` 경유 재귀 재발행 경로 — spec은 로컬 wrapping 핸들러 근사)는 `ROADMAP.md` M4의 mock 테스트 항목이 명시적으로 진다. 파일은 역사로만 남김. 아래는 폐기 전 상태: 옛 모델(핸들러 identity 추적) 기준 ✅ 통과였고 하강 diff 확정으로 재작성 대기였음 |
| `01-two-pass-array-hash-order.luau` | **[2026-08-31 폐기 → `done/`로 이동, 재작성 안 함]** M3 단위 1의 `quad-base/test/spec.drive.luau` 1번이 재작성이 물어야 했던 그 질문 — **일반화 `for` 한 번**이 배열 파트 전체를 해시보다 먼저, 배열 안은 index 순서로 주는가(`F-4-1`) — 를 실제 `Dispatch.drive`에 대고 상시 회귀로 실측한다(round12 brief §6, 사용자 승인). 파일은 역사로만 남긴다. 아래는 폐기 전 상태: 숫자 `for` + 일반화 `for` **두 루프** 버전이라 옛 형태 기준으로는 ✅ 통과였으나, 구현이 단일 일반화 `for`로 정정되며(`base/dispatch-core-plan.md` "props 순회 순서" 절) 언어 동작 자체를 묻도록 재작성 대기였음 |
| `05-store-state-diamond-propagation.luau` | **[2026-08-29 폐기 → `done/`로 이동, 재작성 안 함]** M2 단위 2·3의 `quad-base/test/spec.state.luau` 3번(다이아몬드에서 두 번째 도착이 규칙 3으로 접힘, 조인 1회 계산)·`spec.effect.luau` 3번(Effect도 1회)이 실제 구현에서 같은 것을 고정한다 — 이 스파이크가 물으려던 "변경당 1회"의 답. 아래는 폐기 전 상태: 2026-08-19 재작성분은 그 시점 모델 기준 ✅ 통과였음 — 근거: **[2026-08-21] 모델이 또 바뀌었다** — 소스 에포크 비교 채택(`base/state-epoch-plan.md`)으로 다이아몬드에서 **두 번째 통지가 접힌다**. 그래서 이 스파이크의 핵심 assert("`:Get()`을 안 부르는 Observer가 변경당 경로 수(2)만큼 운다")가 **정반대**가 됐다 — 이제 **변경당 1회**여야 한다. **살릴 것**: `invalid` 기반 dedup이면 두 번째 변경부터 침묵하는 것을 잡는 음성 대조군(그 금지는 지금도 유효). **새로 넣을 것**: DFS 도중 `Get()`이 섞인 값을 캐시하던 glitch가 에포크로 사라지는지(그 문서 §1의 시나리오) |
| `15-type-compute-trailing-deps-typepack.luau` | **[2026-08-28 폐기 → `done/`로 이동, 재작성 안 함]** M2 단위 2가 실제 `quad-types` 선언에서 타입팩 형태를 실측해 기각했다(`archive/v2-initial-implementation/m2-implementation-round11.md` `H-176`: strict에서 콜백 dep 추론이 깨져 정상 호출까지 막힘 → deps 자리 `...any`). 이 스파이크가 물으려던 (B)의 답이 나왔으므로 파일은 역사로만 `done/`에 남긴다. 아래는 폐기 전 상태: **파싱 실패**(SyntaxError) — 근거: 음성 대조군의 타입 표기가 `TypeError`가 아니라 `SyntaxError`로 걸려 **파일 전체가 아무것도 검증 못 함** — 대조군을 별도 파일/블록으로 격리 |
| `02-none-sentinel-vs-nil-holes` | `nil` 소진 시 `#t` 50→49로 무너짐 / `None`은 항상 50. 반대로 **당시의** Ref 콜백 배열은 `None` 쓰면 죽은 슬롯 1000개 잔존 — **두 배열의 규칙이 서로 반대여야 함**이 정량 확인. **[2026-08-24]** 그 대비의 한쪽(Ref 콜백)은 6라운드 `H-7`로 **해시맵 셋**이 되어 사라졌지만, 이 스파이크가 실제로 확인한 것(**일반 Lua 테이블에서 `nil` 구멍과 `None` 채움의 거동 차이**)은 그대로 유효하다 — `sourceList`/`flattened`처럼 순서가 중요한 배열이 여전히 그 결론 위에 선다 |
| `03-recursive-store-bind-dispatch` | StoreBind 재귀 재-dispatch, `None`→`nil` 흐름, 무한재귀 없이 종료. **[2026-09-01 폐기 확정 — round13 §0 Q4 (a) 사용자 확정]** M4의 `quad-base/test/spec.statehandler.luau`(**[2026-10-02 Q175]** 옛 `spec.storebind.luau`)가 같은 질문(재귀 종료·`None→nil` 핸드오프·우선순위 스캔)을 **실제 `StoreBind` 구현**에 대고 상시 회귀로 실측한다(5절 — 배열 자리에서 부기 반응형 이동까지) — `01`/`04`/`05`와 같은 폐기 근거 구조. 파일은 역사로만 남김. 폐기 전 상태: ✅ 통과(격리 근사 — 2026-08-31 메모가 "M4 구현 시점에 판정"으로 예약해뒀던 것) |
| `06-component-boundary-nil-hole-props` | `or None` 없으면 앞쪽 nil-hole로 슬롯 소실, 관용구 쓰면 항상 보존 |
| `10-roblox-studio-checks.server.luau` (Studio 전용) | ✅ **[2026-09-01 A 섹션 현행 모델 재작성 + Studio MCP 완주 — 전 항목 PASS]** `audit/gcconn-trick-verification.md`의 "아직 확인 안 된 것" 전량 해소: `canBound` 게이트 3케이스(살아있으면 error / unbind 후 통과 / **Destroy 후 다른 inst 재바인드 통과**), BindData 복사 gcconn 단독 판정, Destroy+GC 후 weak 릴레이션 자기 정리·value 수거, **userdata 동일성**(claim은 고정·재조회 rawequal, **무claim은 트리에 살아있어도 1사이클에 수거 — `nativeClaim` 전제 실증**), Instance weak key 동작, B) Attribute Instance 참조는 **`InstanceHandle` 언랩 경유**(⭐ 발견 — 미문서화 Studio Beta, `:Get()`/`:Wait()`/`.new`, Destroy 후에도 핸들 잔존), C) CollectionService 왕복 + Destroy 시 태그 엔진 정리. 결과 전문은 `audit/spike10-full-run-2026-09-01.md` |
| `07-relate-weak-table-gc` | **연쇄 GC 확정**(아래 별도 절) — GC-native 아키텍처의 핵심 전제 |
| `17-modifier-index-tableclone-chaining` | 제네릭 `__index` + `table.clone` 체이닝, 메타테이블 참조 공유, 형제 분기 무오염 |
| `18-relate-mutual-cycle-gc` | **두 `Relate` 상호 순환은 실제로 GC 안 됨**(아래 별도 절) |
| `20-slot-splice-index-arithmetic` | `Splice` 산술 11개 경계 케이스 전부 참조 구현과 일치 |

**타입 스파이크 중 판정이 끝나 더 할 일 없는 것**:

| 파일 | 판정 |
|---|---|
| `08-type-source-satisfies-state` | ✅ 핵심 질문(Source⊇State 구조적 서브타이핑) 통과. 잔여 케이스(자기 이름을 다른 인자로 재귀 참조)는 **[2026-08-13 13차 세션] Luau 현 한계로 확정** — quad가 풀 대상 아님, `base/typing-limits.md` 1번 |
| `09-type-modifier-overridden-subtype` | ✅ 통과 — 문서가 우려한 `FrameModifier`↔`GuiObjectModifier` 서브타입 깨짐이 그대로 재현, fallback(`any`)은 정상 |
| `12-type-attribute-generic-key-narrowing` | ❌지만 **설계 영향 없음** — 제네릭 키 narrowing이 안 되는 건 `attribute-plan.md`가 이미 fallback으로 예비해둔 결과(타입 패밀리가 유일하게 믿을 경로). **[2026-08-24 `H-54`] 단 스파이크 자신의 주석이 실제 결과와 어긋난다** — *"이건 당연히 통과해야 함"*이라 적어둔 동질 대조군(line 41-43)이 실제로는 에러를 낸다(`AttributeKey<T>(name)`이 문맥에서 `T`를 못 추론해 `unknown`으로 남음). 오히려 "왜 진짜 테스트 대상이 조용히 통과하는지(= narrowing이 아예 안 일어남)"를 설명해주는 정합적 결과라 **이 총론은 그대로 유효**하고, 근거 라인만 다르다 — 재작성 시 참고 |
| `11-modifier-illegal-value-error.luau` | **[2026-09-06 폐기 → `done/`로 이동, 재작성 안 함 — 사용자 확정]** M7 단위 ①의 `quad-base/test/spec.modifier.luau`(핸들러 계층 값 즉시 error·`isModifier` 가드의 `Source` 생성자 자리)와 `spec.source`/`spec.store`(`defaults` 화이트리스트)가 재작성 지침의 검증 대상을 실물에 대고 상시 회귀로 실측한다. 파일은 역사로만 남김. 아래는 폐기 전 상태: 옛 eager `Source(v)` Store 모델을 박제한 채 재작성 대기였음(`H-122`/`H-123`) |
| `19-ownership-refcount-relate-patterns.luau` | **[2026-09-06 폐기 → `done/`로 이동, 재작성 안 함]** 세 섹션 전부 실물 spec이 상시 회귀로 대체한다 — A(Tag 참조 카운트) `spec.tag` 4·6절, B(Attribute 이름 소유권 — 그룹 전용 키 + `AttributeKeyHandler` 이름 claim, 음성 "그룹↔직접 쓰기"·"그룹↔그룹 같은 이름"·위치 이중 배치) `spec.attribute` 6·7절, C(Slot `claimOwner`/`claimOwnerAt`) `spec.slot` 16·22·23절. 파일은 역사로만 남김. 아래는 폐기 전 상태: A/C ✅ 유효, B 섹션이 낡음(공개 `AttributeKey(name)` + 인덱스 1 점유 체크가 폐기됨 — 0-Z 확정 내용으로 재작성 대기였음) |
| `22-runtime-ref-preref-postref-brand.luau` | **[2026-09-06 폐기 → `done/`로 이동, 재작성 안 함]** M8 단위 ①의 `quad-base/test/spec.preref.luau` 1절이 재작성 지침의 검증 대상 전부 — `isPreRef`/`isPostRef` 배타, 둘 다 `isRef`엔 `true`, 다중 태깅(`isEpoch`까지) — 를 실제 `Brand.luau` 인스턴스 브랜드에 대고 상시 회귀로 실측한다(`spec.refhandlers`가 leaf 핸들러 흉내가 아니라 실물 `RefLeafHandler`의 삼분을 고정). 파일은 역사로만 남김. 아래는 폐기 전 상태: 옛 `Brand.set`/`Brand.get` API 기준 ✅ 통과였고 인스턴스 브랜드 재작성으로 재작성 대기였음 |
| `13-type-ref-preref-subtype` | **[2026-08-19 재작성]** ✅ 통과 — `PreRef<T>`/`PostRef<T>` 둘 다 `Ref<T>`를 구조적으로 만족(음성 대조군도 정확히 에러). 런타임 B섹션은 `22`로 분리(A의 더미 스텁이 B 실행을 막던 문제 해결) |
| `14-type-nilable-default-overload` | ⚠️ 부분 — 의도한 오용은 막지만 정상 nilable 사용례까지 막아 현 스케치로는 채택 불가. **설계 결정은 아직 필요 없음**(대안이 이미 UB 경고로 존재)이라 `review-required`가 아님 |
| `28-type-class-param-shared-generic` (타입체크 전용) | ✅ **[2026-09-02 신설, M5 단위 ② 착수 전 — claim-plan §9 요구]** `<Class>Param<E>` 공유 제네릭 메커니즘 통과 — 같은 Param을 `D.Frame`(E=NewChild)/`D.Mapper.Frame`(E=NewChild\|MapperDescriptor)이 공유하고 리턴만 다름, 기대 음성 3건만 정확히 발생(`Parent` 부재가 H-142의 타입판임을 겸증). 필드 유니언 구성은 자리표시자(round14 `H-298`이 정본화 대기) |
| `30-type-onchange-array-descriptor` (타입체크 전용) | ✅ **[2026-09-03 신설, `OnChange` 배열부 역전 착수 전 — 사용자 제안의 실현 경계]** `K & keyof<PropTypes>` + `index<PropTypes, K>` 팩토리 + 클래스별 디스크립터 유니언 `E` — 양성 클린(무주석 추론·`State<디스크립터>` 캐스트 경유·같은 이름 둘), NEG 4줄만 진단. 기각 형태 셋(제네릭 K 싱글톤 넓힘 / 큰 싱글톤 유니언 `K &` / 오버로드 교집합)은 파일 헤더가 기록. 실물 규모 회귀는 `spec.onchangetypes`(test.sh `LuauSubtypingIterationLimit`) |
| `31-type-union-subtyping-recursive-collision` (타입체크 전용) | ✅ **[2026-09-04 신설, M7 단위 ④ 착수 전 — 사용자 제안 스파이크의 격리판]** (Q1) 새 솔버 결함 — 재귀 함수 필드 + 유니언 멤버의 같은 이름 함수 필드 → 유니언 검사가 조용히 통과(그 줄은 의도적으로 NEG가 아님: 진단이 생기면 결함이 고쳐진 것), 나머지 조합은 정상 거부 / (Q2·Q3) `Apply` any 처방 뒤 클래스 태그 마커가 형제를 거부하고 상위·자기·무타입을 수용, `As<Desc>`·`As<<T>>()`·`Into<Class>`(self any) 성립 / (Q4) 교집합 Param은 키 있는 리터럴·`{}` 둘 다 거부. NEG 11줄. 실물 규모는 `spec.modifiertypes` + `audit/studio/m7-unit4-as-modifier-2026-09-04.md`, 규칙은 `typing-limits.md` 8.9절 |
| `33-type-tween-ctor-intersection-vs-setmetatable` (타입체크 전용) | ✅ **[2026-09-06 신설, M11 단위 ① — `H-324`]** A(`setmetatable<A, B>` + 제네릭 `__call`) 블록은 음성 둘이 **조용히 통과**(결함 재현), B(함수∩테이블 교집합)는 음성 셋이 정확히 에러 — 8.6절 조건부 예외의 근거, `done/` 직행 |
| `34-type-state-marker-covariance` (타입체크 전용) | ✅ **[2026-09-07 신설 — 마커 결정 실측]** 읽기 전용 팬텀 필드 마커는 T에 공변, 전체형 값은 폭 서브타이핑으로 든다(typing-limits 8.11). **이 행은 2026-09-07 밤 뒤늦게 추가 — 신설 당시 STATUS 갱신 누락** |
| `35-type-state-marker-pv-arms` (타입체크 전용) | ✅ **[2026-09-07 신설]** 생성 D 슬롯 유니언의 State 팔을 마커 하나로 — `State<m>`·`State<Tween<m>>`·정직한 `State<T | Tween<T>>` 전부 통과, 음성 유지(8.11). 위와 같이 뒤늦게 추가 |
| `36-type-tween-engine-fields-precise` (타입체크 전용) | ✅ **[2026-09-07 신설, `H-458`]** L-N1·N2·N3 정확히 셋, 양성 0 — defs로 실행(README 참고) |
| `32-type-ref-children-contravariant-marker` (타입체크 전용) | ✅ **[2026-09-04 신설, M8 단위 ③ 착수 전 — brief §0 Q3 (a)]** children 자리의 `Ref<T>`: 직접 멤버는 소형에선 거부되나 **실물 규모에선 다른 클래스 Ref가 통과**(8.9절 — 소형이 실물을 대표하지 못한 첫 사례, 실물 결과는 round18 `H-321`); 반공변 팬텀 마커 `{ read __quadRefAccepts: (Frame) -> () }`는 `Ref<Frame?>`·`Ref<GuiObject?>` 통과, `Ref<TextLabel?>`·`Ref<nil>` 거부(`<Self>` 제네릭 메소드 형에서). NEG 3줄 |
| `29-type-useprovider-extension-d` (타입체크 전용) | ✅ **[2026-09-02 신설, `H-305` (d′) 확정 실측의 승격판]** 백엔드 표면(`D`)을 `UseProvider` 확장 `Self & P`로 실으면 소비자까지 캐스트 0 풀 타입 — 프로바이더→플러그인 체이닝 2겹 뒤에도 D 커링·Mapper·base 메소드·CheckedQuad 본문 배선 전부 생존, **호출 인자 타입 위반까지 잡힘**(기대 음성 정확히 2건). 테이블∩테이블(거주)이라 H10-3 함수∩테이블(무거주)과 계열이 다름이 요지. 실물 31클래스 규모 축은 test.sh `LuauTarjanChildLimit`(typing-limits 8.5절) |
| `23-type-quadtypes-checkversion-addplugin` | **[2026-08-19 신규, 같은 날 후속으로 재작성]** ✅ 통과 — 실제 `quad-types`/`quad-base`/`type-version-check`로 `CheckedQuad<T, Pattern>`+`AddPlugin<Self,P>` 통합 검증. 재작성 과정에서 `type function`을 거친 값은 패스스루라도 이후 제네릭 self 체이닝이 조용히 깨진다는 새 Luau 함정 발견(`typing-limits.md` §6으로 승격), `export type function`/이중 꺾쇠 제네릭 인스턴스화 요구도 같이 실측 — 최종 설계(별도 가상 필드로 격리)는 양성/음성 경로 모두 클린 |

### 특별히 중요한 통과 3건

**`04` — 직전 감사가 찾은 버그가 음성 대조군으로 재현됨**(**[2026-08-31]**
파일은 폐기돼 `done/`에 있음(`H-215` (a)) — 아래 관측 자체는 새 모델에서도
유효하고, 같은 음성 대조가 `spec.dispatch.luau` 6번에 상시 회귀로 산다)

| 관측 지점 | 정상(수정본) | 대조군(버그) |
|---|---|---|
| 최초 마운트 후 체인 깊이 | **3** | **1** |
| 재발행 후 옛 store 구독 | 0 (끊김) | 1 (안 끊김) |
| 죽은 store를 건드리면 | 값 유지 | **`STALE`로 덮어써짐** |

`chains:SetStrong`을 `handler.process` 뒤에 두면 하위 retractor가 통째로
유실되고, 결국 **버려진 store가 나중에 UI를 덮어쓰는** 데까지 감.

**`07` — GC-native 아키텍처의 핵심 전제**
```
inst 5개만 살린 상태 → 살아남은 payload 5 / 엔트리 5   (기대치 일치)
모든 참조를 놓은 뒤   → 살아남은 payload 0 / 엔트리 0   (기대치 일치)
```
`bindLifetime`으로 매달아둔 자원이 `inst`와 함께 연쇄 소멸함이 확인됨.
(이 스파이크는 원래 sanity check만 하고 있어서 이번에 보강한 것 — 파일이
스스로 적어둔 "weak table 엔트리를 셀 방법 없음"이라는 전제가 틀렸음.)

**`18` — `relate-plan.md`의 상호 순환 경고**
```
상호 강참조 순환:        inst=true,  value=true   (GC 못 풂)
한쪽을 weak-value로 낮춤: inst=false, value=false  (풀림)
```
추측이 아니라 **실제로 GC가 안 됨** — `Slot`의 두-`Relate` 수정이 필수
조치였음이 입증.


## 🔵 만들어야 할 스파이크 — 아직 파일이 없음 (2026-08-21 신설)

폴더가 곧 상태인 이 문서에서 **"아직 파일조차 없는 실측 항목"**은 어느
폴더로도 표현되지 않아 그냥 잊혔다. 실제로 QA 4라운드 followup(H-7)이
"실측으로 남은 것"의 소스로 이 문서를 지목했는데 여기 항목이 없었다.
앞으로 이 절이 그 소스다 — 파일을 만들면 `not-run/` 또는 실행 결과에 따라
해당 폴더로 옮기고 여기서 지운다.

| 검증할 것 | 왜 | 출처 |
|---|---|---|
| ~~`table.insert`가 배열 중간의 구멍을 재사용하는가~~ **[2026-08-24 폐기]** | **전제 자체가 없어졌다** — 6라운드 `H-7`로 `Ref.Callbacks`가 배열에서 `{[callback\|thread] = true}` **해시맵 셋**으로 바뀌었고, 해시맵엔 border 개념도 구멍도 없다(`base/ref-plan.md`). 이 스파이크는 만들지 말 것 | QA 4라운드 `R-11`(폐기), 6라운드 `H-7` |
| 중간 State가 `_hold`(하류 → 상류 강함) 불변식으로 실제로 살아남는가 | **[2026-08-28 닫힘 — `quad-base/test/spec.state.luau` 11번이 양성(체인 생존)·음성(하류를 놓으면 수거) 둘 다 실측]** 아래는 닫히기 전 서술: **[2026-08-25] 설계는 확정됐다** — 각 파생 노드가 자기 상류를 `_hold`로 강하게 든다(사용자 확정). 남은 건 실측뿐이고 **M2 착수 게이트는 아니다**(`question.md` 최우선 절에서 내려감). 음성 대조군으로 "`_hold` 없이 짜면 중간 노드가 수거돼 전파가 끊긴다"까지 볼 것 | `base/source-state-plan.md`의 "해소됨 — 중간 State는 `_hold`로 살아남는다" 절 |
| `Relate` 값/내부 키가 바깥 키를 되참조하면 새는가 | **[2026-08-25 신설, 7라운드 `H-71`/`H-77`]** `done/07`은 **안전한 모양만** 봤는데 여러 문서가 그걸 "GC-native 아키텍처의 핵심 전제 검증"으로 인용한다. 실제로는 (a) `SetStrong`의 **값**이 되참조하면 100% 새고, (b) **내부 키**가 되참조하면 `SetStrong`/`SetWeak` **둘 다** 샌다. `07`에 음성 대조군으로 추가할 것 | `base/relate-plan.md`의 "위험한 패턴" 절 슬롯 표 |
| **[2026-08-26 신설, 8라운드 `H-112`]** `CheckedQuad<T, Pattern>`이 M2 표면 추가 후에도 사는가 | **[2026-08-29 닫힘]** M2 단위 넷(`Quad`에 `Source`/`Store`/`Effect`/`Blocker`/생명주기/`is*` 추가) 뒤 `done/23`을 다시 돌림 — `luau-analyze` 진단은 음성 대조군(`"9.9.9" does not match "0.0.0"`) 하나뿐, 통과. 아래는 닫히기 전 서술: 8라운드에 **한 번 실측해 통과**했지만(배선이 격리형이라 `Quad`에 `Source` 필드를 더해도 클린), 실제 M2 반영 뒤 `Quad` 타입의 선언 스타일이 정해지면 다시 봐야 한다. `23`(`done/`에서 **통과** 상태)이 `CheckedQuad`를 쓰므로 그걸 다시 돌리는 배치. **[2026-08-26 정정, `/code-review high`]** 여기 한때 "`rewrite-required/23`의 재작성과 같은 배치"라고 적었는데 **`rewrite-required/`에 `23`은 없다** — 일어나지 않을 재작성에 실측을 매달아 고아가 될 뻔했다 | `ROADMAP.md` M2의 `H-80` 체크박스, 8라운드 `H-112` |
| `Visible = false`인 GuiObject의 `AbsoluteSize`/`AbsolutePosition`이 갱신되는가 | `quad-roblox-fastscroll` 설계의 선행 실측. **Studio 필요** — 만들면 `not-run/`행 | `research/fastscroll-plan.md` |
