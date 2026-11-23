# `audit/round14/` — round14 실측·검토

**[2026-11-23 묶음, desk Q12]** `audit/` 바로 밑에 있던 항목을 주제별로 묶었다. 항목 이름은 옛 이름에서 `round14-` 접두만 뗐다(studio·types·review·perf는 옛 이름 그대로). 실측 결과 기록이라 본문은 고치지 않는다(경로 글자만 이동에 맞춰 고침).

- `principle-audit/` — **[2026-10-01 신설]** 프로젝트 전체 원칙 감사 — 판정 기준 `PRINCIPLES.md`(결정 출처·구조·반응형 계약·계약 문서·검사의 층), 서브시스템별 읽기 전용 감사 넷(반응형 코어·디스패치/Slot·quad-roblox·공개 문서/spec/결정 이력)의 결과. 원장은 `qa-request/post-implementation-review-round14.md`. **[2026-10-02]** `expensive-checks.md` — 평소 경로에 남은 비싼 검사 전수(자율 반영 여부·CLI mock 실측·`type(v) == "table"` 먼저 처방). **[2026-10-02]** `gaps-2026-10-02.md` — 감사 넷의 미완 범위 이어서(Tag 깊이 가드 vs Q28 UB, 던진 뒤 회수 절차 문구 등). `agy-roots-2026-10-02.md` — Gemini(agy) 첫 과제: 열린 문항·발견의 공통 뿌리 원문 + 메인 검증(틀림 넷·낡음 둘 표시). `agy-name-storebind-2026-10-02.md`(Q175 이름 검토)·`agy-fresh-r14-2026-10-02.md`(23문항 HEAD 대조, 감사 파일 배제 — Q145 주장 반증 프로브 `agy-q145-probe-*.luau` 동봉).

- `explore-2026-10-04/` — **[2026-10-04]** round14 탐사 opus 다섯 원문(A 반응형 코어·B 디스패치/Slot/부기·C 모델 대조 빈 축·D 문서 실행·"고치려면" 분류·내부자 표기 전수·E 변이 테스트) + 공통 규칙 `common-rules.md`(발견마다 재현 → 입력 분류 → 이전 결정 대조 → 문서·spec → 판정 → 처방 성격). 독립 검증자 판정과 원장 반영은 round14 §5.

- `debug-coverage-2026-10-06/` — **[2026-10-06]** 걷은(걷을) UB 가드 열일곱의 `q.debug` 커버리지 — 항목마다 막던 UB·debug에서 보이나(mock 실측, 결정만 난 일곱은 스크래치 사본에서 가드를 지운 판)·꺼졌을 때 조용히 틀리나·감지기 후보(오경보는 늘 켠 시험판으로 spec 전체에서 측정). 프로브·패치 스크립트는 `probes/`. 사용자 질문(Q171 회신 — "UB 경로를 실수로 짜도 debug에서 확인 가능한가")에서 시작; 원장 round14 Q170·Q171 문단.

- `reflect-review-2026-10-06/` — **[2026-10-06]** round14 반영(`1cef4ef7..34a4f1f9`) 확인 패스: `code-review.md`(`/code-review` high 여섯 + 메인 판정), `agy-report.md`(Gemini flash 원문)·`agy-triage.md`(opus 추림 — 확정 3·기각 1, 지어낸 인용 없음).
