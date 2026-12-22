#!/usr/bin/env python3
"""doc-snippets.py — the docs snippet gate (test.sh). Every ```luau block under docs/{getting-started,how-to,reference,extend}
is checked; the fence info string carries the block's marks (user decision 2026-11-10, round16 §2′).

Marks (closed vocabulary — `.claude/tools/doc-check.py` rejects anything else after `luau` on a fence line):
  continue          append this block to the previous checked block of the same file (and that block's own chain):
                    names the earlier blocks define are in scope. A chain never includes an `error=` block, a
                    signature block, or a module body (a block that returns at top level — it is its own file).
  skip              neither checked nor run (an elided fragment, a pseudo-code sketch).
  no-run            type-checked (how-to/reference) / parsed (getting-started) but not run on the mock
                    (engine services, input, a kit) — a block that continues a no-run block is not run either.
  error=QuadNNNN    the run must raise that id (an intentional error example).
  collapse={A-B,C-D} display only: the docs site folds those line ranges (Expressive Code collapsible sections).
                    No spaces inside the braces; ranges are 1-based, ascending and inside the block. Goes with any mark.
Unmarked = checked. A block whose top-level lines are all signature lines (`Name: (…) -> …`, `read X: T`,
`f<T>(x: T) -> U`, with `type` lines and closers allowed beside them) is excluded automatically; any other unmarked
block that does not parse FAILS (an elision is marked `skip`, not guessed).

Modes per track (same decision): getting-started = parse + mock run (the tutorial's screen code is nonstrict, and the
new solver reports next to nothing in nonstrict); how-to, reference and extend = new-solver strict type check (the exact flag
set of test.sh's quad-roblox group) + mock run. Inside a strict block, a code line whose trailing comment starts with
`-- 타입 에러` must carry a diagnostic (an intentional type error); any other diagnostic fails.

Context every block gets (deterministic, not guessed): `q` = a copy of the setup module from
getting-started/13-component-types.md §1 - the 01-setup.md module plus the marker types (so the type names a doc may use
are exactly the ones that module re-exports; the 01 block itself is still strict-checked), `QuadTypes` = quad_types and
`RobloxModule` = quad_roblox when used without a local (the reference pages declare those once per page), and the
modules the docs create — a block whose first line is `-- 새 파일: …/Name` (or `-- (Name.luau …` / `-- Name.luau`) and
that returns at top level is registered as module `Name` (getting-started: for the rest of the track, the tutorial's
files persist across chapters; elsewhere: for the rest of the page), so a later `require(".../Name")` resolves.

Runs use the real quad-roblox provider on quad-base's mock (`scripts/doc-snippets-runshim.luau`).
Controls: a strict file that must carry two diagnostics, a run that must raise, and a run that must pass — if a control
misbehaves the gate fails (a checker that gave up would otherwise pass everything).

Usage: python3 scripts/doc-snippets.py [--only SUBSTR] [-v]     (needs ./scripts/relink.sh first — test.sh runs it)
Exit 0 = every block passes and the controls behave. Work files: .doc-snippets/ (gitignored, rewritten each run).
"""
import argparse
import concurrent.futures
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WORK = ROOT / ".doc-snippets"
TRACKS = {"getting-started": "run", "how-to": "strict", "reference": "strict", "extend": "strict"}
FLAGS = ["--flag:LuauSolverV2=true", "--flag:LuauTarjanChildLimit=160000",
         "--flag:LuauSubtypingIterationLimit=100000", "--flag:LuauTypeInferIterationLimit=1000000"]
DEFS = "--definitions=scripts/roblox-defs/globalTypes.d.luau"

FENCE = re.compile(r"^(\s*)(`{3,})luau(?:[ \t]+(.*?))?[ \t]*$")
MARK = re.compile(r"^(continue|skip|no-run|error=Quad\d{4})$")
COLLAPSE = re.compile(r"^collapse=\{(\d+-\d+(?:,\d+-\d+)*)\}$")
NEG_LINE = re.compile(r"^\s*[^\s-].*?--\s*타입 에러")  # code first, then a trailing `-- 타입 에러...` comment

# `Name: T`, `read Name: T`, `q.X: (...) -> ...`, `<Field>: ...`, `As<Class>: ...` (a member declaration - never valid Luau)
SIG_MEMBER = re.compile(r"^(read\s+|write\s+)?<?[A-Za-z_][\w.]*>?(<[^>]*>)?\??\s*:\s+\S")
# `f<T>(x: T) -> U` / `f(x): U` / `(x: T) -> U` (a function signature line)
SIG_FUNC = re.compile(r"^([A-Za-z_][\w.:]*\s*(<[^>]*>)?\s*)?\(.*\)\s*(:\s+\S.*|->.*)$")
TYPE_LINE = re.compile(r"^(export\s+)?type\s+\w")
CLOSER = re.compile(r"^[})\]&|]")

def dep_path(pkg):
    """Where quad-roblox's copy of `pkg` lives, as a require path from the work folder."""
    # In the repo these are luau-target dependencies (luau_packages); publish.py's staging turns them into
    # roblox-target ones, which moves the copies to roblox_packages.
    for folder in ("luau_packages", "roblox_packages"):
        if (ROOT / "quad-roblox" / folder / f"{pkg}.luau").exists():
            return f"../quad-roblox/{folder}/{pkg}"
    return f"../quad-roblox/luau_packages/{pkg}"


REQ_MAP = [
    (r'require\("@game/ReplicatedStorage/roblox_packages/quad_base"\)', f'require("{dep_path("quad_base")}")'),
    (r'require\("@game/ReplicatedStorage/roblox_packages/quad_roblox"\)', 'require("../quad-roblox/src")'),
    (r'require\("@game/ReplicatedStorage/roblox_packages/quad_types"\)', f'require("{dep_path("quad_types")}")'),
    (r'require\("@game/ReplicatedStorage/kits/roblox-devui/src"\)', 'require("../kits/roblox-devui/src")'),
    (r'require\("\.\./roblox_packages/quad_types"\)', f'require("{dep_path("quad_types")}")'),
    (r'require\("\.\./roblox_packages/quad_roblox_types"\)', 'require("../quad-roblox/roblox_packages/quad_roblox_types")'),
    (r'require\("\.\./luau_packages/quad_base"\)', f'require("{dep_path("quad_base")}")'),
]
Q_USE = re.compile(r"(?<![\w.:'\"])q(?![\w'\"])")  # the identifier `q` (q.Elem, q:Method, Devui(q))
HOT = re.compile(r"^--!(strict|nonstrict|nocheck)\s*$", re.M)


def strip_comments(code):
    code = re.sub(r"--\[(=*)\[.*?\]\1\]", "", code, flags=re.S)
    return re.sub(r"--.*", "", code)


def extract():
    blocks, bad = [], []
    for track in TRACKS:
        for path in sorted((ROOT / "docs" / track).rglob("*.md")):
            rel = path.relative_to(ROOT).as_posix()
            lines = path.read_text().split("\n")
            i, idx = 0, 0
            while i < len(lines):
                m = FENCE.match(lines[i])
                if not m:
                    i += 1
                    continue
                indent, ticks = m.group(1), m.group(2)
                marks = (m.group(3) or "").split()
                collapses = [mk for mk in marks if mk.startswith("collapse=")]
                marks = [mk for mk in marks if not mk.startswith("collapse=")]
                j, body = i + 1, []
                while j < len(lines) and not re.match(r"^\s*" + ticks + r"\s*$", lines[j]):
                    l = lines[j]
                    body.append(l[len(indent):] if l.startswith(indent) else l.lstrip())
                    j += 1
                idx += 1
                b = {"id": f"{rel}#{idx}", "file": rel, "track": track, "mode": TRACKS[track], "idx": idx,
                     "fence": i + 1, "line": i + 2, "code": "\n".join(body), "marks": marks}
                for mk in marks:
                    if not MARK.match(mk):
                        bad.append(f"{rel}:{i + 1}: unknown mark {mk!r} (vocabulary: continue, skip, no-run, error=QuadNNNN)")
                if "skip" in marks and len(marks) > 1:
                    bad.append(f"{rel}:{i + 1}: `skip` takes no other mark")
                for mk in collapses:
                    cm = COLLAPSE.match(mk)
                    if not cm:
                        bad.append(f"{rel}:{i + 1}: malformed {mk!r} (write collapse={{1-12,24-40}}, no spaces)")
                        continue
                    last = 0
                    for rng in cm.group(1).split(","):
                        lo, hi = (int(n) for n in rng.split("-"))
                        if not (last < lo <= hi <= len(body)):
                            bad.append(f"{rel}:{i + 1}: collapse range {rng} is out of order or outside the block ({len(body)} lines)")
                        last = hi
                b["error"] = next((mk.split("=", 1)[1] for mk in marks if mk.startswith("error=")), None)
                blocks.append(b)
                i = j + 1
    return blocks, bad


def is_signature(code):
    top = [l for l in strip_comments(code).split("\n") if l.strip() and not l[0].isspace()]
    if not top:
        return False
    sig = [l for l in top if SIG_MEMBER.match(l) or SIG_FUNC.match(l)]
    return bool(sig) and all(SIG_MEMBER.match(l) or SIG_FUNC.match(l) or TYPE_LINE.match(l) or CLOSER.match(l) for l in top)


def has_top_return(code):
    depth = 0
    for l in strip_comments(code).split("\n"):
        s = re.sub(r'"[^"]*"|\'[^\']*\'|`[^`]*`', '""', l)
        if depth <= 0 and re.match(r"^\s*return\b", s):
            return True
        depth += len(re.findall(r"\b(function|do|then|repeat)\b", s)) - len(re.findall(r"\b(end|until)\b", s))
        depth -= len(re.findall(r"\belseif\b", s))
    return False


def module_name(code):
    if not re.search(r"^return\b", code, re.M):
        return None
    for l in code.split("\n")[:2]:
        l = l.strip()
        m = re.match(r"^--\s*새 파일:\s*\S*/([A-Za-z][A-Za-z0-9]*)", l) or re.match(r"^--\s*\(?([A-Z][A-Za-z0-9]*)\.luau\b", l)
        if m and m.group(1) not in ("Main", "Quad"):  # Quad = the setup module, handled separately
            return m.group(1)
    return None


def rewrite(code, modules):
    for pat, rep in REQ_MAP:
        code = re.sub(pat, rep, code)
    code = re.sub(r'require\("(?:@game/ReplicatedStorage/Client/UI/|\./)Quad"\)', 'require("./Quad")', code)

    def mod(m):
        return f'require("./{modules[m.group(1)]}")' if m.group(1) in modules else m.group(0)
    return re.sub(r'require\("(?:@game/ReplicatedStorage/Client/UI/|\./)([A-Za-z][A-Za-z0-9]*)"\)', mod, code)


def prelude(text):
    head = []
    if Q_USE.search(text):
        head.append('local q = require("./Quad") -- doc-snippets prelude')
    if re.search(r"\bQuadTypes\.", text) and not re.search(r"\b(local|const)\s+QuadTypes\b", text):
        head.append(f'local QuadTypes = require("{dep_path("quad_types")}") -- doc-snippets prelude')
    if re.search(r"\bRobloxModule\.", text) and not re.search(r"\b(local|const)\s+RobloxModule\b", text):
        head.append('local RobloxModule = require("../quad-roblox/src") -- doc-snippets prelude')
    return head


def drop_types(text, names):
    if not names:
        return text
    out, skip, depth = [], False, 0
    for l in text.split("\n"):
        m = re.match(r"^(?:export\s+)?type\s+(\w+)", l)
        if not skip and m and m.group(1) in names:
            skip, depth = True, 0
        if skip:
            depth += l.count("{") + l.count("(") - l.count("}") - l.count(")")
            out.append("-- (dropped) " + l)
            if depth <= 0:
                skip = False
            continue
        out.append(l)
    return "\n".join(out)


def analyze(paths):
    cmd = ["mise", "exec", "--", "luau-lsp", "analyze", *FLAGS, DEFS,
           "--ignore", "**/luau_packages/**", "--ignore", "**/roblox_packages/**", *paths]
    r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    out = r.stdout + r.stderr
    diags, last = {}, None
    for line in out.splitlines():
        m = re.match(r"^(.*?\.luau)\((\d+),(\d+)\): (\w+): (.*)$", line)
        if not m:
            if last is not None and not line.startswith("[INFO]"):
                last[3] += " " + line.strip()
            continue
        last = None
        if m.group(4) not in ("TypeError", "SyntaxError"):
            continue
        last = [int(m.group(2)), int(m.group(3)), m.group(4), m.group(5)]
        diags.setdefault(Path(m.group(1)).name, []).append(last)
    return diags, out


def reflect_table(blocks):
    text = (ROOT / "scripts/roblox-defs/globalTypes.d.luau").read_text()
    classes = {}
    for m in re.finditer(r"^declare extern type (\w+)(?: extends (\w+))? with\n(.*?)^end", text, re.M | re.S):
        props, events = [], []
        for l in m.group(3).split("\n"):
            mm = re.match(r"^\t(read\s+)?([A-Za-z_]\w*):\s*(.*)$", l)
            if not mm:
                continue
            if mm.group(3).startswith("RBXScriptSignal"):
                events.append(mm.group(2))
            elif not mm.group(1):  # `read X` = not writable
                props.append(mm.group(2))
        classes[m.group(1)] = (m.group(2), props, events)
    wanted = set()
    for b in blocks:
        wanted |= set(re.findall(r"\b([A-Z][A-Za-z0-9]+)\b", b["code"]))
    out = ["-- generated by scripts/doc-snippets.py", "return {"]
    for key, pos in (("props", 1), ("events", 2)):
        out.append(f"\t{key} = {{")
        for w in sorted(x for x in wanted if x in classes):
            acc, c = set(), w
            while c in classes:
                acc |= set(classes[c][pos])
                c = classes[c][0]
            out.append(f"\t\t{w} = {{ " + ", ".join(f'"{x}"' for x in sorted(acc)) + " },")
        out.append("\t},")
    out.append("}")
    return "\n".join(out) + "\n"


def run_luau(path):
    try:
        r = subprocess.run(["mise", "exec", "--", "luau", str(path.relative_to(ROOT))], cwd=ROOT,
                           capture_output=True, text=True, timeout=60)
        return r.returncode, r.stdout, r.stderr
    except subprocess.TimeoutExpired:
        return -9, "", "TIMEOUT"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only")
    ap.add_argument("-v", "--verbose", action="store_true")
    args = ap.parse_args()
    t0 = time.time()
    blocks, bad = extract()
    fails = list(bad)
    if WORK.exists():
        shutil.rmtree(WORK)
    WORK.mkdir()

    # setup module (the doc's own text, requires pointed at this repo)
    is_setup = lambda b, page: b["file"].endswith(page) and "return Quad:UseProvider" in b["code"]
    setup = next(b for b in blocks if is_setup(b, "getting-started/01-setup.md"))
    # `q` is the 13-component-types.md module: 01's module plus the marker types the later pages write as q.StateMarker
    full_setup = next(b for b in blocks if is_setup(b, "getting-started/13-component-types.md"))
    (WORK / "QuadSetup01.luau").write_text(rewrite(setup["code"], {}) + "\n")
    st = rewrite(full_setup["code"], {})
    (WORK / "Quad.luau").write_text(st + "\n")
    run_setup, n_ret = re.subn(r"^return (Quad:UseProvider\(.*\))$",
                               r'local __q = \1\nrequire("./_shim").install(__q)\nreturn __q', st, flags=re.M)
    if n_ret != 1:
        fails.append(f"{full_setup['file']}:{full_setup['line']}: setup module: no `return Quad:UseProvider(...)` line to hook the run shim on")
    (WORK / "QuadRun.luau").write_text(HOT.sub("", run_setup) + "\n")
    (WORK / "_shim.luau").write_text((ROOT / "scripts/doc-snippets-runshim.luau").read_text())
    (WORK / "_reflect.luau").write_text(reflect_table(blocks))

    # classify, register modules, build chains
    registry = {}
    by_file = {}
    for b in blocks:
        by_file.setdefault(b["file"], []).append(b)
        b["kind"] = ("skip" if "skip" in b["marks"] else "setup" if b is setup else
                     "signature" if is_signature(b["code"]) else "check")
    scope_of = lambda b: b["track"] if b["track"] == "getting-started" else b["file"]
    first = {}
    for b in blocks:
        if b["kind"] not in ("check", "setup"):
            continue
        safe = re.sub(r"[^A-Za-z0-9]", "_", b["file"].removeprefix("docs/").removesuffix(".md"))
        name = module_name(b["code"])
        b["stem"] = f"m_{safe}_{b['idx']:03d}_{name}" if name else f"s_{safe}_{b['idx']:03d}"
        if name:
            first.setdefault(scope_of(b), {}).setdefault(name, b["stem"])
    for b in blocks:
        if b["kind"] not in ("check", "setup"):
            continue
        # a require resolves to the latest definition so far in scope, else the first one later on the page
        scope = registry.setdefault(scope_of(b), dict(first.get(scope_of(b), {})))
        b["rewritten"] = rewrite(b["code"], scope)
        name = module_name(b["code"])
        if name:
            scope[name] = b["stem"]
        # chain: previous non-skip, non-signature block of the same file, recursively while blocks say `continue`
        chain = []
        if "continue" in b["marks"]:
            # module bodies (a top-level `return`) are files of their own, not script prefixes - never chained in
            prev = [p for p in by_file[b["file"]] if p["idx"] < b["idx"] and p["kind"] == "check"
                    and not has_top_return(p["code"])]
            if not prev:
                fails.append(f"{b['file']}:{b['fence']}: `continue` with no earlier checked block in this file")
            else:
                p = prev[-1]
                chain = p.get("chain", []) + ([p] if p["error"] is None else [])
                if p["error"] is not None:
                    chain = p.get("chain", [])
        b["chain"] = chain

    # type/parse check: one luau-lsp run over every block file
    files = []
    for b in blocks:
        if b["kind"] not in ("check",):
            continue
        if args.only and args.only not in b["id"]:
            continue
        pre = "\n".join(p["rewritten"] for p in b["chain"])
        pre = HOT.sub("-- (hot comment of an earlier block)", pre)
        pre = drop_types(pre, set(re.findall(r"^(?:export\s+)?type\s+(\w+)", b["rewritten"], re.M)))
        own = HOT.sub("-- (hot comment)", b["rewritten"])
        head = ["--!strict" if b["mode"] == "strict" else "--!nocheck"] + prelude(pre + "\n" + own)
        text = "\n".join(head + ([pre] if pre else []) + [own]) + "\n"
        b["offset"] = len(head) + (len(pre.split("\n")) if pre else 0)
        (WORK / (b["stem"] + ".luau")).write_text(text)
        files.append(b)
    (WORK / "zz_control.luau").write_text('--!strict\nlocal q = require("./Quad")\nlocal _x: q.State<number> = q.Source("x")\n'
                                          'local _l = q.Elem "TextLabel" { Text = 42 }\n')
    diags, raw = analyze([str((WORK / n).relative_to(ROOT)) for n in
                          ["Quad.luau", "QuadSetup01.luau", "zz_control.luau"] + [b["stem"] + ".luau" for b in files]])
    control = {d[0] for d in diags.get("zz_control.luau", [])}
    controls_ok = {3, 4} <= control and "too complex" not in raw.lower()
    if not controls_ok:
        fails.append(f"CONTROL: the strict control file did not get its two diagnostics (got lines {sorted(control)}) — the checker is not checking")
    for name, src in (("QuadSetup01.luau", setup), ("Quad.luau", full_setup)):
        for d in diags.get(name, []):
            fails.append(f"{src['file']}:{src['line'] + d[0] - 1}: setup module: {d[2]}: {d[3][:300]}")
    for b in files:
        ds = diags.get(b["stem"] + ".luau", [])
        pre_syntax = [d for d in ds if d[0] <= b["offset"] and d[2] == "SyntaxError"]
        if pre_syntax:
            fails.append(f"{b['file']}:{b['line']}: the `continue` chain does not parse: {pre_syntax[0][3][:200]}")
        own = [d for d in ds if d[0] > b["offset"]]
        lines = b["code"].split("\n")
        neg = {k for k, l in enumerate(lines) if NEG_LINE.search(l)}
        hit = set()
        for d in own:
            k = d[0] - 1 - b["offset"]
            if b["mode"] != "strict" and d[2] != "SyntaxError":
                continue
            if k in neg and d[2] == "TypeError":
                hit.add(k)
                continue
            fails.append(f"{b['file']}:{b['line'] + k}: {d[2]}: {d[3][:300]}")
        for k in sorted(neg - hit):
            what = "has no diagnostic" if b["mode"] == "strict" else "is in a track without type checking"
            fails.append(f"{b['file']}:{b['line'] + k}: line marked `-- 타입 에러` {what}")
        b["parsed"] = not any(d[2] == "SyntaxError" for d in own)

    # mock run
    G = 'require("./_shim").globals(getfenv(1))\n'
    runs = []
    for b in blocks:
        if b["kind"] != "check":
            continue
        runnable = "no-run" not in b["marks"] and all("no-run" not in p["marks"] for p in b["chain"])
        b["runnable"] = runnable
        own = HOT.sub("", b["rewritten"])
        pre = HOT.sub("", "\n".join(p["rewritten"] for p in b["chain"]))
        q = ['local q = require("./QuadRun")'] if Q_USE.search(pre + own) else []
        if b["stem"].startswith("m_"):
            # the module file the other runs require: plain module body with the run prelude
            (WORK / (b["stem"] + "_run.luau")).write_text(G + "\n".join(q) + "\n" + own + "\n")
        if not runnable or (args.only and args.only not in b["id"]):
            continue
        body = G + "\n".join(q) + "\n" + pre + '\nprint("__DOCSNIP_BLOCK__")\n;(function(...)\n' + own + \
            '\nend)()\nrequire("./_shim").flush()\n'
        rp = WORK / ("r_" + b["stem"][2:] + ".luau")
        runs.append((b, rp, body))
    # runs require module files by stem - point them at the run copies
    for b, rp, body in runs:
        rp.write_text(re.sub(r'require\("\./(m_[A-Za-z0-9_]+?)"\)', r'require("./\1_run")', body))
    for b in blocks:
        mp = WORK / (b.get("stem", "") + "_run.luau")
        if b.get("stem", "").startswith("m_") and mp.exists():
            mp.write_text(re.sub(r'require\("\./(m_[A-Za-z0-9_]+?)"\)', r'require("./\1_run")', mp.read_text()))
    (WORK / "r_zz_control_raise.luau").write_text(G + 'local q = require("./QuadRun")\nq.Elem "Frame" { q.Elem "TextLabel" {}, nil, q.Elem "TextLabel" {} }\n')
    (WORK / "r_zz_control_pass.luau").write_text(G + 'local q = require("./QuadRun")\nlocal f = q.Elem "Frame" { Size = UDim2.fromOffset(1, 2), q.Elem "TextLabel" { Text = "a" } }\nassert(#f:GetChildren() == 1)\n')
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as ex:
        results = list(ex.map(lambda t: (t[0], run_luau(t[1])), runs))
        c_raise = run_luau(WORK / "r_zz_control_raise.luau")
        c_pass = run_luau(WORK / "r_zz_control_pass.luau")
    if not (c_raise[0] != 0 and "Quad0023" in c_raise[2] + c_raise[1]) or c_pass[0] != 0:
        controls_ok = False
        fails.append(f"CONTROL: run controls misbehaved (raise rc {c_raise[0]}, pass rc {c_pass[0]}: {(c_pass[2] or '')[:200]})")
    n_ok = 0
    for b, (rc, out, err) in results:
        in_block = "__DOCSNIP_BLOCK__" in out.split("\n")
        got = re.search(r"Quad\d{4}", err + out)
        first = next((l for l in (err + out).split("\n") if l.strip() and not l.startswith("__DOCSNIP")), "")
        if b["error"]:
            if rc != 0 and in_block and got and got.group(0) == b["error"]:
                n_ok += 1
            else:
                fails.append(f"{b['file']}:{b['line']}: run: expected {b['error']}, got "
                             f"{'exit 0' if rc == 0 else (got.group(0) if got else first[:200])}")
        elif rc == 0:
            n_ok += 1
        else:
            where = "" if in_block else " (in the `continue` chain, before this block)"
            fails.append(f"{b['file']}:{b['line']}: run failed{where}: {first[:300]}")

    kinds = {}
    for b in blocks:
        k = b["kind"] if b["kind"] != "check" else ("check+run" if b.get("runnable") else "check, no run")
        kinds[k] = kinds.get(k, 0) + 1
    print(f"doc-snippets: {len(blocks)} blocks — " + ", ".join(f"{k} {v}" for k, v in sorted(kinds.items())) +
          f"; runs {n_ok}/{len(results)} ok; controls {'OK' if controls_ok else 'FAILED'}; {time.time() - t0:.1f}s")
    for f in fails:
        print("FAIL " + f)
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
