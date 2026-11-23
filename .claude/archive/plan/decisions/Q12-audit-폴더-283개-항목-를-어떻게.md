---
format: 1
title: audit/ 폴더(283개 항목)를 어떻게 묶을까?
description: audit/ 폴더(283개 항목)를 어떻게 묶을까? 답 b) 라운드 + 주제 폴더(위 갈래)
status: archived; answered b) 라운드 + 주제 폴더(위 갈래)
id: Q12
urgency: blocking
blocks: audit 이동·색인 재작성
recommended: b
created: 2026-11-23T03:22:57.880Z
answered: 2026-11-23T03:24:46.651Z
answer: b
---

# Q12. audit/ 폴더(283개 항목)를 어떻게 묶을까?

## 맥락

**지금**: `audit/` 바로 밑에 283개(60 MB). 그중 203개가 `round13-…`(round13 원장의 E·Q 번호 실측), 나머지 80개는 날짜 붙은 주제별 폴더·파일.

**도구 사정**: coderag `category`는 문서마다 프론트매터로 다는 값인데 audit는 스냅숏이라 본문을 고치지 않는다 — 그래서 audit에선 **폴더가 곧 분류**다. `coderag records move`가 폴더를 옮기며 다른 기록의 경로를 고쳐 준다(레코드 밖 `ROADMAP.md`·`HUMAN_TODO.md`·소스 주석 1곳은 메인이 따로 고침). 이름은 날짜 접미를 그대로 둔다.

**(b)안의 갈래**(round13 밖 80개를 세어 본 결과)
- `round13/`(203), `round14/`(4) — 원장 라운드별, 접두 `round13-`는 뗀다
- `studio/`(21) — m5~m11 Studio 스모크, kit-studio, sugar·round8·round11 Studio, perf-studio, editor·docs 프로브
- `naming/`(16) — 이름 토론 원문
- `types/`(11) — type-*, decl-typefn, 표면 수렴, 마커 비대칭
- `review/`(5) — code-review-*, gemini-core
- `tween/`(4), `perf/`(2)
- 남는 11개(coderag-pilot, fable, xpcall·gcconn 검증, luau-test 첫 실행 등)는 맨 위에 그대로
- `audit/README.md`의 행은 각 폴더 `README.md`로 내려가고 맨 위 README는 폴더 한 줄씩이 된다

## 선택지

- a) round13만 audit/round13/로
  가장 적게 옮기고 난잡함의 72%가 풀림
- b) 라운드 + 주제 폴더(위 갈래)
  맨 위가 폴더 열 개 남짓 + 11개로 줄고, 찾을 때 폴더로 좁힐 수 있음
- c) 월별 폴더(2026-09/ 등)
  기계적으로 정해지지만 주제로 찾을 때는 도움이 적음

**권장 b) 라운드 + 주제 폴더(위 갈래)**
한 번 옮길 때 같이 옮기는 게 경로 재작성 비용이 한 번으로 끝난다. 주제 갈래는 이름 접두로 거의 기계적으로 갈려서 판단이 필요한 건 남는 11개뿐이다.

## 답

b
