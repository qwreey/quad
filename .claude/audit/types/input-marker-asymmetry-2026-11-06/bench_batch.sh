#!/usr/bin/env bash
# bench_batch.sh <prefix> <variant...> — for each scratch bench dir kits/roblox-devui/scratch-marker/<prefix>_<variant>:
# studio + noflags runs and a bisection of the minimum LuauTypeInferIterationLimit over Lib+Use, then the Neg file's
# diagnostics (one per wrong call) with their lengths. Sequential, choom + prlimit as in batch.sh.
set -uo pipefail
choom -n 1000 -p $$ >/dev/null
ulimit -c 0
cd "$(dirname "$0")"
P="$1"; shift
LO="${LO:-500}"; HI="${HI:-80000}"; STEP="${STEP:-200}"
for v in "$@"; do
	d="kits/roblox-devui/scratch-marker/${P}_$v"
	for m in studio noflags gate; do
		choom -n 1000 -- prlimit --data=1300000000 -- python3 measure.py run roblox-devui "$m" --tag "$P-$v" --paths "$d/Lib.luau" "$d/Use.luau"
	done
	choom -n 1000 -- prlimit --data=1300000000 -- python3 measure.py bisect roblox-devui --lo "$LO" --hi "$HI" --step "$STEP" --tag "$P-$v" --paths "$d/Lib.luau" "$d/Use.luau"
	choom -n 1000 -- prlimit --data=1300000000 -- python3 measure.py run roblox-devui gate --tag "$P-$v-neg" --paths "$d/Neg.luau"
	grep -E "Neg.luau\([0-9]+,[0-9]+\): TypeError" "/tmp/marker-asym-out/$P-$v-neg-gate.txt" | awk '{ print "  neg len=" length($0) ": " substr($0, 1, 260) }' | head -4
	echo "  neg diagnostics: $(grep -cE 'Neg.luau\([0-9]+,[0-9]+\): TypeError' "/tmp/marker-asym-out/$P-$v-neg-gate.txt")"
done
