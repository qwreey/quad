---
format: 1
title: 사용자 문서 가독성 진단 — Gemini(agy) 외부 독자
description: "근본 원인 여섯 — 방어적 완전성(예외·내부 동작 조기 노출), strict 우회법 혼재, API 단위 장 경계, 동기보다 원리 먼저, 입문·기여자 문서 공존, 카운터 흐름 끊김; 00장에 pesde install 명령 없음(메인 확인)"
keywords: [gemini, agy, docs readability, progressive disclosure, 장 경계]
---

> Snapshot 2026-11-23. May differ from now; check current files and git log before relying on it.

**메인 검증(2026-11-23)**: 외부 모델(Gemini `gemini-4-hydrogen-high`, qwreey-delegate agy worktree, base `7cf9baca`)의 발견이지 결정이 아니다. 메인이 원문에서 확인한 것: F3 — `docs/getting-started/00-installation.md`에 `pesde install` 명령이 한 번도 없다(레포 문서 중 `docs/how-to/06-headless-testing.md`에만). 근본 원인 2위(strict 우회법 혼재)·3위(API 단위 장 경계)·6위(카운터 흐름 끊김)는 sonnet 독자 셋(`REPORT.md`)에 없던 시각이다. 나머지 F 항목의 줄 번호·인용은 하나씩 재현하지 않았다. 링크의 `file:///code/.local/state/...` 경로는 위임 작업 폴더라 지금은 없다 — 같은 경로의 `docs/` 파일을 보면 된다.

# Quad 한국어 사용자 문서 가독성 진단 보고서

- **기준 커밋 (Base Commit)**: `7cf9baca769a667edf6ff0c143e9f9760dd12ae5`
  - **실측 커맨드**: `( ulimit -v 4000000; timeout 600 git rev-parse HEAD )` (종료 코드 `0`, 출력: `7cf9baca769a667edf6ff0c143e9f9760dd12ae5`)
- **진단 범위 (읽기 전용)**:
  - 읽은 파일: [`docs/README.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/README.md), [`docs/getting-started/00-installation.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/00-installation.md), [`docs/getting-started/02-first-screen.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/02-first-screen.md), [`docs/getting-started/03-flowing-values.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/03-flowing-values.md), [`docs/getting-started/04-reacting.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/04-reacting.md), [`docs/getting-started/11-slot.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/11-slot.md)
  - 건너뛴 파일: `docs/getting-started/01-setup.md` (지시에 따라 제외), `.claude/` 이하 전체 (지시에 따라 읽지 않음)
  - 복사한 의존성·수정한 기존 파일: 없음 (이 `REPORT.md` 생성 외 변경 없음)
- **표기 원칙**:
  - `[실측 / 파일에서 직접 읽음]`: 대상 파일의 본문·줄 번호·실행 명령 출력에서 직접 확인한 사실.
  - `[추정 / 독자 관점 추론]`: 위 문서 구조를 바탕으로 처음 읽는 사람이 겪을 인지 부하·해석 마찰을 추론한 내용 및 구조 제안. (저장소의 최종 결정 권한은 사용자에게 있으며, 아래 대안은 참고용 제안입니다.)

---

## 1. 개별 진단 (Findings)

### F1. 트랙 개수·진입 순서와 본문 배치의 불일치
- **파일**: [`docs/README.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/README.md#L7-L38)
- **절 제목**: `## 1. 문서 철학 및 4개 트랙` (및 `## 2. 트랙별 문서 목록`)
- **인용** (`docs/README.md:9`):
  > 처음이라면 [Getting Started](../../../docs/getting-started/00-installation.md)부터 읽는다. **Overview**는 시작하기 뒤에 읽는 **다른 도구와의 비교 문서**다.
- **사람이 읽기 어려운 이유**:
  - `[실측 / 파일에서 직접 읽음]` 절 제목은 `4개 트랙`이고 ASCII 사분면 그림(`docs/README.md:11-22`)도 4칸이지만, 바로 아래 표(`docs/README.md:24-31`)에는 `Overview`, `Getting Started`, `How-To Guides`, `API Reference`, `The Quadnomicon`, `Agents`의 6개 행이 들어 있습니다. 또한 9행에서 `Overview`는 시작하기 **뒤에** 읽는 문서라고 명시했으면서도, 표(26행)와 `## 2. 트랙별 문서 목록`(37행) 모두 `Overview`를 `Getting Started`보다 앞에 배치했습니다.
  - `[추정 / 독자 관점 추론]` 처음 들어온 독자는 위에서 아래로 훑으며 첫 항목(`Overview`)을 입문으로 착각하거나, "4개 트랙이라는데 왜 6개지?"라는 구조적 혼란을 입구에서부터 안고 시작하게 됩니다.
- **구체적인 대안 구조 (제안)**:
  - 독자의 실제 권장 동선 순서(`Getting Started` → `Overview` → `How-To Guides` → `API Reference` → `The Quadnomicon` → `Agents`)대로 표와 `## 2` 목록의 순서를 재배치합니다.
  - Diátaxis 4사분면(`How-To`, `Getting Started`, `Quadnomicon`, `API Reference`)과 진입/보조 트랙(`Overview`, `Agents`)을 표에서 구분선이나 별도 소제목("보조 트랙")으로 분리합니다.

---

### F2. 독자용 내비게이션과 기여자/아키텍트용 명세의 혼재
- **파일**: [`docs/README.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/README.md#L35-L118)
- **절 제목**: `### Getting Started (시작하기) — 22편(선형 튜토리얼)` (및 `## 2. 트랙별 문서 목록` 전체)
- **인용** (`docs/README.md:43`):
  > 각 장은 목표 한 줄 → (필요한 장에서는) 지금까지의 코드 → 이번에 바꾸는 몇 줄 →
- **사람이 읽기 어려운 이유**:
  - `[실측 / 파일에서 직접 읽음]` `docs/README.md`의 각 장 설명이 "한 줄 목적"이 아니라 편집 템플릿 규칙(43행), 내부 링커 구현 이유(44행), 아직 배우지 않은 내부 개념·에러 규칙(예: `Revision/EpochMap`, `rawSplice`, `setFuncLevel` 등 94~105행, 38~40행의 Docusaurus 작성 규칙)까지 2~4줄짜리 밀도 높은 산문으로 적혀 있습니다.
  - `[추정 / 독자 관점 추론]` 원하는 주제가 어느 장에 있는지 10초 안에 훑어보려는 사용자에게는 시각적 피로도가 매우 높고, 반대로 기여자용 규약은 이미 123행에서 `CONTRIBUTING.md`로 분리되어 있어 `README.md`가 두 역할을 동시에 떠안은 형태가 됩니다.
- **구체적인 대안 구조 (제안)**:
  - `docs/README.md`의 `## 2` 목록은 각 장당 **1줄 핵심 목표**만 남기고, 22편의 `Getting Started`를 학습 단계별 묶음(예: 설치·설정 / 기본 반응형 화면 / 동적 자식·구조 / 조합·심화)으로 4~5개 소그룹으로 나눕니다.
  - 각 장의 집필 템플릿(43행)·구성 근거·작성 방식 메모는 `CONTRIBUTING.md`나 접힌 `<details>`("문서 구성 명세")로 옮깁니다.

---

### F3. 설치 장의 전제 배경 과적재와 실제 실행 커맨드(`pesde install`) 누락
- **파일**: [`docs/getting-started/00-installation.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/00-installation.md#L15-L58)
- **절 제목**: `## 1. 배포 방식 한눈에 보기` / `### 1단계: 패키지 셋 추가`
- **인용** (`docs/getting-started/00-installation.md:17`):
  > **제공되는 건 pesde 경로 하나입니다**(pesde 레지스트리에 `4.0.0`이 게시됨) — Wally 게시와 릴리스 페이지는 아직 없습니다.
- **사람이 읽기 어려운 이유**:
  - `[실측 / 파일에서 직접 읽음]` 10행에서 "이 장은 **까는 것만** 다룹니다"라고 선언했지만, 1단계 `pesde.toml` 스니펫(42~47행) 앞뒤로 ① 미제공 배포 경로 2개의 상태표와 향후 Wally `quad_types` 링커 설명(19~32행), ② `quad_base`가 개발 의존성이라 전파되지 않는 이유와 `quad_types` 최상위 링커 생성 원리(51~53행), ③ 직접 적지 않는 전이 패키지 3종(`quad_roblox_types`, `quad_error`, `type_version_check`) 설명과 SemVer·3.x→4.0.0(`q.Elem`·`q.Spread`·`q.Raw`·`q.NewModule`, `scripts/migrate-3.4.py`) 이관 안내(55행), ④ 저장소 폴더명(하이픈) vs 매니페스트명(언더스코어) vs 루트 워크스페이스(`private = true`) 주의사항(57행)이 연속으로 배치되어 있습니다. 정작 문서 전체(1~206행)에서 터미널에 입력할 **`pesde install` 실행 커맨드는 한 번도 등장하지 않습니다.**
  - `[추정 / 독자 관점 추론]` 새 도구를 처음 설치하는 사람은 "무엇을 복사해 어떤 명령어를 치면 끝나는가"를 먼저 찾는데, 40줄이 넘는 패키지 매니저 내부 동작·버전 이력·미지원 경로 설명을 읽고도 실제로 실행할 CLI 명령을 스스로 유추해야 합니다.
- **구체적인 대안 구조 (제안)**:
  - `00-installation.md` 상단을 **"3단계 실행 체크리스트"**(`pesde.toml` 추가 → `pesde install` 실행 → `default.project.json` 매핑 → VS Code 설정)로 재구성해, 최소 동작 경로만 본문에 직선으로 둡니다.
  - 미제공 경로(Wally/`.rbxm`), 전이 의존성 3종·`dev_dependency` 이유, 저장소 내부 명명 규칙은 하단 "더 알아보기 / 참고"나 `<details>`로 내리고, 3.x 변경 이력은 `08-migrating-from-v1.md` 또는 `CHANGELOG` 링크 한 줄로 분리합니다.

---

### F4. Rojo 매핑 전에 배치된 패키지 타깃·링커 내부 구조 설명
- **파일**: [`docs/getting-started/00-installation.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/00-installation.md#L59-L111)
- **절 제목**: `### 2단계: Rojo 프로젝트 맵 연결`
- **인용** (`docs/getting-started/00-installation.md:61`):
  > **pesde는 설치 디렉터리를 "의존 대상 패키지 자신의 target" 이름으로 나눕니다.** 여섯 패키지 중 `quad_roblox`와 `quad_roblox_types`만
- **사람이 읽기 어려운 이유**:
  - `[실측 / 파일에서 직접 읽음]` 실제 `default.project.json` 예시(84~106행)가 나오기 전에 61~82행에서 6개 패키지의 `luau`/`roblox` 타깃 분리 규칙, `.pesde/` 얇은 링커 구조, `roblox_sync_config_generator` 경고, 그리고 아직 만들지도 않은 `12장` 컴포넌트(`Counter.luau`, 79행)까지 포함한 경로표를 먼저 읽어야 합니다. 정작 독자가 지켜야 할 핵심 규칙("형제 위치 유지 + `roblox_packages` 폴더 통째로 매핑")은 JSON 아래(108행)에 등장합니다.
  - `[추정 / 독자 관점 추론]` 결과물(`default.project.json`)의 모양을 보지 못한 상태에서 `.pesde/`와 타깃 분기 원리를 머릿속에 먼저 그려야 하므로 작업 기억 부담이 큽니다.
- **구체적인 대안 구조 (제안)**:
  - 순서를 뒤집어 ① 지금 필요한 파일(`Quad.luau`, `Main.client.luau`, `roblox_packages`) 기준의 최소 폴더 구조와 `default.project.json`을 먼저 제시하고, ② 바로 아래에 한 문장으로 핵심 불변식("`roblox_packages`를 소스 폴더의 형제 자리에 통째로 매핑")을 둔 뒤, ③ `luau_packages` 분기와 `.pesde/` 링커 원리는 `<details>`로 접습니다.

---

### F5. 설치 단계(00장)에서 아직 배우지 않은 `Modifier<GuiObject>`·`ModifierInto`를 설명·평가
- **파일**: [`docs/getting-started/00-installation.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/00-installation.md#L112-L199)
- **절 제목**: `### 3단계: 타입 검사 플래그` 및 `## 이해 점검`
- **인용** (`docs/getting-started/00-installation.md:123`):
  > 기본 한도에서 무너지는 것으로 확인된 자리는 하나입니다 — **조상 클래스 Modifier의 타입을 주석에 적고**
- **사람이 읽기 어려운 이유**:
  - `[실측 / 파일에서 직접 읽음]` 123~125행에서 한도 플래그 3개가 필요한 이유를 설명하면서 `Modifier<GuiObject>`, `Modifier<GuiButton>`, `ModifierInto<C>`를 언급하고, 150행에서는 `q.Elem "Frame" { Name = 5 }`로 설치 확인을 안내하며, 190~199행 이해 점검 퀴즈에서는 `local m: Modifier<GuiObject> = q.Modifier "GuiObject" ()`의 CLI 에러 진단을 묻습니다. `q.Elem`은 02장, `q.Modifier`는 10장에 나오며, 00장 시점에는 `Quad.luau`조차 만들어지지 않았습니다(10~11행).
  - `[추정 / 독자 관점 추론]` `Modifier`나 `ModifierInto`가 무엇인지 모르는 입문자 입장에서는 설정 파일에 JSON 4줄을 복사하는 일과 연결되지 않는 낯선 타입 문법이 퀴즈까지 지배해 "설치부터 너무 어렵다"는 인상을 줍니다.
- **구체적인 대안 구조 (제안)**:
  - 00장 3단계는 "새 솔버 필수 + 복잡도 한도 3개 권장"의 설정값 적용 절차에만 집중하고, `Modifier<GuiObject>` / `ModifierInto<C>` 관련 한도 예외 설명과 퀴즈는 10장(`10-modifier.md`) 또는 타입 주석 레시피(`how-to/01`)로 이동합니다.
  - `q.Elem "Frame" { Name = 5 }` 동작 확인은 `Quad.luau`를 만든 직후(`01-setup.md` 끝이나 `02-first-screen.md` 시작)로 옮깁니다.

---

### F6. 첫 화면(02장)에서 props 개념과 동시에 노출되는 최적화·디스패치·에러 힌트 정정
- **파일**: [`docs/getting-started/02-first-screen.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/02-first-screen.md#L28-L79)
- **절 제목**: `## 1. 카드 만들기`
- **인용** (`docs/getting-started/02-first-screen.md:76`):
  > 꼬리 힌트는 흔한 두 원인(키 이름이 틀렸거나, 프로바이더가 안 붙었거나)을 적지만 `Parent`는 어느 쪽도 아닙니다.
- **사람이 읽기 어려운 이유**:
  - `[실측 / 파일에서 직접 읽음]` 첫 `Frame` 하나를 띄우는 §1 안에 ① `const Frame = q.Elem "Frame"` 파일 상단 캐싱의 타입 검사 경량화 팁(46행), ② 아직 예제에 나오지도 않은 `숫자 키`를 미리 예고하며 도입하는 `문자 키`/`숫자 키` 용어(61행), ③ `UICorner` 등 4종 숏핸드 예외(63행), ④ `Parent` 금지 규칙(65행), ⑤ `<details>` 내 `Quad0076` 원문, "핸들러", "디스패치"(20장 링크 각주 `[^handler]`), `quad-roblox` 프로바이더 미초기화 힌트가 실은 `Parent`에 해당하지 않는다는 반박 설명(70~76행)이 함께 들어 있습니다.
  - `[추정 / 독자 관점 추론]` 독자는 아직 "프로퍼티를 테이블에 적으면 화면에 뜬다"는 감각을 잡는 중인데, 라이브러리 내부 용어(디스패치/핸들러/프로바이더)와 에러 메시지의 오인 가능성까지 해명해야 하므로 주 개념("즉시 만들어지는 실물 Instance + 밖에서 `.Parent` 연결")이 흐려집니다.
- **구체적인 대안 구조 (제안)**:
  - §1 본문은 "문자 키 = Roblox 프로퍼티(`UICorner` 등 4개만 숏핸드 예외), `.Parent`는 밖에서 지정"까지만 유지합니다.
  - `const Frame = q.Elem "Frame"` 타입 검사 최적화 팁은 컴포넌트 분리 장(12장) 이후로 미루고, `Parent` `<details>`는 20장 내부 메커니즘과 에러 힌트 해명 대신 "호출하는 쪽에서 붙일 부모를 결정하기 위해 의도적으로 props 밖에서 지정한다"는 설계 이유 한 문단만 남깁니다.

---

### F7. 12장까지 쓰지 않는 `nil` 구멍·`q.None`·`q.dispose`를 02장 핵심 흐름과 퀴즈에 선배치
- **파일**: [`docs/getting-started/02-first-screen.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/02-first-screen.md#L113-L178)
- **절 제목**: `## 2. 자식 하나 넣기` 및 `## 이해 점검`
- **인용** (`docs/getting-started/02-first-screen.md:138`):
  > 지금은 숫자 키 자리에 자식만 직접 적고 있으니 쓸 일이 없고, [12장](../../../docs/getting-started/12-components.md)에서 컴포넌트가
- **사람이 읽기 어려운 이유**:
  - `[실측 / 파일에서 직접 읽음]` 저자가 113행과 138행에서 직접 밝히듯, `nil` 구멍 문제는 12장에서 외부 `props`를 넘겨받을 때 비로소 현실화됩니다. 그럼에도 02장 §2가 113~138행(별도 스크립트 예시, `Bookkeeping.recompute`·`q.dispose`·`half-built Instance`·`setLength without setOffsetSource`가 포함된 `Quad0023` 에러 전문 및 해석)과 퀴즈 3문항 중 1문항(169~178행)을 여기에 할애합니다.
  - `[추정 / 독자 관점 추론]` 정적 자식 1개를 처음 넣어 본 독자가 당장 써먹을 수 없는 예외 상황과 반쯤 지어진 Instance의 `q.dispose` 정리법까지 기억해야 하므로, "이 장에서 무엇을 배웠는가"의 중심축이 분산됩니다.
- **구체적인 대안 구조 (제안)**:
  - 02장 §2는 "이름 없는 원소 = 순서대로 붙는 자식"을 확립하는 데서 마치고, `nil` 구멍 주의는 한 줄 경고("중간에 `nil`을 끼우면 에러가 난다 — 빈 자리는 12장에서 배우는 `q.None`으로 채운다")로만 남깁니다.
  - `Quad0023` 전문, `q.None`, 반쯤 지어진 인스턴스의 `q.dispose` 정리는 실제로 필요해지는 12장(`12-components.md`)으로 이동합니다.

---

### F8. `: q.State<string>`의 무설명 선행 사용(03장)과 뒤늦은 해명(04장), 그리고 관찰 불가능한 게으름 설명
- **파일**: [`docs/getting-started/03-flowing-values.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/03-flowing-values.md#L64-L97) · [`docs/getting-started/04-reacting.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/04-reacting.md#L41-L46)
- **절 제목**: `03` `## 2. 중간에 파이프 끼우기` / `04` `## 지금까지의 코드`
- **인용** (`docs/getting-started/03-flowing-values.md:72`):
  > `const countText: q.State<string> = count:Compute(function(c)    -- ② 파이프: 숫자를 글자로 처리한다`
- **사람이 읽기 어려운 이유**:
  - `[실측 / 파일에서 직접 읽음]` ① 03장 §2(72행)에서 `State`라는 이름 자체를 아직 소개하지 않은 시점에(정의는 §4 128행에 등장) 갑자기 `countText: q.State<string>` 타입 주석이 코드에 들어갑니다. 03장 내에는 왜 `count`에는 주석이 없고 `countText`에만 붙는지 설명이 없으며(150행에 `--!strict` 링크 한 줄만 있음), 정작 그 이유(`countText 뒤의 : q.State<string>은 왜 붙어 있나요?`)는 다음 장인 **04장 41~46행** `<details>`에 들어가 있고, 거기서 다시 08·10장의 콜백 파라미터 주석과 비교합니다. ② 03장 96행에서는 `count:Set(7)`이 값을 밀어 넣지 않는다는 게으름(lazy)을 설명하지만, 바로 위 코드(80행)에서는 `Text = countText`가 이미 화면 라벨에 꽂혀 있어 `Set(7)` 직후 화면이 바로 바뀌므로 독자 눈에는 "밀어 넣지 않는다"는 성질이 관찰되지 않습니다.
  - `[추정 / 독자 관점 추론]` 03장 독자는 설명 없는 문법(`: q.State<string>`)과 눈앞의 실행 결과와 반대처럼 들리는 게으름 설명("밀어 넣지 않는다 → 그런데 화면은 `카운트: 7`이 된다")을 동시에 떠안고 04장으로 넘어가게 됩니다.
- **구체적인 대안 구조 (제안)**:
  - `--!nonstrict` 기준 튜토리얼이라면 03장 §2의 `const countText = count:Compute(...)`에서 `: q.State<string>`을 빼서 개념("값 → 파이프 → 프로퍼티")에만 집중하고, `--!strict`용 반환 타입 주석 규약은 별도 위치(또는 01장 설정과 연결된 strict 부록/`how-to/01`)에 일관되게 모읍니다. 만약 튜토리얼 코드에 계속 적는다면, `State` 정의 직후(03장 §4)에 해당 `<details>`를 배치해야 03→04장 간 설명 역전이 사라집니다.
  - 96행의 게으름 언급은 19장으로 완전히 넘기거나, "라벨에 꽂기 전에는 계산 함수가 아직 돌지 않는다"는 최소 직관만 `print` 1줄로 보여 주어 말과 결과가 일치하게 만듭니다.

---

### F9. 다중 의존성 설명(03장 §3)에 끼어든 미사용 `previous` 인자와 일회성 스니펫
- **파일**: [`docs/getting-started/03-flowing-values.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/03-flowing-values.md#L100-L120)
- **절 제목**: `## 3. 원천이 둘 이상일 때`
- **인용** (`docs/getting-started/03-flowing-values.md:108`):
  > `const both = count:Compute(function(c, previous, s)`
- **사람이 읽기 어려운 이유**:
  - `[실측 / 파일에서 직접 읽음]` 이 절의 목표는 "콜백 안에서 읽는 것만으로 추적되지 않으니 `:Compute` 뒤 인자로 의존성을 명시한다"(102행)입니다. 그러나 108행 코드에서 두 번째 의존성 `s`를 받으려다 보니, 정작 본문(109행)에서 쓰지도 않는 `previous`가 둘째 위치에 강제로 등장합니다. 게다가 119행 설명에 따르면 1·3번째 인자(`c`, `s`)는 `:Get()`이 필요한 핸들인데 2번째 인자(`previous`)만 원시 값(`nil` 시작)이라는 이질적인 규칙이 한꺼번에 쏟아집니다. 그리고 이렇게 만든 `both`는 카드 UI에 연결되지 않은 채 04장 18행에서 지워집니다.
  - `[추정 / 독자 관점 추론]` "원천 둘을 합치는 법"을 배우려는 순간, 쓰지도 않을 `previous`의 타입·초깃값(`nil`)·핸들 아님 예외까지 한 번에 외워야 해서 핵심 규칙(명시적 의존성)의 신호 대 잡음비가 떨어집니다.
- **구체적인 대안 구조 (제안)**:
  - §3을 두 단계로 쪼개어 ① 다중 의존성 본문에서는 `function(c, _, s)`처럼 둘째 자리에 `_`를 두고 "둘째 자리는 직전 결과값 자리라 여기선 비워 둡니다" 한 줄로 넘긴 뒤, `previous`의 실제 용도(예: 이전 카운트와의 차이 표시 또는 누산)는 별도 소절이나 `<details>`로 분리합니다.
  - 가능하다면 일회성 `suffix`/`both` 대신 카운터 카드 자체에 보조 텍스트(또는 증가 폭 `step`)로 연결해 04장으로 자연스럽게 이어지게 합니다.

---

### F10. 개념 정착 단계(03장 §4)에 미리 등장하는 미학습 메서드 6종 다이어그램
- **파일**: [`docs/getting-started/03-flowing-values.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/03-flowing-values.md#L123-L151)
- **절 제목**: `## 4. 그래서 이름이 둘입니다`
- **인용** (`docs/getting-started/03-flowing-values.md:139`):
  > `S1[":Get()  :Compute(fn, ...)  :Depend(...)<br/>:Apply(factory)  :Observer(fn)  :Gate(setup)"]`
- **사람이 읽기 어려운 이유**:
  - `[실측 / 파일에서 직접 읽음]` 03장까지 독자가 배운 메서드는 `:Set`, `:Get`, `:Compute` 3개뿐이지만, `Source`와 `State`의 포함 관계를 정리하는 `<details>` 다이어그램(135~144행)에는 `:Depend`, `:Apply`, `:Observer`, `:Gate`, `:Emit`, `.Revision` 등 6개의 미학습 API가 함께 나열되고, 146행은 이를 해명하기 위해 13장·17장·18장을 미리 끌어옵니다.
  - `[추정 / 독자 관점 추론]` "원천(`Source`)도 읽기 전용 파이프(`State`) 자리에 그대로 꽂을 수 있다"는 단순한 포함 관계(130행)를 확인하려고 펼친 상자에서 아직 모르는 메서드 6개를 마주치면 "내가 뭔가 놓쳤나?" 하는 불필요한 위축감이 생깁니다.
- **구체적인 대안 구조 (제안)**:
  - 03장 §4 다이어그램에는 현재 시점의 메서드(`State`: `:Get()`, `:Compute(...)` / `Source`: 위 전부 + `:Set(v)`)만 노출하고, 전체 메서드 표는 API 레퍼런스(`02-source.md`, `03-state.md`) 링크에 맡깁니다.

---

### F11. `04-reacting.md`의 조각 스니펫 단절, `:Get()` 수동 호출의 무설명 전환, 장 제목과 학습 흐름의 괴리
- **파일**: [`docs/getting-started/04-reacting.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/04-reacting.md#L5-L92)
- **절 제목**: `# [시작하기] 04. 반응하기 — 이벤트` 및 `## 1. 버튼 달기`
- **인용** (`docs/getting-started/04-reacting.md:67`):
  > `count:Set(count:Get() + 1)`
- **사람이 읽기 어려운 이유**:
  - `[실측 / 파일에서 직접 읽음]` ① §1 코드 블록(54~70행)이 `luau skip` 조각으로 제시되어 `card`나 `card.Parent = screen` 맥락 없이 `TextButton` 블록만 떠 있습니다. ② 03장에서는 `:Get()`을 `:Compute` 콜백 안의 핸들(`c:Get()`)에서만 썼는데, 67행에서는 이벤트 콜백 안에서 원천 `count`에 직접 `count:Get()`을 호출합니다. 이에 대한 설명("`:Get()`은 파이프 밖에서도 현재 값을 동기적으로 한 번 읽을 때 쓴다")은 본문에 없습니다. ③ 제목은 "반응하기 — 이벤트"이지만 실제 내용은 `q.Elem` props 문자 키에 `Activated` 콜백을 적는 법뿐이며, 흔히 "반응(Reactivity)"에서 기대하는 사이드이펙트(`Observer`/`Effect`)는 `Tag/Attr`(05)·`Out`(06)·`Ref`(07)를 건너뛰어 08장에 배치되어 있습니다(91행).
  - `[추정 / 독자 관점 추론]` 독자 머릿속에서 "`Source`를 만드는 법(03) → 값 변화에 반응해 부수효과를 내는 법(일반적 반응형 흐름)"을 기대하고 04장을 열면 내용은 `TextButton` 이벤트 바인딩이고, `count:Get()`이 `:Compute` 밖에서도 안전하게 동작하는지(의존성 누수나 무한 루프가 없는지)에 대한 의문도 해소되지 않습니다.
- **구체적인 대안 구조 (제안)**:
  - §1 코드는 `card` 전체 문맥 안에 버튼이 들어간 실행 가능한 형태로 제공하고, `count:Get()` 아래에 한 문장("`:Get()`은 파이프 안뿐 아니라 이벤트 콜백 등 어디서나 현재 스냅샷을 읽을 수 있으며, 읽는 것만으로 구독이 걸리지는 않는다")을 추가합니다.
  - 04장 제목을 내용과 일치하도록 "버튼으로 값 바꾸기 — 이벤트"처럼 구체화하거나, 02~07장이 모두 `q.Elem`의 서로 다른 키/구성요소를 익히는 단계임을 장 도입부나 목차 묶음에서 명시해 `08. 관측하기`와의 역할 경계를 분명히 합니다.

---

### F12. `11-slot.md`에서 `Offset`의 사용 동기보다 앞선 장부 규칙 설명과 `:GetChildren()` 순서 반전
- **파일**: [`docs/getting-started/11-slot.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/11-slot.md#L115-L246)
- **절 제목**: `## 3. Offset과 Length — 내 구간이 어디서 시작하나` 및 `## 4. Slot 안에 Slot`
- **인용** (`docs/getting-started/11-slot.md:203`):
  > Roblox에서 자식의 순서는 물리적으로 재배치되지 않고 **장부(`Offset`/`Length`)로만** 관리되며, 화면에서의 순서는
- **사람이 읽기 어려운 이유**:
  - `[실측 / 파일에서 직접 읽음]` 이 장은 §3(115~159행)에서 `Offset`/`Length` 개념과 `Offset` 구독 콜백의 예외 금지 캐비엇(120행)을 먼저 가르치고, §4(162~206행)에서 2단 중첩 Slot(`outer` 안의 `innerA`/`innerB`) 부분합 전파를 다룬 뒤, **§4 끝(203행)에 가서야** "`host:GetChildren()`의 순서는 물리적으로 재배치되지 않는다"고 밝히고, **§5(209~225행)에 가서야** `Offset`이 왜 필요한지(`LayoutOrder`) 보여 줍니다. 게다가 바로 뒤 §6(245행)에서는 다시 `host:GetChildren()[2].Text`로 배열 인덱싱을 사용합니다.
  - `[추정 / 독자 관점 추론]` 독자는 §1~§4 동안 `#GetChildren()` 출력과 "구간", "앞에 들어간다"는 표현을 보며 Roblox 인스턴스 트리 순서가 실제로 유지된다고 믿고 따라가다 203행에서 전제를 뒤집어야 합니다. 또한 "왜 `Offset` 숫자를 신경 써야 하는지"를 §5까지 모르기 때문에 §3~§4의 부분합 계산과 비던짐(no-throw) 캐비엇을 목적 없이 외우게 됩니다.
- **구체적인 대안 구조 (제안)**:
  - **동기 → 규칙 → 중첩** 순으로 재배치합니다: ① §3 시작에 "Roblox 자식은 넣은 순서대로 쌓이므로 화면 순서(`LayoutOrder`)를 맞추려면 내 앞에 몇 개가 있는지 알아야 한다 → 그게 `Offset`"이라고 목적을 먼저 제시합니다. ② §1이나 §3 초반에 "`GetChildren()` 순서는 Slot 논리 순서와 다를 수 있다"를 먼저 못 박고, §6 245행처럼 `GetChildren()[2]`에 의존하는 단언을 제거합니다(예: `a.Parent == host` 또는 직접 만든 참조 확인). ③ 2단 중첩 `Slot-in-Slot`(§4)은 핵심 CRUD·`LayoutOrder` 뒤에 "고급: 중첩 Slot"으로 내리거나 14장(`:List`)과 나란히 둡니다.

---

### F13. 하나의 장(`11-slot.md`)에 전혀 다른 소유권 모델의 `State<Instance?>`와 `q.dispose`까지 합친 경계 불일치
- **파일**: [`docs/getting-started/11-slot.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/11-slot.md#L228-L284)
- **절 제목**: `## 6. 하나만 갈아 끼우기 — State를 자리에 놓기` (및 `## 7. 이 CRUD를 데이터가 대신해 준다면`)
- **인용** (`docs/getting-started/11-slot.md:262`):
  > `<strong>이 자리도 진짜 <code>Slot</code>인가요?</strong>`
- **사람이 읽기 어려운 이유**:
  - `[실측 / 파일에서 직접 읽음]` `11-slot.md`는 331줄에 달하며, §1~§5까지 `Slot` CRUD(소유 → 제거 시 **파괴**, `:Extract`로만 살림)와 `Offset`/`Length` 부분합 트리를 배운 직후, §6(228~269행)에서 **`Slot`이 아닌** `State<Instance?>`를 다룹니다(264행: "아닙니다. 이 자리는 자식 인스턴스를 놓을 때와 같은 규칙으로 처리됩니다"). §6은 소유권이 정반대여서 갈아 끼울 때 **파괴하지 않고 `Parent = nil`로 내리기만** 하며, 여기에 257~268행 두 문단 만에 `q.dispose`, `inst:Destroy()`와의 차이, 마운트 중인 원소를 `q.dispose`할 때의 `Quad0179` 에러, `cur:SetAndDispose`, `Offset` 미발행, 14장 `:Single` 예고까지 한꺼번에 들어갑니다. 이어지는 §7(273~284행)에서는 빈 `q.Slot {}`과 `q.Slot()`의 `:List` 상호배타 규칙이 추가됩니다.
  - `[추정 / 독자 관점 추론]` 한 장 안에서 "자동 파괴되는 `Slot`"과 "자동 파괴되지 않아 수동 `q.dispose`/`SetAndDispose`가 필요한 `State<Instance?>`"가 정면으로 충돌하는 규칙을 동시에 쥐어야 하고, 이 장 하나에서 스크립트 맥락이 4번(`-- 새 예시: 별도 스크립트`, 23·125·167·233행) 초기화되면서 개념 경계가 무너집니다.
- **구체적인 대안 구조 (제안)**:
  - 장 경계를 개념에 맞춰 둘로 나눕니다:
    1) **먼저 별도 짧은 장 ("동적 자식 하나 바꾸기 — `State<Instance?>`")**: `Slot`보다 사용 빈도가 높고 개념이 단순한 `State<Instance?>` + 해제/파괴(`Parent = nil` vs `q.dispose` vs `SetAndDispose`)만 독립 장으로 먼저 다룹니다.
    2) **`11. Slot` 본 장**: `q.Slot`의 구간 CRUD + 소유·파괴/`:Extract` + `Offset`/`Length` + `LayoutOrder`에 집중하고, `q.Slot {}` vs `q.Slot()` 상호배타 규칙은 실제로 `:List`를 쓰는 14장(`14-lists.md`)으로 넘깁니다.

---

### F14. 튜토리얼 전체에 비정형으로 산재된 `--!strict` 솔버 우회법과 미소개 타입(`StateData`, `SlotMarker`)
- **파일**: [`docs/getting-started/11-slot.md`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/11-slot.md#L46-L63) (및 [`218행`](file:///code/.local/state/qwreey-delegate/work/quad-f5f02a51-agy/docs-reader-1123/docs/getting-started/11-slot.md#L218))
- **절 제목**: `## 1. 자리 하나 잡아 두기` (및 `## 5. 전체에서 몇 번째인지가 필요할 때`)
- **인용** (`docs/getting-started/11-slot.md:60`):
  > `?`를 붙인 옵셔널 자리(`q.Slot<Instance>?`)는 신 솔버가 타입 인자를 검사하지 않습니다
- **사람이 읽기 어려운 이유**:
  - `[실측 / 파일에서 직접 읽음]` `04-reacting.md:44`에서는 이 튜토리얼 화면 코드가 `--!nonstrict` 모드라고 말하지만, 각 장 곳곳에 `--!strict` 및 Luau 신 솔버의 한계 우회법이 파편화되어 끼어듭니다: `00`장의 `Modifier<GuiObject>`/`ModifierInto<C>`, `02`장의 `const Frame = q.Elem "Frame"` 최적화, `03`·`04`장의 `: q.State<string>`, 그리고 `11`장에서는 `q.Slot<<Instance>>`, `Slot<unknown>`, `q.Slot<Instance>?`의 솔버 검사 누락 주의문과 `QuadTypes.SlotMarker<Instance>?`(49~61행), 218행 인라인 주석 속 `function(o: q.StateData<number>)`(이 지면에서 처음 등장하는 `q.StateData`)까지 등장합니다.
  - `[추정 / 독자 관점 추론]` 독자는 런타임 동작과 타입 체커의 구현 한계(제네릭 타입 인자 추론 실패, 옵셔널 제네릭 누락, 인라인 콜백 파라미터 주석 위치)를 장마다 새로운 타입 이름(`State`, `StateData`, `SlotMarker`, `ModifierInto`)과 함께 수시로 전환하며 읽어야 합니다.
- **구체적인 대안 구조 (제안)**:
  - 튜토리얼 본문 코드의 타이핑 기준을 하나로 통일합니다(예: `Getting Started` 본문은 순수 `--!nonstrict`로 두고 타입 어노테이션을 뺀다, 또는 반대로 `01-setup.md`에서 `--!strict` 규칙 3가지만 먼저 세팅하고 일관 적용한다).
  - 장마다 흩어진 솔버 한계 우회법(`State<T>`, `StateData<T>`, `SlotMarker<T>`, `ModifierInto<C>`)은 각 장 말미의 단일 링크("`--!strict`로 쓸 때")를 통해 `how-to/01-component-conventions.md` 또는 전용 "Strict 타입 가이드" 페이지 한 곳에서 표로 안내합니다.

---

## 2. 반복 원인을 설명하는 근본 원인 순위 (최대 6개)

| 순위 | 근본 원인 | 설명하는 진단 항목 |
|---|---|---|
| **1** | **방어적 완전성 우선과 내부 메커니즘의 조기 노출** | F3, F4, F6, F7, F10, F12 |
| **2** | **`--!nonstrict` 본문과 `--!strict` Luau 솔버 우회법의 비일관적 혼재** | F5, F8, F14 |
| **3** | **독자의 작업/개념 모델이 아닌 API 타입·심볼 기준의 장 경계 설계** | F11, F12, F13 |
| **4** | **동기("왜/언제 쓰나")보다 내부 원리·전체 시그니처를 먼저 놓는 역순 서술** | F4, F8, F9, F12 |
| **5** | **입문자 안내와 기여자·아키텍트 명세서의 단일 문서 공존** | F1, F2, F3 |
| **6** | **지속 예제(카운터)와 일회성 단발 스니펫(`-- 새 예시`, `skip`) 간 맥락 단절** | F9, F11, F12, F13 |

### 1위. 방어적 완전성 우선과 내부 메커니즘의 조기 노출 (Premature defensive completeness)
- **설명하는 항목**: F3, F4, F6, F7, F10, F12
- **진단 (`[추정 / 독자 관점 추론]` + `[실측]`)**: 문서는 입문자가 나중에 틀릴 수 있는 모든 예외와 내부 동작을 "첫 언급 시점에 정확히 다 알려 주려"는 경향이 강합니다. 그 결과 00장에서는 아직 설치 커맨드도 나오기 전에 6패키지 타깃 분기·`dev_dependency`·3.x 이관이 나오고(F3, F4), 02장에서는 12장에서야 쓰는 `q.None`/`Quad0023`/`q.dispose`와 `Quad0076` 힌트 반박이 나오며(F6, F7), 03장에서는 미학습 메서드 6개가 다이어그램에 포함되고(F10), 11장에서는 사용처가 나오기 전에 `Offset` 콜백 예외 금지 캐비엇이 나옵니다(F12). **핵심 멘탈 모델("무엇을 위해 쓰며 어떻게 동작하는가")을 먼저 잠근 뒤, 예외와 내부 원리는 실제로 그 경계에 부딪히는 장으로 지연시키는 단계적 공개(progressive disclosure)**가 필요합니다.

### 2위. `--!nonstrict` 본문과 `--!strict` Luau 솔버 우회법의 비일관적 혼재
- **설명하는 항목**: F5, F8, F14
- **진단 (`[실측]` + `[추정 / 독자 관점 추론]`)**: `04-reacting.md:44`는 화면 코드가 `--!nonstrict` 기준이라고 밝히지만, `00`장의 `Modifier<GuiObject>`/`ModifierInto<C>` 퀴즈(F5), `03`장에 설명 없이 나온 `: q.State<string>`과 `04`장의 지연 해명(F8), `11`장의 `q.Slot<<Instance>>`·`SlotMarker`·`q.StateData<number>`(F14)처럼 `--!strict`와 신 솔버의 한계 우회법이 불규칙하게 끼어듭니다. 입문자는 런타임 개념을 배우는 중에 매번 새 타입 문법과 타입체커 버그까지 함께 기억해야 합니다.

### 3위. 독자의 작업/개념 모델이 아닌 API 심볼 중심의 장 경계 설계
- **설명하는 항목**: F11, F12, F13
- **진단 (`[실측]` + `[추정 / 독자 관점 추론]`)**: 장 나누기가 "사용자가 UI를 구성할 때 거치는 사고 단위"가 아니라 라이브러리 API 단위(`Elem`, `Source/State`, 이벤트, `Tag/Attr`, `Out`, `Ref`, `Observer/Effect`, `Slot`)를 따릅니다. 그 결과 `04. 반응하기`는 제목과 달리 `Elem` 이벤트 하나만 다루고 실제 반응형 효과(`Observer`/`Effect`)는 4개 장 뒤(`08`)로 밀렸으며(F11), 반대로 `11. Slot`은 `Slot` CRUD + 부분합 트리(`Offset`/`Length`) + 전혀 다른 소유권의 `State<Instance?>` + `q.dispose`/`SetAndDispose`까지 한 장(331줄)에 뭉쳐져 개념 경계가 과부하 상태입니다(F12, F13).

### 4위. 동기("왜/언제 쓰나")보다 내부 원리·전체 시그니처를 먼저 놓는 역순 서술
- **설명하는 항목**: F4, F8, F9, F12
- **진단 (`[실측]` + `[추정 / 독자 관점 추론]`)**: 여러 절이 "사용자가 겪는 문제 → 해결책 → 내부 이유" 대신 "내부 규칙/전체 서명 → 코드 → 뒤늦은 목적 또는 반전" 순으로 흐릅니다. 00장 2단계의 타깃/링커 선설명(F4), 03장 `State` 정의 전 타입 사용 및 관찰 불가 게으름 설명(F8), 03장 미사용 `previous` 인자를 포함한 `(c, previous, s)` 선행(F9), 11장 `LayoutOrder` 동기 전에 나온 `Offset`·중첩 전파와 §4 말미의 `:GetChildren()` 순서 반전(F12)이 모두 같은 패턴입니다.

### 5위. 입문자 안내와 기여자·아키텍트 명세서의 단일 문서 공존
- **설명하는 항목**: F1, F2, F3
- **진단 (`[실측]` + `[추정 / 독자 관점 추론]`)**: 특히 진입점인 `docs/README.md`와 `00-installation.md`에서, 처음 쓰는 개발자가 따라갈 행동 안내와 문서 관리자/설계자를 위한 구성 명세·패키지 내부 메타데이터가 분리되지 않았습니다. `README.md`가 `Overview`를 `Getting Started` 앞에 두고 각 장의 편집 규약을 요약하며(F1, F2), `00`장이 `pesde install` 명령어 대신 저장소 폴더명 규칙·전이 의존성·3.x 이관 메모를 길게 싣는 현상(F3)이 여기서 비롯됩니다.

### 6위. 지속 예제(카운터)와 일회성 단발 스니펫(`-- 새 예시`, `skip`) 간 맥락 단절
- **설명하는 항목**: F9, F11, F12, F13
- **진단 (`[실측]` + `[추정 / 독자 관점 추론]`)**: `02-first-screen.md:10`은 17장까지 하나의 카운터를 키운다고 안내하지만, 읽은 범위 안에서도 `03`장 §3의 `both`(04장에서 삭제, F9), `04`장 §1의 `luau skip` 조각 코드(F11), `11`장 안의 4연속 `-- 새 예시: 별도 스크립트`와 취약한 `GetChildren()[2]` 확인(F12, F13)처럼 맥락이 자주 끊어집니다. 독자가 매 절마다 새로운 변수 이름(`box`, `panel`, `host` 2종)과 임시 트리를 머릿속에 새로 구축해야 하므로 코드 양 이상의 피로가 누적됩니다.
