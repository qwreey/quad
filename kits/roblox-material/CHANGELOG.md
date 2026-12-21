# Changelog — quad_kit_roblox_material

이 킷의 소비자가 겪는 변화를 적습니다. 형식은 루트 `CHANGELOG.md`와 같습니다(Added / Changed / Deprecated / Removed / Fixed, 호환이 깨지면 **BREAKING**과 옮기는 법 한 줄).

버전은 `A.B.C`입니다 — A는 이 킷이 도는 quad의 메이저, B는 킷 자신의 breaking 번호(내려가지 않고, quad 메이저만 바뀔 때는 오르지 않습니다 — 예: 킷이 3.7.2일 때 quad 4로 옮기면 4.7.0), C는 호환을 깨지 않는 변경. 릴리즈 때 `scripts/check-version.py bump-kit kits/roblox-material <version>`이 `[Unreleased]`를 버전 헤딩으로 자릅니다. 이 파일을 만든 2026-10-20 이전의 변화는 git 기록에 있습니다.

## [Unreleased]

_아직 게시되지 않은 변경입니다 — 다음 릴리즈에 실립니다. 비어 있으면 게시된 최신 버전이 곧 현재 상태입니다._

---

## [4.1.0] - 2026-12-21

### Changed

- 진입 함수 `require(<킷>/src)(q)`가 `q`를 `QuadMarker`로 받습니다 — 게임의 `q`가 킷과 다른 `quad_types` 사본에서 타입을 얻어도 strict에서 타입 에러가 나지 않습니다. q가 아닌 값을 넘기면 `Material: pass the game's q …` 에러가 그 호출 줄을 짚습니다(quad 4.1.0 이상).
- 런타임 의존이 `quad_roblox`에서 타입만 있는 `quad_roblox_types`로 바뀌었습니다. 쓰는 법은 그대로이고, 게임이 넘기는 `q`로 동작합니다.
- **BREAKING** (타입만): props가 반응형 값을 받는 자리가 `T | State<T>`에서 `T | StateMarker<T>`로 바뀌었습니다. 넘기는 쪽은 그대로이고(State·Source를 그대로 넘기면 됩니다), 큰 화면에서 나던 "too complex"와 긴 타입 에러가 줄어듭니다. `Material.ButtonProps` 같은 공개 props 타입의 필드를 읽어 메소드를 부르던 래퍼는 타입 에러가 납니다 — 옮기는 법: `props.Label:Get()` 대신 `q.Marker.toState(props.Label):Get()`(리터럴일 수 있는 필드는 `type(v)`로 먼저 가르기). 이 킷은 quad 4.1.0 이상을 요구합니다.
- **BREAKING** (타입만): 위젯이 쓰는 prop(`Value`, `Selected`, `Start`·`End` …)이 `Source<T>`에서 `SourceMarker<T>`로 바뀌었습니다. `q.Source(...)`를 넘기는 쪽은 그대로입니다. `T`에 불변이라, 넓은 타입의 Source(`Source<any>` 포함)나 더 좁은 Source를 넘기던 자리는 타입 에러가 납니다 — 옮기는 법: Source를 받는 쪽 타입 그대로 만들기(`q.Source<<EnumItem>>(...)`), 제네릭 위젯의 타입이 추론되지 않으면 `Radio<<T>> { ... }`. 래퍼가 그 prop으로 메소드를 부르려면 `q.Marker.toSource(props.Value)`.

### Fixed

- `Switch`(M3·M2): 끄는 중 취소(포커스 상실 등)가 시작 값을 되써서, 끄는 동안 프로그램이 쓴 값을 덮고 `OnChange`를 부르던 것 — 취소는 아무것도 쓰지 않습니다.
- `TextField`: 프로그램이 `MaxLength`보다 긴 값을 쓰면 `OnChange`가 불리던 것 — 사용자 편집에만 부릅니다(값은 지금처럼 잘립니다).
- `ColorPicker`: `Disabled`인데 스와치·채널 상자(입력·휠)·RGB/HSV 전환이 값을 바꾸던 것 — 막습니다. 덮개도 클릭을 실제로 먹습니다.
- `Select`·`DatePicker`(Docked): 이미 고른 항목·날짜를 다시 고르면 `OnChange`가 불리던 것 — 값이 바뀔 때만 부릅니다.
- `Tabs`(Primary 표시기)·`ShortNavigationBar`·`WideNavigationRail`·하단 시트·`ColorPicker`의 색조 막대가 `UIScale` 아래에서 크기·위치를 화면 픽셀로 잡아 어긋나던 것 — 로컬 단위로 잽니다.
- `Menu` 항목의 `Trailing`에 `rbxthumb://` 주소를 주면 글자로 나오던 것 — 이미지로 그립니다.
- `Button`·`IconButton`의 잘못된 `Variant`, `FAB`의 잘못된 `Size`·`Color`가 알아보기 힘든 nil 에러로 죽던 것 — `Material.<이름>: …` 사용 에러로 호출한 줄을 가리킵니다.
- `DatePicker.Modal.open`·`TimePicker.Modal.open`을 인자 없이 부르면 죽던 것 — 머리 설명대로 인자는 생략할 수 있습니다(옵션 타입 필드도 `read`).
- `IconButton`(`TouchTarget`)의 48×48 크기와 `Tooltip.Plain`의 크기가 인라인이라 넘긴 `Modifier`로 못 바꾸던 것 — 이제 넘긴 Modifier가 이깁니다.

## [4.0.0] - 2026-11-04

### Added

- pesde 패키지 `qwreey/quad_kit_roblox_material`(roblox 타깃)로 게시합니다 — 첫 게시는 quad 4.0.0과 함께 4.0.0(`~4.0.0`으로 적으세요). 의존은 `quad_roblox`·`quad_types`(타입만 씀).

### Changed

- **BREAKING** 킷이 게임의 q를 받는 팩토리가 됐습니다 — `local Material = require(<킷>/src)(q)`. 킷은 quad를 스스로 찾지도 설치하지도 않고(전엔 `src/Quad.luau`가 quad_base를 직접 잡아 `UseProvider`를 불렀습니다), 처음 만들어질 때 `q:AssertProvider("quad-roblox", "4.0^.0^")`로 확인만 합니다(quad 4.0.0 이상 — 게시본의 패턴; 이 절은 처음에 개발 중 값 `3.5^.0^`을 적었습니다). 같은 q면 몇 번을 불러도 한 벌입니다. 옮기는 법: 게임의 설정 모듈이 `UseProvider`를 마친 q를 `require(<킷>/src)(q)`에 넘기고, `require(<킷>/src/Quad)`를 q로 쓰던 자리는 게임의 q로, 안쪽 모듈을 직접 쓰던 자리는 `require(<킷>/src/Theme)(q)`처럼 바꾸세요. 킷 타입은 `require(<킷>/src)`의 결과(호출 전)에서 얻습니다. [2026-11-10 정정]
- 레포 안 폴더가 `quad-roblox-material/`에서 `kits/roblox-material/`로 옮겨졌습니다(패키지 이름은 `qwreey/quad_kit_roblox_material`). 폴더째 가져다 쓰는(vendor) 프로젝트는 경로를 바꾸고, DataModel 배치도 `ReplicatedStorage/kits/roblox-material/src`처럼 한 단계 깊게 두세요 — 게시본의 타입 모듈(`src/Quad.luau`)은 패키지 설치 자리(`../roblox_packages/…`)를 `require`합니다(이 절은 처음에 레포 안 경로 `../../../quad-roblox/…`를 적었습니다). [2026-11-10 정정]
- **BREAKING** quad 3.4.0 표면으로 옮겼습니다 — 킷은 `q.Elem`·`q.Modifier "Class"`를 쓰고 quad 3.3의 `q.Declaration`에서는 돌지 않습니다.
- **BREAKING** 컴포넌트의 `Modifier` 자리 타입이 `ModifierInto<Class>`(메소드 없는 마커)입니다 — 직접 만든 커스텀 클래스 Modifier는 넘기는 쪽에서 `:AsTextButton()`처럼 내려서 넘기세요.
- 잘못된 prop·인자 에러가 `Material.<컴포넌트>: <내용>` 한 형식입니다(예: `Material.Slider: Max must be greater than Min`). 검사가 컴포넌트 몇 단계 안쪽에 있어도 에러는 그 컴포넌트를 부른 줄을 가리키고(전에는 몇 자리가 킷 안쪽 줄을 가리켰습니다), 컴포넌트 안에서 quad가 내는 에러(잘못된 `Modifier` 등)도 그 컴포넌트를 부른 줄을 가리킵니다. 에러 문구는 계약이 아니니 문구로 분기하지 마세요.

