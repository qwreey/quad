# rur(r-interface) 플레이그라운드 재확인, 2026-12-21

> 스냅숏. 앞선 실측은 `audit/rur-probe-2026-11-23/REPORT.md`. opus 에이전트가 상류 코드를 읽고 보고한 것을 메인이 옮겼다 — 첫 회차는 코드만 읽었고, 같은 날 메모리 여유가 생겨 이어서 네이티브 빌드와 실행까지 쟀다(맨 아래 "이어서 잰 것").

사용자: *"플레이그라운드 실험도 배경 작업으로 하나 위임해서 작업하고 있는건 어때? 권장대로 해보고 rur web 빌드도 해보는것도 나쁘지 않을지도. 또 저 말이 나왔을 때에서 지금이랑 시간이 꽤나 지나서 다시 확인해보는게 필요할 수도 있어."*

## 한 달 사이 바뀐 것 (상류 코드·문서를 읽은 것)

- 이름이 바뀌었다: roblox-ui-renderer → r-interface(v0.32.0, 4주에 783커밋), roblox-engine-emulator → r-engine(v0.35.0, 2082커밋). 옛 이름은 더 읽지 않는다(스토리 ScreenGui `RURStory` → `RInterfaceStory`).
- `ReflectionService:GetPropertiesOfClass`/`GetEventsOfClass`가 구현됐다(r-engine 01c5558b, 2026-11-27). 돌려주는 항목에 quad가 읽는 `Name`·`Permits.Write`가 있다. 지난번의 shim은 필요 없어 보인다.
- 점으로 시작하는 폴더(`.pesde`)가 마운트된다(r-engine ff4f1a38, r-interface 0cc22cb). 지난번의 이름 바꾸기도 필요 없어 보인다.
- 라이선스: 소스는 GPL-2.0-or-later 그대로. 다만 배포하는 빌드는 GPL-3.0-or-later로 내고 대응 소스를 제공하라고 상류가 적어 두었다(Apache-2.0 전용 crate를 링크해서 — 지난 보고서에서 빠진 사실).
- 폰트: 2026-12-16부터 web 묶음에 Studio 폰트를 넣지 않는다. 대신 내장 폰트 패밀리로 쓴 글자는 그려지지 않는다. 클라우드 폰트(`rbxassetid`)는 묶음에 들어간다.
- 미리 빌드된 wasm이나 npm 패키지는 없다. 릴리스에는 네이티브 zip만 있고 web 빌드는 상류 CI에도 없다.
- web 호스트: `RInterfaceHost.load({base, canvas})` → `mount(i)` → `start()`. WebGL2, 단일 스레드(COOP/COEP 불필요). 고친 소스를 다시 돌리는 전용 API는 없지만 Emscripten 메모리 파일 시스템에 써넣고 다시 mount하면 될 것으로 보인다(추론). 묶음은 탐색 실행 때 require된 모듈만 채운다.

## 이어서 잰 것 (같은 날, 소스에서 빌드)

- **네이티브 빌드 성공**: r-interface v0.32.0 태그를 `cargo build --release --locked -j 1`로, 17분, cargo 몫 2~3 GB(추정). 받은 릴리스 바이너리는 권한 분류기가 실행을 막아 쓰지 않았다.
- **quad 4.1.0 카운터가 손질 없이 돈다(실측)**: shim 없이, `.pesde` 이름 그대로. 로드 에러 0, unemulated 목록 0, 트리·`count:Set(5)`·클릭 뒤 "카운트: 6"까지 지난번과 같다. require된 96개 파일 중 92개가 `.pesde/` 경로. 실행 0.07초, 100 MiB.
- **폰트(실측)**: 기본 폰트(LegacyArial)의 글자는 그려지지 않는다 — "no Roblox Studio fonts were found".
- **web(wasm) 빌드는 미완**:
  - v0.32.0은 상류 엔진이 wasm 대상에서 컴파일되지 않는다(에러 6개 — `bundles` feature로 막힌 모듈을 조건 없이 참조, wasm32에서 정수 타입 불일치). web 빌드가 상류 CI에 없어 2026-12-07 무렵부터 깨져 있는 것으로 보인다. main도 같은 줄이 있다(추론).
  - 깨지기 전 마지막 태그 v0.22.0은 컴파일은 통과했지만, 마지막 fat LTO 링크가 메모리를 4 GiB 가까이 먹어 한도 앞에서 멈췄다.
  - 그래서 wasm 크기, Cloudflare Pages 25 MiB 대조, 묶기는 못 했다.
- 묶기 도구는 `--roots`(places) 방식만 써서, 그 꼴의 프로젝트 배치를 따로 만들어 네이티브로 도는 것까지 확인했다.

## 못 한 것

- wasm 산출물과 브라우저 확인. 고친 코드를 그 자리에서 다시 돌리는 것은 여전히 코드를 읽은 추론이다.

## 사용자가 정할 것

- wasm을 얻는 길: v0.22.0에서 LTO를 줄여 빌드(메모리는 줄고 산출물은 커진다), 메모리 여유가 4 GiB를 훨씬 넘을 때 그대로 다시 빌드, 최신에 로컬 패치, 상류에 web 빌드가 깨졌다고 알리기(외부 보고).
- 폰트: 예제만 클라우드 폰트로 바꿀지, 글자 없이 받아들일지.
- GPL-3 빌드를 MIT 프로젝트의 문서 사이트에 실을지, 빌드 때 그림만 만들지.

스크래치(레포 밖): `/code/Projects/quad-scratch/rur-probe-2026-12-21/`(6.9 GB — 상류 클론, 네이티브 빌드와 바이너리, emsdk 1.7 GB, quad 4.1.0을 얹은 프로젝트와 `setup.sh`, 빌드 스크립트와 로그).
