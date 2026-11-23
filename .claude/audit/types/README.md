# `audit/types/` — 타입 실측(재귀 한도, Declaration 타입 함수, 표면 수렴, 마커)

**[2026-11-23 묶음, desk Q12]** `audit/` 바로 밑에 있던 항목을 주제별로 묶었다. 항목 이름은 옛 이름에서 `types-` 접두만 뗐다(studio·types·review·perf는 옛 이름 그대로). 실측 결과 기록이라 본문은 고치지 않는다(경로 글자만 이동에 맞춰 고침).

- `type-shape-cost-2026-11-10/` — **[2026-11-10 실측, 2026-11-19 main 반입]** quad-types 타입 모양 비용·정확성(opus 실측 에이전트, 격리 worktree 커밋 `ba447b08`에서 결과·프로브·도구만 가져옴 — 961줄짜리 변형 사본 `variants/`는 `gen_*.py`가 `git show 436ae61e:quad-types/src/init.luau`에서 다시 만든다). 결론과 메인 제안은 `research/quad-types-shape-plan.md`.

- `deprecated-props-spike-2026-09-09/` — **[2026-09-09]** 생성 `D`에 Deprecated/Hidden 프로퍼티(`Font` 등) 되살리기 실측: `Font`는 Hidden 태그, Luau `@deprecated`는
  함수 전용(필드 불가 — hover 독 주석만), 포함 비용 +8%·한도 무해, 막는 전제는 `ReflectionService` Write 권한(Studio 실측 대기, HUMAN_TODO 12). 사용자 결정(Deprecated 전부 +
  Hidden `Font`/`Transparency`)과 적용용 gen-d 패치 둘(`REPORT.md`가 소스).

- `consumer-type-surface-2026-10-06/` — **[2026-10-06]** 첫 소비자 킷 타입 마찰(A1 제네릭 `State<T>` 추론·A2 불변성·F1 인라인 `:Compute` `self`·A5b 훅 콜백)의 원인 이분 탐색과 갈래 실측(스크래치 사본 트리) — A1은 교집합 안 불변·반공변 `T`(quad 없이 재현, 업스트림 보고감), 갈래 (a) 시그니처 수선·(b) 평평한 쓰기 마커·(c) 기존 `StateMarker<T>`로 받는 문서 처방. 원문 `README.md`, 프로브 `probes/`. 메인 검증: (c)로 A1(T 추론)·A2(Enum 공변) 해소, 음성 대조 유지(2026-10-06 재현).

- `surface-convergence-2026-10-15/` — **[2026-10-15, opus 읽기 전용·메인 검증]** 3.3.0 전 공개 표면 수렴 점검 — `[Unreleased]` 사실 대조(틀린 줄 다섯: 범용 둘 버전 줄, debug 층으로 내린 검사 둘의 3.2.0 기준, 마운트 창 거부의 "전에는", Tween 힌트 — 같은 날 정정), 빠진 줄(`type_version_check` BREAKING 포인터), 앞으로 BREAKING을 낼 열린 결정(클래스 타입 재수출·Tween 콜백·에러 식별자 계약·`:List` 순서 문장 — 사용자 문항).

- `decl-typefn-probe-2026-10-16/` — **[2026-10-16, opus — CLI·LSP 하네스; Studio·VSCode는 사용자 몫]** Declaration을 타입 함수로 조립하는 첫 실측 — `New<<C>>`·`Modifier<<C>>`·`Spread<<C>>`·`OnEvent` 성립, 무주석 이벤트 콜백 인자는 unknown(커리 꼴만 됨, 생성 `OnChange`도 같다는 보고), override 없는 실사용자 환경에서 생성 D가 too complex로 무너짐, 체커 차이 중 API 버전 차이는 흡수 불가. `REPORT.md`

- `input-marker-asymmetry-2026-11-06/` — **[2026-11-06, opus 탐사 둘 — 스크립트만, 원시 출력 없음]** 프리미티브별 입력 자리 마커 비대칭 전수 조사(전체형 입력 자리 다섯 갈래, 합성 소비자 벤치, 8.26 구멍)와 Ref 방향별 뷰·마커 실측(`refview_probe.py` 변성 행렬, `refflow_probe.py` 흐름 46건). 결론은 `base/typing-limits.md` 8.42.

- `ref-marker-h10-3-2026-11-06/` — **[2026-11-06, opus]** H10-3 재현과 규명(함수∩테이블이 never로 다뤄져 레코드가 `==` 정제·`<Self>` 풀이에서 무너짐 — `min/` 최소 재현, `old-tree.sh` 9월 트리 복원), `RefMarker` 불변 행렬, Context 흐름 비용, `q.Ref.asOut` 자리 셋 비교(명시 인스턴스화가 막혀 불가). 원시 출력은 `.luau` 프로브만 옮김. 결론은 `typing-limits.md` 8.6 2026-11-06 문단과 8.42.

## 지운 큰 원시 출력 (2026-11-23, desk Q13 c)

200 KB가 넘는 원시 출력과 `raw/` 폴더를 지웠다 — 생성 스크립트가 같은 기록에 있으면 그것으로 다시 만들고, 원본은 `git show 9cf14050:.claude/audit/types/<경로>`로 꺼낸다(사용자: *"원한다면 git 히스토리로 꺼낼 수 있다면 지워도 된다"*).

- `decl-typefn-probe-2026-10-16/harness/compare/kit-trial/out/raw` (728 KB)
- `decl-typefn-probe-2026-10-16/harness/compare/bigmix/control-300.luau` (376 KB)
- `decl-typefn-probe-2026-10-16/harness/compare/bigmix/mixR-200.luau` (208 KB)
- `decl-typefn-probe-2026-10-16/harness/compare/bigmix/plain-6000.luau` (304 KB)
- `decl-typefn-probe-2026-10-16/harness/compare/bigmix/mix-200.luau` (216 KB)
- `decl-typefn-probe-2026-10-16/harness/compare/bigmix/mixR-noevt-300.luau` (216 KB)
- `decl-typefn-probe-2026-10-16/harness/compare/bigmix/mixR-300.luau` (312 KB)
- `decl-typefn-probe-2026-10-16/harness/compare/bigmix/mix-300.luau` (320 KB)
- `decl-typefn-probe-2026-10-16/harness/compare/bigmix/flat-6000.luau` (344 KB)
- `decl-typefn-probe-2026-10-16/harness/compare/kit-trial/out/codemod.diff` (468 KB)
- `decl-typefn-probe-2026-10-16/out/r2/m3-into-ident-sync.txt` (240 KB)
- `type-shape-cost-2026-11-10/p2/real-stress-1500.luau` (816 KB)
- `type-shape-cost-2026-11-10/p3/real-stress-1000.luau` (496 KB)
- `type-shape-cost-2026-11-10/results/p1.txt` (420 KB)

- `s5-169-workarounds-2026-11-23/` — **[2026-11-23, desk S5]** luau-lsp 1.69.0 우회 재측정: priming 별칭은 1.70.1·luau-analyze에서 없어도 됨(걷는 브랜치는 Studio 확인 대기), `tag` 검사는 pcall 판과 같아 그대로, Surface Deny 목록엔 pcall 때문에 든 항목이 없음. Studio 프로브는 `STUDIO-PROBES.md`.
