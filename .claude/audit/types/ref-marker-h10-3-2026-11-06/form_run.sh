#!/usr/bin/env bash
# form_run.sh <form> — switch Quad.Ref to form i|ii|iii|iiiany, reinstall, write the two probes (kit-side q: Quad.Q, and
# provider chain twice through UseProvider), run the probes + the four type gates. Raw output -> raw/form-<form>.txt
set -uo pipefail
cd "$(dirname "$0")/../../.."
H=.claude/audit/types/ref-marker-h10-3-2026-11-06
form=$1
python3 $H/ref-form.py "$form"
rm -f .relink-manifest
mise exec -- pesde install >/dev/null 2>&1 || echo "pesde install failed"
./scripts/relink.sh >/dev/null 2>&1 || echo "relink failed"
VIEW='q.Ref'; [ "$form" = i ] && VIEW='q.RefView'
KHEAD='local Quad = require("../src/Quad")\nlocal q: Quad.Q = nil :: any'
RHEAD='local Quad = require("../luau_packages/quad_base")\nlocal QuadRoblox = require("../src").QuadRoblox\nlocal q = Quad.NewModule():UseProvider(QuadRoblox):UseProvider(QuadRoblox)'
# note: the provider-chain probe lives in quad-roblox/test, so its quad_types path is ../luau_packages too
sed -e "s/{VIEW}/$VIEW/g" -e "s|{HEAD}|$KHEAD|" $H/form_probe.tmpl.luau > kits/roblox-devui/scratch-rm/form_probe.luau
sed -e "s/{VIEW}/$VIEW/g" -e "s|{HEAD}|$RHEAD|" $H/form_probe.tmpl.luau > quad-roblox/test/probe.form.luau
mkdir -p $H/raw
{
	echo "##### form $form"
	echo "### kit-side probe (q: Quad.Q) — template NEG lines 8 10 11 14 17 18 20 21 28; head is 2 lines so expect 9 11 12 15 18 19 21 22 29"
	$H/lsp.sh probe kits/roblox-devui/scratch-rm/form_probe.luau
	echo "### provider-chain probe (UseProvider twice) — head is 3 lines, expected NEG = template line + 2"
	$H/lsp.sh probe quad-roblox/test/probe.form.luau
	SKIP_INSTALL=1 $H/gates.sh
} > $H/raw/form-$form.txt 2>&1
grep -E "TypeError|SyntaxError|EXIT=|#####|### |too complex" $H/raw/form-$form.txt | cut -c1-220
