#!/usr/bin/env python3
"""A kit uses quad only through quad's public surface (2026-10-22 user decision — official kits, condition one).

Checks every `.luau` under a kit's `src/`, `gallery/` and `stories/` (not `test/`: specs may use the repo's mock):
  - a relative `require("...")` resolves inside the kit itself, or to one of quad's package entry points
    (ALLOWED below) — never into a package's own files (`quad-roblox/src/Surface`, `quad-base/src/...`);
  - an `@game/...` require names the kit's own place in the DataModel (`@game/ReplicatedStorage/kits/<name>/`);
  - `src/` never requires quad-base: the kit is a factory of the game's q (gallery/stories may — they are consumers);
  - no access to an underscore member (`x._name`, `x:_name()`) — quad's `_`-prefixed members are private.

usage: python3 scripts/check-kit-surface.py <kit folder>   (e.g. kits/roblox-devui; run from the repo root)
Exit code 1 lists every violation.
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# quad's public entry points as the kits reach them in-repo (the workspace copies the quad-roblox specs use)
ALLOWED = {
    'quad-roblox/luau_packages/quad_base',
    'quad-roblox/luau_packages/quad_types',
    'quad-roblox/src',
}
# the kit itself (`src/`) is a factory of the game's q (`Kit(q)`, 2026-10-22): it never reaches quad-base — only the
# consumer folders (gallery, stories: a game's setup module) install the provider on it
NOT_IN_SRC = {'quad-roblox/luau_packages/quad_base'}
REQUIRE = re.compile(r'require\(\s*"([^"]+)"\s*\)')
PRIVATE = re.compile(r'[A-Za-z0-9_\)\]]\s*[.:]_[A-Za-z]')


def strip_comments(line: str) -> str:
    # good enough for this corpus: a `--` outside a string starts a comment
    out, quote = [], None
    i = 0
    while i < len(line):
        c = line[i]
        if quote:
            out.append(c)
            if c == '\\':
                out.append(line[i + 1:i + 2])
                i += 2
                continue
            if c == quote:
                quote = None
        elif c in '"\'`':
            quote = c
            out.append(c)
        elif line.startswith('--', i):
            break
        else:
            out.append(c)
        i += 1
    return ''.join(out)


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    kit = sys.argv[1].rstrip('/')
    kit_abs = os.path.join(ROOT, kit)
    name = os.path.basename(kit)
    errors = []
    for part in ('src', 'gallery', 'stories'):
        base = os.path.join(kit_abs, part)
        for dp, _dn, fn in os.walk(base):
            for f in fn:
                if not f.endswith('.luau'):
                    continue
                path = os.path.join(dp, f)
                rel_file = os.path.relpath(path, ROOT)
                in_block = False
                for no, line in enumerate(open(path, encoding='utf-8'), 1):
                    if in_block:
                        if ']]' in line:
                            in_block = False
                        continue
                    if re.match(r'\s*--\[=*\[', line) and ']]' not in line:
                        in_block = True
                        continue
                    code = strip_comments(line)
                    for target in REQUIRE.findall(line):
                        if target.startswith('@game/'):
                            if not target.startswith(f'@game/ReplicatedStorage/kits/{name}/'):
                                errors.append(f'{rel_file}:{no}: require "{target}" — outside this kit')
                            continue
                        if target.startswith('@self/'):
                            continue  # the module's own folder (an init.luau's children)
                        if target.startswith('@'):
                            errors.append(f'{rel_file}:{no}: require "{target}" — an alias quad does not publish')
                            continue
                        # Luau require-by-string: relative to the requiring module — an `init.luau` IS its folder,
                        # so its `./` is that folder's parent
                        origin = os.path.dirname(dp) if f == 'init.luau' else dp
                        resolved = os.path.normpath(os.path.join(origin, target))
                        r = os.path.relpath(resolved, ROOT).replace(os.sep, '/')
                        if resolved == kit_abs or resolved.startswith(kit_abs + os.sep):
                            continue
                        if part == 'src' and r in NOT_IN_SRC:
                            errors.append(f'{rel_file}:{no}: require "{target}" — the kit takes q from the game (Kit(q)); it never requires quad-base')
                        elif r not in ALLOWED:
                            errors.append(f'{rel_file}:{no}: require "{target}" — reaches {r}, not a quad package entry point')
                    if PRIVATE.search(code):
                        errors.append(f'{rel_file}:{no}: an underscore member — quad\'s `_` members are private: {line.strip()}')
    if errors:
        print(f'check-kit-surface ({kit}): {len(errors)} violation(s)')
        for e in errors:
            print('  ' + e)
        sys.exit(1)
    print(f'check-kit-surface ({kit}): only quad public entry points')


if __name__ == '__main__':
    main()
