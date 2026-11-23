#!/usr/bin/env bash
# Kit test runner: (0) the kit uses only quad's public entry points (scripts/check-kit-surface.py), (1) strict type check of src + gallery + specs + stories (luau-lsp new solver, the quad test.sh flag set),
# (2) every pure spec (`spec.pure.*.luau`) under the `luau` CLI, (3) every component spec under Lune.
# Optional args: spec paths relative to the repo root (e.g. kits/roblox-devui/test/spec.window.luau) to run only those
# under Lune (the strict pass still covers the whole kit).
# Exit code is the verdict. Run from anywhere; wrap heavy runs per the repo memory rules.
set -uo pipefail
cd "$(dirname "$0")/.."
# the kit lives at kits/<name>; every path below is relative to the repo root
KITNAME="$(basename "$(pwd)")"
KIT="kits/$KITNAME"
cd ../..
fail=0
# the kit reaches quad only through its public package entry points (official-kit condition)
# Ref: 2026-10-22 kit-packaging-plan 4
echo "=== kit surface ($KIT)"
python3 scripts/check-kit-surface.py "$KIT" || fail=1
echo "==== region copies (ColorModel is a copy of the material kit's)"
python3 scripts/check-copies.py || fail=1
echo "=== luau-lsp strict ($KIT)"
out=$(mise exec -- luau-lsp analyze --flag:LuauSolverV2=true \
	--flag:LuauTarjanChildLimit=160000 \
	--flag:LuauSubtypingIterationLimit=100000 \
	--flag:LuauTypeInferIterationLimit=1000000 \
	--definitions=scripts/roblox-defs/globalTypes.d.luau \
	--ignore "**/luau_packages/**" --ignore "**/roblox_packages/**" --ignore "$KIT/test/support/**" --ignore "$KIT/gallery/*.client.luau" \
	"$KIT/src" "$KIT/gallery" "$KIT/test" "$KIT/stories" 2>&1)
diag=$(printf '%s\n' "$out" | grep -v "^\[INFO\]" | grep -E "\((Type|Syntax)Error|Error\)|: (TypeError|SyntaxError)" || true)
printf '%s\n' "$out" | grep -v "^\[INFO\]" || true
if [ -n "$diag" ]; then echo "FAIL: strict diagnostics"; fail=1; fi
# The gallery's Studio entry (`gallery/*.client.luau`, a LocalScript) requires through `@game/ReplicatedStorage/...`
# (GS 01 convention) - that alias only resolves with a rojo sourcemap of the project that places the kits in the
# DataModel (consumer-kits.project.json at the repo root).
entries=("$KIT"/gallery/*.client.luau)
if [ -e "${entries[0]}" ] && [ -f consumer-kits.project.json ]; then
	echo "=== luau-lsp strict ($KIT/gallery entry, @game via rojo sourcemap)"
	SM="${TMPDIR:-/tmp}/quad-kit-sourcemap-$KITNAME-$$.json"
	if mise exec -- rojo sourcemap consumer-kits.project.json -o "$SM" >/dev/null 2>&1; then
		pout=$(mise exec -- luau-lsp analyze --flag:LuauSolverV2=true \
			--flag:LuauTarjanChildLimit=160000 \
			--flag:LuauSubtypingIterationLimit=100000 \
			--flag:LuauTypeInferIterationLimit=1000000 \
			--definitions=scripts/roblox-defs/globalTypes.d.luau \
			--sourcemap="$SM" \
			--ignore "**/luau_packages/**" --ignore "**/roblox_packages/**" --ignore "$KIT/test/support/**" \
			"${entries[@]}" 2>&1)
		printf '%s\n' "$pout" | grep -v "^\[INFO\]" | grep -v "^\[WARN\] client does not allow" || true
		if printf '%s\n' "$pout" | grep -qE ": (TypeError|SyntaxError)"; then echo "FAIL: strict diagnostics (gallery entry)"; fail=1; fi
	else
		echo "FAIL: rojo sourcemap"; fail=1
	fi
	rm -f "$SM"
fi
shopt -s nullglob
for f in "$KIT"/test/spec.pure.*.luau; do
	echo "=== luau $f"
	luau "$f" || fail=1
done
# Lune 0.10.5 cannot parse `const` / `f<<T>>(x)` - run the specs on a line-preserving rewritten mirror
# (test/support/mirror.py); error line numbers match the originals.
MIRROR="${TMPDIR:-/tmp}/quad-kit-mirror-$KITNAME-$$"
python3 "$KIT/test/support/mirror.py" "$KIT" "$MIRROR" >/dev/null || fail=1
# a component spec that never calls H.done() exits 0 even when its sections FAIL (H.done sets the exit code)
for f in "$KIT"/test/spec.*.luau; do
	case "$f" in */spec.pure.*) continue ;; esac
	grep -q "^H.done()" "$f" || { echo "FAIL: $f does not end with H.done() — its failures would not fail the run"; fail=1; }
done
specs=("$KIT"/test/spec.*.luau)
if [ "$#" -gt 0 ]; then specs=("$@"); fi
for f in "${specs[@]}"; do
	case "$f" in */spec.pure.*) continue ;; esac
	echo "=== lune $f"
	(cd "$MIRROR" && mise exec 'github:lune-org/lune@0.10.5' -- lune run "$f" 2>&1 | grep -v "^mise WARN" ; exit "${PIPESTATUS[0]}") || fail=1
done
rm -rf "$MIRROR"
exit "$fail"
