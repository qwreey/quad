---
format: 1
title: "rur 플레이그라운드: 다음 단계로 무엇을 할까?"
description: "rur 플레이그라운드: 다음 단계로 무엇을 할까? 답 a) scratch에 소프트웨어 Vulkan을 풀어 PNG를 뽑아 본다(시스템 설치 없음), 그 뒤 문서 스크린샷부터"
status: archived; answered a) scratch에 소프트웨어 Vulkan을 풀어 PNG를 뽑아 본다(시스템 설치 없음), 그 뒤 문서 스크린샷부터
id: Q22
urgency: later
blocks: rur 플레이그라운드 다음 단계
recommended: a
created: 2026-11-23T08:05:05.402Z
answered: 2026-12-14T07:08:26.506Z
answer: a
---

# Q22. rur 플레이그라운드: 다음 단계로 무엇을 할까?

## 맥락

**실측 결과.** 레포 밖 `quad-scratch/rur-probe/`에서 rur를 빌드해 확인했습니다. quad 4.0.0은 rur 위에서 돕니다. 시작하기 카운터(01·02·04장 코드)로 다음을 모두 확인했습니다. 보고서는 `quad-scratch/rur-probe/REPORT.md`에 있습니다.
- 에러 없이 로드됩니다.
- `Frame`과 라벨, 버튼 트리가 레이아웃됩니다.
- `count:Set(5)`가 반영됩니다.
- 버튼 클릭을 흉내 내면 `Activated`가 돌아 6이 됩니다.

**걸림돌 넷.**
- **Reflection 공백.** emulator가 `ReflectionService:GetPropertiesOfClass`·`GetEventsOfClass`를 구현하지 않았습니다. quad-roblox는 프로퍼티 핸들러와 이벤트 핸들러에서 이 둘을 부릅니다. 프로브에서는 emulator가 가진 Studio API 덤프로 만든 대체물(shim)을 끼워 넘겼습니다. 정식으로 풀려면 upstream에 구현을 요청하거나, quad-roblox에 대체 경로를 두어야 합니다. 뒤쪽은 quad 설계 변경입니다.
- **PNG를 못 뽑음.** 이 기계에는 GPU도 소프트웨어 Vulkan(lavapipe)도 없어서 그림 파일을 만들지 못했습니다. 레이아웃 JSON만 나왔습니다. 시스템 패키지를 설치하거나, Arch 패키지를 scratch에 풀어 환경 변수(`VK_ICD_FILENAMES`)로 가리키면 될 가능성이 높습니다. rur CI가 리눅스에서 이 방식으로 PNG를 뽑습니다.
- **점 폴더.** pesde의 `.pesde` 폴더가 rur 마운트에서 보이지 않아, 프로브는 폴더 이름을 바꿔 넘겼습니다.
- **라이선스·폰트.** rur와 emulator는 GPL-2.0-or-later이고 컴파일 산출물은 GPL-3.0-or-later입니다. Roblox 폰트는 Studio 설치본에서 복사해야 하고 공개 배포가 금지입니다. 그래서 wasm을 사이트에 싣는 길은 라이선스와 폰트를 먼저 정리해야 합니다. 빌드할 때 PNG나 영상만 뽑아 싣는 길은 이 부담이 거의 없습니다.

**제 의견은 a입니다.** 먼저 scratch에서 PNG가 나오게 만들어, 튜토리얼 화면이 실제로 Roblox처럼 그려지는지 눈으로 봅니다. 이 단계는 시스템을 건드리지 않습니다. 그 그림이 Studio와 맞으면 문서에 "실행하면" 스크린샷을 싣는 것부터 시작하고, wasm은 그다음에 라이선스와 함께 따로 정합니다.

Reflection 공백은 어느 길로 가든 남습니다. emulator 레포에 이슈를 내는 것은 외부에 글을 쓰는 일이라 직접 하실 일입니다. 원하시면 이슈 초안을 써 두겠습니다.

## 선택지

- a) scratch에 소프트웨어 Vulkan을 풀어 PNG를 뽑아 본다(시스템 설치 없음), 그 뒤 문서 스크린샷부터
  가장 가볍고 되돌리기 쉽다. 라이선스·폰트 부담이 거의 없는 길의 첫걸음
- b) 시스템에 vulkan-icd-loader와 vulkan-swrast를 설치해 PNG를 뽑는다
  a와 같은 결과. 컨테이너 환경을 바꾼다
- c) PNG는 건너뛰고 rur web(wasm) 빌드를 바로 시도한다
  플레이그라운드에 가장 가깝다. emscripten 설치가 필요하고 GPL·폰트 문제는 그대로 남는다
- d) 여기서 멈추고 결과만 기록해 둔다
  문서 다듬기가 먼저라면

**권장 a) scratch에 소프트웨어 Vulkan을 풀어 PNG를 뽑아 본다(시스템 설치 없음), 그 뒤 문서 스크린샷부터**
시스템을 건드리지 않고 "실제로 그려지는가"를 먼저 확인할 수 있습니다. 결과가 좋으면 라이선스 부담이 없는 정적 스크린샷부터 쓸 수 있습니다.

## 코멘트

- 2026-12-14T07:08:20.098Z user: 이건 천천히 시도해봐도 되지 않을까 싶네. 거창한걸 만드는게 아니라 코드가 돌아가는 정도만 나와서, 확인해가며 쓸 수 있는 정도만 되면 되니까. 근데 이건 나중에 하자. 지금은 보류
- 2026-12-14T07:08:31.358Z agent: 알겠어요. 방향(a: 시스템 설치 없이 scratch에서 PNG부터, 코드가 도는 것만 확인할 수 있을 정도로)만 적어 두고 지금은 손대지 않을게요. 다시 꺼내실 때 이 문항에서 이어 가요.

## 답

a
