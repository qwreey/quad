#!/usr/bin/env python3
"""Switch the `Quad.Ref` field between the three forms of task 2.3 (scratch 2026-11-06).
  i      — pure generic function (shipped) + views in q.RefView (always present in this scratch tree)
  ii     — intersection { asOut, asIn } & (<T>(default: T) -> Ref<T>); value = callable table cast `:: any`
  iii    — setmetatable<{ asOut, asIn }, { __call: <T>(self: any, default: T) -> Ref<T> }>; value = callable table
  iiiany — (iii) with the value cast `:: any` (in case the bare value is rejected)
Edits exactly one line in quad-types and one in quad-base, recognizing any of the four forms."""
import os, re, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
QT = os.path.join(ROOT, 'quad-types/src/init.luau')
QB = os.path.join(ROOT, 'quad-base/src/init.luau')
VIEWS = 'asOut: <T>(m: RefOutMarker<T>) -> RefOut<T>, asIn: <T>(m: RefInMarker<T>) -> RefIn<T>'
TYPES = {
    'i': '\tRef: <T>(default: T) -> Ref<T>,',
    'ii': '\tRef: { ' + VIEWS + ' } & (<T>(default: T) -> Ref<T>), -- SCRATCH form ii',
    'iii': '\tRef: setmetatable<{ ' + VIEWS + ' }, { __call: <T>(self: any, default: T) -> Ref<T> }>, -- SCRATCH form iii',
}
TYPES['iiiany'] = TYPES['iii']
CALLABLE = 'setmetatable({ asOut = refAsOut, asIn = refAsIn }, { __call = function(_self: any, v: any) return Ref(v) end })'
VALUES = {
    'i': '\t\tRef = Ref,',
    'ii': '\t\tRef = ' + CALLABLE + ' :: any, -- SCRATCH form ii',
    'iii': '\t\tRef = ' + CALLABLE + ', -- SCRATCH form iii',
    'iiiany': '\t\tRef = ' + CALLABLE + ' :: any, -- SCRATCH form iii (value cast)',
}


def swap(path, table, mode, anchor):
    src = open(path).read().split('\n')
    hits = [k for k, line in enumerate(src) if re.match(anchor, line)]
    assert len(hits) == 1, (path, hits)
    src[hits[0]] = table[mode]
    open(path, 'w').write('\n'.join(src))


mode = sys.argv[1]
swap(QT, TYPES, mode, r'^\tRef: ')
swap(QB, VALUES, mode, r'^\t\tRef = ')
print('form', mode)
