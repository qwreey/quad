#!/usr/bin/env python3
"""Current-tree H10-3 A/B: switch the four callable-namespace types in quad-types between the shipped
setmetatable<A, B> form ("smt") and the function∩table intersection form ("inter").
In "inter" the module-side values in quad-base get a `:: any` cast (the value cast that H10-4 says fails).
Originals are saved once to /tmp/h103-cur-orig/ and "smt" restores from there (no git restore)."""
import os, re, shutil, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../.."))
QT = os.path.join(ROOT, "quad-types/src/init.luau")
QB = os.path.join(ROOT, "quad-base/src/init.luau")
SAVE = "/tmp/h103-cur-orig"

INTER = {
    "TagConstructor": "export type TagConstructor = ((...TagNames?) -> Tag) & { Merged: (...TagMarker?) -> Tag }",
    "ContextConstructor": "export type ContextConstructor = (() -> Context) & { Provider: <T>(name: string?) -> Provider<T> }",
}
INTER_MULTI = {
    "AttrConstructor": "export type AttrConstructor = ((...any) -> Attr) & {\n\tMerged: (...Attr) -> Attr,\n\tOverridden: (...Attr) -> Attr,\n}",
    "ModifierConstructor": "export type ModifierConstructor = ((...(Modifier | { [string]: any })) -> Modifier) & {\n\tOverridden: (...any) -> any,\n\tTypedFactory: <T>(name: string) -> (...(Modifier | { [string]: any })) -> T,\n\tDefineSubtype: (parent: string, subtype: string) -> (),\n}",
}


def main(mode: str) -> None:
    os.makedirs(SAVE, exist_ok=True)
    for p in (QT, QB):
        dst = os.path.join(SAVE, os.path.basename(os.path.dirname(os.path.dirname(p))) + ".init.luau")
        if not os.path.exists(dst):
            shutil.copy(p, dst)
    if mode == "smt":
        for p in (QT, QB):
            shutil.copy(os.path.join(SAVE, os.path.basename(os.path.dirname(os.path.dirname(p))) + ".init.luau"), p)
        print("restored")
        return
    src = open(os.path.join(SAVE, "quad-types.init.luau")).read()
    for name, repl in INTER.items():
        src, n = re.subn(r"^export type %s = setmetatable<.*$" % name, repl, src, flags=re.M)
        assert n == 1, name
    for name, repl in INTER_MULTI.items():
        src, n = re.subn(r"^export type %s = setmetatable<\{\n.*?\n\}, \{ __call: [^\n]*\}>$" % name, repl, src, flags=re.M | re.S)
        assert n == 1, name
    open(QT, "w").write(src)
    b = open(os.path.join(SAVE, "quad-base.init.luau")).read()
    for line in ("Tag = TagModule.Tag,", "Attr = AttrModule.Attr,", "Modifier = ModifierModule.Modifier,"):
        assert b.count(line) == 1, line
        b = b.replace(line, line[:-1] + " :: any,")
    b, n = re.subn(r"^(\t+Context = )([A-Za-z.]+),", r"\1\2 :: any,", b, flags=re.M)
    assert n == 1, "Context"
    open(QB, "w").write(b)
    print("intersection form written")


if __name__ == "__main__":
    main(sys.argv[1])
