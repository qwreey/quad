# Quad 문서 안내

문서 사이트: <https://quad.qwreey.moe/>

---

## 1. 문서 철학 및 4개 트랙

처음이라면 [Getting Started](./getting-started/00-installation.md)부터 읽는다. **Overview**는 시작하기 뒤에 읽는 **다른 도구와의 비교 문서**다.

```
                   실용적 / 행동 중심 (Practical)
                               ▲
            [How-To Guides]    │    [Getting Started]
            태스크 지향 실전 레시피 │    선형적 학습 / 튜토리얼
 ◀─────────────────────────────┼─────────────────────────────▶
 이론적 / 구조 중심            │            구체적 / 참조 중심
           [The Quadnomicon]   │    [API Reference]
           프레임워크 내부론      │    공개 표면 및 계약 룩업
                               ▼
                   정보적 / 지식 중심 (Informational)
```

| 트랙 | 대상 독자 | 톤 | 핵심 목적 |
|---|---|---|---|
| **Overview** | 이미 Fusion·Vide·react-lua를 쓰며 "넘어올 값이 있나"를 판단하려는 엔지니어, quad 2.x 사용자 | 솔직, 대가를 같이 적음, 예정된 것은 예정으로 | 도구별 "잘하는 것 → 겪는 문제 → Quad의 풀이 → 넘어올/안 넘어올 이유", 차이표, 설계 선택과 대가, 없는 것의 이유(일부러/계획/한계); 2.x에서 무엇이 왜 달라졌고 어떤 틀로 옮기나 |
| **Getting Started** | Quad를 처음 접하는 Roblox 개발자 | 친절, 선형, 최소 | 설치·설정부터 목록·애니메이션까지, 장마다 같은 카운터를 그 장에 필요한 만큼 새로 짜며 완주 |
| **How-To Guides** | 실제 프로덕트에 도입하는 엔지니어 | 간결, 해결책 중심 | 컴포넌트 경계 규약, 폼 검증, 긴 목록, 외부 시그널, 테마, 헤드리스 테스트, `Claim`, 2.x 이관, 오버레이(모달·토스트·바깥 누름·Escape), 부록인 디버깅, 그리고 quad 위에 라이브러리 얹기 |
| **API Reference** | 일상 사용자·프레임워크 확장자 | 엄밀한 시그니처·에러 문구 | 타입당 1페이지 심볼 룩업(core/sugar/roblox/extend), `q.Elem`은 표면만·Roblox 문서로 유도 |
| **The Quadnomicon** | 프레임워크 설계자, 아키텍트 | 분석적, 한계를 숨기지 않음 | Revision/EpochMap, Slot 부분합 트리, 메모리 토폴로지, 마커 타입, 디스패치 엔진 등 내부 설계 |
| **Agents** | AI 코딩 에이전트에게 quad 코드를 맡기는 개발자 | 절차 중심, 짧게 | 스킬 `quad-ui-dev`의 설치·호출·다른 에이전트에 붙이기·갱신(스킬 본문은 영문, 레포에만) |

---

## 2. 트랙별 문서 목록

### Overview — 3편
- [`01-why-quad.md`](./overview/01-why-quad.md) — 왜 Quad인가: **다른 도구와의 비교 문서**(시작하기 뒤에 읽는다). Docusaurus "Comparison with other tools" 방식으로 Vide/Fusion/react-lua마다 "그 도구가 잘하는 것 → 거기서 겪는 문제 → Quad는 어떻게 풀었나 → 넘어올 이유/넘어오지 않을 이유"를 한 절씩, 뒤에 축별 차이표와 설계 선택(이전 선택 → 우리 선택 → 그 대가), 그리고 "없는 것과 그 이유"를 일부러 안 했다/아직 없지만 계획이 있다/오늘의 성숙도/구조상 안 메워지는 것으로 갈라 적고, 설계 선택의 마지막 칸은 치른 대가/알아 둘 것/다른 관점으로 라벨을 가른다.
- [`02-from-v1.md`](./overview/02-from-v1.md) — quad 2.x에서 오는 분께: 없어진 것과 왜 없앴나(표 10행, 근거는 2.x 내부 스냅샷 범위만), 새로 생긴 것이 2.x의 어떤 자리를 메우나, 이관 틀 셋 — (a) 화면 단위 재작성이 주 경로, (b) 2.x·4.x 화면 분할 공존은 **지원 경로**(양방향 브릿지, 경계를 넘는 건 항상 평범한 값, GC 상호작용은 확인되지 않아 핸들의 주인을 명시), (c) `Claim`으로 2.x 트리 인계는 **비권장**(이중 소유) — 그리고 2.x·4.x 동시 로드 공식 허용 + 조건 셋, 새로 짤 때 전제 여섯.
- [`03-from-the-web.md`](./overview/03-from-the-web.md) — 웹에서 오셨다면: React·Vue·Solid·Svelte 등 웹 프레임워크 경험이 있는 개발자를 위한 진입 페이지(내부론이 아니라 개념 대응표) — Signals/VDOM/키 리스트/ref/Context/양방향 바인딩/에러 바운더리/debounce·batch/포탈 등 웹 개념 열넷을 quad 대응 개념과 링크로 한 줄씩 대응시킨 표, quad 반응성이 SolidJS류 fine-grained와 같은 갈래이되 암묵적 추적을 거부한다는 짧은 설명, 없는 것(Suspense·exit animation 등)과 다른 관례(숫자 키/문자 키)를 정리. 랜딩 "React를 쓰다 오셨다면" 절이 이 페이지로 링크한다.

### Getting Started (시작하기) — 22편(선형 튜토리얼)
각 장은 목표 한 줄 → 새로 나오는 줄 → 모아 보면(혼자 도는 전체 블록, 파일이 둘이면 코드 탭) → 실행하면 보이는 것 → 개념 한 문단 → 더 알고 싶다면 순서다. 곁가지는 질문 제목의 `<details>`로 접어 그 궁금증이 생기는 문장 바로 뒤에 두었고, 정리 장을 뺀 각 장 끝에 `## 이해 점검` 문항이 있다.
- [`00-installation.md`](./getting-started/00-installation.md) — 설치 방법 표(**pesde만 제공**), pesde 의존성 **셋**과 `pesde install`, Rojo 매핑, 타입 검사 플래그(새 솔버 필수·한도 셋 권장), 편집기와 CI 설정.
- [`01-setup.md`](./getting-started/01-setup.md) — 프레임워크 설정하기: 설정 모듈 `ReplicatedStorage/Client/UI/Quad`(문자열 `@game/…` require + 타입 재수출 + `UseProvider`)와 진입점 `StarterPlayerScripts/Main`(첫 `ScreenGui`·확인용 라벨).
- [`02-first-screen.md`](./getting-started/02-first-screen.md) — 첫 화면: `q.Elem "Frame"` 카드 + 라벨 자식. 문자 키=프로퍼티, 숫자 키=자식, `Parent`는 밖에서, 숏핸드 `UICorner`.
- [`03-flowing-values.md`](./getting-started/03-flowing-values.md) — 값이 흐르게 하기: 원천(`q.Source`) → 프로퍼티에 그대로 꽂기 → 중간에 값을 **처리하는** 파이프(`:Compute`) → `Source`/`State` 이름 붙이기. 게으름은 암시 한 문단만(본문은 19편).
- [`04-reacting.md`](./getting-started/04-reacting.md) — 반응하기(이벤트만): `TextButton`의 `Activated`를 문자 키에 적어 `count:Set`, 같은 이벤트를 여럿이 받을 때는 숫자 키 자리의 `q.OnEvent`. 관측은 08로 넘긴다.
- [`05-tag-attr.md`](./getting-started/05-tag-attr.md) — 반응형 태그와 Attribute: 숫자 키 자리의 `q.Tag`(이름 집합, State에서 나오는 태그, 태그끼리 합치기)와 `q.Attr`(값 자리의 State, `q.None`으로 지우기, 합치면 뒤가 이김, 한 이름은 한 자리). 태그로 고르는 선택자와 스타일시트는 Roblox 문서로.
- [`06-flowing-back.md`](./getting-started/06-flowing-back.md) — 다시 위로 올려보내기: `q.OnChange`로 바뀐 프로퍼티(입력창 `Text`, `AbsoluteSize` 등)를 받아 `:SetIfChanged`로 소스에 넣고(왕복 고리 다이어그램), 그대로 넣을 때는 줄임 `q.Out`.
- [`07-ref.md`](./getting-started/07-ref.md) — 인스턴스를 손에 쥐기: `q.Ref`, `:Unwrap`, 바뀔 때 받는 `:Callback`/`:Wait`, 준비될 때 받는 `:UnwrapWait()`, 인스턴스마다 새로 만드는 이유. `PreRef`/`PostRef`는 09로.
- [`08-observer-effect.md`](./getting-started/08-observer-effect.md) — 관측하기: `:Observer`(숫자 키 자리에 놓아야 계속 받는다)와 `q.Effect`(의존 여럿·cleanup, 실행 중 바뀌면 끝난 뒤 한 번 더 — Observer의 되먹임은 정의 안 됨), §2-1 의존성 없이 살아 있는 동안 붙여 두기, §2-2 `Ref<T>`와 함께(게임패드 선택).
- [`09-lifecycle-hooks.md`](./getting-started/09-lifecycle-hooks.md) — 생명주기: 만들어질 때(`q.PreRef`), 다 만들어졌을 때(`q.PostRef`, 부모는 보장하지 않음), 없어질 때(의존 없는 `q.Effect`의 뒤처리)를 `Ref`와 나란히 찍어 보고, 시점마다 그것을 줄인 훅 `q.OnCreated`/`q.OnRendered`/`q.OnDestroyed`의 런타임 모양을 보인다.
- [`10-modifier.md`](./getting-started/10-modifier.md) — 스타일을 값으로: 숫자 키 자리에 `q.Modifier "Frame" {…}`(문자 키가 이김), 필드에 State가 흐른다, setter는 새 값을 돌려준다(불변), Modifier를 통째로 소스에 담지 않는다(`Quad0181`); 프로퍼티 말고도 적는 `q.Spread`(Modifier도 들어간다, 직접 적은 문자 키가 이김, Spread 안의 Spread, 적은 순서대로 처리).
- [`11-slot.md`](./getting-started/11-slot.md) — 자식이 들어갈 자리: `Slot`을 숫자 키 자리에, CRUD(빼면 파괴, 살리려면 `:Extract`), `Offset`/`Length`를 print로 확인, Slot in Slot, `Offset`으로 `LayoutOrder` 계산, 자리 하나를 `State`로 갈아 끼우기(옛 원소는 떼어질 뿐 — `q.dispose`/`:SetAndDispose`). `:List`는 암시만.
- [`12-components.md`](./getting-started/12-components.md) — 컴포넌트로 쪼개기: 평범한 함수·props·둘 나란히(돌려주는 것은 11장의 원소; 슬롯을 돌려주면 다른 슬롯에도 들어간다), 상태는 안에서 만들거나 밖에서 받은 원천을 되돌려 쓰고(체크박스), 자식은 11의 `Slot`을 `props.Children or q.None`으로 받는다. 안쪽 인스턴스에 덧붙일 것은 `q.Spread`로 받는다(직접 적은 문자 키가 이긴다).
- [`13-component-types.md`](./getting-started/13-component-types.md) — 컴포넌트에 타입 붙이기(`--!strict`): 설정 모듈에 마커 타입 재수출(`StateMarker`·`SourceMarker`·`SlotMarker`·`SlotElement`·`RefInMarker`·`ModifierInto`), props·반환 타입, 넘겨받는 자리는 T에 공변인 마커로(`Slot<T>`·`State<T>`는 불변), 원소를 받으면 `SlotElement<T>`, 메서드가 필요하면 `q.Marker.toSource`/`toState`.
- [`14-functions.md`](./getting-started/14-functions.md) — 함수로 묶기: `:Apply`로 `q.Operator` 계산 붙이기(인자 있는 연산은 불러서 넘긴다), 같은 모양의 함수 직접 만들기(`highlightColor(10)`), Modifier에 스타일 함수 덧입히기, 컴포넌트에 함수 넘기기(안쪽 값을 받아 `q.Spread`를 돌려준다), Hook 규칙이 없는 이유 한 문장.
- [`15-lists.md`](./getting-started/15-lists.md) — 목록 만들기: 인자 없는 `q.Slot()`에 `:List`(데이터·`updateFn`·`keyFn`)를 걸어 `CounterBoard`가 항목마다 `Counter`를 만든다. 추가 버튼(`:Emit`, 늘어나기만 하는 `Id`), 반환 넷 표, 바뀌는 값은 `userdata`의 `Source`로, `Offset`이 필요할 때 `:Single`.
- [`16-context.md`](./getting-started/16-context.md) — 층을 건너 값 넘기기: `Provider<T>` 모듈(`q.Context.Provider`), `q.Context():Set`으로 담아 `Ctx` prop으로 넘기고 `CounterBoard`는 모른 채 건넨다, 말단은 `:Get`(없으면 에러, `:Peek`은 `nil`). 트리 조회 없음, 만든 뒤 바꾼 값은 이미 뜬 카운터에 닿지 않는다.
- [`17-store.md`](./getting-started/17-store.md) — 설정값 여럿을 한 곳에 담기: `q.Store`는 이름 붙은 `Source` 묶음(`settings.Step`은 넣은 그 `Source`), `Store<T>`를 `Context`에 담아 넘기고 `CounterBoard`는 그대로, 보폭 버튼으로 바꾼 값이 이미 뜬 카운터까지 퍼진다.
- [`18-animation.md`](./getting-started/18-animation.md) — 움직이게 하기(바텀업): §1 `:Compute` 안에서 `q.Tween`을 직접 만들어 값마다 시간을 다르게, §1-1 `Started`/`Completed`/`Cancelled`로 끝났을 때 알기(소스를 거쳐 버튼 글자로), §2 옵션이 늘 같으면 `:Apply(q.Animate { … })`. 끝에 18장 `Counter.luau` 전체.
- [`19-blocker.md`](./getting-started/19-blocker.md) — 흐름을 잠시 막기(따로 돌리는 스크립트): 값 둘을 같이 바꾸면 중간 값이 한 번 쓰이는 것을 03장의 `print`로 보고, `q.Blocker`를 `:Compute` 뒤에 붙여 `:On()`/`:Off()`로 알림을 한 번에. 막는 동안에도 값은 최신, 일시정지는 `Blocker`를 따로.
- [`20-laziness.md`](./getting-started/20-laziness.md) — 값은 언제 흐르나: 03장 3절의 `print` 실험을 이어, 읽는 쪽이 없으면 계산하지 않음·두 길로 알림이 와도 계산은 한 번·`Observer`/`Effect`는 스스로 돌고 알림을 받기 전 변경은 한 번, 앞 장의 자리(`Slot:List`·`Blocker`)를 한 표로. 그래서 계산 함수는 바깥을 고치지 않는다.
- [`21-handlers.md`](./getting-started/21-handlers.md) — 자리에 놓인 값은 누가 처리하나(핸들러 맛보기): 자리마다 첫 승낙 핸들러가 맡는다(`q.Dispatch.listHandlers`/`getHandler`), `State<T>`는 담긴 값을 꺼내 같은 자리에 다시 놓는다(`State<X>`가 되는가 = `X`가 되는가), 갈아 끼우면 앞의 것이 물러난다(`Effect` 뒤처리 한 번, 표 하나). 남의 코드를 읽을 수 있는 정도가 목표.
- [`22-wrap-up.md`](./getting-started/22-wrap-up.md) — 정리: 00~21장 한 줄 요약, 화면을 내릴 때(`q.dispose`), 다음 읽을 곳(2.x에서 오는 분은 개요 문서로 보낸다).

### How-To Guides (실전 레시피) — 12편
컴포넌트 경계 규약이 첫 장이다. 디버깅(10)은 순서 없는 부록이고, 11은 부록 뒤에 온다.
- [`01-component-conventions.md`](./how-to/01-component-conventions.md) — 여러 화면에서 쓸 버튼 만들기: 기본 스타일 뒤에 바깥의 `Modifier`를 놓기(바꿔도 되는 것과 안 되는 것), 받은 값을 놓지 않으면 조용히 사라지는 함정, 안쪽 원소에 `Spread` 받기와 `q.OnEvent`, 자식을 `SlotElement`로 받기, 값이든 State든 받는 prop, `--!strict`에서 더 적는 타입.
- [`02-form-validation-pattern.md`](./how-to/02-form-validation-pattern.md) — 가입 폼 만들기: 입력값·판정·제출 결과를 한 테이블로 묶어 폼 바깥에서 만들어 넘기기, `q.Store`와 `:Compute` 판정, `q.Out`으로 잇기, 제출 결과를 `Observer`로 받기(콜백으로 받는 대안), 앞뒤 공백은 판정에서 다듬고 입력창은 `FocusLost`에서.
- [`03-long-lists-and-windowing.md`](./how-to/03-long-lists-and-windowing.md) — 긴 목록: 기본 계약은 [시작하기 15](./getting-started/15-lists.md)로 보내고, `LayoutOrder`/`Position` 바인딩·윈도잉·`Throttle`·"안 해주는 것"만 다룬다.
- [`04-network-and-input-bridge.md`](./how-to/04-network-and-input-bridge.md) — `RemoteEvent`·`UserInputService`를 `Source:Set`으로 격리, `Effect` cleanup과 생명주기 훅.
- [`05-theme-and-dynamic-styling.md`](./how-to/05-theme-and-dynamic-styling.md) — 다크 테마와 라이트 테마: 색에 역할 이름을 붙인 토큰(`q.Operator.Indexed`로 팔레트에서 읽고 `q.Animate`로 부드럽게), 토큰을 `Modifier`와 프로퍼티에 쓰기, 스위치 하나로 화면 전체 바꾸기.
- [`06-headless-testing.md`](./how-to/06-headless-testing.md) — 반응형 그래프(`Source`/`Compute`/`Store`/`Blocker`)는 평범한 `luau` CLI에서 실측된 require 경로로 그대로 검증됩니다. 화면 트리까지 검사하는 법(자기 프로바이더)은 확장 03으로 보낸다. 이 저장소 자체의 테스트는 `CONTRIBUTING.md`.
- [`07-studio-ui-binding-and-claim.md`](./how-to/07-studio-ui-binding-and-claim.md) — `q.Claim(inst, q.Mapper...)` 디스크립터, claim-once·직계 자식 전부 매핑·공동 소유 컨테이너는 대상 밖.
- [`08-migrating-from-v1.md`](./how-to/08-migrating-from-v1.md) — quad 2.x(`Init(id)`/`Class "Frame"`/`Store.GetStore`)에서의 이관: 툴체인 플래그, 개념 대응표, 제거된 기능과 경로, strict 블로커 표.
- [`09-overlays-modal-toast.md`](./how-to/09-overlays-modal-toast.md) — 떠 있는 것 열고 닫기: `Visible` 유지 vs 조건부 자식(`State<Instance?>`)으로 모달을 열고 닫기, `q.Context`로 깊은 트리거에서 뿌리의 오버레이를 열기, `Slot:List`로 토스트 큐, `q.Fallback`으로 던진 에러를 에러 모달에 담기. 화면을 다시 지어도 죽지 않는 기본 레이어(지연 생성·살아 있는지 동기 판정·다시 붙이기), 바깥 클릭으로 닫기(전체 화면 잡이 대 좌표 판정, 표면 클릭 싱크), Escape 스택(연결 하나·맨 위만·`Effect` cleanup으로 수명 묶기).
- [`10-debugging-and-troubleshooting.md`](./how-to/10-debugging-and-troubleshooting.md) — **부록**(순서 없음): 에러 메시지 모양(`주어: 이유`, 받은 값을 말할 땐 `(got X)`)과 표면 blame의 한계, 현업 함정 일곱(문구는 소스 verbatim).
- [`11-agent-skill.md`](./how-to/11-agent-skill.md) — AI 코딩 에이전트 스킬 `quad-ui-dev`의 설치와 사용(사이트에는 한국어 안내만 두고 영문 스킬 본문은 레포 링크로): 스킬 폴더의 파일 넷, Claude Code 설치(폴더 통째 복사, 태그 고정), 자동 호출·`/quad-ui-dev`, 낸 코드의 확인 둘(strict·실행), 다른 에이전트, 갱신.
- [`12-search-and-debounce.md`](./how-to/12-search-and-debounce.md) — 검색창 만들기: 글자마다 찾던 검색창을 `q.Debounce`로 입력을 멈추면 한 번만 찾게, 엔터에는 `Flush`, 닫을 때는 `Cancel`, 버튼 연타에는 `q.Throttle`, 임시 저장에는 `MaxTime`.

### API Reference — 손으로 관리하는 심볼 레퍼런스(35편 + 색인 — core 11·sugar 6·roblox 6·extend 2·errors 10)
**타입당 1페이지**, 메소드는 `##` 절(앵커)이고, 페이지는 시그니처 → 인자 표 → 반환 → 동작(불변식·**에러 문구 verbatim**) → 예제 → 관련 순서다. Roblox 클래스별 페이지는 없다 — 표면 한 페이지·한 예시만 두고 각 클래스의 프로퍼티·이벤트는
Roblox 공식 레퍼런스로 유도(React가 DOM 요소를 설명하지 않듯).
- [`00-index.md`](./reference/00-index.md) — 심볼 → 페이지 색인.
- `core/`(quad-base) 11편 — [모듈](./reference/core/01-quad-module.md)(NewModule/RunInit/AddPlugin/UseProvider) · [Source](./reference/core/02-source.md) · [State](./reference/core/03-state.md) · [Store](./reference/core/04-store.md) · [Observer·Effect](./reference/core/05-observer-effect.md) · [Slot](./reference/core/06-slot.md) · [Ref](./reference/core/07-ref.md) · [Modifier](./reference/core/08-modifier.md) · [Tag·Attr](./reference/core/09-tag-attr.md) · [센티널·수명 스텁](./reference/core/10-lifetime-sentinels.md) · [술어 `is*`](./reference/core/11-predicates.md).
- `sugar/` 6편(사이트 사이드바에서는 Core 아래 하위 그룹 — quad-base 안의 순수 슈거) — [Context](./reference/sugar/01-context.md) · [Operator](./reference/sugar/02-operator.md) · [Debounce·Throttle](./reference/sugar/03-debounce-throttle.md) · [생명주기 훅](./reference/sugar/04-lifecycle-hooks.md) · [Fallback·Traceback](./reference/sugar/05-fallback-traceback.md) · [Blocker](./reference/sugar/06-blocker.md)(`state:Gate` 위의 정책).
- `roblox/`(quad-roblox, 배지 Roblox) 6편 — [설치·확장 표면](./reference/roblox/01-install.md) · [`q.Elem`](./reference/roblox/02-elem.md)(표면 한 예시 + Roblox 문서 유도, 레거시 프로퍼티, 클래스 맵·`q.ForClasses`) · [`q.Modifier`·`q.Spread`](./reference/roblox/03-modifier-spread.md) · [Claim·Mapper](./reference/roblox/04-claim-mapper.md) · [OnChange·OnEvent·Out](./reference/roblox/05-onchange.md) · [Tween·Animate](./reference/roblox/06-tween-animate.md).
- `extend/`(배지 Advanced) 2편 — [백엔드 프로바이더 규약](./reference/extend/01-backend-provider-contract.md) · [Dispatch·Handler 계약](./reference/extend/02-dispatch-handler-contract.md).
- `errors/`(배지 QuadNNNN) 10편 — [에러 코드 색인](./reference/errors/00-index.md) + 층별 아홉 페이지(`### QuadNNNN` 절마다 메시지·언제·고치려면·참고).

### The Quadnomicon — 12권
> Rustonomicon 스타일 — 초보자용이 아니다. 입문은 [Getting Started](./getting-started/00-installation.md)부터.

- [Vol. 1](./quadnomicon/01-revision-and-epochmap.md) 32-bit Wrapping Revision과 EpochMap — `bit32.bnot(-rev)` 랩어라운드 감소(성능이 이유), 2^32 랩은 도달 가능하지만 오판정 조건이 한 점.
- [Vol. 2](./quadnomicon/02-slot-prefix-sum-tree.md) Slot-in-Slot 부분합 트리 — `rawSplice`의 부기 먼저·물리 한 번, Roblox `nativeMove`/`nativeSwap`는 의도된 no-op.
- [Vol. 3](./quadnomicon/03-luau-memory-topology.md) Luau 메모리 토폴로지 — Ephemeron 없는 weak 테이블과 `Relate`, `bindLifetime` 앵커, "quad가 만든 Instance는 Destroy로만 회수된다".
- [Vol. 4](./quadnomicon/04-covariant-markers.md) 공변 마커 — 입력 자리의 `StateMarker<T>`(슬롯 유니언이 최대 11팔에서 기본 세 팔, 보간 가능 타입은 네 팔로), 한도 플래그의 계기(3.3까지의 생성 표면 이야기).
- [Vol. 5](./quadnomicon/05-non-destructive-portal-and-ownership.md) 비파괴 언마운트와 소유권 공리 — 비파괴는 `State<Slot>` 교체와 `OwnsElements = false`에 한정, 기본 `OwnsElements = true`는 파괴.
- [Vol. 6](./quadnomicon/06-liveness-gate-and-isolation.md) 단일 인자 생존 게이트 — `canBound(v) == not canExecute(v)`, GC 앵커는 `nativeClaim`의 `ClassName` 커넥션.
- [Vol. 7](./quadnomicon/07-instance-identity-and-gc-philosophy.md) 인스턴스 신원·네이티브 GC·`Claim` 계약.
- [Vol. 8](./quadnomicon/08-extensible-dispatch-engine.md) 디스패치 엔진 — `Handler` 계약(`isHandlable`/`priority`/`process → retractor`), 밴드 HIGH/NORMAL/LOW/FALLBACK, `keyType` 버킷, (A)/(B) 하강 diff.
- [Vol. 9](./quadnomicon/09-fragment-breakthrough-and-domless-slot.md) 형제 여럿을 반환하는 컴포넌트와 DOMless Slot 트리.
- [Vol. 10](./quadnomicon/10-multi-backend-abstract-machine.md) 다중 백엔드 추상 기계 — 주입 op 묶음, 생명주기 넷, `UseProvider`(성공 후 마킹).
- [Vol. 11](./quadnomicon/11-static-grepability-and-error-architecture.md) 정적 grep 가능성·표면 blame·에러 아키텍처 — 리터럴은 raise 줄에 통째로(보간은 씀), `setFuncLevel(level, ...fns)`는 nil에 즉시 던짐.
- [Vol. 12](./quadnomicon/12-two-ways-to-receive-a-wave.md) 파동을 받는 두 방식 — `Observer`는 통지가 올 때마다 그 자리에서, `Effect`는 도는 중에 온 것을 `_pending`으로 접어 끝난 뒤 한 번 더; 그 하나에서 자기 상류 되쓰기(Effect 정의·Observer 정의 안 됨)와 예외(Effect 죽음·Observer 자가 치유)의 네 결과가 나온다.

### Extend (확장) — 3편
quad 위에 라이브러리·플러그인·핸들러·백엔드를 만드는 사람을 위한 트랙. 찾아보는 계약은 레퍼런스의 `extend/` 두 쪽에 그대로 있다.
- [`01-library-on-quad.md`](./extend/01-library-on-quad.md) — quad 위에 라이브러리(킷) 얹기: 라이브러리는 게임의 `q`를 받는 팩토리(`require(<킷>/src)(q)`), 모듈마다 `q:GetOrCreate`로 q당 한 벌(반환 주석 `typeof(build(nil :: any))` 필수), 진입점의 `q:AssertProvider`와 문자열 열쇠, 타입 모듈과 타입 내보내기(quad 타입의 문은 하나로), `q.errorNamespace`로 공개 함수 표면 태깅, 하지 말 것.
- [`02-generic-component-types.md`](./extend/02-generic-component-types.md) — 제네릭 컴포넌트의 타입: State props를 `q.State<T>`로 받으면 부르는 줄에서 `T`를 추론하지 못하는 문제, 읽는 자리는 `q.StateMarker<T>`와 `q.Marker.toState`, 쓰는 자리는 `q.SourceMarker<T>`와 `q.Marker.toSource`(`T`에 불변), `<<T>>`로 타입 인자 주기.
- [`03-testing-with-a-provider.md`](./extend/03-testing-with-a-provider.md) — 프로바이더를 붙여 헤드리스로 테스트하기: 공개 mock 없이 자기 프로바이더를 `UseProvider`로 설치(한 슬롯, `NewModule`로 격리, strict 반환 타입 함정, `AssertProvider`를 부르는 킷), 묶이기 전의 `Observer` 보류와 `bindLifetime`, `q.Dispatch.drive`로 트리 조립을 물리 자식 수로 검사.

### Agent Tooling — [`skills/quad-ui-dev/`](./skills/quad-ui-dev)
AI 코딩 에이전트용 스킬(영문 유지 — 토큰 경제성). [`SKILL.md`](./skills/quad-ui-dev/SKILL.md)(온톨로지·금지 패턴·strict 타입 요구사항),
[`references/code-recipes.md`](./skills/quad-ui-dev/references/code-recipes.md)(mock에서 실행 확인된 레시피 여섯),
[`references/rules-and-invariants.md`](./skills/quad-ui-dev/references/rules-and-invariants.md)(소스 verbatim 에러 문자열 → 처방),
[`references/v1-migration.md`](./skills/quad-ui-dev/references/v1-migration.md)(2.x 코드 이관 — 대응표·제거된 기능·strict 블로커).
인간용 트랙과 내용이 겹치는 것은 의도된 것이다.
설치·사용 안내는 실전 레시피 11장([`how-to/11-agent-skill.md`](./how-to/11-agent-skill.md))이 맡는다.

---

## 3. 이 문서를 고칠 때

문서를 고치는 기여자용 규약(스니펫 검사, 링크, 사이트 미리보기)은 저장소 루트 [`CONTRIBUTING.md`](../CONTRIBUTING.md)의 "문서 고치기" 절에 있다.
