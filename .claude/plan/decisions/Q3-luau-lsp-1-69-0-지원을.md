---
format: 1
title: luau-lsp 1.69.0 지원을 계속할까? (typing-limits의 type function 서술 정정 범위가 갈림)
description: luau-lsp 1.69.0 지원을 계속할까? (typing-limits의 type function 서술 정정 범위가 갈림) 권장 a) 1.69.0 유지 — 서술만 버전 한정
status: active
id: Q3
urgency: later
blocks: typing-limits A절 정정
recommended: a
created: 2026-11-19T07:15:45.683Z
---

# Q3. luau-lsp 1.69.0 지원을 계속할까? (typing-limits의 type function 서술 정정 범위가 갈림)

## 맥락

- 메인이 1.70.1(레포 핀)에서 최소 프로브로 확인: type function 안에서 바깥 타입 별칭 참조 가능(A1), `types.optional` 있음(A2), **pcall 가능**(A3), `error()` 진단이 보임(A4), 다른 선언의 제네릭 함수 최소 꼴 대입 통과(A9).
- A3는 1.69.0에서만 "pcall 불가"가 맞다고 인계가 적었다. 1.69.0을 계속 지원하면 `type-version-check`·`Surface`의 우회 설계는 그대로 두고 서술에 "1.69.0 한정"만 붙인다. 접으면 우회를 걷어낼 수 있는지 다시 본다.
- A9 때문에 메인이 11-10에 낸 "8.43 원인" 정정안은 보류했다(계획서 4절).

## 선택지

- a) 1.69.0 유지 — 서술만 버전 한정
  설계 변경 없음, 사용자 에디터 범위 넓게
- b) 1.70.1 이상으로 올림
  pcall 등으로 우회를 단순화할 여지

**권장 a) 1.69.0 유지 — 서술만 버전 한정**
지금 우회가 동작하고, 접는 이득(코드 단순화)은 아직 실측 전이다.

## 코멘트

- 2026-11-19T07:21:36.094Z user: luau 는 대부분 최신 버전으로 유지되는게 일반적인 관행. roblox studio 에서도 일반적으로 빠르게 버전을 범핑해주기 때문에, 기준은 roblox studio 에서 그것이 작동하느냐가 되어야 한다고 생각함. 실제로 공식이기도 하고, 공식이 업데이트 했다면 우리 또한 그 공식 버전에 맞게 최소 버전을 올리더라도 무방함. 이것은 실측을 먼저. quad-test 를 올려두었고 방금 켜진 Roblox Studio 로써 최신인 상태. script 분석기는 사용할 수 있도록 열어두었음.
- 2026-11-19T07:23:21.772Z agent: 알겠습니다 — 기준을 "최신 Studio Script Analysis에서 되는가"로 바꿉니다. 지금 Studio에서 A1~A4·A9 프로브(바깥 별칭 참조, types.optional, pcall, error() 진단, 제네릭 함수 대입)와 type-version-check·Surface가 기대는 동작을 재 보고, 통과하면 최소 버전을 1.70.1로 올리는 쪽으로 다시 올리겠습니다.
