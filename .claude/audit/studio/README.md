# `audit/studio/` — Roblox Studio 실기기 실측(마일스톤 스모크, 킷, 성능, 편집기·문서 프로브)

**[2026-11-23 묶음, desk Q12]** `audit/` 바로 밑에 있던 항목을 주제별로 묶었다. 항목 이름은 옛 이름에서 `studio-` 접두만 뗐다(studio·types·review·perf는 옛 이름 그대로). 실측 결과 기록이라 본문은 고치지 않는다(경로 글자만 이동에 맞춰 고침).

- `studio-docs-2026-09-10.md` — **[2026-09-10 밤]** 문서 구간 실기기 배치: `HUMAN_TODO` 13 확정(**기본값과 같은 값을 쓰면 엔진은 `GetPropertyChangedSignal`을 아예 안 쏴서 `OnChange` 초기 발화가 0회** — mock은 값 비교 없이 무조건 발화해 1회, 즉 `onchange-plan.md` 셋째 헤지는 참), `HUMAN_TODO` 16 / `question.md` D9 부분 확정(문자열 `require("@game/…")`는 0.738에서 동작하고 별칭도 해석되나 **대상이 없으면 기다리지 않고 던진다**; Play Solo에선 첫 줄에 이미 `IsLoaded == true`라 실서버 접속 순서는 여전히 미실측), 튜토리얼용 Tag/Attr 왕복(`State<Tag>`를 `:Compute`로 배열부에 놓기·`None` 삭제)과 **`Instance:QueryDescendants` 셀렉터 문법 역설계**(공식 문서에 문법이 없어 전수 프로브 — `.`태그/`#`이름/`[$…]`어트리뷰트/`[…]`프로퍼티, 공백은 AND이고 자손은 `>>`, 에러 문구 표), 04장 카드의 뷰포트 시각 확인. `HUMAN_TODO` 14.2는 rojo 세션 교체가 필요해 미실측.

- `d-factory-studio-probe-2026-09-16/` — **[2026-09-16, 같은 날 실측 완료]** 생성 `Declaration`을 Luau 타입 함수로 팩토리화할 수 있는지 판정한 **Studio·VSCode·CLI 실측 팩**(`src/` 프로브 여섯 + `probe.project.json`, 사용자 관측은 파일 주석, 종합은 `REPORT.md`). 결과: 체커는 세 환경이 같고 타입 정의만 다름(프로퍼티 수·Hidden·deprecated·이벤트 표현), 읽기 전용 표시는 어디에도 없음, Studio는 생성 D에 too complex 없음, 2-c의 원인은 `LuauDoNotExportBrokenTypeFunction`(8.18 정정). 사용자 결정: 생성 D stable, type function 경로 unstable(백로그). 01 타입 함수 기본, 02 모듈 경계(정의 모듈의 "프라이밍" 인스턴스화 유무), 03 Studio 클래스 타입 데이터 덤프(읽기 전용 표시가 있는가 — luau-lsp defs엔 없다), 04 팩토리 시제품(props·Modifier·자동완성), 05 오늘의 생성 D 대조군("too complex"·자동완성 지연). `README.md`가 준비·보고 형식의 소스, 리눅스 luau-lsp 1.69.0 대조 결과는 각 파일 주석.

- `round11-studio-2026-09-21/` — **[2026-09-21~]** round11 실측 라운드(Studio 샌드박스, sonnet, 항목 하나씩; 코드 변경 없이 사용자 의견 기록). 1번: `GetPropertyChangedSignal("className")` — 소문자 별칭은 시그널이 만들어지지만 발화하지 않는다(`archivable` 0회 vs `Archivable` 1회), `name`/`parent`는 생성 거부; 사용자: Deprecated는 "자주 쓰이던 것만" 허용목록이 의도 → 같은 날 반영(`FontSize`/`TextWrap`만, `Draggable` 제외).

- `studio-editor-probe-2026-09-26/` — **[2026-09-26 신설, 사용자 실측 대기 — HUMAN_TODO G]** docs-review 3-1 (4) "플래그 없이 Studio 기본 편집기·nonstrict로 쓰면 무엇을 잃는가"의 프로브 셋(01 기본 편집기 문법·자동완성·Play, 02 문자열 require `@game/…`, 03 `--!strict` 내장 검사기 진단) + 체크리스트 표. 결과가 오면 오버뷰 01 §8에 한 줄.

- `perf-studio-2026-10-22/` — **[2026-10-22, 4.0.0 단위 1]** `research/perf-measurement-plan.md`의 Studio 회차 1(데스크톱 Play) — P1 대량 마운트(엔진의 3~6배, N에 선형, 인스턴스당 Lua 힙 약 5 KB), P4 프로퍼티 폭주(묶인 쓰기 하나 약 5 µs), P5 Tween 다수(시작·교체 엔진의 약 5배, 도는 동안 프레임은 같음), P6 잔존 없음, 인스턴스당 분해(정적 프로퍼티에도 (인스턴스, 키) 기록). 판정: 4.0을 막는 공개 표면 병목 없음. 교훈: 유휴 클라이언트의 힙은 할당이 있어야 줄어든다(churn). `REPORT.md`가 소스, `probe.luau`·`attrib.luau`는 재현.

- `kit-studio-2026-10-13/` — **[2026-10-13, sonnet + Studio MCP]** 킷·코어 실기기 확인 일곱 — `Dialog` 인스턴스 본문의 카드 높이 48 부족 재현(문자열 본문도 14 부족; 본문 스크롤 프레임의 Size에 높이를 직접 쓸 때만 돌아옴), 코어 GUI 인셋(가려지지 않음), `ClipsDescendants` Frame은 `UIStroke`를 자르고 `CanvasGroup`은 안 자름(**[2026-10-13 정정]** Global `ZIndexBehavior` ScreenGui에서 잰 틀린 관측 — Sibling에서는 자른다, `feedback/consumer-kits-studio-qa-2026-10-07.md` 끝 절 규칙 5), 목록 행 `Trailing` 클릭은 행으로 안 샘, SplitButton 첫 배치 고침 확인, `CanvasPosition`의 동기 클램프. 플레이스가 Deferred라 Immediate 관측은 미완, 터치는 MCP로 불가.

- `kit-studio-2026-10-15/` — **[2026-10-15, opus 빌더 + Studio MCP]** devui 창(뒤 창 위젯 누름으로 앞으로·포커스 승계·화면 밖 잘림과 컨테이너 축소·닫힌 창의 툴팁·콤보 정리 — 호버는 엔진이 1px 이동에 풂, 사용자 말대로)과 material 메뉴 내용 맞춤 폭(MinSize + 스페이서, UIScale 아래 정수 글자 크기로 폭이 출렁여 배율 1에서만 읽음). 새 발견: 앞 창 빈 영역 누름이 뒤 창 버튼으로 통과.

- `kit-studio-2026-10-16/` — **[2026-10-16, opus 빌더 + Studio MCP]** 사용자 UI Labs 확인 뒤 남은 material 지적 셋의 확인 스크린샷 — TextField placeholder가 포커스에 페이드 인·블러에 페이드 아웃(Play에서 프레임별 표본: 0.25 s 인 · 0.1 s 아웃), 내비게이션 바·레일과 드로어 스토리, Theme 스토리가 900×480 대상에서 바닥까지 스크롤(스토리를 `StoryParts.scrollPage`로). 스크린샷만, 별도 REPORT 없음. 같은 날 후속 둘도 여기 — `affix-*`는 라벨 있는 필드의 prefix/suffix가 포커스에 페이드 인·블러에 페이드 아웃(Compose `affixOpacity`, 표본 약 0.1 s 양방향), `datepicker-*`는 모달 입력 모드 필드가 킷 Outlined `TextField`로 바뀌어 라벨이 윤곽에 뜨고 날짜 형식 placeholder가 포커스에 페이드 인(표본 약 0.23 s)·오류 시 오류 문구로 바뀌는 모습. `datepicker-canon-*`(빈 상태·포커스·오류)는 정본 맞춤 뒤 — 보조 줄의 형식 힌트를 빼 오류만 보이고 필드를 Compose `InputTextFieldPadding`(좌우 24·위 10)에 두었으며, Play에서 직접 마운트해 잰 숫자가 세 상태 모두 카드 360×569·패널 360×396·필드 312×76(패널 기준 24,10)·보조 줄 312×20으로 같았다.

- `devui-upstream-2026-12-01/` — **[2026-12-01, opus + Studio MCP]** devplorer 상향 변경 실측(바깥 누름 막·메뉴바 자르기·닫힌 탭 하한·`NoGroup`·`CloseOnEscape`·터치 끌기, Device Simulator 포함) — 여섯 다 계약대로. 경미한 결함 하나(먹은 누름의 떼기를 기다리는 동안 막이 주인 창 전체를 덮음), 휠은 막을 통과.

- `devui-split-2026-12-01/` — **[2026-12-01, opus + Studio MCP]** `Devui.Split`·`Devui.Pane` 실측 — 끌기(양옆 두 칸만)·창 크기 따라가기·접기·숨김·Axis 전환(내용 유지, 방향별 비율)·Layout·크기 신호는 계약대로. 결함 셋(Window 안 Fill이 아래 8px 잘림, 앱이 쓰는 Collapsed의 접기 규칙 비대칭, UIScale 아래 배치·끌기 어긋남), 6px 손잡이는 터치로 맞히기 어려움.
- `require-alias-2026-12-15.md` — **[2026-12-15, 메인 + Studio MCP]** require 별칭(`.config` ModuleScript) 실측 — Play의 서버·클라이언트에서 풀린다(`StarterPlayerScripts` 옆의 `.config`도 같이 복제됨). 복제가 끝나기 전에 부르면 기다리지 않고 즉시 실패하고, 그때 실패한 모듈은 `game.Loaded` 뒤에도 계속 실패한다. Rojo·luau-lsp·pesde 배치는 재지 않음.

## 지운 큰 원시 출력 (2026-11-23, desk Q13 c)

200 KB가 넘는 원시 출력과 `raw/` 폴더를 지웠다 — 생성 스크립트가 같은 기록에 있으면 그것으로 다시 만들고, 원본은 `git show 9cf14050:.claude/audit/studio/<경로>`로 꺼낸다(사용자: *"원한다면 git 히스토리로 꺼낼 수 있다면 지워도 된다"*).

- `kit-studio-2026-10-13/dialog-fix-long-string.jpg` (212 KB)
