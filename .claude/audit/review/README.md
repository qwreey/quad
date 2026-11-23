# `audit/review/` — 코드 리뷰·외부 모델 리뷰 원문

**[2026-11-23 묶음, desk Q12]** `audit/` 바로 밑에 있던 항목을 주제별로 묶었다. 항목 이름은 옛 이름에서 `review-` 접두만 뗐다(studio·types·review·perf는 옛 이름 그대로). 실측 결과 기록이라 본문은 고치지 않는다(경로 글자만 이동에 맞춰 고침).

- `code-review-2026-10-12/` — **[2026-10-12, sonnet 셋·Gemini 둘·opus 추림·메인 판정]** 그날의 코어 변경과 material 킷(10-08 이후)의 code-review 원문과 재현 프로브 — 파인더 보고 다섯, 킷 추림(확정 7·결정 4·실기기 4·개선 4·기각 10), 코어 프로브(플래그 회귀·조상 창·재조정 재진입)와 조상 사슬 시제품. 판정·문항은 `qa-request/post-implementation-review-round14.md` §7.

- `code-review-2026-10-13/` — **[2026-10-13 밤, sonnet 셋·Gemini 둘·opus 추림·메인 적용]** material·devui 두 킷 전체의 code-review 원문 — 파인더 보고 넷과 추림(material: 확정 5·결정 2·실기기 1, devui: 확정 4·결정 4·실기기 5). 확정분은 레포에 반영, 판정과 문항은 `research/consumer-kits-plan.md` 5절.

- `code-review-2026-10-15/` — **[2026-10-15, sonnet 파인더·메인 판정]** 리뷰 안 된 코어 커밋 둘(`b1f301e1`, Q186 `99c2d7a1`) — 동작 결함 0, 낡은 주석 하나 고침, 지연 경로의 사슬 올림은 이유를 적고 유지. 3.3.0 전 재검사 셋 중 하나.

- `gemini-core-2026-10-15/` — **[2026-10-15, Gemini 격리 worktree·메인 판정]** 3.2.0 이후 코어 변경의 라운드 사이 상호작용 — 주장한 결함 셋은 UB 장면·결정된 결과·무해로 판정(확정 결함 0), CHANGELOG 43행 BREAKING 표기만 반영.

- `code-review-2026-10-16/` — **[2026-10-16, `/code-review high`]** 10-15 재검사 뒤 코드(`:List`·`slot:Lazy`·devui 창·material·`publish.py`) — 셋 고침(Lazy None 타입·Quad0156 문구·429 판정), 다섯 사용자 결정 대기(Lazy Quad0272 정리, devui 전역 누름 넷).
