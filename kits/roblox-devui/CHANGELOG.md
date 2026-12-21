# Changelog — quad_kit_roblox_devui

이 킷의 소비자가 겪는 변화를 적습니다. 형식은 루트 `CHANGELOG.md`와 같습니다(Added / Changed / Deprecated / Removed / Fixed, 호환이 깨지면 **BREAKING**과 옮기는 법 한 줄).

버전은 `A.B.C`입니다 — A는 이 킷이 도는 quad의 메이저, B는 킷 자신의 breaking 번호(내려가지 않고, quad 메이저만 바뀔 때는 오르지 않습니다 — 예: 킷이 3.7.2일 때 quad 4로 옮기면 4.7.0), C는 호환을 깨지 않는 변경. 릴리즈 때 `scripts/check-version.py bump-kit kits/roblox-devui <version>`이 `[Unreleased]`를 버전 헤딩으로 자릅니다. 이 파일을 만든 2026-10-20 이전의 변화는 git 기록에 있습니다.

## [Unreleased]

_아직 게시되지 않은 변경입니다 — 다음 릴리즈에 실립니다. 비어 있으면 게시된 최신 버전이 곧 현재 상태입니다._

---

## [4.1.0] - 2026-12-21

### Added

- `Split`과 `Pane` — 창 안(또는 아무 Frame 안)을 손잡이로 크기를 바꾸는 칸으로 나눕니다. `Split`은 두 쪽 `First`와 `Second`(둘 다 필수, 각각 `Pane`이나 `Split`)를 `Axis`(`"LeftRight"` | `"TopBottom"`, State도 받음)로 나누고 `InitialRatio`로 `First`의 처음 몫을 정합니다(그 뒤로는 사용자가 끈 비율이 이김). 손잡이를 끌면 바로 양옆 두 칸만 바뀌고, 칸은 `MinSize`, `Title`(머리 줄), `Collapsible`(접는 화살표), `Collapsed`(두 방향), `Visible`를 받습니다. 접기 규칙과 최소 크기 양보는 창 분할과 같습니다. 바깥 `Split`의 `SavedLayout`(두 방향 Source)이 비율과 접힘을 이름으로 평평하게 내주고 받습니다(`SplitLayout`). 타입 `PaneProps`, `SplitProps`, `SplitAxis`, `SplitLayout`.
- `Window`의 `NoGroup: boolean?` — 참이면 그 창은 탭 묶음과 분할에 들지 않습니다. 끌어 놓아도 묶이지 않고, 다른 창도 그 창에 묶이지 않으며, 배치 가져오기도 같은 규칙입니다. 옮기기와 가장자리 붙이기는 그대로입니다(`NoDock`의 뜻은 바뀌지 않음).
- `Window`의 `OnOutsidePress: (() -> ())?`와 `ConsumeOutsidePress: boolean?` — 창이 포커스를 가진 동안 창 바깥이 눌리면 `OnOutsidePress`가 불립니다(닫을지는 쓰는 쪽이 정함). `ConsumeOutsidePress = true`면 창 바로 아래에 투명한 막을 깔아 그 누름 한 번을 먹고(다른 창과 게임에 닿지 않음) 창의 포커스를 풉니다. 기본은 먹지 않습니다.
- `OpenDialog`·`OpenConfirm`의 `CloseOnEscape: boolean?`(기본 참) — 거짓이면 Escape를 듣지 않습니다. 게임에서 Escape가 Roblox 메뉴도 여는 자리에, 닫기·취소 단추가 따로 있는 대화 상자용입니다. 띄운 창이 닫히면 같이 닫히는 것은 그대로입니다.

### Changed

- 진입 함수 `require(<킷>/src)(q)`가 `q`를 `QuadMarker`로 받습니다 — 게임의 `q`가 킷과 다른 `quad_types` 사본에서 타입을 얻어도 strict에서 타입 에러가 나지 않습니다. q가 아닌 값을 넘기면 `Devui: pass the game's q …` 에러가 그 호출 줄을 짚습니다(quad 4.1.0 이상).
- 런타임 의존이 `quad_roblox`에서 타입만 있는 `quad_roblox_types`로 바뀌었습니다. 쓰는 법은 그대로이고, 게임이 넘기는 `q`로 동작합니다.
- **BREAKING** (타입만): props가 반응형 값을 받는 자리가 `T | State<T>`에서 `T | StateMarker<T>`로 바뀌었습니다. 넘기는 쪽은 그대로이고(State·Source를 그대로 넘기면 됩니다), 큰 화면에서 나던 "too complex"와 긴 타입 에러가 줄어듭니다. `Devui.ButtonProps` 같은 공개 props 타입의 필드를 읽어 메소드를 부르던 래퍼는 타입 에러가 납니다 — 옮기는 법: `props.Text:Get()` 대신 `q.Marker.toState(props.Text):Get()`(리터럴일 수 있는 필드는 `type(v)`로 먼저 가르기). 이 킷은 quad 4.1.0 이상을 요구합니다.
- **BREAKING** (타입만): 위젯이 쓰는 prop(`Value`, `Open`, `Selected` …)이 `Source<T>`에서 `SourceMarker<T>`로 바뀌었습니다. `q.Source(...)`를 넘기는 쪽은 그대로입니다. `T`에 불변이라, 넓은 타입의 Source(`Source<any>` 포함)나 더 좁은 Source를 넘기던 자리는 타입 에러가 납니다 — 옮기는 법: Source를 받는 쪽 타입 그대로 만들기(`q.Source<<EnumItem>>(...)`), 제네릭 위젯의 타입이 추론되지 않으면 `RadioButton<<T>> { ... }`. 래퍼가 그 prop으로 메소드를 부르려면 `q.Marker.toSource(props.Value)`.
- `Window`의 내용 영역(`Content`)이 안쪽 `UIPadding`을 두는 대신 창 여백(`WindowPadding`)만큼 안으로 들어갑니다. 스크롤바가 창 가장자리에서 여백만큼 안쪽으로 오고, 스크롤된 내용이 창 가장자리가 아니라 여백 띠에서 잘립니다. 대신 `UIFlexItem` Fill로 남은 높이를 채우는 자식이 창 안에 맞습니다(전에는 엔진이 위아래 여백을 빼지 않아 아래가 창 밖으로 넘쳐 잘렸음). `AvailableSize` 값은 그대로입니다.

### Fixed

- `MenuButton`이 연 메뉴가 단추(또는 그 위의 창)가 숨겨지거나 파괴돼도 남던 것 — 이제 같이 닫힙니다.
- `OpenDialog`·`OpenConfirm`·`OpenColorPicker`가 `Window`를 받은 경우, 그 창이 숨겨지지 않고 곧장 파괴되면 대화상자가 남던 것 — 이제 닫히고 `OpenConfirm`의 `OnResult(false)`도 옵니다.
- `OpenColorPicker`를 아무 색도 바꾸지 않고 취소하면 `OnChange`가 원래 색으로 한 번 불리던 것 — 바뀐 게 있을 때만 부릅니다.
- `InputNum`의 −/+ 단추가 `Disabled`에도 활성으로 보이던 것 — 필드와 같이 흐려집니다.
- `Combo`(`SearchCombo` 포함): 목록이 열린 동안 `Disabled`가 되면 그 뒤의 고르기를 거부하고 목록만 닫습니다.
- `MenuButton`·`PopupPanel`의 기본 이름이 인라인이라 넘긴 `Modifier`의 `:Name(...)`이 지던 것 — 이제 넘긴 이름이 이깁니다(다른 위젯과 같음).
- `VirtualTable`에서 너비 없는 열이 둘 이상일 때의 에러가 다른 위젯처럼 호출한 줄을 가리킵니다. `Tooltip`의 사용 에러 머리가 공개 이름 `Devui.Tooltip:`입니다.
- 터치로 누른 채 손가락이 이웃 요소로 들어가면 그 요소의 `Interaction.drag`가 끌기를 새로 시작하던 것(`OnBegin`이 불림) — 엔진은 이때 같은 터치를 그 요소의 `InputBegan`으로 상태 Change로 다시 보냅니다. 이제 `UserInputState`가 Begin인 입력만 누름으로 봅니다. `Interaction.pointerDown`, `Interaction.hover`의 `Pressed`, 창 관리자의 누르면 앞으로 올리기도 같습니다.
- 창 탭 묶음(분할 칸 포함)의 최소 크기가 닫힌 탭의 `MinSize`까지 쳐서 묶음이 그만큼 줄지 않던 것 — 이제 열린 창만 칩니다(`NoResize`·`NoCollapse`와 같은 기준). 닫힌 탭을 다시 열 때 묶음이 그 창의 최소 크기보다 작으면 그만큼 커집니다(떠 있으면 크기, 붙어 있으면 패널 너비). 배치 가져오기가 연 창은 키우지 않습니다.
- `MenuBar`가 창보다 넓으면 창 밖으로 그려지던 것 — 이제 메뉴바 끝에서 잘립니다. 잘린 제목은 보이지 않고 눌리지 않습니다(메뉴가 열린 동안 다른 제목을 눌러 바꾸는 것도 포함). 열린 메뉴 팝업은 Overlay 층에 그려져 잘리지 않습니다.

## [4.0.0] - 2026-11-04

### Added

- pesde 패키지 `qwreey/quad_kit_roblox_devui`(roblox 타깃)로 게시합니다 — 첫 게시는 quad 4.0.0과 함께 4.0.0(`~4.0.0`으로 적으세요). 의존은 `quad_roblox`·`quad_types`(타입만 씀).
- `OpenSearchList({ At, Items, Format?, ItemIcon?, DisabledReason?, OnPick, Placeholder?, Width?, MaxHeight? })` — 검색 상자 아래 가상 목록을 지금 엽니다(수천 개 항목). 대소문자 무시 부분 일치이고 앞부분 일치가 먼저 옵니다. ↑↓로 고를 행을 옮기고(고를 수 없는 행은 건너뜀) Enter로 고르며 Escape로 닫습니다. `DisabledReason`이 문자열을 돌려주는 항목은 흐리게 이유를 붙이고 고를 수 없습니다.
- `SearchCombo<<T>>({ Text, Value, Options, Format?, OnChange?, Placeholder?, ... })` — `Combo`와 같은 규약의 상자이고, 누르면 그 아래에 `OpenSearchList`가 열립니다.
- `VirtualTable({ Columns, Rows, Key?, SelectedKeys?, OnRowClick?, RowHeight?, Header?, RowBg?, Follow?, ScrollToRow? })` — 머리줄과 고정 높이 글 행의 가상화된 표. 열은 `{ Title, Width?, Text, Align?, Color? }`이고, 폭 없는 열 하나가 남는 폭을 채우며 그 앞 열은 왼쪽부터, 뒤 열은 오른쪽 끝부터 놓입니다(폭 없는 열이 둘 이상이면 오류).
- `Overlay.BlockingCount` — 열린 팝업 중 입력을 받는 것(메뉴·Combo 목록·대화상자)의 수. `Count`와 달리 툴팁을 세지 않으므로 "메뉴나 대화상자가 열려 있나"는 이것으로 물으세요.
- `Tab`의 `Hooks: { any }?` — 탭 머리 단추에 붙는 훅(툴팁 핸들의 `.Hook` 등, `Button`과 같은 규약).
- `Window`의 `Key: string?`(창의 신원 — 한 `WindowManager` 안에서 유일, 겹치면 `Devui.Window:` 에러)·`Kind: string?`(창의 종류, 생략하면 `Key`)·`Icon: string?`(접힌 창 아이콘의 이미지, 없으면 제목 첫 글자).
- `WindowManager:ExportLayout(): WindowLayout`·`:ImportLayout(layout, factories?)`·`:ExportWindow(key): WindowState?`·`:ImportWindow(key, state)`와 출력 `WindowManager.Layout: State<WindowLayout>`, 타입 `Devui.WindowLayout`·`Devui.WindowState` — 키 있는 창의 열림·접힘·위치·크기를 JSON으로 바꿀 수 있는 평범한 표로 내주고 받습니다(저장은 앱 몫, 창 내용은 저장하지 않음). 불러오기는 언제 불러도 되고, 아직 없는 키는 그 창이 등록될 때 적용되며, 배치에 없는 창은 그대로 둡니다. `factories`(`Kind` → `function(key)`)는 저장 때 열려 있었고 아직 등록되지 않은 키에만 불립니다. `Floating`의 차례가 키 있는 창들의 겹침 순서(아래에서 위)라서 불러온 뒤 창을 어떤 차례로 만들어도 저장된 대로 쌓입니다. 형식은 README의 "창 배치 저장" 절.
- `Window`의 `OnCloseRequest: (() -> ())?` — 주면 × 단추가 이 함수만 부르고 `Open`을 건드리지 않습니다(앱이 저장할지 묻고 닫는 경로). 주지 않으면 지금처럼 닫힙니다.
- `WindowManager:ForgetWindow(key)` — 키를 배치에서 지웁니다(앱이 창을 정말로 닫을 때). 대기 키는 바로, 살아 있는 창의 키는 그 창이 사라질 때 지우고, 같은 키로 다시 만든 창은 처음부터 시작합니다.
- `Window` 가장자리 붙이기 — 제목줄을 끌어 컨테이너의 왼쪽·오른쪽 끝에 놓으면(미리보기가 보임 — 창과 같은 컨테이너에 그려져 Overlay 층이 없어도 보입니다) 그쪽에 붙습니다. 화면 끝에 세로 전체 띠(`WindowDockStrip`)가 생기고 그 안쪽에 패널이 놓이며, 같은 컨테이너의 떠 있는 창은 띠에 들어가지 못합니다. 띠를 누르면 접힌 패널을 펼치고, 포커스 없는 패널에 포커스를 주고, 포커스 있는 패널을 접습니다. 패널 안쪽 가장자리 손잡이(`WindowDockResize`)로 너비를 바꾸고(컨테이너 너비의 절반까지), 제목줄을 끌어 떼며, 컨테이너가 상단바 밑까지 덮으면 패널이 상단바 아래에서 시작합니다. 한 가장자리에 열린 창(또는 탭 묶음) 하나 — 차 있는 끝에 놓으면 붙지 않고 그 묶음에 탭으로 합쳐집니다(아래 탭 묶음 항목), 닫았다 다시 열면 그쪽으로 돌아갑니다(그 사이 차지됐으면 떠서 열림). 붙어 있는 동안 `Position`·`Size`는 떠 있을 때의 사각형만 기억합니다. 새 prop `NoDock: boolean?`(끌어서는 붙지 않음). README의 "가장자리 붙이기" 절.
- `WindowLayout`의 `Left`·`Right`(선택, `{ Width, Collapsed, Node, Position?, Size? }` — 붙은 창, 떼면 돌아갈 사각형 포함)와 `WindowState`의 `Dock: ("Left" | "Right")?`·`DockWidth: number?`. `Version`은 1 그대로이고 필드만 더했습니다. 붙은 창의 겹침 순서는 저장하지 않으며 불러오면 떠 있는 창들 아래에서 시작합니다.
- `Window` 탭 묶음 — 제목줄을 끌어 같은 관리자·같은 컨테이너의 다른 창의 제목줄(탭 자리에 끼움)이나 가운데(맨 끝 탭)에 놓으면(미리보기가 대상 전체를 덮음 — 나뉜 덩어리 안에서는 그 칸) 두 창이 사각형 하나·탭 줄 하나의 묶음이 되고 고른 창의 내용만 보입니다. 탭 줄은 열린 창이 둘 이상일 때 제목줄 자리에 나오고(접기 화살표 + 탭 `WindowTab`; 나뉜 덩어리 안의 칸은 창이 하나여도 늘; 탭 줄 끝 안에 들어가지 않는 탭은 그리지 않아, 창을 탭보다 좁게 줄여도 옆 창 위로 삐져나오지 않음), 탭을 누르면 고르고, 줄 안에서 끌면 순서를 바꾸고, 줄 밖으로 끌면 떼어 내 자기 크기로 띄웁니다(끌기가 이어짐). 탭을 닫으면 자리를 기억한 채 숨고 `Open:Set(true)`로 같은 자리에 돌아오며, 접기는 묶음 단위(나뉜 덩어리 안에서는 칸 단위 — 아래 분할 항목), 묶음은 한 덩이로 쌓입니다. 묶인 동안 창의 `Position`·`Size`는 합치기 전 사각형을 기억만 하고, 창이 하나만 남으면(닫힌 창·대기 키·키 없는 창도 셈) 그 창이 묶음 자리를 가져갑니다. 이미 묶음이 붙은 화면 끝에 놓으면 그 묶음에 합쳐집니다(빈 끝은 지금처럼 붙음, 접혀 띠만 남은 묶음은 대상이 아님; 나뉜 덩어리면 포커스가 마지막으로 있던 칸에). 판정은 포인터 아래 맨 위 창이 정합니다(합칠 수 없는 창이 위에 있으면 아무 일도 없음). 사각형 가장자리의 20% 띠는 분할 자리입니다(아래 분할 항목 — 3단계에서는 비워 두었음, Changed). 도크 너비는 묶음이 붙어 있는 동안만 공유되고, 떠 있는 묶음의 창들은 각자 기억하는 도크 너비를 지킵니다. `NoDock`은 가장자리 붙이기만 막고 탭 합치기는 막지 않습니다. README의 "탭 묶음" 절.
- `WindowLayout`의 노드가 탭 여럿(`Node.Tabs`, `Selected`는 그중 하나 — 닫힌 탭은 `Windows[key].Open = false`로 남음)을 담고, `Windows[key]`에 선택 필드 `Position`·`Size`(묶인 창의 합치기 전 사각형 — 탭이 둘 이상 실리는 노드에서 그 사각형이 있는 창에만 씀, 불러오면 창의 Source에 써 넣음)가 생겼습니다. `Version`은 1 그대로이고 필드만 더했습니다. 아직 없는 키는 그 창이 등록될 때 저장된 탭 자리로 들어갑니다. 제목줄 없는 창이나 다른 컨테이너의 창은 탭이 되지 않고 평범한 창으로 놓입니다. `ImportWindow`는 묶인 창을 먼저 묶음에서 빼고, `ExportWindow`는 묶음 소속을 싣지 않습니다.
- `Window` 분할 — 창을 끌어 다른 창(또는 탭 묶음, 나뉜 덩어리의 한 칸)의 가장자리 20% 띠에 놓으면 그 창을 그쪽으로 반으로 나눠 놓은 창이 그 절반을 차지합니다(대상은 자기 사각형 그대로, 비율 0.5; 미리보기가 그 절반을 덮음). 나뉜 덩어리의 바깥 가장자리에서 `FrameHeight` 두 배 안쪽 띠에 놓으면 덩어리 전체를 나눕니다(덩어리 전체 길이의 미리보기). 칸의 탭 줄 위는 여전히 탭으로 합치고, 바깥 띠보다 앞섭니다. 나눈 칸을 다시 나눌 수 있고(몇 겹이든), 붙은 패널도 네 방향으로 나뉩니다(위아래 = 한쪽 가장자리에 쌓기). 나뉜 덩어리 안의 칸은 창이 하나여도 탭 줄을 보이며, 탭을 끌면 그 창이 떨어지고 탭 줄 빈 곳을 끌면 덩어리 전체가 옮겨집니다(붙은 덩어리는 전체가 떨어짐). 두 칸 사이의 분할선(`WindowSplitter`)으로 경계를 옮기고(양쪽 최소 크기에서 멈춤 — 둘 다 들어가지 않으면 최소 크기가 양보해 `FrameHeight` 두 배까지 줄어듦; 한쪽 최소 크기에 다가가면 그쪽이 점점 어두워지고(최소 크기에서 80%, 더 밀면 바깥 끝까지 나머지), 최소 크기에서(6px 앞까지) 또는 그 너머에서 놓으면 어두워진 **작은 쪽**(`FrameHeight` 네 배)이 되고 — 작은 쪽을 끌어 열면 덮개가 옅어지다 최소 크기부터 포인터를 따라감 —, 작은 쪽을 누르면 두 쪽이 자리를 바꿈 — 덮개 `WindowDim`이 누름을 먹음, 저장은 분할 노드의 `Small = 1 | 2`), 칸의 접기 화살표는 그 칸만 접어 옆 칸이 자리를 차지합니다 — 위아래 분할에선 탭 줄 한 줄, 좌우 분할에선 화살표 든 세로 띠(`WindowFoldBar`). 칸은 같은 분할의 반대쪽 서브트리에 펼쳐진 채 보이는 칸이 있을 때만 접히고(아니면 화살표가 없고 앱의 `true`는 `false`로 되돌려짐), 그 조건이 깨지면 접힘이 풀립니다 — 한 분할의 양쪽이 모두 접히는 일은 없습니다. 떠 있는 나뉜 덩어리는 아이콘으로 접히지 않고, 붙은 덩어리는 화면 끝 띠로 패널 전체를 접습니다. 나뉜 덩어리 안 창의 `Collapsed`는 그 칸의 접힘(붙었으면 패널의 접힘도)이고, 앱이 `true`를 쓰면 그 칸이 접히고 `false`를 쓰면 펼쳐집니다(접힌 패널도 펼침). 칸의 창이 모두 닫히면 칸이 숨고 다시 열면 그 자리로 돌아오며, 칸의 마지막 창을 떼면 칸이 없어지고 칸이 하나 남으면 탭 묶음(창 하나면 평범한 창)으로 돌아갑니다. 덩어리가 붙은 화면 끝에 놓으면 포커스가 마지막으로 있던 칸(없으면 첫 칸)에 탭으로 합쳐집니다. 나뉜 덩어리를 탭 줄 빈 곳으로 끌어 다른 창의 탭 자리에 놓으면 그 창들이 모두 그 칸의 탭으로 평평하게 들어가고(나뉜 모양은 없어짐), 띠에 놓으면 덩어리의 나뉜 모양이 통째로 한쪽이 됩니다. 창마다 데코레이션 부품 `WindowFoldBar`·`WindowSplitter`가 늘었습니다(나뉘기 전엔 숨김; `NoTitleBar` 창은 둘 다 없고 `NoResize` 창은 분할선이 없음). README의 "분할" 절.
- `WindowLayout`의 노드가 이진 분할 `{ Split = "LeftRight" | "TopBottom", Ratio, Children = { <노드>, <노드> } }`(`Ratio`는 첫째(왼쪽·위)의 몫, 0과 1 사이)일 수 있고, 분할 안의 탭 셋 노드는 접혔을 때 `Collapsed = true`를 가집니다. `Version`은 1 그대로이고 필드만 더했습니다. 아직 없는 키는 등록될 때 저장된 칸의 탭 자리로 들어가고, 탭이 될 수 없는 창은 평범한 창으로 놓인 채 나머지 트리가 만들어집니다. 떠 있는 나뉜 덩어리의 묶음 `Collapsed`는 거짓으로 읽습니다.
- `OpenDialog({ Title, Children, Window?, Modal?, OnClose? })` — 대화상자를 지금 엽니다. `Window`(`Devui.Window`가 돌려준 루트)를 주면 그 창 가운데에 열리고 창을 따라가며, 없으면 화면 가운데입니다. 바깥을 눌러도 닫히지 않고 Escape로 닫힙니다. `Modal`은 막는 범위입니다: `"Window"`(기본 — 그 창의 내용을 어둡게 덮어 입력을 막고 다른 창은 쓸 수 있음, `Window` 필수), `"Global"`(화면 전체), `"None"`(막지 않음). 돌려받는 `DialogHandle`은 `IsOpen`·`:Close()`.
- `ColorPicker3({ Value?, OnChange? })` — 색 편집 패널(채도·명도 사각형, 색조 막대, 지금·원래 색 견본, R/G/B·hex 줄). 끄는 동안 `Value`에 바로 씁니다. 상태는 HSV라 검정·회색을 지나도 색조를 잃지 않고, 원래 색 견본을 누르면 되돌립니다.
- `OpenColorPicker({ Value, Title?, OnChange?, OnResult?, Window?, Modal? })` — 그 패널을 대화상자로 지금 엽니다. 바로 적용되고, 취소·Escape·닫기는 연 때의 색으로 되돌리며, `OnResult(ok, color)`가 한 번 불립니다.
- `ColorModel` — 색 계산 순수 모듈(HSV ↔ RGB, 색조 보존 쓰기, hex·채널 파싱). material 킷의 같은 이름 모듈과 같은 내용입니다.
- `InputColor3`: 견본을 누르면 같은 `Value`로 `OpenColorPicker`가 열립니다(그 행이 든 창을 막음, 창 밖이면 화면 전체). `NoPicker = true`면 전처럼 견본만.
- `VirtualRows`의 `Follow: boolean?` — 로그처럼 끝을 따라갑니다: 끝에 있는 동안(처음엔 끝) 행이 늘거나 창 크기가 바뀌면 새 끝으로, 위로 올리면 멈추고 끝으로 돌아오면 다시 따라갑니다.
- `RowIndexAt(list, y)` — `VirtualRows` 목록에서 화면 Y 아래의 행 번호(끌어 고르기·놓을 자리용, 화면 밖 위아래 행도 셈; 1..Count 밖이면 nil).
- `TreeRows` — 트리를 지금 보이는 행 배열로 평탄화(순수 함수, `VirtualRows`의 데이터 쪽). 접근자 `{ Children, Key, HasChildren?, MoreCount? }`만 알면 되고, 한 노드 펼치기·접기는 그 아래만 끼우고 뺍니다. 자식 페이징(“더 보기” 자리표시 행, `More` = 남은 수)과 아직 안 받은 자식(`MoreCount`, 서버 트리)을 지원합니다.
- `Selection` — 다중 선택 규칙(순수 함수): `apply(current, anchor, order, index, mode)`가 `"Replace"`(클릭)·`"Toggle"`(Ctrl/Cmd+클릭)·`"Extend"`(Shift+클릭, 기준점부터 보이는 순서대로) 결과와 새 기준점을 돌려줍니다. `prune`(사라진 키 빼기), `toSet`, `modeFromKeys()`(지금 눌린 수정키로 모드).
- `OpenCopyDialog({ Title?, Text, Window?, Modal? })` — 게임 스크립트엔 클립보드 API가 없어서, 글을 읽기 전용 여러 줄 상자에 넣고 전체 선택한 채 포커스를 줍니다(사용자가 Ctrl+C). 대화상자 안에서 포커스가 빠지면(스크롤바 누름) 그 선택으로 다시 잡고, [Select All]·[Close] 단추가 있습니다. 한 번에 하나만 열립니다(새로 열면 앞의 것이 닫힘). `Window`가 없으면 `Modal` 기본값은 `"Global"`.
- `OpenConfirm({ Title, Text, ConfirmLabel?, CancelLabel?, Window?, Modal?, OnResult })` — 확인 대화상자를 한 줄로 엽니다. `OnResult(ok)`는 정확히 한 번 불립니다: 확인 단추면 `true`, 취소 단추·Escape·`:Close()`·창 닫기면 `false`.
- `OpenMenu({ At = Vector2 | Rect, Children = function(scope) ... end })` — 아무 좌표(우클릭 메뉴)나 사각형 아래에서 지금 메뉴를 엽니다. `Menu`와 같은 팩토리·항목·하위 메뉴, 돌려받는 `MenuHandle`은 `IsOpen`·`:Close()`.
- `MenuButton({ Text?, Icon?, OnClick?, Children })` — 메뉴가 달린 단추. `OnClick`이 있으면 본체가 그것을 하고 ▾가 메뉴를 여는 분할 단추(본체가 `Disabled`여도 메뉴는 열림), 없으면 단추 전체(글·아이콘 + ▾)가 메뉴를 엽니다. 우클릭도 메뉴를 엽니다.
- `PopupPanel({ Children })` — 메뉴가 쓰는 팝업 몸통(배경·모서리·테두리·여백·세로 목록)을 직접 여는 팝업에 씁니다.
- `MenuItem`·`MenuToggle`의 `KeepOpen: boolean?` — 눌러도 메뉴가 닫히지 않습니다(토글 여럿을 이어서 바꿀 때).
- `Overlay:Open`의 `AnchorRect: Rect?` — 팝업이 붙은 화면 사각형(메뉴 제목, 드롭다운 상자, 우클릭 지점의 크기 0 사각형). 주면 넘치는 축을 그 사각형의 반대쪽으로 뒤집습니다(아래 → 위, 오른쪽 → 왼쪽).
- `MenuItem`·`MenuToggle`의 `Hooks: { any }?` — `Button`과 같은 훅 목록(툴팁의 `.Hook` 등)이 항목 행에 붙습니다.
- `Button`·`SmallButton`의 `Icon: (string | State<string>)?` — 이미지 id를 글 크기 정사각으로 그립니다(글 색을 따르고 비활성이면 같이 흐려짐). `Text`와 함께면 아이콘이 앞, 혼자면 정사각 아이콘 단추입니다. 그래서 `Text`는 이제 생략할 수 있습니다(둘 다 없으면 에러).
- `Window`의 `MenuBar: Instance?` — 제목줄 바로 아래, 창 안쪽 여백 밖에 가로로 꽉 차게 놓이는 막대(보통 `Devui.MenuBar({ ... })`, 아무 GuiObject나). 내용은 그 아래에서 시작하고 `AvailableSize`에서 그 높이가 저절로 빠집니다 — 메뉴바를 내용 첫 자식으로 넣고 높이를 손으로 빼던 코드는 이리로 옮기세요.
- Style 토큰 `TitleBgCollapsed`(색·투명도, Dear ImGui와 같은 값 — 다크 검정·라이트 흰색, 투명도 0.49): 붙은 패널을 접으면 남는 화면 끝 띠의 평소 색입니다(뒤의 게임이 비침). 호버·누름은 지금처럼 단추 색.
- `Tooltip`의 `Enabled: (boolean | State<boolean>)?`(기본 `true`) — `false`면 툴팁이 뜨지 않습니다(마우스가 들어올 때와 뜨려 할 때 읽음).
- `Window`의 제목줄과 탭에서 이름이 잘린 동안 마우스를 올리면 전체 이름이 툴팁으로 뜹니다(기본 Overlay 층이 마운트돼 있을 때만 — 없으면 조용히 뜨지 않음).
- `InputText`·`InputNum`·`DragNum`의 `FieldSpread`, `SliderNum`의 `TrackSpread` — 안쪽 상자·트랙에 Ref·`q.OnEvent`·키 묶음을 펼쳐 넣는 자리(`q.Spread "TextBox" {…}` 등). 기본값 경로인 `FieldModifier`/`TrackModifier`는 그대로입니다.

### Changed

- **BREAKING** 킷이 게임의 q를 받는 팩토리가 됐습니다 — `local Devui = require(<킷>/src)(q)`. 킷은 quad를 스스로 찾지도 설치하지도 않고(전엔 `src/Quad.luau`가 quad_base를 직접 잡아 `UseProvider`를 불렀습니다), 처음 만들어질 때 `q:AssertProvider("quad-roblox", "4.0^.0^")`로 확인만 합니다(quad 4.0.0 이상 — 게시본의 패턴; 이 절은 처음에 개발 중 값 `3.5^.0^`을 적었습니다). 같은 q면 몇 번을 불러도 한 벌입니다. 옮기는 법: 게임의 설정 모듈이 `UseProvider`를 마친 q를 `require(<킷>/src)(q)`에 넘기고, `require(<킷>/src/Quad)`를 q로 쓰던 자리는 게임의 q로, 안쪽 모듈을 직접 쓰던 자리는 `require(<킷>/src/Overlay)(q)`처럼 바꾸세요. 킷 타입은 `require(<킷>/src)`의 결과(호출 전)에서 얻습니다. [2026-11-10 정정]
- 레포 안 폴더가 `quad-roblox-devui/`에서 `kits/roblox-devui/`로 옮겨졌습니다(패키지 이름은 `qwreey/quad_kit_roblox_devui`). 폴더째 가져다 쓰는(vendor) 프로젝트는 경로를 바꾸고, DataModel 배치도 `ReplicatedStorage/kits/roblox-devui/src`처럼 한 단계 깊게 두세요 — 게시본의 타입 모듈(`src/Quad.luau`)은 패키지 설치 자리(`../roblox_packages/…`)를 `require`합니다(이 절은 처음에 레포 안 경로 `../../../quad-roblox/…`를 적었습니다). [2026-11-10 정정]
- 아이콘만 있는 `Button`: 단추 높이는 그대로 두고 아이콘 쪽 여백을 한쪽 1px 줄여 아이콘이 커졌습니다(기본 13 → 15px). `MenuButton`의 ▾는 작은 그림(글 크기의 0.45)이 되었고, 분할형의 ▾ 부분은 정사각 단추가 아니라 좁은 칸(높이의 14/24)입니다 — 옆 단추와 같은 단추로 보이지 않게.
- `Tooltip`: `Text`가 빈 문자열이면 아무것도 띄우지 않습니다(나중에 글이 채워지면 그때부터 뜸).
- 팝업이 화면 안에 머뭅니다: 내용 크기가 정해진 뒤(그리고 내용·층 크기가 바뀔 때마다) 층 밖으로 넘치면 `AnchorRect` 반대쪽으로 뒤집고, 그래도 넘치면 안으로 밉니다. 메뉴·하위 메뉴·Combo 목록·툴팁이 모두 따릅니다(지금까지는 여는 쪽 몫이라 메뉴·툴팁이 화면 밖으로 나갔습니다).
- 메뉴 막대: 메뉴가 열린 동안 다른 제목을 누르면(터치 포함) 바로 그 메뉴로 바뀝니다 — 지금까지는 그 누름이 닫기에 쓰여 한 번 더 눌러야 했습니다.
- 메뉴 막대: 메뉴 하나가 열린 동안 같은 막대의 다른 제목에 마우스를 올리면 열린 메뉴가 닫히고 그 메뉴가 열립니다(Dear ImGui와 같음). 지금까지는 클릭해야 했습니다.
- `Window`를 다른 창 사각형의 가장자리 20% 띠에 놓으면 이제 그 창을 나눕니다(미리보기가 나뉠 절반을 덮음) — 지금까지는 분할 자리로 비워 두어 아무 일도 없었습니다. 탭으로 합치려면 제목줄(탭 줄)이나 가운데에 놓으세요.
- **BREAKING** (타입) `WindowLayout`의 `Floating[i].Node`·`Left.Node`·`Right.Node` 타입이 탭 셋과 분할의 합집합이 됐습니다(탭 셋 쪽에도 선택 필드 `Collapsed`). 옮기는 법: `node.Tabs`를 바로 읽던 코드는 `if node.Split == nil then … node.Tabs … end`로 먼저 가르고, 노드 표를 타입 없는 도우미 함수로 만들어 넘기던 코드는 그 표에 타입을 달거나(`:: Devui.WindowLayout` 안에서) 리터럴로 바로 쓰세요.
- `WindowManager:ImportLayout`·`ImportWindow`가 닫혀 있던 창을 열 때 그 창에 포커스를 주거나 앞으로 올리지 않습니다(지금까지는 다시 연 창처럼 포커스를 받았음) — 불러오기는 어느 창도 앞으로 데려오지 않는다는 규칙대로입니다.

- `Window` 끌기 미리보기(`WindowDockPreview`)가 `NoDock` 창에도 만들어집니다(탭 합치기 미리보기에 씀) — `NoMove`·`NoTitleBar` 창에만 없습니다. 이미 열린 창이 붙은 화면 끝으로 끌면 지금까지는 아무 일도 없었지만 이제 그 창에 탭으로 합쳐집니다. 창마다 데코레이션 부품 `WindowTab`이 하나 늘었습니다(묶이지 않은 동안 숨김).

- **BREAKING** (타입) `WindowState`의 `Position`·`Size`가 선택(`{ number }?`)이 됐습니다 — 사각형 없이 저장된 가장자리 묶음을 읽은 대기 키, 자기 사각형 없이 묶음에 든 대기 키를 위해서입니다. `ExportWindow`는 살아 있는 창이면 여전히 늘 채우고, `ImportWindow`에서 생략하면 창의 Source를 건드리지 않습니다. 옮기는 법: `state.Position[2]`처럼 바로 읽던 코드는 nil을 먼저 확인하세요(`local p = state.Position; if p then … end`).
- **BREAKING** quad 3.4.0 표면으로 옮겼습니다 — 킷은 `q.Elem`·`q.Modifier "Class"`·`q.Spread "Class"`를 쓰고 quad 3.3의 `q.Declaration`에서는 돌지 않습니다.
- **BREAKING** `Modifier`·`FieldModifier`·`TrackModifier` 같은 Modifier 자리의 타입이 `ModifierInto<Class>`(메소드 없는 마커)입니다 — 직접 만든 커스텀 클래스 Modifier는 넘기는 쪽에서 `:AsTextButton()`처럼 내려서 넘기세요.
- **BREAKING** `Window`의 인스턴스 트리가 바뀌었습니다 — 돌려받는 루트(`Name = "Window"`)는 이제 내용 표면(스크롤 영역)만이고, 창틀(배경·테두리)·제목줄·크기 손잡이는 `WindowManager`가 그 루트와 **같은 부모의 형제**(`WindowDecoration`·`WindowResizeGrip`)로 만들어 루트의 `Parent`를 따라 옮기고 루트와 함께 지웁니다. 루트는 제목줄 아래에 놓이고(`Position`·`Size`는 그대로 제목줄을 포함한 바깥 사각형), 접으면 루트가 숨으며(접힌 모양은 아래 항목), `Modifier`는 그 표면 루트에 붙습니다(그래서 `AnchorPoint`·`Position`·`Size` 같은 배치 키를 `Modifier`로 주면 표면만 창틀에서 어긋납니다 — 창의 자리는 `Position`·`Size` prop으로). 창 하나가 `ZIndex` 세 칸(창틀·표면·손잡이)을 쓰므로 Overlay 층 아래 창 상한이 999개에서 333개로 줄었습니다. 포커스 넘김은 루트의 `Visible`이 아니라 창의 `Open`을 따릅니다(접기는 닫기가 아님). 옮기는 법: 루트를 놓는 코드는 그대로 두고, 루트 안에서 `TitleBar`·`ResizeGrip`·`ClickSink`를 찾던 코드는 루트의 형제 쪽을 보세요 — `WindowManager`를 직접 흉내 낸 표(`Register`만 있는 표)는 더는 `Manager`로 넘길 수 없습니다.
- **BREAKING** (겉모습) 접힌 `Window`가 제목줄만 남지 않고 **작은 정사각 아이콘**이 됩니다 — `WindowManager`가 창의 `Position`(바깥 사각형 왼쪽 위)에 그리는 `WindowIcon`(루트의 형제)이고, `Icon` 이미지나 제목 첫 글자를 보여 줍니다. 아이콘을 누르면 펼쳐지고(`Collapsed`가 `false`), 끌면 창이 옮겨집니다(`Position`에 씀; 몇 픽셀 안의 움직임은 누름). 접힌 동안 창틀·제목줄·크기 손잡이·표면이 모두 숨습니다. 옮기는 법: 접힌 창의 제목줄을 찾던 코드는 `WindowIcon`을 보세요.
- 잘못된 prop·인자 에러가 `Devui.<컴포넌트>: <내용>` 한 형식입니다(예: `Devui.MenuToggle: give …`). 검사가 컴포넌트 몇 단계 안쪽에 있어도 에러는 그 컴포넌트를 부른 줄을 가리키고, 컴포넌트 안에서 quad가 내는 에러(잘못된 `Modifier` 등)도 이제 킷 안쪽 줄이 아니라 그 컴포넌트를 부른 줄을 가리킵니다. 에러 문구는 계약이 아니니 문구로 분기하지 마세요.

### Removed

- ~~**BREAKING** `Style`의 `TitleBgCollapsed` 색·투명도 토큰 제거~~ — 사실과 다릅니다: 개발 중 한때 지웠다가 위 Added가 다시 더해 4.0.0에 그대로 있습니다(쓰는 곳은 접힌 가장자리 띠). 지울 필요가 없습니다. [2026-11-10 정정]

### Fixed

- 체크 표시 항목(`MenuToggle`)만 있는 메뉴가 체크 칸 폭으로 좁게 잡혀 글이 패널 밖으로 삐져나가던 것(화면 끝에 연 `MenuButton` 메뉴가 화면 밖으로 나가 보이던 것). 행의 글이 자기 폭을 갖고, 단축키·▸는 그 사이 빈 칸이 오른쪽 끝으로 밉니다.
- 팝업(메뉴·Combo·대화상자 등 입력을 받는 팝업) 위에서 휠을 굴리면 그 아래 창의 목록이 스크롤되던 것 — 포인터가 팝업 위에 있는 동안 같은 ScreenGui의 다른 ScrollingFrame 스크롤을 끄고, 벗어나거나 닫히면 되돌립니다(툴팁은 해당 없음).
- 항목이 많은 메뉴(`Menu`·`OpenMenu`·`MenuButton`·하위 메뉴)가 화면 밖으로 넘치던 것 — 화면 높이를 넘으면 그 높이에서 스크롤합니다(스크롤바는 넘칠 때만 생겨 짧은 메뉴의 너비는 그대로).
- `InputText`·`InputNum`·`DragNum`·`InputColor3`의 글 상자가 글을 자르지 않아, 긴 글이 상자 왼쪽 밖으로 새고 좁은 상자에서 자리표시 글이 새던 것.
- 스크롤바가 내용 위에 겹쳐 행 오른쪽 끝(▾·+ 등)을 가리던 것 — `VirtualRows`·Combo 목록·`Window` 내용에서 스크롤바가 보이면 그 폭만큼 내용이 좁아집니다.
- 바깥 클릭으로 닫히는 팝업(메뉴·Combo 목록·`Overlay:Open`)의 빈 곳(메뉴 판 여백 등)을 누르면 팝업이 닫히던 것 — 내용 뒤에 투명 단추(`ClickSink`)가 깔려 그 누름을 받습니다.
- `Combo`(`ComboArray`·`ComboEnum`) 목록이 `MaxHeight`를 넘어 화면 밖까지 늘어나던 것 — 이제 줄 높이만큼이되 `MaxHeight`와 화면에 남은 공간에서 멈추고 스크롤됩니다. 아래 공간이 모자라고 위가 더 넓으면 상자 위로 엽니다.
- `Separator`를 메뉴 판처럼 너비를 자식에 맞추는 부모(`AutomaticSize` X·XY) 안에 넣으면 판이 화면 너비로 늘어나던 것 — 그런 부모 아래에서는 가장 넓은 형제 너비로 늘어나고, 그 밖에서는 지금처럼 부모 너비입니다.
- 붙은 나뉜 덩어리의 화면 끝 띠가 오른쪽 아래 칸의 창이 포커스일 때만 활성 색이던 것 — 이제 덩어리 안 어느 창이든 포커스면 활성 색입니다.

