---
format: 1
title: 지금 계획
description: 책상의 지금 계획 8단계(끝 2), 다음 S3 -O2 스펙 셋 고치기 + assertBlamesUser 줄 단언
status: active
---

# 지금 계획

- [x] S1 하네스 변경 커밋·중복 도구 걷기·세션 기록 정본화
  Q1·Q2·Q4 반영
- [x] S2 luau-lsp 최소 1.70.1 서술 정정
  Q3 — Studio 실측, 우회 코드는 그대로
- [ ] S3 -O2 스펙 셋 고치기 + assertBlamesUser 줄 단언
  Relate error level, errorutil curline, fallback 단언; 뒤에 test.sh -O2 여부
- [ ] S4 태깅 지점 리터럴 필드 함수 훑기
  src 49곳 중 태그되는 것 — -O2에서 인라인돼 위치 사라짐(실측)
- [ ] S5 runshim 큐 안정 정렬
  같은 시각 FIFO 일련번호
- [ ] S6 1.69.0 우회 코드 걷기 재측
  type-version-check tag 선검사, Surface Deny, 프라이밍
- [ ] S7 인계 미확인 항목 대조
  A5~A8, B require, C 엔진(Studio 재측 필요), D const, E Manager 분리, F 메모리
- [ ] S8 quad-types 타입 모양 후속
  research/quad-types-shape-plan.md — 사용자 결정 대기
