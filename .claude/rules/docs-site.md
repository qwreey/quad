---
paths:
  - "docs/site/**"
  - "docs/**/*.md"
---

# 문서 사이트(`docs/site`, Astro + Starlight) 작업 규칙

사용자가 프록시로 보는 dev 서버(4321)가 늘 떠 있고, 사용자가 실시간으로 CSS를 손보며 같은 서버를 보고 로컬에서도 같은 lock으로 설치한다.

1. dev가 도는 동안 `npm run build`를 하지 않는다(옛 렌더가 굳는다). `npx astro dev stop` → build → `nohup ./dev.sh &`로 다시 띄운다.
2. 플러그인은 `--legacy-peer-deps` 없이 설치한다. lock을 바꾸면 커밋 전에 `npm ci`가 통과하는지 확인한다 — lock 드리프트와 중첩 astro 사본(`z.url is not a function`)으로 사용자 로컬이 깨진 적이 있고, `overrides`로 astro를 하나로 고정해 풀었다.
3. 화면·모바일·다크 모드는 서브에이전트 `quad-site-tester`(`.claude/agents/quad-site-tester.md`)로 실측한다. 코드만 읽고 단정하지 않는다.
4. ```` ```mermaid ```` 블록을 고쳤으면 `node docs/site/check-mermaid.mjs`를 돌린다 — doc-check와 test.sh는 이 검사를 안 하고 배포(`deploy.sh`)에서야 걸린다. 노드 라벨(`"…"`) 안의 큰따옴표는 `#quot;`로 쓴다.
5. `npm run build`에 `prlimit --data`를 걸지 않는다 — 가상 예약 때문에 3 GiB에서 Rust 할당기가 abort한다(실제 최대 RSS 1.6 GB). `choom`만 씌운다.
6. `astro.config.mjs`의 `expressiveCode` 설정(플러그인·`styleOverrides`·테마)을 바꾸면 dev 서버를 내리고 `docs/site/.astro/data-store.json`을 치운 뒤 다시 띄운다 — 코드 블록 스타일시트의 해시가 바뀌는데, 원고를 안 건드린 페이지는 캐시된 옛 렌더가 옛 해시를 가리켜 404가 나고 코드 블록이 색도 틀도 없이 나온다(2026-12-22 실측, 배포 빌드는 무관).
