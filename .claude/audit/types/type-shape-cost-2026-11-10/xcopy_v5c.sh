#!/usr/bin/env bash
A=.claude/audit/types/type-shape-cost-2026-11-10
$A/withvariant.sh $A/variants/v5c-read-quad-selfany.luau $A/p5/xcopy.luau $A/p5/item5-controls.luau
$A/withvariant.sh $A/variants/v5a-read-methods.luau $A/p2/item2-controls.luau $A/p3/item3-controls.luau
$A/withvariant.sh $A/variants/v5b-read-quad.luau $A/p2/item2-controls.luau $A/p3/item3-controls.luau
