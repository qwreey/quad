#!/usr/bin/env bash
# limit_sweep.sh <file> [limits…] — for each LuauTypeInferIterationLimit, print the diagnostic lines (TypeError line
# numbers) and whether "too complex" appeared, plus time. Other flags = test.sh set.
cd "$(dirname "$0")/../../.."
f=$1; shift
for lim in "${@:-1000 2000 5000 10000 20000 50000 1000000}"; do
	s=$(date +%s.%N)
	out=$(mise exec -- luau-lsp analyze --flag:LuauSolverV2=true --flag:LuauTarjanChildLimit=160000 \
		--flag:LuauSubtypingIterationLimit=100000 --flag:LuauTypeInferIterationLimit=$lim \
		--definitions=scripts/roblox-defs/globalTypes.d.luau --ignore "**/luau_packages/**" --ignore "**/roblox_packages/**" "$f" 2>&1)
	e=$(date +%s.%N)
	lines=$(printf '%s\n' "$out" | grep -E "TypeError" | sed -E 's/.*\(([0-9]+),[0-9]+\).*/\1/' | sort -n | uniq | tr '\n' ' ')
	cx=$(printf '%s\n' "$out" | grep -c "too complex")
	printf 'limit=%-8s errLines=[%s] tooComplex=%s time=%.2fs\n' "$lim" "$lines" "$cx" "$(echo "$e - $s" | bc)"
done
