#!/usr/bin/env python3
"""Interleaved A/B timing of quad-types/src/init.luau variants on the real consumer groups.

For each round: for each variant file: copy it over quad-types/src/init.luau, run scripts/relink.sh (refreshes every
package copy), then run each group once, recording wall time and children CPU time (user+sys). Interleaving cancels
slow drift in machine load (other sessions share the 4 CPUs); CPU time is less sensitive to contention than wall time.
Restores the baseline file at the end. Also runs surface-gate.py once per variant (NEG counts).

usage (repo root): choom -n 1000 -- prlimit --data=<budget> -- python3 abrun.py <tag> <rounds> <variant.luau>... -- <group>...
The first variant is the reference.
"""
import resource, shutil, statistics, subprocess, sys, time, re
from pathlib import Path

A = Path(__file__).resolve().parent
ROOT = A.parent.parent.parent
TARGET = ROOT / "quad-types/src/init.luau"
BASE = A / "init.baseline.luau"
tag, rounds = sys.argv[1], int(sys.argv[2])
sep = sys.argv.index("--")
variants = [Path(v) for v in sys.argv[3:sep]]
groups = sys.argv[sep + 1 :]


def install(v):
    shutil.copyfile(v, TARGET)
    subprocess.run(["./scripts/relink.sh"], cwd=ROOT, check=True, capture_output=True)


def cpu():
    r = resource.getrusage(resource.RUSAGE_CHILDREN)
    return r.ru_utime + r.ru_stime


data = {}  # (variant, group) -> [(wall, cpu, code, tc, errs)]
gate = {}
try:
    for v in variants:
        install(v)
        g = subprocess.run(["python3", "scripts/surface-gate.py"], cwd=ROOT, capture_output=True, text=True)
        gate[v.name] = (g.returncode, " | ".join(l for l in g.stdout.splitlines() if l.strip()))
    for r in range(rounds):
        for v in variants:
            install(v)
            for grp in groups:
                c0, t0 = cpu(), time.perf_counter()
                argv = [str(A / "group.sh"), "probe", grp.split(":", 1)[1]] if grp.startswith("probe:") else [str(A / "group.sh"), grp]
                p = subprocess.run(argv, cwd=ROOT, capture_output=True, text=True)
                wall, c = time.perf_counter() - t0, cpu() - c0
                out = p.stdout + p.stderr
                tc = out.lower().count("too complex")
                errs = len(re.findall(r"(TypeError|SyntaxError)", out))
                data.setdefault((v.name, grp), []).append((wall, c, p.returncode, tc, errs))
                if r == 0:
                    (A / "out" / f"{tag}-{v.stem}-{Path(grp).stem}.out").write_text(out)
finally:
    install(BASE)

res = A / "results" / f"{tag}.txt"
with open(res, "a") as f:
    for v in variants:
        f.write(f"{tag} gate[{v.name}]: exit={gate[v.name][0]} {gate[v.name][1]}\n")
    for grp in groups:
        ref = None
        for v in variants:
            rows = data[(v.name, grp)]
            w = [x[0] for x in rows]
            c = [x[1] for x in rows]
            mw, mc = statistics.median(w), statistics.median(c)
            if ref is None:
                ref = (mw, mc)
            line = (f"{tag} {Path(grp).name:9s} {v.name:28s} wall med={mw:.2f}s [{min(w):.2f}-{max(w):.2f}] "
                    f"cpu med={mc:.2f}s [{min(c):.2f}-{max(c):.2f}] "
                    f"d_wall={(mw/ref[0]-1)*100:+.1f}% d_cpu={(mc/ref[1]-1)*100:+.1f}% "
                    f"exit={sorted(set(x[2] for x in rows))} too_complex={max(x[3] for x in rows)} type_errors={max(x[4] for x in rows)}")
            f.write(line + "\n")
            print(line)
for v in variants:
    print(f"gate[{v.name}]: exit={gate[v.name][0]} {gate[v.name][1]}")
