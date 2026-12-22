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

## 브라우저까지 (2026-12-22, 사용자가 다른 노드에서 빌드해 가져옴)

사용자가 메모리가 넉넉한 노드에서 v0.22.0의 web 모듈(6분)과 네이티브(2분 40초)를 빌드해 옮겼다. 필요한 패키지는 상류 릴리스 워크플로의 목록(build-essential, pkg-config, libxkbcommon-dev, libwayland-dev, libx11-dev, libxrandr-dev, libxi-dev, libxcursor-dev, libgl1-mesa-dev, libudev-dev)과 emsdk 6.0.10, `rustup target add wasm32-unknown-emscripten`.

- **묶음 크기(실측)**: 합계 11.3 MB — 엔진 wasm 10.1 MB(gzip, 풀면 31.1 MB), quad와 카운터 예제 묶음 1.0 MB, 로더·호스트 0.2 MB. 가장 큰 파일이 Cloudflare Pages 한도(25 MiB) 안이다.
- **묶기 도구는 Studio 설치를 요구한다**(v0.22.0). 폰트 폴더가 빈 자리를 `RUR_ROBLOX_CONTENT`로 가리켜 통과시켰다 — 묶음에 Roblox 폰트는 없다.
- **그대로는 브라우저에서 뜨지 않는다(실측)**: `panic: a thread: Os { code: 138, kind: Unsupported }`. 엔진이 `.toml`/`.yaml` 파일을 모듈로 바꿀 때 늘 스레드를 만드는데(`src/project/data_files.rs:359`) wasm에서는 스레드가 없다. 묶음에 든 빈 `pesde.toml` 18개가 걸린다(코드와 아래 우회로 뒷받침된 추론).
- **우회하면 뜬다(실측)**: 브라우저 안 메모리 파일 시스템에서 그 18개를 지우고 `host.mount(0)`을 다시 부르면 노드 5개, 진단 0, 미구현 0. 로드 약 0.5초(같은 머신), 마운트 0.17초. headless Chrome의 소프트웨어 WebGL2에서 플래그 없이.
- **화면(실측, 스크린샷을 메인이 직접 봄)**: 카드와 버튼은 그려지고 글자는 안 그려진다(폰트 없음). 버튼의 호버·눌림 색은 바뀐다.
- **입력(실측)**: 클릭하면 라벨의 Text가 "카운트: 5" → 6 → 7(장면 JSON `host.scene()`으로 확인). Luau `print`는 브라우저 콘솔이 아니라 `mount()`가 돌려주는 진단에 들어간다.
- **고친 코드를 그 자리에서 다시 돌리기가 된다(실측)**: `host.module.FS.writeFile`로 스토리 소스의 문자열을 바꾸고 `host.mount(0)`을 다시 부르니 에러 없이 바뀐 내용으로 떴고 클릭도 먹었다. 반복 마운트의 메모리 누수는 미확인.
- 끼우는 최소 코드: `rur-host.js` + canvas, `RurHost.load({canvas})` → `host.mount(0)` → 포인터 이벤트를 `host.queue(...)`로 → `host.start()`.

## 폰트 라이선스 조사 (2026-12-22, opus 에이전트가 약관·라이선스 원문과 상류 코드를 읽음 — 법적 판단은 사용자 몫)

사용자: *"한번 로블록스 폰트를 지정하는게 라이선스 상 가능한지 확인해볼까? 못 하더라도 나쁘지 않은 확인이니까"*

- **Roblox에서 받은 폰트 파일을 사이트에 싣는 것**: Roblox 소유 폰트는 문구상 안 된다. Builder font license는 용도를 Roblox 플랫폼의 UGC 제작과 그 홍보로 한정하고("solely for the purpose of creating … UGC … on the Roblox platform"), Terms of Use 3.4.1조는 "Roblox-Owned Content may not be used outside of the Services unless … expressly authorized"라고 적는다. 원본이 공개 라이선스인 폰트(Source Sans Pro, Arimo, 클라우드의 Noto CJK)도 Roblox를 거쳐 받은 사본은 ToU 9.2조("download, distribute … any Content except as expressly authorized")와 Creator Store Terms("may only obtain Assets … for the use in Roblox Studio")에 걸릴 수 있다 — 문구가 없어 불확실.
- **예제 코드에서 클라우드 폰트(`rbxassetid`)를 지정하는 것**: 숫자를 적는 것은 문제가 아니지만 묶기 도구가 그 파일을 내려받아 묶음에 담으므로 위와 같은 자리에 선다. Roblox는 클라우드 폰트가 Google Fonts 목록에서 왔다고 발표했지만 라이선스나 Roblox 밖 사용은 언급하지 않는다.
- **공개 폰트를 원출처에서 직접 받아 넣는 것**: 라이선스상 된다. Source Sans Pro·Montserrat·Noto Sans KR은 OFL 1.1(재배포 허용, 저작권 줄과 라이선스 사본을 함께 둘 것, 서브셋·형식 변환은 수정본이라 예약 이름 'Source'를 못 씀), Arimo·Roboto Mono는 Apache 2.0(라이선스 사본).
  - 상류가 이미 이 방식을 쓴다: `tools/studio-recordings/fonts.mjs`가 google/fonts에서 넷(Source Sans Pro, Montserrat, Arimo, Roboto Mono)을 받아 "대체 content 폴더"를 만든다 — "Nothing comes from a Roblox install."
  - 엔진은 `RUR_ROBLOX_CONTENT`(v0.32는 `R_INTERFACE_ROBLOX_CONTENT`)가 가리키는 폴더의 `fonts/families/<Family>.json`과 `fonts/*.ttf`를 읽는다. Gotham → Montserrat, Arial → Arimo 리디렉트가 엔진에 있고, 기본 폰트(LegacyArial)는 파일이 없으면 Source Sans Pro로 대신 그린다.
  - v0.22.0의 묶기 도구는 그 폴더의 `content/fonts`를 묶음에 그대로 담는다(이번에 빈 폴더로 통과시킨 그 자리). v0.32는 묶기 도구를 고쳐야 한다.
  - **한글은 그 넷에 없다.** 글리프 대체 순서가 파일 이름으로 고정돼 있어(Source Sans Pro → Arimo → 이모지 → 태국어·아랍어·데바나가리 → 클라우드 CJK), Noto Sans KR을 쓰려면 패밀리 JSON이 그 파일을 가리키게 해야 하고 그러면 라틴 글자 모양도 바뀐다. 가변 폰트를 엔진이 읽는지는 미확인.
- Builder Sans가 GitHub에 공개 라이선스로 풀렸다는 것은 사실이 아니다(비공식 사본, README가 Builder Font License 적용을 밝힘).
- 미확인: Studio `content/fonts`의 실제 파일 목록, 그 밖의 내장 패밀리 라이선스, 공개 폰트로 그린 글자가 Studio와 얼마나 다른지.

## 공개 폰트를 넣어 본 것 (2026-12-22, 실측)

상류 도구(`tools/studio-recordings/fonts.mjs`)로 공개 폰트 넷을 google/fonts에서 받아(44개 파일, 9.5 MB, 체크섬 확인, 라이선스 글 동봉) 묶음을 다시 만들었다.

- **글자가 그려진다**: 버튼 "+ 1"과 라벨의 ": 5"는 정상(기본 폰트 LegacyArial 자리를 Source Sans Pro가 대신). 클릭하면 화면에서 6으로 바뀐다. 스크린샷을 메인이 직접 봄.
- **한글은 네모로 나온다**: "카운트" 세 글자가 각각 빈 네모. 엔진 진단의 빠진 폰트는 클라우드 CJK 대체 폰트(123924484074402) 하나다.
- 묶음 합계 16.1 MB(폰트 없을 때 11.3 MB) — 넷의 모든 굵기를 넣은 크기라 쓰는 것만 남기면 준다. 로드 0.51초, 마운트 0.45초(같은 머신).
- v0.22.0의 묶기 도구는 폰트의 출처와 상관없이 "Roblox Studio의 폰트가 들어 있으니 공유하지 말라"는 경고를 찍는다.

## 한글 폰트를 넣어 본 것 (2026-12-22, 실측)

사용자: *"나를 한번 해보자. 안 된다면 가 로 가도 괜찮지 않을까 싶기도 해."* (나 = 기본 폰트를 Noto Sans KR로, 가 = 플레이그라운드 예제만 영어로)

- Noto Sans KR의 Regular·Bold 정적 OTF(각 4.6·4.8 MB)와 라이선스 글을 notofonts/noto-cjk에서 받아, 대체 폰트 폴더에 `fonts/families/LegacyArial.json`(두 파일을 가리킴)을 써넣었다.
- **한글이 제대로 그려진다**: "카운트: 5", 클릭하면 "카운트: 6". 잘림·넘침 없음, 폰트 진단과 빠진 폰트 목록이 모두 비었다. 스크린샷을 메인이 직접 봄. 엔진이 CFF 기반 OTF를 읽는다는 것도 이로써 확인.
- 영문과 숫자도 Noto Sans KR의 글자 모양으로 그려진다(Studio와 다름).
- 묶음 합계 23.7 MB — 공개 폰트 44개와 한글 2개를 전부 넣은 크기. 예제가 쓰는 것은 한글 Regular 하나다. 로드 0.62초, 마운트 0.43초(같은 머신).
- 스크래치: `kr-fonts/`(폰트 폴더), `bundle-kr/`(묶음), `webproject-notoml/`(`pesde.toml`을 뺀 프로젝트).

## 못 한 것

- 이 컨테이너에서의 wasm 빌드(위 절에서 다른 노드의 빌드로 대신했다). 최신 버전의 web 빌드, 인터넷 회선에서의 로드 시간, wasm 메모리 크기, 모바일.

## 사용자가 정할 것

- 글자: 폰트가 없으면 예제가 글자 없이 보인다 — 예제만 클라우드 폰트로 바꿀지, 폰트를 따로 구해 넣을지(라이선스 확인 필요), 상류 최신(Studio 폰트를 빼고 클라우드 대체 폰트를 넣는 판)이 web에서 다시 빌드될 때까지 기다릴지.
- `.toml` 스레드 패닉을 어디서 피할지: 묶을 때 빈 `pesde.toml`을 빼거나, 페이지에서 지우거나, 상류에 알리거나(최신에서 고쳐졌는지는 미확인).
- 최신 버전의 web 빌드가 깨진 것을 상류에 알릴지(외부 보고).
- GPL-3 빌드를 MIT 프로젝트의 문서 사이트에 실을지, 빌드 때 그림만 만들지.

스크래치(레포 밖): `/code/Projects/quad-scratch/rur-probe-2026-12-21/`(6.9 GB — 상류 클론, 네이티브 빌드와 바이너리, emsdk 1.7 GB, quad 4.1.0을 얹은 프로젝트와 `setup.sh`, 빌드 스크립트와 로그).
