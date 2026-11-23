#!/usr/bin/env python3
"""typing-limits 8.26 hole probe for the other self-recursive generics (scratch, 2026-11-06).

Optional slot of a full self-recursive generic vs the marker the surface already has. One case per line, kit gate
flags, kit q type. Prints case -> E/. with the first diagnostic.
Usage: hole_probe.py <label>
"""
import os, re, subprocess, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
PATH = os.path.join(ROOT, 'kits/roblox-devui/scratch-marker/holes.luau')
HEAD = '''--!strict
local Quad = require("../src/Quad")
local QT = require("../luau_packages/quad_types")
local q: Quad.Q = nil :: any
type TweenMarkerScratch<T> = { read __quadTween: true, read Value: T }
local function MFullOpt(_p: { read Modifier: Quad.Modifier<TextButton>? }) end
local function MFullReq(_p: { read Modifier: Quad.Modifier<TextButton> }) end
local function MIntoOpt(_p: { read Modifier: Quad.ModifierInto<TextButton>? }) end
local function SFullOpt(_p: { read Children: Quad.Slot<Frame>? }) end
local function SFullReq(_p: { read Children: Quad.Slot<Frame> }) end
local function SMarkOpt(_p: { read Children: Quad.SlotMarker<Frame>? }) end
local function TFullOpt(_p: { read Pos: Quad.Tween<UDim2>? }) end
local function TFullReq(_p: { read Pos: Quad.Tween<UDim2> }) end
local function TMarkOpt(_p: { read Pos: TweenMarkerScratch<UDim2>? }) end
local function FieldOpt(_p: { read Pos: Quad.ModifierField<UDim2> }) end
local function SrcFullOpt(_p: { read V: Quad.Source<number>? }) end
local function SrcMarkOpt(_p: { read V: Quad.SourceMarker<number>? }) end
local function StFullOpt(_p: { read V: Quad.State<number>? }) end
local function CtxProvOpt(_p: { read P: QT.Provider<number>? }) end
'''
CASES = [
    ('Mod_full_opt_sibling', 'MFullOpt({ Modifier = q.Modifier "Frame" {} })'),
    ('Mod_full_req_sibling', 'MFullReq({ Modifier = q.Modifier "Frame" {} })'),
    ('Mod_into_opt_sibling', 'MIntoOpt({ Modifier = q.Modifier "Frame" {} })'),
    ('Mod_full_opt_ok', 'MFullOpt({ Modifier = q.Modifier "TextButton" {} })'),
    ('Mod_into_opt_ancestor', 'MIntoOpt({ Modifier = q.Modifier "GuiObject" {} })'),
    ('Mod_full_opt_ancestor', 'MFullOpt({ Modifier = q.Modifier "GuiObject" {} })'),
    ('Slot_full_opt_otherT', 'SFullOpt({ Children = q.Slot<<TextLabel>>() })'),
    ('Slot_full_req_otherT', 'SFullReq({ Children = q.Slot<<TextLabel>>() })'),
    ('Slot_mark_opt_otherT', 'SMarkOpt({ Children = q.Slot<<TextLabel>>() })'),
    ('Slot_full_opt_number', 'SFullOpt({ Children = q.Slot<<number>>() })'),
    ('Tween_full_opt_otherT', 'TFullOpt({ Pos = q.Tween({ Value = 1 }) })'),
    ('Tween_full_req_otherT', 'TFullReq({ Pos = q.Tween({ Value = 1 }) })'),
    ('Tween_mark_opt_otherT', 'TMarkOpt({ Pos = q.Tween({ Value = 1 }) })'),
    ('Tween_mark_opt_ok', 'TMarkOpt({ Pos = q.Tween({ Value = UDim2.new() }) })'),
    ('Field_tween_otherT', 'FieldOpt({ Pos = q.Tween({ Value = 1 }) })'),
    ('Field_tween_ok', 'FieldOpt({ Pos = q.Tween({ Value = UDim2.new() }) })'),
    ('Src_full_opt_otherT', 'SrcFullOpt({ V = q.Source("a") })'),
    ('Src_mark_opt_otherT', 'SrcMarkOpt({ V = q.Source("a") })'),
    ('St_full_opt_otherT', 'StFullOpt({ V = q.Source("a") })'),
    ('Prov_opt_otherT', 'CtxProvOpt({ P = q.Context.Provider<<string>>() })'),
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
    p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    text = p.stdout + p.stderr
    open(f'/tmp/marker-asym-out/holes-{label}.txt', 'w').write(text)
    errs = {}
    for m in re.finditer(r'^' + re.escape(rel) + r'\((\d+),\d+\): (?:TypeError|SyntaxError): (.*(?:\n(?!\S+\(\d+,\d+\):).*)*)', text, re.M):
        errs.setdefault(int(m.group(1)), []).append(m.group(2).replace('\n', ' ').replace('\t', ''))
    for ln in sorted(errs):
        if ln not in linemap:
            print(f'[{label}] outside cases line {ln}: {errs[ln][0][:200]}')
    for ln, name in linemap.items():
        e = errs.get(ln)
        print(f'{label:6} {name:24} {"E" if e else "."} ' + (f'len={len(e[0])} {e[0][:150]}' if e else ''))


if __name__ == '__main__':
    main()
