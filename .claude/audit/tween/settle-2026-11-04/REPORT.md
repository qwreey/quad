# 엔진에서 본 4.0.0 `settle` — `PlaybackState` 동기 읽기를 뺀 뒤 (2026-11-04)

`quad-roblox/src/Handlers/Property.luau`의 `settle`에서 동기 읽기를 빼고, 끝남을 엔진 `Completed` 통지로만 판별하게 한 변경(`research/tween-callback-structure.md` §11)을 실제 엔진에서 확인했다. 데스크톱 Studio Play 클라이언트, 커밋 `0fb5f44f`를 quad-test에 싱크한 빌드, 스크립트 `probe.luau`. 결과는 실패 0(4.1초).

## 사실

1. 자연 종료는 `Started` 1·`Completed` 1·`Cancelled` 0, 끝난 뒤의 교체는 아무것도 부르지 않는다(S1). 도는 중 교체의 동기 순서는 옛 `Started` → 옛 `Cancelled` → 새 `Started`이고, 옛 트윈의 늦은 `Completed`는 오지 않는다(S2).
2. 도는 중 철거는 `Cancelled` 1, 늦은 `Completed` 없음(S3). 끝난 뒤 철거는 추가 콜백 없음(S4). 도는 중 `q.dispose`는 어느 콜백도 없음(S11).
3. **끝나는 순간 근처에서 교체해도 콜백은 정확히 하나다** — 프레임 40개를 Heartbeat에서 교체 시점을 0.07~0.13초로 벌려 교체(Time 0.1): `Completed` 21, `Cancelled` 19, 둘 다거나 없는 경우 0(S5). 교체 때 값이 이미 목표였던 21개는 전부 `Completed`를 이미 받은 뒤였다 — 값이 목표인데 통지가 아직인 경우는 0이었다.
4. 끝난 콜백 없는 트윈을 교체해 `Cancel`이 한 번 더 불려도 값은 움직이지 않고, 다음 트윈은 옛 목표에서 이어진다(S7). `Reverses`는 시작값에 머문다(S8). `Override = "Finish"`는 옛 목표로 스냅하고 옛 트윈은 `Cancelled`다(S9). `Completed`에서 다음 트윈 잇기는 끝까지 돈다(S10).
5. **같이 시작한 같은 길이의 형제를 첫 `Completed` 안에서 교체하면 나머지는 `Cancelled`다** — 6회 모두. 그 순간 형제는 값이 목표에 안 닿았고 엔진 상태도 `Completed`가 아니었다(엔진만으로 6회 같은 결과; 그 순간 상태가 `Completed`이면서 통지가 대기 중인 형제 0). 즉 관측된 것은 통지 대기 창이 아니라 아직 안 끝난 트윈이다. 첫 통지는 6회 모두 마지막으로 만든 6번 트윈이었다.

## 함의 (메인)

사용자 결정("끝남은 `Completed`가 나왔는가, 그 전 교체·철거는 `Cancelled`")이 실제 엔진에서 그대로 관측됐다. 통지 대기 창은 이번에도 사용자 코드에서 보이지 않아, `CHANGELOG.md` [4.0.0]의 "실측에서 끼어든 경우 없음"이 유지된다.

앞선 `audit/tween/premises-2026-10-22/` 사실 4는 "1번 통지 안에서 2~6번이 이미 통지됨"을 본 실행도 적었다. 이번 6회는 첫 통지가 마지막 트윈(6번)이고 나머지는 아직 안 끝났다 — 형제가 정확히 같은 프레임에 끝났는지는 재지 않았지만, 그 사실의 "순서는 정해져 있지 않다"와 어긋나지 않는다. 같이 시작한 형제가 `Completed`를 받을지 `Cancelled`를 받을지에 기대면 안 된다.
