#!/usr/bin/env bash
# batch.sh <tag> [kits...] — for each kit: studio run, noflags run, bisection of the minimum LuauTypeInferIterationLimit.
# Sequential (one luau-lsp at a time), each under choom + prlimit (budget 1.3 GB data; observed max RSS ~0.2-0.5 GB).
set -uo pipefail
choom -n 1000 -p $$ >/dev/null
ulimit -c 0
cd "$(dirname "$0")"
TAG="$1"; shift
KITS=("$@"); [ ${#KITS[@]} -eq 0 ] && KITS=(roblox-devui roblox-material)
LO="${LO:-1000}"; HI="${HI:-80000}"; STEP="${STEP:-400}"
for k in "${KITS[@]}"; do
	for m in studio noflags; do
		choom -n 1000 -- prlimit --data=1300000000 -- python3 measure.py run "$k" "$m" --tag "$TAG-$k"
	done
	if [ "${NOBISECT:-}" = "" ]; then
		choom -n 1000 -- prlimit --data=1300000000 -- python3 measure.py bisect "$k" --lo "$LO" --hi "$HI" --step "$STEP" --tag "$TAG-$k"
	fi
done
