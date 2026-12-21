---
format: 1
title: 공개 타입의 호버 문서 주석 계획 — 쓰는 사람용 한두 줄, 설계 메모는 호버 밖으로
description: "quad-types의 공개 타입 75개 중 30개, 필드 284개 중 221개에 문서 주석이 없고, 있는 것도 설계 메모가 섞여 있다. 외부 편집기(luau-lsp) 기준으로 쓰는 사람용 주석을 달아 4.1.1에 싣기로 했고 급하지 않다. Studio 편집기는 주석을 다르게 보여 줘서 Studio 안 편집은 비권장 경로로 둔다(사용자 결정). 착수 전"
status: active
---

# 공개 타입의 호버 문서 주석 계획

## 1. 왜

- 4.1.0 게시 준비 중에 사용자가 물었다: *"quad-types 안에 문서주석 --- 가 없는게 생각보다 많은데 이건 어떻게 생각해?"*
- 호버와 자동 완성은 문서 사이트보다 먼저 닿는 문서다. 시작하기를 읽지 않고 더듬는 사람에게는 이것이 전부다.

## 2. 지금 상태 (2026-12-21, `quad-types/src/init.luau`, 4.1.0)

- 내보내는 타입 75개 중 30개에 `---` 주석이 없다: SlotMarker, TagMarker, AttrMarker, ObserverMarker, EffectMarker, Detach, KeyGone, MapperRoot, EpochSet, Ref, PostRef, RefInMarker, RefMarker, RefIn, State, GateSetup, DebounceOptions, ThrottleOptions, Context, ContextConstructor, NumOp, Operator, Tag, Attr, AttrConstructor, AttrKeyObject, SlotElement, SlotItem, SlotListOpts, CheckedQuad.
- 타입 안의 필드(메서드 포함) 284개 중 221개에 없다.
- 있는 `---` 주석 중 상당수는 설계 메모다. 예: `State.Compute`에 호버하면 "deps are `...any`: narrowing positions with a type pack `D...` twisted callback dep inference…"가 뜬다. 왜 그렇게 짰는지는 알려 주지만 무엇을 하는지는 알려 주지 않는다.
- 파일은 1,021줄이다. 주석을 달면 1,300줄쯤 된다.
- `quad-roblox-types`와 킷 둘(devui, material)의 공개 타입은 아직 세지 않았다.

## 3. 닫힌 것 (사용자 결정, 2026-12-21)

- **4.1.0은 그대로 게시하고, 주석은 4.1.1(패치)로 싣는다.** 주석만 바뀌는 변경이다.
- **급하지 않다.** 사용자: *"문서주석 다듬기는 사실상 추가적 편의 일일 뿐이라 천천히 해도 되지 않을까 싶어. 계획만 적어 잡아두자."*
- **외부 편집기(luau-lsp)를 기준으로 쓴다. Studio 안에서 편집하는 것은 비권장 경로로 둔다.** 사용자가 Studio에서 본 것:
  - `---` 주석이 Studio에서는 의미가 없다.
  - 선언 위에 붙은 `--` 주석이 전부 자동 완성에 표시된다.
  - 타입 안쪽 필드에 단 주석은 아예 뜨지 않는다.
  - 사용자: *"같은 luau-lsp를 끌어가 쓰는데, 동작을 완전 다르게 만들어버린 roblox studio측 잘못이라서. 그래서 studio내에서 편집하는건 비 권장 경로로 둬야할 듯 해."*
  - 위 셋은 사용자 관찰이고 메인은 재지 않았다.

## 4. 할 일 (착수하면)

1. 공개 타입과 메서드마다 `---` 한두 줄을 단다. 무엇을 하는지와 무엇을 돌려주는지를 적는다. 레퍼런스(`docs/reference/`)의 "동작" 문장을 영어로 줄여 옮긴다.
2. 지금 `---`로 적힌 설계 이유는 호버에서 뺀다. 내용은 지우지 않는다. 어디로 옮길지는 5절의 첫 항목이 정한다.
3. 안쪽 표기용 타입(EpochSet, MapperRoot, CheckedQuad, `__quad` 팬텀 필드)은 건너뛰거나 "internal" 한 줄만 단다.
4. `quad-roblox-types`와 킷 둘의 공개 타입을 세고 같은 방식으로 한다.
5. 에이전트 하나에 초안을 맡기고, 메인이 레퍼런스와 대조해 검토한다. 주석 규칙은 `rules/source-comments.md`(`-- Ref:` 줄은 `---` 블록 위).

## 5. 열린 것

- **설계 메모를 어디로 내릴까.** `--` 일반 주석으로 선언 위에 두면 luau-lsp 호버에서는 빠지지만, 사용자 관찰대로라면 Studio 자동 완성에는 오히려 전부 뜬다. Studio를 비권장으로 두기로 했으니 감수할지, 선언과 빈 줄로 떼어 둘지, 타입 본문 밖(파일 머리나 `base/` 문서)으로 옮길지를 정해야 한다. 빈 줄로 떼면 Studio가 붙은 주석으로 보지 않는지는 재 봐야 안다.
- **문서에 "Studio 안 편집은 비권장"을 어디에 어떻게 적을까.** 후보는 시작하기 00장(설치)의 편집기 절이다. 문안은 사용자 결정이다.
- **`quad.rbxmx`(GitHub Release)를 4.1.0에도 올릴지.** 사용자: *"rbxmx 는 안 올렸는데. 이거 올리는게 좋긴 하겠더라."* 올리는 일은 사람 몫이다(`HUMAN_TODO.md` 22번). Studio 안 편집을 비권장으로 두면 이 파일의 쓰임(Studio에서 바로 열기)을 어떻게 안내할지도 같이 걸린다.
- **파일 길이.** 주석을 달면 `quad-types/src/init.luau`가 1,300줄쯤 된다. 타입끼리 서로 참조해서 나누는 것은 따로 따질 일이다.

## 6. 같이 재 볼 것 (주석과는 별개, 사용자 관찰)

- **`q.Elem ""`에서 클래스 이름 자동 완성이 뜨지 않거나 매우 느리다.** `Frame`을 넣은 뒤 그 아래 props 자동 완성은 된다. 사용자: *"뭔가 luau-lsp버전이 달라지면서 속도가 느려진건가? 모르겠더라. 여럿 재봐야할 것도 있는것 같아."*
  - 어느 편집기(Studio인지 외부인지), 어느 luau-lsp 버전에서인지부터 확인한다.
  - 4.0.0과 4.1.0의 차이인지(메서드 필드 `read`화, 마커 전환)도 갈라 본다.
  - 앞선 편집기 실측은 `audit/studio/studio-editor-probe-2026-09-26/`에 있다.
