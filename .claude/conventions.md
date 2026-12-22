---
format: 1
title: 관례와 작업 방식
description: "quad 작업 규약의 상시 핵심 - 설계 원칙 둘, 위임·결정 규칙, 게이트 판정, 커밋·SAFETY; 문서 표기·주석·에러 번호·스니펫·검사 절차는 .claude/rules, 핸드오버·릴리즈·메모리 큰 실행은 .claude/skills"
keywords: [작업 규약, working rules, agent conventions, 상시 로드, rules, skills]
kind: guide
status: active
---

# 관례와 작업 방식

루트 `CLAUDE.md`가 `@import` 하므로 매 세션 로드된다 — 매 세션 필요한 것만 둔다. 특정 파일을 다룰 때만 필요한 규칙은
`.claude/rules/`(그 경로를 열 때 자동으로 실린다), 특정 작업의 절차는 `.claude/skills/`, 각 규칙이 생긴 경위와 사용자 인용은
2026-11-23 분리 전 전문 `archive/conventions-2026-11-23.md`에 있다(coderag로 찾는다: `coderag search --layer project <낱말>`).

| 무엇을 할 때 | 어디 |
|---|---|
| `.claude/`·`docs/` 문서를 쓰거나 인용할 때 | `rules/docs-notation.md` |
| `.luau` 주석 · raise 자리 | `rules/source-comments.md` · `rules/error-codes.md` |
| `docs/`의 luau 블록 | `rules/doc-snippets.md` |
| `docs/reference/` 쪽을 쓰거나 고칠 때 | `rules/docs-reference.md` |
| test.sh·pesde·솔버·Studio 실측 절차 | `rules/test-gates.md` |
| 세션 기록 들여오기 | `rules/session-records.md` |
| 문서 사이트(`docs/site`) dev·build·mermaid | `rules/docs-site.md` |
| 핸드오버·감사 루프·`/code-review` | 스킬 `quad-handover-audit` |
| CHANGELOG·버전 bump·태그·게시 | 스킬 `quad-release` |
| 벤치·퍼저·대량 프로브(메모리 큰 실행) | 스킬 `quad-heavy-runs` |

## 언어/모델 관례

- 사용자는 한국어 사용자다. 사용자가 보거나 검토하는 것(답, plan, 문항)은 한국어로, 코드 주석은 영어로 쓴다.
- 결정 요청은 주제별 산문으로, 메인 의견과 재료를 함께 — 기호·약호·`H-nnn` 나열로 압축하지 않는다. 품질 제안은 항목마다 문항 하나.
- 모델: 읽기 전용 조회는 haiku, 쓰거나 판정·측정하는 위임은 sonnet 이상(일의 크기에 맞춰), 감사자(`quad-doc-auditor`)는 sonnet.
  반영·설계 대화는 메인이 낮추지 않고 한다(메인 opus 5.5, effort 하한 high). 비용 절감을 토큰 단가 비율로 적지 않는다 — 이 레포를 지배하는 캐시 읽기는 모델 간 격차가 가장 작다.

## 설계 원칙

### 구조는 관측된 문제에만

- **⭐ 드문 오용이나 가상의 미래 요구까지 방어/최적화하려고 구조를 복잡하게 만들지 않는다.** 실제로 관측된 문제(실측된 병목, 실제로
  밟은 함정)에만 구조(메커니즘·필드·경로)를 쓴다. 입구 한 줄 검사처럼 넣는 비용이 압도적으로 싼 코드 품질 개선은 예외로 고려한다.

### 하나가 두 일을 하지 않는가 — 본문 공유 금지

- **⭐ 하나의 무언가가 두 일을 하고 있지 않은지 유의한다 — 이질적인 타입끼리 구현 본문을 공유하지 않는다.** 한 필드가 다른 목적의
  값을 같이 쥐거나(`offsetCacheValidUpTo`/`offsetSetUpTo`가 갈라진 사례), 두 타입이 한 본문을 쓰다 콜론 위임이 엉뚱한 오버라이드로
  가는 결함이 실제로 났다. 공유해도 되는 건 데이터(레지스트리)와 순수 술어이고, 타입별 후처리가 붙는 본문은 각자 가진다. 위 원칙과
  짝 — "구조를 늘리지 않는다"가 "본문을 억지로 합친다"로 읽히면 안 된다.

## 작업 방식

### 결정과 위임

- **새 필드·인자·이름·메커니즘·확정 역전은 사용자 결정이다.** 리뷰·서브에이전트·메인 자신이 낸 것도 발견일 뿐이다 — 반영 전에 그 책임의
  현재 소유자와 과거 기각 여부를 grep하고(`base/`의 "안 만들기로 한 것"류, `archive/`), 새 개념이면 문항으로 올린다. 기존 사용자 인용
  옆에 새 메커니즘을 붙이지 않는다.
- 크리티컬한 설계 결정은 구현으로 밀어붙이지 말고 계획을 `research/`에 남기고 묻는다(`question.md` 또는 desk).
- 사용자 발언을 근거로 적을 땐 결론만이 아니라 논거를 짧게 인용하고, 원칙을 세우는 발언이면 그 자리에서 이 문서나 `base/`에 명문화한다.
- 소스를 많이 읽는 리서치·서로 독립인 조각은 서브에이전트로(같은 파일을 동시에 고치는 에이전트는 병렬로 띄우지 않는다). 문서 추론형
  설계·정합성 검토는 쪼개지 않고 단일 맥락으로 한다 — 팬아웃은 근거가 코드 실행인 조각에만.
- 다른 모델 계열(Gemini·codex)의 시각은 하네스 스킬 `qwreey-delegate:delegate`로, 격리 worktree에서; 결과는 발견이지 결정이 아니다.
- 백그라운드 에이전트의 종료는 하네스 알림(`status: completed`)이 정한다 — 본문의 "나중에 보내겠다"는 미완 보고다. 의심되면
  `ListAgents`. 위임 지시문엔 "마지막 메시지 하나에 최종 목록 전부, 미완은 '미완'"을 넣는다. 도는 리뷰·에이전트를 묻지 않고 멈추지 않는다.
- 작업이 일단락되면 자기 문서화한다(`base/`로 승격, 문서 갱신, 색인 레이어 갱신). 세션 기록은 자동 요약이 정본이다 — session-log가 들여올 기록을 알리면 작은 sonnet 에이전트에 들여오기·이름·프론트매터를 맡긴다(절차 `rules/session-records.md`).

### 게이트와 커밋

- **`./scripts/test.sh`의 판정은 exit code다** — "ALL PASS" 줄을 세지 않는다. 보고는 "test.sh exit 0". 킷은 `kits/<킷>/test/run.sh`.
- 문서를 바꾸면 커밋 전에 `python3 .claude/tools/doc-check.py` ERROR 0. 확정 결정을 뒤집거나 문서를 쪼갠 뒤, 핸드오버·큰 문서 커밋
  전에는 스킬 `quad-handover-audit`.
- 공개 표면·동작이 바뀌는 커밋은 같은 커밋에서 `CHANGELOG.md` `[Unreleased]`에 한 줄(킷은 각 킷의 CHANGELOG) — 절차는 스킬 `quad-release`.
- `.luau` 포맷은 저장소 루트에서 `mise exec -- stylua .`(설정 `stylua.toml`, 제외 `.styluaignore`, test.sh가 `--check`로 막는다) — 하위 폴더에서 돌리면 설정을 못 찾아 `f<<T>>`가 시프트로 바뀐다.
- `git commit`은 메인이 diff를 보고 직접 한다. `git stash`/`checkout`/`restore`/`reset`은 쓰지 않는다(서브에이전트 지시문에도 적는다).
  커밋 트레일러는 하네스가 주는 줄을 그대로 둔다.
- 이 문서·`project-context.md`·`todos.md`를 고친 세션은 그 세션 컨텍스트에 반영되지 않는다 — 고친 뒤엔 파일을 직접 읽고 따른다.

### 환경

- **`SAFETY.md`를 지킨다** — 외부 git 호스팅 push 규칙과 Studio 계정 제한. quad-test 플레이스(Studio)는 사람이 관리하지 않고 다른 세션도
  만지지 않아 이 레포 세션 몫이다 — 프로브 정리·실측·킷 사본 갱신을 묻지 않고 해도 된다(사용자: *"사실상 온전히 네 것이라 정리를 직접 하더라도 무방함"*). Studio는 잘 죽는다: 죽으면 살리려고 위험한 명령을 반복하지
  말고 MCP 없이 할 수 있는 일을 하거나 기다린다. 연결 방법은 `HUMAN_TODO.md` 1번(사용자가 Studio 베타 기능을 켜야 함).
- 메모리 큰 실행(벤치·퍼저·대량 프로브)은 스킬 `quad-heavy-runs`(choom·메모리 예산). 강제 장치는 하네스 qwreey-proc-guard 훅.
