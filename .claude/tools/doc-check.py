#!/usr/bin/env python3
"""
.claude/ 코퍼스 기계 점검 — 깊은 수동 감사가 반복되는 걸 막기 위한 도구.

배경: 2026-08-13 일곱/여덟 번째 세션에 6+6라운드 수동 감사를 돌려 총 39+16건을
찾았는데, **그중 대부분이 grep으로 잡히는 종류**였음(옮겨간 절을 가리키는 참조,
색인 누락, 날짜 없는 "아직 안 함" 주장). 사람/에이전트의 성실성에 기대는 대신
기계가 매번 같은 걸 확인하게 함.

실행:  python3 .claude/tools/doc-check.py
       python3 .claude/tools/doc-check.py --quiet   # 실패한 검사만
종료코드: 오류(ERROR)가 하나라도 있으면 1, 경고만 있으면 0.

검사 항목  ([2026-08-16 정정] 1·2번의 심각도를 실제 코드에 맞춰 고침 —
           예전엔 둘 다 [ERROR]라고 적어놨지만 코드는 그렇게 동작한 적이 없음)
  1. [ERROR/WARN] 깨진 파일 참조 — 라이브 문서가 가리키는 .md/.luau가 실제로
     없음. 파일명이 이 레포의 명명 관례(`OURS`)에 걸리면 ERROR, 아니면
     외부 문서명일 수 있어 WARN.
  2. [ERROR] 깨진 절 참조 — `foo.md` "절 제목" 이 그 파일에 없음
     (문서를 쪼개거나 헤딩을 고칠 때 가장 잘 걸리는 것 — 아홉 번째 세션에
      bind-system-plan.md를 분할하며 20곳이 여기 걸렸음)
     [2026-08-16] 판정 규칙은 `BOLD_LEAD` 주석과 `rules/docs-notation.md`의
     "절 인용 규약"이 소스 — `#` 헤딩은 부분문자열, `**볼드**` 절은 줄머리 +
     앞부분일치. 예전엔 `#` 헤딩만 읽어서 볼드 절 인용을 전부 오탐으로
     냈고(78건 중 30건), "의역 인용 관례 때문에 오탐이 섞인다"며 WARN에
     묶여 있었다. 의역 인용을 규약으로 금지하고 불일치를 78→0으로 정리한
     뒤 ERROR로 승격함.
  3-1. [ERROR] 깨진 마크다운 링크 — `](./x.md)` 상대 링크의 대상이 없음(`docs/` + 라이브 `.claude`, [2026-09-21])
  3-2. [ERROR] ```luau 펜스 표시가 닫힌 어휘 밖 — continue·skip·no-run·error=QuadNNNN만([2026-11-10], 판정은 scripts/doc-snippets.py)
  3. [ERROR] 색인 누락 — base/research/archive/reference 파일이 README(루트 + 폴더별 README.md)에 없음
  4. [WARN]  날짜 없는 시한부 주장 — "아직 안 돌려봄", "열린 질문 없음" 등
     시간이 지나면 거짓이 되는데 언제 기준인지 안 적힌 문장
  5. [WARN]  미반영 배너를 단 파일 vs 반영 목록 일치 여부

검사 대상에서 제외되는 폴더는 `SKIP_DIRS`가 소스 — `session/`(원문 보존),
`initreq/`(**[2026-09-11] 폴더 자체가 제거됨** — 항목만 남겨둔다, 있어도 무해),
`worktrees/`, `tools/`(이 스크립트 자신이 여기
있으므로 **doc-check.py는 자기 자신을 검사하지 않음**, 이 docstring의 주장은
사람이 손으로 확인해야 함).
`archive/`와 `.claude/session-summary.md`는 검사 대상이되 **히스토리 문서**라
절 참조/시한부 주장 검사는 면제(`is_history()` 참고).
"""
import os, re, sys, collections

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CLAUDE = os.path.join(ROOT, '.claude')
SKIP_DIRS = ('session', 'initreq', 'worktrees', 'tools')

errors, warns = [], []


def live_docs():
    out = []
    for base in (CLAUDE, ROOT):
        for dp, dn, fn in os.walk(base):
            rel = os.path.relpath(dp, ROOT)
            if any(p in rel.split(os.sep) for p in SKIP_DIRS):
                dn[:] = []
                continue
            if base is ROOT and rel != '.' and not rel.startswith('.claude'):
                continue
            for f in fn:
                if f.endswith('.md'):
                    out.append(os.path.join(dp, f))
        if base is ROOT:
            break
    # [2026-09-27 T2] 공개 문서 `docs/`(사이트 미러 `docs/site/` 제외)도 검사 대상 — 예전엔 상대
    # 마크다운 링크(`check_md_links`)만 봤고 백틱 파일 인용·시한부 주장은 통째로 빠져 있었다
    # (적대적 프로브: 없는 파일·없는 절을 `docs/README.md`에 넣어도 ERROR/WARN 0 변화).
    for dp, dn, fn in os.walk(os.path.join(ROOT, 'docs')):
        if 'site' in os.path.relpath(dp, ROOT).split(os.sep):
            dn[:] = []
            continue
        for f in fn:
            if f.endswith('.md'):
                out.append(os.path.join(dp, f))
    # 루트 md 직접 추가
    for f in ('CLAUDE.md', 'ROADMAP.md', 'HUMAN_TODO.md', 'SAFETY.md'):
        p = os.path.join(ROOT, f)
        if os.path.exists(p):
            out.append(p)
    return sorted(set(out))


def rel(p):
    return os.path.relpath(p, ROOT)


# ---------- 1 & 2: 참조 무결성 ----------
# `(경로/)파일.md` 또는 `파일.luau`  (+ 바로 뒤에 "절 제목"이 오면 절 검사도)
# [2026-08-14] 파일명과 "절 제목"이 **줄바꿈에 걸쳐 있어도** 잡도록 개행 허용.
# 예전엔 줄 단위로 돌려서 `base/\nbind-system-plan.md`의 "Length/Offset" 같은
# 자연스러운 줄바꿈 인용을 통째로 놓쳤고, 실제로 문서 분할 후 stale 참조
# 20여 곳이 이 사각지대로 빠져나갔음(14차 세션 리뷰에서 발견).
# [2026-08-16] 인용 길이 상한을 60→160자로 넓힘. 60자를 넘는 절 인용은 매치
# 자체가 안 걸려 **검사에서 조용히 빠져나갔다** — 위양성보다 나쁜 종류의 구멍.
# [2026-09-11] 레포 밖 소스는 `<owner>/<repo>@<sha7>:<path>` 포인터로 인용한다
# (`rules/docs-notation.md`). 그 표기는 `@`, `:`가 들어가 아래 문법에 애초에
# 안 걸리므로 존재 검사 대상이 되지 않는다 — 이 레포에 없는 파일이니 그게 맞다.
# 별도 예외 코드를 두지 않는 건 같은 이유(검사할 수 없는 것을 검사하는 척하지 않는다).
# [2026-09-27 T2] 선두 `./`·`../`를 캡처에 넣는다 — 예전엔 `\.?/?`가 `../x.md`의 첫 `.`만 먹어
# 대상이 `./x.md`로 변해 소스 폴더 기준 해석이 어긋났다(`.claude/`엔 그런 인용이 없어 안 드러났고,
# `docs/`를 검사 대상에 넣자 링크 라벨 `[\`../extend/…\`]` 마흔 곳이 전부 오탐으로 잡혔다).
REF = re.compile(r'`((?:\.\.?/)*(?:[\w.-]+/\s*)*[\w.@-]+\.(?:md|luau))`(\s*(?:의\s*)?"([^"]{2,160})")?')

# 소스 파일 색인(접미 일치용) — 워크스페이스 패키지의 src/test + scripts + luau-test.
# 설치 사본(`luau_packages`/`.pesde`)은 제외: 원본만 존재 판정에 쓴다.
# 패키지 목록은 루트 pesde.toml의 workspace_members가 소스(round3 §9 `H-453` — 여기 되풀이하지 않는다).
def _workspace_members():
    try:
        text = open(os.path.join(ROOT, 'pesde.toml'), encoding='utf-8').read()
        m = re.search(r'workspace_members\s*=\s*\[([^\]]*)\]', text)
        if m:
            return tuple(re.findall(r'"([^"]+)"', m.group(1)))
    except OSError:
        pass
    return ('quad-base', 'quad-roblox', 'quad-types', 'quad-error', 'type-version-check')
# Consumer kits (not pesde workspace members, 2026-10-05~): their src/test/gallery/stories are real paths too —
# without them a backticked `quad-roblox-material/src/X.luau` was judged missing (2026-10-08 Scaffold agent report).
_CONSUMER_KITS = ('kits/roblox-material', 'kits/roblox-devui')  # moved under kits/ on 2026-10-22
_SRC_ROOTS = _workspace_members() + _CONSUMER_KITS + ('scripts',)
_src_index = None
def src_files():
    global _src_index
    if _src_index is None:
        acc = []
        for root in _SRC_ROOTS:
            for dp, dn, fn in os.walk(os.path.join(ROOT, root)):
                parts = os.path.relpath(dp, ROOT).split(os.sep)
                if '.pesde' in parts or 'node_modules' in parts:
                    dn[:] = []
                    continue
                if 'luau_packages' in parts:  # 설치 사본은 제외, 최상위 링크 shim(`luau_packages/quad_types.luau`)만 실존으로
                    dn[:] = []
                for f in fn:
                    if f.endswith('.luau') or f.endswith('.py') or f.endswith('.sh'):
                        acc.append(os.path.relpath(os.path.join(dp, f), ROOT))
        for sub in ('luau-test', 'audit'):  # 스파이크 원본(`luau-test/`)과 실측 스파이크(`audit/*/spikes/`)
            for dp, dn, fn in os.walk(os.path.join(CLAUDE, sub)):
                for f in fn:
                    if f.endswith('.luau'):
                        acc.append(os.path.relpath(os.path.join(dp, f), ROOT))
        _src_index = acc
    return _src_index

def resolve_luau(target):
    """`.luau` 참조 — 소스 색인에서 경로 접미 일치(`Slot/init.luau`, `quad-base/src/Brand.luau`,
    `Brand.luau`). 여러 개에 걸리면(예: 두 패키지의 `Brand.luau`, 수많은 `init.luau`) 존재는
    인정하되 어느 것인지는 묻지 않는다 — 존재 판정만이 목적."""
    t = target.lstrip('./')
    hits = [f for f in src_files() if f == t or f.endswith('/' + t)]
    return hits

def resolve(target, src):
    """참조 문자열을 실제 경로로 해석 — 상대/부분 경로를 관대하게 매칭."""
    if target.endswith('.luau'):
        hits = resolve_luau(target)
        if hits:
            return os.path.join(ROOT, hits[0])
        # 패키지 루트부터 적은 경로는 존재를 단언한 것 — 이름 폴백으로 동명의 남의 파일에
        # 걸려 통과하면 검사가 무력화된다(`H-453`: `quad-base/src/Tween.luau`가 Fusion의 Tween.luau로 통과했었다)
        if target.startswith(_SRC_ROOTS):
            return None
        # 그 외(이름·부분 경로)는 아래 이름-기반 탐색으로 폴백. **[2026-09-11]** 예전엔 이
        # 폴백이 `initreq/` 클론까지 뒤져 외부 소스(`signal.luau`류)를 실존으로 쳐줬는데,
        # 그 폴더가 제거되면서 그 경로는 사라졌다 — 레포 밖 파일은 이제 포인터 표기로 적어
        # 검사 자체에 안 걸리게 한다(위 REF 주석).
    cands = [
        os.path.join(ROOT, target),
        os.path.join(CLAUDE, target),
        os.path.join(os.path.dirname(src), target),
    ]
    for c in cands:
        if os.path.exists(c):
            return c
    # 파일명만으로 찾히면 인정(`.claude/` 안에 실재하는 파일만 — [2026-09-11] initreq 제거 전엔
    # 그 클론까지 색인됐다). [2026-09-27] 공개 문서 `docs/`(site 제외)도 같은 색인에 — 트랙 색인
    # `docs/README.md`가 파일명만으로 인용한다.
    # 색인은 한 번만 걷는다(`H-460` — 참조마다 `.claude/` 전체를 걷던 것이 게이트 시간의 40%).
    return _claude_by_name().get(os.path.basename(target))

_claude_index = None
def _claude_by_name():
    global _claude_index
    if _claude_index is None:
        idx = {}
        for base in (CLAUDE, os.path.join(ROOT, 'docs')):
            for dp, dn, fn in os.walk(base):
                parts = os.path.relpath(dp, ROOT).split(os.sep)
                if 'worktrees' in parts or (base != CLAUDE and 'site' in parts):
                    dn[:] = []
                    continue
                for f in fn:
                    idx.setdefault(f, os.path.join(dp, f))
        _claude_index = idx
    return _claude_index


# 이 레포의 문서 명명 관례 — 여기 걸리면 "우리 문서"이므로 못 찾으면 ERROR.
# 안 걸리면 외부 문서명(Compose 가이드라인 등)일 수 있어 WARN으로 낮춤.
OURS = re.compile(r'(-plan|-reversed|-rejected|-findings|-map|-audit|-verification'
                  r'|^README|^STATUS|^CLAUDE|^ROADMAP|^HUMAN_TODO|^SAFETY'
                  r'|^question|^architecture|^agent-mistake'
                  # [2026-08-16] CLAUDE.md 분할 산물. 여기 안 넣으면 이 파일들로
                  # 가는 깨진 참조가 ERROR가 아니라 WARN으로만 잡힌다 — 일곱 번째
                  # 세션에 store-semantics.md에서 실제로 당했던 사각지대.
                  r'|^conventions|^project-context|^todos|^session-summary)\.md$')


# [2026-08-16] 이 코퍼스의 "절"은 `#` 헤딩만이 아니다 — `**볼드**`로 시작하는
# 줄을 하위 절로 쓰고, 다른 문서들이 그걸 "절"이라 부르며 인용해왔다. 그걸
# 안 읽어서 절 참조 WARN 상당수가 위양성이었음 — 라운드별 실측 수치는
# `session/2026-08-16-03-doc-check-section-convention.md`가 소스(여기 복제 안 함).
#
# 다만 볼드를 통째로 절 제목으로 인정하면 검사가 장식이 된다 — 실측상 볼드는
# `#` 헤딩보다 압도적으로 흔하고 대부분은 그냥 강조다. 인용이 무관한 강조
# 스팬에 우연히 걸리면 검사가 조용히 통과해버려 진짜 rot을 놓친다. 그래서
# 규칙을 비대칭으로 둔다:
#   - `#` 헤딩  : **부분문자열** 인용 허용 (명시적 절 마커라 오인 위험 없음)
#   - `**볼드**` 절: 빈 줄 다음이나 리스트 항목 머리에 있고, 인용이 제목
#                    **앞부분부터**일 때만 인정
# 이 비대칭이 곧 `rules/docs-notation.md`의 "절 인용 규약"이다. 느슨한 규칙과 해소
# 건수는 같으면서 매칭 표면만 좁다는 걸 실측으로 확인하고 채택했다.
# 절 제목으로 인정하는 볼드는 **빈 줄 다음** 또는 **리스트 항목**뿐이다.
# 그냥 "줄머리 볼드"로 두면 **문단이 줄바꿈되며 우연히 줄머리에 걸린 강조**까지
# 절로 잡힌다 — `architecture.md`의 `**pluggable 디스패치 엔진 자체도 …**`가
# 실제 사례로, 진짜 절은 두 줄 위의 `**패키지 경계**`인데 두 문서가 그 우연한
# 자리를 절이라며 인용하고 있었다(커밋 전 감사가 잡음).
# 리스트 마커는 `-`/`*`/`>`뿐 아니라 `1.`도 인정 - `skills/quad-handover-audit/SKILL.md`의 핸드오버
# 체크리스트처럼 **번호 항목 자체가 절**이고 다른 문서가 그걸 인용하는 형태가 있다.
BOLD_LEAD = re.compile(
    r'(?:\A|\n[ \t]*\n)[ \t]{0,6}\*\*(.+?)\*\*'                    # 빈 줄 다음
    r'|(?:\A|\n)[ \t]{0,6}(?:[-*>]|\d+\.)[ \t]+\*\*(.+?)\*\*',     # 리스트 항목
    re.S)
# 선두 장식(⚠️/⭐ 등)은 인용할 때 관례적으로 생략되므로 양쪽에서 벗겨내고 비교
DECOR = re.compile(r'^[^\w가-힣`(\[]+')
# 선두 상태/날짜 태그(`[2026-08-16 신설]`, `[해소됨, …]`)도 제목의 일부가 아니다 —
# 시간이 지나면 내용이 바뀌는 메타 표시라 여기에 인용을 묶으면 태그가 갱신될 때마다
# 참조가 깨진다. 양쪽에서 똑같이 벗겨내므로 태그째 인용해도 여전히 매칭된다.
TAG = re.compile(r'^\[[^\]]{2,80}\]\s*')


def norm_section(s):
    """절 제목/인용문을 비교 가능한 형태로 정규화."""
    s = re.sub(r'\s+', ' ', re.sub(r'[`*]', '', s)).strip()
    s = DECOR.sub('', s).strip()
    stripped = DECOR.sub('', TAG.sub('', s)).strip()
    return stripped or s   # 태그가 제목 전부였다면 원본을 남긴다


def squash(s):
    """비교 전용 — 정규화 후 공백까지 전부 제거(줄바꿈 인용 대응)."""
    return re.sub(r'\s+', '', norm_section(s))


def headings(path):
    if not path.endswith('.md') or not os.path.exists(path):
        return None
    hs = []
    for line in open(path, encoding='utf-8'):
        if line.startswith('#'):
            # 백틱/강조 표기는 인용할 때 자주 빠지므로 정규화해서 비교
            hs.append(norm_section(line.lstrip('#')))
    return hs


def bold_leads(path):
    """줄머리 `**볼드**` 절 제목. 위 BOLD_LEAD 주석의 비대칭 규칙 참고."""
    if not path.endswith('.md') or not os.path.exists(path):
        return []
    txt = open(path, encoding='utf-8').read()
    return [norm_section(a or b) for a, b in BOLD_LEAD.findall(txt)]


def interesting(target):
    """검사 가치가 있는 참조인가.

    제외: (a) 옛 `initreq/`를 가리키는 인용(**[2026-09-11] 폴더가 제거됐다** —
    히스토리 문서에만 남는 죽은 경로라 존재를 물을 대상이 아니다, 옛 경로 해석표는
    `.claude/README.md`), (b) `YYYY-MM-DD-NN-slug.md`·`X.luau` 같은 템플릿 자리표시자.
    실제로 지금 존재해야 하는 건 이 레포의 `.md` 문서와 `.luau` 소스뿐 — 레포 밖
    소스는 포인터 표기(위 REF 주석)라 여기까지 오지도 않는다.
    """
    if 'YYYY' in target or target in ('X.luau', 'X/init.luau', '<파일>.luau', '.d.luau'):  # 자리표시자(`.d.luau`는 확장자 서술)
        return False
    if 'initreq' in target.split('/'):  # 제거된 클론(위 (a))
        return False
    # [2026-09-07 소스 재편] `.luau`도 전부 검사한다 — 옛 규칙("미래 소스 트리라 없는 게
    # 당연")은 구현이 끝난 지금 반대로 rot의 사각지대였다(라이브 md 42개가 src 경로를 인용,
    # 파일을 옮기면 조용히 stale — `archive/surveys/2026-09-07-source-layout-plan.md` 0절 6번). 해석은 아래
    # `resolve`가 소스 루트 전체에서 접미 일치로 한다.
    return True


def is_history(path):
    """히스토리 문서인가 — 절 참조/시한부 주장 검사를 면제한다.

    `archive/`는 뒤집힌 결정의 원문 보존, `session-summary.md`는 세션별
    과거 기록이라 둘 다 "그때는 그렇게 적었다"가 정상이다. 여기에 현재형
    검사를 걸면 영원히 안 꺼지는 WARN만 쌓인다.
    [2026-08-16] CLAUDE.md 분할로 세션 히스토리가 별도 파일이 되면서 추가.
    """
    r = rel(path)
    return '/archive/' in r or os.path.basename(r) == 'session-summary.md'


def check_refs(docs):
    hcache = {}
    for d in docs:
        # 히스토리 문서는 절 참조까지 강제하지 않음(파일 존재만)
        is_archive = is_history(d)
        # 줄 단위가 아니라 **파일 전체**를 한 번에 스캔 — 파일명/절 제목이
        # 줄바꿈에 걸친 인용도 잡기 위함(위 REF 주석 참고). 줄 번호는 매치
        # 시작 오프셋으로 역산.
        text = open(d, encoding='utf-8').read()
        for m in REF.finditer(text):
            ln = text.count('\n', 0, m.start()) + 1
            target, _, section = m.group(1), m.group(2), m.group(3)
            target = re.sub(r'^(\./)+', '', re.sub(r'\s+', '', target))
            is_public = rel(d).startswith('docs' + os.sep)  # 공개 문서 — 예제 파일 이름(`Counter.luau`)이 흔하다
            if section is not None:
                section = re.sub(r'\s+', ' ', section).strip()
            if not interesting(target):
                continue
            p = resolve(target, d)
            if p is None:
                name = os.path.basename(target)
                if target.endswith('.luau'):
                    # [2026-09-07] 소스 파일 참조: 패키지 루트부터 적은 전체 경로(`quad-base/src/…`)는
                    # 존재를 단언한 것이라 ERROR, 이름·부분 경로(`Slot.luau`, `Dispatch/Slot.luau`)는
                    # 옛 이름 서술일 수 있어 WARN(히스토리 문서는 위에서 이미 제외). "옛 `X.luau`"처럼
                    # 인용 앞 120자 안에 "옛"이 있으면 의도된 옛 이름 서술로 보고 건너뛴다
                    # (`rules/docs-notation.md`: 옮겨진 파일의 옛 이름은 `옛 \`...\``로 쓴다).
                    msg = f"{rel(d)}:{ln}  소스 파일 없음 → `{target}`"
                    if is_archive or '옛' in text[max(0, m.start() - 120):m.start()]:  # 창 120자 — "옛 A + B" 결합절의 B까지
                        continue
                    if is_public and not target.startswith(_SRC_ROOTS):
                        continue  # 공개 문서의 이름만 인용(`Counter.luau`·`Main.client.luau`)은 독자 프로젝트의 예제 파일 — 존재를 묻지 않는다
                    (errors if target.startswith(_SRC_ROOTS) else warns).append(
                        msg if target.startswith(_SRC_ROOTS) else msg + " (옮겨졌거나 옛 이름 — 지금 경로로 고칠 것)")
                    continue
                if is_public and '옛' in text[max(0, m.start() - 120):m.start()]:
                    continue  # 공개 문서의 옛 이름 서술(`옛 \`13-blocker.md\``) — 재번호 이력
                msg = f"{rel(d)}:{ln}  깨진 파일 참조 → `{target}`"
                (errors if OURS.search(name) else warns).append(
                    msg if OURS.search(name) else msg + " (외부 문서명일 수 있음)")
                continue
            # [2026-09-11] 예전엔 옛 `initreq/`를 가리키는 인용을 여기서 절 검사에서 뺐다
            # (읽기 전용 외부 원본이라 절 구조가 없다는 이유). 지금 그 경로는 위
            # `interesting()`에서 이미 걸러진다(사용자 원본 둘은 2026-09-11 삭제 —
            # base/ 문서의 절 제목 인용은 백틱 없는 평문 출처 표기라 검사 대상이 아니다).
            if section and not is_archive and p.endswith('.md'):
                if p not in hcache:
                    hcache[p] = (headings(p) or [], bold_leads(p))
                heads, leads = hcache[p]
                # 공백을 뺀 형태로 비교 — 인용이 줄바꿈에 걸리면 원문엔 없는
                # 공백이 끼어든다(`canExecute/\nunbindLifetime` → "canExecute/
                # unbindLifetime"). 이것 때문에 실재하는 절이 불일치로 잡혔음.
                core = squash(section)
                if not (any(core in squash(h) for h in heads)
                        or any(squash(s).startswith(core) for s in leads)):
                    # [2026-08-16] WARN → ERROR로 승격. 예전엔 "절 제목을
                    # 의역해 인용하는 관례" 탓에 오탐이 섞여 WARN이었지만,
                    # `rules/docs-notation.md`의 "절 인용 규약"이 의역을 금지하고
                    # 불일치를 78→0으로 정리한 뒤 게이트로 올렸다. 문서를
                    # 쪼개거나 헤딩을 고칠 때 여기가 제일 먼저 걸린다.
                    errors.append(
                        f"{rel(d)}:{ln}  절 참조 불일치 → {os.path.basename(p)}에 "
                        f'"{section}" 절 없음')


# ---------- 3: 색인 누락 ----------
MD_LINK = re.compile(r'\]\((\.{1,2}/[^)#\s]+\.(?:md|mdx))(?:#[^)]*)?\)')


def check_md_links(docs):
    """[2026-09-21 신설] 마크다운 상대 링크 `](./x.md)`의 실존 — `docs/`(site 미러 제외)와 라이브 `.claude` 문서.
    계기: 06장 신설 재번호 때 슬러그 첫 글자가 잘린 링크(`./08-bserver-effect.md`) 43곳이 백틱 참조 검사·
    번호 대조 스캔·test.sh 어느 게이트에도 안 걸리고 통과했다(sonnet 재번호, 메인이 diff에서 발견)."""
    targets = list(docs)
    for dp, dn, fn in os.walk(os.path.join(ROOT, 'docs')):
        relp = os.path.relpath(dp, ROOT)
        if relp.startswith(os.path.join('docs', 'site')) or 'node_modules' in relp.split(os.sep):
            dn[:] = []
            continue
        for f in fn:
            if f.endswith('.md'):
                targets.append(os.path.join(dp, f))
    for d in sorted(set(targets)):
        if is_history(d):
            continue
        text = open(d, encoding='utf-8').read()
        # 코드 스팬·펜스 안의 링크는 인용이지 링크가 아니다(원장이 깨진 링크 원문을 백틱으로 인용한다) — 같은 길이의 공백으로
        scan = re.sub(r'```.*?```', lambda m: re.sub(r'[^\n]', ' ', m.group(0)), text, flags=re.S)
        scan = re.sub(r'`[^`\n]*`', lambda m: ' ' * len(m.group(0)), scan)
        for m in MD_LINK.finditer(scan):
            t = os.path.normpath(os.path.join(os.path.dirname(d), m.group(1)))
            if not os.path.exists(t):
                ln = text.count('\n', 0, m.start()) + 1
                errors.append(f"{rel(d)}:{ln}  깨진 마크다운 링크 → {m.group(1)}")


LUAU_FENCE = re.compile(r'^\s*`{3,}luau(?:[ \t]+(.*?))?[ \t]*$')
LUAU_MARK = re.compile(r'^(continue|skip|no-run|error=Quad\d{4}|collapse=\{\d+-\d+(?:,\d+-\d+)*\})$')


def check_luau_fences():
    """[2026-11-10 신설 — 사용자 결정, round16 §2′] ```luau 펜스 정보 문자열의 표시는 닫힌 어휘
    (`continue`·`skip`·`no-run`·`error=QuadNNNN`)만 — 뜻과 판정은 `scripts/doc-snippets.py`(test.sh 게이트)가 소스.
    오타 난 표시(`no_run`)를 그 게이트는 실패로, 여기서는 커밋 전에 잡는다. `skip`은 다른 표시와 같이 쓰지 않는다."""
    for dp, dn, fn in os.walk(os.path.join(ROOT, 'docs')):
        relp = os.path.relpath(dp, ROOT)
        if relp.startswith(os.path.join('docs', 'site')) or 'node_modules' in relp.split(os.sep):
            dn[:] = []
            continue
        for f in fn:
            if not f.endswith('.md'):
                continue
            path = os.path.join(dp, f)
            for ln, line in enumerate(open(path, encoding='utf-8').read().split('\n'), 1):
                m = LUAU_FENCE.match(line)
                if not m or not m.group(1):
                    continue
                marks = m.group(1).split()
                for mk in marks:
                    if not LUAU_MARK.match(mk):
                        errors.append(f"{rel(path)}:{ln}  luau 펜스 표시 {mk!r}는 어휘 밖 (continue·skip·no-run·error=QuadNNNN·collapse={{A-B,C-D}})")
                # collapse는 화면에서 접을 줄만 정한다 - 검사·실행에는 영향이 없어 skip과도 같이 쓴다
                marks = [mk for mk in marks if not mk.startswith('collapse=')]
                if 'skip' in marks and len(marks) > 1:
                    errors.append(f"{rel(path)}:{ln}  luau 펜스 `skip`은 다른 표시와 같이 쓰지 않는다")


def check_index():
    readme = os.path.join(CLAUDE, 'README.md')
    if not os.path.exists(readme):
        errors.append("`.claude/README.md`가 없음")
        return
    root_txt = open(readme, encoding='utf-8').read()
    for sub in ('base', 'research', 'archive', 'reference'):
        d = os.path.join(CLAUDE, sub)
        if not os.path.isdir(d):
            continue
        # [2026-09-08 round7 Q39] 파일 색인은 폴더별 README.md가 소스(루트는 폴더 한 줄씩) —
        # 둘을 합쳐 본다. 폴더 README 자신은 색인 대상이 아니다.
        txt = root_txt
        sub_readme = os.path.join(d, 'README.md')
        if os.path.exists(sub_readme):
            txt += open(sub_readme, encoding='utf-8').read()
        for f in sorted(os.listdir(d)):
            if f == 'README.md':
                continue
            if f.endswith('.md') and f'`{f}`' not in txt:
                errors.append(f"README 색인 누락 → {sub}/{f} (루트 README에도 {sub}/README.md에도 없음)")


# ---------- 4: 날짜 없는 시한부 주장 ----------
TEMPORAL = [
    (r'아직 (?:사용자가 )?안 돌려\S*', '실행 여부 주장'),
    (r'결과 미확인', '실행 여부 주장'),
    (r'열린 질문(?:은)? 없(?:음|다)', '완결 주장'),
    (r'더 이상 (?:막힌|열려있는|열려 있는)\S* 없\S*', '완결 주장'),
    (r'남은 (?:유일한|건)[^\n]{0,20}뿐', '완결 주장'),
    (r'전부 확정됨', '완결 주장'),
]
DATED = re.compile(r'20\d\d-\d\d-\d\d|\[\s*(?:해소|정정|갱신|확정|역전)')

def check_temporal(docs):
    for d in docs:
        if is_history(d):
            continue
        lines = open(d, encoding='utf-8').read().split('\n')
        for i, line in enumerate(lines, 1):
            for pat, kind in TEMPORAL:
                if re.search(pat, line):
                    ctx = '\n'.join(lines[max(0, i - 3):i + 2])
                    if not DATED.search(ctx):
                        warns.append(
                            f"{rel(d)}:{i}  날짜 없는 {kind} — "
                            f"\"{re.search(pat, line).group(0)}\" "
                            f"(언제 기준인지 적을 것)")


# ---------- 5: 미반영 배너 ----------
def check_banner(docs):
    banner = [d for d in docs if '아직 반영 안 됨' in open(d, encoding='utf-8').read()]
    if not banner:
        return
    names = sorted(os.path.basename(b) for b in banner)
    plan = os.path.join(CLAUDE, 'research', 'dispatch-redispatch-diff-plan.md')
    if os.path.exists(plan):
        txt = open(plan, encoding='utf-8').read()
        missing = [n for n in names if n not in txt]
        if missing:
            warns.append(
                "미반영 ⚠️ 배너를 달고 있는데 반영 목록"
                "(dispatch-redispatch-diff-plan.md 6절)에 없는 파일: "
                + ', '.join(missing))
    warns.append(f"미반영 배너를 단 파일 {len(names)}개 — 해소 시 배너도 같이 걷을 것: "
                 + ', '.join(names))


def main():
    quiet = '--quiet' in sys.argv
    docs = live_docs()
    check_refs(docs)
    check_md_links(docs)
    check_luau_fences()
    check_index()
    check_temporal(docs)
    check_banner(docs)

    # 제외 목록은 SKIP_DIRS 하나만 소스로 두고 여기서 다시 적지 않음
    # ([2026-08-16] 예전엔 "session/·initreq/ 제외"라고 하드코딩돼 있어
    #  worktrees/·tools/가 빠진 채 stale했음)
    print(f"검사 대상 라이브 문서 {len(docs)}개 "
          f"({'·'.join(d + '/' for d in SKIP_DIRS)} 제외)\n")
    if errors:
        print(f"■ ERROR {len(errors)}건 — 고쳐야 함")
        for e in errors:
            print("  " + e)
        print()
    elif not quiet:
        print("■ ERROR 0건 ✓\n")
    if warns:
        print(f"■ WARN {len(warns)}건 — 확인 권장(자동 판정 불가)")
        for w in warns:
            print("  " + w)
        print()
    elif not quiet:
        print("■ WARN 0건 ✓\n")
    return 1 if errors else 0


if __name__ == '__main__':
    sys.exit(main())
