#!/usr/bin/env python3
"""RefMarker<T> variance matrix (scratch 2026-11-06), adapted from agent-af54367's refview_probe.py.

Slot type X<T> per variant; one module per variant under kits/roblox-devui/scratch-rm/, kit gate flags (test.sh flag set
+ defs). Cell: E = diagnostic on that line, . = clean. Each module also carries one negative control line
(`local _neg: string = 1`) that must be E — otherwise the run is reported as FALSE-CLEAN.
Usage: refmarker_probe.py <tag> [variant ...]   (tag names the raw-output files, e.g. unwrapRef / unwrapAny)
"""
import os, re, subprocess, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
HERE = os.path.dirname(os.path.abspath(__file__))
DIR = os.path.join(ROOT, 'kits/roblox-devui/scratch-rm')
VARIANTS = {
    'RefMk': 'QT.RefMarker<T>',
    'Ref': 'QT.Ref<T>',
    'OutMk': 'QT.RefOutMarker<T>',
    'InMk': 'QT.RefInMarker<T>',
    'RefOut': 'QT.RefOut<T>',
    'RefIn': 'QT.RefIn<T>',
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
POS_G = {'propReq': 'GReq({{ Ref = {v} }})', 'propOpt': 'GOpt({{ Ref = {v} }})', 'param': 'GD({v})', 'paramOpt': 'GDOpt({v})'}
# expected verdict for an invariant marker (RefMk): accept = same/PreRef/PostRef/G_same, everything else rejected
ACCEPT = {'same', 'PreRef', 'PostRef', 'G_same'}


def gen(X):
    lines = ['--!strict', 'local Quad = require("../src/Quad")', 'local QT = require("../luau_packages/quad_types")',
             f'type X<T> = {X}', 'local q: Quad.Q = nil :: any',
             'local function CReq(_p: { read Ref: X<Frame?> }) end', 'local function COpt(_p: { read Ref: X<Frame?>? }) end',
             'local function DReq(_r: X<Frame?>) end', 'local function DOpt(_r: X<Frame?>?) end',
             'local function GReq(_p: { read Ref: X<GuiObject?> }) end', 'local function GOpt(_p: { read Ref: X<GuiObject?>? }) end',
             'local function GD(_r: X<GuiObject?>) end', 'local function GDOpt(_r: X<GuiObject?>?) end', '']
    lm = {}
    for cases, pos in ((CASES, POS), (CASES_G, POS_G)):
        for name, expr, ty in cases:
            for p, t in pos.items():
                lines.append('do ' + t.format(v=expr) + ' end'); lm[len(lines)] = (name, p, 'inline')
                lines.append(f'do local r = {expr}; ' + t.format(v='r') + ' end'); lm[len(lines)] = (name, p, 'var')
                if ty:
                    lines.append(f'do local r: {ty} = {expr}; ' + t.format(v='r') + ' end'); lm[len(lines)] = (name, p, 'typed')
    lines.append('local _neg: string = 1 -- negative control')
    neg = len(lines)
    lines.append('return nil')
    return '\n'.join(lines) + '\n', lm, neg


def run(rel):
    cmd = ['mise', 'exec', '--', 'luau-lsp', 'analyze', '--flag:LuauSolverV2=true', '--flag:LuauTarjanChildLimit=160000',
           '--flag:LuauSubtypingIterationLimit=100000', '--flag:LuauTypeInferIterationLimit=1000000',
           '--definitions=scripts/roblox-defs/globalTypes.d.luau', '--ignore', '**/luau_packages/**',
           '--ignore', '**/roblox_packages/**', rel]
    p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    return p.stdout + p.stderr


def main():
    tag = sys.argv[1]
    names = sys.argv[2:] or list(VARIANTS)
    os.makedirs(DIR, exist_ok=True)
    os.makedirs(os.path.join(HERE, 'raw'), exist_ok=True)
    res = {}
    for v in names:
        src, lm, neg = gen(VARIANTS[v])
        path = os.path.join(DIR, f'rm_{v}.luau'); open(path, 'w').write(src)
        open(os.path.join(HERE, 'raw', f'rm_{v}.luau'), 'w').write(src)
        rel = os.path.relpath(path, ROOT)
        text = run(rel)
        open(os.path.join(HERE, 'raw', f'rm_{v}.{tag}.txt'), 'w').write(text)
        err = {int(m.group(1)) for m in re.finditer(r'^' + re.escape(rel) + r'\((\d+),\d+\): (?:TypeError|SyntaxError)', text, re.M)}
        if neg not in err:
            print(f'[{v}] FALSE-CLEAN: negative control line {neg} has no diagnostic')
        extra = sorted(ln for ln in err if ln not in lm and ln != neg)
        if extra:
            print(f'[{v}] diagnostics outside case lines: {extra[:5]}')
        if 'too complex' in text:
            print(f'[{v}] "too complex" in output')
        for ln, k in lm.items():
            res[(v,) + k] = 'E' if ln in err else '.'
    print(f'tag={tag}  cell = inline/var/typed (one letter when all agree); E = rejected, . = accepted')
    print(f'{"case":12} {"position":9} ' + ' '.join(f'{v:9}' for v in names))
    seen = set()
    for (c, p, _) in sorted({k[1:] for k in res}, key=lambda k: (k[0], k[1])):
        if (c, p) in seen:
            continue
        seen.add((c, p))
        cells = []
        for v in names:
            vals = [res.get((v, c, p, f)) for f in ('inline', 'var', 'typed') if (v, c, p, f) in res]
            cells.append(vals[0] if len(set(vals)) == 1 else '/'.join(vals))
        print(f'{c:12} {p:9} ' + ' '.join(f'{x:9}' for x in cells))
    if 'RefMk' in names:
        bad = []
        for (v, c, p, f), val in res.items():
            if v != 'RefMk':
                continue
            want = '.' if c in ACCEPT else 'E'
            if val != want:
                bad.append(f'{c}/{p}/{f}={val}')
        print('RefMk vs invariant expectation:', 'all match' if not bad else 'MISMATCH ' + ', '.join(sorted(bad)))


if __name__ == '__main__':
    main()
