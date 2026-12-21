#!/usr/bin/env python3
"""Check region copies marked with `-- @start-replace: <path>#<NAME>` ... `-- @end-replace`.

A copy that cannot be required across a package boundary (the two kits do not depend on each other) carries the
same region markers as its canon. The canon is the file whose own path the marker names; every other file with
that marker is a copy and must hold the same lines. Plain regions only (no `key=value` options): the lines are
compared verbatim after stripping the indentation common to the region.

Usage: python3 scripts/check-copies.py   (exit 1 on drift or a broken marker)
"""
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
START = re.compile(r"^\s*--\s*@start-replace:\s*(\S+)#(\w+)(\s+\S.*)?$")
END = re.compile(r"^\s*--\s*@end-replace\s*$")


SKIP_DIRS = {"luau_packages", "roblox_packages", "lune_packages", "node_modules"}


def tracked_luau() -> list[str]:
    """The .luau files to scan.

    Git's tracked list, or a walk of the tree where there is no git (publish staging).
    """
    listed = subprocess.run(["git", "ls-files", "*.luau"], cwd=ROOT, capture_output=True, text=True)
    if listed.returncode == 0:
        return [p for p in listed.stdout.splitlines() if p]

    found = []
    for path in ROOT.rglob("*.luau"):
        parts = path.relative_to(ROOT).parts
        if any(part in SKIP_DIRS or part.startswith(".") for part in parts):
            continue
        found.append(str(path.relative_to(ROOT)))
    return sorted(found)


def dedent(lines: list[str]) -> list[str]:
    widths = [len(l) - len(l.lstrip()) for l in lines if l.strip()]
    cut = min(widths, default=0)
    return [l[cut:] if l.strip() else "" for l in lines]


def regions(path: str, errors: list[str]) -> list[tuple[str, str, list[str]]]:
    found = []
    lines = (ROOT / path).read_text(encoding="utf-8").split("\n")
    i = 0
    while i < len(lines):
        m = START.match(lines[i])
        if not m:
            i += 1
            continue
        source, name, opts = m.group(1), m.group(2), m.group(3)
        if opts:
            errors.append(f"{path}:{i + 1}: region options are not supported here: {opts.strip()}")
        j = i + 1
        while j < len(lines) and not END.match(lines[j]):
            j += 1
        if j == len(lines):
            errors.append(f"{path}:{i + 1}: @start-replace without @end-replace")
            break
        found.append((source, name, dedent(lines[i + 1 : j])))
        i = j + 1
    return found


def main() -> int:
    errors: list[str] = []
    canon: dict[tuple[str, str], list[str]] = {}
    copies: list[tuple[str, str, str, list[str]]] = []

    # Collect canon regions and copies
    for path in tracked_luau():
        for source, name, body in regions(path, errors):
            if source == path:
                canon[(source, name)] = body
            else:
                copies.append((path, source, name, body))

    # Compare every copy with its canon
    checked = 0
    for path, source, name, body in copies:
        want = canon.get((source, name))
        if want is None:
            errors.append(f"{path}: region {source}#{name} has no canon (the source file must carry the same markers)")
        elif body != want:
            errors.append(
                f"{path}: region {source}#{name} differs from its canon - edit {source} and copy the region over"
            )
        checked += 1

    for e in errors:
        print(f"FAIL: {e}")
    print(f"check-copies: {checked} region copies, {len(canon)} canon regions, {len(errors)} problems")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
