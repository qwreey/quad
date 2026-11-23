# quad base·roblox 층 전체 범위 감사 보고 (HEAD c7114a50, 격리 worktree)

## 1. 요약

게이트는 깨끗하다. worktree에 `luau_packages`가 없어 처음 `test.sh`가 rojo 단계에서 exit 1이었고, `rm -f .relink-manifest; mise exec -- pesde install` 뒤 다시 돌려 **exit 0**(스펙 64 파일, `/tmp/a8310-test-baseline.log`). `doc-check.py` ERROR 0(WARN 422 — 기존 부채), `type-surface-check.py` 0건, `error-codes.py check` 0 errors, `gen-d.py check` up to date.

다섯 각도 모두 돌았다. 메인이 직접 한 것은 각도 2(타입 표면 — quad-types·quad-roblox-types 전문 읽기, 마커 프로브 둘, H-300 런타임 필드 전수 grep)와 각도 4의 `architecture.md`·`typing-limits.md`·`surface-plan.md`, 자식 여섯(전부 opus)이 각도 1(quad-base / quad-roblox), 3(reference / how-to·getting-started), 4(나머지 base), 5(quad-base 스펙·에러 번호 전수)를 맡았다. 자식 발견 중 아래에 올린 것은 **전부 메인이 프로브를 다시 돌리거나 인용 줄을 직접 열어 확인했다**(확인 못 한 것은 그렇게 표시).

심각도별: **런타임 결함 2**(둘 다 실행 재현, 조건은 드묾) / **타입 구멍·타입 캐비엇 4** / **문서 불일치 약 25** / **정리 약 15** / **테스트 공백** 목록 하나(에러 번호 208개 중 138개가 스펙에 번호로 안 나옴, 마커 타입 음성 게이트 0).

미완(각 자식의 보고 그대로): quad-base 쪽은 `Slot/types.luau` 외 전부 읽음, 단 `effect-plan`·`dispatch-core-plan`·`ref-plan`과의 줄 단위 대조는 안 함. quad-roblox 쪽은 소스 전부 읽음, `dispatch-core-plan.md` 통독 안 함, 엔진 실물 타이밍은 mock 한계. reference는 36파일 기계 대조(시그니처·에러 문구·앵커 840개) 전수 + 10여 장 정독, core/01·02·04·05·06·09·10·11, sugar/01·04·05·06, roblox/04, extend/01·02는 기계 대조만. how-to·getting-started는 전부 grep 스윕 + 12장 정독, 시작하기 00·02~06·09·10·16~21, how-to 04, overview는 grep만. base는 36문서 중 24문서를 절 단위로 대조했고 `source-state-plan`·`dispatch-core-plan`·`slot-plan`의 긴 의사코드 구간(수천 줄)은 "의사코드 ↔ 코드 순서 차이"를 검사하지 못했다 — 아래 런타임 결함 1이 바로 그 종류라 남은 구간에 같은 것이 더 있을 수 있다.

## 2. 발견 (심각한 것부터)

### 런타임 결함

**R1. `Slot:Replace`가 옛 요소의 Length 관찰자를 풀지 않고 정리해 VM 에러가 난다.** `quad-base/src/Slot/Raw.luau:248-303`의 `rawReplace`는 형제 셋(`rawRemove`·`rawUnmount`·`rawDetach`, 200·216·235행)과 달리 첫 줄에 `unbindObserverAt(bk, index)`가 없고 254행에서 `bk.indexOfElement[oldElement] = nil`부터 지운다. 옛 요소가 Slot이고 그것을 파괴하는 동안 요소 Instance의 `Destroying` 정리 코드가 아직 안 죽은 중첩 Slot에 `Add`하면(중첩 Slot은 `_materializing`이 아직 안 올라가 통과), 옛 Slot의 `Length`가 움직이면서 남은 관찰자가 `gatedRecompute`를 돌리고 `Bookkeeping.luau:312`에서 `math.min(number, nil)`로 번호 없는 VM 에러가 난다. 근거(실행, 메인 재실행): `luau .scratch-audit/base-runtime/replace_observer.luau` → `Remove true nil` / `Replace false ./quad-base/src/Bookkeeping.luau:312: invalid argument #2 to 'min' (number expected, got nil)`. 심각도 런타임 결함(조건 드묾). 갈래: 문서가 답을 가진 고칠 거리에 가깝다 — 기존 헬퍼 한 줄로 형제와 맞추는 일이지 새 메커니즘이 아니다. 다만 정본 의사코드 `.claude/base/slot-plan.md:3266`의 `rawReplace`에도 그 줄이 없어서 코드·정본을 같은 커밋에서 고쳐야 하므로 사용자 확인 권장. 기각 이력 grep(`archive/`·`session-summary.md`) 없음. 처방 후보: 254행 앞에 `unbindObserverAt(bk, index)` — 뒤쪽 `setLength`/`attachSlot`이 같은 자리에 다시 묶으므로 이중 해제 문제 없음.

**R2. quad-base 사본 둘에 같은 quad-roblox 사본을 설치하면 둘째 사본의 `q.Out`이 자기 Source를 거부한다.** `quad-roblox/src/Handlers/OnChange.luau:89-98`(`makeOut`)의 `isSource`·`isState`가 모듈 수준 변수라 122-126행 `install`에서 처음 설치한 quad의 것으로 한 번 굳는다. 브랜드는 quad-base 사본마다 따로라(`docs/reference/core/11-predicates.md:77`), 둘째 사본으로 만든 `qb`에서 `qb.Out "TextBox" "Text" (qb.Source("x"))`가 `Quad0224 … (got table)`로 죽는다 — 사용자가 사본을 섞지 않았는데도. `Surface/Runtime.luau:104-105` 주석은 이 구성을 지원 경로처럼 서술한다("a second quad-base copy installed under another quad keeps the blame on the user's line"). 근거(실행, 메인 재실행): `luau .scratch-audit/roblox-runtime/probe-out-two-copies.luau` → `qa.Out(qa.Source) true`, `qb.Out(qb.Source) false Quad0224`, 음성 대조 `qa.Out(5)`는 예상대로 거부. 심각도 런타임 결함(드문 구성). 갈래: **사용자 결정 필요** — 이 구성이 지원 범위인지부터. (가) "quad-roblox 사본 하나는 quad-base 사본 하나에만"을 문서화하고 Runtime 주석을 고치거나, (나) 판정 함수를 설치된 quad별로 두는 새 장치. 기각 이력 grep("quad-base copy"·"사본") 없음.

### 타입 구멍 · 타입 캐비엇

**T1. `q.Marker.toSource(fullSource)`는 T 추론이 안 된다 — `toState`·`toRef*`는 된다.** `quad-types/src/init.luau:843`의 `toSource: <T>(m: SourceMarker<T>) -> Source<T>`에 전체형 `Source<number>` 변수를 넘기면 `No valid instantiation could be inferred for generic type parameter T`. `SourceMarker<number>` 타입의 props 필드(킷 모양)에서는 추론되고, `<<number>>` 명시도 통과하며, 같은 자리에 `toState(src)`·`toRef(ref)`·`toRefOut(ref)`·`toRefIn(ref)`는 전체형 값으로도 추론된다. 근거(실행, 메인): `.scratch-audit/parent/marker-probe2.luau` 14·15행 에러, 16·19·20·26·30~32행 통과, 음성 대조 38·44행 잡힘. 8.41이 "일부 꼴에서 추론이 안 돼 `<<T>>`가 필요"라고 적었지만 이 꼴(캐노니컬한 `toSource` 호출)은 명시돼 있지 않고, 8.42 4번은 Ref 쪽만 "전체 Ref에도 자연스럽다"고 적는다. 심각도 타입 캐비엇. 갈래: 문서가 답을 가진 고칠 거리(캐비엇 한 줄 — `typing-limits.md` 8.41, `docs/reference/core/03-state.md` toSource 절). 원인은 `__quadSourceValue` 읽기·쓰기 팬텀의 불변 대조로 추정하나 좁히지 않았다 — 타입 모양을 바꾸는 처방은 **사용자 결정 필요**.

**T2. how-to 05가 권한 `Modifier<TextButton>`을 props 옵셔널 자리에 쓰면 형제 클래스가 통과하는데 캐비엇이 없다.** `docs/how-to/05-theme-and-dynamic-styling.md:211-215`는 "setter를 불러야 하면 `Modifier<TextButton>`으로 받으세요"라고 권하고, props 문맥이라 옵셔널로 쓰게 된다. 8.26 구멍이 그대로 열린다. 근거(실행, 메인 재실행): `.scratch-audit/docs-guides/p_modhole.luau` 13행(`RobloxModule.Modifier<TextButton>?`에 `q.Modifier "TextLabel" ()`) 진단 없음, 14행 비옵셔널은 거부. how-to 01 §4 caution은 덮지만 05에는 없다. 심각도 타입 구멍(8.26 계열, 문서 캐비엇 누락). 갈래: 고칠 거리(캐비엇 한 줄 또는 how-to 01 §4 링크).

**T3. how-to 05의 본보기 `token()`에 반환 주석이 없어 토큰이 전부 무검사다.** `docs/how-to/05-theme-and-dynamic-styling.md:98-106`. 근거(실행, 메인 재실행): `p_howto05.luau` 137행 `Text = Theme.Tokens.Accent`(Color3 토큰을 Text에) 진단 없음(음성 대조 135·136행은 잡힘); `local function token(key: string): q.State<Color3>`로 주석하면 잡힌다. how-to 10:259·시작하기 04:44는 `q.Animate` 결과의 같은 구멍을 적어 두었는데 05 본보기는 그 원칙을 따르지 않는다. 심각도 타입 구멍(문서 예제). 갈래: 고칠 거리(반환 주석 하나).

**T4. 입력 마커(StateMarker/SourceMarker/RefIn·RefOut·RefMarker/SlotMarker)와 `q.Marker.*`의 타입 음성을 고정하는 게이트가 없다.** 레포에서 타입 음성을 게이트로 거는 곳은 `quad-roblox-types/test/surface/cases.luau`(`scripts/surface-gate.py`) 하나뿐인데 거기엔 `Ref`·`Marker`·`Slot`·`Debounce` 관련 줄이 0개다(메인 grep). quad-roblox `spec.*types.luau` 일곱은 머리에서 "양성만"이라 밝히고, `luau-test/done/34`·`35`는 마커 **모형**이지 실제 quad-types 정의를 import하지 않는다(자식 test-gaps 확인, 메인은 cases.luau 쪽만 직접 확인). 그래서 8.41(SourceMarker 불변)·8.42(Ref 변성 셋, 옵셔널 자리 닫힘)의 전부가 회귀 감시 없이 돈다. 메인 프로브 `.scratch-audit/parent/marker-probe.luau`에서 그 의미론은 지금 전부 성립한다(NEG 26줄 전부 진단, 음성 대조 포함 — 상세는 파일 주석). 심각도 테스트 공백 상. 갈래: 고칠 거리 — cases.luau에 NEG 줄을 더하는 것은 기존 게이트의 확장이라 새 메커니즘이 아니다(quad-types만 쓰는 음성은 엔진 무관 fixture를 하나 더 두는 쪽이 자연스러운데, 그 파일 위치·게이트 분리는 사용자 판단).

### 문서 불일치 — 정본·레퍼런스가 코드와 다른 곳

**D1. `architecture.md` 소스 트리가 2026-11-05 타입 패키지 분리 전 상태다.** 199행 이하 트리는 `quad-roblox/src/` 아래에 `types.luau`, `Surface/init.luau`(타입 함수), `Surface/Data.luau`를 두는데 셋 다 지금은 `quad-roblox-types/src/`에 있고, 실제 `quad-roblox/src/Surface/`에는 `Runtime.luau`·`Superclass.luau`뿐이다. `Superclass.luau`와 `quad-base/src/ModuleIdentity.luau`는 트리에 없고(후자는 174행 산문에만), `quad-roblox-types/`는 한 줄(170행)뿐이다. `doc-check.py`는 이름 폴백이라 못 잡는다(H-453과 같은 꼴). 근거: 메인이 트리와 `find` 결과를 대조. 갈래: 고칠 거리.

**D2. `surface-plan.md`가 `Superclass` 표를 `Data.luau`에 있다고 적는다.** 35행("… 런타임 `Superclass` 표")·85행("`Data.Superclass` 전부 등록"), `scripts/gen-d.py:11-12` docstring도 같다. 실제 `Data.luau`에는 타입 여섯뿐이고(`grep -c Superclass` 0, 메인 확인) 런타임 표는 `quad-roblox/src/Surface/Superclass.luau`로 따로 생성된다(`gen-d.py:48`, `Runtime.luau:18,100`). 자식 둘(roblox-runtime·base-vs-code)이 독립적으로 발견. 갈래: 고칠 거리.

**D3. `Superclass.luau` 머리 주석(생성기 `gen-d.py:434-435`)이 "`q.Modifier "<Class>"`가 요청받은 클래스의 간선을 등록한다"고 하는데, 실제로는 `Runtime.luau:99-102`가 설치 때 표 전체를 `DefineSubtype`한다**(surface-plan 4절·`spec.elem.luau` 29행 제목과 일치). 메인이 두 파일을 열어 확인. 생성 파일이라 `gen-d.py` 문자열을 고치고 `emit`. 갈래: 고칠 거리.

**D4. `tween-plan.md` 572-579행의 "[2026-09-06 구현됨]" 문단이 "값 타입 정본은 quad-types, `Info`/`Style`은 `any`"를 현재형으로 두고 있다.** 다음 날 같은 문서 455-472행에서 뒤집혔고 지금 정본은 `quad-roblox-types/src/types.luau:72-91`(정밀 타입). 570행 배너는 콜백 셋 누락만 말한다. 같은 문서 466-470행·475-476행의 "quad-roblox `types.luau`"도 옮겨진 경로(3행 배너는 `ModifierFieldOut`에 대해서만 새 경로를 적음). 자식 보고, 메인이 572-575행 읽어 확인. 갈래: 고칠 거리(역전 표시 + 경로).

**D5. `modifier-plan.md:219`가 `FieldOut` 전개형을 옛 전체형(`T | Tween<T> | State<T | Tween<T>> | None`)과 옛 경로(quad-roblox `types.luau`)로 적는다.** 지금은 `quad-roblox-types/src/types.luau:131`의 읽기 뷰 `T | TweenView<T> | StateView<T | TweenView<T>> | None`(8.39). 이름 `FieldOut` 자체는 README 읽기 안내가 허용하지만 경로·모양은 아니다. 자식 보고, 메인이 줄 읽어 확인. 갈래: 고칠 거리(tween-plan 3행과 같은 배너).

**D6. `attribute-plan.md:77` "`NewChild`(quad-roblox `types.luau`)"** — 지금 `quad-roblox-types/src/types.luau:172`. 메인 확인. 갈래: 고칠 거리.

**D7. `claim-plan.md:405-406`이 4.0.0에서 `Quad0057`로 합쳐진 `Quad0064`를 살아 있는 번호로, 폐기 번호 표기를 "errors/06 `(폐기)` 헤딩"으로 적는다.** 코드에 0064 raise 없음(메인 grep 0), 폐기는 2026-11-04부터 페이지 끝 접힌 목록. 갈래: 고칠 거리.

**D8. `dispatch-core-plan.md:3035`의 `H-563` 문장이 "브랜드 술어를 함수 신원당 한 번 프로브해(weak 캐시)"를 현재형으로 적는다.** round13 Q106(2026-09-28)에서 걷혔고 지금은 `BrandPredicates` 등록 집합만 본다(`Dispatch/Diagnostics.luau:17-24`, `brand-plan.md:57-61`은 맞게 적음). 메인이 문장 확인. 갈래: 고칠 거리(날짜 배너).

**D9. `brand-plan.md:52` "무매치 진단(`Dispatch/init.luau` `brandNameOf`)"** — 함수는 2026-10-20 `H-902`로 `Dispatch/Diagnostics.luau`로 옮겨졌고 `Dispatch/init.luau`에 남은 `brandNameOf`는 매개변수 이름뿐(메인 grep). 갈래: 고칠 거리.

**D10. `debounce-throttle-plan.md:583` 예시 주석의 `Ref<<DebounceHandle?>>()`** — `DebounceHandle`은 어디에도 없고 실제 타입은 `GateHandle`(`quad-types/src/init.luau:336`, 옵션 필드는 `RefInMarker<GateHandle?>?`). 메인 grep 0. 갈래: 고칠 거리.

**D11. `typing-limits.md` 8.26의 포인터·위치 목록이 낡았다.** "상류 보고 여부는 `question.md`의 Q86"인데 `question.md`에 Q86이 없고 `qa-request/post-implementation-review-round13.md:26`의 표에 있다(메인 grep). 같은 절의 "quad 표면에서 걸리는 자리"는 `read Modifier: TextButtonModifier?`·`read Ref: q.Ref<TextButton?>?`를 문서 위치로 적지만 그 문서들은 지금 `ModifierInto<TextButton>?`·`RefInMarker<TextButton?>?` 마커를 쓴다(자식 docs-guides 보고; 메인은 how-to 01 props 모양만 확인). 갈래: 고칠 거리.

**D12. 인라인 콜백의 strict 서술이 핀 체커(luau-lsp 1.70.1)와 다르다 — 문서 여러 곳 + `typing-limits.md` 8.13·8.30(·8.36 3~4번).** 시작하기 08:36(숫자 키 인라인 `Observer`의 `target`이 `unknown`으로 굳어 틀린 타입도 안 잡힌다), how-to 01:445·446, 02:267-272·290, 09:324, 시작하기 05:95, 그리고 8.13·8.30(1.69.0 실측 — "`t`가 `unknown`으로 굳는다")가 모두 같은 주장인데, 지금은 무주석 인라인 `count:Observer(function(target) local s: string = target:Get() end)`와 숫자 키 인라인 `:Compute`의 같은 꼴이 `Expected 'string', got 'number'`로 **잡힌다**. 근거(실행, 메인 재실행): `.scratch-audit/docs-guides/p_inline3.luau` 16·29행 진단, 음성 대조 33행 잡힘. 진짜 남는 구멍은 "`:Compute` 반환 타입이 프로퍼티와 대조되지 않는다"이고 how-to 08:400 표는 이미 그렇게 적어 문서끼리도 어긋난다. "주석 단 지역 변수로 빼라"는 권고 자체는 반환 타입 때문에 여전히 유효. 심각도 문서 불일치. 갈래: 고칠 거리(이유 문장 교체 + 8.13·8.30에 1.70.1 재측정 배너). 8.13·8.30은 메인 몫이었는데 자식이 잡았다 — 메인이 프로브로 확인.

**D13. `docs/reference/core/07-ref.md:82`의 `local o: q.RefOut<GuiObject?> = frameRef`는 그대로 쓰면 `Unknown type 'q.RefOut'`.** 시작하기 01 설정 모듈이 재수출하는 타입은 아홉뿐(`01-setup.md:28-36`, 메인 확인)이고 같은 페이지 다른 예제는 `QuadTypes.`를 쓴다. 자식 실행 확인(`probe_ref.luau:40`). 갈래: 고칠 거리.

**D14. `docs/reference/roblox/05-onchange.md:199` "값이 Instance인 프로퍼티는 `Source<T?>`도 받습니다"** — "도"가 `Source<T>`·`Source<T?>` 둘 다로 읽히는데, f88acf90 이후 `SourceMarker`는 불변이라 읽기 표면이 `T?`인 자리는 정확히 `Source<Instance?>` 하나만 받는다(자식 실행: `q.Source<<Instance>>(part)` 거부). 갈래: 고칠 거리(문장).

**D15. `docs/reference/roblox/05-onchange.md:11`의 3.3 비교 배너가 3.4.0 꼴로 덮여 자기모순이다.** "3.3까지는 `q.OnChange "TextBox" "Text" (fn)`처럼 이름부터 받았고" — 예시가 클래스 먼저 꼴. 자식이 `git log -L`로 ae26f291(단위 7 기계 변환)이 덮은 것을 추적; 메인이 줄 확인. 갈래: 고칠 거리(1364747f 원문으로).

**D16. `docs/reference/errors/00-index.md:10` 예시 메시지 `Quad0042 Slot:List: duplicate key "a"`** — `Quad0042`는 `Debounce.luau:120`의 "must be a boolean"이고 Slot:List 중복 키는 `Quad0145`(`Slot/List.luau:194`), 실제 문구에 따옴표 없음. 번호 검색 입구 페이지라 독자가 Debounce 절로 간다. 메인 grep 확인. 갈래: 고칠 거리.

**D17. `docs/reference/roblox/02-elem.md:248-249`가 문자 키 거부를 전부 `Quad0068`로 적는다.** 평범한 `Ref`·`Slot`은 `Quad0076`(일반 no-match 꼬리)이고 PreRef/PostRef·Observer·Effect·Modifier·Spread만 `Quad0068`. 근거(실행, 메인 재실행): `.scratch-audit/docs-reference/run_strkey.luau`. `ref-plan.md:577`이 그렇게 정했으니 코드는 결정대로. 갈래: 고칠 거리.

**D18. `Quad0055` 메시지의 대안 안내가 통하지 않는다.** `Dispatch/Modifier/init.luau:286`은 "(or use :As(name) for an unchecked cast)"라 하지만 `:As(name)`도 미등록 이름엔 242행 `Quad0052`를 던진다(errors/02의 Quad0055 절은 이미 바르게 적음). 메인이 두 줄 확인. 갈래: 문구 고치기는 고칠 거리; 두 번호가 같은 실수("미등록 modifier 클래스 이름")인지 합치는 것은 4.0.0부터 계약이라 **사용자 결정 필요**(`error-id-plan.md:87` "API가 자기 인자 모양을 검사하는 것은 API마다 다른 규칙" 해석).

**D19. `docs/reference/00-index.md:316`이 `RobloxExtension` 정본을 `quad-roblox-types/src/types.luau`로 짚는다** — 정의는 `quad-roblox-types/src/init.luau:43`, `quad-roblox/src/init.luau:65`는 재수출. 메인이 두 파일 확인. 갈래: 고칠 거리.

**D20. how-to 06:134 "`mock.luau` 프로바이더가 바로 그 인덱서 모양"** — 지금 `quad-base/test/mock.luau:659`는 `(quad: any): {}`로 주석돼 있고 그 주석이 "how-to 06 points here as the model"이라 적는다(1dd458f0). 자식 보고(읽기), 메인 미확인. 갈래: 고칠 거리.

**D21. 시작하기 14:322의 `:Single` strict 처방(`Single<<string, nil>>(cur, fn)`)이 그 장 예제에 모자라다.** 자식 실행: 타입 인자만 붙이면 `Expected 'nil', got 'TextLabel'`·`No valid instantiation … Item`; 통과하려면 반환 팩 주석 `(TextLabel?, nil)`, 반환 둘, `ctx.Item :: string` 캐스트, 그리고 `ctx.Offset`을 주석 단 지역에 먼저 받기까지 넷이 필요했다(넷째는 새 측정, 원인 미좁힘). reference core/06:499에는 앞의 셋만 있고 거기 적힌 대로 팩 주석 + `return nil` 한 값이면 `Expected 'TextLabel?, nil' but got 'TextLabel?'`. 자식 보고(실행), 메인 미재실행. 갈래: 앞의 셋은 고칠 거리, 넷째는 확인 필요.

### 정리 — 어긋남은 아니나 일관성·규약

**C1. 2026-11-05·06의 설계 결정(quad_roblox_types 분리, 입력 마커 비대칭, Ref 마커 셋·뷰 둘, 8.41·8.42)에 `session/` 파일과 `session-summary.md` 항목이 없다.** `ls .claude/session | grep 2026-11` 0건, summary의 마지막 항목은 "[2026-10-22-01, 2026-11-04까지]". `audit/types/input-marker-asymmetry-2026-11-06/`·`ref-marker-h10-3-2026-11-06/`·`naming-marker-helper-2026-11-06/`과 `research/kit-packaging-plan.md` 4.5절이 경위를 쥐고 있긴 하다. `conventions.md` "설계 결정이 오간 세션은 … session/ 원문을 반드시 남길 것" 위반. 갈래: 사용자 판단(지나간 공백은 재구성하지 않는다는 2026-08-19 결정과 같은 처리인지).

**C2. CHANGELOG `[Unreleased]` Changed 항목 둘이 4.x 마이너에 실린 "바꾸세요" 지시다.** `__quadRefAccepts` → `__quadRefIn` 이름 변경("이 이름을 직접 적은 타입이 있으면 바꾸세요")과 `Ref:Unwrap`의 `self: any`. CHANGELOG 머리 규약은 "호환이 깨지는 변경은 메이저에만, BREAKING 표기". 팬텀 필드 이름이 공개 계약인지(손으로 쓴 마커 타입은 그 이름을 적는다)는 정해진 적이 없어 보인다 — session 파일이 없어(C1) 확인 못 함. 갈래: **사용자 결정 필요**(계약 범위 정의 + 표기).

**C3. 생성자 단계 넷(`q.Elem`·`Modifier`·`Spread`·`Mapper`)은 둘째 인자를 조용히 버린다.** `Surface/Runtime.luau:127-142`. `q.Elem("Frame", { Name = "X" })`는 props를 버리고 단계 함수를 돌려주는 반면 디스크립터 셋은 `Quad0281`. 자식 실행(`probe-surface.luau` 2번), 메인이 코드 읽어 확인. strict 타입은 인자 수로 잡을 것으로 보이나 타입 프로브는 안 함. 갈래: **사용자 결정 필요**(새 런타임 검사 — `surface-plan.md:17`은 `Quad0281`을 디스크립터 셋에만 정했고, 2026-09-30 "입구 한 줄 검사" 보정에 해당할 수 있음; 기각 이력 없음).

**C4. how-to 레시피 여러 곳이 입력 자리에 전체형 `State`/`Source`를 쓴다.** how-to 02:40 `read Value: q.Source<boolean>`, 09:47·288, 07:76·137·247, 시작하기 13:218. how-to 01:123·365·403과 11:141이 "받는 자리는 `StateMarker<T>`, 쓰는 자리는 `SourceMarker<T>` + `q.Marker.toState/toSource`"를 규약으로 적는다. 비제네릭이라 타입 구멍은 아니다(자식 실행). 시작하기 01 설정 모듈이 마커를 재수출하지 않아 튜토리얼은 `QuadTypes.` 경로나 재수출 추가 중 택일 — 문서 레시피 판단. 갈래: 고칠 거리(모양은 how-to 01이 정본).

**C5. how-to 01 안의 자기모순 둘.** 403행 굵은 문장 "`q.StateMarker<T>`로 받고 … 본문에서 **캐스트**"는 8.36 대체(2026-11-06 `q.Marker.toState`) 전 표현이고 바로 아래 코드는 `QuadTypes.StateMarker<T>` + `q.Marker.toState`. 262행 caution "옵셔널 자리의 `Slot<T>`/`Modifier`/`Ref<T>`는 타입 인자를 검사하지 않는다"가 같은 문서 props의 `ModifierInto<…>?`·`RefInMarker<…>?`(옵셔널에서도 검사됨 — 자식 NEG3·NEG4, 메인 marker-probe 78·44행 동일)까지 무검사로 읽히게 한다. 갈래: 고칠 거리.

**C6. `docs/README.md:5` "스니펫은 mock 백엔드 위에서 실제로 실행하고 신 솔버 strict로 타입 검사한다"는 상시 게이트가 아니다.** `docs/` 코드 블록을 뽑아 검사하는 장치가 없다(자식 둘이 독립 확인: `scripts/`·`docs/site/`·`.claude/tools`·test.sh 어디에도 없음; `test.sh:85`는 doc-coverage가 "유일한 기계 검사"라 적음). D13·D21·T3가 그 결과다. 갈래: 문장 수정은 고칠 거리, 스니펫 게이트 신설은 **사용자 결정 필요**(새 메커니즘, 기각 이력 없음).

**C7. 옛 `D` 표기·옛 이름 잔여.** `quad-roblox/src/Handlers/InstanceChild.luau:82·84` 주석, `docs/reference/extend/01-backend-provider-contract.md:211`, `docs/reference/roblox/06-tween-animate.md:343` 링크 제목 "[D — 문자 키]", `quad-roblox/test/spec.tweenproperty.luau:198` 절 제목, `docs/README.md:178` "(New/RunInit/…)"(`q.New` → `NewModule`). 자식 보고(grep). 갈래: 고칠 거리.

**C8. 레퍼런스 소소한 것.** 코드 블록 셋이 `QuadNNNN` 접두를 뺌(core/01:165 `Quad0228`, roblox/01:109 `Quad0213`, roblox/02:150 `Quad0218`); errors/07 Quad0278 절이 Modifier 단계 꼬리(`" - base's untyped constructor is q.Raw.Modifier(...) since 3.4.0"`, `Runtime.luau:132`)를 안 적음; 00-index에 `q.BrandPredicates`·`q.Protocols.DispatchHint`·새 마커·뷰 타입 행이 없고 314행 타입 문단은 마커를 둘만 적음(`doc-coverage.py`는 00-index를 제외); roblox/03 예제가 `RobloxModule.*`을 쓰는데 프롤로그에 require 줄 없음; roblox/01-install이 `quad_roblox_types`를 언급 안 함. 자식 보고(기계 대조 + 읽기), 메인 미확인. 갈래: 고칠 거리.

**C9. 소스 주석이 옛 서술인 자리.** `quad-base/src/Dispatch/init.luau:25-28`("this file only re-exports the same function objects on the Dispatch table" — 504-506행·실제 테이블과 모순), `Bookkeeping.luau:401-411`(setEmpty가 "Dispatch surface"에 있다)·`429`("the public six" — 2026-10-01 `_getBlocker` 내부화로 다섯), `Effect.luau:18`(`_bindDestroying`의 `isRunning` 가드 — 231-232행대로 `_assertBindable`로 이동), `Observer.luau:29-31`("Each entry point runs its own canBound gate … level 2" — 게이트는 Subscribe 둘에만, 던지기는 `errorBeforeNearest`), `Dispatch/RefPrePass.luau:20-22`·`Ref/PreRef.luau`·`PostRef.luau` 머리(Modifier 필드의 PreRef를 FALLBACK 가드가 잡는다 — 지금은 생성 시점 `Quad0057`), `Dispatch/Handler.luau:290`(밴드 상수가 `Dispatch/init.luau`에 — 원천은 quad-types), `Slot/init.luau:14`(`recompute` → `_recompute`), `Tween.luau:15`(install 반환이 둘 — 실제 여섯)·`25`("every operation returns a new value" — `Wrapped`는 같은 셋이면 self). 메인이 Dispatch·Bookkeeping·Effect·Observer 줄을 직접 확인, 나머지는 자식 읽기. 갈래: 전부 고칠 거리(주석만).

**C10. `luau-test/done/23`이 지금 버전에서 자기 양성 줄을 깨뜨리는데 `STATUS.md`는 통과로 적혀 있다.** 패턴 `"0.0.0"`을 전제로 쓰여 Version이 "4.0.0"이 되자 양성 69행이 `version "4.0.0" does not match pattern "0.0.0"`을 낸다(음성 86행과 구별 불가). 메인 재실행 확인. 갈래: 패턴 보정은 고칠 거리; 메이저마다 재발하므로 `check-version.py bump` 대상에 넣을지는 **사용자 결정 필요**(새 자동화).

**C11. `quad-types/src/init.luau:836-840` 주석과 `docs/reference/core/03-state.md:261`이 프로바이더 확장 예로 `q.Marker.toTween`을 드는데 그런 함수는 없다**(quad-roblox grep 0, `TweenMarker` 타입도 없음). 가정법 예시지만 독자가 찾게 된다. 갈래: 정리(예시 표기 "예:" 명시 또는 삭제).

**C12. 기타 base 소소한 것(자식 보고, 메인 미확인).** `slot-plan.md:902` "`Splice`/`Insert`도 같은 패스" — Slot에 `Insert` 없음; `ui-shorthand-plan.md:115` `_quad_corner`류 → 실제 `_quad_round`; `architecture.md:494` "`0123`은 Q137" — 4.0.0에서 `Quad0018`로 합침(날짜 붙은 남은 일 목록이라 히스토리성).

### 테스트 공백 (목록 — 자식 test-gaps·roblox-runtime, grep 수준 손 검증; 메인은 셈 방법과 일부 번호만 확인)

quad-base 살아 있는 번호 208개 중 스펙에 **번호로** 나오는 것은 70개. 안 나오는 138개 가운데 103개는 문구를 단언하고(느슨한 것: 0059·0060·0061은 "reserved" 또는 "non-empty" 중 하나, 0183은 "dep #2"만, 0202·0203은 공통 문구만, 0088은 Observer 쪽만), 15개는 경로는 밟되 `not ok`/blame만(Attr 0011·0014·0015, Tag 0207, Modifier 0051~0056·0066·0067, Ref 0133, Slot 0147·0168), 10개는 전혀 안 밟지만 mock으로 가능(0012·0024·0045·0134·0157·0159·0161·0190·0213·0229 — 이 중 여덟을 자식이 프로브로 실제 그 번호가 남을 확인), 4개는 내부 불변식이라 mock 불가(0098·0117·0192·0071), 6개는 quad-roblox `spec.claim`이 덮음. 4.0.0부터 "어느 실수가 어느 번호"가 계약(`error-id-plan.md:88`)이라 번호 고정이 가장 큰 공백.

동작 규칙 공백(상·중만): `effect:Rerun()` 바깥 호출 계약(중), `q:RunInit` 실행 전 표시의 두 결과(중), `q:UseProvider` 다른 identity `Quad0213`·실패 뒤 재시도(중), Store 점 접근 nil·얕은 복사·`table.clone` 비Store(중/하), `slot:Lazy`의 State 반환·State 읽어도 재생성 없음·던지면 전파(중), `q.Marker.to*`의 blame 위치·nil·"a derived State" 갈래·PostRef(하). quad-roblox: OnEvent 디스크립터의 State 교체·None 끄기(없음 — 자식이 프로브로 동작 확인), 문자 키 이벤트 + Spread 디스크립터 공존(없음), OnEvent 우선순위 `NORMAL-2` 단언(부분), `Quad0222`(없음)·`0223`(부분), Animate `RepeatCount = -1` 서술(없음), Spread 네 단계는 `quad-base/test/spec.spread.luau:96-109`가 덮되 quad-roblox 핸들러로는 인라인>Spread만(`spec.surface.luau:95-97`). `q.debug` 진단 줄 다섯(AddPlugin 덮어쓰기, 모르는 옵션 키, 우선순위 동률, 문자 키 안내, `[quad debug] ` 접두)은 smoke 육안 확인뿐 — 스펙에 `expectLog` 헬퍼가 이미 있어 단언 가능.

## 3. 묶음 — 같은 원인끼리

1. **2026-11-05 `quad_roblox_types` 분리 뒤 경로·배치 미갱신**: D1·D2·D3·D4(466-470행)·D5·D6·D19·`gen-d.py` docstring. 한 번의 grep("quad-roblox `types.luau`", "Data.Superclass")으로 전부 닫힌다.
2. **2026-11-06 마커 전환 잔여**: T1·T4·D11·D13·D14·C1·C2·C4·C5·C8(00-index 타입 행)·C11. 핵심은 session 기록 부재(C1)와 음성 게이트 부재(T4) — 둘 다 그날 결정의 후속 절차.
3. **3.4.0 표면 전환 잔여**: D15·C7·C8(Quad0278 꼬리)·C3.
4. **4.0.0 번호 통합 잔여**: D7·D16·D18·C12(0123).
5. **신 솔버 1.70.1 재측정이 필요한 서술**: D12(8.13·8.30·8.36 3~4번 + 사용자 문서 여섯 곳), D21(넷째 조건 — 새 측정).
6. **코드 주석 stale**: C9 전부 + D3. 하나의 "주석 걷기" 커밋.
7. **`rawReplace` 계열 — 정본 의사코드와 코드가 같이 틀린 종류**: R1. 자식이 못 본 `source-state-plan`·`dispatch-core-plan`·`slot-plan`의 긴 의사코드 구간에 같은 종류가 더 있을 수 있다(미완).
8. **"사용자가 섞지 않아도 사본이 갈리는" 자리**: R2(단독).

## 4. 스크래치·프로브 경로 (전부 worktree `/code/Projects/quad/.claude/worktrees/agent-a8310be2846dee3f0/` 안, 커밋 안 함)

- `.scratch-audit/CHILD-COMMON.md` — 자식 공통 제약.
- `.scratch-audit/parent/marker-probe.luau`(마커 의미론 NEG 26줄 + Q 다섯)·`marker-probe2.luau`(toSource 추론 변형·Out 파생 State) — 실행은 `surface-gate.py`의 플래그·`--platform=roblox --definitions=@roblox=scripts/roblox-defs/globalTypes.d.luau`.
- `.scratch-audit/base-runtime/replace_observer.luau`(R1 재현), `next_probe*.luau`(flatten 순회 — 결함 아님 판정).
- `.scratch-audit/roblox-runtime/probe-out-two-copies.luau`(R2), `probe-surface.luau`(C3·OnEvent State 교체·공존).
- `.scratch-audit/docs-reference/` — `probe_*.luau`(elem·modspread·ref·mod·tween·out), `run_strkey.luau`(D17), `run_gates.luau`·`run_ops.luau`, 대조 스크립트 `errcmp*.py`·`sigcmp.py`·`fencecmp.py`·`noprefix.py`·`anchors.py`.
- `.scratch-audit/base-vs-code/` — `chk.py`·`methods.py`·`show.py`·`codeids.txt`.
- `.scratch-audit/docs-guides/` — `check.sh`(플래그 셋 래퍼), `Quad.luau`(시작하기 01 설정 모듈 사본), `p_howto0{1,2,3,5,5b,9,9b}.luau`, `p_gs*.luau`(D21), `p_inline*.luau`(D12), `p_modhole.luau`(T2), `r_behaviors.luau`·`r_howto06.luau`, `anchors*.py`·`errquotes.py`.
- `.scratch-audit/test-gaps/` — `probe.luau`·`probe2.luau`(미등장 번호 재현), `errscan*.py`와 출력, id 목록 txt.
- 게이트 로그 `/tmp/a8310-test-baseline.log`(worktree 밖, exit 0).
