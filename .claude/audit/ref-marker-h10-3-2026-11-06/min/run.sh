#!/usr/bin/env bash
# Run each pure-Luau minimal file with luau-lsp (mise pin 1.70.1, new solver; LSP_VER=1.69.0 to switch) and luau-analyze 0.734.
cd "$(dirname "$0")"
INST=/code/.local/share/mise/installs
LSP="$INST/github-johnny-morganz-luau-lsp/${LSP_VER:-1.70.1}/luau-lsp"
for f in "$@"; do
	echo "## $f"
	echo "-- luau-lsp ${LSP_VER:-1.70.1}"
	"$LSP" analyze --flag:LuauSolverV2=true --platform=standard "$f" 2>&1 | grep -v "^\[INFO\]" | sed 's#^.*/##'
	echo "-- luau-analyze 0.734"
	"$INST/luau/0.734/luau-analyze" "$f" 2>&1 | sed 's#^.*/##'
done
