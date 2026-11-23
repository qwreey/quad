#!/usr/bin/env python3
"""Item 5 sub-measure: quad-roblox-types Surface generated setters as `read` (s5) vs read-write (s0).
Interleaved rounds; per round per variant: install Surface file, relink, run roblox/devui/material groups once.
Also runs surface-gate and the surface controls probe per variant. Restores s0 at the end.
usage (repo root, under choom/prlimit): surface_ab.py <rounds>"""
import resource, shutil, statistics, subprocess, sys, time, re
from pathlib import Path

A = Path(__file__).resolve().parent
ROOT = A.parent.parent.parent
TARGET = ROOT / "quad-roblox-types/src/Surface/init.luau"
V = [A / "variants-surface/s0-baseline.luau", A / "variants-surface/s5-read-setters.luau"]
groups = ["roblox", "devui", "material"]
rounds = int(sys.argv[1])


def install(v):
    shutil.copyfile(v, TARGET)
    subprocess.run(["./scripts/relink.sh"], cwd=ROOT, check=True, capture_output=True)


def cpu():
    r = resource.getrusage(resource.RUSAGE_CHILDREN)
    return r.ru_utime + r.ru_stime


data = {}
try:
    for v in V:
        install(v)
        g = subprocess.run(["python3", "scripts/surface-gate.py"], cwd=ROOT, capture_output=True, text=True)
        c = subprocess.run(["python3", str(A / "check.py"), str(A / "p5/surface-controls.luau"), "--show"], cwd=ROOT,
                           capture_output=True, text=True)
        (A / f"results/surface-{v.stem}.txt").write_text(g.stdout + "\n" + c.stdout)
        print(v.stem, "gate exit", g.returncode, g.stdout.strip().replace("\n", " | "))
        print(c.stdout)
    for r in range(rounds):
        for v in V:
            install(v)
            for grp in groups:
                c0, t0 = cpu(), time.perf_counter()
                p = subprocess.run([str(A / "group.sh"), grp], cwd=ROOT, capture_output=True, text=True)
                w, c = time.perf_counter() - t0, cpu() - c0
                out = p.stdout + p.stderr
                data.setdefault((v.stem, grp), []).append((w, c, p.returncode, out.lower().count("too complex"),
                                                           len(re.findall(r"TypeError", out))))
finally:
    install(V[0])
with open(A / "results/surface-ab.txt", "a") as f:
    for grp in groups:
        ref = None
        for v in V:
            rows = data[(v.stem, grp)]
            w = [x[0] for x in rows]; c = [x[1] for x in rows]
            mw, mc = statistics.median(w), statistics.median(c)
            ref = ref or (mw, mc)
            line = (f"surface {grp:9s} {v.stem:18s} wall med={mw:.2f}s [{min(w):.2f}-{max(w):.2f}] cpu med={mc:.2f}s "
                    f"d_cpu={(mc/ref[1]-1)*100:+.1f}% exit={sorted(set(x[2] for x in rows))} "
                    f"too_complex={max(x[3] for x in rows)} type_errors={max(x[4] for x in rows)}")
            f.write(line + "\n"); print(line)
