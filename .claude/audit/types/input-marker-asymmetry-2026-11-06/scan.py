#!/usr/bin/env python3
"""Scratch scanner (2026-11-06): where do FULL primitive types sit in INPUT positions?

Same polarity heuristic as scripts/type-surface-check.py (count of enclosing function parameter lists; records whose
alias name ends in Options/Opts/Info flip once) plus two widenings for kits: records ending in `Props`/`Item`/`Entry`
are also input records, and the token set covers every primitive full type, not only State/Source.
Usage: scan.py [--summary] files-or-dirs...   (prints file:line:Token  line)
"""
import os, re, sys
from collections import Counter

PRIMS = ['StateData', 'State', 'Source', 'Ref', 'PreRef', 'PostRef', 'Slot', 'SlotItem', 'Store', 'Context', 'Provider',
         'Effect', 'Observer', 'Tag', 'Attr', 'Modifier', 'Spread', 'Tween', 'TweenData', 'Blocker', 'TimedGate', 'GateHandle']
TOKEN = re.compile(r'(?<![A-Za-z0-9_])(?:(?:QuadTypes|Quad|q|Q|R|RobloxModule|Types)\.)?(' + '|'.join(sorted(PRIMS, key=len, reverse=True)) + r')(?![A-Za-z0-9_])(?!\s*[=:(])')
INPUT_RECORD = re.compile(r'^(?:export )?type ([A-Za-z_]+(?:Options|Opts|Info|Props|Item|Entry))(?:<[^>]*>)? = \{', re.M)


def blank(text):
    sp = lambda m: re.sub(r'[^\n]', ' ', m.group(0))
    text = re.sub(r'--\[(=*)\[.*?\]\1\]', sp, text, flags=re.S)
    text = re.sub(r'"(?:[^"\\\n]|\\.)*"|\'(?:[^\'\\\n]|\\.)*\'|`(?:[^`\\]|\\.)*`', sp, text)
    return re.sub(r'--[^\n]*', sp, text)


def type_regions(text):
    """spans that are type syntax: `type X = ...` bodies (to the next blank-depth line start of a statement) and
    annotations after `:` inside function signatures are hard to bound; we approximate by scanning only
    (a) `type` alias bodies and (b) `function name(...)` parameter lists + return annotation."""
    spans = []
    for m in re.finditer(r'^(?:export )?type [A-Za-z_]+(?:<[^>]*>)? =', text, re.M):
        i = m.end(); depth = 0; j = i
        while j < len(text):
            c = text[j]
            if c in '({[':
                depth += 1
            elif c in ')}]':
                depth -= 1
            elif c == '\n' and depth == 0:
                nxt = text[j + 1:j + 2]
                if nxt and not nxt.isspace() and nxt not in '|&':
                    break
            j += 1
        spans.append((m.start(), j, 'alias'))
    for m in re.finditer(r'\bfunction\s*[A-Za-z_.:]*\s*(?:<[^>]*>)?\s*\(', text):
        i = m.end() - 1; depth = 0
        for j in range(i, len(text)):
            if text[j] == '(':
                depth += 1
            elif text[j] == ')':
                depth -= 1
                if depth == 0:
                    spans.append((i, j + 1, 'fnparams'))
                    break
    return spans


def check(path):
    raw = open(path, encoding='utf-8').read()
    raw_lines = raw.split('\n')
    text = blank(raw)
    match, stack = {}, []
    for i, c in enumerate(text):
        if c == '(':
            stack.append(i)
        elif c == ')' and stack:
            match[stack.pop()] = i
    param_lists = [(o, cl) for o, cl in match.items() if re.match(r'\s*->', text[cl + 1:cl + 40])]
    spans = type_regions(text)
    fnparams = [(o, cl) for o, cl, k in spans if k == 'fnparams']
    records = []
    for m in INPUT_RECORD.finditer(text):
        i, depth = m.end() - 1, 0
        for j in range(i, len(text)):
            if text[j] == '{':
                depth += 1
            elif text[j] == '}':
                depth -= 1
                if depth == 0:
                    records.append((i, j)); break
    out = []
    for m in TOKEN.finditer(text):
        pos = m.start()
        if not any(o <= pos < cl for o, cl, _ in spans):
            continue  # not in type syntax we can bound
        # a value expression like `q.Ref<<T>>(...)` or `Quad.Tag` used as value — skip `<<`
        after = text[m.end():m.end() + 2]
        if after == '<<':
            continue
        pol = sum(1 for o, cl in param_lists if o < pos < cl)
        pol += sum(1 for o, cl in fnparams if o < pos < cl and not any(o2 == o for o2, _ in param_lists))
        pol += sum(1 for o, cl in records if o < pos < cl)
        if pol % 2 == 1:
            if re.search(r'\bself\s*:\s*$', text[max(0, pos - 20):pos]):
                continue
            ln = text.count('\n', 0, pos) + 1
            out.append((ln, m.group(1), raw_lines[ln - 1].strip()))
    return out


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    summary = '--summary' in sys.argv
    files = []
    for a in args:
        if os.path.isdir(a):
            for dp, _, ns in os.walk(a):
                files += [os.path.join(dp, n) for n in ns if n.endswith('.luau')]
        else:
            files.append(a)
    cnt = Counter()
    for f in sorted(files):
        for ln, tok, line in check(f):
            cnt[tok] += 1
            if not summary:
                print(f'{f}:{ln}:{tok}  {line[:150]}')
    print('TOTAL', dict(cnt.most_common()))


if __name__ == '__main__':
    main()
