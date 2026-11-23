#!/usr/bin/env bash
# One analysis group of scripts/test.sh or a kit run.sh first stage, copied verbatim (flags included).
# usage: group.sh <base-old|base-new|roblox|devui|material|probe> [files...]  (run from repo root)
set -uo pipefail
FLAGS=(--flag:LuauSolverV2=true --flag:LuauTarjanChildLimit=160000 --flag:LuauSubtypingIterationLimit=100000 --flag:LuauTypeInferIterationLimit=1000000)
case "$1" in
base-old)
	exec luau-analyze quad-base/src quad-types/src quad-error/src quad-base/test/spec.*.luau quad-base/test/mock.luau ;;
base-new)
	exec mise exec -- luau-lsp analyze --flag:LuauSolverV2=true --platform=standard --ignore "**/luau_packages/**" \
		quad-base/src quad-types/src quad-error/src type-version-check/src quad-base/test/spec.*.luau quad-base/test/mock.luau ;;
roblox)
	exec mise exec -- luau-lsp analyze "${FLAGS[@]}" --definitions=scripts/roblox-defs/globalTypes.d.luau \
		--ignore "**/luau_packages/**" --ignore "**/roblox_packages/**" \
		quad-roblox-types/src quad-roblox/src quad-roblox/test/spec.*.luau ;;
devui|material)
	KIT="kits/roblox-$1"
	exec mise exec -- luau-lsp analyze "${FLAGS[@]}" --definitions=scripts/roblox-defs/globalTypes.d.luau \
		--ignore "**/luau_packages/**" --ignore "**/roblox_packages/**" --ignore "$KIT/test/support/**" --ignore "$KIT/gallery/*.client.luau" \
		"$KIT/src" "$KIT/gallery" "$KIT/test" "$KIT/stories" ;;
probe)
	shift
	exec mise exec -- luau-lsp analyze "${FLAGS[@]}" --definitions=scripts/roblox-defs/globalTypes.d.luau \
		--ignore "**/luau_packages/**" --ignore "**/roblox_packages/**" "$@" ;;
esac
