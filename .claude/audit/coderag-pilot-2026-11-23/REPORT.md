---
format: 1
title: coderag 시범 — base/와 conventions.md 헤딩·프론트매터 전후 검색 품질
description: 헤딩·프론트매터만 넣어(본문 불변) 보류 질문 상위 3 적중이 11/24에서 17/24로, conventions는 0/6에서 5/6으로; base는 절 크기가 주로 줄었다. ####는 coderag가 절로 안 본다.
keywords: [coderag pilot, 검색 품질, frontmatter backfill, heading split, held-out questions]
---

# coderag 시범 — base/와 conventions.md (2026-11-23)

사용자 결정(desk Q10): `base/` 37개와 `conventions.md`에 프론트매터와 헤딩을 넣고 전후로 검색 품질을 잰다. 사용자: *"되돌린다 하더라도 프론트메터만 지우면 되고, 문서의 정리는 이게 없더라도 필요한 거니까"*.

## 한 일

- opus 에이전트 다섯이 파일 묶음을 나눠 맡았다(같은 체크아웃, 파일 겹침 없음, 커밋은 메인).
- 넣은 것: 프론트매터(`format`·`title`·`description`·`keywords`·`status`, conventions는 `kind: guide`, base/README는 `kind: index`), 새 `##`/`###` 헤딩, 볼드 절 제목을 같은 글자의 헤딩으로 올리기, 기존 `####`를 `###`로(낱말 그대로).
- 본문 불변: `check_body.py`가 HEAD와 문자 흐름을 대조한다(공백·`#`·`*` 무시, 차이는 새 헤딩 글자로만 덮여야 함). 38개 전부 통과. doc-check ERROR 늘지 않음(인계 파일 1건만).

## 측정

`measure.py` — 질문마다 `coderag search --layer project --limit 3`, 정답 파일의 결과 줄 범위에 앵커 줄이 들면 적중.

| 질문 세트 | 전 | 후 | 정답 덩어리 토큰 중앙값 |
|---|---|---|---|
| 메인이 만든 22개(`questions.json`) — 에이전트가 작업 중 봤고 하나는 이 질문에 맞춰 헤딩을 바꿈 | 11/22 | 20/22 | 2.9k -> 2.4k |
| 보류 24개(`heldout-questions.json`) — 정리 전 사본만 읽은 신선한 sonnet이 작성 | 11/24 | 17/24 | 4.1k -> 2.4k |
| 그중 conventions 6개 | 0/6 | 5/6 | |
| 그중 base 18개 | 11/18 | 12/18 | |

정리 전 측정은 `git archive HEAD .claude`를 `/tmp/headcopy`에 풀어 따로 색인해 같은 스크립트로 쟀다(`PILOT_ROOT`).

## 읽은 것

- **conventions.md가 가장 크게 좋아졌다.** 헤딩 없는 규칙 목록이라 아무 절도 잡히지 않던 문서가, 묶음 헤딩 16개와 프론트매터로 거의 다 찾아진다.
- **base는 적중보다 덩어리 크기가 개선됐다.** 큰 절: lifecycle-pattern 30k -> 6.5k, dispatch-core-plan 22k -> 5.9k, effect-plan 17k -> 6k, bind-system-plan 16k -> 4.1k, debounce-throttle-plan 파일 통째 49k -> 최대 3.9k. 놓친 base 문항(Context Get 없을 때, Tag 불변 연산 해법, Revision 올리는 주체 등)은 답이 긴 문단·리스트 항목 안에 있어 헤딩으로도 안 잡힌다.
- **문서 단위로 맞을 때 범위가 문서 통째가 된다.** 프론트매터 키워드가 문서 전체와 맞으면 결과가 `effect-plan.md:1-1162`(49k)처럼 문서 전 범위다. `coderag get`은 큰 문서에 목차를 주므로 읽는 쪽이 한 번 더 내려가면 되지만, 측정의 "덩어리 토큰"은 그만큼 크게 나온다.
- **coderag는 `##`와 `###`만 절로 본다**(`coderag-mdfm/src/lib.rs`, 메인이 최소 파일로 재현). 첫 헤딩 앞 머리말과 `####` 아래 글은 어느 절에도 들지 않는다 — debounce-throttle-plan이 49k 한 덩어리로 나온 원인.

## 남은 것

- `coderag lint` 경고(총 약 70건): "리스트·표·코드로 시작하는 긴 절에 `summary:` 메타 줄이 없다". 본문 한 줄 추가라 이번엔 뺐다.
- 쪼갤 수 없는 덩어리: 코드 펜스 하나(slot "파괴" 20.9k, architecture 소스 트리 18.5k)와 리스트 항목 하나(ref "`Ref` API 모양" 15.4k), base/README 색인 표 47k.
- 원래 있던 결함: state-epoch-plan의 닫는 펜스 뒤에 글이 붙어 펜스가 안 닫힌다(그 아래 절이 색인에서 빠짐).
- 절 단위 보관 후보(`status: archived` 메타): typing-limits 5절(폐기된 접근), lifecycle-pattern (1-1)(역전됨), debounce 3·4절의 철회분, claim 10절의 해소분.

## 파일

`questions.json`·`heldout-questions.json`(질문과 정답 앵커), `measure.py`, `check_body.py`, `result-*.json`(측정마다 질문별 순위·덩어리·상위 3).
