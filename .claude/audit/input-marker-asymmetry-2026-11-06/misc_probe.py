#!/usr/bin/env python3
"""Probe of the remaining full-type input sites in quad's own surface (scratch, 2026-11-06).

Writes kits/roblox-devui/scratch-marker/misc.luau (the kit's q type, real classes) with one case per line and runs
luau-lsp with the kit gate flag set. Prints case -> E/. . Run it once on the current types, then again after the
scratch edits to quad-types / quad-roblox-types (see README) to compare.
Usage: misc_probe.py <label>
"""
import os, re, subprocess, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
PATH = os.path.join(ROOT, 'kits/roblox-devui/scratch-marker/misc.luau')
HEAD = '''--!strict
local Quad = require("../src/Quad")
local QT = require("../luau_packages/quad_types")
local q: Quad.Q = nil :: any
local Op = q.Operator
local n = q.Source(1)
local derived: Quad.State<number> = n:Compute(function(self) return self:Get() + 1 end)
'''
CASES = [
    # Debounce/Throttle Handle (quad writes a GateHandle into the box)
    ('D_ok_inline', 'q.Debounce({ Time = 1, Handle = q.Ref<<QT.GateHandle?>>(nil) })'),
    ('D_ok_var', 'local h = q.Ref<<QT.GateHandle?>>(nil); q.Debounce({ Time = 1, Handle = h })'),
    ('D_wrongT_inline', 'q.Debounce({ Time = 1, Handle = q.Ref<<Frame?>>(nil) })'),
    ('D_wrongT_var', 'local h = q.Ref<<Frame?>>(nil); q.Debounce({ Time = 1, Handle = h })'),
    ('D_wrongT_typedOpts', 'local o: QT.DebounceOptions = { Time = 1, Handle = q.Ref<<Frame?>>(nil) }; q.Debounce(o)'),
    ('D_refNil', 'q.Debounce({ Time = 1, Handle = q.Ref(nil) })'),
    ('D_source', 'q.Debounce({ Time = 1, Handle = q.Source(nil :: QT.GateHandle?) })'),
    ('D_number', 'q.Debounce({ Time = 1, Handle = 1 })'),
    ('T_wrongT_inline', 'q.Throttle({ Time = 1, Handle = q.Ref<<Frame?>>(nil) })'),
    # Operator number args (NumArg = number | StateData<number>) and Alternative default (T | StateData<T>)
    ('O_sum_source', 'Op.Sum(n, 2)'),
    ('O_sum_derived', 'Op.Sum(derived, 2)'),
    ('O_sum_string', 'Op.Sum(q.Source("a"))'),
    ('O_sum_optnum', 'Op.Sum(q.Source(1 :: number?))'),
    ('O_clamp_mixed', 'Op.Clamp(n, derived)'),
    ('O_shl_string', 'Op.Shl(q.Source("a"))'),
    ('O_alt_source', 'local _f = Op.Alternative(q.Source(1))'),
    ('O_alt_apply', 'local o2 = q.Source(nil :: number?); local _r: Quad.State<number> = o2:Apply(Op.Alternative(n))'),
    ('O_alt_wrongT', 'local o3 = q.Source(nil :: number?); local _r: Quad.State<number> = o3:Apply(Op.Alternative(q.Source("x")))'),
    # Attr.Merged / Overridden take full Attr
    ('A_merged_ok', 'q.Attr.Merged(q.Attr({ a = 1 }), q.StringAttr("b", "c"))'),
    ('A_merged_tag', 'q.Attr.Merged(q.Tag("x") :: any, q.Tag("y"))'),
    ('A_merged_num', 'q.Attr.Merged(1)'),
    # Out (src: full Source today, allowed by the gate)
    ('U_ok', 'local _d = q.Out "TextBox" "Text" (q.Source(""))'),
    ('U_ok_var', 'local s = q.Source(""); local _d = q.Out "TextBox" "Text" (s)'),
    ('U_ok_size', 'local _d = q.Out "Frame" "AbsoluteSize" (q.Source(Vector2.zero))'),
    ('U_wrongT', 'local _d = q.Out "TextBox" "Text" (q.Source(1))'),
    ('U_derived', 'local _d = q.Out "TextBox" "Text" ((derived :: any) :: Quad.State<string>)'),
    ('U_widerT', 'local _d = q.Out "TextBox" "Text" (q.Source<<string?>>(nil))'),
    ('U_enum_wider', 'local _d = q.Out "TextLabel" "Font" (q.Source<<EnumItem>>(Enum.Font.Arial))'),
    ('U_enum_ok', 'local _d = q.Out "TextLabel" "Font" (q.Source(Enum.Font.Arial))'),
    ('U_any', 'local _d = q.Out "TextBox" "Text" (nil :: any)'),
    ('U_canvas', 'local _d = q.Out "ScrollingFrame" "CanvasSize" (q.Source(UDim2.new()))'),
    ('U_inElem', 'local TextBox = q.Elem "TextBox"; local s2 = q.Source(""); local _x = TextBox { q.Out "TextBox" "Text" (s2) }'),
]


def main():
    label = sys.argv[1] if len(sys.argv) > 1 else 'now'
    lines = HEAD.rstrip('\n').split('\n')
    linemap = {}
    for name, code in CASES:
        lines.append(f'do {code} end')
        linemap[len(lines)] = name
    lines.append('return nil')
    open(PATH, 'w').write('\n'.join(lines) + '\n')
    rel = os.path.relpath(PATH, ROOT)
    cmd = ['mise', 'exec', '--', 'luau-lsp', 'analyze', '--flag:LuauSolverV2=true',
           '--flag:LuauTarjanChildLimit=160000', '--flag:LuauSubtypingIterationLimit=100000',
           '--flag:LuauTypeInferIterationLimit=1000000', '--definitions=scripts/roblox-defs/globalTypes.d.luau',
           '--ignore', '**/luau_packages/**', '--ignore', '**/roblox_packages/**', rel]
    text = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    text = text.stdout + text.stderr
    open(f'/tmp/marker-asym-out/misc-{label}.txt', 'w').write(text)
    errs = {}
    for m in re.finditer(r'^' + re.escape(rel) + r'\((\d+),\d+\): (?:TypeError|SyntaxError): (.*(?:\n(?!\S+\(\d+,\d+\):).*)*)', text, re.M):
        errs.setdefault(int(m.group(1)), []).append(m.group(2).replace('\n', ' ').replace('\t', ''))
    for ln in sorted(errs):
        if ln not in linemap:
            print(f'[{label}] outside cases line {ln}: {errs[ln][0][:200]}')
    for ln, name in linemap.items():
        e = errs.get(ln)
        print(f'{label:8} {name:20} {"E" if e else "."} ' + (f'len={len(e[0])} {e[0][:170]}' if e else ''))


if __name__ == '__main__':
    main()
