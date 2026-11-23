#!/usr/bin/env bash
# Install a variant of quad-types/src/init.luau (+ relink so every package copy follows), run the checker on the given
# probes (output appended to results/controls-<variant>.txt), then restore the baseline.
# usage (repo root): withvariant.sh <variants/x.luau> <probe.luau>...
set -uo pipefail
A=.claude/audit/types/type-shape-cost-2026-11-10
v=$1; shift
name=$(basename "$v" .luau)
cp "$v" quad-types/src/init.luau
./scripts/relink.sh >/dev/null 2>&1 || { echo "relink failed"; exit 1; }
for f in "$@"; do
	python3 $A/check.py "$f" --show > "$A/results/controls-$name-$(basename "$f" .luau).txt" 2>&1
	head -1 "$A/results/controls-$name-$(basename "$f" .luau).txt"
done
cp $A/init.baseline.luau quad-types/src/init.luau
./scripts/relink.sh >/dev/null 2>&1
