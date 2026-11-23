#!/usr/bin/env bash
# core_gate.sh <label> — the two luau-lsp groups of scripts/test.sh (engine-agnostic new solver; quad-roblox with defs
# and the limit flag set), plus scripts/type-surface-check.py. Prints diagnostics (minus lints) and seconds per group.
set -uo pipefail
choom -n 1000 -p $$ >/dev/null
ulimit -c 0
cd "$(dirname "$0")/../../.."
L="$1"; O=/tmp/marker-asym-out; mkdir -p "$O"
t0=$EPOCHREALTIME
mise exec -- luau-lsp analyze --flag:LuauSolverV2=true --platform=standard --ignore "**/luau_packages/**" \
	quad-base/src quad-types/src quad-error/src type-version-check/src quad-base/test/spec.*.luau quad-base/test/mock.luau >"$O/core-$L-base.txt" 2>&1
t1=$EPOCHREALTIME
mise exec -- luau-lsp analyze --flag:LuauSolverV2=true --flag:LuauTarjanChildLimit=160000 --flag:LuauSubtypingIterationLimit=100000 \
	--flag:LuauTypeInferIterationLimit=1000000 --definitions=scripts/roblox-defs/globalTypes.d.luau \
	--ignore "**/luau_packages/**" --ignore "**/roblox_packages/**" \
	quad-roblox-types/src quad-roblox/src quad-roblox/test/spec.*.luau >"$O/core-$L-roblox.txt" 2>&1
t2=$EPOCHREALTIME
echo "$L base-group errors=$(grep -cE ': (TypeError|SyntaxError)' "$O/core-$L-base.txt") secs=$(python3 -c "print(round($t1-$t0,1))")"
echo "$L roblox-group errors=$(grep -cE ': (TypeError|SyntaxError)' "$O/core-$L-roblox.txt") secs=$(python3 -c "print(round($t2-$t1,1))")"
grep -E ': (TypeError|SyntaxError)' "$O/core-$L-base.txt" "$O/core-$L-roblox.txt" | head -20
python3 scripts/type-surface-check.py | tail -2
