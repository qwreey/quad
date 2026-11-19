---
format: 1
title: luau-lsp 최소 버전을 1.70.1로 올리고, 1.69.0 한정 우회 서술·코드를 걷을까?
description: luau-lsp 최소 버전을 1.70.1로 올리고, 1.69.0 한정 우회 서술·코드를 걷을까? 답 b) 1.70.1로 올리고 서술 정정 → 우회 코드는 따로 재 보고 걷기
status: archived; answered b) 1.70.1로 올리고 서술 정정 → 우회 코드는 따로 재 보고 걷기
id: Q3
urgency: soon
blocks: typing-limits A절 정정, 우회 코드 정리
recommended: b
created: 2026-11-19T07:15:45.683Z
answered: 2026-11-19T07:38:46.444Z
answer: b
---

# Q3. luau-lsp 최소 버전을 1.70.1로 올리고, 1.69.0 한정 우회 서술·코드를 걷을까?

## 맥락

**최신 Studio Script Analysis 실측(2026-11-19, quad-test)** — CLI(1.70.1)와 같은 결과:
- type function 안에서 바깥 타입 별칭 참조 됨(A1), `Box(t)` 제네릭 별칭 호출 됨
- `types.optional` 있음(A2)
- **pcall 됨**(A3) — `error("x")`를 잡고 다른 갈래를 돌려줌
- `error()` 진단이 보임(A4) — `'Err' type function errored at runtime: … custom diag here`
- 다른 선언 제네릭 함수 최소 꼴 대입 통과(A9)
- 대조(일부러 낸 타입 에러)는 정상 보고 — 거짓 클린 아님

그러니 "pcall 불가"·"error() 진단 안 보임"은 1.69.0에만 맞고, Studio 기준으로는 이미 낡았다. 올리면 고칠 자리: `typing-limits.md` §8.18 등, `type-version-check/src/init.luau`, `quad-roblox-types/src/Surface/init.luau` 머리, `surface-plan.md`, 프라이밍 서술. 우회 코드를 실제로 걷을지는 걷은 뒤 게이트로 재 본다(서술 정정과 코드 단순화는 따로 커밋).

곁 관측: quad-test에 3.4.0 시절 킷 사본이 남아 있어 Analysis에 옛 에러(AnimateInfo 불일치, too complex)가 60건 뜬다 — 현재 코드 문제 아님, 킷 Studio 확인 때 다시 싱크하면 된다. 프로브 스크립트는 지웠고 빈 Folder `ServerStorage.QuadQ3Probe`만 남았다(MCP가 끊겨 폴더 삭제는 못 함 — 지워 주시면 됨).

## 선택지

- b) 1.70.1로 올리고 서술 정정 → 우회 코드는 따로 재 보고 걷기
  공식(Studio)이 이미 그 동작, 사용자 기준과 일치
- a) 1.69.0 유지, 서술만 버전 한정
  설계 변경 없음

**권장 b) 1.70.1로 올리고 서술 정정 → 우회 코드는 따로 재 보고 걷기**
기준을 Studio로 둔다는 사용자 의견대로면, Studio가 1.70.1과 같이 동작하니 1.69.0을 붙들 이유가 없다.

## 코멘트

- 2026-11-19T07:21:36.094Z user: luau 는 대부분 최신 버전으로 유지되는게 일반적인 관행. roblox studio 에서도 일반적으로 빠르게 버전을 범핑해주기 때문에, 기준은 roblox studio 에서 그것이 작동하느냐가 되어야 한다고 생각함. 실제로 공식이기도 하고, 공식이 업데이트 했다면 우리 또한 그 공식 버전에 맞게 최소 버전을 올리더라도 무방함. 이것은 실측을 먼저. quad-test 를 올려두었고 방금 켜진 Roblox Studio 로써 최신인 상태. script 분석기는 사용할 수 있도록 열어두었음.
- 2026-11-19T07:23:21.772Z agent: 알겠습니다 — 기준을 "최신 Studio Script Analysis에서 되는가"로 바꿉니다. 지금 Studio에서 A1~A4·A9 프로브(바깥 별칭 참조, types.optional, pcall, error() 진단, 제네릭 함수 대입)와 type-version-check·Surface가 기대는 동작을 재 보고, 통과하면 최소 버전을 1.70.1로 올리는 쪽으로 다시 올리겠습니다.
- 2026-11-19T07:29:56.424Z agent: 결정을 다듬음: 질문 고침, 배경 고침, 선택지 b, a 고침, 권장 a → b, 권장 이유 고침, 나중 → 곧, 기다리는 것 고침

## 답

b
