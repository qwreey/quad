# ROADMAP.md

quad-v2 구현 단계 실행 계획. 설계 근거/아키텍처 자체는 여기 안 옮겨적음 —
`.claude/base/`가 소스, 여긴 **순서와 진행 상황**만. 살아있는 문서.

> **⭐⭐⭐ [2026-09-07 기준] v2 초기 구현 구간 M0~M11 전부 완료 — 열린 마일스톤 없음.**
> 각 마일스톤의 본문(체크박스·배너·`H-nnn` 표시·"확정된 것"/"짜야 할 것" 절, 2026-08-04
> 신설 이후의 히스토리 blockquote 전부)은 **2026-09-07 사용자 결정으로 원문 그대로
> `.claude/archive/v2-initial-implementation/roadmap.md`로 이동**했다 — 마일스톤별 규약·발견
> 원장(`mN-implementation-roundNN(-brief).md`, pre-implementation 라운드 1~10)도 같은 폴더.
> 구현 뒤 코드 리뷰(순회) 원장은 `.claude/archive/post-implementation-review/post-implementation-review-round1.md`.
> 남은 것은 아래 "특정 마일스톤에 안 묶이고 병행 가능"·"백로그" 절뿐(착수 순서는 사용자와).

## 완료된 마일스톤 (요약 표 — 본문은 archive)

| 마일스톤 | 무엇 | 종결 | 규약·원장(`archive/v2-initial-implementation/`) |
|---|---|---|---|
| M0 | 스켈레톤 + 기술검증 스파이크(`luau-test/`, 상태는 `STATUS.md`) | 2026-08-13 첫 실측, 재검증 대기분은 이후 라운드에서 흡수 | pre-implementation QA 1~5·손 트레이싱 6~10 |
| M1 | 실제 스캐폴딩(pesde 워크스페이스, `New()`/`RunInit`/`AddPlugin`/`Relate`/`Debug`, mock 하네스) | 2026-08-24 | — |
| M2 | 반응형 코어(Source/State/Store, Brand/Relate/LifetimeHandle, Gate) | 2026-08-28~31 | `m2-implementation-round11(-brief).md` |
| M3 | 디스패치 엔진(process/retract, Bookkeeping, Observer/Effect leaf) | 2026-08-31~09-01 | `m3-implementation-round12(-brief).md` |
| M4 | 첫 end-to-end 반응형 업데이트(옛 `Dispatch/StoreBind` — 지금 `StateHandler`) | 2026-09-01 | `m4-implementation-round13(-brief).md` |
| M5 | quad-roblox 최소 프로바이더(팩토리·주입 op·생명주기·`D`·Property/InstanceChild·`Claim`) | 2026-09-02 | `m5-implementation-round14(-brief).md` |
| M6 | Slot(공개 CRUD·`List`/`Single`·Deferred 실측) | 2026-09-03(fork 탐사 + 잔여 마감) | `m6-implementation-round15(-brief).md` |
| M7 | Modifier(클래스 태그·`TypedFactory`·`As`/`Into`) | 2026-09-04 | `m7-implementation-round17(-brief).md` |
| M8 | Ref/PreRef/PostRef(`:Wait`, drive pre-pass, 반공변 마커) | 2026-09-04~06 | `m8-implementation-round18(-brief).md` |
| M9 | 컴포넌트 합성 레이어 — 관례 검증(`spec.component`) | 2026-09-06 | `m9-implementation-round21(-brief).md` |
| M10 | Event/OnChange/Attr/Tag + InstanceShorthand | 2026-09-03~06 | `m10-implementation-round16(-brief).md`, `m10-shorthand-implementation-round20(-brief).md` |
| M11 | Tween(값·타입, Property 소비, `Animate`, `Override` 문자열 싱글톤) | 2026-09-06 | `m11-implementation-round19(-brief).md` |

## 특정 마일스톤에 안 묶이고 병행 가능

- [x] 용어 정리 스윕 — **[2026-09-15·16 완료]** 항목 일곱 전부 해소(원문은 `.claude/archive/question-resolved.md`의 "question.md 1절 용어 정리 절 전체 원문" 절).
- **일반 규칙**(**[2026-10-16]** 마일스톤 체크박스에서 바꿈 — 사용자 *"4는 일반 규칙으로"*): 작업 단위(리뷰 라운드·결정 묶음·실측 라운드)가 끝나면 원장은
  `.claude/qa-request/`, 실측은 `.claude/audit/`, 끝난 조사·뒤집힌 결정은 `.claude/archive/`, 대화 원문은 `.claude/session/`, 요약 2~4줄+링크는
  `.claude/session-summary.md`(2026-08-11 재구조화 세션 이래의 배치).

## 백로그 (스코프 밖 — 필요성이 실제로 드러나면 그때 설계)

- [ ] **[2026-11-10 신설 — 사용자 결정] 다음 메이저(5.0.0)로 미룬 변경.** 4.0.0부터 공개 표면은 SemVer 계약이라, 호환을 깨는 정리는 결정만 해 두고 여기 모은다 — 사용자: *"4.0.0 에서 계약을 깨는건 애매한것 같기도 하고, 약속을 했던 부분이라서. 나중에 변경이 쌓이면 5.0.0 으로 배포하는게 나을 수도"*. 쌓이는 대로 이 목록에 더하고, 언제 메이저를 낼지는 사용자가 정한다.
  - `slot:Single`의 `state`를 `StateMarker<Item?>`만 받게 좁힌다(맨 값 팔 제거 — 맨 값은 `q.Source(v)`로 감싸면 된다). 지금 모양에선 전체형 Source를 넘긴 매핑 `:Single`의 `Item` 추론이 깨진다. 근거·실측은 `qa-request/post-implementation-review-round16.md` Q197.
- [x] **[2026-10-22 신설 — 사용자 결정; 2026-11-04 bump·태그 완료, 2026-11-05 게시·yank 완료, 사이트 배포는 `HUMAN_TODO.md` 21번] 4.0.0 — 3.x 안정화 구간을 닫고 엄밀한 SemVer로.** 계획과 진행은 `.claude/archive/surveys/2026-10-22-release-4.0.0-plan.md`(성능 Studio 회차 → Tween 콜백 파보기 → 에러 번호 대응 맞추기 → 문서 → bump, 킷은 4.0.0부터 게시).
- [ ] **[2026-10-20 신설 — 사용자 결정, 보류; 2026-10-22 방향 확정 — 공식 지원 킷 둘] 킷 둘(devui·material)의 버전과 패키지화.** **[2026-10-22 진행]** 3.5.0에 base 표면(`q:GetOrCreate`·`q:AssertProvider`·`Backend.provider`) 게시, 폴더 `kits/` 이동 + 공개 표면 검사(`scripts/check-kit-surface.py`, 킷 `run.sh`) 끝 — `Kit(q)` 전환(두 킷 — 게임의 q를 받는 팩토리, 모듈마다 `q:GetOrCreate`)도 끝, **패키지화도 끝**(pesde `qwreey/quad_kit_roblox_*` 3.0.0, `check-version.py bump-kit`·`publish.py --kits` — 실게시는 사용자) — 다음은 "킷 만드는 법" 안내 문서. 두 킷은 quad가 직접 관리하는 공식 킷이다(버전 `A.B.C` — 본체 lockstep 아님, 킷은 공개 표면만 — 기계 검사로, "참고 킷" 범위·공식은 둘로 끝, best practice 참고 자료가 되게); 아래 선결 둘을 먼저 풀고, 서브 워크스페이스 폴더 `kits/`·이름 `qwreey/quad_kit_roblox_*`·버전 `A.B.C`·주입 `Kit(q)`까지 닫혔고 계획은 `.claude/research/kit-packaging-plan.md` — `session/2026-10-22-01-official-kits.md`. 변경 기록은 각 폴더 `CHANGELOG.md`의 `[Unreleased]`에 버전 없이 쌓는다(같은 날 시작). 버전을 매기고 게시하기 전에 풀 것(사용자): 소비 쪽에서 pesde 의존성을 어떻게 붙이는 게 맞는지(**[2026-10-20]** 킷 소스가 게시 전인 `QuadTypes.SlotCtx`를 쓰므로 quad_types 최소 버전은 3.4.0 다음 릴리즈), 킷만 떼어 쓸 때 안쪽 `require`(지금은 킷마다 설정 모듈 `Quad.luau`가 quad를 잡음)가 어떻게 있을 수 있는지. *"아직 버전 붙이고 패키지화를 바로 할 수 있는것 같아보이진 않아. 일단은 쌓아두자."*
- [ ] **[2026-12-01 신설 — 사용자 메모, 나중에] devui 메뉴바가 창보다 넓을 때의 UX.** 지금은 창 폭에서 자르기만 한다(desk Q26). 사용자가 적어 둔 방향: *">> 를 누르면 오버플로우를 허용하다가 마우스가 일정 이상 도망가거나 다른곳에 클릭되면 다시 돌아오는 방법"*, *"나중에 UX 더 생각해보게."*
- [ ] **[2026-10-20 신설 — 사용자 메모, 지금 할 일 아님] devui 창을 "도킹 가능한 창 관리"로 넓히기.** 사용자가 devui 창을 써 보다 적어 둔 바람(레포 루트의 gitignore된 개인 메모 `note-ignoreme.md`, 2026-10-20 sonnet 정리): 창끼리 합치기(드래그 중 다른 창 가장자리에 미리보기 영역, 놓으면 한 창으로 합쳐지고 Studio 위젯처럼 탭 전환), 합친 배치의 저장·불러오기, 접기를 "제목줄만 남기기" 대신 아이콘으로, 창이나 창 묶음을 화면 왼쪽·오른쪽에 붙여 높이를 쭉 늘리고 가운데 `>`·`<` 단추로 여닫기. 바닥 도크 최소화는 사용자도 필요한지 모른다고 해서 미정. 방향은 FlexLayout·Dockview 같은 도구이고, 사용자 판단은 "Iris가 정본이어야 한다는 틀은 필요 없다"(2026-10-20 사용자: devui는 inspired일 뿐 정본이 없다). **[2026-10-20 계획서]** `.claude/research/devui-docking-plan.md` — **같은 날 1단계 결정 닫힘**(갈래 2 + 컴포지터/데코레이션 모델, `Key` 신원·`Kind` 종류, 뽑고 넣기만·팩토리 맵, `Collapsed` 하나, 떠 있는 사각형 — 그 문서 8절), 1단계(1a·1b) 구현, 2단계(가장자리 붙이기)·3단계(탭 묶음)·4단계(분할) 결정 닫힘·구현(2026-10-21) — 진행 상태의 소스는 그 문서 8절 끝 문단.
  규모는 크다 — 창끼리 관계를 가진 그룹 트리가 새로 필요하고(지금 창은 서로 독립인 루트 Frame, 매니저는 ZIndex·포커스만), 저장은 그 트리를 데이터로 둘 수 있어야 한다. 작게 쪼갤 수 있는 순서(제안, 확정 아님): 아이콘 접기 → 화면 가장자리 도크(창 하나와 가장자리 사이 관계만) → 그룹 트리와 합치기·탭 → 저장·불러오기.
  지금과 겹치는 것: devplorer 묶음 마(창 내용 채우기·안쪽 크기 노출, 2026-10-20 승인)는 창 `Size`에서 제목줄을 빼 계산하는 모양이 아니라 **컨테이너가 높이를 정해도 동작하는 채우기와 읽기용 안쪽 크기 State**로 해야 도킹의 디딤돌이 된다. 묶음 가의 내부 `Pointer` 판정은 드롭 대상 판정에 다시 쓸 수 있다(추정).
- [ ] **[2026-10-19 신설 — 사용자 메모, 지금 할 일 아님] devui 킷의 세 번째 소비자 `devplorer` 탐사(sonnet).** 사용자 프로젝트 `devplorer`(이 샌드박스의 `/code/Projects/devplorer`, 레포 밖 — Dex 재구현, 거의 UI만 있는 개발자 유틸리티)가 devui를 쓴다. 아직 개발 중이라 당장 보지 않는다. 나중에 sonnet 탐사자를 띄워 devplorer가 devui에 없어서 직접 만든 부품을 찾고, devui로 가져올 후보를 고른다. 사용자 판단: devui는 개발자용 키트라 ImGui·Iris 같은 정본에 없는 구현이라도 넓게 받아들여도 된다 — *"개발자들이 재구현 하는 귀찮음 없이. 개발자를 위한 키트라서 정본에 없더라도 더 넓어지는 구현도 난 괜찮다"*. devplorer 레포는 읽기만 한다(사용자 프로젝트). round15 Q189(두 킷 공통 층 승격은 세 번째 소비자가 같은 모양을 원할 때 다시 봄)와 Q193(quad-mock)의 재료가 될 수 있다. **[2026-10-20]** devplorer 쪽 상향 보고서가 먼저 나와 "직접 만든 부품 찾기"(D1~D18)를 사실상 해냈다 — quad 쪽 판정과 묶음별 사용자 결정은 `.claude/feedback/devplorer-2026-10-20.md`.
- [ ] **[2026-10-16 신설, 사용자 요청] 3.4.0 뒤 코드 품질·DX 후보** — `.claude/qa-request/code-quality-review-round15.md`(채택 권고 열여섯 남짓 — 낡은 주석 정리, 옛 `Dispatch/Ref.luau` 이름(→ `RefPrePass.luau`, 반영됨), 공개 표면 태깅 검사 spec, Dispatch 진단·레지스트리 분리, 함수 값 `Quad0076` 꼬리, `q.debug` 출력 헬퍼, 킷 내부 정리 등; 문항 `Q188`~`Q194`; **[2026-10-18]** §6 opus 패스가 `H-927`~`H-939`를 보탰다). BREAKING 없음. **[2026-10-20] 3.4.0 대비 재확인 + 첫 반영 묶음 끝**(원장 §7 — 주석·이름·센티널·태깅 spec·버전 매처 대조·`q.debug` 접두·`Quad0076`/Observer 문구·킷 KeyedSlot·fitScale); 문항 Q188~Q194 모두 닫힘(Q192 `SlotCtx` 반영, Q194 킷은 `q.errorNamespace`). 남은 것은 원장 §7 "남은 것".
- [x] **[2026-09-16 신설, 사용자 결정] 클래스 매개 type function 경로 — unstable.** **[2026-10-20 구현·게시 — 3.4.0]** 정본 `.claude/base/surface-plan.md`, 실행 경과 `.claude/archive/surveys/2026-10-20-release-3.4.0-plan.md`(단위 0~8 완료, 2026-10-20 게시). **[2026-10-16 정정 — 트랙 재개]** 아래는 2026-09-16 당시 결정이다. 같은 날 이후 생성 D를 포기하고 타입 함수 표면(파일별 꺼내 두기·백엔드 계약)으로 대체하기로 했다 — 3.4.0 BREAKING 예정, 진행의 소스는 `.claude/archive/surveys/2026-09-30-declaration-surface-plan.md` 5절. `ModifierOf<Class>`/`ParamOf<Class>`류를 Luau type function으로 열어 생성 `Declaration` 없이도(또는 필요한 표면만) 클래스별 타입을 얻게 하는 것. 실측으로 성립은 확인됐다(세 환경 진단·자동완성·체이닝 동일, Studio 한도 문제 없음 — `typing-limits.md` 8.22, `audit/studio/d-factory-studio-probe-2026-09-16/`). **생성 D가 stable 표면이고 이 경로는 unstable(언제든 변경 가능)**로 표시해 둔다(당시 서술 — 2026-10-16부터는 이 경로가 3.4.0의 표면이다) — 체커마다 타입 정의가 달라(Hidden/deprecated 유무·이벤트 표현) 표면이 defs 버전을 따라 흔들리기 때문. 만들 때의 규칙: 프라이밍 인스턴스화 필수, 읽기 전용/NotScriptable/`Parent`/숏핸드는 덤프 생성 데이터로 넘김(deny 46 + `Scale` 예외), 이벤트 콜백은 `properties()`에서 `Connect`를 찾아 `parameters().head[2]`(extern·테이블 공통 — Studio 실측 확정, `readproperty`는 테이블 전용), Deprecated hover 독 주석은 못 단다. **[2026-09-21 사용자 메모 흡수]** 변주 하나 — 지금의 생성 `Declaration`(이전 gen)을 "static declaration" 패키지로 두고, quad-roblox는 범용 type function을 가지며 type function이 못 푸는 자리만 그 패키지가 global을 구워 타입으로 준다(원문 `archive/surveys/2026-09-21-upward-flow-plan.md` 6절 끝).
- [ ] **[2026-09-21 신설 — 외부 제안 흡수, 착수 안 함] 퇴장 애니메이션(`PresenceList`류 유저랜드 슈거).** 요소가 데이터에서 빠져도 트윈이 끝날 때까지 트리에 남기는 것 — `rawDetach`는 `nativeExtract`로 `Parent = nil`을 즉시 하므로 못 쓴다(코드 인용 맞음). 제안서 방향 A(원본 소스를 감싸 `isExiting` 마킹 → 트윈 뒤 `done()` → 배열에서 제거)가 코어 불변식을 안 건드려 권고, 방향 B(`:List` 코어에 지연 철거 훅)는 부기 복잡도 때문에 비권고. 원문 `archive/surveys/2026-09-17-root-drafts/proposal-two-way-binding-and-motion.md` Part 2, 판정 `archive/surveys/2026-09-21-upward-flow-plan.md` 6절.
- [ ] **[2026-09-07 신설, 사용자 결정] 최적화 후보 목록 — 관측된 병목이 없어 보류한 것을 쌓아두는 자리**(사용자:
      *"당장은 더 치명적인 문제들이 있는지 확인해보자. 물론 보는 김에 최적화 할 대상을 쌓아둬도 좋아"*, 원장
      `archive/post-implementation-review/post-implementation-review-round1.md` §15). 실측된 병목이 생기면 그때 착수, 그 전엔 여기만 늘린다:
      - **[2026-09-17 round11 L′ 실측]** 마운트된 Slot의 단일 CRUD가 전부 O(N): `Bookkeeping.recompute`가 `offsetSetUpTo` 커서를 재개 지점으로 쓰지 않고 `i = 1`부터 훑는다(10,000개 `Remove`/`Move`/`Swap` 1.4ms/회, 자리당 ~120ns, `prefix` 테이블 가비지 16B/자리) → 한 항목씩 붙이는 목록은 O(N²)(2,000줄 0.6초; `Splice(i, 0, 하나)` 반복도 같음), `Move`/`Swap` 루프는 배치 경로 없음. 처방 후보: 커서부터 재개(두 필드 설계의 원래 의미) + `prefix` 재사용. `:List` 사이클은 항상 O(전체 항목)(16,000행 1행 추가 12.9ms — 계약 하한). Modifier 클로저 캐시 계산된 이름·실패 캐스트 무한 성장(20,000개 +4~6MB).
      - `Slot:List` 재정렬 O(N²)(N=1000 역순 실측 82ms, 100은 1ms — round7 Q38)·~~reconcile마다 `table.clone(prevKeys)`~~(**[2026-09-08 `H-480`]** 제거됨)·`prepareElements` 전체
        재스캔(Q3 ①; **[2026-09-08 `H-506`]** 생성자 배치는 닫음 — 단일 `Add` N회 반복만 잔존). 아이디어(사용자): `rawOrder(newOrder)`식 일괄 재정렬 — 단 *"reconcile 자체가 재정렬 된건지 그런
        상황을 쉽게 알긴 어려울거야. 모든 순서 변경을 미뤘다가 나중에 하는걸 만들기에도 복잡해"* — 리서치 목록에만.
        **[2026-09-08 round7 Q38 사용자 결정 — 백로그 확정]** 2-pass 순열(`rawPermute`: 사이클 끝에 순열 하나로 `_elements`·부기 세 배열을
        한 번에 재배치, 새 raw op + 백엔드 `nativeMove` 의미 결정 필요)은 *"순수 최적화이고 외부 표면은 나오지 않고 … 정식 릴리즈
        전"*이라 사용자가 큰 틀을 본 뒤에. 재정렬 분석 문서의 옵저버 잔류·stale 인덱스 난제는 현재 코드엔 없다(round7 §3).
        **[2026-09-08 round8 L 실측 추가]** `:List` **전체 키 교체**도 O(N²)(1000개 87ms, 8000개 5.5s — 옛 요소 N개가 남은 2N 배열 중간에
        `rawAdd`(`table.insert`+역맵+`spliceArraysUp` 각 O(N)) 뒤 KeyGone 패스가 하나씩 `vacate`) — 같은 `rawPermute`/"KeyGone 먼저" 계열.
        **[2026-10-01 round13 Q76 — 사용자 결정: 백로그(Q38 계열), 코드 무변경]** "KeyGone 먼저" 처방의 프로토타입이 있다 —
        A1(KeyGone 패스를 추가 패스 앞으로) + A1b(사라진 키를 현재 raw index 내림차순으로)라야 선형(N=5000 전체 교체 2.06s → 0.09s, CLI mock),
        diff·측정은 `.claude/audit/round13/q76-proto/`(`List.keygone-first-descending.diff`), 3′ 뒤 HEAD 재검증은 `.claude/audit/round13/slot-bundle-r2/`.
        **채택하면 관측 순서가 바뀐다** — core/06 `:List` 동작의 "사이클 순서는 (1)…(2) 항목마다 `updateFn`, (3) …`KeyGone`" 문장(2026-10-01 기준
        core/06:391 근처)을 "사라진 키 먼저(뒤에서부터), 그다음 항목마다"로 고치는 Changed가 같이 간다(새 항목 `updateFn` 시점에 옛 원소가 이미
        파괴됨, 던진 뒤 남는 상태가 달라짐 — 원장 round13 Q76 프로토타입 문단). 큰 틀을 본 뒤 `rawPermute`와 같이 판단.
        **[2026-10-15 사용자 결정 — 채택]** A1+A1b를 넣었다(N=5000 전체 교체 2.21s → 0.097s). 단 순서를 "사라진 키 먼저"로 약속하지 않고 **`updateFn` 호출 순서는 정하지 않음**으로 계약(사용자: *"그걸 정하면 너무 해키한 코드들이 나올 것 같음"*) — core/06·CHANGELOG BREAKING. 전체 역순(Q77)은 그대로 기록만.
        가운데 한 개 삭제의 O(N²)는 `H-505`(`reindexRange`)로 닫음.
      - **[2026-10-01 round13 회고 2차 — 도그푸딩 관찰 항목]** Observer 자기 상류 되먹임은 UB로 정했지만(정본 레퍼런스 core/05 "Observer는 최종 소비자" 문단 — 예외: 엔진 왕복·Slot `Offset`/`Length` CRUD 고리), 입력 경로 밖에서 되먹임이 실제로 필요한 경로가 있는지는 단정하지 않았다 — 사용자: *"입력 경로가 아니더라도 되먹임 경로가 필요성이 없는가는 조금더 도그푸딩 되어봐야할 필요가 있는듯. 단정 지어버리기엔 무슨 경로가 있을지 모르겠음."* 실사용에서 그런 경로를 만나면 기록하고 원칙을 다시 본다.
      - **[2026-10-01 round13 Q137 ② — 사용자 질문, 새 기능 후보]** Modifier가 배열 원소(Tag·Attr 묶음 등)를 실어 나르기 — 지금 Modifier는 속성 묶음이라 필드가 선언의 문자 키 쪽으로만 합쳐지고, 필드에 넣은 Tag는 받는 핸들러가 없는 문자 키에 놓여 마운트 때 에러. 사용자: *"Modifier 를 커스텀해서 클래스에 실어 보낼 수 있다면 Tag도 필드일 수 있을텐데, Tag 는 immutable 경로라 없어야할 이유가 분명하지 않아보여."* — 그래서 생성 시점 거부는 넣지 않았다(수명 있는 핸들 Ref·Slot·Effect·Observer와 달리 Tag는 불변 값). 착수는 Modifier 평탄화(`Dispatch.drive` flatten)의 배열부 의미를 정하는 설계부터.
      - **[2026-09-08 round8 L-3]** 마운트된 Slot의 **단발 CRUD**(Add/Remove/Swap/Move/Replace/Extract)는 꼬리 `recompute`가 `i = 1`부터
        전 자리를 훑어 호출당 O(N)(5000자리 `Swap(1,2)` 한 번 0.63ms; N회 반복 O(N²)) — `Splice`/`Clear`/reconcile은 배치 Blocker로
        1회라 선형. 후보: recompute를 `offsetSetUpTo` 커서부터 재개(캐시된 접두합 신뢰 — `H-240`/`H-124` 되감기 계약과 대조 필요, 설계 판단).
      - **[2026-09-08 round8 L-5/L-6]** `addHandler` N개 등록 O(N²)(등록마다 정렬 + `H-484` 버킷 재구축; 실사용 22개라 무해),
        Modifier 필드 수천 개 체이닝 초선형(immutable clone 설계 그대로; 실사용에 없음).
      - ~~**[2026-09-16 round10 `H-528` 철회분]** `Dispatch.drive`의 괄호-누락 가드(`H-470`)가 매 구동마다 cold-path `brandNameOf`(모듈 `is*` 필드 스캔 + pcall + 프로브 16)를 돈다 — 실측 drive의 ~12%. 좁히면(`Brand.isPlainBranded`) 프로바이더 브랜드 등록 계약(Q27)을 깨므로 그대로 둠. 후보: 프로바이더 술어 목록을 설치 시점에 캐시(AddPlugin/UseProvider가 무효화).~~ **[2026-10-01 닫힘 — 사용자 결정 "debug 로 내리기에 동의해"]** 평소 경로는 O(1)(메타테이블 또는 `Brand.isPlainBranded`)만, 전체 `brandNameOf` 스캔은 `q.debug`일 때만(`Dispatch/init.luau` `checkPropsBrand`). 메타테이블 없는 프로바이더 브랜드 값은 debug를 끄면 안 잡힌다는 것을 레퍼런스(extend/02·errors `Quad0083`)에 적었다 — 캐시 후보는 필요 없어졌다.
      - **[2026-09-17 체크포인트 code-review 후속 관찰]** `Handlers/Property.luau`의 `tweenSlots`가 `{ Tween = engineTween }`을 `SetStrong`으로 들면 엔진 `TweenBase`가 자기 `Instance`를 쥐므로 weak 키가 값에서 되참조되는 `H-71` 모양일 수 있다(Luau는 ephemeron 없음) — mock 심은 inst를 안 잡아 CLI로는 실측 불가. Studio에서 Tween이 흐른 인스턴스 N개를 Destroy 뒤 GC 회수를 재는 스파이크 후보. **[2026-09-17 round11 탐사 D′ 모양 실측]** Instance를 강하게 쥐는 TweenService 심으로 재면 Destroy 뒤 50/50 잔존(weak 심 0/50, Tween 미사용 0/50, **retract를 탄 뒤 Destroy는 0/50** — `H-547`로 모든 체인이 철거 때 진행 중 엔진 Tween을 취소하고 그 기록에서 Tween 객체를 뗀다(**[2026-09-18 Q65]** 기록 자체는 `true`/`{ Value }`로 남지만 엔진 객체 참조는 없다 — 안전성 결론 유지, 재실측 안 함)므로 철거 경로로 죽는 인스턴스는 안전) — ~~남은 물음은 "Roblox의 Tween userdata가 대상 Instance userdata를 Lua 그래프에 유지하는가" 하나뿐(Studio 실측). 완료된 Tween을 슬롯에서 `{ Value }`로 낮추는 것이 한 처방이지만 `Completed` 연결이 새 메커니즘이라 사용자 문항.~~ **[2026-09-21 실측 완료 — `audit/studio/round11-studio-2026-09-21/REPORT.md` 5번]** 유지하지 않는다(Playing/Completed/Cancelled·Destroy/고아 전부 0/20, Tween 생존 중에도 대상은 회수) — 강한 저장은 안전, 처방 불필요(사용자 확인). 닫힘.
      - **[2026-09-08 `H-479` 대부분 닫힘]** `Slot:Clear`/`ExtractAll`의 요소마다 recompute와 `ExtractAll`의 역순 `table.insert` O(n²)는 배치화됨(recompute 1회, ExtractAll은 `rawSplice` 한 번) — 남은 잔여는 `Clear`의 요소별 `nativeRemove`뿐(파괴가 요소 단위라 의도)
        (Q3 ⑨; round2 G-09의 원자성 논거 — 배치로 접으면 중간 길이 파동 노출도 사라진다).
      - `drive`의 recompute 호출부가 배치 `blocker.Blocking`을 안 보는 것(Q3 ⑧ — `_handles`가 in-tree에서 비어 공허).

- [ ] **[2026-09-08 밤 신설 — 사용자 제기, 같은 밤 회신 (g) "당장 안 함" — 백로그]** 렌더 스텝 op(`onStep(fn) -> cancel`류) — **[2026-10-20 근거 추가 — round15 `H-918` (b)]** 소비자 킷 material 하나가 `RunService.Heartbeat:Connect`를 일곱 번 손으로 짰고(devui 둘 더), "보일 때만 연결"을 한 곳은 하나뿐이다(`.claude/qa-request/code-quality-review-round15.md` H-918) — 시간 op와 같은 base 주입 경로에 예약 슬롯으로 둘지(`spring`이 그 위에 얹힘), 이름·계약(델타 시간 인자·프레임 안 순서·취소 뒤 미발화)은 사용자 결정 뒤 정본에 적는다. 지금은 아무것도 안 심었다.
- [x] **[2026-09-15 신설 — 사용자 결정, 리서치 먼저·비파괴; 2026-09-22 완료]** 에러 식별자와 문서 앵커 — 메시지 끝에 붙는 코드(TypeScript `TS2339: Property does not exist on type`류)로 문서에서 grep·링크할 표면을 만드는 것. 사용자: *"문서에 grep 할 수 있는 표면이 없다는건 아쉽게 느껴져 … 메니징을 어떻게 미려하게 할 수 있냐가 큰 문제. 보통 어떻게 하는지 리서치도 필요하고, 문서에 ref 를 걸 때 깨짐을 어떻게 잡느냐도 중요해. 앵커가 있어야한다는 점은 여전히 필요"*. 지금은 "메시지는 API 아님" 정책만 명시(공개 표면 (11) (가)), 잠정 방향은 정책 + 식별자 둘 다. 조사할 것: 다른 컴파일러·라이브러리의 에러 코드 관리 방식, 코드 → 레퍼런스 앵커 규약, 깨진 앵커를 `doc-check.py`/`doc-coverage.py`류로 잡는 법, quad-error의 `err: any` 계약과 `Fallback`/`Traceback`에 미치는 영향. 메시지 자체가 API가 아니라고 선언했으므로 코드를 붙이는 변경은 비파괴. **[2026-09-22 결정·착수]** `base/error-id-plan.md`(다섯 다 권고대로 — 평평한 순번 `QuadNNNN` 접두, `docs/reference/errors/`가 레지스트리, 게이트 `scripts/error-codes.py`, 같은 날 롤아웃 완료 — 개수·미태그 0은 `scripts/error-codes.py check`가 소스, test.sh 게이트).
- [ ] **[2026-09-15 신설 — 사용자 결정, 순수 슈거·비파괴]** 연결 객체용 cleanup 슈거(가칭 `Disconnector` — `Effect`의 `fn`이 `RBXScriptConnection`류를 돌려주고 싶을 때 `return function() conn:Disconnect() end`를 대신 만들어 주는 팩토리·커링 함수). 코어는 넓히지 않는다 — `Effect`는 함수/nil만 받고 그 밖은 즉시 에러(공개 표면 (18)). 사용자: *"팩토리&커링 함수를 넣어서 해결이 가능한 표면이라서 새로운 규격을 내야할 이유도 없고, 순수 슈거로 처리 가능해 … base 만 아닌 어디에 있어도 별 상관은 없어보임"*. 유용성이 드러나면 위치(사용자 코드 관용구 / quad-roblox 슈거)부터 정한다.
- [x] **[2026-09-08 밤 구현 — 사용자 범위 확정]** `Operator` 콤비네이터(`Operator.luau`, `base/operator-plan.md` 머리 배너), `Context`/`Provider`(`Context.luau`, `base/context-plan.md` — 불변 확장은 사용자 결정으로 안 만듦), `ref:Unwrap()`(`ref-plan.md`).
- [ ] **[2026-09-08 밤 신설 — 사용자 결정으로 옛 operator-sugar-plan.md에서 분리한 백로그 넷 — **[2026-10-16]** 원문은 `backlog/additional-operator-sugar.md`]** 릴리즈를 막지 않고, 문서 재개편 없이 이미 있는 슈거 그룹 절에 더해지는 것들(사용자: *"이미 구현된 슈거를 통해 먼저 문서화를 어느정도 다듬어 두면, 나중에 추가는 쉬워"*):
      - 분기 콤비네이터 `IfElse`(+ 그때 비교 `Eq`/`Lt`/`Gt`/`Lte`/`Gte`)와 컬렉션 계열 `Concat`/`Sorted`/`Filtered` — 순수 슈거지만 **타입 표면 결정이 필요**해 미구현(`backlog/additional-operator-sugar.md` "컬렉션 계열 후보" 절).
      - Attr 그룹 명시적 unset 유틸 — 오퍼레이터가 아니라 별도(`backlog/additional-operator-sugar.md` "Attr 그룹 명시적 unset 유틸" 절).
      - 중첩 평탄화 `State<State<T>>` → `State<T>` — 코어 로직 재검증이 필요(`backlog/additional-operator-sugar.md` "중첩 State 평탄화" 절).
      - **[2026-09-10 개명 — 사용자 결정 (b)]** `Operator.Index` → `Operator.Indexed<<V>>(key)`(`V`는 인덱스된 값의 타입, 결과 타입은 호출자가 준다; 소비자가 없을 때 이름을 갈라 둠, CHANGELOG BREAKING). 다음 둘은 백로그: (1) 키에서 결과 타입을 추론하는 타입드 `Indexed`(`Apply(Indexed<<Theme>>("key"))` → `State<string>`) — 지금 솔버로는 불가(`typing-limits.md` 8.15 실측); (2) **`Indexer(pick)`** — 픽 함수(`function(p) return p.Background end`)를 직접 받는 일반형(값이 프로퍼티가 아니라 맵일 수도 있어 `Indexed`와 분리, 사용자 제안 2026-09-10) — 픽 함수 반환에서 `V`를 추론할 수 있게 되면 그때 추가.
- [ ] **[2026-09-09 현황]** 문서 사이트 초안이 `docs/`에 커밋돼 있다(오버뷰·Getting Started·How-To·Reference·Quadnomicon + 에이전트 스킬 + Astro 사이트, 진입점 `docs/README.md`; 경위 `session/2026-09-09-01-docs-polish.md`). **`en/` 번역은 잠정 유보** — 사용자가 여러 번 보고 회사·실개발자 조언을 모두 처리한 뒤 시작(데이터 모이기 전엔 안 함).
- [ ] **[2026-09-11 신설, 사용자 아이디어 — 백로깅만]** 공개 문서에 "설계 기록(RFC)" 섹션(`research/rfc-docs-section-plan.md`) — 기능 제안자가
      "그 기능을 전에 어떻게 만들려 했나"를 스스로 볼 수 있게 `.claude/`의 계획 표면(`base/`·`archive/`·`research/`)을 가리키고, 공식 문서에서
      진입 링크를 준다(사이드바·색인엔 넣지 않는다 — 사용자). 계획서만 있고 페이지·빌드·사이트 설정 변경은 없다. 공개 범위·형태·기존 결정
      둘과의 충돌은 그 문서의 열린 결정(사용자 몫). 착수 시점은 문서 다듬기 뒤.
- [x] **[2026-09-11 신설, 2026-09-14 닫힘 — 사용자 결정]** 공개 문서에 후행 로드맵과 변경 이력 싣기(계획서 `archive/surveys/2026-09-11-roadmap-changelog-docs-plan.md`) —
      변경 이력은 2026-09-11 사이트에 반영됐고(`/changelog/`, 이후 `starlight-changelogs` 버전별 페이지로 안정화). **공개 로드맵 페이지는 만들지 않는다** —
      사용자: *"틀이 잡힌 로드맵은 이미 마일스톤 단위에서 끝났고, 뭔가 더 틀 잡아서 수행할만한게 없는 시점"*. 대신 사이트에 블로그를 두고 무엇을
      내려 하는지를 사용자 입장으로 적어 나가는 구상이 아래 항목이다.
- [ ] **[2026-09-14 신설 — 조사만]** 사이트 블로그(`starlight-blog`) — 계획서 `research/blog-plan.md`(플러그인 사실, 사이트에 붙일 때 걸리는 자리 여섯,
      사용자 결정 여섯). 착수 시점은 사용자 결정 뒤.
- [x] **[2026-09-10 완료 — 3.0.0 게시와 함께 최소본 신설, 사이트 링크]** ~~**[2026-09-08 신설, round7 Q39 사용자 결정 백로그]**~~ 루트 `README.md`(라이브러리 사용자 대면 — 한 줄 소개·설치·최소 예제·비교 링크) — *"루트 readme 는 그냥 백로깅에 두고싶음"*. 문서 사이트(`archive/surveys/2026-08-06-documentation-plan.md`)와 같은 시기(폴리싱·문서화 기간, 정식 릴리즈 전).
- [ ] **[2026-09-09 신설 — 루트 메모 정리에서 살린 아이디어]** 벤치마크 스위트(`bench.luau`류 — Slot:List 재정렬·대량 마운트 등 실측을 반복 가능하게). 지금은
  `audit/`의 일회성 실측뿐. ~~착수 시점 미정(관측된 병목이 생길 때).~~ **[2026-09-26 사용자 결정 — BREAKING 허용 주간 안에 착수]** 구조적 최적화가 호환을 깨야 한다면 4.0.0 전에 알아야 하므로, 이 주간에 실기기 실측을 여러 번 돈다 — 계획·문항은 `research/perf-measurement-plan.md`.
- [ ] **[2026-09-10 신설, 사용자 결정 — 잠정 백로그]** v1↔v2 브릿지의 GC 상호작용 실측 — `docs/overview/02-from-v1.md`가 "화면 단위 공존" 이관 틀에서
  v1 Store ↔ v2 `Source` 양방향 브릿지(경계를 넘는 값은 항상 평범한 값)를 지원 경로로 적는데, v2는 수명을 GC에 위임하고 구독을 약하게 잡으므로
  **v1 쪽 객체가 GC됐을 때 v2 쪽 구독이 그걸 무시(자동 해제)해 주는지**는 실측이 없다. 사용자: *"가장 큰 문제는 GC인데, 여기에서 예전에 언급했던 weakref
  같은 방식을 써서 v1이 gc된다면 무시해줄 수 있는지 실측 필요. 단 잠정 백로깅이 되어도 좋음. 당장은 가능한 것 부터 차근차근"*. 실측 전까지 문서는
  "브릿지 핸들은 화면 수명에 묶어 명시적으로 해제"로 안내한다.
- [ ] **[2026-09-09 신설, 사용자 메모]** 문서 스니펫의 인터랙티브 실행 — luau-web(JS)에 mock 백엔드를 물리면 웹 문서 페이지에서 사용자가 스니펫을 고쳐 돌려보며 배울 수
  있고(lune 문서가 쓰는 방식), 같은 장치로 스니펫 자동 실행 게이트를 웹 JS 단위로 달 수 있다. 사용자: *"지금은 web 백엔드가 없고, roblox 중점 문서라 무의미. 가능성만
  백로깅/검토"* — 웹 백엔드가 생긴 뒤 검토.
- [ ] **[2026-09-06 신설, 사용자 결정 백로그]** 컴포넌트 경계 flatten 슈거(`research/component-flatten-sugar-plan.md`) — round21 §4 Q2·`H-340`의 후속. 순수 슈거, 코어 변경 없음. 스캐폴딩 계획만 있고 사용자 답 대기.
- [ ] 범용 렌더 디버깅 도구로서의 quad-mock(Tween mock 등 동적 동작 포함,
      M1의 quad-base 테스트용 mock과는 별개)
  - [ ] **[2026-10-20 사용자 결정 — round15 Q193] 그 전 단계: 두 킷의 테스트 하네스(`test/support`)를 레포 안 공용 하나로.** 두 사본이 서로 없는 것을 하나씩 가진 채 갈라졌다(차이 98줄, 전부 덧붙이기). 합집합 하나를 두 킷이 상대 경로로 require하고, quad-mock은 그다음 출발점. **착수는 devui 독 등이 안착한 뒤** — 사용자: *"각자 필요한게 더 생길 수도 있고. 바꿀 부분이 더 쌓일 가능성이 없진 않다고 봐서. 어느정도 안착하면 그 때 작업하게"*. 경과 `.claude/qa-request/code-quality-review-round15.md` §4 Q193.
- [ ] **[2026-08-18 신설 — 사용자 아이디어, "아주 나중"]** 스크롤 최적화 외부 유틸 `quad-roblox-fastscroll`(`research/fastscroll-plan.md` — 선행 실측: `Visible=false`일 때 `AbsoluteSize`/`AbsolutePosition` 갱신 여부)과 스프링 물리 지속 업데이트 프리미티브 `quad-spring`(`research/spring-plan.md` — 참고 구현 `qwreey/spring.lua` 사용 가능성 확인). 둘 다 아이디어 단계, 설계 논의 전. **[2026-09-27 추가]** `todos.md` 4번·`project-context.md`는 이 둘을 quad-mock/quad-debug와 같은 급 백로그로 나열해 왔는데 여기엔 줄이 없었다(round13 E68).
- [ ] `quad-debug`/`quad-debug-roblox-plugin` — 실물 Instance→코드 위치
      역추적 Studio 플러그인(`research/debug-tooling-plan.md`). 위
      quad-mock과 목적이 다름(오프라인 검증 vs 실시간 라이브 관찰) —
      단 trace 이벤트 스키마를 공유할 여지는 있음, 그 문서 참고. M2/M3/M5
      구현 시 훅 확장 지점만 고려해두면 이 항목 자체는 지금 착수 불필요.
- [x] **[2026-09-09 완료 — `docs/how-to/08-migrating-from-v1.md` + `docs/overview/02-from-v1.md`]** v1 마이그레이션 가이드(`objectListClass.__newIndex` 오타 기능 재현
      테스트는 2026-08-13 세 번째 세션에 불필요로 해소됨 —
      `archive/question-resolved.md` 참고, v2엔 대응 개념 자체가 없음)
- [ ] Slot 형제 순서 보장(다중 백엔드 관점) — Roblox만이면 급하지 않음
- [ ] **[2026-09-07 신설, 회신 4차 Q6 사용자 확정]** `native*` 조합 기본 구현 — 백엔드가 여섯 op 중 이득 있는 것만 심고
      나머지(`nativeRemove` = extract+dispose 반복, `nativeMove` = extract+insert, `nativeSwap` = move 2회)는 base가
      조합해 주는 것. 정본의 약속은 코드 사실에 맞춰 철회했고(`slot-plan.md` "기본 구현(조합 폴백)" 절 배너), 셋째 백엔드가
      실제로 나올 때 착수. 사용자: *"있는게 맞다이고, 지금 필요하지 않고 없어도 치명적이지 않을 뿐"*.
- [x] **[2026-09-08 구현 완료 — 사용자 결정 "슈거를 먼저 간단히 만들어 놓고 다듬기", 문서화는 뒤로]** `Debounce.luau` + 시간 op 둘(base 스텁·Roblox `task` 배선·mock 가상 시계), Studio 실측 일치. 구현 중 정한 것은 그 문서 머리 배너가 소스(옛 `question.md` 0절 (a)~(j) — 같은 밤 회신으로 전부 닫힘). 아래는 착수 전 서술.
      **[2026-08-14 신설, 2026-08-19 설계 전부 해소 후 `base/`로 승격]**
      시간 기반 전파 게이트 `Debounce`/`Throttle`(`base/debounce-throttle-plan.md`)
      — 제어 핸들 설계까지 닫히면서 quad-base에 새 코어 메커니즘을
      추가하지 않는 **순수 슈가**로 확인됨(`Blocker`의 gated state + `Ref` +
      아래 주입 op 2개 위에 전부 얹힘, 그 문서 13절). **[정정, 2026-08-24]
      그 공용 `Gate` 추출은 M2(반응형 코어)에서 이뤄진다** — 2026-08-21에
      "게이팅 먼저" 결정으로 디스패치 쪽에 앞당겨뒀다가, 2026-08-24 마일스톤
      순서 교체(`archive/v2-initial-implementation/roadmap.md`의 M2 배너)로 반응형이 먼저가 되면서 앞당길 필요 자체가
      사라졌다. `Blocker`/`Debounce`/`Throttle`이 공유할 노드를 거기서 같이
      빼둔다(따로 하면 같은 설계를 두 번 함). **[2026-08-21] 표면 확정 —
      `state:Gate(setup)` 메소드**, `base/gate-plan.md`.
      프리미티브 자체는 그 위에 나중에 얹으면 되고 M0/M2를 막지 않음.
      주입 op 2개(`setTimeout(func, delay) -> Timeout` / `clearTimeout`,
      Roblox는 `task.delay`/`task.cancel`로 배선 — **인자 순서가 반대라
      주의**)가 `bindLifetime`/`canExecute`와 같은 base 범용 유틸 그룹에
      추가될 예정이라는 것만 M1 설계 시 인지. `os.clock()`은 Luau 표준
      라이브러리라 주입 대상 아님(단 절대 시각이 아니라 diff 전용)
- [x] **[2026-09-08 구현 완료]** `LifecycleHooks.luau`(훅 셋) + `Fallback.luau`(`Fallback`/`Traceback`, `base/fallback-plan.md` — 부분 트리 미회수는 같은 밤 UB로 닫힘). 아래는 착수 전 서술.
      **[2026-08-14 아홉 번째 세션 신설]** 생명주기 훅 슈가
      `OnCreated`/`OnRendered`/`OnDestroyed`(`base/lifecycle-hooks-plan.md`)
      — 각각 `PreRef():Callback(guard(fn))`/`PostRef():Callback(guard(fn))`/
      `Effect(function() return fn end)`를 반환하는 순수 팩토리 함수
      (**⚠️ [2026-08-26, 8라운드 `H-120`] `guard`는 생략할 수 없다** —
      `Ref` 콜백은 "등록 즉시 1회, 값이 nil이어도" 호출되므로 default 없는
      `PreRef()`에 맨 `fn`을 걸면 **생성 시점에 `fn(nil)`이 먼저 불려**
      `inst`를 바로 쓰는 콜백이 pre-pass 전에 죽는다.
      `guard(fn) = function(v, r) if v ~= nil then fn(v, r) end end` — **2-인자를
      그대로 흘린다**, `Ref` 콜백이 `fn(value, ref)`라 1-인자로 짜면 `Epoch`를
      조용히 삼킨다)
      3개라, 착수 시점에 그 문서의 코드 스케치를 그대로 옮기면 끝(새 타입/
      Dispatch 개념 없음, 패키지는 quad-base 확정). **설계는 확정됐지만
      구현은 형제 백로그(`quad-mock`/`quad-debug`/`Operator`/`Fallback`)와
      동급으로 맨 뒤** — 없어도 프리미티브를 직접 쓰면 되므로 기능 격차
      없음. 단 이들이 얹히는 `PostRef` 자신은 슈가가 아니라 디스패치
      코어의 일부라 **M8에서 `PreRef`와 같이 구현됨**(`archive/v2-initial-implementation/roadmap.md`의 M8).
