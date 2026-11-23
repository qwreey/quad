---
name: quad-heavy-runs
description: Memory-heavy run rules for quad: choom so the run is the OOM victim, a memory budget with prlimit, splitting scenarios into sequential processes, extrapolating from small N, stopping and reporting when over budget, and the block to paste into subagent prompts. Use before launching a benchmark, fuzzer, mutation test or bulk probe. 벤치, 퍼저, 메모리 예산.
---

# 메모리 큰 실행 (quad)

> 이 절차는 2026-11-23 `.claude/conventions.md`에서 그대로 옮겼다(사용자 결정 — q:doctor 진단의 상시 로드 다이어트). 옮기기 전 전문은 `archive/conventions-2026-11-23.md`.

- **⭐ [2026-10-02 신설 — 사용자 요청] 벤치·퍼저·성능 실측처럼 메모리를 크게 쓰는 실행은 `choom -n 1000`으로 OOM 희생자 1순위로 띄운다.** 컨테이너 메모리 cgroup(12 GiB, 여러 Claude 세션이 같이 씀)을 벤치가 다 먹으면 커널 OOM killer가 claude 프로세스를 죽인다 — 실제 사고가 `session/2026-09-28-01-round13-batch-reply.md`(Q135 벤치 exit 137). claude 쪽 `oom_score_adj`를 내리는 건 권한(CAP_SYS_RESOURCE)이 없어 막혀 있지만, 자식 쪽을 올리는 건 무권한이고 exec 뒤 자손까지 상속된다(실측: adj 1000 → score 1332, claude 669). 꼴은 명령 맨 앞 `choom -n 1000 -p $$;`(이 셸과 그 자식 전부) 또는 `choom -n 1000 -- prlimit --data=3221225472 -- <명령>`(자기 한도에서 먼저 실패). **강제 장치는 하네스 플러그인 qwreey-proc-guard의 heavy-proc-guard 훅**(2026-11-19 레포 사본을 걷고 이관 — desk Q1; 판정 규칙은 그 플러그인 문서가 소스). 휴리스틱이라 오탐은 choom으로 감싸 다시 돌리면 되고, 미탐은 이 규칙을 지켜 손으로 감쌀 것.
  **[2026-10-02 보강 — 사용자 제안, quad 메인 세션과 합의] choom은 "누가 죽나"만 바꾸므로, 메모리 큰 실행(벤치·퍼저·변이 테스트·대량 프로브 전반)은 예산을 정하고 나눠 돌린다.** 그날 사용자가 한도를 16 GiB로 올렸고 swap은 4 GiB다(Docker `--memory-swap=20g` — 이 값은 메모리+스왑 합계라 메모리와 같게 두면 swap이 0이 된다; 그날 한때 0이었다. swap은 OOM 직전 회수 시간을 벌 뿐 예산이 아니다 — 상시 사용은 Claude 세션·luau-lsp로 8 GiB 남짓). 규칙 다섯:
  1. **예산** — 띄우기 직전에 `/sys/fs/cgroup/memory.max`·`memory.current`를 읽고, 프로세스 하나의 예산을 **고정 상한 3 GiB와 읽은 여유의 절반 중 작은 쪽**으로 잡아 `prlimit --data=<바이트>`로 건다(읽기는 그 순간 값이라 다른 세션과 경합하므로 고정 상한을 같이 둔다). 실제 압박은 가상 주소가 아니라 RSS라 `ulimit -v`는 예산의 근거가 못 된다(기존 `ulimit -v 4000000` 습관은 무해하니 둬도 됨).
  2. **분절** — 시나리오끼리·N 크기끼리·라운드끼리는 프로세스를 나눠 **순차로**(병렬 금지) 돌리고, 결과는 파일에 이어 써서 따로 합산한다. 단 **한 시나리오·한 N 안은 쪼개지 않는다** — 상주 세트나 같은 힙의 GC 수렴이 측정값인 시나리오(대량 마운트, Destroy 뒤 `collectgarbage("count")`)는 쪼개면 측정 의미가 깨진다.
  3. **프로세스 안 정리** — 케이스마다 만든 Instance를 Destroy하고 GC한다(Q135 벤치가 mock Frame을 안 부순 채 모듈 인스턴스 210개를 쌓아 OOM을 냈다).
  4. **외삽** — 처음엔 작은 N으로 `/usr/bin/time -v`의 Maximum resident set size를 재고, 거기서 본 실행 크기를 정한다.
  5. **넘으면 멈추고 보고** — 예산을 넘을 것 같으면 우겨 넣지 말고 멈춰 보고한다. 메모리 증설은 사용자 결정이다. **N을 몰래 줄여 "통과"로 보고하지 말 것** — 줄였으면 줄였다고, 원래 N과 함께 적는다.
  **서브에이전트 프롬프트에 붙일 블록**(본문을 복제하지 말고 이것만): *"메모리 큰 실행은 quad 스킬 `quad-heavy-runs`(`.claude/skills/quad-heavy-runs/SKILL.md`)를 따른다. 요지: 예산 = min(3 GiB, (memory.max − memory.current)/2)를 `choom -n 1000 -- prlimit --data=<예산> --`로 걸고, 시나리오·N은 프로세스를 나눠 순차로, 작은 N의 Max RSS로 외삽하고, 넘으면 멈춰 보고(N을 줄였으면 줄였다고 적기)."*
