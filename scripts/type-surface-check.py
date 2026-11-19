#!/usr/bin/env python3
"""입력 자리 마커 규칙 검사 (2026-09-15 사용자 결정 — `base/typing-limits.md` 8.11·8.21).

규칙: 공개 타입에서 **입력 자리**(사용자가 quad에 건네는 값)는 재귀 구조가 없는 마커(`StateMarker<T>` 등)로 받고,
**출력 자리**(quad가 사용자에게 건네는 값 — 반환, 사용자 콜백의 인자, 읽기 필드)만 전체형 `State<T>`/`Source<T>`를 쓴다.
근거: 전체형 대조는 재귀 메소드 구조 비교라 복잡도 예산을 사용자 코드와 나눠 쓰고, 비균일 재귀 확장이 선언 순서에
따라 조용히 에러 타입이 되는 신 솔버 결함(8.21)의 표면이 된다.

판정(휴리스틱 — 산문이 아니라 타입 문법 위의 극성 계산):
- `State<`/`Source<` 토큰의 극성 = 그것을 감싸는 **함수 매개변수 목록**(`( … )` 바로 뒤에 `->`)의 개수. 홀수면 입력.
  콜백 매개변수 안(짝수)은 사용자에게 건네는 값이라 허용, 콜백 반환(매개변수 목록 안의 `-> State<…>`, 홀수)은 입력.
- 이름이 `…Options`/`…Opts`/`…Info`로 끝나는 레코드 별칭은 통째로 입력 값이라 본문 전체의 극성을 한 번 뒤집는다.
- 메소드 수신자 `self: State<T>`/`self: Source<T>`는 출력·수신자 자리라 허용(8.11).
- 줄에 `type-surface: allow`가 있으면 그 줄은 건너뛴다(이유를 같은 주석에 적을 것).
사용법: python3 scripts/type-surface-check.py [파일 …]   (인자 없으면 기본 공개 타입 파일 셋; 위반이 있으면 exit 1)
[2026-09-27] 파일 인자를 명시하면 그 파일들의 마커 규칙만 본다 — 프라이밍 검사(`check_priming`)는 인자 없는 기본 실행에서만 돈다(test.sh가 그 형태).
"""
import os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# the hand-written type modules (there is no generated Declaration to check)
# Ref: 2026-10-20 3.4.0
FILES = ['quad-types/src/init.luau', 'quad-roblox-types/src/types.luau', 'quad-roblox-types/src/Surface/init.luau', 'quad-roblox-types/src/init.luau', 'quad-roblox/src/init.luau']
INPUT_RECORD = re.compile(r'^export type ([A-Za-z_]+(?:Options|Opts|Info))(?:<[^>]*>)? = \{', re.M)
# quad-roblox writes the qualified form `QuadTypes.State<...>` - without the optional prefix that file has zero tokens.
# Every primitive with a full recursive type, not only State/Source (checking only those two let a `StateData<`
# input in `NumArg` through); any `Module.` prefix, since kits and quad-roblox qualify the names.
# Ref: 2026-09-15 code-review 2026-11-06
TOKEN = re.compile(r'(?<![A-Za-z0-9_.])(?:[A-Za-z_]+\.)?(State|Source|StateData|Ref|PreRef|PostRef|Slot|Modifier|Tween)<')


def blank(text):
    """주석과 문자열을 같은 길이의 공백으로 — 위치(줄 번호)는 보존."""
    def sp(m):
        return re.sub(r'[^\n]', ' ', m.group(0))
    text = re.sub(r'--\[(=*)\[.*?\]\1\]', sp, text, flags=re.S)
    text = re.sub(r'"(?:[^"\\\n]|\\.)*"|\'(?:[^\'\\\n]|\\.)*\'|`(?:[^`\\]|\\.)*`', sp, text)
    return re.sub(r'--[^\n]*', sp, text)


def check(path):
    raw = open(path if os.path.isabs(path) else os.path.join(ROOT, path), encoding='utf-8').read()
    raw_lines = raw.split('\n')
    text = blank(raw)
    # matching parens
    match, stack = {}, []
    for i, c in enumerate(text):
        if c == '(':
            stack.append(i)
        elif c == ')' and stack:
            match[stack.pop()] = i
    param_lists = [(o, cl) for o, cl in match.items() if re.match(r'\s*->', text[cl + 1:cl + 40])]
    # input record bodies
    records = []
    for m in INPUT_RECORD.finditer(text):
        i, depth = m.end() - 1, 0
        for j in range(i, len(text)):
            if text[j] == '{':
                depth += 1
            elif text[j] == '}':
                depth -= 1
                if depth == 0:
                    records.append((i, j))
                    break
    bad = []
    for m in TOKEN.finditer(text):
        pos = m.start()
        polarity = sum(1 for o, cl in param_lists if o < pos < cl)
        polarity += sum(1 for o, cl in records if o < pos < cl)
        if polarity % 2 == 1:
            if re.search(r'\bself\s*:\s*$', text[max(0, pos - 20):pos]):
                continue  # method receiver - 8.11 allows the full type for `self`
            ln = text.count('\n', 0, pos) + 1
            if 'type-surface: allow' in raw_lines[ln - 1]:
                continue
            bad.append((ln, raw_lines[ln - 1].strip()))
    return bad


# priming rule (`base/typing-limits.md` 8.22): a module that exports a type
# function must instantiate it at least once in the same file. Under luau-lsp's default "all FFlags on"
# (`LuauDoNotExportBrokenTypeFunction=true`) an unprimed export reaches consumers as *error-type* with
# zero diagnostics - the gate is the only thing that catches the omission.
# Ref: 2026-09-16 code-review
PRIMING_DIRS = ['quad-base/src', 'quad-types/src', 'quad-roblox/src', 'quad-roblox-types/src', 'quad-error/src', 'type-version-check/src']
EXPORTED_TF = re.compile(r'^export type function ([A-Za-z_][A-Za-z0-9_]*)', re.M)


def check_priming():
    bad = []
    for d in PRIMING_DIRS:
        base = os.path.join(ROOT, d)
        if not os.path.isdir(base):
            sys.exit(f'type-surface-check: priming dir not found: {d} (update PRIMING_DIRS if it moved)')
        for dirpath, _, names in os.walk(base):
            for n in names:
                if not n.endswith('.luau'):
                    continue
                path = os.path.join(dirpath, n)
                text = blank(open(path, encoding='utf-8').read())
                for m in EXPORTED_TF.finditer(text):
                    name = m.group(1)
                    if not re.search(r'(?<![A-Za-z0-9_.])' + re.escape(name) + r'\s*<', text[m.end():]):
                        bad.append((os.path.relpath(path, ROOT), text.count('\n', 0, m.start()) + 1, name))
    return bad


def main():
    total = 0
    files = sys.argv[1:] or FILES
    for f in files:
        if not os.path.exists(f if os.path.isabs(f) else os.path.join(ROOT, f)):
            # a gate must not go quiet when a target moves - fail loudly
            # Ref: 2026-09-15 code-review
            sys.exit(f'type-surface-check: target file not found: {f} (update FILES if it moved)')
        for ln, line in check(f):
            total += 1
            print(f'{f}:{ln}: full State/Source in an input position — use StateMarker<T> (or mark `type-surface: allow` with a reason)\n    {line[:160]}')
    print(f'type-surface-check: {total} input-position State/Source')
    unprimed = check_priming() if not sys.argv[1:] else []
    for f, ln, name in unprimed:
        print(f'{f}:{ln}: exported type function `{name}` is never instantiated in its own module — add `type _Prime = {name}<…>` (typing-limits 8.22)')
    print(f'type-surface-check: {len(unprimed)} unprimed exported type function')
    if total or unprimed:
        sys.exit(1)


if __name__ == '__main__':
    main()
