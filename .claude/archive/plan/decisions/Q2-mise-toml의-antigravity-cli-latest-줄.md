---
format: 1
title: mise.toml의 `antigravity-cli = "latest"` 줄 — 직접 넣으신 건가요, 유지할까요?
description: mise.toml의 `antigravity-cli = "latest"` 줄 — 직접 넣으신 건가요, 유지할까요? 답 a) 빼기(전역/하네스 쪽에서 설치)
status: archived; answered a) 빼기(전역/하네스 쪽에서 설치)
id: Q2
urgency: soon
blocks: 하네스 변경 커밋
recommended: a
created: 2026-11-19T07:15:39.384Z
answered: 2026-11-19T07:23:11.446Z
answer: a
---

# Q2. mise.toml의 `antigravity-cli = "latest"` 줄 — 직접 넣으신 건가요, 유지할까요?

## 맥락

- 인계 문서도 출처를 확인하지 못했다고 적었다.
- agy 위임(qwreey-delegate)에 필요한 도구로 보이지만, quad 레포의 mise 핀은 지금까지 빌드·검사 도구만 쥐었고 버전도 전부 고정이었다(`latest`는 이 줄뿐).
- 하네스 변경 셋(settings `enabledPlugins`, `coderag.toml`, `.gitignore` `.coderag/`)은 `coderag adapt --dry-run`이 "nothing to change"로 맞는 것을 확인했다.

## 선택지

- a) 빼기(전역/하네스 쪽에서 설치)
  레포 핀은 quad 빌드 도구만
- b) 유지하되 버전 고정
  위임을 레포 안에서 재현 가능하게
- c) 그대로 유지
  출처가 사용자

**권장 a) 빼기(전역/하네스 쪽에서 설치)**
위임 도구는 하네스 몫이고, latest 핀은 test.sh 재현성과 안 맞는다.

## 답

a
