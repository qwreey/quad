#!/usr/bin/env bash
# Re-install (quad-types changed → luau_packages copies are stale), relink, then run the four type gates:
# base (engine-agnostic new solver), roblox (quad-roblox group), devui, material (kit strict passes) + luau-analyze group.
# Output: one block per gate, diagnostics only (lints dropped), EXIT=<luau-lsp exit>.
set -uo pipefail
cd "$(dirname "$0")/../../.."
HERE=.claude/audit/types/ref-marker-h10-3-2026-11-06
if [ "${SKIP_INSTALL:-0}" != 1 ]; then
	rm -f .relink-manifest
	mise exec -- pesde install >/dev/null 2>&1 || echo "pesde install failed"
	./scripts/relink.sh >/dev/null 2>&1 || echo "relink failed"
fi
echo "### luau-analyze (engine-agnostic)"
luau-analyze quad-base/src quad-types/src quad-error/src quad-base/test/spec.*.luau quad-base/test/mock.luau 2>&1 | grep -E "Error" | head -20
echo "EXIT=${PIPESTATUS[0]}"
for g in base roblox devui material; do
	echo "### $g"
	"$HERE/lsp.sh" "$g" "$@" | grep -E "Error|EXIT=|MAXRSS" | head -40
done
