# `audit/naming/` — 이름 토론 원문(외부자·내부자·다른 모델 계열)

**[2026-11-23 묶음, desk Q12]** `audit/` 바로 밑에 있던 항목을 주제별로 묶었다. 항목 이름은 옛 이름에서 `naming-` 접두만 뗐다(studio·types·review·perf는 옛 이름 그대로). 실측 결과 기록이라 본문은 고치지 않는다(경로 글자만 이동에 맞춰 고침).

- `defer-2026-10-15/` — **[2026-10-15, sonnet·Gemini 이름 검토]** 한 번만 짓는 Slot 설치의 이름 — 둘 다 `Lazy` 추천(`Defer`는 `task.defer`와 겹침), 사용자 동의로 `slot:Lazy(fn)`.

- `spread-2026-10-15/` — **[2026-10-15, sonnet·Gemini 이름 탐색]** 펴 넣는 묶음 도구의 이름 — 둘 다 `Spread` 추천, 사용자 동의(`research/component-flatten-sugar-plan.md` 5절).

- `devui-2026-10-20/` — **[2026-10-20, Gemini·sonnet·codex luna 이름 검토 — codex 첫 실사용]** devui 새 prop 넷과 구현한 셋 — `Toggled`(셋 다)·`NoPages`·`TabRounding` 유지·`OnFrame`(둘)·`AvailableSize`(Roblox `AbsoluteContentSize`와 반대 뜻)·`ScrollToRow`·`Focused` 양방향, 사용자 전부 동의.

- `devui-2026-10-21/` — **[2026-10-21, Gemini·sonnet·codex luna 이름 검토]** devui 창 메뉴바 자리 `MenuBar`(luna·Gemini; sonnet은 `Header`)와 버튼 아이콘 `Icon`(Gemini·sonnet; luna는 `IconImage`) — 다수안으로 구현, 위젯 `Devui.MenuBar`는 셋 다 범용 유지.

- `devui-2026-10-21b/` — **[2026-10-21, 세 계열 이름 검토]** devui 팝업 다섯 — `AnchorRect`·`PopupPanel`·`OpenMenu`·`MenuButton`(`Children`)·`KeepOpen`, 다수안으로 구현.

- `devui-2026-10-21c/` — **[2026-10-21, 세 계열 이름 검토]** devui 대화상자 — `OpenDialog`·`Modal`(`"None"|"Window"|"Global"`)·`OpenConfirm`(`ConfirmLabel`/`CancelLabel`, `OnResult`), 다수안으로 구현.

- `devui-2026-10-21e/` — **[2026-10-21, 세 계열 이름 검토]** 검색 목록(`SearchCombo`·`Items`·`DisabledReason`·`ItemIcon`·`OnPick`; 여는 함수는 세 갈래 동률이라 사용자가 `OpenSearchList`로 정함)·`VirtualTable`(`Text`·`OnRowClick`·`SelectedKeys`)·Overlay `BlockingCount`. 표는 그 폴더 README.

- `base-2026-10-22/` — **[2026-10-22, 세 계열 이름 검토]** base 표면 둘(q별 결과 캐시·프로바이더 단언, 킷 `Kit(q)` 패키지화용) — 다수안 `GetOrCreate(key, build)`·`AssertProvider`·선언은 `q.Backend` 아래 — 사용자 판정 2026-10-22.

- `devui-2026-10-21d/` — **[2026-10-21, 세 계열 이름 검토]** devui 후보 묶음 — `OpenCopyDialog`·`Selection`(`Replace`/`Toggle`/`Extend`, `modeFromKeys`)·`TreeRows`(`MoreCount`, `More`)·`VirtualRows` `Follow`·`RowIndexAt`·`ColorModel`·`ColorPicker3`·`OpenColorPicker`·`NoPicker`.

- `spread-into-2026-10-20/` — **[2026-10-20, Gemini·sonnet·codex luna 이름 검토]** Spread 입력 이름 — `SpreadInto<C>`(셋 다 유지)·`FieldSpread`/`TrackSpread` 유지·`:Add`→`:Append`(먼저가 이김 규칙에서 `Add`는 덮어쓰기로 읽힘), 사용자 확정(`research/component-flatten-sugar-plan.md` 5절 끝).

- `classmap-escape-2026-10-20/` — **[2026-10-20, Gemini·sonnet·codex luna 이름 검토]** 사용자 클래스 맵 탈출구 — 셋 다 `With` 변경, 1순위 `For`·`Classes`·`ForClasses`로 갈림 → `q.ForClasses` 사용자 확정(`archive/surveys/2026-09-30-declaration-surface-plan.md` 5절 끝).

- `onevent-2026-10-16/` — **[2026-10-16, sonnet·Gemini 이름 탐색]** `OnChange`의 짝인 배열부 이벤트 디스크립터 — 둘 다 `OnEvent` 추천(차선 sonnet `On`, Gemini `Connect`).

- `ctor-2026-10-16/` — **[2026-10-16, sonnet·Gemini 이름 탐색]** 클래스 이름으로 요소 생성자를 꺼내는 함수 X·`q.New()` 개명·공용 모듈 네임스페이스 — X는 sonnet `Class`/Gemini `New`, 둘 다 `NewModule`·별도 테이블 권고.

- `arritem-2026-10-16/` — **[2026-10-16, sonnet·Gemini 이름 탐색]** props 배열 자리 값의 타입(지금 `<Class>Elem`) 새 이름 — sonnet `Entry`, Gemini `Content`(Roblox `Content` 타입과 충돌 — 메인 확인).

- `table-review-2026-10-16/` — **[2026-10-16, Gemini 체계 검토 + sonnet 찬반 토론]** Declaration 이름표 초안 검토 — Elem은 토론이 "값·타입 이름을 갈라도 되나"로 좁혀짐, Gemini `Ctor`·`ModifierInto`·`Spread<C>`·`PropertyMap`과 빠진 축 다섯.

- `marker-helper-2026-11-06/` — **[2026-11-06, codex gpt-6-luna·Gemini 이름 검토]** marker → State 도우미 이름(`q.toState`/`q.Marker.toState`/`q.fromMarker`/`q.asState`) — 둘 다 `asState` 권고, 메인이 생태계 안 충돌을 확인, 사용자가 `q.Marker.toState`로 결정(README가 소스).

- `ref-wait-unwrap-2026-11-24/` — **[2026-11-24, sonnet 찬반 토론 1라운드]** Ref 대기 슈거(차 있으면 즉시, 비면 찰 때까지) 이름 — `WaitUnwrap`은 `:Wait` 접두와 문서의 `ref:Wait():Unwrap()` 합성처럼 읽혀 반대로 오해됨(두 쪽 인정), P `UnwrapWait`·Q `WaitForValue`(Roblox `WaitForChild` 관례), 사용자가 `UnwrapWait`로 결정(quad-base는 엔진 성향이 없어야 함, Unwrap된 값임을 스스로 말함). 합성은 `synthesis.md`.
