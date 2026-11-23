# 기여하기

이 저장소 자체를 고치고 테스트를 돌리는 법만 다룹니다. 사용자로서 `quad`를 쓰는
법은 [`docs/`](./docs/README.md)를, 그중 자기 프로젝트에서 헤드리스로 검증하는
법은 [`docs/how-to/06-headless-testing.md`](./docs/how-to/06-headless-testing.md)를
보세요.

## 테스트 돌리기

진입점은 **`./scripts/test.sh` 하나**입니다.

```bash
./scripts/test.sh; echo $?
```

- **판정은 종료 코드입니다.** 스크립트는 타입 검사 진단이 있어도 개별 테스트
  실행을 계속하므로, 출력에 찍힌 `ALL PASS` 줄 개수를 세면 안 됩니다. `0`이
  아니면 실패입니다.
- 스크립트는 먼저 `scripts/relink.sh`를 돌립니다. **`luau` CLI가 심볼릭 링크를
  못 타기 때문**입니다 — 이 저장소는 pesde 워크스페이스(`quad-base`/`quad-roblox`/
  `quad-types`/`quad-error`/`type-version-check`가 서로를 `workspace = "..."`로
  참조)라 pesde가 멤버 간 참조를 **디렉토리 심볼릭**으로 까는데, 그걸 실제
  복사로 바꿔놓지 않으면 스모크가 죽고, 더 나쁘게 `luau-analyze`는 모듈을
  `any`로 떨어뜨린 채 **조용히 통과**합니다("거짓 클린"). `relink.sh`를 직접
  돌려야 할 일은 거의 없지만, 워크스페이스 멤버 소스를 고친 뒤 스냅샷이 낡은
  것 같으면(`.relink-manifest`가 옛 경로를 기억) 그 파일을 지우고
  `pesde install` 후 다시 돌리세요.
- 그다음 타입 검사 두 그룹이 돕니다. 엔진 무관 그룹(`quad-base`/`quad-types`/
  `quad-error`, 두 번째 패스는 `type-version-check`까지)은 **Roblox 정의 없이**
  두 패스로 분석해서 엔진 전역이 새어 들어오면 그 자리에서 걸립니다 —
  `luau-analyze` 한 번, `luau-lsp analyze --flag:LuauSolverV2=true` 한 번입니다.
  둘 다 신 솔버이고, 차이는 솔버 종류가 아니라 Luau 빌드(luau-analyze 0.734 /
  `mise.toml`에 핀한 luau-lsp 내장)와 설정입니다. `quad-roblox`만 Roblox 타입 정의를 얹고
  봅니다.
- 그다음 `quad-base/test/smoke.*.luau`, `quad-base/test/spec.*.luau`,
  `quad-roblox/test/spec.*.luau`를 하나씩 실행하고, 마지막으로 게이트 다섯이 돕니다 —
  타입 표면(`scripts/type-surface-check.py` — 입력 자리 마커), 클래스 먼저 표면
  (`scripts/surface-gate.py` — 음성 고정물과 모든 클래스 표면이 비지 않는가), 에러 ID
  (`scripts/error-codes.py check` — 모든 raise 자리에 `QuadNNNN`과 문서 절), 문서
  커버리지(`scripts/doc-coverage.py`), 버전 정합성(`scripts/check-version.py`).
  타입 검사 앞에도 손질이 있습니다: `scripts/gen-d.py check`(정책 데이터
  `quad-roblox-types/src/Surface/Data.luau`가 dump와 같은가)·모듈 스코프 전역 함수 grep·
  `GENERATED FILE` 배너 존재. 무엇이 실패했는지는 `test.sh` 출력이 단계 이름과
  같이 찍습니다 — 판정은 exit code입니다.

테스트 프레임워크는 쓰지 않습니다. 각 spec은 그냥 `assert`와 `print`로 된
평범한 Luau 스크립트이고, 실패하면 `assert`가 그 자리에서 던집니다.

```luau
print("=== 1. 무엇을 검증하는지 ===")
do
    -- ... assert들 ...
    print("PASS")
end
```

## 문서 고치기

`docs/` 아래 사용자 문서를 고칠 때의 규약입니다. 어떤 트랙에 어떤 문서가 있는지는
[`docs/README.md`](./docs/README.md)가 안내합니다.

### 문서 구성

- [Diátaxis](https://diataxis.fr/)(tutorial / how-to / reference / explanation) 4분면을
  따릅니다. **Overview**(왜 Quad인가)는 퍼널 첫 단이 아니라 시작하기 뒤에 오는
  **다른 도구와의 비교 문서**(Docusaurus "Comparison with other tools" 방식)입니다 —
  사이드바·랜딩 첫 액션은 시작하기입니다. how-to는 별도 트랙으로 두고, 설명 트랙은
  `quadnomicon` 하나로 통합합니다 — "심화"와 분리하지 않습니다.
- 각 파일의 제목이 곧 정본이라 `docs/README.md`의 요약은 한 줄로만 씁니다.
- Overview 같은 비교 문서에는 수치나 지어낸 인용을 쓰지 않고, 예정 항목에 날짜·버전을 약속하지 않습니다.
- **사람이 읽는다고 생각하고 쓴다.** 그 장을 처음 읽는 사람이 지금 무엇을 해야 하는지만 적습니다. Luau·Roblox 일반 지식(`const`, 문자열 `require` 같은 문법)은 설명하지 않습니다 — 모르면 공식 문서가 있습니다. quad의 내부 구조(패키지 역할, 코어와 백엔드)는 독자가 그것이 필요한 장에 이르기 전에는 보여 주지 않고 레퍼런스 링크로 둡니다. 같은 말을 두 번 하지 않고, 이유는 꼭 필요할 때 한 문장으로 씁니다. (사용자, 2026-11-23: *"luau 에 대한 설명은 필요 없어보여. 모르면 유저가 찾아보면 공식 문서가 있으니까"*, *"내부적으로 잘 알아야 볼 수 있는 말도 당장 보여주는게 맞나"*, *"말이 엄청 많다는것도 문제야. 사람이라 생각하고 읽는다 하면 어떻겠냐가 문제"*)
- **시작하기는 새로 나오는 줄을 하나씩 먼저 보여 준다.** 새 코드는 한두 줄짜리 조각(`luau skip`, 생략은 `…`)과 그 줄이 하는 일 한두 문장을 번갈아 놓고, 끝에 "모아 보면 이렇습니다"로 검사되는 전체 블록을 둡니다. 01·02·03장이 본보기이고, 01장의 밀도(따라 하며 해 보기 좋은 정도)를 기준으로 삼습니다. (사용자, 2026-11-23: *"지금이 딱 좋은것 같음. 거창하지 않고 따라가며 수행해보기 좋은 정도거든"*, *"맥락을 밀도를 낮춰서, 코드블럭을 한 라인씩 보여주며 이게 뭔지 서술을 나눠도 될것 같고"*) 사이트는 본문의 인라인 코드도 Luau 색으로 칠합니다(`docs/site/src/plugins/inline-luau.mjs`; 경로와 URL은 칠하지 않음).
- **아는 것은 아는 것으로 친다.** 줄 단위 조각과 설명은 그 장에서 처음 나오는 것(새 API, 새 개념, 처음 보는 모양)에만 씁니다. 앞 장에서 배운 것(생성자 꺼내 두기, `q.Source`, `:Compute`, 프로퍼티에 꽂기 등)은 "모아 보면" 블록에 설명 없이 그냥 씁니다. 그래서 뒤 장일수록 조각이 적고 그 장의 새것에 집중합니다. (사용자, 2026-11-23: *"6까지 와서는 사실 이미 다 아는게 많아지잖아 … 아는건 아는것으로 치고 설명해야하지 않아?"*)
- **비유 대신 음차한다.** `Source`를 "그릇"처럼 비유로 풀지 않고 "소스"라고 씁니다. 값이 흐르는 길도 "파이프" 같은 별명 없이 `:Compute`·`State<T>`로 부릅니다(API에 없는 말이고, 폐기된 `Pipe` 타입과도 헷갈립니다). 비유는 읽을 때마다 무엇의 비유인지 되짚어야 합니다. (사용자, 2026-11-23: *"'그릇을' 보다는 있는 그대로 음차해서 소스를 만듭니다 하는게 나을지도. 안 그럼 볼 때 마다 그릇은 비유나 그런것임을 알아야 하긴 하니까"*)
- **개념은 타입 이름으로 부른다.** "`q.Source`로 만든 것"이 아니라 `Source<T>`, `State<T>`, `Ref<T>`처럼 타입으로 부릅니다. 제네릭이라는 것과 `q.Source<<T>>(…)`로 타입을 정할 수 있다는 것이 함께 보이고, `q`는 사용자가 만든 설정 모듈이라 무엇이 들어 있는지가 플러그인 구성에 따라 달라지기 때문입니다. (사용자, 2026-11-23: *"타입으로써 Source<T> 로 알려주는게 맞을지도? <<>> 가 가능함을 유추할 수 있으면서도 제네릭이란걸 알 수 있게 되니까. 특히 q는 유저가 공유로 만들어둔 맥락 공간이라 뭐가 들어갈지는 플러그인 상태 따라 달라짐도 사실이니까"*)
- **생성자는 파일 머리에 꺼내 두고 쓴다.** 예제 코드는 `const Frame = q.Elem "Frame"`을 파일 머리에 두고 `Frame { … }`으로 씁니다. 시작하기도 01장 진입점부터 이 모양입니다(desk Q21 a — 실제로 권하는 방식과 튜토리얼이 같아야 해서). "모아 보면" 블록에는 그 블록이 쓰는 생성자 줄을 `-- 파일 머리` 아래에 같이 적습니다.
- 시작하기 페이지는 목표 한 줄 → (필요한 장에서는) 지금까지의 코드 → 이번에 바꾸는
  몇 줄 → 실행하면 보이는 것 → 개념 한 문단 → 더 알고 싶다면 순서로 씁니다. 곁가지는
  **질문 제목의 `<details>`를 그 궁금증이 생기는 문장 바로 뒤**에 둡니다. `## 다음 단계`
  절은 두지 않습니다(사이트가 이전/다음 버튼을 답니다).
- 시작하기(정리 장 제외)·실전 레시피 전편 끝에 `## 이해 점검` 절을 둡니다. 오버뷰에는
  두지 않습니다 — 새 개념을 배우는 자리가 아니라 판단하는 자리라 "잘 읽었나" 검사가
  되기 때문입니다. ```` ```quiz ```` 코드펜스(GitHub에선 코드 블록으로 보임)를
  `docs/site/sync-docs.py`가 starlight-quiz `<Quiz>`로 펼치고 그 페이지만 `.mdx`로
  씁니다. 문항은 그 페이지 본문만 근거로 냅니다.
- 레퍼런스는 **타입당 1페이지**, 메소드는 `##` 절(앵커)이고, 페이지 템플릿은
  시그니처(quad-types에서 복사) → 인자 표 → 반환 → 동작(불변식·**에러 문구 verbatim**)
  → 예제(mock 실행·신 솔버 검사) → 관련입니다. **생성기는 없습니다** — 손으로 쓴 심볼은
  전부 손으로 관리합니다. 빠진 심볼은 `scripts/doc-coverage.py`(test.sh 게이트)가 잡고,
  에러 레퍼런스의 번호와 절의 정합은 `scripts/error-codes.py`(test.sh 게이트)가 지킵니다.

### 스니펫 검사

문서의 luau 블록은 `scripts/test.sh`가 매번 검사합니다(`scripts/doc-snippets.py`) —
시작하기는 파싱하고 mock 백엔드 위에서 실행하며, 실전 레시피와 레퍼런스는 신 솔버
strict로 타입 검사한 뒤 mock 위에서 실행합니다. 블록마다 펜스 정보 문자열로 표시를
답니다.

- `continue` — 같은 파일의 앞 블록에 이어 붙입니다.
- `skip` — 생략이 든 조각입니다. 검사도 실행도 하지 않습니다.
- `no-run` — 엔진 서비스·앞 장의 상태가 필요해 검사만 합니다.
- `error=QuadNNNN` — 일부러 에러를 내는 예입니다. 그 번호로 던져야 통과합니다.

일부러 타입 에러를 보이는 줄은 줄 끝에 `-- 타입 에러` 주석을 달고, 그 줄에 진단이
나야 통과합니다. 표시가 없으면 검사하고, 파싱이 안 되면 실패입니다(`Name: (…) -> …`
같은 시그니처 꼴만 자동으로 빠집니다). 표시 어휘는 `doc-check`가 닫힌 목록으로
검사합니다.

### 링크와 주석

- **링크**: 문서 간 링크는 상대 경로(`../<track>/<file>.md`, 레퍼런스 하위 폴더는
  `../../<track>/…`·`../core/…`; `docs/site/sync-docs.py`가 재귀 복사하며 사이트 경로로
  치환)입니다. frontmatter(`title`/`description`)는 원본에 둡니다 — sync가 없으면
  실패합니다. 저장소 내부 설계 문서·소스 파일로의 링크는 두지 않습니다(독자에게 없는
  경로) — 소스는 필요할 때 평문 파일명으로만 언급합니다.
- **HTML 주석의 출처 표시**: 독자 본문에는 독자에게 필요한 것만 둡니다. 날짜 태그,
  실측 일지, 결정 이력, 근거 주석은 본문이나 HTML 주석에 쓰지 않고
  `.claude/reference/docs-evidence/<docs 아래 같은 경로>.md`에 적습니다. 트랙 문서 안
  HTML 주석(`<!-- … -->`)은 사이트 사본에서는 `docs/site/sync-docs.py`가 지우지만(주석만
  있는 줄은 통째로, 줄 맨 앞에 붙은 주석은 그 부분만 — 여러 줄 주석·줄 중간 주석은
  지워지지 않습니다) 저장소에서는 그대로 보입니다.

### 사이트 미리보기

사이트는 [`docs/site/`](./docs/site)의 Astro + Starlight(Zero-JS 기본, Pagefind 검색,
Expressive Code, `ko/`·`en/` 폴더 i18n)입니다. `docs/site/sync-docs.py`가
overview·getting-started·how-to·quadnomicon·reference·agents 여섯 트랙을 하위 폴더까지
`docs/site/src/content/docs/<track>/`(한국어가 root 로케일)로 복사하며 상대 링크를 사이트
경로로 치환하고 본문 첫 H1을 지웁니다(Starlight가 title로 그립니다). 복사는
**in-place**입니다 — dev 중 감시 디렉터리가 통째로 사라지면 `astro dev`가 두 번째
변경부터 못 보고 옛 렌더를 줍니다. 로컬 미리보기는 `docs/site/dev.sh`(`npm run dev`)입니다 —
`docs/site/watch-docs.py`가 정본 `.md`를 폴링해 sync를 다시 돌리고 astro dev가 갱신합니다
(`./dev.sh stop`으로 종료, 포트는 `PORT=`). `en/`은 아직 index만 있습니다.

## 그 밖의 규약

커밋 전 게이트(`doc-check.py`), 문서 작성 규약, 세션·감사 절차 등 이 저장소의
나머지 작업 방식은 [`.claude/conventions.md`](./.claude/conventions.md)가
정본입니다(파일별 규칙은 `.claude/rules/`, 핸드오버·릴리즈 같은 절차는 `.claude/skills/`로 나뉘어 있고 그 표가 가리킵니다).
