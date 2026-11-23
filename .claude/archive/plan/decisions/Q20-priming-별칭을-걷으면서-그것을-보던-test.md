---
format: 1
title: priming 별칭을 걷으면서 그것을 보던 test.sh 게이트도 같이 지울까?
description: priming 별칭을 걷으면서 그것을 보던 test.sh 게이트도 같이 지울까? 답 a) 게이트도 지우기
status: archived; answered a) 게이트도 지우기
id: Q20
urgency: later
blocks: S5 브랜치 병합(Studio 확인과 함께)
recommended: a
created: 2026-11-23T04:42:49.250Z
answered: 2026-11-23T04:49:36.130Z
answer: a
---

# Q20. priming 별칭을 걷으면서 그것을 보던 test.sh 게이트도 같이 지울까?

## 맥락

- S5 재측정: `type-version-check`의 priming 별칭 `_Prime`은 luau-lsp 1.70.1·luau-analyze 0.734에서 없어도 틀린 버전 패턴 진단이 뜬다. 1.69.0에서만 필요했다(그 버전에만 있던 플래그 탓, Studio 동기값은 꺼짐).
- 걷는 브랜치는 `scripts/type-surface-check.py`의 priming 게이트(`check_priming` — "자기 모듈에서 인스턴스화하지 않는 export type function이 있으면 실패")도 같이 지웠다. 별칭이 없으면 이 게이트가 test.sh를 실패시키기 때문.
- 지우면: 앞으로 누가 새 export type function을 만들 때 priming을 요구하지 않는다(1.70.1 이상에선 필요 없으니 맞는 방향).
- 남기되 바꾸면: 게이트를 "priming 금지"나 경고로 돌리는 건 지킬 이유가 없는 규칙이라 권하지 않는다.
- 어느 쪽이든 병합은 Studio 프로브 P1·P2(`audit/types/s5-169-workarounds-2026-11-23/STUDIO-PROBES.md`) 통과 뒤.

## 선택지

- a) 게이트도 지우기
  지킬 대상(1.69.0)이 최소 버전 밖으로 나감
- b) 별칭·게이트 둘 다 남기기
  Studio가 나중에 다시 1.69 같은 동작을 할 가능성에 대비

**권장 a) 게이트도 지우기**
별칭을 걷는데 게이트만 남길 수는 없고, 1.70.1이 최소 버전이라 지킬 대상이 없다. Studio에서 다시 필요해지면 P1 프로브가 바로 보여 준다.

## 답

a
