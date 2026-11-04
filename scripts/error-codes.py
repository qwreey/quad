#!/usr/bin/env python3
"""에러 식별자(`QuadNNNN`) 게이트 — 2026-09-22 사용자 결정(`base/error-id-plan.md`).

규칙:
  1. quad가 던지는 모든 메시지는 `QuadNNNN ` (4자리, 공백 하나)로 시작한다 — 메시지 리터럴 안에 글자로.
     raise 자리 = `errorBefore`/`errorBeforeNearest`/`errorAt`/`errorAtNearest` 호출, 직접 `error(` 호출, 그리고 지역 별칭 `raise(`/`fail(` 호출.
     첫 인자가 (a) `"QuadNNNN …"`/`` `QuadNNNN …` `` 리터럴이거나 (b) `"QuadNNNN " .. …` 연결이거나
     (c) 그 줄에 `-- error-code: <이유>` 주석이 있으면(메시지를 헬퍼가 만들거나 되던지기(rethrow)) 통과.
  2. 번호는 실수 하나에 하나다(2026-11-04 사용자 결정 — 같은 규칙을 어기면 어느 경로에서 나든 같은 번호). 그래서 한 번호가 여러
     raise 자리에 있을 수 있지만, 그런 자리는 줄마다 `-- error-code: shared` 표시가 있어야 한다 — 표시 없는 중복은 복사·붙여넣기
     사고로 보고 실패한다. 한 번 붙은 ID는 다른 뜻으로 재사용하지 않는다 — 폐기는 그 페이지 끝의 접힌 목록에 `- <a id="quadNNNN"></a>**QuadNNNN** — …` 한 줄(헤딩이면 오른쪽 목차를 채운다).
  3. 소스의 모든 ID는 `docs/reference/errors/*.md`에 `### QuadNNNN` 헤딩이 있어야 한다(없으면 실패).
     문서에만 있는 헤딩은 경고(폐기 목록으로 옮길 것). 폐기 목록의 번호가 소스에 있으면 실패.
사용법:
  python3 scripts/error-codes.py check            # 게이트(test.sh) — 위반 시 exit 1
  python3 scripts/error-codes.py check --partial  # 롤아웃 중: 태그 없는 자리는 세기만 하고 실패시키지 않음
  python3 scripts/error-codes.py list             # raise 자리 전수(파일:줄, 태그 여부) — 배정 계획용
  python3 scripts/error-codes.py --next           # 다음 미사용 번호
"""
import os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_DIRS = ['quad-base/src', 'quad-roblox/src', 'quad-types/src']  # quad-error는 던지는 메커니즘이지 메시지 주인이 아니다
DOC_DIR = 'docs/reference/errors'
ID_RE = re.compile(r'Quad(\d{4})')
# [2026-09-22 스킬 문서 반영 중 발견] 지역 별칭으로 던지는 자리 — `checkRawElement(v, raise)`의 `raise(...)`,
# `Tween.validate`의 `local fail = raise or Err.errorBeforeNearest` 뒤 `fail(...)` — 도 raise 자리다. 이름 둘을 추가로 잡는다.
CALL_RE = re.compile(r'(?<![\w.])(?:[\w.]+\.)?(errorBefore|errorBeforeNearest|errorAt|errorAtNearest|error|fail|raise)\s*\(')
ALLOW_RE = re.compile(r'--\s*error-code:\s*\S')
SHARED_RE = re.compile(r'--\s*error-code:\s*shared')


def src_files():
    out = []
    for d in SRC_DIRS:
        for dp, dn, fn in os.walk(os.path.join(ROOT, d)):
            for f in fn:
                if f.endswith('.luau'):
                    out.append(os.path.join(dp, f))
    return sorted(out)


def blank_comments(text):
    """주석만 같은 길이의 공백으로(문자열은 보존) — 위치 보존."""
    out = []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if c in '"\'':
            j = i + 1
            while j < n and text[j] != c:
                j += 2 if text[j] == '\\' else 1
            out.append(text[i:j + 1]); i = j + 1
        elif c == '`':
            j = i + 1
            while j < n and text[j] != '`':
                j += 2 if text[j] == '\\' else 1
            out.append(text[i:j + 1]); i = j + 1
        elif text.startswith('--[[', i) or text.startswith('--[=', i):
            m = re.match(r'--\[(=*)\[', text[i:])
            close = ']' + m.group(1) + ']'
            j = text.find(close, i)
            j = n if j < 0 else j + len(close)
            out.append(re.sub(r'[^\n]', ' ', text[i:j])); i = j
        elif text.startswith('--', i):
            j = text.find('\n', i)
            j = n if j < 0 else j
            out.append(' ' * (j - i)); i = j
        else:
            out.append(c); i += 1
    return ''.join(out)


def blank_strings(text):
    """문자열 안을 같은 길이의 공백으로(구분자는 보존) — 호출 탐지용. 위치 보존."""
    out = []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if c in '"\'`':
            j = i + 1
            while j < n and text[j] != c:
                j += 2 if text[j] == '\\' else 1
            out.append(c + re.sub(r'[^\n]', ' ', text[i + 1:j]) + (c if j < n else '')); i = j + 1
        else:
            out.append(c); i += 1
    return ''.join(out)


def first_arg(text, start):
    """`(` 다음부터 첫 최상위 `,` 또는 짝 `)` 전까지 — 문자열·괄호를 넘는다."""
    depth, i, n = 0, start, len(text)
    while i < n:
        c = text[i]
        if c in '"\'`':
            j = i + 1
            while j < n and text[j] != c:
                j += 2 if text[j] == '\\' else 1
            i = j + 1; continue
        if c in '([{':
            depth += 1
        elif c in ')]}':
            if depth == 0:
                return text[start:i]
            depth -= 1
        elif c == ',' and depth == 0:
            return text[start:i]
        i += 1
    return text[start:]


shared = set()  # `파일:줄` of raise sites marked `-- error-code: shared`


def scan():
    """raise 자리 목록과 ID 집합."""
    sites, ids = [], {}
    shared.clear()
    for path in src_files():
        raw = open(path, encoding='utf-8').read()
        text = blank_comments(raw)
        lines = raw.split('\n')
        for m in ID_RE.finditer(text):  # 주석은 지웠으니 문자열·코드 안의 ID만
            ln = text.count('\n', 0, m.start()) + 1
            ids.setdefault(m.group(0), []).append(f'{os.path.relpath(path, ROOT)}:{ln}')
            if SHARED_RE.search(lines[ln - 1]):
                shared.add(f'{os.path.relpath(path, ROOT)}:{ln}')
        code = blank_strings(text)  # [2026-09-27 T2] 문자열 안의 `error(` 텍스트를 호출로 오인하지 않게
        for m in CALL_RE.finditer(code):
            name = m.group(1)
            ln = text.count('\n', 0, m.start()) + 1
            line_start = text.rfind('\n', 0, m.start()) + 1
            # 정의(`function ns.errorBefore(`)이지 호출이 아님 — `function` 키워드가 이름 바로 앞에
            # 올 때만. [2026-09-27 T2] 예전엔 같은 줄 앞쪽 아무 데나 "function" 부분문자열이 있으면
            # (`local functionCache = …; error(x)`) raise 자리가 통째로 빠졌다.
            if re.search(r'\bfunction\s*$', text[line_start:m.start()]):
                continue
            raw_arg = first_arg(text, m.end())
            arg = re.sub(r'^[\s(]+', '', raw_arg).strip()  # `error(("Quad…"))` 여분 괄호 허용
            tagged = bool(re.match(r'^["`\']Quad\d{4} ', arg)) or bool(re.match(r'^"Quad\d{4} "\s*\.\.', arg))
            # 허용 주석은 호출이 시작하는 줄 또는 첫 인자가 끝나는 줄(여러 줄 호출의 닫는 줄)에
            ln_end = text.count('\n', 0, m.end() + len(raw_arg)) + 1
            allowed = any(ALLOW_RE.search(lines[i - 1]) for i in range(ln, min(ln_end, len(lines)) + 1))
            sites.append({'file': os.path.relpath(path, ROOT), 'line': ln, 'call': name,
                          'arg': arg[:80].replace('\n', ' '), 'tagged': tagged, 'allowed': allowed})
    return sites, ids


def doc_ids():
    found = {}
    d = os.path.join(ROOT, DOC_DIR)
    if not os.path.isdir(d):
        return found
    for f in sorted(os.listdir(d)):
        if not f.endswith('.md'):
            continue
        for i, line in enumerate(open(os.path.join(d, f), encoding='utf-8'), 1):
            m = re.match(r'^###\s+`?(Quad\d{4})`?', line)
            if m:
                found.setdefault(m.group(1), []).append((f'{DOC_DIR}/{f}:{i}', False))
            m = re.match(r'^- <a id="quad\d{4}"></a>\*\*(Quad\d{4})\*\*', line)
            if m:
                found.setdefault(m.group(1), []).append((f'{DOC_DIR}/{f}:{i}', True))
    return found


def main():
    args = sys.argv[1:]
    sites, ids = scan()
    if '--next' in args:
        # [2026-10-01] retired ids (the folded list at a page's end — doc only) count as used: with the source alone,
        # retiring the highest id (Quad0261) made `--next` hand it out again — reuse is forbidden (rule 2)
        used = sorted(int(k[4:]) for k in set(ids) | set(doc_ids()))
        print(f'Quad{(used[-1] + 1 if used else 1):04d}')
        return 0
    if 'list' in args:
        for s in sites:
            flag = 'OK ' if (s['tagged'] or s['allowed']) else '-- '
            print(f"{flag}{s['file']}:{s['line']}  {s['call']}  {s['arg']}")
        print(f'{len(sites)} raise sites, {sum(1 for s in sites if s["tagged"] or s["allowed"])} tagged/allowed, {len(ids)} ids')
        return 0
    partial = '--partial' in args
    errors, warns = [], []
    for k, where in ids.items():
        unmarked = [w for w in where if w not in shared]
        if len(where) > 1 and unmarked:
            errors.append(f'{k} appears at {len(where)} places, but these lack `-- error-code: shared`: ' + ', '.join(unmarked))
    untagged = [s for s in sites if not (s['tagged'] or s['allowed'])]
    for s in untagged:
        (warns if partial else errors).append(f"{s['file']}:{s['line']}  {s['call']}(…) has no QuadNNNN prefix (or `-- error-code:` note): {s['arg']}")
    docs = doc_ids()
    for k in sorted(ids):
        if k not in docs:
            errors.append(f'{k} has no `### {k}` section under {DOC_DIR}/ (sources: {", ".join(ids[k])})')
        elif any(retired for _, retired in docs[k]):
            errors.append(f'{k} is listed as retired but still raised (sources: {", ".join(ids[k])})')
        elif len(docs[k]) > 1:
            errors.append(f'{k} has {len(docs[k])} doc sections: ' + ', '.join(w for w, _ in docs[k]))
    for k in sorted(docs):
        if k not in ids and not docs[k][0][1]:
            warns.append(f'{k} documented at {docs[k][0][0]} but not raised anywhere — move it to the page\'s retired list')
    for w in warns:
        print('warn: ' + w)
    for e in errors:
        print('error: ' + e)
    print(f'error-codes: {len(ids)} ids, {len(sites)} raise sites, {len(untagged)} untagged, {len(errors)} errors, {len(warns)} warnings')
    return 1 if errors else 0


if __name__ == '__main__':
    sys.exit(main())
