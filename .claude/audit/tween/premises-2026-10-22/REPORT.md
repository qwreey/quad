# 엔진 Tween 전제 실측 — `Play`의 동기 쓰기·던짐, 연결 에러 격리, 같은 프레임 통지 순서, 통지 대기 창 (2026-10-22)

`archive/surveys/2026-10-22-release-4.0.0-plan.md` 단위 2, `research/tween-callback-structure.md` 머리의 "다시 팔 때의 출발점" 중 실기기 전제를 닫는다.
데스크톱 Studio Play 클라이언트, 엔진만(quad 없음), 측정 커밋 `1270cbae`. 스크립트 `probe-premises.luau`·`probe-window.luau`.
앞선 실측 `audit/tween/completed-2026-09-21/REPORT.md`(1~8)의 사실은 다시 재지 않았다.

## 사실

1. **`Tween:Play()`는 프로퍼티를 동기로 쓰지 않는다.** `Play` 직후 `Position.X = 0`, `PlaybackState = Playing`; Heartbeat 하나 뒤에도 0
   (첫 보간 단계는 그 뒤). `Property.luau`의 `Finish` 경로 주석("엔진 트윈은 비동기로만 쓴다")의 전제가 맞다.
2. **`Play`·`Cancel`은 잰 경우에서 던지지 않는다** — 파괴된 인스턴스의 트윈에 `Play`·`Cancel`, `Play` 두 번, `Cancel` 두 번, 부모 없는
   인스턴스에 `Play`, `Destroy`한 Tween 객체에 `Play` 전부 `ok`. **던지는 것은 `TweenService:Create`뿐**이다(값 타입 불일치 —
   `property named 'Position' cannot be tweened due to type mismatch`, 보간 불가 프로퍼티 — `is not a data type that can be tweened`).
   quad는 `Create`를 옛 트윈을 건드리기 전에 부른다(`H-406`). 그래서 `H-874`가 남겨 둔 "엔진 트윈 경로의 `Play` 예외" 구멍은 실측으로는
   닿지 않는다.
3. **한 `Completed` 연결의 에러는 다른 연결을 막지 않는다** — 첫 연결이 던져도 둘째가 돌았다. 순서는 연결 순서의 **역순**으로 관측됐다
   (`second,first`) — 엔진은 연결 사이 순서를 약속하지 않는다.
4. **같은 프레임에 끝나는 트윈들의 통지 순서는 정해져 있지 않다** — 한 번은 생성 순서(1..6, `Play`는 6..1로 했다), 다른 실행에서는 1번
   통지 안에서 2~6번이 이미 통지된 상태였다.
5. **통지 대기 창(`H-581` — `PlaybackState`는 `Completed`인데 통지가 아직)은 사용자 코드에서 보이지 않았다** — 같은 프레임에 끝난 형제
   트윈의 통지 안(다섯 모두 이미 통지됨), 프레임 신호 여섯(PreRender·PreAnimation·PreSimulation·PostSimulation·Heartbeat·RenderStepped)
   어디서도 0회. quad의 `settle`이 그 창을 `Completed`로 정산하는 코드는 방어로 남되(해가 없음), 실기기에서 그 창에 quad의 동기 코드가
   들어가는 경로는 이번에 찾지 못했다.

## 함의 (메인, 결정 아님)

- `H-874`의 남은 구멍은 닫아도 된다(실측 2). 코드 변경 없이 `Property.luau` 주석에 근거를 적는다.
- 교체 창은 `Completed`, 철거 창은 `Cancelled`라는 비대칭(Q99 c)은 관측되지 않은 창에서만 갈린다(실측 5) — 정의 문장을 정할 때 이 비대칭에
  무게를 두지 않아도 된다.
- 엔진 통지 경로의 `Completed`는 엔진 연결 스레드에서 돌아 던져도 격리된다(실측 3). 동기 경로(`Started`, 스냅의 `Completed`, 교체·철거의
  정산 콜백)는 `process` 안에서 quad가 직접 부르므로, 던지면 사용자의 `:Set`까지 올라간다 — 두 경로의 에러 전파가 다르다는 것을 문서에
  적을 자리다.
