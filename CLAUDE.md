# CLAUDE.md

Roblox 엔진용 DOMless UI 렌더러 **quad**(v2 재작성) — 개별 프로덕트가 아니라 라이브러리로서의 코드 퀄리티와 지속 가능성이 목표다.
4.0.0 게시됨. 지금 할 일은 `.claude/todos.md`와 desk(`.claude/plan/now.md`), 백로그는 루트 `ROADMAP.md`.

**이 파일에 내용을 직접 쌓지 말 것** — 짧은 진입점으로 유지한다. 매 세션 필요한 규약은 `.claude/conventions.md`, 특정 파일에만
쓰이는 규칙은 `.claude/rules/`, 작업 절차는 `.claude/skills/`, 그 밖은 아래 표의 온디맨드 문서로.

## 항상 로드되는 컨텍스트

관례와 작업 방식 @.claude/conventions.md

프로젝트 컨텍스트 @.claude/project-context.md

지금 할 일 @.claude/todos.md

## 온디맨드 자료 (자동 로드 안 됨 — 필요할 때 직접 열 것)

기록을 찾을 땐 grep보다 먼저 `coderag search --layer project <낱말>`(또는 haiku 에이전트 `coderag:doc-locator`) — 경로와 줄 범위를 준다.

| 무엇이 궁금할 때 | 어디를 볼 것 |
|---|---|
| **지금 유효한 설계** — 어떤 결정이 확정돼 있는가 | `.claude/base/` (먼저 `.claude/base/architecture.md`) |
| 문서 전체 색인 — 어느 파일이 뭘 다루는가 | `.claude/README.md`(폴더 한 줄씩) → 각 폴더의 `README.md`(파일 색인) |
| 사용자가 답해야 할 열린 질문 | desk(`.claude/plan/`), `.claude/question.md` |
| 리뷰 원장 · 외부 모델 감사 진입점 | `.claude/qa-request/README.md` · `.claude/qa-request/external-review-entry.md` |
| 구현 순서 / 백로그 | 루트 `ROADMAP.md` |
| 사람만 할 수 있는 일 | 루트 `HUMAN_TODO.md` |
| **어떤 결정이 왜 그렇게 됐나 / 전에 뒤집힌 적 있나** | `.claude/session-summary.md`(세션별 요약 색인, import 안 함) |
| 그 결정의 논쟁 과정 원문 | `.claude/session/YYYY-MM-DD-NN-slug.md` |
| 뒤집히거나 기각된 설계, 끝난 구간의 원문 | `.claude/archive/` |

**충돌 시 우선순위**: `.claude/base/` > 상시 문서의 요약이나 `session-summary.md`(과거 시점 서술이라 최근 결정이 안 반영돼 있을 수 있음).
