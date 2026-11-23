#!/usr/bin/env python3
"""Item 5 (coordinator add-on): method fields as `read`.
v5a-read-methods : every method field (a single-tab field whose function type takes `self`, multi-line `List`/`Single`
                   included, plus `StateData.Get` on its one-line type) gets `read`. Operator.Not is excluded (a factory
                   value in a namespace, not a method). Nothing else changes.
v5b-read-quad    : v5a + every function-typed field of `Quad` (constructors, predicates, sugar — `NewModule`, `Ref`,
                   `Source`, `isState`, ...) gets `read`.
"""
import re
from pathlib import Path

A = Path(__file__).resolve().parent
lines = (A / "init.baseline.luau").read_text().split("\n")
METHOD = re.compile(r"^\t([A-Za-z_]+): (<[^>]*>)?\(+(<[^>]*>)?\(?self")
MULTI = re.compile(r"^\t([A-Za-z_]+): <[^>]*>\($")
out_a, n_a = [], 0
for i, l in enumerate(lines):
    if (METHOD.match(l) and not l.startswith("\tNot:")) or (MULTI.match(l) and "self:" in lines[i + 1]):
        l = "\tread " + l[1:]
        n_a += 1
    out_a.append(l)
src_a = "\n".join(out_a)
old = "Get: (self: StateData<T>) -> T }"
assert src_a.count(old) == 1
src_a = src_a.replace(old, "read Get: (self: StateData<T>) -> T }")
n_a += 1
(A / "variants/v5a-read-methods.luau").write_text(src_a)

# v5b: inside `export type Quad = {` ... first line `}` at column 0
out_b, inq, n_b = [], False, 0
for l in src_a.split("\n"):
    if l.startswith("export type Quad = {"):
        inq = True
    elif inq and l == "}":
        inq = False
    if inq and re.match(r"^\t[A-Za-z_]+: [<(]", l):
        l = "\tread " + l[1:]
        n_b += 1
    out_b.append(l)
(A / "variants/v5b-read-quad.luau").write_text("\n".join(out_b))
print(f"v5a: {n_a} method fields made read; v5b: +{n_b} Quad function fields")
