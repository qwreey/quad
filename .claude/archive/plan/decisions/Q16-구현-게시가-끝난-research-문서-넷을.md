---
format: 1
title: 구현·게시가 끝난 research 문서 넷을 archive로 닫을까?
description: 구현·게시가 끝난 research 문서 넷을 archive로 닫을까? 답 a) 넷 다 닫기
status: archived; answered a) 넷 다 닫기
id: Q16
urgency: later
recommended: a
created: 2026-11-23T04:04:00.573Z
answered: 2026-11-23T04:06:14.284Z
answer: a
---

# Q16. 구현·게시가 끝난 research 문서 넷을 archive로 닫을까?

## 맥락

- `archive/surveys/2026-09-30-declaration-surface-plan.md`, `archive/surveys/2026-10-16-declaration-naming-table.md` — 3.4.0에서 구현, 지금 설계는 `base/surface-plan.md`가 소스. 문서 머리에 "결정 과정의 원문으로 남는다"고 적혀 있음.
- `archive/surveys/2026-10-20-release-3.4.0-plan.md`, `archive/surveys/2026-10-22-release-4.0.0-plan.md` — 두 릴리즈 모두 게시 끝.
- 닫으면: 상태 줄 `landed in base/surface-plan.md`(앞 둘) / `archived`(뒤 둘), `archive/research/`로 옮기고 인용 경로를 고친다. coderag 기본 검색에서는 빠지고 `--layer`·archive 검색으로만 나온다.
- 남기면: research에 "착수 전 논의"가 아닌 것이 섞여 있는 채로 둔다.

## 선택지

- a) 넷 다 닫기
  research가 '아직 정할 것'만 담게 됨
- b) 릴리즈 계획 둘만 닫기
  Declaration 둘은 이름 토론 원문이라 자주 인용됨
- c) 그대로

**권장 a) 넷 다 닫기**
원문은 archive에서도 그대로 인용되고, 지금 유효한 쪽(base)과 헷갈릴 일이 줄어든다.

## 답

a
