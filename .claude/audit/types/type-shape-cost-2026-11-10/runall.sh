#!/usr/bin/env bash
# Time every real consumer group 5x (sequential, separate processes) under the memory rules, plus surface-gate.
# usage: runall.sh <tag> [groups...]   (run from repo root; results appended to results/<tag>.txt)
set -uo pipefail
A=.claude/audit/types/type-shape-cost-2026-11-10
tag=$1; shift
groups=("$@"); [ ${#groups[@]} -eq 0 ] && groups=(base-old base-new roblox devui material)
mkdir -p $A/results $A/out
for g in "${groups[@]}"; do
	choom -n 1000 -- prlimit --data=1400000000 -- python3 $A/timeit.py "$tag/$g" 5 "$A/out/$tag-$g" -- $A/group.sh "$g" | tee -a "$A/results/$tag.txt"
done
python3 scripts/surface-gate.py 2>&1 | sed "s|^|$tag/|" | tee -a "$A/results/$tag.txt"
