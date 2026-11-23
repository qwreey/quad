#!/usr/bin/env python3
"""Ref input-slot variance probe (scratch, 2026-11-06).

Generates one probe module per slot-type variant under kits/roblox-devui/scratch-marker/ (real Roblox classes, the
kit's q type), runs luau-lsp (new solver, the kit gate flag set so too-complex cannot hide a verdict) on each, and
prints a matrix case x form x position -> E (diagnostic on that line) / . (clean).
Variants (all local aliases — no quad-types edit):
  full  = Quad.Ref<T>                                              (today)
  into  = { read __quadRefAccepts: (T) -> () }                     contravariant (= the generated children-array arm)
  co    = { read __quadRefAccepts: unknown, read Value: T }        covariant (StateMarker-like)
  inv   = { read __quadRefAccepts: (T) -> (), read Value: T }      invariant (SourceMarker-like)
Usage: ref_probe.py [--keep]
"""
import os, re, subprocess, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
DIR = os.path.join(ROOT, 'kits/roblox-devui/scratch-marker')
VARIANTS = {
    'full': 'Quad.Ref<T>',
    'into': '{ read __quadRefAccepts: (T) -> () }',
    'co': '{ read __quadRefAccepts: unknown, read Value: T }',
    'inv': '{ read __quadRefAccepts: (T) -> (), read Value: T }',
}
# (name, expr, typed annotation or None)
CASES = [
    ('P_Ref', 'q.Ref<<Frame?>>(nil)', 'Quad.Ref<Frame?>'),
    ('P_PreRef', 'q.PreRef<<Frame?>>(nil)', 'Quad.PreRef<Frame?>'),
    ('P_PostRef', 'q.PostRef<<Frame?>>(nil)', 'Quad.PostRef<Frame?>'),
    ('W_widerBox', 'q.Ref<<GuiObject?>>(nil)', 'Quad.Ref<GuiObject?>'),
    ('N_sibling', 'q.Ref<<TextLabel?>>(nil)', 'Quad.Ref<TextLabel?>'),
    ('N_refNil', 'q.Ref(nil)', 'Quad.Ref<nil>'),
    ('N_nonOptT', 'q.Ref<<Frame>>(nil :: any)', 'Quad.Ref<Frame>'),
    ('N_source', 'q.Source(nil :: Frame?)', 'Quad.Source<Frame?>'),
    ('N_number', '1', 'number'),
    ('N_table', '{}', None),
    ('A_any', '(nil :: any)', 'any'),
]
# slot GuiObject? given a narrower box
CASES_G = [
    ('W_narrowerBox', 'q.Ref<<Frame?>>(nil)', 'Quad.Ref<Frame?>'),
    ('P_exactG', 'q.Ref<<GuiObject?>>(nil)', 'Quad.Ref<GuiObject?>'),
]
POSITIONS = {  # name -> (call template with {v})
    'propReq': 'CReq({{ Ref = {v} }})',
    'propOpt': 'COpt({{ Ref = {v} }})',
    'paramReq': 'DReq({v})',
    'paramOpt': 'DOpt({v})',
}
POSITIONS_G = {
    'propReq': 'GReq({{ Ref = {v} }})',
    'propOpt': 'GOpt({{ Ref = {v} }})',
}


def gen(variant):
    X = VARIANTS[variant]
    lines = ['--!strict', 'local Quad = require("../src/Quad")', f'type X<T> = {X}',
             'local q: Quad.Q = nil :: any', 'local Frame = q.Elem "Frame"',
             'type PReq = { read Ref: X<Frame?> }', 'type POpt = { read Ref: X<Frame?>? }',
             'type GReqT = { read Ref: X<GuiObject?> }', 'type GOptT = { read Ref: X<GuiObject?>? }',
             'local function CReq(_props: PReq) end', 'local function COpt(_props: POpt) end',
             'local function GReq(_props: GReqT) end', 'local function GOpt(_props: GOptT) end',
             'local function DReq(_r: X<Frame?>) end', 'local function DOpt(_r: X<Frame?>?) end',
             # forwarding into the children array (what a kit does with a Ref prop)
             'local function FwdReq(props: PReq): Frame return Frame { props.Ref } end',
             'local function FwdOpt(props: POpt): Frame if props.Ref then return Frame { props.Ref } end return Frame {} end',
             '']
    linemap = {}
    hdr = len(lines)
    linemap[lines.index('local function FwdReq(props: PReq): Frame return Frame { props.Ref } end') + 1] = ('FWD', 'forward', 'propReq')
    linemap[lines.index('local function FwdOpt(props: POpt): Frame if props.Ref then return Frame { props.Ref } end return Frame {} end') + 1] = ('FWD', 'forward', 'propOpt')

    def emit(cases, positions):
        for name, expr, ty in cases:
            for pos, tmpl in positions.items():
                lines.append('do ' + tmpl.format(v=expr) + ' end')
                linemap[len(lines)] = (name, 'inline', pos)
                lines.append(f'do local r = {expr}; ' + tmpl.format(v='r') + ' end')
                linemap[len(lines)] = (name, 'var', pos)
                if ty:
                    lines.append(f'do local r: {ty} = {expr}; ' + tmpl.format(v='r') + ' end')
                    linemap[len(lines)] = (name, 'typedVar', pos)
    emit(CASES, POSITIONS)
    emit(CASES_G, POSITIONS_G)
    lines.append('return nil')
    return '\n'.join(lines) + '\n', linemap


def main():
    os.makedirs(DIR, exist_ok=True)
    results = {}
    msgs = {}
    for v in VARIANTS:
        src, linemap = gen(v)
        path = os.path.join(DIR, f'ref_{v}.luau')
        open(path, 'w').write(src)
        rel = os.path.relpath(path, ROOT)
        cmd = ['mise', 'exec', '--', 'luau-lsp', 'analyze', '--flag:LuauSolverV2=true',
               '--flag:LuauTarjanChildLimit=160000', '--flag:LuauSubtypingIterationLimit=100000',
               '--flag:LuauTypeInferIterationLimit=1000000',
               '--definitions=scripts/roblox-defs/globalTypes.d.luau',
               '--ignore', '**/luau_packages/**', '--ignore', '**/roblox_packages/**', rel]
        out = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
        text = out.stdout + out.stderr
        open(f'/tmp/marker-asym-out/ref_{v}.txt', 'w').write(text)
        errlines = {}
        for m in re.finditer(r'^' + re.escape(rel) + r'\((\d+),\d+\): (TypeError|SyntaxError): (.*)$', text, re.M):
            ln = int(m.group(1))
            errlines.setdefault(ln, []).append(m.group(3))
        unexpected = [ln for ln in errlines if ln not in linemap]
        if unexpected:
            print(f'[{v}] diagnostics outside case lines: {[(ln, errlines[ln][0][:120]) for ln in unexpected]}')
        for ln, key in linemap.items():
            results[(v,) + key] = 'E' if ln in errlines else '.'
            if ln in errlines:
                msgs[(v,) + key] = errlines[ln][0]
    # matrix
    keys = sorted({k[1:] for k in results}, key=lambda k: (k[0], k[2], k[1]))
    print(f'{"case":15} {"position":9} {"form":9} ' + ' '.join(f'{v:5}' for v in VARIANTS))
    for k in keys:
        print(f'{k[0]:15} {k[2]:9} {k[1]:9} ' + ' '.join(f'{results.get((v,) + k, "?"):5}' for v in VARIANTS))
    print()
    for v in VARIANTS:
        key = (v, 'N_sibling', 'inline', 'propOpt')
        key2 = (v, 'N_sibling', 'inline', 'propReq')
        for kk in (key, key2):
            if kk in msgs:
                print(f'msg[{v} {kk[3]} N_sibling] len={len(msgs[kk])}: {msgs[kk][:400]}')


if __name__ == '__main__':
    main()
