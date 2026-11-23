#!/usr/bin/env bash
# bench_scale.sh <kind> <R...> — per field count R (N=30 components, K=3 calls each): regenerate the bench of <kind>
# (ref | modifier | tween, see ref_bench_gen.py) and bisect the minimum LuauTypeInferIterationLimit counting only
# too-complex lines in Use.luau (the consumer module), per variant (env V, default "full into inv").
set -uo pipefail
choom -n 1000 -p $$ >/dev/null
ulimit -c 0
cd "$(dirname "$0")"
D=kits/roblox-devui/scratch-marker
KIND="$1"; shift
for R in "$@"; do
	python3 ref_bench_gen.py 30 3 "$R" "$KIND"
	for v in ${V:-full into inv}; do
		ONLY=Use.luau choom -n 1000 -- prlimit --data=950000000 -- python3 measure.py bisect roblox-devui --lo 5 --hi "${HI:-6000}" --step 10 --tag "$KIND$R-$v" --paths "$D/bench_$v/Lib.luau" "$D/bench_$v/Use.luau" | tail -1
		choom -n 1000 -- prlimit --data=950000000 -- python3 measure.py run roblox-devui studio --tag "$KIND$R-$v" --paths "$D/bench_$v/Lib.luau" "$D/bench_$v/Use.luau"
	done
done
