#!/usr/bin/env bash
# 테스트 - 리링크를 먼저 돌린다(scripts/relink.sh 주석 참고). smoke.* = M1 스모크, spec.* = 모듈 계약 테스트.
set -euo pipefail
shopt -s nullglob
cd "$(dirname "$0")/.."
./scripts/relink.sh
files=(quad-base/test/smoke.*.luau quad-base/test/spec.*.luau quad-roblox/test/spec.*.luau)
if [ "${#files[@]}" -eq 0 ]; then
	echo "no tests found (quad-base/test/{smoke,spec}.*.luau, quad-roblox/test/spec.*.luau)" >&2
	exit 1
fi
fail=0
# Format gate: run from the repo root so stylua finds stylua.toml (syntax = "Luau" keeps f<<T>> intact).
echo "=== stylua --check ."
mise exec -- stylua --check . > /tmp/quad-stylua.log 2>&1 || { grep "^Diff in\|^error" /tmp/quad-stylua.log; echo "FAIL: stylua - run \`mise exec -- stylua .\` at the repo root"; fail=1; }
# 커밋된 Surface/Data.luau == 새 emit(생성기의 SystemExit 게이트 전부 포함) - 손 편집,
# 재생성 누락 차단. (Parent 누출은 surface-gate 고정물의 `Parent = ...` NEG 줄이 본다.)
# Ref: 2026-10-20 H-423 7순회 3.4.0
python3 scripts/gen-d.py check || fail=1
# 모듈 스코프 `function name()`(앞선 local 없음)은 luau-analyze가 lint조차 안 낸다 -
# 아래 GlobalUsedAsLocal 게이트는 함수 안 중첩 정의만 잡으므로 여기서 정규식으로 본다
# Ref: H-422 H-404 7순회
if grep -rnE '^function [A-Za-z_][A-Za-z0-9_]*[[:space:]]*\(' --include='*.luau' quad-base/src quad-roblox/src quad-roblox-types/src quad-types/src quad-error/src quad-base/test quad-roblox/test; then
	echo "FAIL: module-scope global function definition (prefix with local)" >&2
	fail=1
fi
if ! grep -q "GENERATED FILE" quad-roblox-types/src/Surface/Data.luau; then
	echo "gen-d gate: generated banner missing" >&2
	fail=1
fi
# 타입 검사 - relink 뒤라 심볼릭 링크 때문에 조용히 통과하는 "거짓 클린"이 없다.
# smoke.*는 M1 임시 스모크라 제외(느슨하게 쓰였음) - src와 spec/mock만 strict로 본다.
# 두 그룹으로 나눔(M5 단위 2)): quad-base, quad-types, quad-error는 **defs 없이**
# 돌아야 한다(엔진 무관 보장 - Roblox 전역을 쓰면 여기서 걸린다). quad-roblox는
# Roblox 타입(TweenInfo/Enum/Instance...)을 쓰므로 핀 고정된 globalTypes defs로 본다
# (scripts/roblox-defs/ - luau-lsp 버전은 mise.toml 핀과 맞출 것).
echo "=== luau-analyze (engine-agnostic) quad-base/src quad-types/src quad-error/src quad-base/test/spec.*.luau quad-base/test/mock.luau"
# `function name()` without a prior `local name` is a
# GLOBAL assignment (sugar for `name = function`); luau-analyze only lints it
# (GlobalUsedAsLocal, exit 0), so the gate is here - any such lint fails the run.
# Ref: 2026-09-07 H-404
analyze_out=$(luau-analyze quad-base/src quad-types/src quad-error/src quad-base/test/spec.*.luau quad-base/test/mock.luau 2>&1) || fail=1
printf '%s\n' "$analyze_out"
if printf '%s' "$analyze_out" | grep -q "GlobalUsedAsLocal"; then echo "FAIL: implicit global function definition (add a forward \`local\` declaration)"; fail=1; fi
# 엔진 무관 그룹을 luau-lsp 신 솔버(LuauSolverV2)로 한 번 더 본다 - 사용자 대부분이 에디터에서 신 솔버를 쓰고,
# 위 luau-analyze 패스만으로는 사용자 에디터에서만 나던 타입 에러(`Debounce.luau` 사례)를 못 잡았다.
# luau-analyze 0.734도 기본값이 신 솔버다(`--solver=old`만 구 솔버 - 그건 `read` 필드를 거부해 이 코퍼스를 못 읽는다).
# 두 패스의 차이는 솔버 종류가 아니라 Luau 빌드(luau 0.734 vs luau-lsp 내장 Luau - 판은 mise.toml 핀)와 설정이다(원인 좁히지 않음).
# defs 없이, --platform=standard(Roblox 전역을 쓰면 여기서도 걸린다). 실측 0.45s. 린트만 남으면 exit 0이다.
# Ref: 2026-09-08 2026-09-10 2026-09-15
echo "=== luau-lsp analyze --flag:LuauSolverV2=true (new solver, engine-agnostic) quad-base/src quad-types/src quad-error/src type-version-check/src quad-base/test/spec.*.luau quad-base/test/mock.luau"
newsolver_out=$(mise exec -- luau-lsp analyze --flag:LuauSolverV2=true --platform=standard \
	--ignore "**/luau_packages/**" \
	quad-base/src quad-types/src quad-error/src type-version-check/src quad-base/test/spec.*.luau quad-base/test/mock.luau 2>&1) || fail=1
printf '%s\n' "$newsolver_out" | grep -v "^\[INFO\]" || true
# 주의: defs 로드는 luau-analyze가 아니라 luau-lsp의 기능이다(이 빌드의
# luau-analyze엔 --defs 옵션 자체가 없음 - 실측). 새 솔버 플래그 필수
# (없으면 quad-types의 type function이 "syntax not supported"로 죽음),
# --ignore로 의존 패키지 사본의 진단은 숨긴다(그쪽은 위 그룹이 원본을 봄).
echo "=== luau-lsp analyze --definitions=scripts/roblox-defs/globalTypes.d.luau quad-roblox-types/src quad-roblox/src quad-roblox/test/spec.*.luau"
# Limit flags, re-measured on the 3.4.0+ type-function surface (luau-lsp 1.70.1). Each flag removed alone:
# - LuauSubtypingIterationLimit: spec.rootexports.luau (a Modifier<TextButton> assigned across As<Class>
#   chains) fails with "Code is too complex" at the default limit.
# - LuauTypeInferIterationLimit: spec.modifiertypes.luau (a Modifier :Apply chain) fails the same way.
# - LuauTarjanChildLimit: no diagnostic changes here or in either kit; it was needed by the generated
#   Declaration that 3.4.0 removed. It stays because the same flag set is copied into doc-snippets.py,
#   surface-gate.py, the kit run.sh files and the user docs; dropping it everywhere is a separate change.
# A limit hit can also hide real type errors instead of reporting them (typing-limits 8.28), so a new
# "too complex" means raise the flag, not delete the case.
# Ref: 2026-09-03 M10, 2026-09-04 H-305 M7 unit 4, 2026-11-23 desk S4
# LuauSolverConstraintLimit는 걸지 않는다: 슬롯 유니언의 State 팔이 공변 마커 하나라(typing-limits
# 8.11) 이 플래그 없이 클린이고 전체 시간도 4.96s -> 3.41s(실측). GuiObject 계열 10클래스의
# Param/Modifier에 숏핸드 키 넷을 얹었을 때 `export type Declaration`(UIStroke 자리)가 "too complex"라
# 100만으로 핀했던 플래그다 - 다시 "too complex"가 나면 그때 되살릴 것.
# Ref: 2026-09-06 2026-09-07 round20
lsp_out=$(mise exec -- luau-lsp analyze --flag:LuauSolverV2=true \
	--flag:LuauTarjanChildLimit=160000 \
	--flag:LuauSubtypingIterationLimit=100000 \
	--flag:LuauTypeInferIterationLimit=1000000 \
	--definitions=scripts/roblox-defs/globalTypes.d.luau \
	--ignore "**/luau_packages/**" --ignore "**/roblox_packages/**" \
	quad-roblox-types/src quad-roblox/src quad-roblox/test/spec.*.luau 2>&1) || fail=1
printf '%s\n' "$lsp_out" | grep -v "^\[INFO\]" || true
if printf '%s' "$lsp_out" | grep -q "GlobalUsedAsLocal"; then echo "FAIL: implicit global function definition (quad-roblox)"; fail=1; fi
# Specs run at -O1 (Studio edit / debug) and -O2 (live game default): inlining at -O2 moves hand-counted
# error levels and drops inlined function names, which -O1 never shows.
# Ref: 2026-11-19 desk Q6
for f in "${files[@]}"; do
	echo "=== $f"
	luau "$f" || { echo "FAIL at -O1: $f"; fail=1; }
	echo "=== $f (-O2)"
	luau -O2 "$f" > /tmp/quad-spec-o2.log 2>&1 || { cat /tmp/quad-spec-o2.log; echo "FAIL at -O2: $f"; fail=1; }
done
# 문서 스니펫 게이트 - docs/{getting-started,how-to,reference}의 ```luau 블록 전부:
# 시작하기는 파싱 + mock 실행, how-to, 레퍼런스는 신 솔버 strict(위 quad-roblox 그룹과 같은 플래그) + mock 실행.
# 블록 표시(continue, skip, no-run, error=QuadNNNN)의 뜻은 scripts/doc-snippets.py 머리 주석이 소스, 어휘는 doc-check가 검사.
# Ref: 2026-11-10 round16 2'
echo "=== doc-snippets (docs luau blocks: parse/strict check + mock run)"
python3 scripts/doc-snippets.py || fail=1
# docs/reference 커버리지 - 공개 표면 심볼이 레퍼런스 헤딩에 전부 있어야 한다(헤딩 쪽 기계 검사 - 예제 블록은 위 doc-snippets가 본다)
# Ref: 2026-09-09
echo "=== doc-coverage (docs/reference)"
python3 scripts/doc-coverage.py || fail=1
# 입력 자리 = 마커 규칙(typing-limits 8.11) - 공개 타입의 입력 극성 자리에 전체형 State/Source가 오면 실패
# Ref: 2026-09-15
echo "=== type-surface-check (input positions use markers)"
python3 scripts/type-surface-check.py || fail=1
# typed surface: NEG fixture + every class surface non-empty (scripts/surface-gate.py)
# Ref: 2026-10-20 3.4.0 unit 2
python3 scripts/surface-gate.py || fail=1
echo "=== error-codes (every raise carries a QuadNNNN id with a docs/reference/errors section)"
python3 scripts/error-codes.py check || fail=1

# 버전 리터럴 정합성 - 매니페스트, 소스, 테스트의 버전이 같고 VERSION_PATTERN이 그 버전을 받는지
# Ref: 2026-09-10
echo "=== check-version"
python3 scripts/check-version.py || fail=1
exit "$fail"
