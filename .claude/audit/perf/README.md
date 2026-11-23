# `audit/perf/` — 성능 실측(CLI 벤치)

**[2026-11-23 묶음, desk Q12]** `audit/` 바로 밑에 있던 항목을 주제별로 묶었다. 항목 이름은 옛 이름에서 `perf-` 접두만 뗐다(studio·types·review·perf는 옛 이름 그대로). 실측 결과 기록이라 본문은 고치지 않는다(경로 글자만 이동에 맞춰 고침).

- `updatefn-ctx-table-bench-2026-09-15/` — **[2026-09-15]** `Slot:List`/`:Single` `updateFn` 인자를 테이블로 넘길 때 매 호출 새 테이블 vs 재사용(덮어쓰기·`table.clear`) 실측, -O0~-O2·`--codegen`. 새 테이블은 호출당 +27~50 ns, 매 호출 `clear`는 새 테이블보다 느림, mock reconcile 1000항목 갱신 패스에서 새 테이블 − 재사용 ≈ 0.1~0.15 ms → 새 테이블 채택 근거(`research/public-surface-pre-adoption-review.md` (7)번). 스크립트 둘 동봉, `REPORT.md`가 소스.

- `perf-cli-2026-09-26/` — **[2026-09-26 자율 루프]** `research/perf-measurement-plan.md`의 CLI 산술 회차 — P3 Compute 전파(d·f·다이아몬드 기대대로), P2 `Slot:List` 갱신(단일 삽입·삭제 선형, **전체 역순·전체 교체 O(N²)** — P2-trace가 원인 함수 확정: full-replace는 reconcile 순서(KeyGone 뒤)·full-reverse는 no-op `nativeMove`용 `getOffsetAt` 62%; 원장 round13 Q76·Q77), P1-CLI 대량 마운트(recompute O(N) — 배치 Blocker), P6 GC 잔존 없음(계측 자기 리크 교훈). `REPORT.md`가 소스, `p*.luau`는 재현.
