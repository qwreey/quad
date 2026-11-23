---
paths:
  - ".claude/session/**"
  - ".claude/session-summary.md"
  - ".claude/session-log.json"
---

# 세션 기록

> 이 규칙은 2026-11-23 `.claude/conventions.md`에서 그대로 옮겼다(사용자 결정 — q:doctor 진단의 상시 로드 다이어트). 옮기기 전 전문은 `archive/conventions-2026-11-23.md`.

- **⭐ [2026-08-19 신설 → 2026-11-19 바뀜 — 사용자 결정, desk Q4] 세션 기록은 자동 요약(하네스 `qwreey-sessions`의 session-log)이 정본이고, 들여오기·정리는 작은 서브에이전트가 전담한다 — 메인은 세션 원문을 손으로 쓰지 않는다.** 사용자: *"작은 에이전트에 전담 시켜 정리하도록 하자. 프론트메터와 같이 정리하여 이제 메인이 정리 하는데 토큰을 사용하여 컨텍스트를 낭비하지 않아도 돼. 이 방법을 정본으로 지금 맞춰두는게 기술적으로 부채가 안 생겨서 싸."* 보관 폴더는 `.claude/session/`(`.claude/session-log.json`). 절차: session-log 알림이 대기 기록을 알리면(또는 일단락마다) sonnet 서브에이전트에 `session-log import` → 파일 이름을 `YYYY-MM-DD-NN-slug.md`로 → 프론트매터(`format`·`title`·`description`, 상태 줄 없음 — 스냅숏) → `session/README.md` 색인·`session-summary.md` 한 줄을 맡긴다. 본문은 그대로 둔다(스냅숏 — 고치지 않는다, 출처 검사 ⚠ 표시도 그대로). 메인은 결과 diff만 보고 커밋한다. 옛 규율(메인이 일단락마다 원문을 쓴다, 2026-08-19 — 그날 점검에서 여러 세션이 빠뜨린 공백이 계기)은 이 자동화로 대체됐다. **지나간 공백을 지어내 재구성하지 않는다**는 2026-08-19 사용자 판단은 그대로 유효하다.
