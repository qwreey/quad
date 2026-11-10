# 전체 감사 2026-11-08 — 원 보고서 셋

**[2026-11-10 보존 — `session/` 아래 둔 이유: 원 보고서는 worktree 경로를 그대로 담아 라이브 문서 검사(doc-check)에 맞지 않는 원문 기록이다]** Ref 마커 정리 뒤 사용자 요청으로 돌린 전체 감사의 **서브에이전트 원 보고서**를 그대로 둔다(메인 세션이 컨텍스트 압축으로 원문을 한 번 잃은 뒤, 트랜스크립트에서 되살려 옮김). 판정·처리 상태의 소스는 원장 `qa-request/post-implementation-review-round16.md`이고, 세션 기록은 같은 폴더의 `2026-11-08-01-input-markers-ref-full-audit.md`이다 — 여기 문서는 **감사자의 주장**이지 결정이 아니다(사용자: *"서브에이전트는 내가 한 말을 하는게 아니라서, 그쪽 서브에이전트가 하는 말을 과신하지 않게 조심하면 좋겠어"*).

- `base-roblox-report.md` — base·roblox 층 감사(fable, 자식 opus 여섯, HEAD `c7114a50`). 런타임 결함 2, 타입 4, 문서 불일치 21, 정리 12, 테스트 공백 목록.
- `kits-report.md` — devui·material 첫 감사(fable, 자식 opus, Studio quad-test 실측 포함).
- `doc-snippet-prototype-report.md` — 문서 스니펫 검사 장치 시제품(opus, worktree, 커밋 안 함) — 블록 560개 분류, strict 34초·mock 실행 20초, nonstrict는 실질 검사 0, 표기 규약 결정 셋.

보고서 안의 `.scratch-audit/…`·`.docsnip/…` 경로는 각 에이전트의 격리 worktree 안이다(레포에 없음, 지워질 수 있음).
