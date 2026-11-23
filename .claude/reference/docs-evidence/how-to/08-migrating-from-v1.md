---
format: 1
title: docs/how-to/08-migrating-from-v1.md — 걷어 낸 근거 기록
description: docs/how-to/08-migrating-from-v1.md에서 걷어 낸 근거·날짜·결정 기록 원문
status: active
---

# `docs/how-to/08-migrating-from-v1.md`에서 걷어 낸 근거 기록

2026-11-23 사용자 결정(desk Q18 c, 원칙 1 — 독자 본문엔 독자에게 필요한 것만)으로 독자 본문에서 옮긴 원문. 항목마다 있던 절, 그 줄의 원문(그대로), 고친 뒤의 줄(줄째 지웠으면 "(줄 지움)").

- 절: ## 2. 툴체인 먼저

  원문:

  ```text
  <!-- v1 소스 확인 2026-09-11: 2.24 exports.lua의 Init은 id가 없으면 매번 새 this를 만든다. v2 UseProvider의 멱등·락은 quad-base init.luau. -->
  ```

  고친 뒤: (줄 지움)

- 절: ### 스토어 — 이름 조회는 없고, 값은 `Source`다

  원문:

  ```text
  <!-- mock 실측 2026-09-11: store.Text = "x" 뒤 필드는 plain string이 되고(rawequal false), 먼저 만든 라벨은 옛 Source를 계속 본다 — 옛 Source:Set()이 여전히 라벨을 갱신했다. -->
  ```

  고친 뒤: (줄 지움)

- 절: ### 파생 — dep은 값이 아니라 핸들로 온다

  원문:

  ```text
  <!-- v1 소스 확인 2026-09-11: 2.24 store.lua의 CalcWithDefault/CalcWithNewValue가 with(tstore, set, rawKey, withItem)로 호출한다. -->
  ```

  고친 뒤: (줄 지움)

- 절: ### 연산자 — `Sum`은 숫자 전용이다

  원문:

  ```text
  <!-- mock 실측 2026-09-11: :Apply(Sum(5)):Apply(Alternative(0))는 "attempt to perform arithmetic (add) on nil and number"로 죽고, 역순은 5를 준다. Alternative는 nil→Guest, 값→값, 다시 nil→Guest로 매번 적용된다. v1 소스 확인: 2.24 store.lua에서 dvalue를 보는 곳은 CalcWithDefault뿐이고 갱신 경로 CalcWithNewValue에는 없다. -->
  ```

  고친 뒤: (줄 지움)

- 절: ### 애니메이션 — `:Tween{}`은 `:Apply(q.Animate{})`로

  원문:

  ```text
  <!-- v1 소스 확인 2026-09-11: 2.24 md/kr/include/tweenOptions.md가 Easing(문자열|함수, 기본 Exp2)·Direction(문자열, 기본 Out)을 정의한다. v2가 복사하는 필드 아홉은 quad-roblox Animate의 FIELDS, 기본 Style은 Property 핸들러의 buildInfo. mock 실측 2026-09-11: Easing 키를 넣어도 q.Animate/q.Tween 생성이 통과하고, strict luau-lsp도 모르는 키를 잡지 않았다(Time = "문자열"은 잡는다). -->
  ```

  고친 뒤: (줄 지움)

- 절: ### 관측 — `:Register`/`:Observe` 자리

  원문:

  ```text
  <!-- mock 실측 2026-09-11: s:Observer(fn)도 q.Effect(fn, s)도 만드는 그 줄에서 콜백이 한 번 찍혔다. v1 소스 확인: 2.24 store.lua의 Register는 등록만 한다. -->
  ```

  고친 뒤: (줄 지움)

- 절: ### 마운트 — `Mount`는 `.Parent`다

  원문:

  ```text
  <!-- mock 실측 2026-09-11: D.Frame({Name="첫째"},{Name="둘째"})는 에러 없이 통과하고 Name이 "첫째"로 남았다. v1 소스 확인: 2.24 class.lua의 Make가 pack(...)으로 여러 테이블을 돌고, Import(ClassName, defaultProperties)가 그 기본값 테이블을 마지막 인자로 덧붙인다. -->
  ```

  고친 뒤: (줄 지움)

- 절: ### 마운트 — `Mount`는 `.Parent`다

  원문:

  ```text
  <!-- mock 실측 2026-09-11: D.Frame { (false and D.TextLabel{}) } 은 아래 메시지로 죽고, `or q.None`을 붙이면 자식 0개로 통과했다. v1 소스 확인: 2.24 class.lua의 자식 분기가 `indexType == "number" and valueType ~= "boolean"`이라 boolean을 건너뛴다. strict 검사 2026-09-11: (cond and D.TextLabel{...}) or q.None 을 자식 자리에 둔 파일이 플래그 넷으로 클린. -->
  ```

  고친 뒤: (줄 지움)

- 절: ### 컴포넌트 — `Class.Extend()`는 함수 하나로

  원문:

  ```text
  <!-- v1 소스 확인 2026-09-11: 2.24 class.lua의 this:Destroy가 `if unload then unload(self,object) else destroy(object) end`이고, :Update 경로가 옛 인스턴스에 대해 self:Destroy(lastObject)를 부른다. v2 OnDestroyed는 quad-base LifecycleHooks에서 Effect의 정리 함수로 만들어진다. -->
  ```

  고친 뒤: (줄 지움)

- 절: ### 이벤트와 훅

  원문:

  ```text
  <!-- v1 소스 확인 2026-09-11: 2.24 event.lua의 Property:: 특수 바인딩이 func(this, this[property])로 부른다. mock 실측 2026-09-11: v2 콜백은 인자 하나(값)만 받았다. -->
  ```

  고친 뒤: (줄 지움)

- 절: ### 이벤트와 훅

  원문:

  ```text
  <!-- mock 실측 2026-09-11: 같은 props에 Text = "초기값"과 q.OnChange("Text", …)를 같이 두면 생성 직후 이미 1회 호출됐고 인자는 "초기값"이었다. v1 소스 확인: 2.24 class.lua의 Make가 이벤트 바인딩을 프로퍼티·자식 뒤에 연결한다. 지연 신호 모드에서의 v1 동작은 실측하지 않았다. -->
  ```

  고친 뒤: (줄 지움)

- 절: ### 이벤트와 훅

  원문:

  ```text
  <!-- v1 소스 확인 2026-09-11: 2.24 class.lua의 Make는 문자 키 프로퍼티 → 숫자 키 자식·스타일 → 이벤트 바인딩 순으로 돌고, Event.Created는 그 이벤트 바인딩 단계에 있다. mock 실측 2026-09-11: OnCreated 안에서 읽은 Text가 nil(props 미적용)이었고, 훅이 쓴 값은 props 값으로 덮였다. OnRendered에서는 props 값이 보였다. -->
  ```

  고친 뒤: (줄 지움)

- 절: ### 스타일 — `Style`은 `Modifier`로

  원문:

  ```text
  <!-- mock 실측 2026-09-11: 같은 키를 가진 Modifier 둘을 {A, B}로 놓으면 B가, {B, A}로 놓으면 A가 이겼다. 명시 프로퍼티는 둘 다 이겼다. v1 소스 확인: 2.24 class.lua의 ProcessQuadProperty가 `if processedProperty[index] then return end`로 시작하고 props를 1..n 정순으로 돌아, 먼저 처리된 쪽(배열 앞)이 이긴다. -->
  ```

  고친 뒤: (줄 지움)

- 절: ### 스타일 — `Style`은 `Modifier`로

  원문:

  ```text
  <!-- v1 소스 확인 2026-09-11: 2.24 class.lua의 Corner/PaddingAll/PaddingAllOffset/Scale이 대상 자신이거나 FindFirstChildOfClass로 찾은 것을 쓰고, 없을 때만 _quad_round 등의 이름으로 만든다. v2는 자기가 만든 자식을 Relate로 기억하고 사용자가 만든 UICorner는 건드리지 않는다(InstanceShorthand). -->
  ```

  고친 뒤: (줄 지움)

- 절: ## 7. strict 체크리스트

  원문:

  ```text
  v1 코드를 직역하면 아래 열아홉 가지에서 막힙니다. 진단 문구는 실제로 나오는 문자열의 머리 부분입니다(**[2026-10-20]** 3.4.0 표면에서 바뀐 여섯 줄 — 인라인 `:Compute`, 이벤트 콜백 `self`, 숫자 키 `nil`, 미리 만든 props 테이블, `Text = 42`, 맵에 없는 클래스 — 은 그날 다시 쟀습니다. 요소 표면에 닿는 나머지(`Corner` 키, `Frame`에 `Activated`, `q.Ref(nil)`, `AttrKey` 문자 키)도 그날 같은 문구를 확인했습니다).
  ```

  고친 뒤: 

  ```text
  v1 코드를 직역하면 아래 열아홉 가지에서 막힙니다. 진단 문구는 실제로 나오는 문자열의 머리 부분입니다(3.4.0 표면에서 확인한 문구입니다).
  ```

- 절: ## 7. strict 체크리스트

  원문:

  ```text
  > **[2026-09-09] `Font`는 다시 씁니다 — 다만 레거시입니다.** 타입 표면에 `Font`/`FontSize`/`TextWrap`/`Transparency`가 돌아왔습니다(엔진이 Deprecated·Hidden으로 표시한 프로퍼티를 v1 마이그레이션용으로 되살린 결정). v1 코드를 그대로 옮길 땐 `Font = Enum.Font.GothamMedium`이 타입 검사를 통과하니 먼저 컴파일을 통과시키고, **새로 쓰는 코드와 정리 단계에서는 현행 API인 `FontFace = Font.fromEnum(Enum.Font.GothamMedium)`으로 옮기세요**. ⚠️ 에디터는 이 이름이 레거시라고 경고해 주지 않습니다(자동완성에도 hover에도 표시가 없습니다 — 그 몫은 문서에 있습니다). ⚠️ 같은 인스턴스에 `Font`와 `FontFace`를 섞지 마세요 — 승자가 정해져 있지 않습니다([레퍼런스: `q.Elem`](../reference/roblox/02-elem.md#문자-키--프로퍼티와-이벤트) 참고).
  ```

  고친 뒤: 

  ```text
  > **`Font`는 다시 씁니다 — 다만 레거시입니다.** 타입 표면에 `Font`/`FontSize`/`TextWrap`/`Transparency`가 돌아왔습니다(엔진이 Deprecated·Hidden으로 표시한 프로퍼티를 v1 마이그레이션용으로 되살린 결정). v1 코드를 그대로 옮길 땐 `Font = Enum.Font.GothamMedium`이 타입 검사를 통과하니 먼저 컴파일을 통과시키고, **새로 쓰는 코드와 정리 단계에서는 현행 API인 `FontFace = Font.fromEnum(Enum.Font.GothamMedium)`으로 옮기세요**. ⚠️ 에디터는 이 이름이 레거시라고 경고해 주지 않습니다(자동완성에도 hover에도 표시가 없습니다 — 그 몫은 문서에 있습니다). ⚠️ 같은 인스턴스에 `Font`와 `FontFace`를 섞지 마세요 — 승자가 정해져 있지 않습니다([레퍼런스: `q.Elem`](../reference/roblox/02-elem.md#문자-키--프로퍼티와-이벤트) 참고).
  ```
