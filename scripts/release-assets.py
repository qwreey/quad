#!/usr/bin/env python3
"""GitHub Release에 실을 파일을 만든다 — `.rbxmx`, `SHA256SUMS`, 릴리즈 노트.

    python3 scripts/release-assets.py 4.0.0              # quad 본체
    python3 scripts/release-assets.py 4.0.0 --check      # 두 번 지어 해시가 같은지도 본다

재료는 레포 작업 트리가 아니라 **레지스트리에 게시된 패키지**다 — 빈 프로젝트에 `=<버전>`으로 설치하고 그
`roblox_packages/`를 Rojo로 묶는다. 그래서 파일 안의 코드는 pesde 사용자가 받는 코드와 같고, 게시 전 버전으로는 만들 수
없다. 도구 버전은 레포의 `mise.toml`을 따른다(같은 도구면 같은 해시 — `--check`, 다른 환경 대조는 아직 안 했다).

서명과 업로드는 사람 몫이다. 서명 키는 이 환경에 없고, upstream 쓰기 권한도 없다. 끝에 그 명령을 찍어 준다.

공식 킷의 파일은 아직 만들지 않는다 — 킷이 타입 패키지만 의존하게 된 뒤에 더한다(`.claude/research/kit-packaging-plan.md`).
"""
import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO_URL = 'https://github.com/qwreey/quad'
KEY_URL = 'https://qwreey.moe/qwreey.asc'
KEY_FINGERPRINT = 'EB24 6184 254D 8E79 E7D9  5056 F796 91F6 1AB1 22A7'
# quad_roblox_types is direct too (2026-11-10 user decision): a library written in Studio can require the types alone,
# the way the official kits depend on it, instead of reaching them only through quad_roblox's re-export.
DIRECT = ['quad_base', 'quad_roblox', 'quad_types', 'quad_roblox_types']
# Every package in the closure, for the check that nothing went missing from the model.
CLOSURE = DIRECT + ['quad_error', 'type_version_check']


def tool(name):
    """The tool the repo pins (the temp project sits outside mise's config), else whatever is on PATH."""
    try:
        path = subprocess.check_output(['mise', 'which', name], cwd=ROOT, text=True, stderr=subprocess.DEVNULL).strip()
        if path:
            return path
    except (OSError, subprocess.CalledProcessError):
        pass
    path = shutil.which(name)
    if not path:
        sys.exit(f'{name} not found (mise which, PATH)')
    return path


def run(cmd, cwd):
    r = subprocess.run(cmd, cwd=cwd, text=True, capture_output=True)
    if r.returncode != 0:
        sys.exit(f'failed: {" ".join(cmd)}\n{r.stdout}\n{r.stderr}')
    return r.stdout


def build_model(version, pesde, rojo, out_path):
    with tempfile.TemporaryDirectory(prefix='quad-release-') as work:
        deps = '\n'.join(f'{n} = {{ name = "qwreey/{n}", version = "={version}" }}' for n in DIRECT)
        with open(os.path.join(work, 'pesde.toml'), 'w', encoding='utf-8') as f:
            f.write(
                'name = "release/quad_bundle"\nversion = "0.0.0"\nlicense = "MIT"\n'
                '[target]\nenvironment = "roblox"\nlib = "x.luau"\nbuild_files = ["."]\n'
                '[indices]\ndefault = "https://github.com/pesde-pkg/index"\n'
                f'[dependencies]\n{deps}\n'
            )
        with open(os.path.join(work, 'x.luau'), 'w', encoding='utf-8') as f:
            f.write('return nil\n')
        run([pesde, 'install'], work)
        packages = os.path.join(work, 'roblox_packages')
        # Rojo drops an extensionless LICENSE but turns `.txt` into a StringValue; MIT wants the notice in every copy.
        shutil.copyfile(os.path.join(ROOT, 'LICENSE'), os.path.join(packages, 'LICENSE.txt'))
        project = {'name': 'quad', 'globIgnorePaths': ['**/pesde.toml'], 'tree': {'$path': 'roblox_packages'}}
        with open(os.path.join(work, 'model.project.json'), 'w', encoding='utf-8') as f:
            json.dump(project, f)
        run([rojo, 'build', 'model.project.json', '-o', out_path], work)


def check_model(path, version):
    with open(path, encoding='utf-8') as f:
        text = f.read()
    names = set(re.findall(r'<string name="Name">([^<]*)</string>', text))
    missing = [n for n in DIRECT + ['LICENSE'] if n not in names]
    missing += [n for n in CLOSURE if f'qwreey+{n}' not in names]
    if missing:
        sys.exit(f'{path}: missing from the model: {missing}')
    if 'pesde' in names:
        sys.exit(f'{path}: a package manifest was built into the model')
    if f'"{version}"' not in text:
        sys.exit(f'{path}: no "{version}" literal in the model')


def release_notes(version):
    with open(os.path.join(ROOT, 'CHANGELOG.md'), encoding='utf-8') as f:
        text = f.read()
    m = re.search(rf'^## \[{re.escape(version)}\][^\n]*\n(.*?)(?=^## \[|\Z)', text, re.M | re.S)
    if not m:
        sys.exit(f'CHANGELOG.md has no [{version}] section')
    # Release pages have no base path, so repo-relative links must point at the tag.
    body = re.sub(r'\]\(\./', f']({REPO_URL}/blob/{version}/', m.group(1)).strip()
    return f"""{body}

## 내려받기

`quad.rbxmx`는 Studio에서 CLI 도구 없이 쓰는 경로입니다. quad 패키지 전부가 한 모델에 들어 있고, 코드는 pesde로 받는 {version}과 같습니다. 업데이트를 받으려면 새 파일로 교체해야 하니, 도구를 쓸 수 있다면 [pesde 설치]({REPO_URL}/blob/{version}/docs/getting-started/00-installation.md)를 권합니다.

## 검증

```sh
curl -fsSL {KEY_URL} | gpg --import
gpg --verify SHA256SUMS.asc SHA256SUMS
sha256sum -c SHA256SUMS
```

서명 키 지문: `{KEY_FINGERPRINT}`
"""


def main():
    ap = argparse.ArgumentParser(description='Build the GitHub Release files for a published quad version.')
    ap.add_argument('version')
    ap.add_argument('--out', help='output directory (default: a new temp directory)')
    ap.add_argument('--check', action='store_true', help='build twice and require the same hash')
    args = ap.parse_args()

    out = os.path.abspath(args.out) if args.out else tempfile.mkdtemp(prefix=f'quad-release-{args.version}-')
    os.makedirs(out, exist_ok=True)
    pesde, rojo = tool('pesde'), tool('rojo')
    model = os.path.join(out, 'quad.rbxmx')
    build_model(args.version, pesde, rojo, model)
    check_model(model, args.version)
    with open(model, 'rb') as f:
        digest = hashlib.sha256(f.read()).hexdigest()

    if args.check:
        again = os.path.join(out, 'again.rbxmx')
        build_model(args.version, pesde, rojo, again)
        with open(again, 'rb') as f:
            second = hashlib.sha256(f.read()).hexdigest()
        os.remove(again)
        if second != digest:
            sys.exit(f'not reproducible: {digest} vs {second}')
        print('reproducible: two fresh installs gave the same hash')

    # LF endings on every platform, so `sha256sum -c` reads the file wherever it was made.
    with open(os.path.join(out, 'SHA256SUMS'), 'w', encoding='utf-8', newline='\n') as f:
        f.write(f'{digest}  quad.rbxmx\n')
    with open(os.path.join(out, 'RELEASE_NOTES.md'), 'w', encoding='utf-8', newline='\n') as f:
        f.write(release_notes(args.version))

    print(f'{digest}  quad.rbxmx ({os.path.getsize(model)} bytes)')
    print(f'\nnext, by hand (signing key and upstream access live outside this environment):')
    print(f'  cd {out}')
    print(f'  gpg --detach-sign --armor SHA256SUMS')
    print(f'  gh release create {args.version} --repo qwreey/quad --verify-tag --title "quad {args.version}" \\')
    print(f'    --notes-file RELEASE_NOTES.md quad.rbxmx SHA256SUMS SHA256SUMS.asc')


if __name__ == '__main__':
    main()
