# marker → State 도우미 이름 검토 — 두 모델 계열 (2026-11-06)

같은 프롬프트(`prompt.md`)를 두 계열에 줬다. 세 번째 시각은 메인(opus) 자신이 맡았다(토큰 절약, sonnet 생략). Gemini는 "파일을 보지 말라"는 지시와 달리 레포를 읽었다.

- `codex-gpt-6-luna.md` — codex-cli 0.166.0, `gpt-6-luna`, effort medium. uid 61000, 빈 디렉터리, read-only.
- `gemini-3.8-flash-high.md` — agy, 격리 worktree(메인 레포 unchanged).

**수렴**
- `q.toState`: 둘 다 "평범한 값도 State로 감싸 줄 것"으로 읽힌다고 봤다(GPT 높음, Gemini bad·high).
- `q.fromMarker`: 둘 다 bad.
- `q.Marker.toState`: 둘 다 acceptable. 걱정은 같다 — 타입 전용 용어를 런타임 이름으로 올린다, `q.Marker`가 무엇인지 모호하다.
- 둘 다 최상위 `q.asState`를 추천했다(`q.isState`와 짝, `as`는 타입 단언으로 읽힌다).

**메인 검증**
- Gemini의 "`toState`는 이미 감싸는 뜻으로 쓰인다"는 사실이다 — devui `Combo.luau`의 로컬 `toState`가 리터럴이면 `q.Source`로 감싼다.
- 그런데 같은 이유로 `asState`도 위험이 낮지 않다 — devui `Progress.luau`와 material `Util.luau`의 로컬 `asState`가 리터럴을 감싸고, how-to 01도 금지한 제네릭 정규화 함수를 `asState<T>`라고 부른다. 두 모델의 "asState는 감싸는 것으로 안 읽힌다"는 이 생태계 안에서는 틀린다.
- Gemini의 "비호출 PascalCase 네임스페이스는 배관용(`Raw`·`Backend`)뿐"은 반례가 있다 — `q.Operator`는 매일 쓰는 비호출 네임스페이스다.

**사용자 (2026-11-06)** — `q.Marker`의 모호함은 새 계약을 내면 풀린다, *"계약이 들어간다면 충분히 깔끔해지는 부분"*, 그리고 `q.Backend`를 모았던 것처럼 전부 `q`에 평평하게 두는 것도 난잡하다.
