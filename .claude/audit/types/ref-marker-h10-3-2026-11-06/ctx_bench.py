#!/usr/bin/env python3
"""Context-flow cost bench (scratch 2026-11-06): N providers, each carrying a Ref of class C (RefMarker<C?> vs Ref<C?>),
Set on one Context, Get back, convert (marker: q.Marker.toRef), then :Set / .Value / :Unwrap() / :Callback.
Bisects the minimum LuauTypeInferIterationLimit with no "too complex" and no unexpected diagnostic, and times the run
at the gate limit (1e6). Also checks a negative line per module (sibling class into the provider).
Usage: ctx_bench.py N [variant ...]   variants: marker full
"""
import os, re, subprocess, sys, time

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
HERE = os.path.dirname(os.path.abspath(__file__))
DIR = os.path.join(ROOT, 'kits/roblox-devui/scratch-rm')
CLASSES = ['TextButton', 'Frame', 'TextLabel', 'ImageLabel', 'TextBox', 'ScrollingFrame']
SIB = {'TextButton': 'TextLabel', 'Frame': 'TextLabel', 'TextLabel': 'Frame', 'ImageLabel': 'Frame', 'TextBox': 'Frame', 'ScrollingFrame': 'Frame'}
VARIANTS = {'marker': ('QT.RefMarker<{c}?>', 'q.Marker.toRef({x})'), 'full': ('QT.Ref<{c}?>', '{x}')}


def gen(v, n):
    ty, conv = VARIANTS[v]
    L = ['--!strict', 'local Quad = require("../src/Quad")', 'local QT = require("../luau_packages/quad_types")',
         'local q: Quad.Q = nil :: any', 'local ctx = q.Context()', 'local function body()']
    for i in range(n):
        c = CLASSES[i % len(CLASSES)]
        L += [f'\tlocal P{i} = q.Context.Provider<<{ty.format(c=c)}>>("p{i}")',
              f'\tctx:Set(P{i}, q.Ref<<{c}?>>(nil))',
              f'\tlocal b{i} = {conv.format(x=f"ctx:Get(P{i})")}',
              f'\tb{i}:Set(nil)',
              f'\tlocal _v{i}: {c}? = b{i}.Value',
              f'\tlocal _u{i}: {c} = b{i}:Unwrap()',
              f'\tb{i}:Callback(function(value, _r) local _f: {c}? = value end)']
    c0 = CLASSES[0]
    L.append(f'\tctx:Set(P0, q.Ref<<{SIB[c0]}?>>(nil)) -- NEG')
    neg = len(L)
    L += ['end', 'return body']
    return '\n'.join(L) + '\n', neg


def analyze(rel, lim):
    cmd = ['mise', 'exec', '--', 'luau-lsp', 'analyze', '--flag:LuauSolverV2=true', '--flag:LuauTarjanChildLimit=160000',
           '--flag:LuauSubtypingIterationLimit=100000', f'--flag:LuauTypeInferIterationLimit={lim}',
           '--definitions=scripts/roblox-defs/globalTypes.d.luau', '--ignore', '**/luau_packages/**', '--ignore', '**/roblox_packages/**', rel]
    t = time.time()
    p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    return p.stdout + p.stderr, time.time() - t


def verdict(text, rel, neg):
    lines = {int(m.group(1)) for m in re.finditer(r'^' + re.escape(rel) + r'\((\d+),\d+\): TypeError', text, re.M)}
    return ('too complex' not in text) and lines == {neg}, lines


def main():
    n = int(sys.argv[1])
    for v in sys.argv[2:] or list(VARIANTS):
        src, neg = gen(v, n)
        path = os.path.join(DIR, f'ctxbench_{v}.luau'); open(path, 'w').write(src)
        rel = os.path.relpath(path, ROOT)
        text, dt = analyze(rel, 1000000)
        ok, lines = verdict(text, rel, neg)
        open(os.path.join(HERE, 'raw', f'ctxbench_{v}_N{n}.txt'), 'w').write(text)
        ndiag = len(re.findall(r'TypeError', text))
        lo, hi = 1, 1000000
        if ok:
            while lo < hi:  # minimum passing limit
                mid = (lo + hi) // 2
                if verdict(analyze(rel, mid)[0], rel, neg)[0]:
                    hi = mid
                else:
                    lo = mid + 1
        print(f'{v:7} N={n} ok@1e6={ok} errLines={sorted(lines)} negDiagCount={ndiag} time@1e6={dt:.2f}s minInferLimit={lo if ok else "n/a"}')


if __name__ == '__main__':
    main()
