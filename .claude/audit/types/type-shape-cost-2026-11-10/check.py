#!/usr/bin/env python3
"""Correctness check for a probe file: every line marked `-- NEG` must carry a diagnostic, no other line may
(LocalUnused/FunctionUnused lints ignored). `-- SHOW` lines print their diagnostics whether or not they error
(used to record what a misuse reports). Also reports 'too complex'.

usage: check.py <probe.luau> [--show]   (run from repo root; analyzer = group.sh probe — the test.sh flag set)
exit 0 = all NEG hit, no extra, no too complex.
"""
import re, subprocess, sys
from pathlib import Path

A = Path(__file__).resolve().parent
path = sys.argv[1]
show_all = "--show" in sys.argv
src = Path(path).read_text().splitlines()
neg = {i + 1 for i, l in enumerate(src) if re.search(r"--\s*NEG\b", l)}
showl = {i + 1 for i, l in enumerate(src) if re.search(r"--\s*SHOW\b", l)}
r = subprocess.run([str(A / "group.sh"), "probe", path], capture_output=True, text=True)
out = r.stdout + r.stderr
name = Path(path).name
diags = {}
blocks = re.split(r"\n(?=\S+\.luau\(\d+,\d+\): |\[INFO\])", out)
for b in blocks:
    m = re.match(re.escape(name) + r"\((\d+),\d+\): (\w+): (.*)", b.strip(), re.S)
    if not m:
        m = re.match(r"\S*" + re.escape(name) + r"\((\d+),\d+\): (\w+): (.*)", b.strip(), re.S)
    if not m or m.group(2) in ("LocalUnused", "FunctionUnused", "LocalShadow", "ImportUnused", "SameLineStatement"):
        continue
    diags.setdefault(int(m.group(1)), []).append(m.group(2) + ": " + " ".join(m.group(3).split()))
hit = set(diags)
missed = sorted(neg - hit)
extra = sorted(hit - neg - showl)
tc = out.lower().count("too complex")
ok = not missed and not extra and tc == 0
print(f"{name}: NEG {len(neg & hit)}/{len(neg)} missed={missed} extra={extra} too_complex={tc} -> {'OK' if ok else 'FAIL'}")
for ln in sorted(set(missed) | set(extra) | (showl if True else set()) | (hit if show_all else set())):
    msgs = diags.get(ln, ["(no diagnostic)"])
    print(f"  L{ln} [{src[ln-1].strip()[:90]}]")
    for d in msgs:
        print(f"      ({len(d)} chars) {d[:600]}")
sys.exit(0 if ok else 1)
