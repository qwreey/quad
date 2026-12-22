---
paths:
  - "quad-base/src/**/*.luau"
  - "quad-roblox/src/**/*.luau"
  - "quad-roblox-types/src/**/*.luau"
  - "quad-types/src/**/*.luau"
  - "kits/*/src/**/*.luau"
  - "docs/reference/errors/**"
  - "scripts/error-codes.py"
---

# 에러 식별자 QuadNNNN

> 이 규칙은 2026-11-23 `.claude/conventions.md`에서 그대로 옮겼다(사용자 결정 — q:doctor 진단의 상시 로드 다이어트). 옮기기 전 전문은 `archive/conventions-2026-11-23.md`.

- **⭐ [2026-09-22 신설 — 사용자 결정] 새 raise 자리마다 `QuadNNNN` 식별자를 리터럴로 단다.** **[2026-11-04 사용자 결정] 번호는 실수 단위다** — 이미 있는 규칙을 다른 경로에서 어기면 새 번호를 받지 말고 그 번호를 쓰고 자리마다 `-- error-code: shared`를 단다(표시 없는 중복은 게이트 실패); 4.0.0부터 대응은 계약이라 옮기면 BREAKING이다(`base/error-id-plan.md`). 새 번호는 `python3 scripts/error-codes.py --next`가 주는 다음 값(평평한 순번, 뜻 없음, 재사용 금지), 자리는 메시지 맨 앞(`"Quad0042 Slot:List: …"`), 헬퍼가 만드는 메시지는 헬퍼 문자열 안에 두고 호출 줄에 `-- error-code: via <헬퍼>`, 되던지기는 `-- error-code: rethrow`. 같은 커밋에서 `docs/reference/errors/<층>.md`에 `### QuadNNNN` 절을 쓴다(모양은 `rules/docs-reference.md`의 "에러 항목의 모양" 절 — 메시지 코드 블록·한 줄 요약·이럴 때 납니다·고치려면) — `scripts/error-codes.py check`가 test.sh 게이트라 빠지면 실패한다. 근거·갈래는 `base/error-id-plan.md`.
