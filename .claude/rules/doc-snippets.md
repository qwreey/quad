---
paths:
  - "docs/**/*.md"
  - "scripts/doc-snippets.py"
  - "scripts/doc-snippets-runshim.luau"
---

# 문서 luau 블록 게이트

> 이 규칙은 2026-11-23 `.claude/conventions.md`에서 그대로 옮겼다(사용자 결정 — q:doctor 진단의 상시 로드 다이어트). 옮기기 전 전문은 `archive/conventions-2026-11-23.md`.

- **⭐ [2026-11-10 신설 — 사용자 결정, round16 §2′] 문서 luau 블록은 test.sh 게이트가 검사한다(`scripts/doc-snippets.py` — 뜻과 판정의 소스는 그 머리 주석).** 사용자: *"세 결정 다 의견대로 가자"*(표기 = 펜스 정보 문자열, 시작하기는 nonstrict 그대로 두고 파싱 + mock 실행만, how-to·레퍼런스는 신 솔버 strict + mock 실행) — nonstrict는 신 솔버가 사실상 아무것도 보고하지 않아서다(1.70.1 실측, `docs/how-to/08-migrating-from-v1.md` 7절 끝 문단). 표시는 닫힌 어휘 넷 — `continue`(같은 파일 앞 블록에 이어 붙임)·`skip`(검사도 실행도 안 함, 다른 표시와 같이 쓰지 않음)·`no-run`(검사만)·`error=QuadNNNN`(그 번호로 던져야 통과). 일부러 내는 타입 에러는 줄 끝 `-- 타입 에러`로 적고 그 줄에 진단이 나야 통과, 표시가 없으면 검사하며 파싱 실패는 실패(시그니처 꼴만 고정 패턴으로 빠짐), 첫 줄이 `-- 새 파일: …/Name`이고 맨 위 수준 `return`이 있는 블록은 모듈로 등록된다. 어휘 밖 표시는 `doc-check.py`가 ERROR로 막는다. 새 블록에 `skip`은 생략(`…`)이 든 조각과 정의 안 된 자리표시자에만, 앞 블록의 이름을 쓰면 `continue`. 같은 줄에 따옴표나 Expressive Code 키(title·mark·ins·del·collapse·wrap·frame 등)를 쓰지 말 것. **어휘를 늘리는 것은 사용자 결정이다**(파일을 넘는 이어 붙이기·대안 블록 건너뛰기 제안이 대기 중).
