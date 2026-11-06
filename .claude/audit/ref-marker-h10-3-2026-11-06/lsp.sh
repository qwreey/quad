#!/usr/bin/env bash
# Usage: lsp.sh <group> [extra files...]
#   group: base    — engine-agnostic new-solver group (test.sh 2nd pass)
#          roblox  — quad-roblox group (test.sh 3rd pass, limit flags + defs)
#          devui | material — kit strict pass (kits/*/test/run.sh step 1)
#          probe   — roblox flag set over the given extra files only
# Prints diagnostics (INFO stripped) and the luau-lsp exit code; Max RSS via /usr/bin/time.
set -uo pipefail
cd "$(dirname "$0")/../../.."
ROOT=$(pwd)
FLAGS=(--flag:LuauSolverV2=true --flag:LuauTarjanChildLimit=160000 --flag:LuauSubtypingIterationLimit=100000 --flag:LuauTypeInferIterationLimit=${INFER_LIMIT:-1000000} --definitions=scripts/roblox-defs/globalTypes.d.luau --ignore "**/luau_packages/**" --ignore "**/roblox_packages/**")
g=$1; shift
case "$g" in
	base) args=(--flag:LuauSolverV2=true --platform=standard --ignore "**/luau_packages/**" quad-base/src quad-types/src quad-error/src type-version-check/src quad-base/test/spec.*.luau quad-base/test/mock.luau "$@") ;;
	roblox) args=("${FLAGS[@]}" quad-roblox-types/src quad-roblox/src quad-roblox/test/spec.*.luau "$@") ;;
	devui|material) K=kits/roblox-$g; args=("${FLAGS[@]}" --ignore "$K/test/support/**" --ignore "$K/gallery/*.client.luau" "$K/src" "$K/gallery" "$K/test" "$K/stories" "$@") ;;
	probe) args=("${FLAGS[@]}" "$@") ;;
	*) echo "bad group"; exit 2 ;;
esac
out=$(python3 -c '
import resource, subprocess, sys, time
t = time.time()
r = subprocess.run(sys.argv[1:], stdout=sys.stdout, stderr=subprocess.STDOUT)
print("MAXRSS_KB=%d ELAPSED=%.1f" % (resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss, time.time() - t))
sys.exit(r.returncode)' mise exec -- luau-lsp analyze "${args[@]}" 2>&1)
rc=$?
printf '%s\n' "$out" | grep -v "^\[INFO\]" | sed "s#$ROOT/##g"
echo "EXIT=$rc"
