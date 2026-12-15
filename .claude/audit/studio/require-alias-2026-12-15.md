---
format: 1
title: require 별칭(.config) Studio 실측 — 서버·클라이언트·복제 도중
description: "`.config` ModuleScript의 별칭은 Play의 서버와 클라이언트에서 풀린다. 복제가 끝나기 전에 부르면 기다리지 않고 즉시 실패하고, 그때 실패한 모듈은 복제가 끝난 뒤에도 계속 실패한다"
---

# require 별칭(`.config`) Studio 실측

> 스냅숏 — 2026-12-15 시점. 나중에 고치지 않는다.

- 계기: Roblox 공지 "Require-by-String Aliases Now Available"(2026-12-07, DevForum 5022154). 폴더 안의 `.config` ModuleScript가 `{ luau = { aliases = { 이름 = "경로" } } }`를 돌려주면 `require("@이름/…")`로 부른다.
- 메인이 quad-test(PlaceId 105962699098904)의 Play에서 직접 쟀다. Studio 0.749.0.7491426. 프로브 인스턴스는 재고 나서 지웠다.
- quad 패키지를 깐 상태가 아니라 빈 모듈로 잰 것이다. Rojo 싱크, luau-lsp, pesde 배치는 재지 않았다.

## 배치

- `ReplicatedStorage/AliasProbe`: `.config`(`Pk = "./Pkgs"`), `Pkgs/Mod`, `Client/Entry`(안에서 `require("@Pk/Mod")`), 채우기용 StringValue 3000개
- `ReplicatedFirst`, `StarterPlayerScripts`, `ServerScriptService`에 각각 폴더 하나: 자기 `.config`와 실행 스크립트

## 결과

| 무엇을 | 결과 |
|---|---|
| 서버 Script에서 별칭으로 부르기 | 된다 |
| `StarterPlayerScripts`의 LocalScript에서 별칭으로 부르기 | 된다. 옆에 둔 `.config`가 PlayerScripts로 같이 복제되어 쓰인다 |
| 별칭 값에 절대 경로(`"@game/ReplicatedStorage/…"`) | 된다 |
| 별칭 값에 다른 서비스로 넘어가는 상대 경로(`"../../ReplicatedStorage/…"`) | 된다 |
| 불린 모듈이 자기 조상의 `.config` 별칭을 쓰기 | 된다. 부른 쪽의 `.config`가 아니라 그 모듈에서 가장 가까운 `.config`가 쓰인다 |
| 다른 트리의 `.config`에만 있는 별칭 쓰기 | `could not resolve alias "pk"`(이름이 소문자로 찍힌다) |

## 복제 도중

`ReplicatedFirst`의 LocalScript에서 쟀다. 그 시점에는 `game:IsLoaded()`가 거짓이다.

| 부른 때 | 결과 |
|---|---|
| 첫 줄(대상 폴더가 아직 없음) | 기다리지 않고 즉시 `could not resolve child component "AliasProbe"`. 직접 경로와 별칭이 같다 |
| 대상 폴더가 막 도착한 순간(자식 없음) | 즉시 실패(`could not resolve child component "Client"`) |
| `Entry` 모듈이 도착한 순간(`Pkgs`는 아직 없음) | `Entry`는 실행되고, 그 안의 `require("@Pk/Mod")`가 실패한다 |
| 위에서 실패한 `Entry`를 `game.Loaded` 뒤에 다시 부르기 | **계속 실패한다**(`Requested module experienced an error while loading`). 다른 스크립트(`StarterPlayerScripts`)에서 불러도 같다 |
| 일찍 부르지 않고 `game.Loaded:Wait()` 뒤에 처음 부르기 | 전부 된다 |

- 별칭이라서 생긴 일이 아니다. 문자열 require가 기다리지 않는 것(`HUMAN_TODO.md` 16번의 2026-09-10 실측)과, 로딩 중 에러 난 모듈을 엔진이 그대로 기억하는 것이 겹친 결과다.
- 이 한 번의 실행에서는 `.config`가 `Client`보다 먼저 도착했다(자식 순서로는 맨 뒤였다). 도착 순서가 보장되는지는 모른다.
- Play Solo에서 잰 것이다. 실서버에 접속한 클라이언트는 재지 않았다.

## 읽는 법

- 진입점에 `game.Loaded:Wait()` 한 줄을 두는 지금의 권고(시작하기 01장)는 별칭을 써도 그대로 필요하다.
- 일찍 불러 한 번 실패하면 그 세션에서는 되돌릴 수 없으니, "실패하면 다시 시도"로는 못 고친다.
