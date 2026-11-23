#!/usr/bin/env python3
"""Ref views + markers variance matrix (scratch, 2026-11-06, user design).

Slot types (X<T>): Ref, RefOut, RefIn, RefOutMarker, RefInMarker (quad-types scratch definitions) plus alternates
for the shape question: RefIn without the phantom (generic Set only / non-generic Set only), RefOut with a
non-generic `self: any` Callback, RefOut without a brand. One module per slot type under
kits/roblox-devui/scratch-marker/, kit gate flags. Prints the matrix (E = diagnostic on that line).
Usage: refview_probe.py [variant ...]
"""
import os, re, subprocess, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
DIR = os.path.join(ROOT, 'kits/roblox-devui/scratch-marker')
VARIANTS = {
    'Ref': 'QT.Ref<T>',
    'RefOut': 'QT.RefOut<T>',
    'RefIn': 'QT.RefIn<T>',
    'OutMk': 'QT.RefOutMarker<T>',
    'InMk': 'QT.RefInMarker<T>',
    # alternates (shape question)
    'In_genSet': '{ Set: <Self>(self: Self, value: T) -> Self }',
    'In_plainSet': '{ Set: (self: any, value: T) -> any }',
    'Out_plainCb': '{ read __quadRefAccepts: (never) -> (), read Value: T, Callback: (self: any, fn: (value: T, ref: any) -> ()) -> any, Unwrap: (self: any) -> T }',
    'Out_noBrand': '{ read Value: T, read Revision: number }',
    # second round: non-generic methods (generic <Self> methods compare their parameters exactly -> invariant)
    'Out2_selfRef': '{ read __quadRefAccepts: (never) -> (), read Value: T, read Revision: number, Callback: (self: any, fn: (value: T, ref: X<T>) -> ()) -> X<T>, WeakCallback: (self: any, fn: (value: T, ref: X<T>) -> ()) -> X<T>, Uncallback: (self: any, fn: (value: T, ref: X<T>) -> ()) -> X<T>, Wait: (self: any, thread: thread?) -> X<T>, Unwrap: (self: any) -> QT.StripNil<T> }',
    'Out3_flat': '{ read __quadRefAccepts: (never) -> (), read Value: T, read Revision: number, Callback: (self: any, fn: (value: T, ref: any) -> ()) -> any, WeakCallback: (self: any, fn: (value: T, ref: any) -> ()) -> any, Uncallback: (self: any, fn: (value: T, ref: any) -> ()) -> any, Wait: (self: any, thread: thread?) -> any, Unwrap: (self: any) -> QT.StripNil<T> }',
    'In2_selfRef': '{ read __quadRefAccepts: (T) -> (), Set: (self: any, value: T) -> X<T> }',
    'In3_flat': '{ read __quadRefAccepts: (T) -> (), Set: (self: any, value: T) -> any }',
    # third round: the callback's ref argument typed with the method-free marker instead of any
    'Out4_mkArg': '{ read __quadRefAccepts: (never) -> (), read Value: T, read Revision: number, Callback: (self: any, fn: (value: T, ref: QT.RefOutMarker<T>) -> ()) -> any, WeakCallback: (self: any, fn: (value: T, ref: QT.RefOutMarker<T>) -> ()) -> any, Uncallback: (self: any, fn: (value: T, ref: QT.RefOutMarker<T>) -> ()) -> any, Wait: (self: any, thread: thread?) -> any, Unwrap: (self: any) -> QT.StripNil<T> }',
    # In3 without the phantom: does the non-generic Set alone give contravariance? (8.9 says it is not checked)
    'In5_noPhantom': '{ Set: (self: any, value: T) -> any }',
    # fourth round (read methods): which RefOut member breaks inline construction into a direct parameter
    'Out6_noUnwrap': '{ read __quadRefAccepts: (never) -> (), read Value: T, read Revision: number, read Callback: (self: any, fn: (value: T, ref: any) -> ()) -> any, read Wait: (self: any, thread: thread?) -> any }',
    'Out7_noCallback': '{ read __quadRefAccepts: (never) -> (), read Value: T, read Revision: number, read Wait: (self: any, thread: thread?) -> any, read Unwrap: (self: any) -> QT.StripNil<T> }',
    'Out9_unwrapPlainT': '{ read __quadRefAccepts: (never) -> (), read Value: T, read Revision: number, read Callback: (self: any, fn: (value: T, ref: any) -> ()) -> any, read Wait: (self: any, thread: thread?) -> any, read Unwrap: (self: any) -> T }',
    'Out10_unwrapGeneric': '{ read __quadRefAccepts: (never) -> (), read Value: T, read Revision: number, read Callback: (self: any, fn: (value: T, ref: any) -> ()) -> any, read Wait: (self: any, thread: thread?) -> any, read Unwrap: <S>(self: S) -> QT.StripNil<T> }',
    'Out8_dataOnly':'{ read __quadRefAccepts: (never) -> (), read Value: T, read Revision: number }',
}
CASES = [  # slot T = Frame?
    ('same', 'q.Ref<<Frame?>>(nil)', 'Quad.Ref<Frame?>'),
    ('PreRef', 'q.PreRef<<Frame?>>(nil)', 'Quad.PreRef<Frame?>'),
    ('PostRef', 'q.PostRef<<Frame?>>(nil)', 'Quad.PostRef<Frame?>'),
    ('sibling', 'q.Ref<<TextLabel?>>(nil)', 'Quad.Ref<TextLabel?>'),
    ('widerBox', 'q.Ref<<GuiObject?>>(nil)', 'Quad.Ref<GuiObject?>'),
    ('refNil', 'q.Ref(nil)', 'Quad.Ref<nil>'),
    ('nonOptT', 'q.Ref<<Frame>>(nil :: any)', 'Quad.Ref<Frame>'),
    ('source', 'q.Source(nil :: Frame?)', 'Quad.Source<Frame?>'),
    ('number', '1', 'number'),
    ('table', '{}', None),
]
CASES_G = [  # slot T = GuiObject?
    ('G_narrowBox', 'q.Ref<<Frame?>>(nil)', 'Quad.Ref<Frame?>'),
    ('G_same', 'q.Ref<<GuiObject?>>(nil)', 'Quad.Ref<GuiObject?>'),
]
POS = {'propReq': 'CReq({{ Ref = {v} }})', 'propOpt': 'COpt({{ Ref = {v} }})', 'param': 'DReq({v})', 'paramOpt': 'DOpt({v})'}
POS_G = {'propReq': 'GReq({{ Ref = {v} }})', 'propOpt': 'GOpt({{ Ref = {v} }})', 'param': 'GD({v})'}


def gen(X):
    lines = ['--!strict', 'local Quad = require("../src/Quad")', 'local QT = require("../luau_packages/quad_types")',
             f'type X<T> = {X}', 'local q: Quad.Q = nil :: any',
             'local function CReq(_p: { read Ref: X<Frame?> }) end', 'local function COpt(_p: { read Ref: X<Frame?>? }) end',
             'local function DReq(_r: X<Frame?>) end', 'local function DOpt(_r: X<Frame?>?) end',
             'local function GReq(_p: { read Ref: X<GuiObject?> }) end', 'local function GOpt(_p: { read Ref: X<GuiObject?>? }) end',
             'local function GD(_r: X<GuiObject?>) end', '']
    lm = {}
    for cases, pos in ((CASES, POS), (CASES_G, POS_G)):
        for name, expr, ty in cases:
            for p, t in pos.items():
                lines.append('do ' + t.format(v=expr) + ' end'); lm[len(lines)] = (name, p, 'inline')
                lines.append(f'do local r = {expr}; ' + t.format(v='r') + ' end'); lm[len(lines)] = (name, p, 'var')
                if ty:
                    lines.append(f'do local r: {ty} = {expr}; ' + t.format(v='r') + ' end'); lm[len(lines)] = (name, p, 'typed')
    lines.append('return nil')
    return '\n'.join(lines) + '\n', lm


def run(rel):
    cmd = ['mise', 'exec', '--', 'luau-lsp', 'analyze', '--flag:LuauSolverV2=true', '--flag:LuauTarjanChildLimit=160000',
           '--flag:LuauSubtypingIterationLimit=100000', '--flag:LuauTypeInferIterationLimit=1000000',
           '--definitions=scripts/roblox-defs/globalTypes.d.luau', '--ignore', '**/luau_packages/**',
           '--ignore', '**/roblox_packages/**', rel]
    p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    return p.stdout + p.stderr


def main():
    names = sys.argv[1:] or list(VARIANTS)
    os.makedirs(DIR, exist_ok=True)
    res = {}
    for v in names:
        src, lm = gen(VARIANTS[v])
        path = os.path.join(DIR, f'rv_{v}.luau'); open(path, 'w').write(src)
        rel = os.path.relpath(path, ROOT)
        text = run(rel)
        open(f'/tmp/marker-asym-out/rv_{v}.txt', 'w').write(text)
        err = {int(m.group(1)) for m in re.finditer(r'^' + re.escape(rel) + r'\((\d+),\d+\): (?:TypeError|SyntaxError)', text, re.M)}
        extra = sorted(ln for ln in err if ln not in lm)
        if extra:
            print(f'[{v}] diagnostics outside case lines: {extra[:5]}')
        for ln, k in lm.items():
            res[(v,) + k] = 'E' if ln in err else '.'
    keys = sorted({k[1:] for k in res}, key=lambda k: (k[0], k[1], k[2]))
    # compress forms: if inline/var/typed agree print one letter, else the three
    print(f'{"case":12} {"position":9} ' + ' '.join(f'{v:12}' for v in names))
    seen = set()
    for (c, p, _) in keys:
        if (c, p) in seen:
            continue
        seen.add((c, p))
        cells = []
        for v in names:
            vals = [res.get((v, c, p, f)) for f in ('inline', 'var', 'typed') if (v, c, p, f) in res]
            cells.append(vals[0] if len(set(vals)) == 1 else '/'.join(vals))
        print(f'{c:12} {p:9} ' + ' '.join(f'{x:12}' for x in cells))


if __name__ == '__main__':
    main()
