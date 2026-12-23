---
format: 1
title: 지금 할 일
description: "지금 사용자 몫으로 남은 일과 그 소스 — 사이트 배포, 아이콘 팩, table-sim 후속, Spread Split, devui compact·도킹; 열린 질문·사람 손 일·계획서 결정의 소스"
keywords: [todo, 할 일, 지금 상태, open items]
kind: guide
status: active
---

# 지금 할 일 (우선순위순)

루트 `CLAUDE.md`가 `@import` 하는 파일. 해소된 항목은 그 자리에서 지우고, 개수·목록은 적지 말고 소스를 가리킨다. 끝난 일의 경위는
`session-summary.md`와 원장이 소스다(2026-11-23 정리 전 전문은 `archive/todos-2026-11-23.md`). 이번 세션의 계획은 desk(`plan/now.md`).

## 사용자 몫

- 문서 사이트 배포는 **보류** — 사람이 읽기 편한 문서로 다듬기 전에는 올리지 않는다(사용자: *"사람이 보기 편한 문서로 다듬기 전에는 당장은 올리지 말고 대기"* — 다른 회사원이 읽기 힘들다고 함: 사람이 쓴 것 같지 않은 서술, 어색한 퀴즈, 맥락 단위 크기·분절). 다듬는 방법은 desk 결정.
- 문서 게시 전에 다시 읽을 것(사용자: *"나중 할 일로 두고 문서 퍼블리시 전에 보자"*) — 2026-12-21에 새로 쓴 시작하기 10장 2절(Spread, 2-1 순서, 2-2 겹칠 때와 맺는 문장, 장 제목)·12장 5절·04장 2절(`q.OnEvent`), 그리고 접힌 코드 블록의 모양(애매했던 곳: 06장 2절, 14장 4절, 15장 4절, 18장 2절). 2026-12-23에 조각을 접힌 전체 블록으로 바꾼 곳도 같이 본다 — 04장 2절, 06장 2-1·2-2절, 07장 2절, 08장 2-1·2-2·2-3절, 09장 3절, 12장 3·5절, 15장 2절, 18장 1·1-1절. 같은 날 탭을 풀거나 줄인 12장 1·2절과 17장 3절, 14~18장 Counter의 `Children` 한 줄, 06장 2-2절의 `clip`, 22장의 "값을 넘기는 네 가지" 표도.
- 아이콘 팩 결정 — `research/icon-pack-plan.md`.
- table-sim 리뷰 후속 — `feedback/table-sim-2026-10-16.md`.
- round15 코드 품질 후보의 남은 것 — `qa-request/code-quality-review-round15.md` §7.
- `q.Spread`와 `Split`의 관계(보류) — `research/component-flatten-sugar-plan.md` 5절.
- devui 라벨 없는 compact(U10) — `audit/naming/devui-2026-10-20/README.md`; 파생 Style 대신 base 토큰 후보 — `research/design-token-plan.md`.
- devui 도킹 — `research/devui-docking-plan.md` 8절 끝 문단.
- devui 칸 분할(`Split`·`Pane`)의 남은 모양 결정과 2단계, devplorer 요청 중 남은 것(끌기 끝 알림 등), 킷 게시 — `feedback/devplorer-2026-12-01.md` "남은 것" 절.
- 열린 질문 전체는 `question.md`, 사람 손 일은 `HUMAN_TODO.md` 미해소 절, 계획서마다 걸린 결정은 `research/README.md` 표의 우선순위 칸.

## 백로그

- 레퍼런스는 전 쪽을 규칙(`rules/docs-reference.md`)의 모양으로 옮겼다. 남은 것: Studio에서 재 볼 것, 확장 쪽의 "만드는 법"을 따로 뗄지(사용자 결정), 스로틀·디바운스 실전 레시피 장 — `audit/docs-readability-2026-12-21/README.md` "레퍼런스를 옮기며 모은 것" 절.
- Quadnomicon 정독 노트(사용자가 읽으며 남긴 것, 처리 전) — `audit/docs-readability-2026-12-21/README.md` "Quadnomicon 정독 노트" 절.

- Gemini 정독의 남은 지적(02장 `UICorner`, 번역투 문장, 되묻는 퀴즈, "모아 보면" 반복 등) — `audit/docs-readability-2026-12-21/README.md` "남은 것" 절.

- 문서 플레이그라운드 — 계획은 `research/playground-plan.md`(별도 레포에서 빌드해 별도 주소에 올리고 iframe으로 끼움 — 사용자 결정, 착수 전). 실측은 `audit/rur-probe-2026-12-21/REPORT.md`(앞선 것은 `audit/rur-probe-2026-11-23/REPORT.md`). 별도 레포를 만들고 주소를 여는 것은 사용자 몫.
- 공개 타입의 호버 문서 주석(4.1.1에 실을 것, 급하지 않음)과 `q.Elem ""` 클래스 자동 완성이 느린 것 재기 — `research/hover-docs-plan.md`.
- 착수 전 백로그(`quad-mock`·`quad-debug`·`fastscroll`·`spring`·렌더 스텝 op 등)는 루트 `ROADMAP.md` 백로그 절.
- 문서 include 도구(`doc-include.py`, 가칭) — `research/doc-include-plan.md`, 구현 착수 전.
- `doc-check.py`의 `#` 헤딩 절 인용 검사는 부분문자열이라 느슨하다(짧은 인용이 무관한 헤딩에 걸려 통과) — 실제 오매칭이 없어 일부러 안 고쳤다. 물리면 좁힌다(길이 하한, 후보 둘 이상이면 WARN).
- 감사자(`quad-doc-auditor`) 정의 파일이 언제 반영되는지는 모른다 — 정의를 고쳐도 반영됐다고 가정하지 말고, 중요하면 마커 문구로 확인한다(`agents/quad-doc-auditor.md` 상단 배너). `tools:` 필드도 그대로 반영되지 않아 읽기 전용은 프롬프트 규약으로 지킨다.
