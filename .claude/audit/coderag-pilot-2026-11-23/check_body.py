"""Check that a restructured record kept its body: only frontmatter and headings may be added.

Usage: python3 check_body.py <file.md> [...]   (compares the working file with `git show HEAD:<file>`)

Allowed: a frontmatter block at the top, new heading lines, a bold section title raised to a heading of the same
words, blank lines. Everything else must be the same character stream. The comparison drops whitespace, `#` and `*`
from both sides, then requires every difference to be an insertion fully covered by the text of a new heading line.
Exit 1 on any other difference, with the first mismatch shown.
"""
import difflib
import re
import subprocess
import sys

STRIP = re.compile(r"[\s#*]+")


def norm(text: str) -> str:
    return STRIP.sub("", text)


def drop_frontmatter(lines: list[str]) -> list[str]:
    if lines and lines[0].strip() == "---":
        for i in range(1, len(lines)):
            if lines[i].strip() == "---":
                return lines[i + 1 :]
    return lines


def check(path: str) -> bool:
    old = subprocess.run(["git", "show", f"HEAD:{path}"], capture_output=True, text=True).stdout
    new_lines = drop_frontmatter(open(path, encoding="utf-8").read().split("\n"))
    old_stream = norm(old)
    new_stream = norm("\n".join(new_lines))
    heading_texts = [norm(l) for l in new_lines if re.match(r"^#{1,6}\s", l)]

    sm = difflib.SequenceMatcher(None, old_stream, new_stream, autojunk=False)
    for tag, a1, a2, b1, b2 in sm.get_opcodes():
        if tag == "equal":
            continue
        inserted = new_stream[b1:b2]
        if tag == "insert" and covered(inserted, heading_texts):
            continue
        print(f"FAIL {path}: {tag} old[{a1}:{a2}]={old_stream[a1:a2][:80]!r} new={inserted[:80]!r}")
        return False
    print(f"ok   {path}")
    return True


def covered(inserted: str, heading_texts: list[str]) -> bool:
    # The inserted run must be made only of new heading texts (one or several in a row).
    rest = inserted
    while rest:
        for h in sorted(heading_texts, key=len, reverse=True):
            if h and rest.startswith(h):
                rest = rest[len(h) :]
                break
        else:
            return False
    return True


if __name__ == "__main__":
    results = [check(p) for p in sys.argv[1:]]
    sys.exit(0 if all(results) else 1)
