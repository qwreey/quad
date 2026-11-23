---
format: 1
title: devui `ColorModel.luau`(material 사본)에 `@copy-of` 표시 + 원본 대조 시험을 달까?
description: devui `ColorModel.luau`(material 사본)에 `@copy-of` 표시 + 원본 대조 시험을 달까? 답 a) 표시 + 대조 시험(킷 게이트에)
status: archived; answered a) 표시 + 대조 시험(킷 게이트에)
id: Q9
urgency: later
recommended: a
created: 2026-11-19T08:39:57.054Z
answered: 2026-11-23T01:07:17.255Z
answer: a
---

# Q9. devui `ColorModel.luau`(material 사본)에 `@copy-of` 표시 + 원본 대조 시험을 달까?

## 맥락

- 킷 주석 에이전트 발견: `kits/roblox-devui/src/ColorModel.luau`는 `kits/roblox-material/src/ColorPicker/ColorModel.luau`의 복사본인데 표시가 없다. 킷은 서로 의존하지 않는 별도 패키지라 import로 합칠 수 없다.
- 하네스 code-reuse 규칙: import 못 하는 사본은 `@copy-of: <path>` 표시를 달고 시험으로 원본과 비교한다(안 그러면 두 사본이 조용히 갈라진다).
- 지금 두 파일이 같은지부터 확인해야 한다(이미 갈라졌으면 어느 쪽이 정본인지 결정 필요).

## 선택지

- a) 표시 + 대조 시험(킷 게이트에)
  갈라짐을 기계가 잡음
- b) 표시만
  싸지만 갈라져도 모름
- c) 그대로
  두 킷이 일부러 따로 갈 수 있음

**권장 a) 표시 + 대조 시험(킷 게이트에)**
색 변환은 두 킷이 같은 결과를 내야 하는 순수 함수라 갈라지면 버그다.

## 답

a
