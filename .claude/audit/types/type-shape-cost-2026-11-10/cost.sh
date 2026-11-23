#!/usr/bin/env bash
# For each probe: correctness check (check.py), then 5 timed runs under the memory rules. Appends to results/<resfile>.txt.
# usage: cost.sh <resfile> <probe.luau>...   (run from repo root)
set -uo pipefail
A=.claude/audit/types/type-shape-cost-2026-11-10
res=$1; shift
mkdir -p $A/results
for f in "$@"; do
	python3 $A/check.py "$f" | tee -a "$A/results/$res.txt"
	choom -n 1000 -- prlimit --data=1400000000 -- python3 $A/timeit.py "$(basename "$f")" 5 "/tmp/tsc-$(basename "$f")" -- $A/group.sh probe "$f" | tee -a "$A/results/$res.txt"
done
