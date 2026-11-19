---
format: 1
title: 레포에 남은 하네스 중복(heavy-proc-guard 훅, delegate-agy 스킬, conventions 해당 항목)을 걷어낼까?
description: 레포에 남은 하네스 중복(heavy-proc-guard 훅, delegate-agy 스킬, conventions 해당 항목)을 걷어낼까? 답 a) 걷어내고 conventions는 포인터로
status: archived; answered a) 걷어내고 conventions는 포인터로
id: Q1
urgency: soon
blocks: 마이그레이션 커밋
recommended: a
created: 2026-11-19T07:15:33.973Z
answered: 2026-11-19T07:23:11.446Z
answer: a
---

# Q1. 레포에 남은 하네스 중복(heavy-proc-guard 훅, delegate-agy 스킬, conventions 해당 항목)을 걷어낼까?

## 맥락

- `.claude/hooks/heavy-proc-guard.py`(82줄)가 `.claude/settings.json` PreToolUse에 걸려 있고, 같은 이름의 플러그인판(qwreey-proc-guard, 159줄 — 세그먼트 단위 판정·heredoc 제외 등 더 정교)도 지금 켜져 있다. 같은 명령을 두 번 검사하는 상태.
- `.claude/skills/delegate-agy`는 플러그인 `qwreey-delegate:delegate`(agy·codex, scripts·templates 포함)로 넘어갔다.
- conventions.md의 "`choom -n 1000`" 항목·"`delegate-agy`로" 항목은 본문 대신 플러그인을 가리키는 한 줄로 줄일 수 있다. 메모리 보강 다섯 규칙(예산·분절 등)은 quad 고유 판단이 섞여 있어 남길지 따로 본다.

## 선택지

- a) 걷어내고 conventions는 포인터로
  이중 검사·이중 정본 제거, 플러그인이 더 최신
- b) 훅만 걷고 스킬·conventions는 유지
  quad 고유 위임 절차를 레포에 남김
- c) 그대로 둠
  플러그인이 꺼진 환경(다른 기여자) 대비

**권장 a) 걷어내고 conventions는 포인터로**
플러그인판이 상위호환이고, 같은 규칙의 사본 두 개는 결국 갈라진다. 다른 기여자는 choom 훅이 없어도 문제없다(그 훅은 이 컨테이너 사정).

## 답

a
