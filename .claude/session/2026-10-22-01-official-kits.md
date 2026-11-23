# 2026-10-22-01 — 킷 둘을 quad 공식 지원 킷으로 (방향 합의, 구조는 논의 중)

`session/2026-10-20-02-round15-quality.md` §13 뒤 같은 긴 세션의 이어짐(2026-10-21 밤 devplorer 갈아타기 후보 묶음 — 검색 목록·가상 표·BlockingCount·단추 크기·작은 쪽 끌기·메뉴 폭 — 이 끝난 다음 사용자가 꺼낸 다른 주제). 코드 변경 없음.

## 1. 사용자 제기 → 메인 의견

사용자: devui 킷과 material(M3) 킷을 quad 레포에서 지원해야 할까. 지지 근거 — *"우리처럼 작(지는 않지만)은 개인 프로젝트의 경우 신뢰도 문제가 있어서, 여럿 나뉘여 있어버리면 업데이트를 받을 수 있을까? 에 걸리게 된단 말이야, 그런데 중앙에서 관리하고 계속 최신에 맞게 업데이트 해준다 하면 그것만으로도 사실 더 신뢰도 있어보고, 또 바로 사용하는데 있어 사용해볼 키트가 눈 앞에 있다는것 만으로도 도움이 된다고 생각해. 시제품을 만들어 보며 배울 수도 있고"*. 더 늘리진 않고 둘.

메인 의견(채팅): 찬성. 근거 — 같은 릴리즈로 함께 올라가는 것 자체가 호환 약속, 그리고 두 킷이 지금까지 본체 공개 표면의 빈 곳을 가장 많이 찾았다(Spread 확장은 devui `InputText`, 렌더 스텝 op 근거는 material `Heartbeat` 일곱 번, Declaration 타입). 비용: 본체 breaking마다 두 킷 수정, 레포 정체성(렌더러 라이브러리가 UI 프레임워크 제품처럼), material 범위가 끝없음. 조건 셋 권고: (1) 킷은 quad 공개 표면만 쓴다 — 기계 검사로, (2) 지원 범위 명시 — 본체와 lockstep 버전, "필요에 따라 넓히는 참고 킷"(완전 커버리지 약속 없음), 공식 킷은 둘로 끝, (3) ROADMAP의 패키지화 선결 둘(소비 쪽 pesde 의존성, 킷만 떼어 쓸 때 안쪽 `require`)을 먼저. material 이름·아이콘 라이선스 표기 확인 한 줄.

## 2. 사용자 회신 (합의된 것)

동의(*"맞는것 같아"*), 근거를 하나 더 — *"우리가 고친게 소비자에서 문제가 생겨서, 설계 결함이라 철회해야하는 경우는 릴리즈 하고 나서는 늦어. 그런 관점에서도 한번 방어해줄 곳이 진짜 필요하고, mock 이나 게이트만으론 안 되는 실제 관측을 크게 도와줘서 breaking 에 따라 두 킷을 고치는건 큰 비용으로 안 보이고"*. 조건 셋 동의. 덧붙임:

- **best practice를 보여 주는 데 힘쓸 것** — *"스킬도 쓰지만, 참고 자료로 우리 키트를 주고 자신 게임 자산들로 만들어진 ui키트를 만드려는 경우(본인들 만의 디자인 언어가 있는 경우) 같이 참고 자료로 넣어주면 이로운 방향이 되면 좋겠어. 구현을 힘 들이지 않고 착안해 올 수 있는 경로가 있거나, 팁을 얻을 수 있게"*.
- **M3 자산 라이선스**: 들어가는 서브 프로젝트에 라이선스 파일을, *"특히 . 을 뒤에 붙여서 더 서술해두는것으로"* (해석은 §3 — 사용자 확인 대기).

## 3. 논의 중 (사용자 제안, 메인 의견 회신함 — 결정 아님)

- **레포 정체성**: *"quad-kits@roblox-devui 같은걸 만들고, quad-kit 서브 워크스페이스가 되는지 본다면 약간 격리된 공간에서 개발이 가능해질 것 같아. 공식 커뮤니티 공간이라고 보면 되지 않나"*.
- **도구**: 나중에 디버그 툴킷이 플러그인으로, material icons는 거기 묶일 수 있음, web 도구까지 셋 — `quad-tools@roblox-material-icons-plugin`, `quad-tools@roblox-debug-plugin` 식.
- 메인 회신 요지와 확인할 것은 채팅(이 세션) — 결정되면 이 절을 갱신.

## 4. 1번 라이선스(했음)·2번 pesde 실측(sonnet 탐사, pesde 0.7.4, `target.environment = "luau"` 스크래치)

- 이름 문제(사용자): `quad@base` 꼴 별도 범위로 갈까, 그러면 개인 프로젝트 모양이 아니게 됨, 패키지 이름에 `/`를 더 못 넣음. 메인 의견: `qwreey/` 유지 + 이름 앞 `quad_kit_`을 묶음 표시로, 범위 이동은 하더라도 4.0 같은 끊김에 맞춤, `@`는 문서에서 부르는 이름으로만(실제 폴더 `kits/roblox-devui`).
- 1번: 두 킷에 `LICENSE`(MIT)·`NOTICE.md`가 이미 있었다. material에 `LICENSE.material-icons`(범위 서술 + Apache 2.0 원문, apache.org sha256 cfc7749b…), devui NOTICE에 기본 아이콘 id가 Iris 자산이라는 고지(빠져 있던 것).
- 2번 실측: 중첩 워크스페이스는 **안 됨**(안쪽 `workspace_members`가 무시되고 안쪽 멤버가 설치되지 않음). 루트에 **글롭 `kits/*`는 됨** — 글롭 멤버가 루트 멤버를 `workspace =` 의존으로 받고 멤버 폴더에서 install해도 성공. 이름 규칙: 범위·이름 모두 소문자·숫자·밑줄만, 범위 3~32자·이름 1~32자, 밑줄로 시작·끝 금지, 숫자만인 이름 금지 — `qwreey/quad_kit_devui`·`quad/base` 허용, 하이픈 거부. 범위 소유: 미확인(로그인이 GitHub 기기 코드 흐름이고 서버가 범위별 게시 권한을 판정한다는 정황까지만).

## 5. 이름·버전·주입 결정 → 계획서

사용자 결정: 이름은 `qwreey/quad_kit_roblox_devui`·`qwreey/quad_kit_roblox_material`(*"소유주@패키지그룹_서브패키지그룹_패키지명"* — 범위를 따로 두면 소유자가 달라 보여 trust 범위를 나눠 정의해야 한다, 실제로 개인 프로젝트이고 quad 커뮤니티가 있는 것도 아님; `quad_kit_devui`는 Roblox 것인지 안 보이고 웹 구현과 일치하는 것처럼 읽혀 기각). 폴더 나누기 동의. 버전: semver는 이미 3.0.0부터 깨졌고 안정화 전까진 사실상 0.x — 킷은 *"베이스 버전을 앞쪽에 붙여 따라가고, 중간이 breaking으로 유지 … 중간 버전은 앞쪽이 바뀌더라도 내려감 없이 올라가는게"*; 메인이 짚은 둘(pesde `^`가 B 상승을 받아들임 → 소비자 `~`, A만 바뀔 때 B는 그대로 4.7.0) 모두 동의(*"서브 패키지는 확실히 ~ 가 맞다고 봐. quad 가 이미 겪었어"*). 주입: *"킷 전체를 팩토리 Kit(q)로 … 설치 함수는 절대 아님. 이건 정확히는 quad의 소비자고, quad의 동작을 바꾸지 않기에 quad에 설치되어선 안 된다"*, 결과는 따로(타입 비용 — `&`로 엮일수록 복잡, 큰 export 타깃 하나), 런타임 어디서든 `Kit(q)`가 한 번만 init(`quad.__kit_roblox_material` 같은 자리). 이전 quad 이름(`quad-legacy`·`legacy/`)은 `research/v1-compat-plan.md` 10절. 계획서 `research/kit-packaging-plan.md`(1절 닫힘, 3절 정할 것)를 쓰고 사용자와 다듬는 중.

## 6. 3.1~3.7 결정, 3.5.0 게시, 폴더 이동

3.1 늦은 결합 기각(사용자: require 순서에 따라 비결정적인 코드는 그 자체로 디버깅 문제, 안쪽 요소 하나를 경로로 골라 쓰면 바로 깨짐; ctx 타입 끊김은 상위 표면 문제 — 바깥에서 `Quad & QuadRoblox`를 구성·기대할 수 있어야) → 모듈마다 팩토리. 스파이크(devui `Button` 조각): 타입 진단 그대로·비용 잡음·약한 곁 표 메모는 샌다. 사용자: 캐싱·프로바이더 확인은 base가 도와야 할 자리(UseProvider와 그 위는 프로바이더·내부용); 들여쓰기는 `stylua: ignore` 머리·꼬리; 강/약이 문제였지 키가 아님 → q 안 강-강 단일 표, `tostring`·Relate 안 씀; 실패 시 던지는 `assert`; 이름 세 모델 검토 → `GetOrCreate(key, build)`·`AssertProvider`, 선언은 `Backend.provider = { name, version }`(camelCase — 백엔드 주입 목록의 데이터 한 줄); `UseProvider` 이름은 문제 아님(Provider는 중립어); quad-base가 `type_version_check`에 의존(셋 다 타입 계열·작음). 3.5.0 bump·문서(설치 `~3.5.0`, 프로바이더 예제) 뒤 사용자가 게시·사이트·싱크. bump 재실행이 CHANGELOG 헤딩을 이중으로 넣던 것을 고쳤다. 이어서 `kits/` 이동(DataModel도 `ReplicatedStorage/kits/<name>` — 상대 require가 한 단계 더 올라감), `scripts/check-kit-surface.py`를 킷 `run.sh` 0단계로, 라이브 문서 경로 치환, devplorer 넘김 문서에 vendor 경로 변경.

## 7. `Kit(q)` 전환 (두 킷)

계획서 3.1~3.3의 모양대로 기계 변환(코드모드는 세션 스크래치, 레포에 두지 않음 — 일회성): quad를 전이적으로 쓰는 모듈은 팩토리(devui 43, material 119), 쓰지 않는 모듈(Input·Pointer 등)과 타입 전용 모듈(devui `Types`, material `TextField/Ctx`)은 그대로. 형제 require는 `XM` 별칭으로 위에 두고 본문 첫머리에서 `local X = XM(q)`; 타입 사용은 `XM.T`로. 값에서 나온 타입은 캐스트한 q(`((nil :: any) :: Quad.Q).PostRef(…)`)나 형제 팩토리를 `nil :: any`로 부른 꼴로 손으로 적었다(material 네 자리).

실측 발견 하나: `q:GetOrCreate(build, build)`를 교집합 타입 `Quad & RobloxExtension`의 메서드로 부르면 결과가 `any`라, 꼬리에 `: typeof(build(nil :: any))` 주석이 없으면 형제 모듈 값의 타입이 **오류 없이** 사라진다(진단 0이 거짓 클린). 주석을 단 뒤 오류를 심어 타입이 살아 있음을 확인했다.

소비자 쪽(스펙·스토리·갤러리)은 자기 설정 모듈(`test/support/Quad.luau`, `stories/Quad.luau`, 기존 `gallery/Quad.luau`)로 q를 만들어 넘긴다. `check-kit-surface.py`에 "`src/`는 quad-base를 require하지 않음"을 더했다. 게이트: devui `run.sh` 0(스펙 311), material `run.sh` 0(스펙 508). Studio quad-test에서 맨 q 거부(Quad0287)·q당 한 벌·안쪽 모듈과 루트의 같은 표·두 갤러리 Play 무에러를 확인했다. 커밋 `d0800199`. `docs/how-to/11-library-on-quad.md`(옛 꼴 — 라이브러리가 `UseProvider`를 부름)는 이어서 개정.

## 8. 패키지화 (사용자: *"응 패키지화 진행해, worktree는 지워도 돼"*)

스파이크 worktree(`agent-a5126c2276e3d8b27`, 결과는 계획서에 이미 기록)와 그 브랜치를 지웠다. 패키지화는 계획서 4절 3번에 된 모양을 적었다 — 요지: 글롭 멤버 `kits/*`, 킷 매니페스트(roblox 타깃, 의존 `quad_roblox`·`quad_types` `^`, 개발 의존 `quad_base`), 킷의 require는 킷 폴더 안의 패키지 링커로만(검사 강화), `check-version.py`의 킷 검사와 `bump-kit`, `publish.py --kits`(스테이징에서 luau 의존 → roblox 쌍둥이). 메인 판단 하나: 킷의 quad 의존 범위를 `^`로 둔 것 — 킷은 quad를 타입으로만 쓰고 런타임 확인은 `AssertProvider("3.5^.0^")`라, `~`로 두면 게임이 quad 3.6으로 올릴 때 킷 때문에 quad_roblox 사본이 하나 더 깔린다(동작은 같지만 낭비). 실측: 스크래치 사본에서 pesde가 킷의 quad_types 사본을 quad_roblox·quad_base 쪽과 하나로 묶는 것, 레포에서 두 킷 `run.sh` 0·심은 오류로 타입 생존 확인, Studio에서 옛 quad 폴더를 지우고 두 갤러리 Play 무에러, 게시 dry-run 11건 OK(스테이징 test.sh 0, 킷 run.sh 둘 0, 타르볼의 의존이 `^3.5.0` roblox 셋). `bump-kit`으로 두 킷 3.0.0 절단. 실게시·태그의 github/upstream 푸시는 사용자.

## 9. 4.0.0으로 가기로 (사용자 제기)

**[2026-11-04 이어서]** 성능 회차(`audit/studio/perf-studio-2026-10-22/`)·Tween 전제(`audit/tween/premises-2026-10-22/`) 뒤 사용자 답 셋: `Completed`는 *"목표에 닿든 말든, completed 가 안 왔다면 철거는 언제나 cancelled … 그 사이 props 가 어떻게 변하고 있는지는 관여하지 말자.(엔진이니까)"*, 번호 입도는 *"실수 단위, 글로벌 스텐다드를 따를게"*, unstable은 *"말 한 대로"*. 메인 처리: 감사 12묶음 + 문서 대조로 44개를 합침(`Effect`/`Observer` 쌍처럼 감사가 안 묶은 것 포함). 메인이 앞 메시지에서 "Effect·Observer·Ref를 키 값에 둔 경우는 둔다"고 했으나 고치는 법이 같아 합쳤다 — 보고함. 경계로 API별 인자 모양 검사는 안 합쳤고, 옛 unstable 경로였던 타입 함수가 3.4에서 주 표면이 된 터라 unstable 표시는 `q.ForClasses`와 계산 표면의 세부로 좁혔다 — 둘 다 보고함. 이어서 사용자: *"그냥 async 로 들어오는 event 로만 complete 여부를 판별한다 하면 가장 깔끔한것 같긴 하네"*(`settle`의 `PlaybackState` 동기 읽기 제거, 교체 창도 `Cancelled`), *"폐기 번호는 가급적 접어두는 영역을 만드는게 좋아보이긴 하네. 많아져서"*(페이지 끝 `<details>` 목록, 헤딩이 아니므로 오른쪽 목차에 안 나옴), *"안정성 절 동의. api 별로 나누는것도 괜찮아보여"*. 그 뒤 bump 4.0.0(`.relink-manifest`를 지우고 `pesde install` — conventions 2026-09-08 (4) 그대로, `spec.robloxfactory`의 `3.*.*` 하드코딩을 이번 메이저 패턴으로). 사용자: *"감사를 더 수행해봐도 될것 같아 … 특히 4.0.0 이니까"* — 감사 3라운드(diff 범위, 합쳐진 에러 절 문장 단위, 게시물·신규 사용자 경로)와 `/code-review high` 1회를 더 돌려 반영: 합치다 잃은 안내(Quad0200의 State), 게시 전이라던 킷 README 머리, 없는 `require` 예시, `error-codes.py`의 조용히 통과하던 구멍 여섯(복사본에서 부정 사례 확인), 번호만 비교해 경로를 못 가리게 된 스펙 단언 여섯. 최댓값 번호를 지우면서 폐기 줄을 빠뜨리는 경우는 게이트가 못 잡는다 — 알고 둔다. 게시 전 실측 둘 — quad-test Play에서 `settle` 실패 0(`audit/tween/settle-2026-11-04/REPORT.md`), 사이트 폐기 목록·목차·앵커·검색 정상(프로덕션 빌드 통과, 폐기 번호 검색은 페이지까지 찾고 하위 링크는 바로 위 헤딩 `#quad0272`로 간다). 테스터가 보고한 "모바일에서 앵커 빗나감"은 프로브의 옵션 순서가 만든 착시였다(뷰포트를 먼저 정하면 정상) — 스크립트를 넣지 않았다. 태그는 최종 커밋으로 옮김. **[2026-11-05]** 사용자 지적으로 폐기 목록을 `### 폐기된 번호` 절(설명 + 접힌 목록)로 바꿔 태그를 `1a460484`로 옮겼고(origin은 에이전트 몫이라 태그 이동 포함 자유 — 사용자), 사용자가 게시·싱크·yank를 마쳤다. 첫 게시에 킷 둘이 빠져 있던 것을 레지스트리로 확인해 다시 게시했고, 빈 프로젝트 설치로 `^4.0.0` 해석과 3.x 거부를 확인했다.

사용자: *"그냥 이쯤이면 breaking 이 더 나올 것이 없는데, quad 4 로 가는건 어떨지 궁금하네. 실제로 이제 사용자가 생겨서 semver 의 영향이 보이기 시작했다는게 마음에 걸려서"*. 메인 의견(채팅): 찬성 — 3.x의 "마이너도 깨질 수 있다"는 사용자에게 `~` 고정과 매번 CHANGELOG 확인을 지우고, 2026-09-26 결정이 이미 "주간 끝나면 4.0.0", 열린 항목(round15 잔여·Spread `Split`·토큰·types 분리)은 전부 비파괴로 할 수 있다. 다만 먼저 셋 — Tween 콜백(unstable로 빼기 권고), 성능 Studio 회차(그 주간의 이유인데 한 번도 안 돎), 에러 번호 대응(계약으로 권고) — 과 킷 3.0.0을 건너뛰기. 사용자 회신과 결정 넷은 `archive/surveys/2026-10-22-release-4.0.0-plan.md` 1절(인용 원문), 안전 규칙은 2절(stl-luau 2026-10-13 스래싱 사고 — 사용자가 짚음). 같은 날 킷 3.0.0 태그(origin에만 있었음)를 지우고 두 킷 CHANGELOG 절단을 되돌렸다.

