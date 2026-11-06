#!/usr/bin/env bash
# Historical H10-3 reproduction helper: runs tools inside an extracted old tree (/tmp/h103-old, from `git archive 7fb1d753`).
# Usage: old-tree.sh install            — pesde install + relink in the old tree
#        old-tree.sh lsp <ver> [files…] — old test.sh luau-lsp group (quad-roblox) with luau-lsp <ver> (1.69.0 | 1.70.1)
set -uo pipefail
OLD=${OLD:-/tmp/h103-old}
SELF="$(readlink -f "$0")"; HERE="$(dirname "$SELF")"
INST=/code/.local/share/mise/installs
PESDE="$INST/github-pesde-pkg-pesde/0.7.4+registry.0.2.3/pesde"
cd "$OLD"
case "$1" in
	install)
		rm -f .relink-manifest
		"$PESDE" install 2>&1 | tail -3
		PATH="$INST/luau/0.734:$PATH" ./scripts/relink.sh 2>&1 | tail -2
		;;
	probe)
		# old-tree.sh probe <ver> <probe files under this audit dir>… — copies each into quad-roblox/test/ and analyzes it alone
		ver=$2; shift 2

		for p in "$@"; do
			echo "## $p ($ver)"
			cp "$HERE/$p" "quad-roblox/test/$(basename "$p")"
			"$SELF" lsp "$ver" "quad-roblox/test/$(basename "$p")"
		done
		;;
	toggle)
		# old-tree.sh toggle any|inter|smt — the two Quad callable fields as any / intersection / setmetatable
		f=quad-types/src/init.luau
		case "$2" in
			any) sed -i '297s/^\tTag: .*/\tTag: any,/; 298s/^\tAttribute: .*/\tAttribute: any,/' $f ;;
			inter) sed -i '297s/^\tTag: .*/\tTag: TagConstructor,/; 298s/^\tAttribute: .*/\tAttribute: AttributeConstructor,/' $f ;;
			smt) sed -i '297s/^\tTag: .*/\tTag: setmetatable<{ Merged: (...Tag) -> Tag }, { __call: (self: any, ...string) -> Tag }>,/; 298s/^\tAttribute: .*/\tAttribute: any,/' $f ;;
		esac
		sed -n 297,298p $f
		"$SELF" install >/dev/null
		;;
	lsp)
		ver=$2; shift 2
		LSP="$INST/github-johnny-morganz-luau-lsp/$ver/luau-lsp"
		if [ "$#" -eq 0 ]; then set -- quad-roblox/src quad-roblox/test/spec.*.luau; fi
		"$LSP" analyze --flag:LuauSolverV2=true \
			--flag:LuauTarjanChildLimit=160000 --flag:LuauSubtypingIterationLimit=100000 --flag:LuauTypeInferIterationLimit=1000000 \
			--definitions=scripts/roblox-defs/globalTypes.d.luau \
			--ignore "**/luau_packages/**" --ignore "**/roblox_packages/**" "$@" 2>&1 | grep -v "^\[INFO\]" | grep -v "Lint\|Unused\|Shadow\|SameLine"
		echo "EXIT=${PIPESTATUS[0]}"
		;;
esac
