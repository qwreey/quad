#!/usr/bin/env python3
"""Run a command N times sequentially; report wall-time median/min/max, max RSS of children,
exit codes, and counts of 'too complex' / TypeError lines in the output.

usage: timeit.py <label> <N> <outfile-prefix> -- <cmd...>
Run under: choom -n 1000 -- prlimit --data=<budget> -- python3 timeit.py ...
"""
import os, re, resource, statistics, subprocess, sys, time

label, n, prefix = sys.argv[1], int(sys.argv[2]), sys.argv[3]
cmd = sys.argv[sys.argv.index("--") + 1 :]
times, codes = [], []
out = ""
for i in range(n):
    t0 = time.perf_counter()
    p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    times.append(time.perf_counter() - t0)
    codes.append(p.returncode)
    out = p.stdout
rss_mb = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss / 1024
lines = [l for l in out.splitlines() if not l.startswith("[INFO]")]
too_complex = sum(1 for l in lines if "too complex" in l)
type_err = sum(1 for l in lines if re.search(r"(TypeError|SyntaxError)", l))
with open(prefix + ".out", "w") as f:
    f.write(out)
med = statistics.median(times)
print(
    f"{label}: median={med:.2f}s min={min(times):.2f}s max={max(times):.2f}s "
    f"spread={(max(times)-min(times)):.2f}s ({(max(times)-min(times))/med*100:.0f}%) n={n} "
    f"exit={sorted(set(codes))} maxrss={rss_mb:.0f}MB too_complex={too_complex} type_errors={type_err}"
)
