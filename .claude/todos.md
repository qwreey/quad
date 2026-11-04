# 지금 할 일 (우선순위순)

루트 `CLAUDE.md`가 `@import` 하는 파일. **가장 자주 바뀜** — 해소된 항목은
미루지 말고 그 자리에서 지우고, 개수·목록은 여기 적지 말고 소스를 가리킬 것
(`.claude/question.md`, `luau-test/STATUS.md` 등).


00. **⭐⭐⭐ [2026-09-06 기준] 마일스톤 M0~M11 전부 완료 — 열린 마일스톤 없음.**
   진행의 소스는 루트 `ROADMAP.md`(상단 배너·완료 표·백로그), 결정 이력은 `session-summary.md`,
   마일스톤 원장은 `archive/v2-initial-implementation/`. 종결 기록은 여기 쌓지 않는다 — 이 파일 규약(맨 위) 그대로.
   **[2026-10-15 정리]** 이 항목에 2026-09-06~10-13 동안 쌓였던 구간별 경과 서술(회신 1~5차, 슈거 구간, 문서 다듬기, 배포 준비, round8~14 등)은
   지웠다 — 각 결정은 `session-summary.md`의 해당 날짜 항목과 원장이 소스다(지운 원문은 git 히스토리).
   **지금 사용자 몫**(목록은 각 소스가 쥔다):
   - **[2026-11-04] 4.0.0 게시** — bump·태그까지 끝남(`research/release-4.0.0-plan.md`). 실게시·싱크·태그 푸시·옛 3.x yank·사이트 배포는 `HUMAN_TODO.md` 21번과 20번, 사이트의 접힌 폐기 목록 눈 확인·실제 엔진의 Tween 정산 확인은 quad-test를 열 때.
   - **[2026-10-16 기준]** 아이콘 팩 결정(`research/icon-pack-plan.md`), table-sim 리뷰 후속(`feedback/table-sim-2026-10-16.md`).
   - **[2026-10-20 게시로 닫힘] 트랙 — Declaration을 타입 함수로**(`research/declaration-surface-plan.md` 5절, 이름은 `research/declaration-naming-table.md` 5절, 경과 `session/2026-10-16-01-spread-onevent-decl-typefn.md`): 4절 1~5번 닫힘(**[2026-10-19]** 원천은 체커·덤프는 데이터만, 클래스 맵 둘, `Out` 커리, Q122·Q127 (a), `OnChangeFn` 등 비노출 — 그 문서 5절 끝 문단). **[2026-10-20]** 2차 실측 M1~M4·이름 정리(읽기 맵 비노출, 탈출구 `q.ForClasses<<Map>>()`)·H-929(새 최상위 스텁 표 — Backend op 나머지는 round15 원장 §7)·Q188 모두 닫힘(Q188 기존 주석 걷기는 사용자가 여유 신호를 줄 때). **[2026-10-20] 3.4.0 게시 완료**(단위 0~8, 다섯 패키지·아홉 타깃, 태그 `3.4.0`, 사이트 배포·github/upstream 싱크 — 사용자): 정본 `base/surface-plan.md`, 경과 `research/release-3.4.0-plan.md`. 3.4.0 뒤로 미뤄 둔 round15 코드 품질 후보는 **[2026-10-20] 진행 중** — 재확인과 첫 반영 묶음 끝, 문항 Q188~Q194 모두 닫힘(원장 §4), 남은 것은 원장 §7(`qa-request/code-quality-review-round15.md`, 경과 `session/2026-10-20-02-round15-quality.md`).
   - **[2026-10-20 신설] `q.Spread` 정의 확장 트랙 시작**(사용자: *"spread 에 대한 개발도 하긴 해야겠네. 정의 확장을 시작하긴 해야할듯"* — devui `InputText`의 안쪽 상자 Ref·훅 자리를 `FieldHooks` 대신 Spread로 받기로 하면서). 정의의 소스는 `research/component-flatten-sugar-plan.md` 5절(이름·(1)~(4) 닫힘, `Split` 관계 보류), 타입은 Declaration 트랙. **[2026-10-20 닫힘]** Add·CRUD 정의(`:Append`·깊이 1·먼저가 이김·잠금·읽기 지우기 없음·debug 경고)와 키트 안쪽 자리(`FieldSpread`/`TrackSpread` 따로, 마커 `SpreadInto<C>`) — 그 5절 끝 2026-10-20 문단. **[2026-10-20 구현됨 — 3.4.0]** 런타임·대형 파일 실측(단위 0)·사용자 문서 우선순위 표(how-to 01 §3) 끝. 남은 것은 `Split` 관계(보류).
   - **[2026-10-20] devplorer 묶음 바** — 구현됨(`audit/naming-devui-2026-10-20/` README가 결정 요약); 파생 Style(U9)은 넣지 않음(사용자: Style은 그대로, 대신 base 토큰 지원 후보 — `research/design-token-plan.md`); 라벨 없는 compact(U10)만 남음. Store·Context·Modifier·Spread·토큰 다섯의 차이 문서는 **[2026-10-20 됨]** `docs/how-to/01-component-conventions.md` §3.
   - **[2026-10-20 신설] devui 도킹 트랙** — 진행 상태는 `research/devui-docking-plan.md` 8절 끝 문단이 소스(ROADMAP 백로그 도킹 항목).
   - 열린 질문 전체는 `.claude/question.md`, 사람 손 일은 루트 `HUMAN_TODO.md` 미해소 절, 계획서마다 걸린 결정은 `research/README.md` 표의 우선순위 칸.
   **[2026-10-20 핸드오버]** 긴 세션을 새 세션으로 넘김 — 이어받을 것과 진행 순서는 `session/2026-10-19-01-decl-3-4-decisions.md` §10 끝 "다음" 줄과 §11.
   **다음 세션이 먼저 볼 것**: `conventions.md` 2026-09-06·09-07·09-08 항목(백그라운드 에이전트 종료 판정 / test.sh 판정은 exit code / 문항·발견은 평문).

4. **[백로그]** 착수 전 백로그 전체(`quad-mock`·`quad-debug`·`fastscroll`·`spring`·`quad-roblox-types`·렌더 스텝 op 등)는 루트 `ROADMAP.md` 백로그 절이 소스다.
   **[2026-10-15 정리]** 예전 이 자리의 나열 중 `Operator`·`Fallback`/`Traceback`·생명주기 훅 셋·`Debounce`/`Throttle`은 2026-09-08에 구현됐다(각 `base/` 문서 머리 배너).

6. **[신규 백로그, 2026-08-14 열네 번째 세션]** 문서 stale 감소용 include
   도구 `doc-include.py`(가칭, `doc-check.py`와 짝) — `research/
   doc-include-plan.md` 참고(상태의 소스는 그 문서). **[2026-08-16 기준]**
   같은 날 CLAUDE.md 분할로 파일럿이 "`session-summary.md`를 통째로
   생성"하는 **단방향** 설계로 단순화돼 플랜이 갱신됨(목적지 마커 불필요).
   여전히 **구현 착수 전**. M0/설계 게이트와 무관.
7. **[2026-08-16 신설, (a)~(d) 전부 닫힘 — 다만 아래 두 건이 미해결로 남음]** 감사 툴링 검증.
   (a) `@import` 3개(`conventions.md`/`project-context.md`/`todos.md`)
   실제 로드 — **확인됨**, (b) `quad-doc-auditor` 레지스트리 등록 —
   **확인됨**(첫 실측 때 전원 `agentType not found`였던 건 `.claude/agents/`가
   세션 도중 생긴 디렉토리였기 때문, 재시작으로 해소), (c) frontmatter
   `model: sonnet` 반영 — **확인됨**(서브에이전트 트랜스크립트에
   `claude-sonnet-5` 기록), (d) **해소** — 읽기 전용인데 Write/Edit이
   주어지던 원인은 `memory: project`가 맞았음(근거는 `.claude/agents/quad-doc-auditor.md` 상단 배너). 다만
   `tools:` 필드가 그대로 반영되지 않는 건 **여전히 미해결**이라, 읽기
   전용은 도구 유무가 아니라 프롬프트의 행동 규약으로 계속 지킨다.

   **[2026-08-16] 이번 세션의 감사 루프는 4라운드에서 사용자 결정으로
   중단 — 수렴 조건(무발견 2연속)은 못 채웠다.** 라운드별 새 발견은
   6→5→2→2로 줄었고, 3·4라운드에 나온 것은 **이 세션 변경의 stale이 아니라
   코퍼스에 오래 있던 일반 부채**(개수 하드코딩, 날짜 없는 시한부 주장)라
   계속 돌리면 수렴이 아니라 옛 부채를 끝없이 캐는 쪽이 된다는 판단.
   **이 세션 변경분 자체는 안정적**(4라운드 설계 코퍼스 각도에서 확실
   발견 0건). 다음 세션이 중대 변경을 하면 그때 평소대로 감사 루프를
   돌리면 되고, 이번 미수렴 때문에 따로 이어서 돌릴 필요는 없다.

   **미해결 1 — 정의 파일이 언제 반영되는지 모른다.** 감사자가 실제로 받은
   정의 텍스트가 실행마다 달랐다: 세션 시작 상태 → 그 시점 HEAD 커밋 →
   **어느 커밋과도 일치하지 않는 중간 워킹트리 상태**(커밋된 적 없음,
   `git log -S`로 확인). 이 세션이 "세션 시작 스냅샷", 이어서 "커밋된
   HEAD에서 읽힌다"로 두 번 결론을 냈다가 **두 번 다 반증됐으니 세 번째
   가설을 세우지 말 것.** 실무 규칙은 하나 — **정의를 고쳐도 반영됐다고
   가정하지 말고, 중요하면 마커 문구를 넣어 감사자에게 물어 확인할 것.**
   상세 관측표는 `.claude/agents/quad-doc-auditor.md` 상단 배너가 소스.
   (워크플로 쪽은 `Workflow({scriptPath})`가 디스크에서 실시간으로 읽는 게
   확인돼 있으나, 지금 워크플로를 안 쓰므로 당장 쓸 일은 없음.)

   **미해결 2 — `tools:` 필드가 그대로 반영되지 않는다**: frontmatter에 적힌
   Grep/Glob이 안 주어지고, 적지 않은 `advisor`가 주어진다. 그래서 감사자의
   읽기 전용은 도구 유무가 아니라 프롬프트의 행동 규약으로 지킨다.

   **[2026-08-16 닫힘] 재감사 안 됐던 수정 6건은 확인 완료** — 첫 실동이
   수렴 못 하고 끊겨 마지막 라운드분이 재감사 없이 커밋됐었는데, 새 절차의
   첫 라운드(감사 2개 병렬)가 그 셋(spikes 개수 단일화, `slot-plan.md`
   재역전 배너, `doc-check.py` docstring)을 다시 훑어 **회귀 없음**으로
   확인했다. 한 패스는 구세대 트리(`8aeec76`)와 현재본의 WARN 목록을 직접
   diff해서 대조했고, 그 구간에 오히려 절 참조 오류 2건이 해소된 것도
   확인됨. M0/설계 게이트와 무관.


9. **[2026-08-16 신설, 이월 — 급하지 않음]** 이번 절 인용 규약 작업에서
   의도적으로 **안 한** 것 둘. 둘 다 다음 세션이 알아야 이중 조사를 안 한다.
   - **`#` 헤딩 검사가 부분문자열이라 느슨하다.** `"확정"` 같은 짧은 인용은
     같은 파일의 무관한 헤딩에 걸려 통과한다(`base/slot-plan.md`엔 "확정"이
     든 헤딩이 여러 개). 커밋 전 감사가 **실제 오매칭 사례를 하나도 못
     찾았고**, `conventions.md`의 "드문 오용이나 가상의 미래 요구까지
     방어/최적화하려고 구조를 복잡하게 만들지 않는다" 원칙에 따라 지금은
     안 고치기로 사용자와 합의. 실제로 물리면 그때 좁힐 것(길이 하한, 후보
     2개 이상이면 WARN 등).
   - **⚠️ 감사자에게 `git stash`를 쓰지 말라고 프롬프트에도 매번 적을 것.**
     커밋 안 된 작업 트리에서 감사자가 HEAD 대조하려고 stash를 걸어 메인
     세션의 스테이지가 반복적으로 풀렸다(2026-08-16 실동, 유실은 없었음).
     금지 규약을 `.claude/agents/quad-doc-auditor.md`에 넣어두긴 했지만
     **정의 파일이 언제 반영되는지 모른다는 게 위 7번의 미해결 1번**이라,
     정의에만 의존하지 말고 감사자를 띄우는 프롬프트에서 직접 금지할 것.
     대안은 `git show HEAD:<경로>` / `git diff HEAD -- <경로>`.
