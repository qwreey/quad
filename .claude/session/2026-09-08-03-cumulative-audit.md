# 2026-09-08 (03) — 누적 변경 감사: 감사자 다섯 병렬, 메인 검증·반영 (round8)

원장은 `qa-request/post-implementation-review-round8.md`(발견 `H-486`~`H-491`, 문항 Q40). 여기는 흐름과 판단 과정만.

## 1. 지시와 설계

사용자(compact 직후): *"다음 감사: 문제가 회귀되어 다시 발생했거나, 변경으로 인해 발견된것 등을 찾아보자. sonnet 이나
opus 모델을 사용해 하위 에이전트로 굴리고, fable 은 쓰지 않아도 될것 같아. 결과를 네가 받아 검증하는걸 하고, 여러
서브에이전트를 굴려도 좋아."* 그 전 메시지에서 예고한 각도는 "누적 변경으로 다시 생긴 문제 + 에이전트가 archive에서
못 본 근거로 잘못 처리된 것".

각도 다섯을 한 메시지에 병렬로 띄웠다(사용자 허용 — 평상시 "한 턴 하나" 규약의 예외). 코드 추적 넷은 opus, 문서 정합은
`quad-doc-auditor`(sonnet). 공통 프롬프트: 읽기 전용(파일 생성·수정 금지, `git stash`/checkout 금지, test.sh·relink·gen-d
emit·Studio MCP 금지), 원장 위치(archive `v2-initial-implementation/` = 후속 에이전트가 못 본 자리라는 힌트), 오늘 실제로 난
`H-480`→`H-38`→`H-485` 사례를 "이런 종류를 더 찾아라"의 본보기로, 마지막 메시지 하나에 전부·미완 표시·후속 약속 금지.
- A(opus) Slot/Bookkeeping vs 옛 계약(`H-38`·`H-240`/`H-113`/`H-124`·`H-385`·`H-479`~`H-483`, spec 6절 커버리지)
- B(opus) Dispatch/Modifier vs 옛 계약(`H-214`/`H-228`·`H-52`·`H-250`·`H-482`·`H-484` 선언 열둘 정확성)
- C(opus) round1/3/7의 결정·문항 vs archive 옛 결정(뒤집힘·재도입·보류 조건·정본 자기모순)
- D(opus) `H-344`~`H-485` 반영분이 뒤 커밋(구조 재편·`Attr` 개명·오늘 넷)에서 유실됐는지
- E(sonnet 감사자) diff 범위 문서 정합(README 분리 포인터, `H-483`/`keyType` 서술, Q37~Q39 닫힘)

사용자가 중간에 `/tasks`를 치다 인터럽트가 걸렸는데 서브에이전트는 살아 있었다(`ListAgents`로 확인) — 그대로 뒀다.

## 2. 도착 순서와 검증

E(5분) → B(9분) → A(12분) → C(12분) → D(13분). 토큰은 17만~26만씩.

- **E 다섯**: 전부 grep으로 실재 확인, 같은 부류 둘(`question.md`·`external-review-entry.md`)을 메인이 추가로 잡음. 즉시
  반영(`H-489`).
- **B-1/A-1 (같은 발견)**: 원장 문장의 언어 계약 절반(삽입 UB)이 틀린 건 확실. 도달성은 메인이 `Observer._receive`
  (`_running` save/restore, `H-332`)와 `State.emitDown`(동기)을 읽어 확인 — 재진입 reconcile은 실재. 그러나 `slot-plan.md`
  "재진입성" 절이 그 재진입을 UB(provider 버그)로 못박았고, 옛 코드도 재진입 뒤 바깥 루프가 낡은 `keys`/`seen`으로 돌아
  의미론은 이미 깨져 있었다 → clone 복원 안 함, 원장 정정 + 주석(`H-486`). 감사자 심각도 MED → 메인 판정 "논거 오류(문서)".
- **A-2 (Clear 창 안 raise → 동결)**: `rawSplice`도 창 안에서 `rawUnmount`·`nativeExtract`를 돌리고, List KeyGone 패스는 창
  안에서 파괴까지 한다(round7 `H-485`가 "그 List는 어차피 죽는다"로 수용) → 새 부류 아님. 다만 `H-479` 전엔 Slot이 살아
  있었다는 심각도 상승은 사실 → Q40으로 올림(권고 (a) 그대로 + 정본 한 줄; (b) 파괴를 창 밖으로 열 줄 패치도 제시).
- **A-3 (None 분기 되감기 커버리지 0)**: 확실. 처음엔 10절처럼 길이 Compute 안에서 `setLength`를 부르는 구성을 생각했으나,
  `H-445`가 검사 `len:Get()`을 Observer 콜백(창 밖)으로 옮긴 뒤로는 Compute가 recompute 전에 이미 캐시돼 contribution 창에서
  사용자 코드가 돌지 않는다(10절은 지금 그 경로가 아니라 setLength 재귀로 통과한다 — 단언은 여전히 참). 그래서 5절 모양(뒤
  Source의 Observer에서 `setLength`)으로 커서를 정확히 None 자리 2로 내리는 14절을 짰다. 첫 실행에 통과, test.sh exit 0.
- **C 여덟**: 결정 역전 0. 반영 누락 셋(C-1 `claim-plan`, C-2 `slot-plan` 의사코드 둘, C-5 `IndexOf` O(n))과 원장 표시
  셋(C-3 `H-479` 보류 경위, C-4 `H-352` 절반 역전, C-6 Q26 행)과 포인터 둘(C-7·C-8) 전부 실재 → 반영(`H-487`·`H-488`).
  round3 §4의 Q26 **문항 원문**은 되돌렸다(그 시점 기록).
- **D 셋**: 동작 회귀 0(2160줄 대조). 주석 잔재 셋 실재 → `H-490`. B-3(`listHandlers` 주석)도 같이.
- **B-2**: `canCompete` spec 부재 — 동률 경고가 `print`라 CLI 캡처 불가(10절 기존 제약). 새 훅은 새 메커니즘 → 기록만.

## 3. 판단 메모

- 감사자 심각도는 입력이지 결론이 아니다 — A-1 MED·A-2 "새 실패 모드"는 옛 결정 범주(UB로 수용된 재진입/창 안 던짐)와
  대조하면 낮아진다. 반대로 E의 LOW 포인터 하나(`external-review-entry.md`)는 외부 모델의 첫 진입점이라 실질 영향이 컸다.
- 병렬 다섯이 이번엔 유효했다: A·B가 같은 발견을 독립적으로 내 교차 확인이 됐고, C·D·E는 겹치지 않았다. 다만 이건 사용자가
  비용을 허용한 구간이라 가능했던 것 — 기본 규약(한 턴 하나)은 그대로.
- `H-445`의 부수 효과(10절이 contribution 창을 더 이상 안 밟는다)는 이번에 발견했지만 단언이 참이고 14절이 되감기 경로를
  덮으므로 따로 항목을 만들지 않았다 — 필요해지면 10절 헤더 정정.

## 4. 남은 것 (1차)

Q40은 같은 날 회신으로 (a) 닫힘(round8 §6) — `slot-plan.md` Clear 행에 UB 명시. flatten 슈거 일곱(`question.md` 2절)은 그대로.

## 5. 2차 — 실행 기반 탐사 다섯 (사용자: "조금 더 파볼래? 문제가 소진된다면 멈춰보자")

각도를 바꿨다(문서 대조 → 프로브 실행). F 반응형 코어·G Slot/Dispatch/Modifier·H quad-roblox·I blame 전수·J 정본 의사코드 vs 코드,
전부 opus 병렬. 프로브 규약: `probe.<X>.tmp.luau` 하나씩, 저장소 루트에서 `luau` 직접(relink는 메인이 이미 돌린 상태), 끝나면
삭제하고 `ls`로 증명 — 다섯 다 지켰다(다른 탐사자의 프로브는 건드리지 않음도 확인).

결과 요지는 round8 §7. 값·순서·오프셋·GC 결함 0(G가 약 2만 스텝 퍼즈를 독립 오라클로, F가 랜덤 DAG 3,600라운드를 참조 평가로).
남은 발견은 게이트 부재·blame 누출·메시지 모양·의사코드 stale — `H-492`~`H-503`으로 닫음(코드 11 + 정본 9).
- 동시 발견 둘(F-1=I-2 Blocker Policy, I-5=H-3 Attr 테이블) — 각도가 달라도 같은 자리가 잡히는 건 신호가 강하다는 뜻.
- 유일한 동작 발견 G-1(Slot 순환): `dispatch-core-plan.md`의 "순환은 UB"(핸들러 사이)와 구분해 게이트로 닫았다 — 기존 선행 패스가
  한 케이스를 빠뜨린 것이지 사용자가 무한루프를 짠 게 아니다.
- J-6은 내 `H-488` 반쪽 미이행(두 루프 중 하나만) — 같은 세션 안에서 감사자가 잡았다.
- J-3(architecture 에러 계약 표 3행)은 코드·규칙에 맞춰 고쳤지만 표의 행을 바꾼 것이라 §8에 보고로 남김.
- I-8(`D.New` 오타)은 mock 한계로 실측 불가 → Q41.
- spec 작성에서 세 번 틀렸다: quad-base mock엔 Property 핸들러가 없어 `Name = "ok"`가 매치 안 됨, `Slot:Get()`은 인덱스 필수,
  Luau가 `{ label = { isHandlable = function() ... } }` 리터럴 배열의 함수 반환 타입을 합치지 못해 `:: any`/로컬로 분리. test.sh
  exit 0(스펙 50).

## 6. 3차 — 2차 커밋 리뷰(K)·문서 감사자(N)·타입 표면(M)·성능(L)

K(단일 맥락 opus, `c06f94c` diff)가 내 정정 하나를 HIGH로 잡았다 — J-4의 `releaseElement` 의사코드에서 `releaseOwner`를 두 팔 공통으로 올린 게
코드와 반대(비-detached 팔은 `rawRemove`/`rawUnmount`가 반납). "정본을 코드에 맞춘다"는 패스가 코드의 호출자를 안 읽고 정본을 틀리게 만든 것.
되돌리고 교훈에 추가. K-2로 `H-499`의 근거("`H-447`이 형제 셋에 게이트")가 틀렸음도 드러남 — `H-447`은 `bindLifetime`뿐이었고, 새 Relate 게이트가
잎 모듈 이름을 사용자 메시지로 새게 했다 → `checkOwner`/`checkInst`로 공개 표면 일곱 전부 게이트(`H-504`). K-3 메시지 주어는 `Dispatch.process:`.
N은 architecture 405행(표 3행과 같은 파일 안 모순)·dispatch-core 체인 의사코드의 retractor raise 둘(J가 아홉에 못 넣은 J-3 형제)을 잡았다.
M(타입 표면, 사용자 코드 관점): 무인자 `Store()` strict 에러(스펙조차 `any` 우회 — 기록 안 된 채였다), `{ Instance }` 변수 인덱서 불변, 인라인
`:Compute` 신 솔버 한정 에러(test.sh는 구 솔버라 못 본다), 컴포넌트 경계 타입이 quad-roblox에서 재노출 안 됨, `Of` 무주석 `any` — 전부 타입 모양·
패키지 표면 결정이라 Q43~Q46. 릴리즈 관점에선 Q45(타입 표면)가 가장 먼저다.
L(성능·메모리, round8 §12): 반응형·quad-roblox·장기 루프 전부 깨끗하고 Slot 층에 초선형 넷 — 둘은 국소 수정으로 닫고(`H-505` 회전 구간만
역맵 재작성, `H-506` 생성자 배치 선행 패스 — 후자에서 nil 구멍 UB를 `ipairs`로 유지하느라 한 번 spec이 깨졌다), 둘은 설계 판단이라 백로그
(recompute 커서 재개, 전체 키 교체). L-1(Tween 슬롯 누출)은 mock의 `.Instance` 되참조 때문이라 실기기 판정(Q47) — Luau weak-key가 에페메론이
아니라는 L-7 실측이 `Relate` `SetStrong` 아홉 곳의 일반 위험을 밝혔다는 점이 더 중요하다. 사고: 내 `git add -A`가 L의 프로브를 `649d998`에
휩쓸어 넣었다 — 프로브가 도는 동안엔 `':!*probe.*'` 제외.

## 7. 수렴 확인과 종료

O(3차 커밋 리뷰)·P(문서 감사자)로 닫았다. O는 코드 정확성을 전부 실측으로 확인했고 남은 지적은 메시지 주어(`Dispatch:`로), spec 28절의
마운트 팔, 정본 문장 둘. P는 정본 의사코드가 `checkOwner`/`checkInst`를 안 따라온 것과 생성자 의사코드가 round15부터 stale이던 것을 잡았다.
발견의 성격이 "직전 반영분의 정합"으로 수렴했으므로 여기서 멈춘다(사용자: "문제가 소진된다면 멈춰보자"). 사용자 몫은 Q41~Q47.
마지막 커밋에서 파이썬 치환 하나가 실패해 원장 §14·세션 §7이 코드 커밋(`08d2477`)에 빠졌다 — 바로 다음 커밋으로 보강.

## 8. 실기기 실측 (사용자가 rojo 플러그인 Connect)

rojo serve를 `0.0.0.0:34872`로 띄우고(172.17.7.3) Studio MCP(`Place1.rbxl`, Edit)로 `execute_luau` 다섯 번. 첫 프로브가 `H-500` 게이트 메시지를
돌려줘 오늘 코드가 싱크됐음을 확인. 결과는 `audit/studio/round8-studio-2026-09-08.md` 표와 round8 §15. 프로브 요지:
- Q41: `q.D.New("Frmae")({})` → `Unable to create an Instance of type "Frmae"`.
- Q42: 처음엔 `Instance.new("Frame")`를 마운트 타깃으로 써서 `bindLifetime: Instance is not claimed by quad`에 먼저 걸렸다(실측 설계 실수) →
  `q.D.Frame({ s })`로 다시: `Attempt to set Frame as its own parent`; 뒤 상태 `IndexOf(F)==1, Length==0, F.Parent==nil`, `Remove(1)`로 복구.
- Q47: weak-value 테이블에 Frame 셋(tween/plain/UICorner)을 넣고 `Destroy` 뒤 가비지 20×20000 테이블 생성 + `task.wait(0.1)` 8회 → 셋 다 `alive=false`.
- 엔진 문구: `SetAttribute(name, {})` → "Array is not a supported attribute type", `Size = {}` → "UDim2 expected, got table".
- 부수: `be.Event:Connect(5)`가 ok=true·`RBXScriptConnection` — 콘솔에만 "Attempt to connect failed: Passed value is not a function". quad 경유
  `D.TextButton{ MouseButton1Click = 5 }`도 조용히 통과(콘솔 스택은 `Handlers/Event.luau:65`) → `H-507`.
반영: `H-507` Event 값 게이트 + `spec.events` 8절, mock Tween `Instance` weak화, event-plan·Event 헤더 정정, Q47 닫힘(c), Q41/Q42에 데이터 추가.
rojo serve는 사용자가 더 실측할 수 있게 그대로 둔다.

회신(실측 직후): Q41 (c) 그대로 — "무슨 class가 있는지 없는지 확인하기 힘들다", 문구·트레이스로 충분, 재개봉 금지로 기록. Q42 UB — 엔진도
UB이고 반쪽 상태는 quad가 늘 허용해 온 "UB 뒤 깨짐" 범주. `H-507`은 사용자가 "state도 풀어져서 최종자엔 함수라 확인 가능"으로 게이트 유지.

## 9. 타입 표면 회신과 Q43 스파이크

Q45는 사용자가 처음부터 "직접 require D"였다고 — 재노출은 모듈 오염. Q44는 뜻을 되물어 채팅에서 풀었다(변수 타입 불변성, 런타임 무관). Q43은
"스파이크 보고 판정": `probe.q43.tmp.luau`로 옛 모양 A(무인자 `keyof<unknown>` 재현) vs 오버로드 교집합 B(두 솔버 클린, 예약 키 진단 유지) vs
기본 타입 파라미터 C(생성자 함수엔 문법 없음 — 파스 에러)를 대조 → B 채택 `H-508`. 생산자 쪽은 `Store.luau`가 `any` 시그니처라 교집합 대입에
문제없고(스파이크에서 제네릭 impl을 교집합에 직접 대입하면 실패하는 것도 확인 — quad엔 해당 없음), `pesde install` + test.sh exit 0. Q46은
사용자 기억대로 `Of<<T>>`/주석형이 정상이고 무주석만 `any` — 문서화. round8 열린 문항 0.