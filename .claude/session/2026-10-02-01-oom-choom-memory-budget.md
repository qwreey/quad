---
format: 1
title: "세션 기록 — 컨테이너 OOM 사고 뒤 choom 훅과 메모리 예산 규칙"
description: "cgroup OOM으로 Claude가 죽은 사고 뒤 heavy-proc-guard 훅(choom·prlimit)과 메모리 예산 규칙을 넣고 메모리 한도·스왑을 재설정한 스냅샷"
keywords: ["heavy-proc-guard.py", "choom", "prlimit", "memory.swap.max", "conventions.md", "agy-delegate.sh", "oom_score_adj", "--memory-swap"]
kind: session
last_verified: 2026-11-10
session_id: b68ec805-a4e3-4260-87e0-951da51f9359
project: quad
project_root: ~/Projects/quad
source_transcript: ~/.claude/projects/-code-Projects-quad/b68ec805-a4e3-4260-87e0-951da51f9359.jsonl
summarizer: haiku
verify: {items: 45, num_missing: 0, quote_bad: 0, cite_off: 0, cite_bad: 0, dropped: 0}
---

> 세션 b68ec805 기록 · 기간 2026-10-02 17:13 ~ 2026-10-02 17:32 · 원본 트랜스크립트 ~/.claude/projects/-code-Projects-quad/b68ec805-a4e3-4260-87e0-951da51f9359.jsonl
> 그 시점의 스냅샷이라 지금과 다를 수 있다. 결정이나 사실에 기대기 전에 현재 파일과 git log 로 확인한다.

# 세션 b68ec805

## 2026-10-02 17:13–17:32 · backfill
id: b68ec805-1 · summary: 컨테이너 cgroup OOM으로 Claude가 죽은 사고 후 choom·prlimit 훅과 메모리 예산 규칙을 추가하고 메모리 한도·스왑을 재설정함 · note: L5–L236

### 요약
컨테이너 cgroup OOM으로 Claude 프로세스가 죽은 사고를 계기로, 무거운 벤치·퍼저 실행을 `choom`으로 OOM 희생자 1순위로 띄우게 하는 PreToolUse 훅과 conventions.md 규칙을 커밋했다 (L120, L136, L186). 이후 사용자가 메모리 한도를 16 GiB로 올리고 `--memory-swap=20g`으로 스왑을 4 GiB로 설정해, 벤치 예산 규칙과 conventions의 스왑 문장을 맞췄다 (L155, L209, L224). agy 위임 스크립트에도 choom이 적용됐다 (4cc7c596) (L152).

### 사용자 지시와 정정
- "이걸 봐봐" (L5) — 원본 OOM 사고 내용 공유
- "제한을 16기가 까지 상향시켰어. 필요한 경우 확인해줘." (L155) — 메모리 한도 상향 확인 요청
- "분절해서 돌리거나 하는 방법을 택해야 할 수도 있다고 봐" (L155) — 벤치 서브에이전트 분절 실행 제안
- "한번 메인 에이전트랑 상의해볼래?" (L155) — quad-aa와 상의 요청
- "스왑은 의도에 없었어." (L200) — 스왑 0 상태를 정정
- "스왑 지정 완료. memory-swap 값이 이제 20g 로 설정되었어" (L209) — 사용자가 스왑 설정 변경
- "quad-aa한테도 짧게만 건네줘" (L226) — 스왑 정정 공유 요청

### 결정
- 훅은 이 프로젝트에만 걸고, prlimit --data 기본 한도는 3 GiB로 에이전트가 정함 (L139)
- 훅은 git/gh 명령과 agy-delegate.sh 호출을 검사하지 않음, 에이전트 판단 (L139)
- 세션에서는 명령 앞에 `choom -n 1000 -p $$;`를 붙이는 방식도 안내에 넣음, Bash 도구가 호출마다 새 셸을 띄우기 때문 (L139)
- 메모리 예산 = min(3 GiB, (memory.max − memory.current)/2), 시나리오·N 단위 프로세스 분리, 넘으면 멈추고 보고, N 몰래 줄이기 금지 — 메인 세션과 quad-aa 합의 후 반영 (L169, L182, L194)
- ulimit -v는 예산 근거에서 제외하고, 스왑은 예산에 넣지 않음 (L169, L194, L224)
- 스왑 0의 원인은 Docker `--memory-swap`이 메모리와 스왑의 합계라서였음 (L207); 사용자가 20g로 설정해 스왑 4 GiB가 됨 (L209, L224)
- 에이전트 proposal이 아닌 사용자 승인 없음: 훅을 전역으로 확장하는 안은 사용자 답을 기다림 (L139)

### 바뀐 파일과 커밋
- .claude/hooks/heavy-proc-guard.py — 신규 작성 및 수정 (L77, L86, L95)
- .claude/settings.json — 프로젝트 훅 등록 (L108)
- .claude/conventions.md — choom 규칙(L113), 예산·분절 규칙 보강 (L182), 스왑 문장 정정 (L221, L224)
- 7adbdbfb "tooling: heavy-proc-guard — 벤치·퍼저 실행을 choom으로 OOM 1순위 희생자로 강제하는 PreToolUse 훅" (L120, L136)
- fe326dbb "conventions: 메모리 큰 실행의 예산·분절 규칙 다섯 + 서브에이전트 프롬프트 블록" (L186, L194)
- .claude/research/perf-measurement-plan.md — 규칙 가리키는 포인터 한 줄 (L182, L198)
- 5241faf6 — conventions.md 스왑 문장 정정 (L221, L224, L229)
- 4cc7c596 — .claude/tools/agy-delegate.sh에 choom 적용 (peer 보고는 101행, 레포 확인은 103행) (L143, L152)
- .claude/qa-request/post-implementation-review-round14.md — 건드리지 않음 (L136, L139)

### 실측 수치
- memory.max 12 GiB, memory.current 약 8.7 GiB, memory.swap.max 4 GiB, memory.oom.group 0 (L41, L48)
- CapEff: a80c65fb, bit 24 꺼짐 (L5)
- oom_score_adj 양수 상향: 666 → 1332 (L5)
- 자식 프로세스 OOM 점수 1332, claude 669 (L139)
- memory.max 17179869184 (16 GiB), memory.swap.max 0 (L207)
- memory.max 16 GiB 상향 후 사용량 약 8.5 GiB, 여유 약 7.5 GiB (L165, L224)
- claude 세션 각 0.4~0.55 GiB, luau-lsp 셋 각 약 0.57 GiB (L165)
- OOM 누적 5회, 실제 프로세스 kill 3회 (L165)
- 호스트 스왑 7 GiB (free 기준) (L207)
- 훅 판정 시험: 16개 중 1건 불일치 후 수정 (L94, L96); 19개 시험 모두 예상대로 (L139)
- 스왑 memory.swap.max 4 GiB (--memory-swap=20g) (L224)
- 예산 고정 상한 3 GiB (L139, L194)

### 실패한 시도
- oom_score_adj 음수로 낮추기: Permission denied, CAP_SYS_RESOURCE 없음 (L5)
- /sys/fs/cgroup 쓰기: read-only라 하위 cgroup 생성 불가 (L5)
- 메모리 16 GiB 상향 후 스왑 0: `--memory-swap`을 메모리와 같은 값으로 둬서 스왑이 0이 됨 (L203, L207)
- 훅이 `timeout -s KILL` 꼴 명령을 잘못 판정: 수정 후 재시험 (L94, L96)

### 미해결과 다음 단계
- 훅은 이름에 bench·fuzz 같은 단어가 없는 무거운 실행을 놓침, 그런 경우는 손으로 choom 감싸기 필요 (L139, L152)
- `./scripts/test.sh`는 훅에 걸리지 않고, luau-lsp 신 솔버 패스가 가장 큰 메모리 축일 것이라는 추정은 미실측 (peer-session) (L169)
- P1~P6 벤치는 아직 착수 전이고, 실제 메모리 수치는 Studio 실기기에서 재야 함. 컨테이너 실측 없음 (L169, L198)
- 3 GiB 고정 상한은 에이전트가 정한 값이며 사용자 확인 없음 (L139, L194)
- 호스트 스왑 7 GiB 대비 실효 스왑 상한 확인 필요 (L207, L224)
- 훅을 전역 `/code/.claude/settings.json`으로 확장할지 사용자 답 대기 (L139)
