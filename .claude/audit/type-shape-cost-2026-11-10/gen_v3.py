#!/usr/bin/env python3
"""Item 3 variants of quad-types/src/init.luau (StateData<T> uses), each asserted to hit exactly once per pair.
v3a-self-marker   : the `self` of State's methods (Compute/Depend/Apply both arms/Observer/Gate) -> StateMarker<T>
v3a2-get-self-marker : v3a + StateData's own `Get` self -> StateMarker<T> (StateData stops being self-recursive)
v3b-cb-fullstate  : Compute's callback parameter and ObserverFn's targetState -> full State<T>
v3c-operator      : NumOp's parameter -> StateMarker<number>; Alternative's returned function self -> StateMarker<T?>
v3c2-alt-default  : v3c + Alternative's default arm `T | StateData<T>` -> `T | StateMarker<T>`
v3e-cb-marker     : Compute's callback parameter -> StateMarker<T> (expected to break `self:Get()`; control only)
"""
from pathlib import Path

A = Path(__file__).resolve().parent
BASE = (A / "init.baseline.luau").read_text()


def apply(src, pairs):
    for old, new in pairs:
        assert src.count(old) == 1, (src.count(old), old)
        src = src.replace(old, new)
    return src


SELF = [
    ("Compute: <U>(self: StateData<T>, fn:", "Compute: <U>(self: StateMarker<T>, fn:"),
    ("Depend: (self: StateData<T>, ...any)", "Depend: (self: StateMarker<T>, ...any)"),
    ("Apply: (<U>(self: StateData<T>, factory: (State<T>) -> U) -> U) & ((self: StateData<T>, factory:",
     "Apply: (<U>(self: StateMarker<T>, factory: (State<T>) -> U) -> U) & ((self: StateMarker<T>, factory:"),
    ("Observer: (self: StateData<T>, fn:", "Observer: (self: StateMarker<T>, fn:"),
    ("Gate: (self: StateData<T>, setup:", "Gate: (self: StateMarker<T>, setup:"),
]
GET = [("Get: (self: StateData<T>) -> T }", "Get: (self: StateMarker<T>) -> T }")]
CB = [
    ("fn: (self: StateData<T>, previous: U?, ...any) -> U", "fn: (self: State<T>, previous: U?, ...any) -> U"),
    ("(targetState: StateData<T>, self: Observer", "(targetState: State<T>, self: Observer"),
]
CBM = [("fn: (self: StateData<T>, previous: U?, ...any) -> U", "fn: (self: StateMarker<T>, previous: U?, ...any) -> U")]
OP = [
    ("export type NumOp = (self: StateData<number>) -> State<number>", "export type NumOp = (self: StateMarker<number>) -> State<number>"),
    ("-> (self: StateData<T?>) -> State<T>,", "-> (self: StateMarker<T?>) -> State<T>,"),
]
ALT = [("Alternative: <T>(default: T | StateData<T>)", "Alternative: <T>(default: T | StateMarker<T>)")]
V = {
    "v3a-self-marker": SELF,
    "v3a2-get-self-marker": SELF + GET,
    "v3b-cb-fullstate": CB,
    "v3c-operator": OP,
    "v3c2-alt-default": OP + ALT,
    "v3e-cb-marker": CBM,
}
for name, pairs in V.items():
    (A / f"variants/{name}.luau").write_text(apply(BASE, pairs))
print("ok", list(V))
