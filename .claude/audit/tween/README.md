# `audit/tween/` — Tween 실측

**[2026-11-23 묶음, desk Q12]** `audit/` 바로 밑에 있던 항목을 주제별로 묶었다. 항목 이름은 옛 이름에서 `tween-` 접두만 뗐다(studio·types·review·perf는 옛 이름 그대로). 실측 결과 기록이라 본문은 고치지 않는다(경로 글자만 이동에 맞춰 고침).

- `completed-2026-09-21/` — **[2026-09-21]** `TweenBase.Completed` 실측(docs-review 1-5 — `Tween`에 `OnStarted`/`OnCompleted`/`OnCancelled`를 두기 전 사용자가 요구한 세 확인). 완료된 트윈에 `Cancel`하면 Cancelled가 한 번 더 남, Cancelled 통지는 deferred라 yield 없는 교체에서 새 트윈 시작 뒤에 옴(순서 역전 실재), 인스턴스 `Destroy`는 트윈을 멈추지 않고 연결도 안 끊음, **약한 키 테이블은 ephemeron이 아님**(탐사자의 반대 판정은 업밸류를 비운 코드라 무효 — 메인 재실측), 트윈 객체가 살아 있으면 연결 클로저가 잡은 인스턴스는 고정. `REPORT.md`가 소스, `probe-log.md`는 탐사자 원문(7·8번은 무효 표시). **[같은 날 저녁 추가]** `gc-probe.luau` + REPORT 끝 절 — 콜백 GC 프로브(mock, 정착 경로 다섯 × 콜백 유무: 콜백·포획은 정착 즉시 수거, 파괴 안 한 인스턴스만 기존 설계대로 잔존; 실엔진 무한 반복 트윈은 미실측 추정 → 같은 날 밤 `infinite-tween-probe.md`(sonnet Studio 실측)로 닫힘: 엔진은 Lua 핸들을 안 붙잡고, 무한 트윈은 파괴·`Parent = nil` 뒤에도 영원히 돌며 핸들이 수거되면 취소 불가).

- `settle-2026-11-04/` — **[2026-11-04, 4.0.0 게시 전]** `settle`에서 `PlaybackState` 동기 읽기를 뺀 뒤를 실제 엔진에서 확인(데스크톱 Studio Play) — 실패 0, 끝나는 순간 근처 교체도 콜백 정확히 하나, 값이 목표인데 통지가 아직인 경우 0, 같은 프레임 형제는 아직 안 끝난 트윈이라 `Cancelled`(`REPORT.md`가 소스).

- `premises-2026-10-22/` — **[2026-10-22, 4.0.0 단위 2]** 엔진 Tween 전제 실측(데스크톱 Studio Play, 엔진만) — `Play`는 동기로 쓰지 않음, `Play`·`Cancel`은 던지지 않음(던지는 것은 `Create`뿐 — `H-874` 남은 구멍은 닿지 않음), 한 `Completed` 연결의 에러는 격리, 같은 프레임 통지 순서는 정해지지 않음, 통지 대기 창은 사용자 코드에서 안 보임. `REPORT.md`가 소스, `probe-*.luau`는 재현.

- `api-polish-2026-10-02/` — **[2026-10-02 새벽]** Tween API 폴리싱·unstable 경로 관측(opus 자율 조사, 읽기 전용) — `REPORT.md`(권장·회피·사용자 결정 필요 갈래)와 `probes/`(스크래치 사본 mock 프로브·출력). 결정 아님 — 사용자 검토 대기.
