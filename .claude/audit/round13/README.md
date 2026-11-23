# `audit/round13/` — round13 자율 수집 루프의 실측(E·Q 번호, 원장 `qa-request/post-implementation-review-round13.md`)

**[2026-11-23 묶음, desk Q12]** `audit/` 바로 밑에 있던 항목을 주제별로 묶었다. 항목 이름은 옛 이름에서 `round13-` 접두만 뗐다(studio·types·review·perf는 옛 이름 그대로). 실측 결과 기록이라 본문은 고치지 않는다(경로 글자만 이동에 맞춰 고침).

- `tween-bundle/` — **[2026-09-27 자율 루프 P-TWEEN]** round13 §4 묶음 1·2(Q91·Q92·Q99·Q82 + Q81·Q97) 권고 여섯을 한 사본에 얹은 조합 검증 — 병합 diff 넷(`4-bundle-all-six.diff`가 전체), Q81 (b)·Q97 (b) 새 프로토타입, 스펙 초안 12a~12f(base에서 실패·bundle에서 통과), 관측 순서 프로브 출력 base/bundle. 채택 제안 아님 — 결정 재료.

- `drafts-2026-09-27/` — **[2026-09-27 자율 루프 초안 배치]** 결정 재료 초안(결정 아님; 뒤에 Q105 주석 초안·실기기 후보 표 `human-todo-realdevice-draft.md`가 더해졌다 — 폴더가 소스) 셋 — Q86 Luau 상류 보고서 초안(재현 재확인 포함), Q90 메시지 모양 전후 대조표(권고 범위 17행·나머지 37~38행, `Quad0076` 힌트 분기 순서·공유 배관 ID의 `surface` 인자 관찰), 묶음 1 채택 시 문서 네 곳 before/after.

- `e11-probe/` — **[2026-09-27 자율 루프 E11]** 백엔드 계약 삼자 대조(계약 문서 ↔ quad-roblox 실 구현 ↔ mock) 프로브 넷 + 출력 — 20슬롯 표, mock이 관대했던 둘(lazy claim·속성 값 범위 → `H-658`·`H-659`), 순수 술어 경계 인자 7종, 스텁 20개 확인.

- `e12-probe.luau`(+`.out.txt`) — **[2026-09-27 자율 루프 E12]** 시간 op·Debounce/Throttle·Gate·Blocker 조합 경계 프로브 — 타이머 커밋 중 하류 throw(`H-662`), `Time = 0`(`H-663`), State Time 무효 시 보류 유지·형제 누락(`H-664`), `math.huge`(`Q100`), 자기 타이머 취소 0건·GC 2×Time·문서 약속 D1~D4.

- `e13-probe.luau`·`e13-types-probe.luau` — **[2026-09-27 자율 루프 E13]** Store·Context·Operator 조합 경계(S1~S12·C1~C9·O1~O13·D0~D4, 타입 T1~T14) — `H-666`~`H-671`·`Q101`·`Q102`, 문서 예제 출력 대조 전부 일치.

- `q103-proto/` — **[2026-09-27 자율 루프 P-Q103]** 생성 setter 타입 `Field<T>`/`FieldP<T>`에 nil 팔을 더한 변형 A의 gen-d·D diff, 타입 게이트 시간 8회(잡음 범위), strict 프로브 base/A 대조, 관용구 변형 B 결과 — 적용은 사용자 결정(§4 Q103).

- `s6-inline-compute/` — **[2026-09-27 자율 루프 S6]** 공개 문서 스니펫의 인라인 `:Compute` strict 검사 프로브 36개(실패 8·통과 8, before/after) — `H-688`(GS 일곱 주석)·`H-689`(8.13 "children 자리 통과" 정정, GS 19 무제약 Compute 구멍 후보).

- `s6b-compute-hole/` — **[2026-09-27 자율 루프 P-S6b]** "무주석 Compute 결과 무제약"의 원인 매트릭스(quad 없는 최소 재현·quad 실제 타입·처방 후보 다섯·문서 전수 12건) — §1 그 자체로 판정(`H-691`), 문서 배치는 `Q105`.

- `q90-proto/` — **[2026-09-27 자율 루프 P-Q90]** 메시지 모양 배치 (b) 사본 적용 — diff 셋(17행·`surface` 인자·`Quad0076` 분기 변형 A/B) + 깨지는 spec 7줄 diff + 프로브 61줄 전후; 정적 자리 주어 표·문서 파급 30곳 표는 §4 Q90 스파이크 문단.

- `s8-site-build/` — **[2026-09-27 자율 루프 S8]** 사이트 빌드 로그 + 링크·앵커 전수 검사 스크립트/출력(HTML 188·href 약 15,600) — 깨진 앵커 하나(`H-706`), `_redirects` 66 실존.

- `e19-fuzz/` — **[2026-09-27 자율 루프 E19]** 수동 Slot op 참조 모델 차등 퍼저(12,000시드·11축) + 경계·State occupant·파괴 순회 stale offset·성능 프로브 — 불일치 1(`Q111`), `H-710`~`H-712`, `Q112`, Q75 입구 (e)·Q77 보강.

- `e21-blame/` — **[2026-09-27 자율 루프 E21]** 에러 ID 전수 blame 매트릭스(`TABLE.md`·하네스 셋·출력) — 도달 240, 잎 blame ID 다섯·유형 다섯, `H-714`~`H-716`, Q88·Q89·Q104·Q90 보강.

- `q111-proto/` — **[2026-09-27 자율 루프 P-Q111]** Slot 선행 패스의 State 인식(A 순환 DFS + Set 시점 검사 / B State 신원 — 새 이름·ID 없음) diff·프로브·퍼저 네 설정 6000시드·List 회귀 대조·벤치(깊은 사슬 이차 비용) — §4 Q111/Q112 스파이크 문단.

- `q113-proto/` — **[2026-09-27 자율 루프 P-Q113/Q114]** Slot State 경로 `Quad0070` 순환 검사(A)·StoreBind 안쪽 재검증(B/C) diff 다섯(분리·합본·Q111 합본)·프로브·300그래프 분포·벤치·문서/CHANGELOG 초안 — §4 스파이크 문단.

- `gates-proto/` — **[2026-09-27 자율 루프 P-gates]** Q100(`math.huge` 거부 — 기존 ID)·Q106(`is*` 프로브 확대 — 술어 19 전수)·Q108(`UseProvider` 설치 중 플래그 — pcall판/naive 참고판) diff·프로브·변형 넷 스위트 — §4 스파이크 문단.

- `q109-proto/` — **[2026-09-27 자율 루프 P-Q109/Q110]** Effect catch-up epoch 정렬((a) Refresh — 폐기된 모양·(a′) Source/Ref dep만 Sync)·설치 중 `force` 비전파(q110-a) diff·프로브·변형 여섯 × E20 재실행 — §4 스파이크 문단.

- `gates2-proto/` — **[2026-09-27 자율 루프 P-gates2]** Q102(`Context` 인자 거부)·Q104 (a)/(b)(`Animate` 대상 게이트 / `mod:Apply` 결과 검사 — (b)는 반증)·Q115(콜백 State 거부)·Q116(`CanAnimate` 검사) diff 다섯·프로브·타입 프로브·스위트 — §4 스파이크 문단.

- `e26-changelog/` — **[2026-09-27 자율 루프 E26]** CHANGELOG BREAKING 20줄의 옮기는 법 실측(3.2.0 트리 대조 프로브·타입 프로브) — `H-731`(OnChange Parent 무주석 실패)~`H-735`(표시 없는 BREAKING), Q90 ⑮.

- `s10-snippet-recheck/` — **[2026-09-27 자율 루프 S10]** 오늘 고친 문서 스니펫 16파일 18블록 mock 실행(`run-*`)·strict(`strict-*`)·캐비엇 반대 재현 프로브 — 전부 통과, GS 14 §5 `:Single`은 8.13 기존 구멍(`probe-gs14-min.luau`).

- `slot-bundle/` — **[2026-09-27 자율 루프 P-slot-bundle]** Slot 여섯 문항(Q74+Q76+Q111~Q114) 합본 사본 — `conflicts.txt`·`bench.summary.txt`·`probe.bundle.interact*.out.txt`·퍼저 요약·게이트 로그·`HOW.txt`; 충돌 0, 상호작용 넷(Q74 I7 동결 확산·I1 잔여 유령, Q76 I2, Q74×Q113).

- `slot-bundle-r2/` — **[2026-09-30 회신 단계, opus 워크트리]** Slot-A 합본(Q74+Q76+Q111~Q114, A·A′)을 3′ 뒤 HEAD `682e2301`에 다시 얹어 재검증 — 충돌 둘(Q90 메시지 정규화)을 손으로 풂, 게이트·퍼저·프로브·벤치가 옛 합본과 같음; 3′가 기준선을 개선(재진입 unm 22 → 0, I1/cycle-outer 정합), 새 상호작용 하나(Q74 단독이면 I1/cycle-outer가 옛 `outerLen 1`에 머묾 — Q111과 함께면 정합), A′도 E4에서 `H-717` 문장과 어긋남(`B2`). 요약·재현은 그 `README.md`.

- `retro-review-2026-10-01/` — **[2026-10-01 회신 단계]** 회고 검토 1차(사용자 지시) — opus 둘의 이전 결정 대조("어긋남" 열하나)·오버엔지니어링 렌즈 요지. 같은 날 반영(원장 "2026-10-01 사용자 회신" 닫힘 문단들). 부속 실측: Q152 `getBlocker` 프로브 넷은 `round13-e65-internal-ds-fuzz/q152-*`, Q158 파생 State 중첩 파동 프로브는 `round13-3prime-apply/probe-q158-compute-nested.luau`.

- `q135-priority/` — **[2026-10-01 회신 단계, opus 워크트리]** 문자 키 자리의 quad 값(Q135·Q137 ②) — 가드 우선순위 갈래 A(가드 HIGH−1, 문자 키 emit +55%)·F(필터 하나 + 비공개 목록, +5%)·T(Tag/Attr 새 가드)·M(Modifier 게이트) diff·프로브(오용 96칸·정상 27가지)·벤치; 이 안은 round1 Q4 (c)의 재개방이고 FALLBACK 덮어쓰기 계약을 뒤집음. 첫 벤치가 OOM(exit 137)으로 세션을 죽였다 — 재개 판은 Destroy+GC. 그 README.

- `fordebug-proto/` — **[2026-10-01 회신 단계, opus 워크트리]** 사용자 제안 핸들러 `forDebug` 플래그(가칭) 프로토타입 — debug 핸들러를 별도 정렬 배열 + 버킷 두 벌(debug 포함/미포함), 조회 때 `module.debug`로 선택(동적 토글); 각 모듈이 자기 Init에서 문자 키 경고 필터 등록(`H-278`, NORMAL+2, 경고만·디스패치 무변경, 같은 자리 한 번). debug 끔은 HEAD와 동작·정렬 순서 바이트 동일·비용 사실상 0, 켬은 오용 96칸 전부 경고·정상 27가지 0. `patch-fordebug.diff`·README.

- `guard-inventory-2026-10-01/` — **[2026-10-01 회신 단계, opus 셋 읽기 전용]** 회고 2차: UB 입력에 대응해 쌓인 가드 전수(가드 뺀 사본 넷 — 깨진 스펙은 전부 UB 장면 고정 절, 비용·줄 수), 되먹임 허용의 결정 이력(사용자 원칙 없음 — 에이전트 서술이 "지원"을 쌓음), CHANGELOG `[Unreleased]`의 원칙 초과 확장 다섯(`H-470` drive 브랜드 스캔 등). 사용자 결정 대기.

- `e28-errors-xref/` — **[2026-09-27 자율 루프 E28]** 에러 레퍼런스 248 id 전수 대조 — `README.md`(전수 표·발견 (a)(b)(c))·`scripts/`·`triggers/`(프로브 14)·`out/`(캡처 원문·`rows.json`)·`apply-log.md`(문서 반영 원장) — 문구 248 일치, 언제·고치려면 불일치 40 → 문서 반영 + `Q117`·Q90 ⑯⑰.

- `e27-gs-chain/` — **[2026-09-27 자율 루프 E27]** 시작하기 22편 `luau` 펜스 125개 누적 체인 mock 실행(`run-all.sh`, 러너 넷·탐침·strict/nonstrict) — 검사 181 통과, 문서 오류 `H-737`~`H-744`, `Q118`, 8.33.

- `e30-changelog-released/` — **[2026-09-27 자율 루프 E30]** 릴리즈된 CHANGELOG 절 vs 태그 diff 구간별 대조표 — 사실 오류 0, 절차 결함 둘(3.0.0 lock `0.0.0`·README `D` 잔존 `H-747`), 정책 `Q119`.

- `e29-mock-fidelity/` — **[2026-09-27 자율 루프 E29]** mock × API dump 충실도 대조표 39행·변형 mock 생성기(`mock-variants.py`)·계측 출력·프로브 셋 — `H-748`(setAttr op 게이트 누락), `Q120`, 실기기 후보 여덟.

- `e33-reference-signatures/` — **[2026-09-27 자율 루프 E33]** 레퍼런스 시그니처 225항목 전수 표(`TABLE.md`)·추출/비교 스크립트·strict 프로브 여섯(`probe_single3`·`probe_onchange`·`probe_calls` 등) — `H-749`~`H-753`, `Q121`·`Q122`.

- `e31-skill-walkthrough/` — **[2026-09-27 자율 루프 E31]** 스킬 문서 따라 짠 UI 둘(`ui-a-screen`·`ui-b-components`)·펜스 23 mock/strict(`gen.py`·`run-all.sh`·`blocks/`·`tails/`)·프로브(`probe-single-*`·`probe-req1~3`·`probe-noDeclModule`) — `H-754`~`H-758`, `Q123`, 8.34.

- `e35-debug-layer/` — **[2026-09-27 자율 루프 E35]** `q.debug` 분기 8자리 트리거 표·출력 원문·how-to 10 절차 × 에러 다섯 — 코드 결함 0, 문서 `H-760`~`H-763`.

- `e36-version-check-fuzz/` — **[2026-09-27 자율 루프 E36]** `type_version_check` 차등 퍼즈(`refs.py`·`fuzz.py`·`analyze.py`·`repros.py`)·type function 대조(`typefn_diff.py`)·`quad_error` blame 실측(`quad_error_blame.luau`) — 코드 결함 0, 문서 `H-766`~`H-768`, `Q124`.

- `e37-nil-none-matrix/` — **[2026-09-27 자율 루프 E37]** `nil`/`q.None` 자리별 매트릭스(24×6)·프로브 `run-matrix{,2,3}`·`run-setdedup`·`strict-*` — 문서 `H-769`~`H-775`, `Q125`~`Q127`, Q90 ⑱, 실기기 R1~R5.

- `e38-spec-coverage/` — **[2026-09-27 자율 루프 E38]** spec 커버리지 표 넷(멤버·옵션 키·에러 ID·문서 약속)·`out/uncovered-lines.txt`·프로브·스펙 초안 `drafts/uncovered-assertions.luau` — 코드 결함 0, `H-777`·`H-778`, `Q128`.

- `e40-reactive-fuzz/` — **[2026-09-27 자율 루프 E40]** 반응형 그래프 차등 퍼저(`fuzz.e40.luau` 모델 둘·축소기, 프로브 P1~P8·`probe.e40.rule1`, `results.txt`) — 값 차등 0, `Q130`(게이트 뒤 게이트 재통지)·`H-783`.

- `e42-gc-sweep/` — **[2026-09-27 자율 루프 E42]** 서브시스템별 GC 스윕(`gclib.luau`·`probe-*.luau` 23·`out/`) — 강한 참조 잔여 0, `Q129`(게이트 수명)·`H-781`·`H-782`, mock 한계 M1~M4.

- `e43-release-rehearsal/` — **[2026-09-27 자율 루프 E43]** 릴리즈 리허설(3.3.0·4.0.0 사본 — bump·lock·test.sh·publish dry-run·사이트) 단계별 결과 — 타르볼 정상, `H-784`, `Q131`(게이트 구멍·경로별 함정).

- `e45-list-contract/` — **[2026-09-27 자율 루프 E45]** `Slot:List`/`:Single` keyFn·updateFn 매트릭스(프로브 8·strict 5·벤치 1) — `H-786`, `Q132`(첫 사이클 무반응)·`Q133`(유령 래퍼)·`Q134`(미정 일곱), Q121 보강.

- `e44-ref-statemachine/` — **[2026-09-27 자율 루프 E44]** Ref 패밀리 상태표 69칸(`STATE-TABLE.md`)·퍼저 1만 시드·축 프로브(`axis-*`·`probe-stringkeys`) — 차등 0, `H-787`, `Q135`(반영 키 가드 미도달)·`Q136`(Wait(thread) 미정 칸).

- `e46-modifier-algebra/` — **[2026-09-27 자율 루프 E46]** Modifier 합성 대수 모델(`model.luau` 규칙 20)·퍼저 3만 시드(`fuzz.luau`)·축 프로브·strict(`strict-algebra`·`strict-themed`) — 차등 0, `H-789`, `Q137`, Q90 ⑲.

- `e48-claim-tree-fuzz/` — **[2026-09-27 자율 루프 E48]** Claim × Mapper 트리 모양 차등 퍼저(`model.luau` 규칙 20·`fuzz.luau` 4.5만 시드·`axes.luau`·`perf-split.luau`·결함 주입 `mut-*`) — 차등 0, `H-793`, Q85 보강 둘째, 실기기 넷.

- `e50-teardown-fuzz/` — **[2026-09-27 자율 루프 E50]** 트리 파괴 순서·cleanup 퍼저(규칙 23·Immediate/Deferred/raw·`axes.luau`·`probe-held.luau`) — 차등 0, `H-794`, `Q139`, 실기기 셋.

- `e51-tag-attr-fuzz/` — **[2026-09-27 자율 루프 E51]** Tag 참조 카운트·Attr 소유권 차등 퍼저(규칙 17·4만 시드·`axes.luau`·`probe-collide2`·`probe-enginereject`) — 차등 0, `H-795`, `Q140`, 실기기 넷.

- `e52-operator-fuzz/` — **[2026-09-27 자율 루프 E52]** `q.Operator` 값 대수 차등 퍼저(`model.luau`·3만 시드·`probe-axes`·`p1-bit32`·strict·`mutants.out`) — 차등 0, `H-796`, `Q141`.

- `e54-debounce-fuzz/` — **[2026-09-27 자율 루프 E54]** Debounce/Throttle 가상 시계 차등 퍼저(`fuzz.luau` 규칙 16·8만 시드·`probes.luau`·`out/`) — 차등 0, `H-799`, Q130 보강, `Q142`.

- `e56-gs-strict-path/` — **[2026-09-27 자율 루프 E56]** GS 컴포넌트 strict 경로(`bare/`·`annotated/`·`minimal/`·`workaround/`·`probes/`·`out/`·`run.sh`) — `H-800`, Q121 보강 셋째, `Q143`~`Q145`.

- `e55-throw-injection/` — **[2026-09-27 자율 루프 E55]** 예외 주입 퍼저(자리 27·`fuzz.luau`·`axes.luau` P1~P9·`gc.luau`·`deb.luau`·`out-*`) — 차등 0, `H-802`, `Q146`.

- `e58-reference-examples/` — **[2026-09-27 자율 루프 E58]** 레퍼런스 `luau` 예제 304블록 전수(추출·러너·strict·`probes/`·`out/`·`run.sh`) — mock 108/109·불일치 0·strict 새 진단 1(`H-805`).

- `e60-store-fuzz/` — **[2026-09-27 자율 루프 E60]** `q.Store` 차등 퍼저(`fuzz.luau` 규칙 17·2만 시드·`axes.luau` X1~X9·`types-probe*`·`perf-gc`) — 차등 0, `H-806`, `Q147`.

- `e62-perf-recheck/` — **[2026-09-27 자율 루프 E62]** CLI 성능 P1~P6 재측정(기준선 두 sha vs HEAD, `agg.py`·`run.sh`·`raw/` 90여 출력·`bench.e62focus`) — 회귀 0, `H-808`(REPORT sha 부재·14KB 재현 안 됨).

- `e63-deps-fuzz/` — **[2026-09-27 자율 루프 E63]** 의존성 집합 계약 퍼저(규칙 18·10만 시드·축 A1~A20·`types-pos`·`out-lifecycle-ids`) — 차등 0, `H-809`.

- `e64-dispatch-fuzz/` — **[2026-09-27 자율 루프 E64]** `q.Dispatch` 핸들러 계약 차등 퍼저(규칙 15·5만 시드·`axes.luau` a~i·`out-p0-list`) — 차등 0, `H-810`, `Q148`(`0077` 게이트 구멍).

- `e66-handlers-fuzz/` — **[2026-09-27 자율 루프 E66]** quad-roblox 핸들러 다섯 연결/쓰기 부기 차등 퍼저(규칙 10·2만5천 시드·`axes.luau` a~h·`perf.luau`) — 차등 0, `H-814`, `Q149`·`Q150`.

- `e65-internal-ds-fuzz/` — **[2026-09-27 자율 루프 E65]** EpochMap·Relate·ImplRegistry·Void·Bookkeeping·소유권 차등 퍼저(7만5천 시드·변이 16·`axes.luau`·프로브 넷·`perf.luau`) — 차등 0, `H-817`~`H-820`, `Q151`·`Q152`, Q94/Q90 보강.

- `e70-howto-examples/` — **[2026-09-27 자율 루프 E70]** how-to·오버뷰·quadnomicon·랜딩 `luau` 펜스 105개 mock+strict(E58 하네스, `probes/` 다섯) — mock 74/75·strict 65/75, `H-824`~`H-828`, `Q153`(8.35).

- `e69-mutation/` — **[2026-09-27 자율 루프 E69]** 변이 테스트(243 변이·`mutants.py`/`run_mutants.py`·`results.json`·판별 프로브 `probe.e69.luau` P1~P19·`coverage.txt`) — 죽음 195/생존 48(실제 공백 25), `Q154`.

- `e73-mutation-2/` — **[2026-09-27 자율 루프 E73]** 변이 테스트 2차(E69 제외 모듈 180 변이·E69 미결 셋·차등 퍼즈 `fuzz.e73.luau`) — 죽음 149/생존 31(공백 21), 합산 보정 87.5%, `Q154` 보강.

- `e72-nested-slot-fuzz/` — **[2026-09-27 자율 루프 E72]** 중첩 Slot 오프셋·길이·물리 순서 차등 퍼저(5만 시드·reent 모드·변이 여섯·`probe-q75.luau`·`perf*.luau`) — 논리 차등 0, Q75 보강 넷째, `H-834`·`H-835`.

- `e75-error-prescriptions/` — **[2026-09-27 자율 루프 E75]** 에러 레퍼런스 248절 "고치려면" 처방 mock 실측(`cases/A~F.luau`·`scripts/anchors.py`) — 정확 228·불충분 14·틀림 0, `H-836`~`H-851`, `Q155`.

- `e79-deferred-signals/` — **[2026-09-27 자율 루프 E79]** Roblox Deferred 신호 전달 셔임(`env.luau`·`probe.luau` 일곱 축 × 세 모드) — 왕복 수렴·Tween 동일, 차이 셋 → `Q157`, `H-855`.

- `e77-teardown-invariants/` — **[2026-09-27 자율 루프 E77]** 전 서브시스템 혼합 앱 생성·13 해체 경로·불변식 다섯(1만4천 시드·파손 여섯 검출·`axes-dispose-sites.luau`·perf 넷) — 위반 0, `H-856`.

- `e80-changelog-fixed/` — **[2026-09-27 자율 루프 E80]** CHANGELOG `[Unreleased]` Fixed·Changed 불릿 55를 HEAD·3.2.0 사본 양쪽 재현(`probes/a~h`, `run320.sh`, `compare.py`) — 수정 실재 106 검사, `H-857`~`H-865`.

- `tween-callback-structure-spike/` — **[2026-09-28 회신 단계, opus 워크트리]** Tween 콜백 "모으고 → 쓰고 → 부른다" 변형(Property 층 콜백을 슬롯 쓰기·`Play` 뒤로 모아 부르고 대체됐으면 새 값 콜백 생략) — test.sh 네 설정 exit 0, Q91 고아 0, `H-589` 재진입 일관, 남는 것은 한 값을 여러 자리로 퍼뜨리는 층(숏핸드 루프·StoreBind None 전환)의 바깥 프레임. 판정·경위는 `research/tween-callback-structure.md` §7

- `tween-callback-proto/` — **[2026-09-28 회신 단계, opus 워크트리]** 묶음 1 합친 프로토타입 — 모으고→쓰고→부른다(철거 창 `Cancelled`·`isClaimed` 게이트) + 콜백 인자 `(inst, prop, value)` + `Tween:Mapped(fn, wrap?)`·`Tween:Wrapped(wrap)`(핸들 `cb:Map`) + 숏핸드 마지막 키 대표·사본 하나 공유. test.sh exit 0, 패딩 연쇄 네 변 일치·콜백 1회씩, 통지 순서 무관. 타입은 저장 값·핸들을 `value: any`로(정밀 `T`는 생성자 옵션만 — `Tween<T>` 불변 문제). 판정은 `research/tween-callback-structure.md` §9

- `bundle5-guard/` — **[2026-09-29 회신 단계, opus 워크트리]** 묶음 5 Q93 (a)·Q98 (a″) 세대 가드 적용 전후 비교 — `State.guards.diff`(채택본), 새 프로브 `b5-probe.luau`(N1~N10)·`b5-roblox.luau`(Animate 내부 읽기)·yield 없는 차분 퍼저 `b5-trace-fuzz.luau`(5만 시드, 정의된 경로 바이트 동일), 기존 q93/q98 프로브 재현, `out/` 전후 출력, 실행법 `README.md`. 판정은 원장 round13 Q93·Q98 닫힘 문단.

- `obs-eff-root/` — **[2026-09-30 회신 단계, opus 워크트리]** 묶음 3′(Q73·Q109·Q110·F6) Observer/Effect 재실행 판정의 원천 원인 조사 — 원인 셋(설치 창 공백·읽은 리비전 기록 없음·중첩 대 지연), 처방 후보 diff D1(설치 루프)·D2(Observer Source 리비전)·D3(Effect catch-up Sync)·기각 D3alt, 프로브·벤치·변형별 `out/`. 통합안(Observer를 Effect 모델로) 평가는 후속 — 판정은 원장 Q73·Q109·Q110 문단.

- `obs-eff-unify/` — **[2026-09-30 회신 단계, opus 워크트리]** 묶음 3′ 통합안 평가 — U(Observer 완전 지연 — 자가치유 스펙 여섯 회귀로 기각)·U′(Observer가 Effect와 같은 필드·규약, 중첩 유지) diff와 최종 소스, Effect 재구성 `Uprime-effect.diff`(채택), 새 프로브 `uprobe.luau`, 벤치, 변형별 `out/`. 두 시선 검토 뒤 채택 조합은 Observer = root 폴더의 D1+D2, Effect = 이 폴더의 `Uprime-effect.diff`(세션 파일 2026-09-30 절).

- `3prime-apply/` — **[2026-09-30 회신 단계]** 묶음 3′ 반영 전 조합 재검증 — D1+D2(Observer)+U′(Effect)를 한 사본에 얹어 test.sh·큰 퍼저 2만 시드·프로브 묶음을 HEAD 기준선과 대조(설치 창 stale 1520 → 0, 재진입 퍼저 실패 22 → 0, e1b A1~F no-loss; 진동 그래프 C3x는 상한 없음 결정대로 끝나지 않음). 결과 요약은 그 `README.md`, 원장 Q73·Q109·Q110 닫힘 문단.

- `q126-spike/` — **[2026-09-30 회신 단계, opus 워크트리]** 묶음 8a(Q118·Q126) 모양 스파이크 — `StateMarker<(T | None)?>`(채택)·`StateMarker<T?>`·`Set`에 None 팔(기각) 비교, 생성기·quad-types·재생성 Declaration diff 셋, 긍정 36/부정 22 프로브(`probes/`), 검사 시간 로그.

- `round13-drafts-2026-09-27/spec-drafts/` — **[2026-09-27 자율 루프 E76]** 변이 공백 48 → spec 초안(`*.additions.luau` 13·`apply.py`·`run48-results.json`) — 44 죽음, `Q154` (a) 채택 시 `apply.py` 한 번; 남은 넷은 `Q156`.

## 지운 큰 원시 출력 (2026-11-23, desk Q13 c)

200 KB가 넘는 원시 출력과 `raw/` 폴더를 지웠다 — 생성 스크립트가 같은 기록에 있으면 그것으로 다시 만들고, 원본은 `git show 9cf14050:.claude/audit/round13/<경로>`로 꺼낸다(사용자: *"원한다면 git 히스토리로 꺼낼 수 있다면 지워도 된다"*).

- `e62-perf-recheck/raw` (408 KB)
- `e28-errors-xref/out/rows.json` (232 KB)
- `e33-reference-signatures/source_index.json` (776 KB)
- `e38-spec-coverage/out/fn.json` (320 KB)
- `e50-teardown-fuzz/fuzz-raw-1-2000.txt` (204 KB)
- `q126-spike/03-generated-Declaration.diff` (216 KB)
- `q126-spike/shapeB-full.diff` (204 KB)
