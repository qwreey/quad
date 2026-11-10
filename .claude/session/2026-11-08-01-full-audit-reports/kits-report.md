# 공식 킷 둘 전체 범위 감사 보고 (worktree HEAD c7114a50, 2026-11-08)

## 1. 요약

**돈 각도**: 런타임(1)·킷 규약(2)·타입(3)·quad 사용법(4)·문서(5)·Studio(6) 여섯 다 돌았다. 메인이 직접 한 것은 게이트 실행(devui·material `run.sh` 둘 다 **exit 0** — 단 worktree에 `pesde install`+`relink.sh`를 먼저 돌려야 했다; 그 전엔 "Unknown require"로 strict가 깨졌는데 이는 환경 문제), 소비자 타입 프로브(아래), Props 마커 규칙 전수 grep, 자식 보고의 핵심 발견 소스 대조(각 자식의 상위 2~5건을 코드로 다시 읽어 확인). 자식 다섯(opus, 동시 최대 3): devui 소스 / material 1부(기반·폼·메뉴·오버레이) / material 2부(표면·내비·앱바·시트·피커) / 문서(두 킷) / Studio 실측. 자식 발견 중 메인이 대조한 것은 "메인 확인"으로, 못 한 것은 "자식 보고(미검증)"으로 표시했다.

**개수(심각도별, 중복 묶음 제외)** — devui: 런타임 결함 8, 타입 구멍 2, 규약 불일치 5, 문서 불일치 12 안팎, 정리 다수. material: 런타임 결함 11, 타입 구멍 3, 규약 불일치 8, 문서 불일치 10 안팎, 정리 다수. 공통(릴리즈·버전·두 킷 차이): 4.

**Studio**: 썼다(quad-test, PlaceId 105962699098904 확인). 두 갤러리 모두 출력창 에러 0으로 뜸, devui 창 조작(끌기·크기·접기·z순서·메뉴·콤보·휠 차단·툴팁·탭 묶음·왼쪽 도킹)과 material 폼(Switch·Slider·TextField·Checkbox·Snackbar·Dialog B키)이 정상. **실기기에서 확인된 결함 넷**: Tabs 표시기 UIScale 오차, Menu `rbxthumb://`가 글자로, MenuButton 메뉴가 창 닫힌 뒤 남음(남은 항목의 OnClick까지 실행됨), OpenConfirm이 창 Destroy 뒤 남음. **⚠ Studio 측 부작용**: 싱크가 `StarterPlayerScripts.MaterialGallery belongs to main`으로 거부돼 자식이 `--owner main`으로 다시 싱크했고, 그 결과 Studio의 SPS 진입 스크립트 둘(`DevuiDemo`·`MaterialGallery`)이 이번 HEAD 판으로 바뀌었고 `ReplicatedStorage.kits`가 추가됐다(옛 폴더 `quad-base`·`quad-roblox`·`quad-roblox-*`는 그대로). main 브랜치 HEAD가 같은 커밋이라 내용 차이는 없지만, 다른 세션의 소유 표시를 가져다 쓴 것이니 메인 세션이 알아야 한다. 프로브 인스턴스는 전부 Play 안에서 만들고 지웠고 Edit에서 `^Probe` 0건 확인.

**못 돈 것(미완)**: Studio Script Analysis(창이 닫혀 있어 사람이 열어야 함 — too complex 여부 미확인), Escape 키(MCP Escape가 InputBegan에 안 닿음 — Q·ButtonB는 닿음), 오른쪽 도킹·도킹 해제·README 체크리스트 9·12·13, devui `Window/Manager.luau` 분할·접힘 상태 기계 손 트레이싱, material `Slider/Track` 300~400행·`TextField/Container`·`Progress/Circular·Wavy` 본문 일부, stylua 포맷 검사(mise에 stylua 없음), 위젯 머리 주석 전수 대조, 인스턴스 예산 대조.

**소비자 타입 프로브(메인 실행)**: 각 킷 `test/zz_probe_consumer.luau`를 `run.sh`와 같은 플래그·정의 파일로 분석. 양성(README 퀵스타트 모양 + `RadioButton`/`Combo`/`Radio`/`Tabs`/`Select` `<<T>>` 없는 추론 + 조상 클래스 `GuiObject` Modifier + 파생 State를 `Checked`에) 전부 진단 0, 음성 19건(`Text = 42`, `Source<number>`→`StateMarker<string>`, `OnClick = 5`, `Source<string>`→`SourceMarker<number>`, 파생 State→`SourceMarker`, 형제 클래스 Modifier, 제네릭 T 불일치, Options 타입 불일치) 전부 진단. 마커 전환은 소비자 쪽에서 잘 작동한다. 부수 관측(본체 쪽 의심): 마커 자리에 Source를 잘못 넘긴 에러의 "but got" 쪽이 Source 전체형을 수백 자 덤프한다 — 기대 쪽만 짧아진 것.

---

## 2. 발견 목록 (심각한 것부터, 킷별)

### 2-A. devui (`kits/roblox-devui/`)

**A1. MenuButton의 메뉴가 주인(창)보다 오래 산다** — `src/Menu.luau:383-402`(`openMenu`가 `Menu.OpenMenu{At = Rect}`만 부름), `:455-476`(루트에 `q.OnDestroyed` 없음). `OpenMenu`는 Escape 연결만 열고 앵커 숨김 감시(`PopupParts.whileOpen`/`Visibility.whenHidden`)를 걸지 않으므로, MenuButton이 든 창을 `Open:Set(false)`하거나 dispose해도 메뉴 팝업과 화면 전체 catcher가 남는다. 같은 킷의 Combo(`Combo.luau:273,297,372`)·Menu(`Menu.luau:553,594`)는 둘 다 닫는다. 근거: 자식 mock 실행(Count 1 유지) + **Studio 실기기 재현**(창 닫은 뒤 `Popup[ItemOne,ItemTwo]` 잔존, 남은 ItemOne 클릭에 OnClick "one" 실행) + 메인 소스 확인. 심각도 런타임 결함. 갈래: 문서가 이미 답을 가진 고칠 거리(Combo·Menu와 같은 whileOpen·OnDestroyed 패턴; 규약 5 "owner cleanup").

**A2. `Modal="Window"` 다이얼로그가 창 Destroy 뒤 남고 `OnResult`가 안 불린다** — `src/Dialog.luau:264`(`PopupParts.whileOpen(window, close)`만), `Visibility.luau:88-113`(`whenHidden`은 Visible/Enabled만 구독, Destroying·AncestryChanged 안 봄). 창이 숨겨지지 않고 파괴되면(UI 재구성, Slot에서 제거) 다이얼로그가 열린 채 떠 있고 `OpenConfirm`의 `OnResult`가 끝내 안 불린다 — 헤더 "exactly once"와 다름. 같은 뿌리: 죽은 overlay로 열면 `Dialog.luau:166-169`가 `closed = true`만 하고 돌아와 `OnResult`가 영영 안 불림(읽기 추론, 메인 확인). 근거: 자식 mock + **Studio 재현**(`win:Destroy()` 뒤 `Popup[ProbeConfirm,…]` 잔존·`IsOpen` true·OnResult 0, 핸들 `:Close()` 뒤에야 1회) + 메인 소스 확인. 런타임 결함. 갈래: 고칠 거리(창 루트의 `q.OnDestroyed`/Destroying에도 close).

**A3. OpenCopyDialog가 바깥 TextBox의 포커스를 빼앗는다** — `src/Dialog.luau:434-450`. FocusLost 때 안팎을 가리지 않고 다음 틱에 다시 CaptureFocus하므로 `Modal="Window"`/`"None"`에서 다른 창의 TextBox에 입력할 수 없다. 헤더 16-17행 "Losing the focus inside the dialog"와 다름. 근거: 자식 mock 실행(`Modal="None"`에서 ReleaseFocus→flush 뒤 다시 focused). 런타임 결함. 갈래: **사용자 결정 필요**("안" 판정 기준이 새 규칙; devplorer 원본 동작 가능성 — `feedback/devplorer-handover-2026-10-21.md`).

**A4. OpenColorPicker 취소가 바뀐 게 없어도 `OnChange`를 부른다** — `src/ColorPicker.luau:347-352`(`value:Set(original)`+`OnChange(original)` 무조건). 자식 실행 확인. 런타임(경미). 갈래: 고칠 거리(`value:Get() ~= original`일 때만).

**A5. InputColor3가 창을 `Name == "Window"`로 찾는다** — `src/Inputs/InputColor3.luau:333-342`. 규약 2는 바로 그 이름을 호출자가 Modifier로 바꾸게 하는 것이라, 이름을 바꾼 창 안에서 견본을 누르면 피커가 Global 모달로 화면 전체를 막는다. 자식 실행 확인. 런타임(경미). 갈래: **사용자 결정 필요**(이름 아닌 식별 수단 — 내부 Compositor byRoot 등은 제안일 뿐).

**A6. Disabled가 안쪽 부품·열린 팝업에 안 퍼진다** — `src/Inputs/InputNum.luau:96-111`(−/+ 단추에 Disabled 미전달 → 활성 색·hover 유지, 자식 실행 확인), `src/Combo.luau:202-207`(목록 연 뒤 `Disabled` 켜도 행 클릭이 값 씀, 자식 실행 확인), InputColor3 견본(읽기). 런타임(표시/경미). 갈래: 고칠 거리.

**A7. 창 제목 잘림 툴팁이 default overlay에만** — `src/Window/TitleBar.luau:143-162`, `Tooltip.luau:456`. Overlay를 넘길 자리가 없어 QUICK START의 `Overlay.new()` 구성에서는 안 뜨면서도 MouseEnter마다 `getDefault()`로 쓰이지 않는 overlay를 만든다. 읽기 추론. 경미. 갈래: 사용자 결정 필요(Manager/Window에 Overlay 자리 = 새 표면).

**A8. 경미한 읽기 추론 묶음(자식 보고, 메인 미검증)** — Overlay 휠 shield(`Overlay.luau:228`)·Escape(`PopupParts.luau:80`)가 `GlobalInput`을 안 거쳐 `Input.use` 교체 시 옛 서비스에 남음(설계 경계일 수 있음); shield가 마우스 이동 때만 재판정; VirtualTable(`:225`)·SearchList(`:218`) 행 hover가 날 MouseEnter라 Pointer "ONE rule for hover"와 다르고 슬롯 재활용 시 하이라이트 잔존; `VirtualRows.luau:390` RowHeight 0이면 `RowIndexAt` NaN.

**A9. [타입 구멍] 마커를 `q.Marker.toState` 없이 캐스트·덕타이핑** — `Menu.luau:218`, `Tooltip.luau:103,110`, `Window/Decoration.luau:978`, `SearchList.luau:142-144`·`VirtualTable.luau:130-132`(`.Get == nil` 덕타이핑 뒤 캐스트), `VirtualTable.luau:128,147`. 브랜드 검사(Quad0290)를 건너뜀. Combo는 `q.isState`+`toState`로 바름. 갈래: 고칠 거리(`typing-limits.md` 8.41 끝줄). `OpenColorPickerProps.Overlay: any?`(`ColorPicker.luau:60`) — 다른 Open*는 `Overlay.Overlay?`.

**A10. [규약] 호스트 `Name` 인라인** — `Menu.luau:277`(PopupPanel "MenuPanel"), `:463`(MenuButton "MenuButton"). 규약 2 위반, 호출자 `:Name()`이 안 먹음(자식 실행 확인 + 메인 소스 확인). 같은 묶음 경미: 호출마다 `q.Modifier…:Name()` 새로 만드는 자리(`Menu.luau:443,456`, `Dialog.luau:321,329,468,474`, `ColorPicker.luau:390,398`).

**A11. [규약] `Util.fail` 대신 `error(msg, 3)`** — `src/VirtualTable.luau:90`(메인 grep 확인). 지금은 깊이가 맞지만 헤더 1번이 금지한 패턴. `Manager.luau:981,1642,1652`·material `Overlay.luau:292`의 `error(err, 0)`은 pcall 되던지기라 해당 없음.

**A12. [규약] 실패 메시지 컴포넌트 이름** — `Tooltip.luau:373` "Devui.Tooltip.hook: …"(공개 이름은 `Devui.Tooltip`). 자식 실행 확인.

**A13. [규약 3] 하드코딩** — `Text.luau:342` 2px, `Layout.luau:199` 10px, `Dialog.luau:394,420` Code 폰트·460×260, `ColorPicker.luau:262-267` 커서 9px·흰 테두리(`ColorModel.cursorRingGray`가 있는데 안 써 흰 모서리에서 커서 안 보임). 정리.

**A14. [문서] README "알려진 한계"가 이미 고친 것을 한계로 적음** — `README.md:656-658`(화면 가장자리 보정 없음), `:671-672`(Combo·Menu·Tooltip 뒤집힘 없음), `:671` 앞 Menu 호버 전환 없음, 체크리스트 9행(`:624`). 같은 README `:171`과 CHANGELOG `[4.0.0]` Changed(팝업 화면 안 유지·메뉴바 호버 전환)·Fixed가 반대로 말한다(메인 확인). 문서 불일치(자기모순). 고칠 거리.

**A15. [문서] CHANGELOG `[4.0.0]` 릴리즈 절의 사실 오류 셋** — `CHANGELOG.md:65` `AssertProvider("quad-roblox", "3.5^.0^")`(게시본 태그 `quad_kit_roblox_devui/4.0.0`의 init.luau는 `4.0^.0^` — 자식이 `git show`로 대조), `:66` "게시 전"·`../../../quad-roblox/…` 상대 require(게시본 Quad.luau는 `../roblox_packages/quad_roblox`), `:87` Removed `TitleBgCollapsed`(같은 절 Added `:58`이 더하고, 게시본·현재 `Style.luau` 6곳에 존재 — 메인 grep 확인; Removed의 "남아 있으면 모르는 토큰 에러"는 사실과 반대). 루트 `CHANGELOG.md:6` 규칙상 "사실 정정 + `[YYYY-MM-DD 정정]`" 대상. 갈래: 고칠 거리(지울지 취소선인지는 사용자 판단).

**A16. [문서] 팩토리 전환 뒤 남은 옛 예제** — `README.md:573-576` `local Devui = require("<이 폴더>")` 뒤 `Devui.Input.use(...)`(`(q)` 없고 `/src` 없음; 메인 확인). 고칠 거리.

**A17. [문서] 날짜 없는 시한부 주장·빈 관측 칸** — `README.md:654` "[미검증] 실기기 확인은 아직 안 했습니다"(같은 README `:277,:680,:682,:691`에 Studio 관측 있음), 체크리스트 `:610` "관측 칸은 비워 둠" — 이번 Studio 실측으로 1~8·10 다수를 채울 수 있다(아래 §4 Studio 결과). 체크리스트 "어디서" 칸 오기: Checkbox 스토리 없음(실제 `Choices.story`), `Plot`→`Plots.story`(`:610-628`).

**A18. [문서] 그 밖** — `README.md:46,150-151` "데모가 전체 위젯"인데 `VirtualRows/VirtualTable/RowIndexAt/SearchCombo/OpenSearchList/OpenMenu/MenuButton/PopupPanel/OpenDialog/OpenConfirm/OpenCopyDialog/ColorPicker3/OpenColorPicker/Selection/TreeRows/ColorModel`이 gallery·stories 어디에도 없음(사용자 결정: 데모 보강 vs 문구 축소); `README.md:210` FieldModifier 서술이 InputNum·DragNum 누락; `init.luau:194-195` "the one door to quad"가 README/how-to의 "quad 타입은 게임 설정 모듈에서" 결정(2026-10-20)과 어긋남; `init.luau:322` "0 until the first release"(이미 4.0.0 게시); `Util.luau:63` "setup module (`q.luau`)"·`Types.luau:3-4` "setup module's re-exports (`Quad.luau`)"(이제 타입 모듈); `VirtualRows.luau:139`가 export 안 된 `Devui.Pointer.mouse()`를 가리킴; `Menu.luau:25-27` MenuToggle 설명 고아 문단; `Util.luau:10-12`·`Manager.luau:1930-1931` 중복 줄, `InputVector.luau:21-22` "the the"; DragNum·InputNum 헤더 "starting at Min or 0" ≠ `normalize(0,min,max)`.

### 2-B. material (`kits/roblox-material/`)

**B1. 드래그 중 시트·서랍에 오는 요청이 사라지거나, 모달이 퇴장 없이 사라진다** — `src/Sheet/Slide.luau:150-161`(`go`: dragging 중엔 위치를 안 움직이고 TargetValue만 바꾼 뒤 `OnGo`를 즉시 부름), `:300`(`ended`가 `cfg.Release`로 목표를 다시 정해 덮어씀). 비모달: 드래그 중 `PartialExpand()`가 손 놓을 때 Expanded로 되돌아감(자식 실행 P1). 모달: 드래그 중 `Hide()`가 즉시 `IsOpen=false`·OnClose, 시트는 손가락을 따라오다 놓으면 슬라이드아웃 없이 사라짐(자식 실행 P2). 주석 `:151` "`ended` settles then"과 다름. SideSheet Modal·NavigationDrawer도 같은 경로(읽기). 메인 소스 확인. 런타임 결함. 갈래: **사용자 결정 필요**(드래그 중 요청 vs 손 놓기 판정 우선순위, 모달이 손 놓기 전 닫혀도 되는지 — 동작 정책; 새 필드 불필요).

**B2. Switch 끌기 취소가 값을 덮어쓰고 `OnChange`를 부른다** — `src/Switch/Behavior.luau:121-136`(취소 시 `target = startOn`, `target ~= on:Get()`이면 `write`). 드래그 중 프로그램이 `Value:Set(true)`하고 포커스 상실로 취소되면 `false`를 되쓰고 `OnChange(false)`. 헤더 `:32` "springs back without a change", init `:62-63` 규약 위반. M2 Switch 공통. 자식 실행 확인 + 메인 소스 확인. 런타임 결함. 갈래: 고칠 거리(취소면 아무것도 안 씀).

**B3. 프로그램이 `MaxLength`를 넘는 값을 쓰면 `OnChange`가 불리고 원천이 잘린다** — `src/TextField/Field.luau:278-289`(`userEdit = clipped ~= value:Get()`이 메아리를 못 거름). `v:Set("abcdefgh")`, MaxLength 5 → OnChange("abcde") 1회, v도 "abcde". 헤더 `:42-44` 위반. 자식 실행 확인 + 메인 확인. 런타임 결함. 갈래: OnChange는 고칠 거리; "컴포넌트가 소유자 Source를 잘라 되쓰기"를 유지할지는 **사용자 결정**(init `:62` "a USER action writes it"과 충돌). round15 원장 429행의 MaxLength 항목과는 다른 건(자식 확인).

**B4. ColorPicker `Disabled`가 스와치·채널 상자·모드 토글을 못 막는다** — `src/ColorPicker/init.luau:215-223`(`DisabledVeil`이 `Active=true` 평범한 Frame), `:212-213`(Fields·Swatches에 Disabled 미전달). 킷 자신의 실측 규칙(`Util.luau:115-117`, 2026-10-08 Studio: "GuiButton만 GUI 클릭을 막는다")에 따르면 베일은 클릭을 통과시킨다. 자식 mock(P5: Disabled 패널 스와치 Activated → Value 변경·OnChange 1, 채널 휠 → OnChange 1) + 메인 소스 확인. 런타임 결함. 갈래: 고칠 거리(`Util.clickSink` 패턴 + 내부 Props에 Disabled 전달). Studio에서 베일 통과 자체는 이번에 재측정 안 함.

**B5. UIScale 아래에서 AbsoluteSize를 로컬 Offset에 그대로** — `src/Tabs.luau:244-249`·`:153-156`(**Studio 확인**: UIScale 1.5 아래 라벨 65 → 표시기 97.5, 제거 시 45/45), `BottomSheet/Sheet.luau:237,251`, `NavigationBar.luau:148`, `NavigationRail/init.luau:239`, `ColorPicker/Material/HueSlider.luau:82`(읽기). 킷 규칙 `Ripple.luau:32` "OFFSETS IN LOCAL UNITS"(`localScale`)를 Segment·Group·Menu·Dialog·ListReorder는 지키고 이들은 안 지킴. 런타임 결함(시각). 갈래: 고칠 거리.

**B6. Menu Trailing의 `rbxthumb://`가 글자로** — `src/Menu.luau:159-162` `isImage`가 `"rbxa"`/`"http"` 접두만. `Icons.luau:161-165` `isAssetUrl`은 rbxthumb도 받음. **Studio 확인**(TextLabel에 URL 글자). 경미. 고칠 거리.

**B7. 값이 안 바뀌어도 `OnChange`** — `src/Select.luau:119-124`(같은 항목 재선택, 자식 실행 + 메인 확인), `DatePicker/Docked.luau:103-107`(같은 날짜 재클릭 → OnChange 2회, 자식 실행), `DatePicker/Status` single에서 Selected가 Disabled보다 우선(읽기). Radio(`Radio.luau:181`)·Tabs·ButtonGroup은 건너뜀. 규약 불일치(Tabs 헤더 "kit-wide meaning of OnChange"). 고칠 거리(Select 헤더 `:14`도 같이).

**B8. 기본 Snackbar 호스트를 Destroy하면 `show`가 영구히 실패** — `src/Snackbar/init.luau:403-415`(`default()`가 overlay 변경만 보고 호스트 파괴는 안 봄). 자식 실행(에러 `Material.Snackbar:Show: the host was destroyed`). 런타임 결함. 갈래: 사용자 결정 필요(작음 — 기본 호스트 Destroy 허용·재생성 의미).

**B9. 명시 Overlay가 죽은 뒤 호버마다 에러** — `src/Tooltip.luau:182-199`(`task.delay` 스레드 안에서 `Overlay:Open`의 `Util.fail`, 태그 프레임 없어 blame이 헬퍼). 읽기. 경미. 갈래: 사용자 결정(무시 vs 한 번 알림).

**B10. 잘못된 Variant가 nil 인덱스로 죽음** — `src/Button/init.luau:258`(`Specs[variant]` 무검사 → `attempt to index nil with 'Content'`, 자식 실행), `Button/IconButton.luau:109`, `Button/FAB.luau:90-91`(읽기). SplitButton·ButtonGroup·Slider는 `Util.fail`로 검사. 규약 불일치(HOW TO WRITE 1). 고칠 거리.

**B11. Actions 행에서 Instance 항목이 맨 앞으로** — `src/AppBar/Actions.luau:128-130`(Instance에 LayoutOrder 미지정, 버튼은 `i`, 오버플로 `count+1`; 수신 쪽 모두 `SortOrder = LayoutOrder`). 헤더 "at the end, in order"·"placed as given"과 어긋남. 읽기(mock `typeof`가 "Instance"가 아니라 실행 검증 불가 — 같은 이유로 Instance 항목 경로의 스펙이 0건). 런타임(배치). 갈래: 사용자 결정 필요(호출자 LayoutOrder 덮기 vs 래퍼 vs 헤더 수정).

**B12. DatePicker·TimePicker `Modal.open` 인자 필수인데 헤더 "all optional"** — `DatePicker/Modal.luau:325`, `TimePicker/Modal.luau:333` `open(o: OpenOptions)`(메인 확인), 헤더 `:15`. 인자 없이 부르면 `o.Value` nil 인덱스. 두 `OpenOptions`에 `read` 없음(규약 `init.luau:105,115`; ColorPicker `ModalOptions`는 지킴). 타입 구멍·문서 불일치. 고칠 거리.

**B13. [타입 구멍] 마커 캐스트** — `IconView.luau:64`, `Button/IconButton.luau:132`, `Select.luau:86`, `Tooltip.luau:90-94`(Closing 마커를 Compute 의존으로 바로), `ColorPicker/Material/Model.luau:136`(`Initial` 캐스트). 고칠 거리(`q.Marker.toState`).

**B14. [규약] 인라인 키가 호출자 Modifier를 이김** — `Button/IconButton.luau:198-204`(TouchTarget Size 48×48 — 헤더 `:28`은 "Modifier then applies to the 48x48 host"라지만 Size 못 바꿈, 자식 실행), `Tooltip.luau:104`(Plain Size, 자식 실행), `Button/Group.luau:477`(`LayoutOrder` 인라인 prop), Progress 네 모듈 `Visible = visible` 인라인(`Progress/init.luau:152,188`, `Circular.luau:366`, `LoadingIndicator.luau:160`, `Wavy.luau:331`). HOW TO WRITE 7 위반. 갈래: Size는 고칠 거리; LayoutOrder·Visible prop을 Modifier로 옮기는 것은 공개 표면 변경 → 사용자 결정.

**B15. [규약] 아이콘 prop 해석이 컴포넌트마다 갈림** — Button·Split·ButtonGroup·Slider·IconView는 Icons 이름("menu")·URL·글리프, IconButton·FAB·Chip·Switch·TextField·Menu·Tabs·Dialog는 asset id만(`AppBar/Actions.luau:104`·`Toolbar.luau:304`가 `Icons.imageOf`로 감싸 넘기는 것이 증거). `Material.IconButton({ Icon = "menu" })`는 깨진 이미지. 읽기. 갈래: 사용자 결정 필요(공개 prop 동작 확장).

**B16. [규약] `error(msg, n)` 직접 호출** — `Unit.luau:57-74`(level 인자 `at`), `TimePicker/Clock.luau:79`, `DatePicker/Calendar.luau:105,131,168,278,294,377,410`(메인 grep 확인). `Util.luau:22` 머리가 "never `error(msg, n)` with a hand-counted level"이라 함. 다만 Clock·Calendar는 q 없는 순수 모듈이라 `Util.fail`(q 팩토리)을 쓸 수 없고, `Unit.check`는 손으로 센 레벨이 호출자 줄을 가리키는 것을 자식이 실행 확인(Slider/Behavior `:220`의 4, NumberField `:96`의 2). 갈래: **사용자 결정**(순수 모듈 예외를 헤더에 명문화 vs q 없는 fail 헬퍼).

**B17. [규약] 소소한 것** — `RadioGroup` `Options[].Label`이 `string`만(`Radio.luau:52`; Radio 자체는 마커 허용); `Interaction.drag`의 `:Cancel()` self 메소드 vs 같은 파일 `CancelPress` 클로저(`Interaction.luau:93,294`); Dialog Handle `Result`가 쓰기 가능한 `Source<unknown?>`로 노출(`Dialog.luau:137` — 타입 변경은 사용자 결정); `GlyphButton`은 공개 export인데 Modifier prop 없고 Name 인라인(`GlyphButton.luau:157/187/206`); Slider `KeyStep` 0·음수 미검증.

**B18. [문서] 헤더·README 불일치** — `Switch/init.luau:8` 예제 `SetScheme("Dark"/"Light")`인데 `SchemeName = "light" | "dark"`(`Tokens/Color.luau:66`, 메인 확인 — 타입 에러·런타임 항상 light); `Overlay.luau:75` "Parent 상실 시점에 모든 핸들 종결" 주장 ≠ 코드(Destroying에서만; spec.overlay R2-1도 그 전제); `Snackbar/init.luau:376-380` Destroy가 Visible을 즉시 false(헤더 정의 "including the exit"와 다름); `init.luau:12` "Ripple 4 transient instances"(README·Ripple·Button은 3); `README.md:664` "id 열둘"(실제 13 — Icons·NOTICE·README `:778`도 13); `README.md:581-584` M2 예제에 `(q)` 없음(메인 확인); `README.md:758-760` "장치 미검증"(날짜 없음, 체크리스트 70~76·`:407,:810-811`에 Studio 관측 있음), 체크리스트 행 "3"이 69·70 사이에 떨어짐(`:729`); CHANGELOG `[Unreleased]:13`이 devui 문구 복사(`RadioButton<<T>>`·`Open` prop — material엔 `Radio<<T>>`뿐, `Open` SourceMarker 없음; `:12` `props.Text:Get()` 예도 material은 `Label`); CHANGELOG `[4.0.0]:27-28` `3.5^.0^`·"게시 전"·`../../../quad-roblox`(A15와 동일, 게시본 `4.0^.0^` 대조); `init.luau` Contents에 `Unit`·`NumberField`·`Input` 빠짐, README 폼 컨트롤 목록(`:172-174`)에 TimePicker·NumberField·RangeSlider 없고 핸들 목록(`:196-197`)에 `TimePicker.Modal.open` 없음(init과 갈림); `gallery/init.luau:12` `Overlay.Overlay?`(실제 `OverlayType?` — README `:248`이 짚는 함정 그대로); `NavigationDrawer/init.luau:26` "coming navigation bar / rail" stale; `Divider.luau:10-11`·`List.luau:46` Props 목록에 Hooks 누락; `Button/Split.luau:107` `StyleM.luau`(실제 `Style.luau`), `Tokens/Color.luau` "declaration order"(실제 `table.sort`), `Tokens/Elevation.luau` "Clamp + floor"(실제 반올림), `Text.luau` 예제 `Text_.Label`, `Slider/Range.luau` 헤더 Props에 `Unit` 빠짐; `BottomSheet/Modal.luau:115` `settleToDismiss`가 ConfirmValueChange 거부를 무시(Compose 정본이나 State 헤더 "Hide는 거부 여부를 묻는다"와 어긋남).

**B19. [정리]** LocalUnused 린트 약 30건(대부분 빌드만 하고 안 쓰는 `Theme`·`Model`·`StateModule`·`Surface` 지역 — IconView:44, Snackbar/View:57, Segment:108, Style:19, Bubble:58, Track:181, Slider/Behavior:166, NumberField:76, Switch/Behavior:74, Select:62/63/65, TextField/Slots:33·Palette:23·init:91/92, ControlLabel:26, Ripple:135, M2/SliderTicks:28, StateLayer:58/59, init.luau:380, SideSheet/Surface:101,109, SideSheet/init:30, TimePicker/ClockFace:71,78, Parts:73,79, BottomSheet/Sheet:78); 쓰이지 않는 `_proto`/`_hookProto`(`Theme.luau:50`, `Interaction.luau:101`, `Ripple.luau:312`, `Tooltip.luau:80`); `List.luau:357` `local _ = Theme.resolve(theme)` 무의미; `BottomSheet/Sheet.luau` 안쪽 `build(cfg)`가 바깥 `build` 가림; `List.luau` ListData 재정렬 분기 `props.Items :: any`; 빈 줄 묶음(`Card.luau:108-112`, `ColorPicker/init.luau:144-147`); 경미 읽기 의심(NavigationRail `Driven` 카운터가 마운트 안 된 레일로 고착, 레일 폭 애니메이션 중간 튐, Toolbar FAB형 접힘 상태 Visible 게이트 없음, Swatches `Recent` 중복 hex 키, AppBar/Scroll 파괴 뒤 `task.delay` 1회, ListReorder Settling 중 키 이동 스냅·Escape gameProcessed 미필터, List `Lines` 비정수 → `Heights[2.5]`).

### 2-C. 두 킷 공통 · 릴리즈 · 사용법

**C1. 킷이 요구하는 quad 버전과 단언 패턴이 어긋남(릴리즈 체크리스트 구멍)** — `kits/*/src/init.luau:327/499` `q:AssertProvider("quad-roblox", "4.0^.0^")`인데 두 CHANGELOG `[Unreleased]`는 "quad 4.1.0 이상을 요구"라 하고, devui src는 `q.Marker.*`를 29곳에서 쓴다(4.1.0 표면, 루트 CHANGELOG `[Unreleased]`). 지금 트리의 킷을 게시된 quad 4.0.0 게임에 넘기면 단언은 통과하고 `q.Marker` nil 인덱스로 죽는다 — 미게시라 아직 해 없음. `research/kit-packaging-plan.md` 4.5절 끝 "릴리즈 때 할 일"이 패턴 `4.1^.0^`과 `bump-kit` 4.1.0(루트 키 `_1`)은 알고 있으나 **목록에 없는 것**: (a) README devui:101·material:63의 `4.0^.0^` 서술, (b) README 설치 줄 `~4.0.0`(devui:122·130-133, material:81·89-92 — `~4.0.0`은 4.1.0을 받지 않으므로 B 상승 뒤 `~4.1.0`으로), (c) how-to 11 `:101,:242`의 예제 `4.0^.0^`. `scripts/check-version.py`의 `bump_kit`(`:207-235`)은 매니페스트·루트 키·CHANGELOG만 바꾸고 README·패턴은 안 건드리며 `check_kits`는 메이저만 본다(메인 실행: `check-version.py` 통과, canonical 4.0.0). 갈래: 고칠 거리(4.5절 할 일에 (a)~(c) 추가; 자동화 여부는 사용자 결정).

**C2. 두 킷 사이 같은 개념의 다른 모양(의도인지 판단 불가 — 표시만, 기각 이력 grep 0건)** — (1) 기본 오버레이 접근자 devui `Overlay.getDefault()` vs material `Overlay.default()`; (2) 열린 것의 핸들 devui self 메소드(`popup:Close()`, `DialogHandle.Close: (self) -> ()`) vs material self 없는 클로저(`handle.Close(result?)`); (3) `Hooks` devui 리프 위젯만·별칭 없음 vs material 모든 호스트·`Material.Hooks` export; (4) 오버레이 타입 이름 `Devui.Overlay`(값=타입) vs `Material.OverlayType`; (5) 라벨 prop `Text`(Iris) vs `Label`; (6) 통제형 `Checked` — material Checkbox·Switch 있음, devui는 `MenuToggle`의 `Checked`/`OnToggle`뿐(Checkbox는 `Value`만); (7) material init 머리에 QUICK START·MODULE SHAPE 절 없음. 갈래: 사용자 결정(통일할지, 두 디자인 언어의 차이로 둘지).

**C3. "공유 패턴" 모듈의 드리프트** — `KeyedSlot.luau` 두 사본이 갈림(devui는 `Quad.SlotCtx` 사용·`{T} | StateMarker<{T}>` 수용·key `any`, material은 손으로 쓴 Ctx 타입·StateMarker만·key `string|number`; 메인 diff). `ColorModel.luau` 사본은 헤더 외 동일(메인 diff — CHANGELOG 주장과 일치). 정리. 갈래: 사용자 결정(사본 유지 정책).

**C4. 위젯 머리 주석의 Props 표기가 전체형** — devui 36개·material 81개 파일 머리가 `Source<`·`State<`·`Slot<`를 쓰고 `…Marker`는 0(init 제외). README가 "위젯마다 헤더 주석에 props 전체가 있다"고 하므로 실제 타입과 갈린다. "무엇을 넘기나"로 읽으면 맞는 서술. 갈래: 사용자 결정(산문 약칭으로 인정 vs 일괄 갱신).

**C5. 문제없음으로 확인된 것** — how-to 11 ↔ 킷 실제 모양 전부 일치(`build(q)`·`stylua: ignore`·`typeof(build(nil :: any))`·`require("./Quad")` 타입 모듈·문자열 키·비팩토리 모듈 목록·`errorNamespace.setFuncLevel(SURFACE)` 태깅·매니페스트 의존 구조); `check-kit-surface.py`·`check-version.py` 통과; 공개 Props 입력 자리 마커 규칙 전수 grep 위반 0(전체형이 남은 자리는 전부 콜백 매개변수 = 출력 또는 핸들 타입); material NOTICE·`LICENSE.material-icons` ↔ `Icons.luau` 13개 id·`assets/` 일치; ColorModel 경계(hsv(1,1,1)=빨강, NaN→0, 회색 쓰기 hue 보존); Checkbox `Value`+`Checked`·ButtonGroup `Value`+`Values` 동시 지정 에러 발생(spec.api); `Unit.check` 손 레벨이 네 진입점 모두에서 호출자 줄 지목.

---

## 3. 묶음 (같은 원인)

1. **팝업·다이얼로그가 주인보다 오래 삶 — 주인 소멸·숨김 감시가 위젯마다 따로 걸려 빠진 곳이 생김**: A1, A2(+죽은 overlay의 OnResult), B8, B9. 처방 방향은 Combo가 이미 쓰는 `whileOpen`+`OnDestroyed` 조합을 공통 자리로.
2. **"사용자 조작에만 OnChange" 규약이 쓰는 경로에서 샘 — 판정을 현재값 비교로 해서 메아리·취소·동일값을 못 가름**: A4, B2, B3, B7(Select·Docked·Status). 두 킷 공통.
3. **AbsoluteSize(화면 px)를 로컬 Offset에 그대로 — `Ripple.localScale` 규칙이 고르게 적용 안 됨**: B5(Tabs Studio 확인, BottomSheet, NavigationBar, NavigationRail, HueSlider).
4. **이름 기반 식별이 Name-in-Modifier 규약과 충돌**: A5, A10, B17(GlyphButton).
5. **Disabled가 안쪽 부품·열린 팝업·베일 뒤로 안 퍼짐**: A6, B4.
6. **마커 전환의 잔여 — 캐스트·덕타이핑, 헤더 산문 미갱신**: A9, B13, C4, B12(`read` 누락).
7. **인라인 키가 Modifier를 이김(규약 2·7)**: A10, B14.
8. **입력 검증·에러 경로가 컴포넌트마다 들쭉날쭉**: A11, B10, B16, A12.
9. **미게시 구간의 되돌림이 `[4.0.0]` 릴리즈 절에 누적된 채 절단**: A15, B18(CHANGELOG 4.0.0 셋) — 두 킷 공통, 같은 날 같은 방식으로 정정.
10. **나중 수정이 README 옛 한계·미검증 서술을 안 지움**: A14, A17, B18(장치 미검증·체크리스트).
11. **팩토리 전환 뒤 남은 옛 require 예제·"setup module" 주석**: A16, B18(M2 예제), A18(Util/Types 주석, gallery Overlay 타입).
12. **목록을 두 곳에 둬서 갈림**: B18(Contents·README 폼/핸들 목록·아이콘 수), A18(FieldModifier).
13. **릴리즈 체크리스트가 README·how-to의 버전 서술을 모름**: C1.
14. **두 킷 사이 개념 어긋남(의도 미상)**: C2, C3.

---

## 4. Studio 결과 요약 (체크리스트 채울 재료)

정상 확인: 두 갤러리 로드(출력창 킷 에러 0, Luau LSP 플러그인 NetFail 경고만), devui 제목줄 끌기(+400,+100 정확), 우하단 그립 크기(460×560→360×460), 접기 "Q" 아이콘·펼치기, 클릭으로 z순서 앞으로, 메뉴바 메뉴·아래 공간 부족 시 위로 뒤집힘·하위 메뉴 호버, Combo 열기/고르기, 팝업 위 휠 차단(대조: 닫으면 368→68 스크롤), Tooltip 0.516초 뒤 커서 (+12,+16)(체크리스트 8 충족), 탭 묶음(미리보기→묶음→전환), 왼쪽 도킹(미리보기→띠·패널, `WindowDockResize` 360→460); material Switch 클릭·끌기, Slider(M2 짝 동기), TextField 라벨 플로팅·MaxLength 20 절단·카운터 20/20, Checkbox 단일·indeterminate→check, Snackbar 표시·Timeout 소멸, Dialog ButtonB 닫힘("cancelled"). 결함: B5 Tabs, B6 rbxthumb, A1, A2. 참고 관측(원인 미조사): devui `Window`에 `Position = UDim2.fromOffset(900,150)`을 주니 x≈781에 놓임(y는 맞음 — 컨테이너 클램프일 수 있음); material 갤러리 탭 전환 시 Scroller CanvasPosition이 이어짐. 미완: Script Analysis(창 닫힘), Escape(MCP 미도달), 오른쪽 도킹·해제, 체크리스트 9·12·13.

---

## 5. 스크래치·프로브·Studio 잔여

- worktree 안: 자식들이 만든 `kits/roblox-devui/test/spec.zz_audit_a/b.luau`, `kits/roblox-material/test/spec.zz_audit1_probe.luau`·`spec.zz_audit2_probe.luau`, 메인의 `kits/*/test/zz_probe_consumer.luau` 둘 — **전부 삭제됨**(메인 최종 `ls … | grep zz_` 0건, `git status --short` 비어 있음). worktree에는 `pesde install`·`relink.sh` 산출물(`luau_packages`·`roblox_packages`·`.relink-manifest`·`sourcemap.json`, 전부 gitignore)만 생겼다.
- worktree 밖 임시: `/tmp/kit-audit/{analyze.sh, gates.log, props_fullform.py}`(메인 도구; 지워도 됨), 자식의 `/tmp/audit-run-zz.sh`·`/tmp/zz_audit2_out.txt`는 자식이 지움.
- Studio: 프로브 인스턴스(`ProbeMenuGui`·`ProbeDevuiGui`·`ProbeUIScale`, `_G` 프로브) 전부 Play 안에서 지움, Edit에서 `^Probe` 0건·`_G.__P` nil 확인, Play 정지. **남은 변경**: `--owner main` 싱크로 `ReplicatedStorage.kits` 추가, SPS `DevuiDemo`·`MaterialGallery`가 이번 HEAD 판으로 갱신(옛 `quad-*` 폴더 넷은 그대로). main HEAD와 같은 커밋이라 내용 차이는 없으나 메인 세션 소유 표시를 가져다 쓴 것 — 메인 세션이 알고 있어야 한다.
- 메인 체크아웃 `/code/Projects/quad`는 읽기만 했다. 커밋 없음.
