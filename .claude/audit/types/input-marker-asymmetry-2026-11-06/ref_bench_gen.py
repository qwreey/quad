#!/usr/bin/env python3
"""Synthetic consumer-library bench for Ref props (scratch, 2026-11-06).

Writes kits/roblox-devui/scratch-marker/bench_<variant>/{Lib,Use}.luau: `Lib` has N components whose props carry
R Ref-typed fields (slot type X<C?>?, X per variant) next to a few marker-typed value fields (the post-8.41 kit
shape), each body forwards the refs into its element's array part; `Use` calls every component K times with fresh
`q.Ref<<C?>>(nil)` values. Also writes `Neg.luau` with one wrong call per component (a sibling-class Ref) to read the
error text. Variants: full (Quad.Ref<T>), into (contravariant marker), inv (invariant marker).
Usage: ref_bench_gen.py N K R
"""
import os, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
BASE = os.path.join(ROOT, 'kits/roblox-devui/scratch-marker')
VARIANTS = {
    'full': 'Quad.Ref<T>',
    'into': '{ read __quadRefAccepts: (T) -> () }',
    'inv': '{ read __quadRefAccepts: (T) -> (), read Value: T }',
}
CLASSES = ['TextButton', 'Frame', 'TextLabel', 'ImageLabel', 'TextBox', 'ScrollingFrame']
SIBLING = {'TextButton': 'TextLabel', 'Frame': 'TextLabel', 'TextLabel': 'Frame', 'ImageLabel': 'Frame',
           'TextBox': 'Frame', 'ScrollingFrame': 'Frame'}


KINDS = {  # kind -> (variants, slot type per class, value expr per class); usage: ref_bench_gen.py N K R [kind]
    'ref': (VARIANTS, lambda c: f'X<{c}?>?', lambda c: f'q.Ref<<{c}?>>(nil)'),
    'modifier': ({'full': 'Quad.Modifier<T>', 'into': 'Quad.ModifierInto<T>'},
                 lambda c: f'X<{c}>?', lambda c: f'q.Modifier "{c}" {{}}'),
    'refviews': ({'full': 'Quad.Ref<T>', 'out': 'QT.RefOut<T>', 'in': 'QT.RefIn<T>', 'outmk': 'QT.RefOutMarker<T>',
                  'inmk': 'QT.RefInMarker<T>'},
                 lambda c: f'X<{c}?>?', lambda c: f'q.Ref<<{c}?>>(nil)'),
    'tween': ({'full': 'Quad.Tween<T>', 'into': '{ read __quadTween: true, read Value: T }', 'inv': 'Quad.TweenData<T>'},
              lambda c: 'X<UDim2>?', lambda c: 'q.Tween({ Value = UDim2.new() })'),
}


def main():
    N, K, R = map(int, sys.argv[1:4])
    kind = sys.argv[4] if len(sys.argv) > 4 else 'ref'
    variants, slot, value = KINDS[kind]
    for v, X in variants.items():
        d = os.path.join(BASE, f'bench_{v}')
        os.makedirs(d, exist_ok=True)
        lib = ['--!strict', 'local Quad = require("../../src/Quad")', 'local QT = require("../../luau_packages/quad_types")', f'export type X<T> = {X}',
               'type StateMarker<T> = Quad.StateMarker<T>', '']
        for i in range(N):
            c = CLASSES[i % len(CLASSES)]
            fields = [f'\tread Text{i}: (string | StateMarker<string>)?', '\tread Visible: (boolean | StateMarker<boolean>)?',
                      '\tread Size: (UDim2 | StateMarker<UDim2>)?', '\tread OnClick: (() -> ())?',
                      f'\tread Modifier: Quad.ModifierInto<{c}>?']
            fields += [f'\tread Ref{j}: {slot(c)}' for j in range(R)]
            lib.append(f'export type P{i} = {{\n' + ',\n'.join(fields) + ',\n}')
        lib.append('return function(q: Quad.Q)')
        for c in CLASSES:
            lib.append(f'\tlocal E{c} = q.Elem "{c}"')
        lib.append('\tlocal M = {}')
        for i in range(N):
            c = CLASSES[i % len(CLASSES)]
            refs = ', '.join(f'props.Ref{j} :: any' for j in range(R))  # array part: optional refs (nil holes are fine at runtime)
            lib.append(f'\tfunction M.C{i}(props: P{i}): {c}')
            lib.append(f'\t\treturn E{c} {{ Visible = props.Visible, Size = props.Size, {refs} }}')
            lib.append('\tend')
        lib.append('\treturn M')
        lib.append('end')
        open(os.path.join(d, 'Lib.luau'), 'w').write('\n'.join(lib) + '\n')
        use = ['--!strict', 'local Quad = require("../../src/Quad")', 'local LibF = require("./Lib")',
               'local q: Quad.Q = nil :: any', 'local L = LibF(q)', 'local s = q.Source(true)', '']
        for k in range(K):
            for i in range(N):
                c = CLASSES[i % len(CLASSES)]
                refs = ', '.join(f'Ref{j} = {value(c)}' for j in range(R))
                use.append(f'L.C{i}({{ Text{i} = "x", Visible = s, {refs} }})')
        use.append('return nil')
        open(os.path.join(d, 'Use.luau'), 'w').write('\n'.join(use) + '\n')
        neg = ['--!strict', 'local Quad = require("../../src/Quad")', 'local LibF = require("./Lib")',
               'local q: Quad.Q = nil :: any', 'local L = LibF(q)', '']
        for i in range(N):
            c = CLASSES[i % len(CLASSES)]
            neg.append(f'L.C{i}({{ Text{i} = "x", Ref0 = q.Ref<<{SIBLING[c]}?>>(nil) }})')
        neg.append(f'L.C0({{ Text0 = "x", Ref0 = q.Ref<<TextButton?>>(nil), Visible = 1 }})')
        neg.append('return nil')
        open(os.path.join(d, 'Neg.luau'), 'w').write('\n'.join(neg) + '\n')
    print(f'generated N={N} K={K} R={R}')


if __name__ == '__main__':
    main()
