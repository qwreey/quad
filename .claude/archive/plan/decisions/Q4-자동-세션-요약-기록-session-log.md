---
format: 1
title: 자동 세션 요약 기록(session-log)을 어디에 둘까?
description: 자동 세션 요약 기록(session-log)을 어디에 둘까? 답 c) .claude/session/에 합침
status: archived; answered c) .claude/session/에 합침
id: Q4
urgency: later
recommended: a
created: 2026-11-19T07:15:50.315Z
answered: 2026-11-19T07:23:11.446Z
answer: c
---

# Q4. 자동 세션 요약 기록(session-log)을 어디에 둘까?

## 맥락

- 하네스 훅이 레포 밖에 5건 쌓였다고 경고한다(가장 오래된 것 2026-11-10).
- 이 레포엔 이미 손으로 쓰는 `.claude/session/YYYY-MM-DD-NN-slug.md`(결정 원문)가 있다. 자동 요약은 성격이 달라(출처 검사 ⚠ 표시가 섞임) 같은 폴더에 섞으면 grep 감사가 흐려질 수 있다.

## 선택지

- a) 레포 밖 보관만(--archive-only)
  수기 session/이 정본, 자동 요약은 recall 검색용
- b) .claude/sessions/ (자동 전용 폴더)
  레포에서 같이 보되 수기와 분리
- c) .claude/session/에 합침
  한 곳

**권장 a) 레포 밖 보관만(--archive-only)**
수기 세션 기록 규약(conventions 2026-08-19)이 이미 있고, 검증 안 된 요약이 라이브 문서처럼 읽히는 것을 피한다.

## 코멘트

- 2026-11-19T07:23:02.140Z user: 작은 에이전트에 전담 시켜 정리하도록 하자. 프론트메터와 같이 정리하여 이제 메인이 정리 하는데 토큰을 사용하여 컨텍스트를 낭비하지 않아도 돼. 이 방법을 정본으로 지금 맞춰두는게 기술적으로 부채가 안 생겨서 싸.
- 2026-11-19T07:23:23.896Z agent: 좋습니다. session-log 홈을 .claude/session/으로 두고, 들여오기·프론트매터 정리는 작은 에이전트(sonnet — 출처 ⚠ 항목 판정이 있어 haiku보다 한 단계 위)가 전담하게 하겠습니다. conventions의 "세션 원문은 메인이 반드시 남긴다"(2026-08-19) 항목을 이 방식으로 바꿔 정본으로 맞춥니다.

## 답

c
