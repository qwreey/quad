#!/usr/bin/env python3
"""Kit type-check measurement (scratch, 2026-11-06 input-marker asymmetry survey).

Usage (from anywhere; paths resolve against the worktree root):
  measure.py run <kit> <mode> [--limit N] [--paths p1 p2 ...] [--tag T]
  measure.py bisect <kit> [--lo 1000] [--hi 80000] [--step 400] [--paths ...] [--tag T]
  kit:  roblox-devui | roblox-material
  mode: noflags | studio (LuauSolverConstraintLimit=1500) | limit (LuauTypeInferIterationLimit=N only) | gate (run.sh flag set)
Same command as kits/*/test/run.sh lines 17-25 minus the flag set. Prints one line per run; full output in OUT_DIR.
Max RSS of the luau-lsp child is reported (resource.getrusage RUSAGE_CHILDREN, KiB).
"""
import argparse, os, re, resource, subprocess, sys, time

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
OUT_DIR = os.environ.get('OUT_DIR', '/tmp/marker-asym-out')


def run(kit, mode, limit=None, paths=None, tag=None):
    K = f'kits/{kit}'
    flags = ['--flag:LuauSolverV2=true']
    if mode == 'studio':
        flags.append('--flag:LuauSolverConstraintLimit=1500')
    elif mode == 'limit':
        flags.append(f'--flag:LuauTypeInferIterationLimit={limit}')
    elif mode == 'gate':
        flags += ['--flag:LuauTarjanChildLimit=160000', '--flag:LuauSubtypingIterationLimit=100000',
                  '--flag:LuauTypeInferIterationLimit=1000000']
    elif mode != 'noflags':
        sys.exit('bad mode')
    paths = paths or [f'{K}/src', f'{K}/gallery', f'{K}/test', f'{K}/stories']
    cmd = ['mise', 'exec', '--', 'luau-lsp', 'analyze', *flags,
           '--definitions=scripts/roblox-defs/globalTypes.d.luau',
           '--ignore', '**/luau_packages/**', '--ignore', '**/roblox_packages/**',
           '--ignore', f'{K}/test/support/**', '--ignore', f'{K}/gallery/*.client.luau', *paths]
    t0 = time.time()
    p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    dt = time.time() - t0
    out = p.stdout + p.stderr
    os.makedirs(OUT_DIR, exist_ok=True)
    name = f'{tag or kit}-{mode}' + (f'-{limit}' if limit else '')
    open(os.path.join(OUT_DIR, name + '.txt'), 'w').write(out)
    only = os.environ.get('ONLY')
    tc = len([l for l in out.splitlines() if 'too complex' in l and (not only or only in l)])
    te = len(re.findall(r': (?:TypeError|SyntaxError)', out))
    rss = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
    files = sorted({m.group(1) for m in re.finditer(r'^(\S+?)\(\d+,\d+\): TypeError: Internal error: Code is too complex', out, re.M)})
    return tc, te, dt, rss, files


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('cmd')
    ap.add_argument('kit')
    ap.add_argument('mode', nargs='?')
    ap.add_argument('--limit', type=int)
    ap.add_argument('--lo', type=int, default=1000)
    ap.add_argument('--hi', type=int, default=80000)
    ap.add_argument('--step', type=int, default=400)
    ap.add_argument('--paths', nargs='*')
    ap.add_argument('--tag')
    a = ap.parse_args()
    if a.cmd == 'run':
        tc, te, dt, rss, files = run(a.kit, a.mode, a.limit, a.paths, a.tag)
        print(f'{a.tag or a.kit} {a.mode} {a.limit or "-"} too_complex={tc} type_errors={te} secs={dt:.1f} maxrss_kb={rss} tc_files={files}', flush=True)
    elif a.cmd == 'bisect':
        lo, hi = a.lo, a.hi  # invariant: hi passes (checked), lo fails (assumed)
        tc, te, dt, _, _ = run(a.kit, 'limit', hi, a.paths, a.tag)
        print(f'  hi={hi} too_complex={tc} secs={dt:.1f}', flush=True)
        if tc:
            print(f'{a.tag or a.kit} bisect: hi={hi} still too complex'); return
        while hi - lo > a.step:
            mid = (lo + hi) // 2
            tc, te, dt, _, _ = run(a.kit, 'limit', mid, a.paths, a.tag)
            print(f'  mid={mid} too_complex={tc} secs={dt:.1f}', flush=True)
            if tc:
                lo = mid
            else:
                hi = mid
        print(f'{a.tag or a.kit} min LuauTypeInferIterationLimit ~ {hi} (fails at {lo})', flush=True)


if __name__ == '__main__':
    main()
