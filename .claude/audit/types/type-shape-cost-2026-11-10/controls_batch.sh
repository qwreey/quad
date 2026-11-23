#!/usr/bin/env bash
# Run the item 3 / item 5 controls under every relevant variant (repo root). Results in results/controls-*.txt.
set -uo pipefail
A=.claude/audit/types/type-shape-cost-2026-11-10
W=$A/withvariant.sh
P2=$A/p2/item2-controls.luau
P3=$A/p3/item3-controls.luau
P5=$A/p5/item5-controls.luau
X5=$A/p5/xcopy.luau
for v in v0-baseline v2-generic-self v2-marker-self; do
	echo "== $v"; $W $A/variants/$v.luau $P2
done
for v in v0-baseline v3a-self-marker v3a2-get-self-marker v3b-cb-fullstate v3c-operator v3c2-alt-default v3e-cb-marker; do
	echo "== $v"; $W $A/variants/$v.luau $P3
done
for v in v0-baseline v5a-read-methods v5b-read-quad; do
	echo "== $v"; $W $A/variants/$v.luau $P5 $X5
done
