---
format: 1
title: quad-v2 전체 아키텍처 (현재 상태 요약)
description: quad v2 확정 결정 요약 — DOMless·pluggable 백엔드, quad-base/quad-roblox 패키지 경계와 소스 트리, error level·메시지 계약, debug 층, 네이밍·Luau 문법 관례. 설계는 여기서 먼저 시작.
keywords: [architecture overview, 설계 개요, source tree, 패키지 구조, error contract, naming convention]
status: active
---
# quad-v2 전체 아키텍처 (현재 상태 요약)

> **✅ [2026-08-13 열네 번째 세션] 재디스패치 모델(0-A)/Attr 이름
> 소유권(0-Z) 확정·반영 완료 — 아래 소스 트리도 갱신됨.** 이전 ⚠️ 배너가
> 경고하던 "옛 모델로 짜게 됨" 위험은 해소. 디스패치 코어는
> `base/bind-system-plan.md`에서 **`base/dispatch-core-plan.md`로
> 분리**됐고, `Tag`/`Attr`는 알고리즘까지 quad-base로 재배치됐음
> (엔진 op만 주입). 뒤집힌 옛 모델은
> `archive/dispatch-hintvalue-model-reversed.md`.

**상태**: base — 횡단 결정의 최종 상태 요약. 특정 기능 plan이 아니라 프로젝트
전체에 걸친 결정이라 완료 개념 없음. 근거가 된 원본 브레인스토밍은
옛 raw-userinput.md(사용자 원본 브레인스토밍 — 2026-09-11 사용자 판단으로 삭제, 내용은 이 문서들에 전부 반영돼 있음)(이 문서들로 나누기 전의 raw chain-of-thought
백업 역할 — **[2026-09-11 역전, 사용자 지시: initreq 제거]** 예전엔 옛 `initreq/`에 "안
옮기고 그대로 둔다"였으나, 그 폴더를 지우면서 **내용은 한 글자도 안 고친 채** 자리만
옮겼다). 현재 v1 구조는 `reference/quad-v1-architecture.md`,
비교 리서치는 `reference/comparison-fusion-vide.md`, `base/lifecycle-pattern.md` 참고.

## 한 줄 요약

quad는 이제 "스크립트"가 아니라 **라이브러리**다. DOMless Roblox UI 렌더러라는
정체성은 유지하되, 내부를 확장 가능하게 재구현한다. 프로덕트 하나를 빨리 내는 게
목표가 아니라 코드 퀄리티/지속 가능성이 목표 — 빠른 이터레이션보다 정확성이
우선.

## 확정된 결정

### 결정 1~7 — 렌더 방식·Class·팩토리·특수 키·Tag·스타일

1. **DOMless 유지, 하지만 pluggable 하게.** 가상 DOM 없이 즉시 Roblox Instance를
   만드는 기존 방식은 유지. 대신 key/value 바인드 디스패치, 렌더 백엔드를
   pluggable하게 만들어 확장성 확보(아래 4, 5번).
2. **Class는 이제 "특정 상태의 store를 받는 함수"** — v1의 `Class.Extend()`류
   OOP 스타일(메서드 체이닝, Getter/Setter) 대신 함수형이 기본. 체이닝은 store
   바인드처럼 정말 체인이 자연스러운 곳에만(`:` 문법) 남김. 타입 작성 난이도가
   OOP 스타일에서 너무 커진다는 게 이유.
3. **복사(clone) 구현 지양, 팩토리 함수로 대체.** v1의 metatable 체이닝(1-필드
   테이블을 계속 쌓는 방식, `reference/quad-v1-architecture.md` 참고)은 폐기.
   store 바인드에 대한 변경은 "전체 변경"으로 간주(UB 아님, 문서화된 의미론) —
   부분 복사/오버레이가 필요하면 팩토리 함수로 필요한 곳만 명시적으로 복사.
4. **PA님 스타일 특수 키 계속 지원**: `[AttrKey "Name"]`(옛 `Attribute`,
   2026-08-11 아홉 번째 세션에 그룹 `Attr(...)`와 이름 충돌 방지로
   리네임) 같은 특수 바인드 키, store 컴퓨티드 바인드도 가능해야 함
   (`retract`, 구 cleanup, `base/lifecycle-pattern.md` 참고). **[정정,
   2026-08-08 세 번째 세션]** `Tag`는 더 이상 `[Tag ""] = true` 해시 파트
   특수 키가 아님 — array-part 값 객체(`Tag(...)`)로 재설계됨,
   `base/tag-plan.md` 참고(`archive/tag-hash-key-model-reversed.md`에 구
   모델 보존). **[2026-08-11 아홉 번째 세션]** `Attr(...)`도 여러
   Store를 한 번에 attribute로 묶는 array-part 값 객체로 신설(`Tag`와
   동형), `base/attribute-plan.md` 참고.
5. **id 기반 전역 조회 폐지, Tag 시스템으로 대체.** v1의 `Store.GetObject(id)`/
   `Frame "id" {}`류는 더 이상 없음 — "id 매핑이 비현실적"이라는 게 이유.
   네임스페이싱 문제는 있지만 별도 네임스페이스 개념을 추가하면 라이브러리
   복잡도가 너무 올라간다고 판단 — 당장은 `CollectionService` 그대로 사용. **대신
   Ref가 도입됨** — 단 Ref의 용도는 "id로 조회"가 아니라 "외부에서 이미
   관리되고 있는 instance를 quad로 점진적으로 마이그레이션/래핑하기 위해
   직접 참조를 얻는 것"(`base/ref-plan.md`의 Ref 절 참고) — 둘을
   혼동하지 말 것.
   - **2026-08-04 6차: 네임스페이싱 충돌을 심각하게 안 보는 이유 확정.**
     충돌을 피해야 하는 단위는 보통 컴포넌트 단위로 나오고, 그 경우는 Ref로
     직접 참조를 얻으면 되므로 태그 자체의 전역 네임스페이스가 굳이 필요
     없음. 태그는 원래 주로 스타일링(스타일시트 셀렉터) 용도인데, 스타일시트는
     적용 위치가 트리 상위에 존재해야 하고 사용자가 직접 그 위치에 심어야
     하는 등 스크립팅으로 구성하기 어려워 quad 같은 UI 라이브러리에서는 잘
     안 쓰는 접근 — 그래서 스타일시트 대신 modifier kit을 제공하는 것(아래
     7번 항목의 modifier 우선순위 규칙 참고).
6. **함수지향 디폴트, `:` 체이닝은 예외적으로만.** 스토어 바인드처럼 체인이 정말
   편한 경우만 `:` 사용, 나머지는 외부 함수가 인스턴스를 인자로 받는 모양.
7. **Style(Default) 시스템 폐기.** 대신 modifier(spread되는 값, `...`으로
   풀리는 것)를 지향 — 함수형 modifier가 store 바인드를 받을 수도 있음.
   (초기 근거였던 "Roblox 자체 스타일시트를 쓰는 게 낫다"는 6차 라운드에서
   갱신됨 — 위 5번 항목의 6차 추가분 참고: 스타일시트는 적용 위치 제약과
   스크립팅 난이도 때문에 오히려 안 쓰기로 하고 modifier kit으로 대체함.)
   - **2026-08-04 세션: modifier 메커니즘 전체 확정, 상세는
     `base/modifier-plan.md`로 분리.**[정정: `research/`에서 `base/`로
     승격됨] 요지만: 런타임 pluggable 핸들러가
     아니라 디스패치 이전에 정적으로 flatten되는 값(핸들러 레지스트리 미참여,
     CSS cascade 문제 회피). Merge 우선순위는 "배열 순서상 나중 modifier가
     우선"과 "인라인 키는 modifier보다 무조건 우선"이라는 독립된 두 규칙(Lua
     테이블 리터럴이 배열/해시 파트 간 소스 순서를 보존 안 하므로 하나로 합칠
     수 없음). 값은 immutable — 체이닝 메소드(`:FontSize(...)`류)는 항상
     `table.clone` 후 반환, 원본 mutate 금지(형제 서브트리 오염/재렌더 드리프트
     방지, 비용은 무시 가능한 수준으로 확인됨).

### 결정 8~12 — 특수 이벤트·미구현 기능·멀티 타겟

8. **특수 이벤트는 특수 플러깅으로.** `PropertyChangedSignal`, `PropertyChangedEvent ""`
   같은 것들은 일반 이벤트 바인드가 아니라 pluggable 바인드 핸들러 중 하나로
   구현(`base/dispatch-core-plan.md`).
9. **Tracker 미구현.** v1의 소스 변경 감지 자동 재렌더 기능(hot-reload watcher,
   실제로는 `qwreey/quad@f867ccb:src/tracker.lua` — v1에서도 이미 `exports.lua`에
   연결 안 된 죽은 코드였음, `reference/quad-v1-architecture.md` 참고)은 렌더
   라이브러리 범위 밖으로 판단. 스토리북 구현체(https://ui-labs.luau.page/docs/getstarted)가
   이미 존재하므로 대체.
10. **lang 모듈 미구현, 분리.** 로케일/문자열 처리는 리액터블 라이브러리와
    별개 라이브러리로 존재해야 함(v1 `lang.lua`의 전역 스코프 버그 등은
    `reference/quad-v1-architecture.md` 참고 — 애초에 반면교사).
11. **커스텀 Signal 클래스 미구현.** 콜백 정도로 이벤트 바인드 뒤에 함수를
    넣는 것만으로 충분하다고 판단. (이전 초안엔 "rbvm의 Signal이 재사용
    가능해 보여 상충한다"는 메모가 있었으나 2026-08-04 검증 라운드에서 최종
    확정으로 재확인 — 더 이상 열린 질문 아님.)
12. **멀티 타겟(pluggable 백엔드) — 특히 GTK 지원까지 염두.** Roblox 전용 렌더
    기술(react.lua, Fusion)은 결국 외부 개발자 유인이 없어 발전이 더딜 거라는
    문제의식. 결과적으로 `quad-base`/`quad-roblox`로 나뉨(5차 라운드에서 확정된
    정확한 패키지 이름, 아래 "구현 착수" 절 참고) — base가 가상돔 없이도
    프로바이더 패턴으로 백엔드를 받는 인터페이스만 정의하고, 실제 Roblox 구현은
    `quad-roblox`가 담당.

### 결정 13~14 — 모듈 싱글톤과 pluggable 초기화

13. **모듈은 기본 싱글톤, `New()`는 추가 인스턴스가 필요할 때만.**
    **[재정정, 2026-08-19 — 이전 정정(`New()`→`Quad()` 전면 치환)이
    부정확했음, `/code-review high` 이후 사용자가 직접 바로잡음]** `New`와
    `Quad`가 이름이 다투는 게 아니다 — 이전 정정이 "미래 API 이름은
    `Quad()`"라고 단정하며 `New()`를 전부 `Quad()`로 바꿨던 게 틀렸다.
    사용자 원문: *"내가 말한건 Quad() 만 제공하면 항상 모든 Quad 요구처에서
    각각의 Quad() 를 수행해서 새로운 모듈 스코프가 나온다는게 문제였어.
    그래서 Quad 는 기본적으로 생성된걸 리턴하긴 하는데, Quad.New() 도
    제공하는거 어떻냐는거였음, 즉 New() 는 존재하고 기본 리턴은 New() 해서
    주는건데, 리턴 안에 New 필드가 있고 그 함수를 쓰면 하나의 새로운 Quad
    네임스페이스가 만들어지는식. 안 그러면 모든 컴포넌트를 나눈 모델
    등에서 Quad() 를 해서 새로운 모듈 스코프가 나와서, 래핑된 Quad() 를
    수행하는 부분을 따로 작성해두어야한다던가 해질꺼임."*
    - **`Quad`(`require`의 반환값, 호출 아님)는 이미 만들어진 기본
      인스턴스 자체다** — 모듈 로드 시점에 그 모듈 자신이 내부적으로
      `New()`를 한 번 불러 만든 결과를 그대로 top-level 반환값으로 내보냄.
      그래서 평범한 소비자는 아무것도 호출할 필요 없이 `require(quad)`가
      돌려준 걸 바로 `Quad.Dispatch`처럼 씀(지금 싱글톤 단계와 동일한
      접근 방식 — 달라지는 게 없음).
    - **`Quad.New()`가 명시적 opt-in으로 설계됨**(**구현은 아직 미착수** —
      지금은 싱글톤 단계라 `New` 필드 자체가 아직 안 노출됨, 바로 아래
      "M0 스캐폴딩에 주는 함의" 참고) — 다중 인스턴스화가 실제로 붙는
      시점엔 반환된 기본 인스턴스 **안에** `New` 필드(함수)가 생기고,
      이걸 실제로 호출하면 완전히 **별도의 새 Quad 네임스페이스**
      (자기만의 Dispatch 레지스트리 등)가 나오는 모양으로 짠다. Roblox +
      비-Roblox 프로바이더를 진짜로 동시에 써야 하는 드문 경우에만 이걸
      쓰게 될 것.
    - **왜 "그냥 `Quad()`를 부르면 새 인스턴스"로 안 하는가** — 컴포넌트를
      여러 파일/모듈로 쪼갠 실제 앱에서는 각 파일이 독립적으로 "Quad
      인스턴스 하나 줘"를 요청하게 되는데, 그 요청 방법 자체가 "새로
      만들기"라면 **파일마다 서로 다른, 서로 공유 안 되는 인스턴스**를
      만들게 되는 사고가 난다(Dispatch 레지스트리가 안 공유되는 등) —
      그러면 앱 전체가 하나의 공유 부트스트랩을 따로 작성해서 그걸 통해서만
      Quad를 얻도록 강제해야 함. `require`가 이미 인스턴스화된 기본값을
      주면 이 위험 자체가 원천적으로 없음 — 새 인스턴스가 필요한 그 드문
      경우만 명시적으로 `.New()`를 부르면 되므로 실수로 스코프가 갈라질
      일이 없다.
    한 Lua 스레드에서 Roblox/비-Roblox 프로바이더를 동시에 쓸 일이 거의
    없을 거라 판단해 지금은 `New()` 없이 싱글톤만 두고, 필요해지면 그때
    `New()`를 노출한다. **메커니즘도 이미 정해짐(2026-08-08 두 번째 세션,
    새 설계 아니라 기존 패턴의 자연스러운 연장)**: v1처럼 `require`를 감싸
    `Init(QuadId?)`로 격리 인스턴스를 만드는 방식은 안 씀 — 대신 지금 있는
    "팩토리가 `BaseModule`을 뮤테이션" 패턴(14번) 그대로, 매번 새
    `BaseModule` 테이블을 만들어 팩토리로 채우는 것뿐. 상세 근거는
    `base/dispatch-core-plan.md`의 "Dispatch는 프리미티브가 아니다" 절.
    **[정정, 2026-08-18 구현 전 QA]** 옛 서술은 그렇게만 하면 지금
    module-level state로 사는 모든 것(백엔드 슬롯 가드 — 당시
    `_initializedBy` 마커, **[2026-09-02]** `UseProvider` identity 락으로
    교체(`module-lifecycle-plan.md`) — 나 Dispatch
    레지스트리 등)이 **"자동으로" 테이블별 스코핑된다**고 했는데, 사용자
    판정은 다르다 — *"모듈이 하나의 인스턴스(dispatch 레지스트리 하나,
    canExecute 등 계약 필드 하나) 만 가지고 있다면 예. 단, 나중에 …
    require 를 감싸지는 않고 단순히 InitModule(module) 등을 받도록 각
    코드들을 약간 고쳐서 이것을 해결함."* 즉 **코드 변경 없이 자동으로**
    되는 게 아니라, module-level state를 참조하는 코드들이 모듈 인스턴스를
    인자로 받도록 **손을 대야** 한다 — `New()`가 실제로 호출되면(위 opt-in
    경로) 그 순간 만들어지는 새 `BaseModule` 테이블에 대해 이 손질이 필요.
    **지금은 `New()` 자체가 노출 안 된 싱글톤 단계라 `Quad.Dispatch`로
    바로 접근**한다. `New()` 자신이 내부적으로 어떤 형태로 조립되는지(v1
    스타일 `InitXxx(module)` 팩토리 체이닝, 타입 재익스포트)는
    `module-lifecycle-plan.md`의 "New()의 내부 구성" 절 참고.
    - **⭐ [2026-09-15 역전 — 공개 표면 (12) 사용자 결정] 가드를 둔다 — 단, 각 서브시스템이 스스로.**
      실측(mock 두 인스턴스): 의존성 간선은 인스턴스를 넘어도 멀쩡하고, 조용히 깨지는 건 **생명주기
      레지스트리가 인스턴스별**이라는 점(다른 인스턴스의 Effect를 결합하면 실행 자격이 없어 안 돎,
      이중 결합 검사도 갈림 — Roblox `LifetimeHandle`도 `install` 안 레지스트리). 그래서 아래의 "dep 쪽
      가드는 절반" 전제는 자리를 잘못 잡은 것이었다. 사용자: *"프로바이더 측 문제가 아니라 유저측
      문제고, 조용히 섞이면 디버깅이 치명적이게 힘들어서"*, 모양은 *"quad-base 는 단순히 …
      moduleIdentity 를 제공해. 그냥 테이블 하나고, 필요한 곳에서 끌어가서 붙이고 비교"* — 빈 테이블
      (GC에 영향 없게 모듈을 안 붙잡음), 저장 방식은 구조를 아는 구현자 몫(테이블이면 필드,
      userdata면 릴레이션). quad-base는 인스턴스별 Impl/메타테이블(Observer·Effect·State·Slot)에
      `_moduleIdentity`를 두고 받는 문(숫자 키 핸들러 셋·StateHandler·`:List` 데이터)에서
      `ModuleIdentity.luau`로 비교. 공유 잎 값(Ref·Blocker)과 백엔드 op 직접 호출은 못 봄 — 그 범위는 UB.
      아래 원문은 그 전 기록.
    - **⭐ [2026-08-31 `H-186`, 사용자 확정] 다중 `New()` 지원은 "같은
      인스턴스 안"이 전제다 — 인스턴스를 **가로지르는** 값 혼용(`A`의
      `Effect`에 `B`의 `Source`를 dep으로, `A`의 핸들을 `B`의
      `bindLifetime`에)은 **UB**. 막는 가드를 일부러 안 둔다 — dep 쪽
      가드는 절반만 막고(교차 `bindLifetime`은 base가 못 봄), 완전히
      막으려면 주입 op 계약까지 번진다. 문서화 대상
      (`archive/surveys/2026-08-06-documentation-content-map.md` §4 — `H-116` 두 벌 공존
      항목의 이웃), M5에서 실 백엔드가 둘이 되면 재검토("추후 생각해볼 점").
    - **M0 스캐폴딩에 주는 함의 — [2026-08-19] 정해짐, 실제로는 M0가 아니라
      `archive/v2-initial-implementation/roadmap.md` M1(실제 스캐폴딩)에 적용됨.** 레지스트리를 module-level
      upvalue로 직접 잡아두면 나중에 다중 인스턴스화할 때 전면 수정이
      된다는 우려가 있었는데, 바로 위에서 가리키는 InitXxx 패턴(각
      `InitXxx(module)`가 `module`을 upvalue가 아니라 **파라미터로 받아**
      뮤테이션)이 처음부터 그 형태다 — 나중에 바꿀 일 자체가 없게 M1
      스캐폴딩부터 이 모양으로 짠다. M0는 독립 스파이크 파일로 개별
      가설만 검증하는 단계라 이 구조 자체를 아직 안 씀(옛 ROADMAP 본문
      `archive/v2-initial-implementation/roadmap.md`의 "M0 — 스켈레톤 + 기술검증" 절 참고 —
      2026-09-07 재편으로 이동).
14. **pluggable 초기화는 팩토리 함수로.** rbvm처럼 네임스페이스 하나하나 수동
    init 하는 방식(`base/lifecycle-pattern.md` 5번 항목 참고)은 피하고,
    `InitRoblox(Module)` 같은 팩토리 함수가 생성된 모듈을 뮤테이션하는 도구를
    주는 방식.

## 구현 착수: 소스 트리 구조 확정 (2026-08-04, 5차 라운드)

**상태**: 소스 트리 레이아웃과 `quad-base`/`quad-roblox` 패키지 경계 확정 —
아래가 다음 세션에서 실제로 만들 구조. 지금은 문서 확정까지만, 실제
폴더/`wally.toml`/`project.json` 스캐폴딩은 다음 세션.

### 패키징 방식(모노레포, RbxUtil 선례 채택) — [2026-08-19 정정] 패키지 매니저를 wally에서 pesde로 전환.

원래는 wally 툴링 불안정(설치된 패키지의
타입 정보 단절·`luau-lsp` 심볼릭 링크 해석 문제)을 이유로 "최종적으론 독립
패키지로 쪼개고 싶지만 당장은 모놀리식"으로 타협했었는데, **사용자 결정
(2026-08-19): pesde로 간다** — dev-dependency를 1급으로 지원하는 등 wally보다
툴링이 낫다는 판단. **모노레포 자체의 모양(루트 통합 개발, 서브패키지마다
독립 게시)은 안 바뀜** — `Sleitnick/RbxUtil`이 wally로 하던 바로 그 패턴을
pesde는 **네이티브 workspace**(Cargo 워크스페이스와 동형: 루트
`workspace_members` + 멤버 간 `{ workspace = "scope/name", version = "^" }`
의존)로 처음부터 1급 지원하므로, wally가 안고 있던 타입 정보 단절 문제
자체도 이 전환으로 같이 해소됨 — **[2026-08-19 같은 날 후속 세션]**
pesde/rojo 바이너리를 이 샌드박스에 직접 설치해 `pesde install`/`rojo
build`까지 실제로 돌려 링크 결과를 확인 완료(`base/project-setup-plan.md`가
소스, 워크스페이스 의존성이 symlink로 연결되고 Rojo는 이를 투명하게
따라감).
실제 구현: 루트 `pesde.toml`(`private = true`,
`workspace_members = ["quad-base", "quad-roblox", "quad-types",
"type-version-check", "quad-error"]` — 다섯째 멤버는 **[2026-08-31 `H-231`]**) +
`quad-base/pesde.toml`/`quad-roblox/pesde.toml`/`quad-roblox-types/pesde.toml`/`quad-types/pesde.toml`
(**[2026-08-31 `H-234` 사용자 결정]** quad-base·quad-types는 `[target]
environment = "luau"`다 — 엔진 무관 코어·타입 계약이라 처음부터 roblox일
이유가 없었고, luau 의존(`quad-error` 등)이 `luau_packages`로 들어와 rojo
트리에서 빠지는 문제의 근본 해법. `roblox`로 남는 건 `quad-roblox`뿐,
경위는 `base/project-setup-plan.md`의 `H-234` 문단) + `type-version-check/pesde.toml`
(`[target] environment = "luau"`, 아래 참고), 툴체인은 `mise.toml`로 핀
(`rokit.toml`에서 전환, 2026-08-19 사용자 결정 — 더 범용적인 도구라는
판단, `base/project-setup-plan.md`의 "툴체인" 절 참고). **[2026-08-19 같은
날 후속]** `type-version-check`(`[target] environment = "luau"` — quad에
종속되지 않은 범용 패키지라 다른 멤버와 달리 roblox가 아님)는 워크스페이스
네 번째 멤버로 추가됐고, `quad-types`가 이것에 workspace 의존(자기 target이
roblox라 명시적으로 `target = "luau"` 지정 필요) — `base/quad-types-plan.md`의
"`type-version-check`" 절이 소스. 사용자가 나중에 독립 저장소로 분리할
예정(`HUMAN_TODO.md` 9번).
**[2026-08-19 같은 날 셋째 후속 세션]** `quad-roblox`는 `quad-base`가
아니라 **`quad-types`(구현 없는 타입 계약 전용 패키지)에만 workspace
의존** — `quad-base`는 런타임 주입 패턴(**[2026-09-02 `H-305` (d′)]**
현행 표면은 `quad:UseProvider(QuadRoblox)` — 옛 `QuadRoblox(Quad)` 직접
호출형에서 교체, `module-lifecycle-plan.md`)으로 **런타임
주입**받으므로 pesde 의존 선언이 필요 없고, 오히려 무거운 quad-base
전체를 dev-dependency로 두면 게시 후 소비자 환경에서 그 타입 전용
require가 크래시하는 문제가 있어 별도 패키지로 뽑음 —
`base/quad-types-plan.md`가 소스.
pesde는 "패키지 안에 `default.project.json`을 두지 말 것"이 컨벤션(그
파일은 소비자가 직접 만드는 sync 설정 몫) — 루트의 `default.project.json`은
이 규칙의 예외가 아니라 애초에 그 규칙이 가리키는 대상이 아님(워크스페이스
루트 자신의 통합 개발/테스트용, 게시되는 패키지 안이 아니므로).
`.luaurc`의 `aliases`는 여전히 **런타임 require에서 엔진이 지원 안 함**
(2026-08-19 이 세션에 커스텀 alias로 직접 재확인 — `require("@alias/x")`가
"could not jump to alias"로 실패) — 그래서 alias는 편집기 자동완성/타입체크용으로만
곁들이고, 실제 크로스패키지 require는 상대경로로 쓴다(단, `init.luau`
안에서는 평범한 상대경로가 아니라 **예약 alias `@self`**를 써야 함 —
`init.luau`는 require-by-string 상 "자기 폴더 자체"를 가리키므로 `./`가
아니라 `@self/`로 그 폴더 안의 형제 파일에 접근한다, 2026-08-19 사용자 지적
+ Luau RFC `abstract-module-paths-and-init-dot-luau`로 확인 — 실제로 이
세션의 `quad-base/src/init.luau`가 이 착오로 크로스파일 require가 전부
깨졌다가 `@self`로 고치고 나서야 정상화됨). 나중에 실제로 레포를 쪼갤 때는
Rojo `project.json`의 트리 매핑 규칙만 유지하면 되고, require는 그 시점에
한 번 기계적으로 바꾸는 정도로 감수.

### 패키지 경계:

`quad-base`는 다른 렌더 백엔드(GTK 등, 항목 12 참고)에서도
재사용 가능해야 한다는 전제 — Store/State/Source 온톨로지+전파뿐 아니라
**pluggable 디스패치 엔진 자체도 "인터페이스"로 base가 소유**한다(엔진마다
큰 구현을 중복하지 않기 위함 — rbvm이 relation을 하나로 통합하려 했던 것과
같은 동기). `quad-roblox`는 그 인터페이스의 **실제 구현체**만 제공.
**[2026-08-13 열네 번째 세션 확장] 이 원칙은 "값 타입"이 아니라 "부기가
엔진 지식을 요구하는가"로 가른다** — `Tag`의 참조 카운트와 `Attr`의
이름 claim/그룹 위임은 엔진과 무관한 순수 부기라 **핸들러째로 quad-base**,
백엔드는 `addTag`/`removeTag`/`setAttr` 세 op만 주입한다(웹에도
`className`/`data-*`라는 대응물이 있어서, 그러지 않으면 같은 알고리즘이
백엔드마다 복제됨). 반대로 Property/Event/OnChange는 Reflection·시그널
자체가 로직이라 그대로 백엔드 소속 — 상세 기준과 op 시그니처는
`base/dispatch-core-plan.md`의 "base가 소유하는 핸들러와 주입되는 엔진
op" 절.

### 소스 트리

```
quad/
├── .luaurc                      # 편집기 경험용 alias(런타임 비의존, `base/project-setup-plan.md` 참고)
├── mise.toml                     # pesde/rojo/luau-lsp/luau 버전 핀(**[2026-09-07 Q21]** selene 폐기, `luau` 0.734 핀 — `project-setup-plan.md` "`selene` 린터" 절)
├── pesde.toml                    # 워크스페이스 루트(private, workspace_members)
├── default.project.json         # 루트 통합 개발/테스트용 Rojo 프로젝트
├── quad-types/                   # 구현 없는 Quad 타입 계약 + CheckedQuad<T,Pattern> 버전체크(`base/quad-types-plan.md`)
│   ├── pesde.toml                 # type_version_check + quad_error workspace 의존(`ErrorNamespace` 타입 재export용 — `H-231`)
│   └── src/init.luau
├── type-version-check/           # quad에 종속되지 않은 범용 버전 패턴 매칭(`base/quad-types-plan.md` "`type-version-check`" 절) — 사용자가 나중에 독립 저장소로 분리 예정(HUMAN_TODO 9번)
│   ├── pesde.toml                 # [target] environment = "luau"
│   └── src/init.luau              # matchesPattern(런타임) + export type function CheckVersion
├── quad-error/                   # [2026-08-31 `H-231`, 사용자 설계] 레벨 태그 에러 유틸 — setFuncLevel(layer, ...fns) 맵(**[2026-09-08]** 가변인자 — 옛 `(fn, layer)` 폐기, nil 인자는 로드 시점 에러) + debug.info 스택 워크(최상단 하강)로 errorAt/errorBefore가 프레임 수 손 세기 없이 원하는 계층에 blame. type-version-check와 같은 지위(quad 비종속 범용, [target] environment = "luau"), quad-base가 workspace 의존(target="luau"). 태그 체계·기존 error 자리 이관은 round12 `H-231` §4가 소스
│   ├── pesde.toml                 # [target] environment = "luau"
│   └── src/init.luau              # 상태 없는 new(): Namespace(사본 분리 해법) + getToplevel. Namespace: setFuncLevel/getFuncLevel/getFirstMatch/getNearestMatch/errorAt/errorBefore/errorAtNearest/errorBeforeNearest(안쪽 스캔 쌍은 사용자 확정 이름)
├── quad-base/
│   ├── pesde.toml
│   └── src/
│       ├── Source.luau           # 값의 근원, 단일 지점. Source가 State를 구조적으로 만족(`__index` 델리게이션)
│       ├── State.luau            # 캐시만 하는 non-owning 핸들, state(state) 분기, `:Depend`(**[2026-09-15]** 옛 `:With`)/`:Compute`/`:Observer`(등록 즉시 1회 실행)/`:Gate`(`GateNode`, `ComputeNode`와 같은 층위 — `base/gate-plan.md`) 전부 여기 소속
│       ├── Observer.luau        # ⭐ [2026-08-25 신설, 7라운드 `H-99`] `Observer` 객체와 **`:Subscribe()`/`:WeakSubscribe()` 전역 레지스트리의 소유 모듈** — `EpochMap.luau`와 같은 이유로 `State.luau`에 묻지 않는다(`Effect`/`Gate`/leaf 핸들러가 전부 이 레지스트리를 본다 — **[2026-08-27 `H-144` (b)]** `Effect.luau`는 이 두 테이블과 `canBound`만 공유하고 네 진입점 본문은 자기 것)
│       ├── EpochMap.luau         # 재사용 가능한 Epoch 부기 객체(`:Update`/`:Refresh`/`:Sync`/`:TrackFrom`) — `State.luau`에 묻지 않고 별도 모듈, `GateNode`/`State`/`Effect`가 전부 씀(`base/state-epoch-plan.md`)
│       ├── Store.luau            # source 집합체, dot-access로 Source 그대로 반환(**평범한 레코드 필드** — 타입 함수 안 씀). **[2026-08-25]** 생성은 **명시적 초기화**(타입 인자에 `Source<T>` 직접, `defaults`에도 `Source(v)` 직접 — 옛 lazy `__index` 폐기), 동적 키는 `:Of<<T>>(name)` 하나(옛 `GetDynamic` 흡수), `:Names()`, 예약 키 진단용 `CheckReservedKeys<keyof<T>>`(**[2026-08-26 `H-112`]** 옛 이름 `CheckReserved`는 `T`를 통째로 받아 실사용 `T`에서 안 돌았다 — `base/store-plan.md`)
│       ├── Blocker.luau          # 값 기반 emit 지연/합치기(`base/blocker-plan.md`) — 위 `state:Gate`의 `GateNode` 위에 얹히는 **정책**, 바닥부터 짜지 않음
│       ├── Debounce.luau         # **[2026-09-08 구현]** `Init(module)` — `Debounce{}`/`Throttle{}` 시간 게이트 정책(`base/debounce-throttle-plan.md`): `state:Gate` + 게이트당 사적 `Blocker` + 주입 `setTimeout`/`clearTimeout`, 구현은 하나(`reset` 한 비트), 팩토리는 `__apply` 메소드형 + `:Flush()`/`:Cancel()` 브로드캐스트(weak 레지스트리)
│       ├── Tag.luau              # **[2026-09-03 `H10-1` 재편 — M10 편입]** 값 타입+immutable clone 체이닝(`Tag(...)`/`:Added`/`:Removed`/`:Contains`/`:Apply`/`Merged`/`:Names`) **+ 참조 카운트 `TagHandler`+FALLBACK 자기 등록까지 이 한 파일**(`H-278` 형 — 옛 `Dispatch/Tag.luau`+`TagFallback.luau` 분할 폐기, "FallbackHandler"는 등록 엔티티 이름으로만). 엔진 호출은 주입된 addTag/removeTag(`base/tag-plan.md`)
│       ├── Effect.luau           # `Effect(fn, ...deps)` — deps 없으면 설치1회+leaf사망시 정리, 있으면 dep마다 약하게 등록해 재실행 — **[2026-09-30 round13 3′]** State/Source dep은 `Effect` 자신이 그 dep의 약한 `_subs`에 직접 들고(`_receive`, 옛 내부 Observer·`onStateFire` 폐기), `Ref`만 `:WeakCallback`(`onRefFire`, `H-107`); 강한 주인은 항상 `_deps`(`base/effect-plan.md`)
│       ├── Ref/                  # **[2026-09-07 패밀리 접기 — 사용자 결정 `archive/surveys/2026-09-07-source-layout-plan.md` 4절 (a)]** 옛 `Ref.luau`+`PreRef.luau`+`PostRef.luau`(한 줄 팩토리 둘 — 공개 이름이라 흡수 대신 폴더)
│       │   ├── init.luau          # 범용 값 박스(.Value/.Revision 읽기 + :Set()/:WeakCallback()/:Callback()/:Uncallback()/:Wait()/**[2026-09-08]** :Unwrap()(nil 벗김, `ref-plan.md` "`:Unwrap()`" 절); `Epoch`를 만족 — `base/ref-plan.md`. **[2026-08-27 `H-128`]** `:Wait`·핸들러 뺀 최소형은 M2 공통 기반), `Ref(default)`를 children 배열 숫자 슬롯에 직접 놓으면 (v=Ref) 매치 핸들러가 바인드 — 별도 CreatedRef 래퍼 없음
│       │   ├── PreRef.luau        # Ref 런타임 재사용 + children 배열 전용, Modifier/Store 타입 차단, 호이스팅되는 pre-pass 특수화(별도 파일, `ref-plan.md` "PreRef 신설" 절, 2026-08-07 여섯 번째 세션에서 분리)
│       │   └── PostRef.luau       # PreRef의 거울상 — 같은 Ref 런타임/제약, 같은 pre-pass가 수집만 하고 두 패스가 전부 끝난 뒤 fire(`ref-plan.md` "`PostRef`" 절, 2026-08-14 아홉 번째 세션 확정)
│       ├── Debug/init.luau       # [2026-08-24 `H-47`] M1에서 **이미 커밋됨** — `InitDebug(module)`, `module.debug = false`(`base/project-setup-plan.md`) + **[2026-10-20 round15 `H-915`]** 비공개 필드 `module._debugPrint`(아래 `DebugPrint.luau` 함수 — spec·하네스가 `getfenv(q._debugPrint)`로 진단을 가로챈다)
│       ├── DebugPrint.luau       # **[2026-10-20 round15 `H-915`·Q190 사용자 결정]** `q.debug` 진단의 한 채널 — 모든 줄에 `[quad debug] ` 접두. quad-roblox는 별 패키지라 `Tween.luau`에 같은 접두의 짝을 두고 `Animate`에 넘긴다
│       ├── Slot/                 # **[2026-09-07 패밀리 접기 — 사용자 결정 `archive/surveys/2026-09-07-source-layout-plan.md` 4절 (a)]** 옛 `Slot.luau`(1180줄, `Init(module)` 하나) + `Dispatch/Slot.luau`를 한 폴더로 — 상호 재귀는 `Slot/init.luau`가 만드는 내부 표 `S`를 통한 늦은 조회(`S.fn(...)`)로, 전방 선언 대신. 하위 파일은 전부 `function(S, module)`로 설치된다. 이전 값 타입 본체 서술: [2026-08-24 `H-46`] 값 타입 본체 — 생성자(**[2026-08-27 Q2]** `Length`·`Offset`·`_baseObserver`를 여기서 만든다, 파괴는 `_destroyed`), 공개 CRUD, `:List`/`:Single`, `raw*` 세트(**[2026-09-03]** + 공용 꼬리 `vacate`/게이트 `maybeRecompute`/`collectLeaves` — `slot-plan.md`의 raw 3형제 의사코드 주석이 소스), `wrapElement`/`unwrapElement`, `attachSlot` 3형제, `elementOwner`/`claimOwner`/`releaseOwner`, `dispose`, `Detach`/`KeyGone`(`base/slot-plan.md`). 다른 값 타입과 같은 대칭 — 아래 `Slot/Handler.luau`는 핸들러/부기만
│       │   ├── init.luau          # 프렐류드(`Detach`/`KeyGone`/`isSlot`) + `Init(module)`: `Slot_mt`·`S` 조립 → 하위 다섯 설치 → 공개 `Slot_mt` CRUD·게이트(`assert*`/`checkIndex`/`prepareElements`)·`Slot(initial)` 생성자·`dispose`·module 노출·`_slotInternal`·`Handler` register·태깅
│       │   ├── Owner.luau         # `elementOwner` 소유권 레지스트리 — `claimOwner`/`claimOwnerAt`/`releaseOwner`
│       │   ├── Elements.luau      # 요소 게이트 — `wrapElement`/`unwrapElement`(H-40 화이트리스트, State→래퍼 Slot)·`destroyElement`·`collectLeaves`/`leavesOf`
│       │   ├── Tree.luau          # 트리 마운트·해체 — `materializeSlotTree`/`mountSlotTree`/`markMountedTree`/`attachSlot`/`teardownTree`/`unmountSlotTree`/`destroySlotTree`·`makeBaseObserver`·`releaseSugarWrapper`
│       │   ├── Raw.luau           # 물리 조작 + 부기 — `raw*` 세트·`spliceArrays*`·`vacate`·`maybeRecompute`·`releaseElement`·`indexOfRaw`/`getDetached`(raw*는 이미 래핑된 요소만 본다)
│       │   ├── List.luau          # `:List`/`:Single`/`_activateList`(`settle`·`reconcile` 로컬 클로저)·`checkListInstall`
│       │   ├── types.luau         # **[2026-09-07 Q29 사용자 결정]** 내부 표 `S`의 타입 `SlotInternal` — 내부 구현 타입은 quad-base(여기), 외부 계약만 quad-types. 형제는 `S.x`를 직접 읽는다(재캡처·래퍼 없음)
│       │   └── Handler.luau       # (옛 `Dispatch/Slot.luau`) SlotHandler — 마운트/언마운트 + 그 자리 Length/Offset 부기(값 타입 본체는 위 top-level `Slot/init.luau`)
│       ├── Attr/            # **[2026-09-07 패밀리 접기 — 사용자 결정 `archive/surveys/2026-09-07-source-layout-plan.md` 4절 (a)]** 옛 `Attribute.luau`+`AttributeKey.luau`
│       │   ├── init.luau          # **[`H10-1` 재편]** 그룹 값 타입+API(`Attr(store1, store2, ...)`/`Merged`/`Overridden`/`:NameMap`, `Tag`와 동형) **+ `AttrGroupHandler`+FALLBACK 자기 등록까지 이 한 파일** + **[2026-09-03]** 타입드 스칼라 슈가 `StringAttr(name, value)`/`Number…`/`Boolean…`(= 단일 항목 그룹, raw 값 타입 검사·nil 거부) (`base/attribute-plan.md`)
│       │   └── Key.luau           # (옛 `AttributeKey.luau`) **[`H10-1` 재편]** 단일 키 `AttrKey(name)`(**[2026-09-03]** 무타입 프리미티브 — 제네릭 폐기, 스칼라 패밀리는 `Attr/init.luau`의 배열부 슈가로 이동) + 이름별 weak 캐시 **+ `AttrKeyHandler`(이름 claim)+FALLBACK 자기 등록까지 이 한 파일** — 엔진 고유 타입 패밀리(Color3Attr류)만 백엔드 소속(`base/attribute-plan.md` "패키지 배치" 절)
│       ├── Dispatch/
│       │   ├── init.luau          # process 엔진 — `chains`(inst,k별 인덱스 배열, 슬롯마다 {handler, retractor}) + 하강 diff(핸들러가 같으면 그 자리 클로저에 새 값을 넘기고 재process, 다르면 그 자리부터 retractFrom) + 3-인자 `retractFrom(inst,k,index)` (`dispatch-core-plan.md` "Dispatch 체인" 절, 2026-08-08 신설 → 2026-08-13 다섯 번째 세션 인덱스화 → 같은 날 열네 번째 세션 하강 diff)
│       │   ├── Diagnostics.luau    # **[2026-10-20 round15 `H-902`, 범위 한정]** 매치 실패 메시지 빌더 셋(`brandNamesOf`·`brandNameOf`·`noMatchMessage`) — `Init` 클로저에서 뗀 순수 조각(모듈의 등록 브랜드 술어와 `DispatchHint` 브랜드만 읽음). 레지스트리·버킷은 `getHandler`와 가변 상태를 나눠 `init.luau`에 남음, `drive`는 `research/drive-hook-plan.md` 결정 뒤
│       │   ├── Handler.luau        # 핸들러 계약 타입(isHandlable/priority/process — process가 자기 retract 클로저를 반환) + **[2026-10-01]** frozen 마커 센티널 생성자 `sentinel`(옛 `Dispatch/None.luau`에서 — `None`·`ProcessedModifier`·`ProcessedPreRef`/`PostRef`가 쓴다; 잎이라 최상위 `None.luau`(Dispatch를 require)와 `Dispatch/RefPrePass.luau`·`Dispatch/Modifier/init.luau` 양쪽이 순환 없이 닿는다)
│       │   ├── Modifier/           # **[2026-09-07 패밀리 접기 — 사용자 결정 `archive/surveys/2026-09-07-source-layout-plan.md` 4절 (a)]** 사용자: *"Modifier 는 예외적으로 dispatch 안에서 정의되는 객체일 필요가 있는듯"* — flatten이 `drive`의 첫 단계(round17 Q4 (a))라 Modifier는 값이라기보다 drive의 입력 형식. 옛 `src/Modifier.luau`+`Dispatch/Modifier.luau`
│       │   │   ├── init.luau        # (옛 `src/Modifier.luau`) flatten-before-dispatch, immutable 체이닝, 제네릭 `__index` 필드 setter 합성 + `:Apply`/`:Peek`/`Overridden`(`base/modifier-plan.md`) — **[2026-09-04 M7 단위 ① 구현]** 값 런타임 전부(콜러블 `Modifier()`, 예약 메소드 우선 `__index`, 내부 저장소 `FieldsKey` 이중 clone·frozen, 4분기 setter, 핸들러 계층 값 error, round17 `H-309`); **[단위 ② 구현]** `flatten`·`ProcessedModifier` export도 이 파일(`H-311`) — 호출은 `Dispatch/init.luau`의 `drive` 첫 pre-pass
│       │   │   └── (Handler.luau 없음) # **[2026-10-01 삭제]** 옛 `Dispatch/Modifier/Handler.luau`(그 전엔 옛 `Dispatch/Modifier.luau`) — `ProcessedModifierHandler`(`H-35` nop 말단)는 이제 `Dispatch/init.luau`가 지역 공장 `addProcessedHandler`로 `Processed*Ref` 둘과 같이 직접 등록한다(센티널 `ProcessedModifier`는 위 `init.luau` export 그대로)
│       │   ├── (StateHandler·None 없음) # **[2026-10-01 사용자 결정 — 최상위로 이동]** 옛 `Dispatch/StoreBind.luau`·옛 `Dispatch/None.luau`는 값의 핸들러라 아래 최상위 `StateHandler.luau`(**[2026-10-02 round14 Q175]** 옛 이름 `StoreBind.luau`)·`None.luau`로 갔다(등록은 각각 `State.luau`·`None.luau`의 Init — `H-278`). 옛 `None.luau` 줄이 함께 적던 `Void` 배치 근거(**[2026-08-28 `H-162`]** `Void`를 최상위 `init.luau`에 정의하면 `Dispatch/init.luau`가 파일 스코프 `local NOOP = Void`로 쓰므로 순환 require — 그래서 의존 없는 잎 `Void.luau`)는 그대로 유효. `NilHandler`(숫자 키의 진짜 `nil` — 빈 자리)는 Dispatch에 남아 `Dispatch/init.luau`가 등록
│       │   ├── (Leaf.luau 없음)    # ⚠️ [2026-09-01 `H-278` 사용자 확정 — 2026-08-08 배치 확정 역전] leaf 매칭 Handler와 동적 경로 가드는 **값을 선언한 모듈이 자기 Init에서 등록**한다("각 객체를 아는 곳은 각 객체가 선언된 곳"): Observer/Effect 몫은 `Observer.luau`/`Effect.luau`의 `registerDispatchHandlers`(결합 핸들러가 `ObserverLeafHandler`/`EffectLeafHandler` 둘로 갈라짐 — 값 공간 배타라 동등), M8의 Ref/PreRef/PostRef 몫은 `Ref/init.luau`로 감. ~~None 쌍만 `None.luau`에 남는 이유는 None이 Dispatch 자신의 개념이라서~~ **[2026-10-01 사용자 결정]** None·StateHandler도 값의 핸들러로 보아 최상위 모듈의 Init이 등록한다(위 `(StateHandler·None 없음)` 줄); Dispatch에 남는 것은 `NilHandler`와 `Processed*` 셋뿐
│       │   ├── (Tag/AttrKey/Attr 없음) # **[2026-09-03 `H10-1` 재편]** 이 세 핸들러 파일 분할은 `H-278` 이전 서술 — 실물은 위 top-level `Tag.luau`/`Attr/Key.luau`/`Attr/init.luau`가 값+핸들러+FALLBACK 자기 등록을 전부 가진다(알고리즘 서술은 각 base 문서 그대로 유효)
│       │   ├── Spread.luau         # **[2026-10-20 3.4.0]** `Raw.Spread` 런타임 — 깊이 1·먼저 자리 잡은 것이 이김·`:Append`·잠금·debug 경고, `drive`의 첫 선처리 `expand`(Modifier `flatten` 앞), 내부 브랜드 `SpreadBrand`(`base/surface-plan.md` 3절)
│       │   └── RefPrePass.luau     # **[2026-10-20 round15 `H-904` 이름 변경 — 옛 `Dispatch/Ref.luau`; `Ref/init.luau`와 같은 `@self/Ref`로 읽혀 혼동]** **[2026-09-04 M8 단위 ②, round18 `H-319`]** PreRef/PostRef pre-pass(`drive`의 (a): 호이스팅 fire·수집·`Processed*Ref` 소진) + `firePostRefs`((c): 본체 루프·배치 종료 뒤) + 센티널 `ProcessedPreRef`/`ProcessedPostRef`(그 nop 핸들러 둘은 **[2026-10-01]** `Dispatch/init.luau`가 `ProcessedModifierHandler`와 같은 지역 공장으로 등록). Dispatch 소유인 이유는 센티널이 Dispatch의 개념(drive 단계의 소진 자리)이고 `Ref/init.luau`가 Dispatch를 require하므로 순환 회피. leaf 핸들러·가드 둘은 `Ref/init.luau`(`H-278`)
│       ├── Bookkeeping.luau       # ⭐ [2026-09-01 `H-277` 사용자 확정 — Dispatch에서 분리] Length/Offset 부기 서브시스템 — `InitBookkeeping(module)`이 사적 `module._bookkeeping`(getBookkeeping/getBlocker/getOffsetAt/recompute/setLength/setOffsetSource/**[2026-09-07 Q3 ③]** setEmpty(None/0 쌍 한 본문, round3 `H-434`로 자체 checkPosition) + `H-256` checkPosition)을 설치. 의존 방향 {Slot, Dispatch} → Bookkeeping(부기는 둘 다 모름 — SlotBrand 프로브는 브랜드 잎 판별). 공개 호출 표면은 `quad.Dispatch.*` 그대로(같은 함수 객체 재노출, 래퍼 없음 — `H-39`/`H-25` 계약 유지), M6의 Slot은 `_bookkeeping`을 직접 씀 **[2026-10-01 사용자 결정 — round13 Q152 후속]** 배치 Blocker 조회 `getBlocker`는 공개 `q.Bookkeeping`에서 빠졌다 — 내부 이름 `_getBlocker`(Slot·`drive`만; 닫기 재계산이 비공개라 공개 게이트는 "켤 수는 있는데 제대로 닫을 수 없는" 표면이었고, 정당한 외부 쓰기 사용처가 없었다 — 공개는 따로 결정된 적 없이 `H-25` 타입 규칙·공개 표면 (30) 이동에 실려 왔다).
│       ├── ErrorNamespace.luau    # **[2026-08-31 M3 `H-231`]** 공유 에러 네임스페이스 인스턴스(`quad-error` 위의 `QuadError.new()` 한 벌 — 태그 맵·`errorBefore`/`errorBeforeNearest`/`setFuncLevel`; 최상위 `init.luau`가 `errorNamespace`로 재export, 백엔드·플러그인은 이걸 받아 태깅)
│       ├── NotInstalled.luau      # **[2026-09-07 post-implementation round1 Q3 ②]** `notInstalled(name, what, hint?)` — 백엔드가 설치해야 하는 op의 안내 스텁 팩토리 한 본문(`Tag.luau`/`Attr/Key.luau`/`LifetimeHandle.luau`가 위임; 메시지 `"<name> is not available"`, `errorBefore` 최외곽 — `H-378`)
│       ├── Void.luau              # **[2026-08-28 `H-162`]** `return function() end` 한 줄 — 단일 no-op. 의존 없는 잎(`Brand`/`Relate`와 같은 급 — **[2026-10-01]** `None.luau`는 이제 Dispatch를 require하는 값 모듈이라 이 급이 아니다), `Dispatch/*`·핸들러·최상위 `init.luau`가 require
│       ├── None.luau              # **[2026-10-01 사용자 결정 — 옛 `Dispatch/None.luau`]** 센티널 `None`(identity 판정, `H-300` 마커 필드 — 생성자는 `Dispatch/Handler.luau`의 `sentinel`) + `Init(module)`: `module:RunInit(InitDispatch)` 뒤 `NoneHandler`(재귀만 — `v==None`을 `nil`로 `index + 1`) 등록(`H-278` — Effect/Observer와 같은 모양). 최상위 `init.luau`가 값을 재export하고 `module:RunInit(None.Init)`. 정본 `dispatch-core-plan.md`의 "`None` 센티널" 절
│       ├── StateHandler.luau      # **[2026-10-02 round14 Q175 개명 — 옛 `StoreBind.luau`, 핸들러 `name`도 `"StoreBind"` → `"StateHandler"`; 2026-10-01 사용자 결정 — 옛 `Dispatch/StoreBind.luau`]** State 값의 핸들러 — 언랩해 `index + 1`로 재디스패치(범용, 엔진 무관) + `assertAcyclicChain`(Quad0070 사슬 순환 검사 — Slot 원소 경로도 씀; **[2026-10-06 round14 Q173]** `q.debug`일 때만). 등록은 `State.luau`의 `Init`(`RunInit(InitDispatch)` 뒤 `StateHandler.register`) — round13 §0 Q3 (a)(InitDispatch 꼬리 등록)의 역전
│       ├── DebugKeyFilter.luau    # **[2026-10-01 round13 Q135 후속 — 사용자 결정]** `register(dispatch, name, kindOf)` — `debugOnly` 문자 키 경고 필터 팩토리(NORMAL + 2, `keyType = "string"`, 경고 뒤 `false`, 같은 (inst, key)는 한 번). 브랜드 지식은 없다 — Ref 가족·Observer·Effect·Slot·Tag·Attr가 자기 Init에서 `kindOf`로 등록(`H-278`). `Dispatch/` 폴더 규칙(코어와 drive 단계만) 밖이라 최상위 잎. 정본 `dispatch-core-plan.md`의 `debugOnly` 항목
│       ├── Brand.luau             # **[2026-08-28 M2 첫 단위]** **[2026-09-07 사용자 결정]** `Brand()` 팩토리는 quad-types로(`QuadTypes.Brand` — 패키지마다 자기 브랜드를 만들 수 있게), 여긴 **quad-base 브랜드 인스턴스 전부**(`EpochBrand`를 `Source`/`Ref`/`GateNode`가 공유하므로 타입 모듈마다 두면 순환 require) + `is*` 술어(타입이 생길 때 그 술어를 여기 추가, 최상위 `init.luau`가 재export; `TweenBrand`/`isTween`은 Tween과 함께 quad-roblox `Brand.luau`로). 의존 없는 잎(`base/brand-plan.md`). **[2026-10-01]** 내부 능력 브랜드 `BindableBrand`(술어·`q.` 재노출 없음 — Observer/Effect가 자기 브랜드 옆에서 등록, 아래 `LifetimeHandle.luau` 줄)
│       ├── Relate.luau            # inst를 weak 키로 하는 범용 릴레이션(`SetWeak`/`GetWeak`/`SetStrong`/`GetStrong`), 비싱글톤 생성자(`base/relate-plan.md`) — 구 PerInstanceState/perInstanceState 대체
│       ├── ImplRegistry.luau      # **[2026-08-31 `H-206`]** 인스턴스별 임플 저장 접근 `implsOf(module)`(`module._impl`, `H-181`) 한 벌 — State/Observer/Effect에 verbatim 세 벌이던 것을 잎으로 추출(순수 데이터 접근, 내부 전용 — `init.luau` 재export 없음)
│       ├── LifetimeHandle.luau    # `bindLifetime(inst,value)`/`unbindLifetime(value)`/`canBound(value)`/`canExecute(value)` 탑레벨 함수 "인터페이스"(타입/계약만) — **[2026-08-28 M2 첫 단위]** `InitLifetimeHandle(module)`이 모듈 인스턴스에 영어 `level 2` 에러 스텁 4종을 설치하고 백엔드가 덮어쓴다, `Relate`는 안 쓴다(그건 아래 quad-roblox 실 구현 몫 — `base/lifecycle-pattern.md`). **[2026-09-18 round11 Q59]** 넷은 이제 이 파일이 직접 구현하고 백엔드는 hold op 넷만 심는다(스텁은 그 넷과 엔진 op 몫 — `lifecycle-pattern.md` "(1-2)" 절). **[2026-10-01 내부 정리 — 사용자 결정]** 값 타입도 모른다 — `isObserver`/`isEffect` 분기 대신 `BindableBrand` 회원의 훅(`_assertBindable`/`_afterBind`/`_beforeUnbind`, 있는 것만)과 계약 필드 `Subscribed`만 본다. 각 객체를 아는 곳은 각 객체가 선언된 곳(`H-278`)의 연장 — 훅 본문은 `Observer.luau`/`Effect.luau`가 각자 가진다(`backlog/bindable-brand-publication.md`)
│       ├── LifecycleHooks.luau    # **[2026-09-08 구현]** `Init(module)` — OnCreated/OnRendered/OnDestroyed: PreRef/PostRef/Effect를 반환하는 순수 팩토리 슈가(`base/lifecycle-hooks-plan.md`), nil 가드 래퍼(`H-120`), 새 타입/Dispatch 개념 없음
│       ├── Context.luau           # **[2026-09-08 구현]** `Context()`/`Context.Provider(name?)` — props로 직접 넘기는 명시적 타입드 가방(`base/context-plan.md`), `Get` 없으면 에러·`Peek` nil, 의존 없는 잎
│       ├── Operator.luau          # **[2026-09-08 구현]** `Operator.*` 연산자 콤비네이터(`base/operator-plan.md` 머리 배너가 범위 소스) — 전부 `factory(self)` + `:Apply`, 의존 없는 잎
│       ├── Fallback.luau          # **[2026-09-08 구현]** `Fallback`/`Traceback` — `pcall`/`xpcall`+`debug.traceback` 위의 순수 함수 둘(`base/fallback-plan.md`), 의존 없는 잎
│       ├── BackendStubs.luau      # **[2026-10-20 3.4.0, round15 `H-929`]** 백엔드가 깔 최상위 이름 여덟(`Elem`·`Modifier`·`Spread`·`Mapper`·`OnChange`·`OnEvent`·`Out`·`ForClasses`)의 표와 `Quad0108` 스텁 루프
│       ├── ModuleIdentity.luau    # **[2026-10 — 위 "moduleIdentity" 문단]** 인스턴스 신원 비교 — 받는 문(숫자 키 핸들러 셋·StateHandler·`:List` 데이터)이 다른 `NewModule()` 인스턴스의 값을 거부
│       ├── Claim.luau             # **[2026-09-02 M5 단위 ④]** `Claim(inst, desc)` + `Raw.Mapper`(**[2026-10-20 3.4.0]** 옛 `newMapperClass`)/`MapperRoot`(본체는 quad-base — 순회·부기 전반, 프로바이더는 `nativeClaim`/`nativeFindChild` 핸들만; `base/claim-plan.md` §9의 "위치 반영은 M5 착수 때" 이행)
│       └── init.luau          # 패키지 최상위 export — `Quad` 값 테이블(`NewModule`(**[2026-10-20]** 옛 `New`)/`Raw`/`Source`/…/`None`/**`Void`**(재export — 정의는 위 `Void.luau`, `H-162`))
├── quad-roblox-types/  # [2026-11-05] quad-roblox의 공개 타입만 — 킷은 이것과 quad-types만 런타임에 의존한다(`research/kit-packaging-plan.md` 4.5절)
│   └── src/
│       ├── init.luau          # 패키지 진입점 — 공개 타입 재수출 + `RobloxExtension`(quad-roblox `init.luau`가 다시 내보낸다)
│       ├── types.luau         # 공개 타입 단일 파일 — `Tween<T>`/`TweenData<T>`/`TweenView<T>`/`TweenOptions<T>`/`ModifierFieldOut<T>`/`NewChild` 등(옛 자리 quad-roblox `types.luau`)
│       └── Surface/
│           ├── init.luau      # 타입 함수 `Build(mode, class, policy)` + 공개 별칭(`Props<C>`·`Modifier<C>`·`ModifierInto<C>`·`Spread<C>`·`ModifierField<T>` …)·`Surface<CM,MM,P,MP>`·`BuiltinSurface`
│           └── Data.luau      # **생성 산출물(데이터만)** — `scripts/gen-d.py emit`: 클래스 맵 둘·DenyIn·DenyWriteIn·Inject·Shorthand(타입만 — 런타임 표는 quad-roblox `Surface/Superclass.luau`)
└── quad-roblox/
    ├── pesde.toml                 # quad-base가 아니라 quad-types에만 workspace 의존(런타임). **[2026-09-02 M5 Q3 (a)]** `[dev_dependencies]`에만 quad_base — spec 전용, 소비자 비전파(`base/project-setup-plan.md` 정정 참고)
    └── src/
        ├── RobloxFactory.luau     # BaseModule 뮤테이션 + 타입드 확장(**[2026-10-20 3.4.0]** `RobloxExtension` = 표면 여덟(`Elem`…`ForClasses`) + `Animate`·`Tween`·`isTween` — `base/surface-plan.md`; 옛 `{ D, OnChange, Animate, Tween, isTween }` — **[2026-09-03 M10]** `OnChange` 합류, 타입은 생성 `OnChangeFn`; **[2026-09-07]** `Tween`/`isTween` 합류 — 백엔드 값은 백엔드 표면) 반환 — 재호출·점유 가드는 **[2026-09-02 `H-305` (d′)]** quad-base `UseProvider`의 fn identity 락 몫(같은 fn=무시/다른 identity=에러, `module-lifecycle-plan.md`), 여긴 가드 없음. 주입 대상 목록은 아래 EngineOps.luau 줄이 소스 — 여기서 다시 나열하지 않는다(**[2026-08-22]** 예전엔 addTag/removeTag/setAttr까지만 적혀 있어 native*/setTimeout이 빠져 있었음). ~~bindLifetime/canBound/canExecute도 같은 경로로 주입됨~~ **[2026-09-18 round11 Q59]** 생명주기 넷은 quad-base 것 — 백엔드는 hold op 넷(`holdLifetime`/`releaseLifetime`/`isHeld`/`isHeldBy`)만 이 경로로 주입
        ├── Brand.luau             # **[2026-09-07 사용자 결정]** quad-roblox의 브랜드 인스턴스·술어(`TweenBrand`/`isTween`) — 팩토리는 `QuadTypes.Brand`(quad-base `Brand.luau`와 같은 꼴, `base/brand-plan.md`)
        ├── Tween.luau             # **[2026-09-07 사용자 결정 — quad-base에서 이동]** `install(module)` — 값 팩토리 `Tween(opts)`·검증·`:Mapped`; `q.Tween`/`q.isTween`은 `RobloxExtension`으로 실리고 모듈에도 직접(형제 설치자·base 진단 프로브가 봄). 어휘가 엔진 것이라 백엔드 값(`base/tween-plan.md` "패키지 경계" 절), 독립 Dispatch 핸들러 아님 — 애니메이션은 `Handlers/Property.luau` 분기
        ├── TweenOptions.luau      # **[2026-10-20 round15 `H-927`]** `Tween(opts)`와 `Animate(info)`가 같이 쓰는 옵션 어휘(순서 있는 목록 + 콜백 부분집합) — debug "unknown option" 줄과 필드 순회가 갈라지지 않게 한 자리
        ├── EngineOps.luau         # **[2026-09-15 공개 표면 (30)] 아래 op 전부 `quad.Backend.<op>`로 심는다(이름 그대로, 옛 평평한 `quad.<op>`); Length/Offset 부기는 `quad.Bookkeeping`.** 주입되는 엔진 op 구현: addTag(inst,{string})/removeTag(inst,{string})=CollectionService, setAttr(inst,name,v)=inst:SetAttribute(v==nil이면 삭제), nativeDispose(inst)=inst:Destroy()(`dispose(value)`가 `isSlot`이 아닐 때 위임, `base/slot-plan.md`), **[2026-08-21 5라운드 신설, 이름 확정] `native*` 물리 트리 조작 계층** — nativeInsert/nativeExtract/nativeRemove/nativeMove/nativeSwap(0-based 절대 offset + 대상 요소 배열을 받음; Roblox는 offset을 무시하고 배열을 쓰고 DOM은 둘 다 씀). 미주입이면 에러가 아니라 **조합 폴백** — **[2026-09-07 Q6 사용자 확정]** 약속 철회: 지금은 여섯 전부 필수·미주입이면 안내 스텁 에러(조합 기본 구현은 ROADMAP 백로그; **[2026-09-08 `H-501`]** 그 스텁이 실제로는 없어서 `nil` 호출 VM 에러였던 것을 `LifetimeHandle.luau`가 형제 일곱과 같은 `notInstalled` 스텁으로 심음 — 2차 감사 H-2). **[2026-08-22 추가] 시간 op 둘** — setTimeout(func, delay) -> Timeout / clearTimeout(t), Roblox는 task.delay/task.cancel로 배선(**인자 순서가 반대라 주의**); `Debounce`/`Throttle`이 얹힐 때 필요하고 그 전엔 미주입이어도 무방했다(`base/debounce-throttle-plan.md`) — **[2026-09-08 구현]** 이제 심겨 있고(quad-base 스텁은 `LifetimeHandle.luau`, mock은 가상 시계), `Timeout`은 `{ __quadTimeout = true, _native }`. **이 줄이 주입 op 전체 목록의 단일 소스다** — 다른 문서는 개수를 세지 말고 여기를 가리킬 것 (`base/dispatch-core-plan.md` "base가 소유하는 핸들러와 주입되는 엔진 op" 절). **[2026-09-02 M5/M10 분할 — round14 Q4 (a), 2026-09-03 M10 엔진 축으로 닫힘]** M5(단위 ①)가 심은 것은 native* 여섯 + `isInst`/`onDestroying`/`nativeClaim`/`nativeFindChild` + 생명주기 4종(**[2026-09-18 round11 Q59]** 이제는 그 넷 대신 **hold op 넷** `holdLifetime`/`releaseLifetime`/`isHeld`/`isHeldBy` — `bindLifetime`/`unbindLifetime`/`canBound`/`canExecute`는 quad-base가 그 위에 조립, `lifecycle-pattern.md` (1-2))이고(**[2026-09-16 추가] `isClaimed(inst)`** — Slot의 미claim 요소 거부 게이트가 부르는 술어, `claim-plan.md` 14번; 이로써 주입 슬롯은 스무 개), `addTag`/`removeTag`/`setAttr`는 **2026-09-03 M10 엔진 축에서 같은 파일에 설치됨**(CollectionService / `inst:SetAttribute`; quad-base의 안내 스텁을 프로바이더가 덮어쓰는 형태 — mock도 `mockProvider`가 같은 셋을 심는다, round16 `H10-10`). ~~이제 미설치는 `setTimeout`/`clearTimeout`(백로그)뿐~~ **[2026-09-08]** 시간 op 둘도 `EngineOps.luau`가 심는다(`task.delay`/`task.cancel`) — 미설치 op은 없다; 분할의 소스도 이 문장 하나다(ROADMAP·spec은 여길 가리킬 것). **[2026-08-24 6라운드 신설] `isInst(value): boolean`**(`H-40` — 요소 타입 검증을 화이트리스트로 뒤집으면서 생긴 판정 술어, quad-roblox는 `typeof(value) == "Instance"`)**와 `onDestroying(inst, fn): Connection`**(`H-11` — `Effect`의 leaf 사망 cleanup을 발화시키는 훅, `bindLifetime`이 `isEffect`일 때 부른다, quad-roblox는 `inst.Destroying:Connect(fn)`). **⚠️ 이 둘은 `native*`의 "미주입이면 조합 폴백" 규칙의 예외다 — 조작이 아니라 판정/훅이라 조합으로 만들 수 없어 미주입이면 명확한 에러**(`addTag`/`setAttr`와 같은 취급) **[2026-08-28 `Claim`, M5 — `base/claim-plan.md` §7-9] `nativeClaim(inst)`** — `lifecycle-pattern.md` (0)의 gcconn/gchold 셋업(userdata 동일성 고정 + `InstData:SetWeak`)의 **유일한 자리**. `New`의 ②단계와 `Claim`(해석한 inst마다) 둘 다 이걸 부른다. 사용자 확정은 op 신설과 "경로를 여기에 전부"까지(*"nativeClaim 을 만들고 gchold/gcconn 경로를 여기에 전부"*); "셋업이라 조합 불가 → 조합 폴백의 예외"는 `nativeFindChild`와 같이 에이전트 분류. **`nativeFindChild(inst, key, className?): inst?`(**[2026-09-17 round10 Q49]** 셋째 인자 — 그 클래스가 아니면 nil)** — 매퍼 디스크립터의 키(Roblox는 `Name`, web은 id/selector)로 직계 자식을 찾는 조회 op, quad-roblox는 `inst:FindFirstChild(key)`. 조회라 조합으로 만들 수 없어 `isInst`/`onDestroying`처럼 **조합 폴백의 예외**(미주입이면 명확한 에러 — 이 분류는 에이전트 판단, 사용자 확정은 "필요 핸들을 프로바이더에 남긴다"까지)
        ├── Reflection.luau        # **[2026-09-07 post-implementation round1 Q3 ④]** `memberSet(fetch, accept?)` — className → 멤버 집합 메모이저(Property/Event 핸들러의 Reflection 캐시 한 본문). `game` 읽기는 호출자 클로저에 남긴다(CLI spec의 `getfenv(install*).game` 심 seam 유지)
        ├── LifetimeHandle.luau    # ~~bindLifetime/canBound/canExecute 실제 구현~~ **[2026-09-18 round11 Q59]** hold op 넷(`holdLifetime`/`releaseLifetime`/`isHeld`/`isHeldBy`)의 실제 구현 — 생명주기 넷 자체는 quad-base — GetPropertyChangedSignal("ClassName") 연결 트릭으로 gcconn 확보, Relate:SetWeak으로 gcconn/gchold 저장. **[2026-09-02 M5 단위 ①]** `nativeClaim` 본체도 이 파일(op 목록의 소스는 위 EngineOps 줄 그대로 — 본체만 `InstData`를 공유하는 여기, §7-9 "경로를 여기에 전부")(**[정정, 2026-08-18] `SetStrong`이 아님 — 생존은 클로저 upvalue와 `gchold[1]`이 이미 보장, strong으로 잡으면 상호 강참조 누수**, `base/lifecycle-pattern.md`). `canBound`/`canExecute`는 비공개 헬퍼 하나를 공유하는 얇은 진입점(2026-08-14 열한 번째 세션). Relate 자체는 순수 Lua라 quad-roblox 쪽 재구현 없음(quad-base 그대로 재사용)
        ├── Handlers/
        │   ├── Property.luau      # 일반 프로퍼티 세팅 + `isTween(realv)` 분기(릴레이션 슬롯 `{Tween, Value}|{Value}|true|nil`(**[2026-09-08 Q25·Q26]** 목표 `Value` 비교 dedup — `Tween.Dedup` 필드, 옛 `Source` 신원 필드 폐기; 첫 스냅 `{Value}`) — **[2026-08-28 `H-155`]** 옛 표기 `RobloxTween|true|nil`은 `Tween.Finish`가 목표값을 알아야 해 테이블로 정정, `tween-plan.md` "3-상태 저장" 절이 소스 —, hasBeenSet 억제, override 정책) — 구 `Handlers/Tween.luau`(높은 우선순위 store-bind 핸들러)는 폐기(`archive/tween-special-bind-key-reversed.md`)
        │   ├── Event.luau         # ReflectionService 기반 자동 판별 — **[2026-09-03 M10 구현]** `GetEventsOfClass` 클래스별 캐시(상속 포함, Property 집합과 분리 — 실측), 키 매치라 `v == nil`도 잡아 그때는 Connect 없이 `Void`, retractor가 Connection을 캡처해 Disconnect(`base/event-plan.md`)
        │   ├── InstanceShorthand.luau # **[2026-09-06 M10 잔여 구현, round20]** `UICorner`/`UIPadding`/`UIPaddingOffset`/`UIScale` 특수 키 — 룩업 표 하나, 우선순위 `NORMAL + 1`(`H-138`), 관리 자식은 `quad.Elem`(**[2026-10-20]** 옛 `D.New`) 경로로 만들고 `Relate`로 조회, 자식 프로퍼티는 `Dispatch.process(child, prop, v, 1)` 위임(Tween은 `:Mapped`), `nil`이면 `retractFrom` 뒤 파괴(`base/ui-shorthand-plan.md`)
        │   ├── OnChange.luau      # **[2026-10-20 3.4.0]** 공개 커리 `q.OnChange "Class" "Name" (fn)`·`q.Out`은 `Surface/Runtime.luau`가 이 파일의 `makeOnChange`/`makeOut`을 부른다. 옛 `OnChange(name, fn)` **배열부 디스크립터** 팩토리+Handler(**[2026-09-03 역전]** 옛 해시부 특수 키 `[OnChange "x"] = fn`은 `archive/onchange-hash-key-reversed.md`), `GetPropertyChangedSignal` 바인딩, 길이 0 말단(Tag 관용구), 초기값 발화 계약(배열→해시 순서), 디스크립터 브랜드는 모듈 로컬 weak-key 집합(quad-roblox는 quad-base를 require하지 않음), `OnChange`는 `RobloxExtension = { D, OnChange }`로 `UseProvider` 병합에 실리고 타입은 생성 `OnChangeFn`(`D/init.luau` — `K & keyof<PropTypesRead>`/`index<PropTypesRead, K>`, `base/onchange-plan.md`) **[2026-09-07 Q19 (a)]** OnChange의 타입 표면은 읽기 표면 `PropTypesRead`(ReadOnly 포함, 정규화 `readProps`)
        │   │                      # **[2026-09-03 정정, round15 `H6-14`]** 여기 한때 `Slot/init.luau`("base Slot 재조정 로직의 실제 적용/해제")가 있었다 — 2026-08-21 `native*` 주입 op 확정으로 그 몫은 위 `EngineOps.luau`의 native* 여섯이 그 자체가 됐고(SlotHandler는 quad-base `Slot/Handler.luau`, 물리 조작은 주입 op), 별도 파일은 없다
        │   ├── OnEvent.luau       # **[2026-10-20 3.4.0]** `q.OnEvent "Class" "Name" (fn)` 배열부 디스크립터 핸들러(우선순위 NORMAL-2, `{ Event, Callback }`, 철거 때 Disconnect) — 문자 키 이벤트와 달리 여럿이 각각 연결
        │   └── InstanceChild.luau # k:number, v:Instance — 중첩 인스턴스 자식(예: Frame { Frame {} })
        ├── Animate.luau           # `Animate(info)` 편의 콤비네이터 — `factory(self)->State`(**[2026-09-06 M11 ③]** 선언 타입 `(self: any) -> State<Tween<any>>`, `H-334`), `:Apply`로 붙임(내부는 `:Compute`/`Tween{...}` 조합), base 프리미티브 아님(`base/tween-plan.md`)
        ├── (types.luau 없음)       # **[2026-11-05 — quad-roblox-types로 이동]** 옛 설명: **[2026-09-02 M5]** 공개 타입 단일 파일(ROADMAP M5 배너) — `Tween<T>`/`TweenData<T>`/`TweenOptions<T>`/`TweenOverride`/`TweenConstructor`(**[2026-09-07]** 정본 — quad-types 별칭이 아니라 여기 정의, 엔진 타입 필드 정밀)·`FieldOut<T>`(quad-types `FieldOut<X>`에 `X = T | Tween<T>` — `Declaration` 밖에서 전개해야 한도 안, typing-limits 8.12)·`NewChild`·`OnChangeDescriptor`·`AnimateInfo`/`AnimateFn`(`H-334`); Roblox 전역을 쓰는 유일한 타입 파일이라 defs로 분석
        ├── Surface/               # **[2026-10-20 3.4.0 — 옛 생성 `Declaration/` 대체]** 클래스 먼저 표면(`base/surface-plan.md`)
        │   ├── (init.luau·Data.luau 없음) # **[2026-11-05 — quad-roblox-types `Surface/`로 이동]** 옛 설명: 타입 함수 `Build(mode, class, policy)` + 공개 별칭(`Props<C>`·`Modifier<C>`·`ModifierInto<C>`·`Spread<C>` …)·`Surface<CM,MM,P,MP>`·`BuiltinSurface`·`ForClasses`
        │   ├── Superclass.luau    # **생성 산출물** — `scripts/gen-d.py emit`: 런타임 `Superclass` 표(자식 클래스 → 부모), `Runtime.luau`가 설치 때 표 전체를 `DefineSubtype`
        │   └── Runtime.luau       # 커리 런타임(`Elem`·`Modifier`·`Spread`·`Mapper`·`OnChange`·`OnEvent`·`Out`·`ForClasses`), 클래스 단계 검사 `Quad0278`·`Quad0281`
        └── init.luau
```

### `Dispatch/` 폴더의 규칙

**⭐ [2026-09-07 명문화 — `archive/surveys/2026-09-07-source-layout-plan.md` 5절, 사용자 4절 (a) 채택] `Dispatch/` 폴더의 규칙: 핸들러는 그 값 타입을 소유하는 모듈 안에 산다(`H-278`). `Dispatch/` 아래엔 코어(`init`·`Handler` 타입)와 `drive`의 자기 단계(`Modifier` — flatten과 ProcessedModifier/`Ref` pre-pass)만 둔다** (**[2026-10-01 사용자 결정]** 옛 목록의 `None`/`StoreBind` 언랩은 빠졌다 — 둘 다 값의 핸들러라 최상위 모듈의 Init이 등록한다. 사용자: *"Dispatch 가 코어 객체들을 아는 방향이 되지 않아야하니까"*; Dispatch에 남는 자기 말단은 `NilHandler`와 `Processed*` 셋) — 값 모듈이 `Dispatch/init`을 require하므로(`H-278` 자기 등록) 그 반대 방향은 구조적으로 불가하고, `Dispatch/init`은 값 모듈(자기 핸들러를 등록하는 Tag/Attr/Ref/Slot/Observer/Effect)을 절대 require하지 않는다 — `Dispatch/Modifier`는 drive의 단계(flatten)라 이 규칙의 대상이 아니고 `Dispatch/init`이 require한다. 사용자가 이상하다고 본 옛 `Dispatch/Slot.luau`가 유일한 혼종(파일은 Dispatch 아래, 등록자는 Slot)이었고 `Slot/Handler.luau`로 갔다; ~~`StoreBind`는 값 모듈이 아니라 디스패치 자체의 언랩 단계라 남는다~~ **[2026-10-01 역전]** `StoreBind`(**[2026-10-02 Q175]** 지금 이름 `StateHandler`)는 State 값의 핸들러로 최상위로 나가 `State.luau`의 Init이 등록한다(None도 같이 — 위 괄호). 폴더 접기는 공짜다 — `init.luau` 안에서 `./`는 부모 폴더, `@self/`는 자기 폴더라 바깥 require가 안 바뀐다(`X.luau`와 `X/`를 동시에 두지 말 것). 대분류 폴더(`Util/`·`Reactive/`)는 보류 — 사용자: *"다른 부분은 보기 힘들어져 아플 때 처리하는게 나아보임"*.

existing-instance-bind는 **[2026-08-14 세션] 기각되어 `archive/`로
이전**됐고(`archive/existing-instance-bind-rejected.md`), 애초에 이 구조
확정을 막던 항목도 아니었음(`purity-and-effects-plan.md`/`tween-plan.md`는
이미 `base/`로 승격 완료).

## error 계약 — `level` 이분과 메시지 언어 (2026-08-25 확정, 7라운드 `H-104`/`H-105`)

quad가 던지는 error 자리는 약 29곳이고(`base/` 전수), **쓰기 전에 정해두면
한 번에 맞고 나중에 바꾸면 전수를 다시 훑어야 한다.**

### `level` 이분

- **⭐ `level` 이분** — *즉시 error*가 quad의 주 방어선인데, 지금까지 **한
  군데도 `level` 인자가 없어** 전부 quad 내부 줄을 가리켰다. 사용자는 자기
  코드 어디서 틀렸는지를 볼 수 없었다.

  | 종류 | `level` | 예 |
  |---|---|---|
  | **사용자 입력 검증** | **2**(호출부를 가리킴) | deps 타입/`nil`, 이중 바인드, 예약 키, 요소 타입 |
  | **내부 불변식 위반** | **1**(그 자리를 가리킴) | 부기가 깨짐(`lengthList[i] == nil` 등) |
  | **제공자(핸들러 작성자) 계약 위반** | **최외곽**(`errorBefore` — 디스패치 깊이에서 발견되므로 nearest는 `Dispatch/init.luau` 자신을 찍었다, 6순회 `H-409`; `dispatch-core-plan.md` 체크리스트 0번 "디스패치·발행 깊이에서 raise할 땐 `errorBefore`"와 같은 규칙. **[2026-09-08 정정]** 옛 "2(가장 가까운 프레임)"는 `H-409` 전 서술) | retractor 반환 생략(`H-223` 메시지가 핸들러를 특정) |
  | **백엔드 미설치 스텁**(맨 `Quad.New()`에서 생명주기·엔진 op를 탐) | **최외곽**(`errorBefore` — 사용자 진입점) | `canBound is not available`(`LifetimeHandle.luau` — 스텁이 자기를 태그하므로 nearest가 안 선다, `H-378`; 4순회 `H-390`으로 이 행 추가) |

  세 번째 행은 **[2026-08-31 신설, round12 `H-222` (a) 사용자 확정]** — M3
  단위 1이 "retractor 생략은 어느 행인가"를 §4로 물었고 표 확장으로 닫혔다
  (*"권고 동의"*). 위반한 제공자 코드의 프레임(`h.process`)은 이미 반환된
  뒤라 어떤 `level`로도 직접 가리킬 수 없으므로, 도착지는 가장 가까운 호출
  구조 + **메시지가 핸들러 특정 정보를 싣는 것**이 계약의 나머지 절반이다.

  ```lua
  -- 개념 예시 — level 이분(도착지)을 보여주는 것. [2026-08-31 `H-231`] 실제
  -- 구현에서 첫 줄류(사용자 입력 검증)는 리터럴 2가 아니라
  -- Err.errorBeforeNearest(msg, SURFACE)다(아래 워커 문단). 둘째 줄(내부
  -- 불변식, level 1)은 지금도 리터럴 그대로가 맞다.
  error("Effect: dep #3 is not a State/Source/Ref", 2)
  error("Dispatch.getOffsetAt: lengthList[3] is nil - bookkeeping is broken", 1)
  ```

  내부 불변식 위반은 곧 **quad 자신의 버그**라, 호출부가 아니라 터진 자리를
  가리켜야 리포트가 쓸모 있다. **[2026-08-31 명료화]** 표의 `2`는 리터럴이
  아니라 **"사용자 호출부를 가리킨다"의 기본형**이다 — 검증이 내부 헬퍼
  프레임을 하나 거치면(`newNode`의 dep 검증, `collectDeps`의 nil 검증) 같은
  뜻을 지키기 위해 `3`을 쓴다. 프레임 수가 아니라 도착지가 계약이다.

  **⭐ [2026-08-31 같은 날, `H-231` 사용자 설계로 도착지를 세는 방법이
  바뀌었다 — 계약(도착지) 자체는 그대로.** 리터럴 `2`/`3` 손 세기는
  **`quad-error` 스택 워커**로 대체됐다: 모든 공개 표면 함수(와
  `addHandler`가 수령하는 핸들러 함수)가 공유 네임스페이스
  (`Quad.errorNamespace` — 사본 분리 문제 때문에 quad-base가 만든 하나를
  전원이 받는다)에 `ERROR_LEVEL_SURFACE`(quad-types)로 태그되고,
  - **사용자 입력 검증**(표의 2행; 3행 제공자 계약 위반은 **[2026-09-08 정정]** 디스패치 깊이라 최외곽 — `H-409`, 아래 4행과 같은 `errorBefore`)은
    `errorBeforeNearest(msg, SURFACE)` — 가장 가까운 표면의 호출부. 콜백
    안에서 표면을 재호출한 중첩 진입에서도 진짜 범인 줄을 가리키고, 헬퍼
    프레임 수(2·3 갈림)에 무관하다.
  - **래퍼를 뚫고 사용자 진입점까지 올라가야 하는 것**(디스패치 매치
    실패 — `H-219`의 drive 경로 한계가 이걸로 해소)은
    `errorBefore(msg, SURFACE)` — 최상단 표면 일치.
  - **내부 불변식 위반**(표의 1행)은 그대로 평범한 `error(msg, 1)` —
    워커 불필요.
  기존 자리 전량이 이 형태로 일괄 이관됐다(사용자 확정: *"이관 할 부분을
  이관하고 다음 단위 착수하자"*). 워커 설계·스캔 방향의 경위는
  `archive/v2-initial-implementation/m3-implementation-round12.md`의 `H-231` 절이 소스.
  **[2026-09-08 읽기 규칙 — 감사 스윕]** 다른 `base/` 문서의 의사코드에 남은 `error(msg, 2)`/
  `error(msg, 3)` 리터럴(2026-09-08 실측 11개 문서 46곳 — `slot-plan.md` 14곳이 최다)은 이 이관 **전** 표기다 — 뜻은 위 2행·3행(`errorBeforeNearest(msg, SURFACE)`,
  도착지 = 사용자 호출부)으로 읽고, 코드가 정본이다. 일괄 치환하지 않는다(그 문서를 만질 때
  같이 고친다 — `conventions.md`의 세션 ID 표기 규약과 같은 처리).

### 메시지 언어와 모양

- **⭐ 메시지는 영어로 통일한다**(**사용자 확정**, 2026-08-25). 지금
  코퍼스는 영어 6 / 한국어 약 23으로 이미 갈려 있고, 공개 표면인데
  정해진 적이 없었다. `.claude/conventions.md`의 *"사용자가 보게 될 것은
  한국어"*는 **이 프로젝트의 대화·문서** 규칙이고 **quad 라이브러리
  사용자**에게까지 적용된다고 정해진 적이 없다 — 여기서 정한다. 이미
  영어인 6곳(동적 경로 가드 4형제, 모듈 초기화, attribute 이름 충돌)이
  핵심 경로라는 것도 같은 방향이다. `base/`의 예시 메시지도 영어로 쓴다.
- **⭐ [2026-09-08 사용자 결정] 메시지 모양 — `주어: 이유 (got X)` 한 가지로 맞추고, 포맷
  헬퍼는 두지 않는다.** Gemini 자문(권고 3)이 `Err.format(subject, reason, got)` 류 헬퍼를
  제안했고 메인이 (a) "꼬리 20곳만 헬퍼" 안을 냈으나 사용자가 헬퍼 자체를 기각: *"grep 해보기에
  헬퍼 자체가 나빠보임. 난 에러에 대해 정적으로 stacktrace 없이도 문제를 볼 수 있어야하는데
  (특히 Fallback 같은게 들어오면 더 그럼) 헬퍼가 있으면 에러 포멧 부분이 전부 쪼개짐. 그냥
  프로젝트 컨벤션 상 어느정도 일정한 에러 형식을 정해두고 각자 포멧하는게 나을지도"*. 그래서
  **메시지 리터럴은 raise 줄에 통째로 남긴다**(소스 grep으로 메시지 → 자리를 찾을 수 있어야
  한다). 규약(2026-09-08 실측 159곳 중 약 90%가 이미 이 모양 — 나머지 열 곳을 손질; **[2026-09-08 `H-494`]** 2차 감사가 여섯 곳을 더 잡아 손질):
  - **주어**는 사용자가 부른 표면 이름 — 메소드는 `Slot:Get`·`Tween:Mapped`, 네임스페이스
    함수는 `Modifier.Overridden`·`Dispatch.drive`(`quad.` 접두 없음 — 옛
    `quad.Dispatch.setOffsetSource` 셋을 고쳤다), 생성자·불변식은 타입 이름만(`Tween:`·`State:`).
    주어는 이름만이고 인자 값은 이유 쪽에 싣는다(옛 `OnChange("Text"): …` → `OnChange: callback
    for "Text" …`).
  - **이유**는 영어 한 절, `must be …`/`cannot …` 현재형. 부연은 ` - `(공백-하이픈-공백) 뒤에 — **[2026-09-28 round13 사용자 결정]** 원래 ` — `(em-dash)였으나 메시지는 ASCII만 쓴다(참고 Luau 라이브러리 다섯의 에러 101건이 전부 ASCII, 출력창·외부 로그에서 깨질 여지를 없앰 — `session/2026-09-28-01-round13-batch-reply.md`). 부연 **구분자**로는 콜론(주어 구분자)·`--`(주석 기호)·괄호를 쓰지 않는다 — 괄호는 `(got X)` 꼬리와 짧은 삽입구(`(a State that eventually holds itself)` 류)에 쓴다. 기호(`⊂` 등)도 말로 푼다.
  - **받은 값**은 문장 끝 `(got {typeof(x)})` — 괄호형만 쓴다(쉼표형 `, got X`·`but got X`
    폐기: Bookkeeping `position` 게이트, Effect/Observer/Ref 배열 자리 가드가 그 잔재였다 — 뒤의
    셋은 정규화하면서 키 타입을 이유 안에 실었다: `must be an array item, not the value of a
    {typeof(k)} key`. 받은 값이 아니라 잘못 놓인 자리를 서술하는 문장이라 `(got …)` 꼬리가 없다).
    숫자·정해진 값은 `tostring`으로 그 값을 실어도 된다.
  - 구분자는 콜론 하나 — `Slot:List — …`(주어 뒤를 콜론 대신 em-dash로 이은 옛 모양)·`Tween:Mapped expects …`(콜론 없음)
    형태는 폐기.
  - **[2026-09-28 round13 Q90 사용자 결정 — 지금 관행을 규약으로]** (1) **주어가 타입 이름뿐이어도 되는 자리**:
    여러 메소드가 공유하는 불변식(`Slot: destroyed Slot cannot be reused` — CRUD 아홉이 한 가드를 부른다)이거나
    이유 절이 이미 메소드를 말하는 경우(`Ref: Wait(thread) argument must be …`, `State: Compute fn must be …`)는
    타입 이름만 쓴다 — 코드에 이 모양이 다수이고 옛 정규화 배치 둘(`H-477`·`H-494`)도 건드리지 않았다.
    (2) **진입점을 모르는 핸들러·op 안의 거부**: 공개 이름이 있으면 그 이름(`Bookkeeping.claimOwnerAt:` — 흔한
    사용자 경로는 이유 절에 싣는다), 없으면 `Dispatch:`(`Quad0076`·`Quad0219`/`0220` — 진입점은 blame 줄이
    말한다, round8 O-1). (3) **받은 값과 부연이 둘 다 필요하면 `(got X)`를 먼저, ` - 부연`을 뒤에**
    (`Quad0142`·`Quad0176` — 구분자는 ` - `), 가변 인자의 위치는 괄호 안에 실어도 된다(`(got number at argument #2)` —
    `Quad0059`·`Quad0205`). (4) **옵션 테이블이 통째로 없을 때는 호출 예시를 이유에 실어도 된다**(`Quad0214
    Animate: options must be a table, e.g. Animate{ Time = ... } (got nil)`). 근거는 외부자·내부자 두 판정과
    사용자 회신 — `session/2026-09-28-01-round13-batch-reply.md`.
  spec의 메시지 단언은 부분 문자열(`string.find(…, 1, true)`)이라 주어를 붙이거나 꼬리를 괄호로
  바꿔도 대부분 그대로 통과한다 — 모양 자체를 단언한 넷(`spec.leaf`·`spec.refhandlers`·
  `spec.tween`)만 같이 고쳤다.

  **[2026-09-27 round13 Q90 검토 → 2026-09-28 닫힘]** 코드 전수에서 이 규약을 위반하는 자리들이 다시 나왔고,
  2026-09-28 사용자 회신으로 배치 정규화와 위 예외 문장이 들어갔다(`qa-request/post-implementation-review-round13.md`
  §4 Q90 닫힘 문단). 남은 하위 항목은 다른 문항과 같이 간다 — 음수·NaN에서 정보 없는 꼬리(`0039`·`0041`·`0216`)는
  Q100, `0138`의 내부 이름 주어는 보류, 주체·힌트 어긋남 여섯과 판단 목록은 Q117, `0123`은 Q137(**[2026-11-04]** 4.0.0에서 `Quad0018`로 합쳐짐).

### `__tostring`·워커 한계·태그 경유

- **[2026-09-08 사용자 결정, Gemini 자문 권고 1] 값 프리미티브에 `__tostring`.** `print(v)`가
  `table: 0x…` 대신 상태를 보인다 — `Source(42)`·`State(84)`/`State(?)`(캐시 무효·미계산 —
  **print는 절대 compute를 돌리지 않는다**)·`Gate(…)`·`Store{Health, Name}`·`Slot(len=3, mounted)`·
  `Tag("a", "b")`·`Attr{Hp}`·`Ref(7)`/`PreRef(nil)`/`PostRef(nil)`·`Modifier<Frame>(3 fields)`·
  `Observer(subscribed|weak|unsubscribed)`·`Effect(…)`·`Blocker(on|off)`·quad-roblox `Tween(5, 0.5s)`.
  **규칙은 "브랜드가 있으면 `__tostring`"이 아니다** — 사용자: *"Epoch 도 Brand 라서요 … Brand 가
  있는 함수일 수도 있고, metatable 자체가 없는 뭔가일 수도 있고"* — 위 열다섯이 목록이고, `AttrKey`는
  메타테이블 없는 plain 브랜드 값(`Brand.isPlainBranded`)이라 의도적으로 제외. 메타메서드는 `__index`로
  상속되지 않아 `GateImpl`처럼 파생 메타테이블은 각자 단다. 계약 spec은 `quad-base/test/spec.tostring.luau`.
- **[2026-08-31 M3 단위 4, 탐사자 실측 — 워커의 알려진 한계 둘**
  (`H-273`/`H-274`, 확정 방향의 내재 한계라 메커니즘을 안 만든다)**.**
  (1) 태그 표면을 C 프레임이 직접 부르면(`pcall(drive, …)` 직전달)
  `errorBefore`의 목표가 C 프레임에 얹혀 **파일:줄 접두가 사라진다**
  (메시지는 생존 — `H-219` (a)의 "메시지 자기설명" 논거가 방어선). 접두가
  필요하면 클로저로 감쌀 것. (2) 재진입 진입(observer `fn` 안에서 dispatch
  호출)에서는 최외곽 스캔이 **바깥 진입 줄**을 blame한다 — 안쪽 프레임을
  지목해야 하는 자리는 Nearest 쌍의 몫. 원문은
  `quad-error/src/init.luau` 헤더의 Known limits.
- **⭐ [2026-09-01 스파이크 `27` 실측, `H-250` (a)] 태그는 테이블 경유로
  호출되는 함수에만 둔다.** `-O2`가 **로컬 직접 호출** 함수를 인라인하면
  그 프레임의 태그가 걷기에서 사라져 폴백(raise 자리)으로 강등된다 —
  반면 테이블 필드 경유 호출(`q.Dispatch.*`/`h.process`/`quad.bindLifetime`/
  ns.error* 자신)은 callee가 동적이라 인라인되지 않고, 4개 플래그 조합
  전부에서 태그가 보임이 실측됐다(quad의 전 태그 자리가 이미 이 모양).
  코루틴 경계는 문서 예상 그대로(자기 스택만 걷고, 리주머 태그는 폴백).
  사용자 예측(*"코드 복잡도로 인해서 네이티브 코드젠이 되지는 않을꺼야"*)
  도 codegen 축에서 그대로 확인 — 결과 상세는 `luau-test/STATUS.md`의
  `27` 행.

## 예외 안전성 계약 — 감싸지 않는다 (2026-08-25 확정, 7라운드 🅒)

**예외가 나면 그 파동/그 자리의 부기는 복구되지 않는다.** `pcall`로
감싸는 자리는 하나도 두지 않는다.

- **⭐ [2026-10-02 사용자 결정, 2026-10-06 round14 Q160·Q183으로 정정] 던진 뒤에 대해 quad가 약속하는 것은
  회복 하나와 비회복 하나뿐이다.** **약속하는 회복 — Observer 자가 치유**: 던진 Observer는 다음 변경(다음
  파동)에 다시 돈다(round13 3′, `source-state-plan.md`의 Observer 배달 주석 — 사용자 *"자가 치유적 성질이
  옵져버에 있다 - 이건 버리기 싫은 부분중 하나야"*). **약속하는 비회복 — Effect 죽음**: `fn`이 던진 Effect는
  다시 돌지 않는다(`H-160`, 2026-08-28 사용자 *"한번 죽는게 나오면 Effect 가 전부 죽는다가 계약으로 상향되어도
  문제는 없는듯"*, `effect-plan.md`; round14 Q183 (a)로 재확인 — *"while 문이 끝나지 못하고 다시 들어오면 pending 만
  남는 상황이 될거니까 진짜 effect 가 죽을거임"*: 재실행 루프가 pcall 없이 끊겨 `_running`이 선 채 남고 이후
  요청은 `_pending`만 올린다). 두 결과는 같은 메커니즘에서 나온다 — Observer는 실행 중인 그 파동 전달만 죽고
  다음 파동에 다시 불리며, Effect는 중첩 파동을 자기 루프로 풀어(fn이 돌아온 뒤 미뤄 재실행) 그 루프가 끊기면
  끝이다(공개 설명은 Quadnomicon 12편 "파동을 받는 두 방식"). **Compute 세대 재실행(round10 Q50, `state-epoch-plan.md`의
  "`_recompute` 재진입 가드" 절)은 계약이 아니라 관측(구현의 부수효과)이다** — round14 Q160 (b), 사용자 *"처리의 부수
  효과라는게, 우리가 낸 처리 처방이 낸 '관측된' 효과였지 의도한건 아녔음. 계약으로써 약속하는 부분은 아님"*(동작은
  유지 — *"죽는게 한 세대에 한정된 구조인건 되돌릴 이유는 안 보임"*). **그 밖의 "던진 뒤" 서술은 전부 관측이지
  계약이 아니다**(던진 Observer의 재구독·묶기가 굳는 것 포함) — 레퍼런스·spec·CHANGELOG·코드 주석이 "던져도
  다음 변경에서 회복", "그 한 번뿐이고 이후는 정상"처럼 적은 문장은 mock 실측이나 리뷰가 본 지금의 동작일 뿐이고,
  바뀌어도 BREAKING이 아니다. 사용자: *"관측으로만. 계약으로 두면 나중에 완전히 Breaking changes 로 넣어야하는
  무언가 생길 가능성도 큼."* 표시 규약: 레퍼런스는 그 문장에 "관측 — 계약 아님"(**[2026-10-06 round14 Q177]** 날짜
  태그는 표시가 아니다 — 공개 문서의 내부자 태그는 걷고, 근거 날짜는 HTML 주석 `<!-- 근거: … (저장소 내부 기록) -->`이나
  내부 문서로; `docs-handover-registry.md`의 규약 줄), spec은 단언을 그대로 두고 절 머리·주석에 같은 표시. 새 회복·
  비회복을 계약으로 올리는 것은 이 목록에 더하는 사용자 결정이다.
- **[2026-10-06 round14 Q164·Q172 — 사용자 결정] 수렴하지 않는 고리는 끝나는 모양과 무관하게 정의되지 않는다.**
  반복 한도 에러(`Quad0263` Effect 재실행 루프·`Quad0267` 부기 되감기)로 끝나든 stack overflow(스냅 `Completed`
  연쇄·`Length` 중첩 재계산)로 끝나든 같은 UB다. while 고리에 늘 켜진 한도를 두는 이유는 그 고리를 정의하려는 것이
  아니라, 재귀가 스택 오버플로로 끝나듯 **무한 정지 대신 끝나게** 동작을 맞추는 것이다 — 그래서 재귀 고리엔 한도를
  따로 두지 않는다. 사용자: *"반복한도를 넣든 아니면 stack overflow 로 죽든. 같은 UB로 두자. 처음부터 while 안에서
  한도를 둔건 overflow 가 나는 stack 과 다르게 무한이다. 그래서 그 동작을 맞춰야한다였으니까. 결과적으로 맞춰져서 같은
  원칙이야"*. 수렴하는 고리(Effect의 자기 의존 Set, Slot `Offset`/`Length` 콜백의 CRUD, `Completed`로 다음 트윈 잇기)는
  정의된 경로이고, 그 고리가 끝나지 않으면 UB다(공개 문장은 레퍼런스 core/05·core/06·roblox/06).
- 2026-08-21에 `base/slot-plan.md`의 `materializeSlotTree`에 대해 내린
  판단(*"마운트 도중 예외는 quad가 복구를 보장하지 않는 상태이고 … 아직
  실제로 밟은 적 없는 경로다 … 실제로 물리면 그때 넣는다"*)을 **전 자리로
  확장**한 것이다. `.claude/conventions.md`의 *"드문 오용이나 가상의 미래
  요구까지 방어/최적화하려고 구조를 복잡하게 만들지 않는다"* 원칙 그대로.
- **적용 자리 넷**(7라운드가 찾은 것): State 전파 루프(구독자당 hot path),
  게이트 flush + `Blocker:Off()` 순회, `Dispatch.drive`의 배치 게이팅,
  Dispatch 체인 슬롯. 각각의 실패 모드는 그 문서들이 적는다. **[2026-09-17 round11 `H-555` — 탐사 B″ 1] 다섯째 자리: `Bookkeeping.recompute`의 `recomputeBlocker` On/Off 창** — 그 안에서 중첩 Slot의 `Offset:Set`이 돌므로 `slot.Offset`(공개 읽기 State)을 구독한 사용자 Effect/Observer가 던지면 그 소유자의 부기가 영구 동결된다(리마운트 계약 `H-232`가 `bk`를 살려 둬 재드라이브·재마운트로도 안 풀림). 증상은 **에러 없는 조용한 오배치**(형제 Slot이 옛 오프셋에 앉음). `Bookkeeping.luau` 주석은 Q50 맥락에서 "같은 UB 부류"라고만 적었고 트리거로 남용(자기 부기를 만지는 길이 Compute)만 들었는데, 평범한 `Offset` 구독 콜백의 throw가 같은 창이다 — 레퍼런스 core/06 `Offset`에 캐비엇. `Length:Set`은 `OffWithoutEmit()` 뒤(창 밖)라 이 동결은 없다 — code-review가 본 "던져도 다음 변경에서 회복"은 **관측이지 계약이 아니다**(위 2026-10-02 목록 밖).
- **같은 원칙이 `EffectHandle:Rerun()`에도 적용된다** — `fn`이 던지면
  `_running`이 참으로 남는 것까지 포함해 복구하지 않는다(사용자: *"에러가
  난 이후 데이터의 무결이 깨져도 별 책임 안 진다는 quad의 일반 동작"*).
- **yield 금지와 같은 톤으로 사용자 문서에 명시할 것.**
- **[2026-09-15 사용자 재확인 — `:List` `updateFn` throw]** `updateFn`이 던지면 배치 Blocker가 켜진 채 남아
  그 Slot이 영구히 재조정되지 않는다 — 고치지 않고 UB로 문서화했다(레퍼런스 core/06). **[2026-09-17 round11 `H-556` — 탐사 B″ 7 실측 정정]** "재조정되지 않는다"는 실제보다 약하다: 재조정 자체는 계속 돌아 추가·삭제가 성공하고, 멈추는 것은 `Length` 발행이라 **같은 호스트의 형제 Slot이 옛 오프셋에 자식을 넣는다**(에러 없음). `drive` 배치 게이트(`OnRendered` 콜백 throw)도 같은 증상이되 그 인스턴스를 한 번 더 `drive`하면 회복. 사용자:
  *"라이브러리 잘못이 아니라, 유저 잘못임. 유저 코드에서 터진거라 그 터짐을 라이브러리가 처리해줘야할
  이유가 없음"* — key 등 다른 부기도 같은 이유로 복구 불가라 이 계약의 한 사례일 뿐이다. debug 층에서
  알리는 처리는 더할 수 있어도 동작은 바꾸지 않는다(아래 절).

## debug 층 — 비용 있는 blame은 `q.debug`에, 치명적이지 않으면 실행은 계속 (2026-09-15 사용자 결정)

사용자(공개 표면 (19) 옵션 오타 키 회신): *"런타임 체킹을 넣기도 애매하고, 그걸 해결하기 위해 클론을 하거나
처리를 넣어야할 필요는 모르겠음. debug 모드에서 블래임 해주는건 괜찮다고 봐. 전반적 처리에 있어서 런타임 비용이
큰 블래임은 debug 모드에 넣는게 난 이롭다고 생각해. 지금껏 블래임 안 해주던것들도, 천천히 추가해볼 수 있는듯.
debug 는 치명적 부분 아니면 기본적으로 계속 실행은 시켜주자. 후행 동작에서 생기는 문제들도 많을텐데, 그것도
개발자가 봐야할 부분이고 앞에서 부터 막히는건 애매하거든. 치명적이면 멈출 수 있지만."*

### debug 층의 정의·모양·방향

- **무엇이 debug 층인가** — 평소 경로에 검사 비용을 더하는 blame(**[2026-10-02 정정]** 옛 문장은 "또는 조이는
  변경(돌던 코드를 에러로 깨는 것)이 되는 blame"을 함께 들었는데, 아래 2026-10-01 사용자 결정 — 받은 인자를 보는 싼
  입구 검사(`Quad0259`·`0253`/`0254`·`0255` 류)는 조이는 변경이어도 평소 경로 — 과 어긋났다. 조이는 변경인지는 층을
  가르지 않고, 입구 한 줄 검사인지가 가른다; `conventions.md` 2026-09-30 보정과 같은 결). 모르는 옵션 키가 첫 사례:
  매 호출 복사·검증은 비용이고, 그 자리에서 에러로 만들 만큼 치명적이지도 않다.
- **모양** — `print` 한 줄(주어: 이유 형태, `architecture.md`의 "메시지 모양" 규약), 실행은 그대로 계속.
  에러는 치명적인 경우(계속 돌면 상태가 망가지는 것)에만. 기존 사례(`Dispatch` 동률 경고, `AddPlugin` 덮어쓰기)와 같은 층.
- **넓히는 방향** — 지금까지 blame하지 않던 것도 이 층에 천천히 추가할 수 있다(비파괴 — 경고는 동작을 안 바꾼다).

### 범위·코드 배치·읽는 자리 (2026-10-01 사용자 결정)

- **[2026-10-01 사용자 결정] 범위 — debug 층은 "비싼·깊은 검사"의 자리다, 입구 검사가 아니라.** 사용자: *"debug 같은
  경우는 비싼 검사, 깊으니 검사를 말하는거였음. 입구 검사 까지는 내릴 필요는 없고 예를 들어 조상 검사 그건 debug
  모드에서 비싸더라도, 유저가 보기에, 버그를 잡기에 좋은 도구일수도 있음 … 다만 코드가 더러워져서 그걸 유의하고
  있음."* 뜻: 받은 인자 자체를 보는 싼 입구 검사(`Quad0259`·`0253`/`0254`·`0255` 류)는 평소 경로에 두고, 평소 경로에
  비용을 더하는 검사(핫 패스의 모양 검사, 비싼 반복 추적(루프 지역 카운터 하나처럼 싼 것은 해당 없음 — 아래 2026-10-01 정정 문단), 조상 사슬 걷기 같은 깊은 검사)를 이 층에 둔다. 그런 검사는
  치명적인 실수(정지·나중에 엉뚱한 자리에서 죽음)를 잡으므로 **에러**로 멈춰도 된다(위 "모양"의 치명 예외). 첫 사례
  (2026-10-01): 디스패치 `process`의 함수 아닌 retractor(`Quad0077` debug 갈래 —
  round13 Q148, 사용자 *"spring 같은게 들어오면 초당 60번 돌 때 과연 많은 가드가 있는게 유리한가는 모르겠음. debug 면
  모를까, 핫패스에 놓인거라"*). 출처 `session/2026-09-28-01-round13-batch-reply.md` 2026-10-01 회고 검토 회신 절.
  **[2026-10-01 같은 날 정정 — 사용자 결정]** 처음엔 Effect 재실행 루프의 1만 회 한도(`Quad0263`)도 이 층의 첫 사례로
  들어갔으나(상한 없음 계약은 그대로, 같이 들어갔던 Observer 설치 루프 한도 `Quad0262`는 설치 루프와 함께 폐기), 같은 날
  **늘 켜진 한도**로 옮겼다 — debug 층이 아니다. 사용자: *"effect 무한 반복은 막기 쉽다고 보이네. while 문 자체에 카운트를
  정의할 수 있으니까 … 지연 재실행이 무한히 가는게 정의되지 않아서 막는건 괜찮게 보여. 이건 stack overflow 같은 것에 의해
  터지는 표면도 아니라서 유사하게 터지게 해주는게 맞는듯. 일반적 standard 가 그러니까."* 논거: 루프 지역 카운터 하나라 평소
  경로 비용이 정수 증가·비교 하나(마이크로벤치에서 잡음 수준)이고, 지연 재실행은 스택을 쌓지 않아 스택 오버플로 같은 자연
  정지가 없으며, 다른 라이브러리도 effect 반복 한도를 늘 켜 둔다(React 50·Vue/Preact/MobX 100·Svelte 1000 —
  `reference/feedback-path-survey.md`). 계약은 "한 루프 1만 회를 넘게 다시 돌면 `Quad0263`으로 멈춘다, 그 전까지는 정의된
  지연 재실행"(`effect-plan.md`).
- **[2026-10-01 사용자 결정] 코드 배치 — debug 검사 본문은 파일 위쪽 지역 함수로.** 사용자: *"복잡한 if debug 일 때의
  요소들은 가급적 함수로 위쪽으로 빼서 적어넣기를 권할게. 코드 흐름을 보는데 디버그와 관련된게 로직과 같이 있으면
  맥락이 복잡해지거든."* 로직 자리에는 `if module.debug then checkX(...) end` 한 줄(또는 루프 밖 지역 변수 하나)만
  두고, 검사 본문·메시지는 파일 머리의 "debug-only checks" 블록에 둔다(`Observer.luau`·
  `Dispatch/init.luau`가 첫 사례 — `Effect.luau`에도 있었으나 재실행 한도가 늘 켜진 한도로 바뀌며 없어졌다). 위 사용자 문장의 "코드가 더러워져서 그걸 유의하고 있음"과 짝 — 비싼 검사를 늘리는
  비용은 런타임이 아니라 읽기 맥락이라, 배치로 그 비용을 줄인다. 기존 인라인 debug 분기(`Claim.luau`·`Slot/List.luau`
  모르는 키·`Debounce.luau`)는 한 줄짜리라 그대로 둔다(일괄 이동 안 함 — 그 파일을 만질 때 같이).
- **[2026-10-01 사용자 결정] 디스패치 스캔 안의 debug 검사는 `debugOnly` 핸들러로.** 사용자: *"debug 를 끄거나 켜거나 동적이게
  할 수가 없음. handler 계약에 flag 하나를 두는 방향을 넣어보고싶어 … debug 까지 포함하는 테이블 하나, debug 를 포함하지 않는
  테이블 하나"*, 이름은 *"debugOnly로 가자"*(외부자·내부자 이름 검토 둘 다 추천). `Dispatch`가 `debugOnly` 핸들러를 별도 정렬
  배열에 두고 버킷을 두 벌(포함·미포함, 안정 병합) 만들어 `getHandler`가 `module.debug`를 호출 시점에 읽어 고른다 — 평소 비용은
  분기 하나, 토글은 즉시, 평소 핸들러끼리의 순서(동률 포함)는 불변(같은 배열에 넣으면 불안정 정렬이 debug를 꺼도 FALLBACK 동률
  순서를 바꾼다 — 프로토 실측). 첫 사용자는 문자 키 경고 필터(`DebugKeyFilter.luau`, NORMAL + 2, 경고 후 `false`). 정본은
  `dispatch-core-plan.md`의 `debugOnly` 항목, 프로토·실측은 `audit/round13-fordebug-proto/`.
- **2026-10-01 현재 읽는 자리**: 진단 줄 — Dispatch 동률, `AddPlugin` 덮어쓰기, 옵션 테이블 모르는 키(`Debounce`/`Throttle`,
  `Slot:List`/`:Single` opts, `Tween`, `Animate`), `Claim` 디스크립터, 배열 전용 quad 값의 문자 키(`debugOnly` 필터),
  Compute 감지기 둘(계산 함수 도중의 `Source:Set`/`:Emit`, 멈춘 계산 위의 새 실행 — `source-state-plan.md` "Compute 순수성" 절),
  Observer 자기 상류 되먹임 감지기(실행 중인 fn에 같은 핸들의 자격 있는 배달이 다시 옴 — 같은 절 2026-10-01 문단; quad 내부
  Observer는 `_internal`로 제외 — **[2026-10-06 round14 사용자 결정]** 보류 갈래(설치 창)에도 묻고, 내부 Observer는
  `State:_internalObserver`로 설치 **전에** 표시를 받으며, StateHandler의 Observer는 내부가 아니다(Q174); 부기 `recompute`와
  `setOffsetSource` 프레임을 거친 배달은 건너뜀(`H-886`); **[2026-10-06 round14 Q174 보강 (b)]** 프로바이더가 등록한 정의된 재진입 프레임도 —
  모듈 인스턴스의 비공개 `_reentryFrames` 집합(Observer `Init`이 만들고 debug 검사만 읽음), 첫 등록은 quad-roblox Property의 `Completed`
  호출 함수(`Started`/`Cancelled`와 갈라 둠 — Q163), **[2026-10-06 Q174 보강 2]** 둘째는 quad-roblox OnChange가 엔진 changed 신호에서
  콜백을 부르는 함수(`q.Out` 포함 — core/05의 엔진 왕복); 등록 프레임 함수는 `-O2` 인라인으로 프레임이 사라지지 않게 테이블 필드를
  거쳐 부른다), `Debounce`/`Throttle` 핸들 `Cancel`·`Flush`가 자기 게이트의 flush(창 끝·
  핸들 `Flush`·**[2026-10-06 Q174 보강]** leading 통과) 안에서 불림(스택 검사 — round9 (h) UB, 2026-10-06 `H-570` 대체), **[2026-10-06 round14]** claim되지 않은(파괴됐거나 quad가 만들지
  않은) 인스턴스에 대한 `Dispatch.process`(감지기 3 — `H-877` 대체, `drive`도 지남)와 그런 호스트에 마운트된 Slot의 CRUD(소비자
  킷 C0); 에러로 멈추는 비싼 검사 — `process`의 함수 아닌
  retractor(`Quad0077`), 그리고 **[2026-10-01 사용자
  결정 — "dispatch 안 정리는 동의 … 중괄호 문제도 동의. 순환 가드는 … 같은 결정을 따라가자. debug 로 내리기에 동의해"]** 평소
  경로에서 내린 넷: `drive`의 중괄호 누락 게이트의 전체 브랜드 스캔(`Quad0083` — 평소엔 메타테이블·`Brand.isPlainBranded` O(1)만),
  `slot:List` data의 키 전수 검사(`Quad0143` — 평소엔 "배열 부분이 비었는데 다른 키" O(1)만), Slot 자기 포함 순환 가드(`Quad0173`,
  `H-500`), quad-roblox 정적 자식의 조상 사슬 순환 가드(`Quad0220`, `H-545`), 그리고 **[2026-10-06 round14 Q173 (a)]** State 값
  사슬 순환 검사(`Quad0070`, `StateHandler.assertAcyclicChain` — props 자리·Slot 원소 경로(identity `:Single`/`:List` 재조정 — 마운트·값 변경 때만, **[2026-10-06 P3]** 마운트 전 CRUD에선 값을 읽지 않으므로 검사도 없음); 꺼 두면 stack overflow, UB), **[2026-10-06
  round14 Q170 (최종)]** Slot CRUD 한 호출 안의 중복(`Quad0170` — 받은 값 그대로, `:Get()` 없음; 꺼 두면 둘째 원소의 `claimOwner`가 같은 번호). Slot·정적 자식 순환 둘은 꺼 두면 엔진 에러(Roblox circular
  reference)나 다음 CRUD의 스택 오버플로가 멈춘다 — 던진 뒤의 부기 무결은 "예외 안전성 계약"대로 약속하지 않는다(round3 Q18 (c),
  사용자 *"에러로 죽은 다음 우린 데이터의 무결이 깨져도 상관이 없고"*). (Observer 설치 루프 한도 `Quad0262`는 2026-10-01 설치 루프와
  함께 폐기.) 목록의 소스는 레퍼런스 core/01의 `q.debug` 절.

## 백엔드 op — `q.Backend`는 엔진 경계, 두 층 (2026-10-06 사용자 결정)

출처 `feedback/consumer-kits-2026-10-05.md` 머리의 사용자 회신 블록("`q.Backend` 네임스페이스 정의"·"C0 — `isClaimed` 계약 명시"). 계기는 사용자
*"몇몇 요소들이 '백엔드가 구현하는' 게 아니게 된 부분도 있어 … isClaim 은 진짜로 백엔드에게 물어보는게 맞아 … Backend.canExecute도 그냥 거기에
있는게 맞는것 같긴 해 왜냐면 Backend.isHeld 로 Backend 지식을 알거든"*, 확정 *"이 정의로 가자. 깔끔하게 떨어지네"*.

- **정의** — `q.Backend`는 **엔진 경계**다: 답이 설치된 백엔드(엔진)의 사실에 따라 달라지는 op의 자리.
- **두 층.** (1) **주입 op** — 백엔드만 아는 것을 백엔드가 구현해 심는다: `native*` 여섯·`isInst`·`onDestroying`·`nativeClaim`·
  `isClaimed`·`nativeFindChild`·hold op 넷·태그/어트리뷰트 셋·시간 op 둘(목록의 단일 소스는 위 소스 트리의 `EngineOps.luau` 줄과
  `quad-types`의 `Backend` 레코드). base엔 크게 에러를 내는 안내 스텁만 있다 — 프로바이더의 구현 계약. (2) **합성 op** — quad-base가
  주입 op만으로 합성해 심는다: `bindLifetime`·`unbindLifetime`·`canBound`·`canExecute`. 본문은 base 지식(`BindableBrand` 훅·
  `Subscribed`)이고 결과는 `isHeld` 같은 엔진 사실에 따른다. **프로바이더는 합성 op를 구현하지도 덮어쓰지도 않는다** — round11 Q59
  (2026-09-18)가 걷어낸 "base 경계와 백엔드 경계가 섞임"의 재발 방지. 덮어쓰기는 문서 계약상 UB로만 둔다(가드 없음 — 사용자 *"사용자
  이슈가 아니고 프로바이더라. 사용자가 내는 경로도 아니기도 함"*).
- **소속 기준** — base가 가진 데이터만으로 답이 나오면 `Backend`가 아니다(브랜드 술어 `q.isX`, 부기 `q.Bookkeeping`); 엔진에 물어야
  하면 `Backend`.
- **`isClaimed(inst)` 계약**(사용자 *"명시적 계약이 되어도 될 것 같아. 그걸 전재하고 개발되었으니까"* — 그간 레퍼런스 extend/01의
  "파괴되면 즉시 거짓"은 `H-548` 반영으로 들어와 사용자 원문이 없었고, Q71(`H-594`)·debug 감지기 3·C0이 그 전제 위에 있었다): "살아
  있는 동안 quad에 닿았고 지금도 살아 있는가"(사용자 *"Quad 손에 닿았냐 그리고 살아있냐"*). quad의 제거 경로(`q.dispose`·Slot
  철거)로 죽은 요소는 **즉시 거짓** — 모든 백엔드의 필수 계약. 엔진 직접 파괴(quad 밖)는 엔진이 동기로 알려 줄 수 있으면 즉시 거짓
  (Roblox — gcconn 끊김이 `Destroy` 안에서 동기), 못 알려 주는 엔진의 백엔드에서는 quad 밖 파괴가 UB(사용자 *"엔진이 지원하기
  어려워도 이 프로바이더에선 quad 가 죽여야, quad 시점에선 죽은거로 본다가 성립할 수 있거든"* — 그런 백엔드는 제거 경로에서 죽음을
  약한 맵 등에 기록). Destroy 뒤 claim은 UB.
- **소비자 공개(새 이름 없음)** — `q.Backend.isClaimed(inst)`(quad가 만든 인스턴스의 소유·생존 확인)와 `q.Backend.canExecute(self)`
  (Effect `fn`이 남긴 비동기 콜백 안에서 "지금 돌 수 있나" — `fn` 안에서는 묻지 말 것, 설치 발화에선 거짓이므로; 사용자 확인 "(가)
  방식")를 레퍼런스 core/10·how-to 10에 소개한다. 합성 op 넷(`bindLifetime`·`unbindLifetime`·`canBound`·`canExecute`)은 그 전부터 core/10에 레퍼런스로 실려 앱 코드가 써도 되는 표면이었고(이번엔 `canExecute`의 비동기 콜백 사용 안내를 더했을 뿐), 그 밖의 주입 op는 프로바이더 계약이지 앱 API가 아니다.

## 코드 스타일 — 네이밍 케이싱 (2026-08-08 두 번째 세션 신설)

지금까지 각 문서가 예시 코드를 쓰며 암묵적으로 따라온 패턴을 사용자가
명시적 규칙으로 정리해달라고 요청 — 실제로 지금까지 나온 모든 이름이
예외 없이 따르는 규칙이라 새로 뭘 바꿀 필요는 없고, 그냥 문서화만:

**[2026-09-15 정정 — 사용자 결정, 공개 표면 (29)] 아래 "프리미티브 타입 자신의 어휘" 기준은 실제 표면을 다 설명하지 못한다** — 대문자인데 프리미티브가 아닌 사용자 함수(`Fallback`/`Traceback`, `OnCreated`/`OnRendered`/`OnDestroyed`, `Debounce`/`Throttle`, `Claim`)와, 앱 코드가 부르는데 소문자인 `dispose`가 있다. **실제 관행으로 다시 쓴 기준: 앱 코드가 값을 만들거나 감싸는 함수(생성자·팩토리·슈거)는 대문자, 판별 술어(`isX`)·생명주기 조작(`bindLifetime`/`unbindLifetime`/`canBound`/`canExecute`/`dispose`)·백엔드 주입 계약(`native*`/`newMapperClass`/`setTimeout` 등)·엔진 네임스페이스 멤버는 소문자.** 이름은 바꾸지 않았다(비파괴). 사용자: *"dispose 는 누가 소유하는 함수도 아니고, 네임스페이스가 없을 뿐 setLengthSource 같은것 과도 유사함"*. **같은 날 `Claim` 분류 확정 — 대문자 부류 "quad의 태어남 진입점"(`New`/`Claim`)**: 기존 인스턴스를 받아 돌려줄 뿐이어도 부기(bk)·소유 등록 같은 생성물이 생기는 생명주기의 시작점이라 생성자와 같은 부류다. 사용자: *"'quad 의 태어남 부분' 에 있어서 New|Claim 이 그걸 담당하는데, 일종의 생성(생명주기라는 개념적 존재) 이긴 해서, 그런 이유로 대문자로 둔거였긴 해. 단순 받는다는 여전하지만, bk 등 생성되는 요소들이 분명하게 존재하니까"*. 소문자 `claim`·`Declaration` 이동은 기각(`research/public-surface-pre-adoption-review.md` (29) 결정 줄).

- **대문자 시작(PascalCase)** — 다음 세 가지, 공통점은 전부 **어떤
  프리미티브 타입 자신의 공개 어휘**라는 것:
  1. 프리미티브 타입 생성자, `Type(args)` 스타일: `Source(default)`/
     `Ref(default)`/`Store({defaults})`/`Modifier()`/`Relate()`/
     `Effect(fn, ...deps)`/`PreRef(default)`/`PostRef(default)`.
  2. 그 인스턴스의 콜론 메서드: `state:Get()`/`:Depend(...)`(**[2026-09-15]** 옛 `:With`)/`:Compute(fn)`/
     `:Observer(fn)`/`:Apply(factory)`/`:Peek(key)`, `source:Set(v)`/`:Emit()`,
     `ref:Set(v)`/`:Callback(fn)`/`:Wait(thread?)`, `observer:Subscribe()`/
     `:Unsubscribe()`, `relate:SetWeak(...)`/`:GetWeak(...)`/`:SetStrong(...)`/
     `:GetStrong(...)`, `mod:FontSize(...)`(필드 setter 체이닝).
  3. 프리미티브 타입 자신의 네임스페이스에 달린 정적 결합 함수 —
     `Modifier.Overridden(mod1, mod2, ...)`, `Attr.Merged(...)`/
     `Attr.Overridden(...)`. **그 프리미티브 타입 고유의 공개 연산**
     이라는 점에서 1/2과 같은 부류 — `Modifier()`/`Attr()` 생성자와
     같은 이유로 대문자.
     **[정정, 2026-08-18 구현 전 QA]** 옛 서술은 이 분류를 만든 근거로
     *"콜론 메서드는 아니지만 (여러 Modifier를 동등한 인자로 받아야 해서
     self 하나로 안 됨)"* 을 들었는데 **그 근거는 성립하지 않는다** —
     `Overridden`은 **콜론 체이닝(`a:Overridden(b)`)으로도 제공**된다
     (사용자 확정: *"Overridden 도 편의 상 A: 체인으로 제공 가능함. 밖에서
     직접 (A, B) 해주어도 좋고. 콜론과 닷 둘다 가능함"*). 분류 자체는
     "닷 접근으로도 부를 수 있는 정적 결합 함수"라는 표면 차이로 유지하되,
     2번(콜론 메서드)과 배타적이지 않다는 점에 유의.
  4. **`Declaration` 네임스페이스와 그 필드**(`D.Frame`/`D.InstSlot`/
     `D.FrameModifier`) 및 생성자 `New` — **[2026-10-20 — 3.4.0에서 지워졌다]** 지금 그 자리는 클래스 먼저 생성자
     `q.Elem`·`q.Modifier`·`q.Spread`·`q.Mapper`(대문자 — 사용자가 직접 쓰는 선언형 표면, `base/surface-plan.md`); 이 항목의 나머지(`q.Declaration`·관례 별칭 `D` 표기 규약 포함)는 3.3까지의 서술이고 지금은 유효하지 않다.
     **[2026-08-18 신설]** 프리미티브
     타입은 아니지만 사용자가 직접 쓰는 선언형 표면이라 대문자.
     **[2026-09-14 정정 — 사용자 결정] 표기 규약이 바뀌었다: 모듈 필드·타입
     이름은 `q.Declaration`(옛 `q.D`)이고, `D`는 문서·예제가 파일마다 한 줄로
     받는 **관례 별칭**이다** — `const D = q.Declaration`. 따라서 문서에서
     `D`가 처음 나오는 자리에서는 "`D`는 `q.Declaration`의 관례 별칭"임을
     밝히고 쓴다(옛 규약이던 *"항상 `D`(Declarative)로 풀어쓸 것"*은 폐기 —
     한 글자 식별자의 grep·가독성 문제를 표기 규약으로 때우던 것인데, 이름
     자체를 옮겨 그 문제가 사라졌다. 경위는
     `research/public-surface-pre-adoption-review.md` (1)번 항목,
     `base/bind-system-plan.md`의 "인스턴스 생성 / 이벤트 네이밍 인체공학" 절).
- **소문자 시작(camelCase)** — 특정 프리미티브 타입 하나에 안 묶이고 여러
  타입을 넘나드는 범용 유틸(`isState`/`isSource`/`isRef`/`isPreRef`/
  `isPostRef`/`isModifier`/`isObserver`/... `Brand` 절), 생명주기 게이트(`canExecute`/
  `bindLifetime`, `base/lifecycle-pattern.md`), 그리고 **프리미티브가
  아닌** 내부 엔진/레지스트리의 네임스페이스 멤버(`Dispatch.process`/
  `getHandler`/`addHandler`/`drive`) — 이 셋은 "타입
  고유의 어휘"가 아니라 여러 타입에 걸쳐 쓰이거나(`isX`류) 프리미티브
  자체가 아닌 것(Dispatch는 `Type(args)` 생성자가 없는 내부 엔진)의
  구성원이라 PascalCase 대상이 아님. **[2026-09-15 사용자 결정] `Brand()`의
  메소드는 이 목록에서 빠졌다** — 옛 소문자 `:register`/`:is`는 "사용자 표면이 아닌
  base 내부 유틸"이 근거였는데, 팩토리가 quad-types로 옮겨 서드파티 백엔드가 쓰는
  공개 표면이 되면서 근거가 소멸해 `:Register`/`:Is`로 올렸다(`base/brand-plan.md`).
  **같은 날 명문화: `_`로 시작하는 필드(`module._bookkeeping`/`_slotInternal`,
  `Timeout._native`)는 공개 표면이 아니라 내부 계약이고 언제든 바뀐다** — 케이싱
  규칙의 대상도 아니다(사용자: *"_ 언더스코어 필드는 언제나 바뀔 수 있고, 내부
  계약이지 외부 노출 표면은 아닌걸로 못박어도"*; 문서 쪽 표기는 레퍼런스 core/01·extend/01). Handler 계약 필드(`isHandlable`/
  `priority`/`process`, 선택 `name`·`keyType`·`debugOnly` — 2026-08-13 다섯 번째 세션에 `retract`가 `process`의
  반환값으로 합쳐지기 전엔 4종이었음)도 여기 속함 — 이건 애초에 "함수"라기보다
  구현체가 채워 넣는 구조체 필드.
- **경계 판단 기준**: 새 이름을 지을 때 "이게 특정 프리미티브 타입 하나의
  전용 소유물인가?"로 물으면 됨 — 그렇다면 대문자(생성자/메서드/그
  타입의 정적 결합 함수), 아니면(범용 유틸이거나 프리미티브가 아닌 엔진
  소속) 소문자. `Dispatch`/`Brand`가 프리미티브가 아닌 이유는
  `base/dispatch-core-plan.md`의 "Dispatch는 프리미티브가 아니다" 절/
  `base/source-state-plan.md`의 "일반 원칙 — 독립 존재 가능한 프리미티브 vs 원천에 종속된 파생 데이터" 절(세 번째 카테고리 문단) 참고.

## 코드 스타일 — 모듈 필드는 매번 `module.x`로 읽는다, 래퍼·로컬 캡처를 만들지 않는다 (2026-09-07 신설, 사용자)

백엔드가 주입하는 값(`isInst`/`native*`/`onDestroying`/hold op 넷 `holdLifetime`·`isHeld`… — **[2026-09-18 Q59]** `bindLifetime`/`unbindLifetime`은 이제 quad-base 것이지만 같은 규칙으로 읽는다)은 `H-174`대로
**호출 시점에 `module.x(...)`로 읽는다** — Init 시점 로컬 캡처는 설치 전 스텁을 영원히 잡아 금지이고,
`local function bindLifetime(...) module.bindLifetime(...) end` 같은 **래퍼도 만들지 않는다**. 사용자
원문(2026-09-07, Q29 회신): *"그냥 받은 module 그대로 사용할 수 있는건데, 다른곳과 똑같이 module.bindLifetime
을 계속 읽어도 좋음. 정적 해시가 된 필드 읽기는 luau 에서 충분히 빠른 부분이라 미리 local 로 빼두는게 이득이
없음."* 실태: 그런 래퍼는 M6 fork가 남긴 `Slot.luau`의 셋뿐이었고(분할 뒤 제거) 다른 모듈은 전부 인라인
읽기다(`Effect.luau`·`Claim.luau`·`Tag.luau` 등 스무 곳). `module.Dispatch`/`isState`/`None`/`errorNamespace`처럼
`New()`가 채우고 덮이지 않는 값을 Init 로컬에 두는 건 무방(29곳) — 다만 새로 쓸 땐 굳이 캡처하지 말 것.

## 코드 스타일 — Luau 문법 관례: `if-then-else`/`const` (2026-08-12 세션 신설)

**`if cond then a else b` 표현식은 Luau 공식 문법이다 — 환각/오타로
간주해 `and`/`or`로 "고치지" 말 것.** 2021년 10월 Luau에 정식 도입된
표현식 문법(공식 릴리스 노트: <https://luau.org/news/2021-10-31-luau-recap-october-2021/#if-then-else-expression>)
— `cond and truthyOnly or fallback` 삼항 관용구와 달리 가운데 값이
falsy(`nil`/`false`)여도 정확하게 동작함(`dispatch-core-plan.md`의
`Dispatch.retractUnder`(현 `retractFrom`) 정정 사례가 실제 버그 예시). **[강화, 2026-08-12
세션 후속] `cond and x or y` 삼항 관용구는 전면 금지 — `if-then-else`만
쓸 것, 가운데 값이 항상-truthy임이 보장돼도 예외 없음.** 처음엔 그
경우만 예외적으로 허용했으나, 안전 여부와 무관하게 `if-then-else`가
항상 더 낫다는 게 재확인됨 — `and`/`or`는 진짜 short-circuit이라 각
단계 truthiness를 테스트하는 분기가 최대 2번 들어가는데(`cond` 테스트 +
`and`의 결과 테스트), `if-then-else`는 `cond` 하나만 테스트하고 단일
분기로 끝남 — 방어적이면서 바이트코드상으로도 더 적은 분기. 단순
2항 fallback(`x or y`, "and" 없이 값 하나를 기본값으로 대체하는
`props.Modifier or None`류)은 애초에 이 문제가 없어 그대로 유지 —
금지 대상은 어디까지나 `A and B or C` 3항 조합.

**⭐ [2026-09-10 채택 — 사용자 확인] `const` 바인딩을 쓴다.** 관문이던 툴링이 전부 열렸다: 핀된 luau 0.734·luau-analyze·luau-lsp 1.69.0(신 솔버)은 `const`를 그대로 받고(메인 실측), 유일하게 거부하던 pesde 게시 검증기(full-moon 파서 — 0.7.3은 `const`가 든 패키지를 `unexpected token`으로 거부)는 **0.7.4**("Update full-moon to support new syntax")에서 통과한다(같은 패키지 dry-run 대조, 메인 실측). Roblox 엔진 자체는 사용자가 Studio에서 확인했다(*"const 작동하는거 보고 왔어 … 엔진 확인했음. const 먹음"*). **원칙**: 새로 짜는 코드는 재대입 없는 바인딩을 `const`로 쓴다. **기존 코드의 `local`은 일괄 전환하지 않는다** — 3.0.0 게시 전 대량 diff를 만들지 않기 위함이고, 파일을 손볼 때 그 파일 안에서 같이 바꾸는 것은 허용(전환 범위를 넓히는 결정은 사용자 몫, `HUMAN_TODO.md` 8은 해소). 아래는 채택 전 서술의 원문(왜 미뤘는지의 기록).

**`const` 바인딩도 Luau 공식 문법**(<https://luau.org/syntax/#const-bindings>)
이지만 **[2026-08-12 기준, 2026-09-10 채택으로 역전] 당시엔 채택하지 않음** — 그 시점에 타입
추출/narrowing 등 주변 툴링이 `const`를 폭넓게 지원하지 못해서, 전면
도입하면 나중에 그 간극을 메꾸는 비용이 더 클 수 있다는 판단.
**툴링 성숙도에 매인 판단이라 시간이 지나면 거짓이 될 수 있는데, 그
시점은 에이전트가 확인할 수 없음** — 사용자 설명(2026-08-16): pesde의 타입
추출처럼 `d.ts` 식으로 types를 emit하는 툴링이 아직 미성숙해 `const`를
제공하지 못하고, **언제 다시 가능해지는지도 명확하지 않다**. 그래서 이건
사용자가 확인된 정보로 알려주기로 정해졌고, 추적은 루트 `HUMAN_TODO.md`
8번이 소스다. **알려주기 전까지 에이전트는 스스로 판단하지 말 것** —
위 "일단 `local`로" 원칙을 그대로 따른다. **원칙**: 새로 짜는 코드는 일단
`local`로 — 나중 리팩터 시점에 특정 바인딩을 `const`로 바꾸는 비용이
싸 보이면 그때 바꿔도 되고, 비싸 보이면 굳이 지금 손대지 않아도 됨.
지금 `const`가 없다고 "이 프로젝트가 구식 Luau를 쓴다"고 오해하지
말 것 — 툴링 성숙도 문제일 뿐 문법 자체를 모르거나 기각한 게 아님.

## 테스트 전략: quad-base용 최소 mock (2026-08-04)

> **[2026-08-29 포인터]** 아래는 2026-08-04의 mock 범위 결정이고 지금도 유효하다. 실제 테스트
> 체계는 그 위에 얹혔다 — `./scripts/test.sh`(relink → `luau-analyze` → `smoke.*`/`spec.*`,
> `base/project-setup-plan.md`), mock의 `installLifetime`(~~생명주기 4종~~ **[2026-09-18 Q59]** hold op 넷 + `onDestroying`, M2 단위 1
> `H-97`), 모듈별 `quad-base/test/spec.<module>.luau` 계약 테스트.

**결정**: quad-base 테스트는 Vide 선례(`centau/vide@452060a:test/mock.luau`, 약
300줄)를 따라 최소한의 mock으로 감 — parent/children 트리 + 타입 검증 없는
property bag + property별 변경 시그널 정도만 흉내내고, 클래스별
프로퍼티 스키마/`WaitForChild`/`DataModel` 같은 건 안 만듦(**[2026-09-17]**
`IsA()`만 예외 — round10 Q49로 실 `nativeFindChild`가 부르므로 계층 없는
`ClassName` 동등으로 추가). 순수 `luau` CLI로
Studio/엔진 없이 테스트(Vide가 실제로 이렇게 CI에 물려놓음) — Fusion처럼
Studio 안에서만 도는 방식은 채택 안 함. 근거: quad-base 코어(Store/State/
Source/Modifier/Slot, 디스패치 엔진)는 이미 `inst`를 `any`로 취급하고
Instance 특정 동작을 전혀 참조하지 않도록 설계돼 있어(`dispatch-core-plan.md`
"확정된 디스패치 모델" 절의 "`inst`가 항상 살아있는 엔진 객체일 필요는 없음"), mock이 실제 Roblox 충실도를
가질 이유가 없음.

**스코프는 "정적 디버깅"으로 한정** — **사용자 확정**: mock으로 확인하려는
건 한 시점의 렌더 결과(정적 스냅샷)지, 시간에 따라 변하는 동적 동작(Tween
애니메이션, 타이밍 등)이 아님. 그래서 지금 단계 mock엔 시간 기반 핸들러를
흉내낼 계획이 없음.

**"quad-roblox로 작성한 컴포넌트가 mock에서도 그대로 돌아가야 한다"는 요구는
없음** — **사용자 확정**("이건 꼭 지켜질 필요까지 있진 않아, 단순하게 가도
됨"). mock은 quad-roblox의 실제 핸들러(ReflectionService 기반 이벤트 판별,
CollectionService 태그 등)를 흉내낼 필요가 없고, quad-base 자체 로직(디스패치
엔진, Store/State/Source, Modifier, Slot)만 검증하면 충분 — quad-roblox
개발과는 무관해도 됨.

**백로그**: 나중에 범용 렌더 결과 디버깅 도구로 키우고 싶어지면(정적
스냅샷을 넘어 Tween mock 같은 동적 동작까지 포함) 그때 스코프를 넓히는
걸로 — 지금은 quad-base 테스트 전용 최소 mock까지만(`.claude/todos.md` 백로그
참고).

## Store/State/Source 온톨로지 — 확정됨 (요약)

Store는 source(실제 값이 존재하는 단일 지점) 집합체이고, `store.key`로
접근하면 **그 키의 Source 객체를 그대로 반환한다** — 별도 wrapper도,
프록시도, **타입 함수도** 없다(`Source`가 구조적으로 `State`를 만족하도록
재구성되며 wrapper 계층 자체가 불필요해짐 — `base/source-state-plan.md`의
"Source가 State를 만족함" 절).
**⭐ [2026-08-25] 두 가지가 확정됐다** — (1) 생성은 **명시적 초기화**다:
타입 인자에 `Source<T>`를 직접 쓰고 `defaults`에도 `Source(v)`를 직접
넣는다. 옛 lazy `__index`(없는 키를 그 자리에서 만들어 저장)는 폐기됐고,
그래서 `defaults`가 곧 선언 키 집합이라 `store:Names()`가 성립한다.
(2) 레코드 필드 타이핑에 **타입 함수를 안 쓴다**
(`WrapStore`/`ProcessStoreType` 폐기). 쓰기는 `store.key = v`가 아니라
**`store.key:Set(v)`**이고, 동적 키는 `store:Of<<T>>(name)` 하나다.
상세는 `base/store-plan.md`가 소스 — 같은 날 "`store.key`를 값으로"
재설계를 넣었다가 철회한 경위는
`archive/store-value-field-redesign-withdrawn.md`. 전파는
push-invalidate(신호만)/
pull-recompute(`Get()` 시점) — Fusion식 eager 노드 없이도 다이아몬드
의존성 중복 재계산 문제가 풀림(**[2026-08-14 보강]** 푸는 주체는
**노드별 캐시**임을 명시 — `invalid`는 "내 캐시가 낡았다" 표시일 뿐이고
**emit 전파는 자기 `invalid` 상태와 무관함**. 한때 `source-state-plan.md`가
"이미 `invalid`면 전파 중단"으로 서술했으나 `Observer` 계약과 모순돼 역전됨 —
`archive/invalidate-dedup-propagation-reversed.md`. **[2026-08-21 갱신]**
전파를 접는 판정은 이제 `invalid`가 아니라 **`Epoch` 리비전 비교**가 한다 —
같은 `Epoch`의 같은 리비전이 두 경로로 도착하면 두 번째는 접히고(다이아몬드에서
값도 통지도 한 번), DFS 도중 `Get()`이 섞인 값을 캐시하던 glitch도 같이
사라진다. 그 부기는 재사용 가능한 **`EpochMap`**으로 떼어져 있어 State가 아닌
소비자(`Effect`)도 같은 판정을 쓴다. 규칙 전량은 `base/state-epoch-plan.md`,
명시적 게이트는 `base/gate-plan.md`(`state:Gate`)와 그 위의 `Blocker`). State는 쓰기 대상이 아니고, 값을 쓰는
경로는 `source:Set(value)`(Source가 State보다 넓은 인터페이스를 가짐 —
`:Get()`/`:Depend`(**[2026-09-15]** 옛 `:With`)/`:Compute` 위에 `:Set`/`:Emit` 추가; [정정, 2026-08-07]
읽기는 `:Get()` 하나로 통일 — 프로퍼티 읽기 표기는 Ref의 `.Value` 전용으로 좁혀짐. **[표기 정정, 2026-08-18]** 여기 소문자 `.value`로 적혀 있었음). 값 하나만
다룰 땐 Store와 별개인 가벼운 `Source` 프리미티브를 독립적으로도 씀.
`store.key` dot-access를 타입 추론 1급 경로로 삼는 것도 3차 라운드에서
정식 확정됨 — **더 이상 열린 질문 아님**(API 이름도 M2 구현으로 확정 — 코드가 정본).
상세는 `base/source-state-plan.md`의 "Source가 State를 만족함"/"핵심
온톨로지" 절 참고.

## 아직 미정 (research/로 분리됨)

**[2026-08-14 세션] 이 절에 유일하게 남아있던 항목(이미 생성된 인스턴스에
대한 바인드)이 기각되어 `archive/existing-instance-bind-rejected.md`로
이전됨** — 지금 `research/`에 남은 것은 전부 "착수 시점 미정"이지
아키텍처를 미정으로 남기는 항목이 아님. 전체 색인은 `.claude/README.md`.
바인드 디스패치/Slot/모듈
라이프사이클/Modifier/컴포넌트화(컴포넌트 경계 modifier/Ref 전달 포함)는
위 "구현 착수" 섹션대로 확정되어 `.claude/base/`로 승격됨
(`bind-system-plan.md`/`dispatch-core-plan.md`/`source-state-plan.md`/
`store-plan.md`/`module-lifecycle-plan.md`/
`slot-plan.md`/`modifier-plan.md`/`component-composition-plan.md`).

**[2026-09-17 round11 3차 탐사 L′ — 성능·복잡도 스캔, 동작 결함 0]** 초선형·비정상 상수는 셋이고 전부 최적화 축(BREAKING 아님, ROADMAP 백로그에 수치와 함께): (1) 마운트된 Slot의 모든 단일 CRUD(`Remove`/`Move`/`Swap`/`Replace`/`Add`)가 원소 수 N에 비례 — `Bookkeeping.recompute`가 `i = 1`부터 전량을 훑고 `offsetSetUpTo` 커서를 재개 지점으로 안 쓴다(10,000개에서 1.4ms/회, 자리당 ~120ns + `prefix` 가비지 16B/자리); 그래서 한 항목씩 붙이는 목록 구축은 O(N²)(2,000줄 0.6초)이고 `Move`/`Swap` 루프에는 배치 경로가 없다 — 문서 core/06은 `Add`에만 비용을 적었다(정정). (2) `:List` 한 사이클은 변경 크기와 무관하게 O(전체 항목)(16,000행에 1행 추가 12.9ms) — "한 사이클 = 한 배치" 계약의 하한. (3) Modifier setter/cast 클로저 캐시는 계산된 이름·실패한 캐스트에 무한 성장(`H-331` 모양). 오늘 반영분의 회귀는 `H-545` 조상 walk가 State 스왑에서 O(깊이)인 것 하나(D=256에서 +17µs, 실무 깊이에서 평탄 — **[2026-10-01]** 그 walk는 debug 층으로 내려가 평소 비용 0, "debug 층" 절). 반응형 코어·Slot 조회·Tag/Attr·Debounce·Declaration은 전부 선형/상수, 메모리 누수 0. mock 충실도(성능 측정 오염원): `Parent` setter·`Destroy`가 형제 배열 `table.find`+`remove`(끝 자식 삭제 O(형제 수) — `Clear`가 mock에서 초선형으로 보임), `FindFirstChild` 선형 스캔, `clearTimeout`이 전역 배열 `table.find`(살아 있는 타이머 수 O(N) — 실 백엔드 `task.cancel`은 O(1)).
