"""Search-quality probe for the coderag pilot: top-3 hit rate and the token size of the hit section.
A hit = a result whose path is the gold file and whose line range contains a line matching the anchor."""
import json, re, subprocess, sys
from pathlib import Path
import os
ROOT = Path(os.environ.get("PILOT_ROOT", "/code/Projects/quad"))
qs = json.load(open(Path(__file__).with_name(os.environ.get("PILOT_QUESTIONS", "questions.json")), encoding="utf-8"))
label = sys.argv[1] if len(sys.argv) > 1 else "run"
hits = 0; rows = []
for item in qs:
    out = subprocess.run(["coderag", "search", "--layer", "project", "--limit", "3", "--json", *item["q"].split()],
                         cwd=ROOT, capture_output=True, text=True).stdout
    res = json.loads(out or "[]")
    lines = (ROOT / ".claude" / item["gold"]).read_text(encoding="utf-8").split("\n")
    rank = None; tok = None
    for i, r in enumerate(res):
        if r.get("rel") != item["gold"]:
            continue
        sec = r.get("section") or {}
        a, b = (sec.get("lines") or r.get("lines"))
        if any(re.search(item["anchor"], l) for l in lines[a - 1:b]):
            rank = i + 1; tok = sec.get("tokens_est", r.get("tokens_est")); break
    hits += rank is not None
    rows.append({"q": item["q"], "rank": rank, "tokens": tok, "top": [f'{r.get("rel")}:{(r.get("section") or {}).get("lines") or r.get("lines")}' for r in res]})
json.dump(rows, open(Path(__file__).with_name(f"result-{label}.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
toks = sorted(t for t in (r["tokens"] for r in rows) if t)
print(f"{label}: top3 hits {hits}/{len(qs)}; hit-section tokens median {toks[len(toks)//2] if toks else '-'} max {toks[-1] if toks else '-'}")
for r in rows: print(f'  {r["rank"] or "-"}  {r["tokens"] or "":>7}  {r["q"]}')
