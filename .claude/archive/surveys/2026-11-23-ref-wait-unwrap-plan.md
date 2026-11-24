---
format: 1
title: Ref 대기 슈거 — WaitUnwrap
description: "ref:Wait()이 :Set(nil)에도 깨어나 '찰 때까지 기다리기'가 while 루프가 되는 문제와, 사용자가 제안한 ref:WaitUnwrap()(nil이 아니면 즉시, nil이면 찰 때까지) 슈거 — 의미론 차이, 타입, 구현 스케치, 열린 결정"
keywords: [Ref, Wait, WaitUnwrap, Unwrap, 대기, 슈거, nil, desk Q23]
kind: plan
status: landed in quad-base/src/Ref/init.luau; 이름은 UnwrapWait(desk Q23, 토론 audit/naming/ref-wait-unwrap-2026-11-24)
---

# Ref 대기 슈거 — `WaitUnwrap` (2026-11-23)

> **[2026-11-23 신설 — 사용자 제안, 착수 아님]** 결정은 desk Q23. 이 문서는 배경과 의미론, 구현 스케치, 열린 결정을 담는다.

## 1. 배경

`ref:Wait()`은 **다음 `:Set` 한 번**을 기다린다(`docs/reference/core/07-ref.md`의 `ref:Wait` 절, `quad-base/src/Ref/init.luau`). 이미 값이 차 있어도 기다리고, `:Set(nil)`에도 깨어난다 — 숫자 키 자리가 철거될 때 quad가 `:Set(nil)`을 한다.

그래서 문서가 권하던 `if ref.Value then … else ref:Wait().Value end`는 `nil`을 받을 수 있었다. 사용자 지적(2026-11-23): *"Set(nil) 이 되어도 발화하는데 그래서 정직한 모양은 while문 안에 넣는것이긴 함. 이걸 보다보니 WaitUntil 같은 슈거를 넣어주는게 맞나 생각이 들기도 하네."* 레퍼런스·how-to 10·07장·base 기록·소스 주석의 관용구는 같은 날 `while not ref.Value do ref:Wait() end`로 바꿨다.

## 2. 제안 — `ref:WaitUnwrap()`

사용자(2026-11-23): *"아마 unwrap 을 그대로 써서, WaitUnwrap 을 둬도 될듯? nil이면 기다리고, 처음부터 nil아니면 즉시 주고. … 다만 Wait이 처음 값을 안본다는게 있는데 이건 의미론이 조금 달라서."*

- 지금 값이 `nil`이 아니면 그 값을 즉시 돌려준다.
- `nil`이면 `nil`이 아닌 값이 담길 때까지 기다렸다가(`:Set(nil)`로 깨어나면 다시 기다림) 그 값을 돌려준다.
- 반환 타입은 `:Unwrap()`과 같은 `StripNil<T>`.

**의미론 차이 — 사용자가 짚은 것.** `:Wait()`은 "지금 값을 보지 않고 다음 `:Set`"이고, `:WaitUnwrap()`은 "지금 값부터 본다". 이름이 `Wait`로 시작하지만 첫 값을 보는 점이 다르다. `:Unwrap()`(지금 값, 비면 던짐)의 "기다리는 판"으로 읽히게 하는 것이 이름의 의도다 — `Unwrap`이 앞에 오는 쪽(`UnwrapWait`)과 뒤에 오는 쪽(`WaitUnwrap`) 중 어느 것이 그 뜻을 더 잘 전하는지는 이름 결정에 포함된다.

## 3. 구현 스케치 (결정 전, 참고용)

```luau skip
function Impl.WaitUnwrap(self)
	while self.Value == nil do
		self:Wait()
	end
	return self.Value
end
```

- yield 가능한 코루틴 안에서만 부를 수 있다는 제약은 `:Wait()`과 같다(`Quad0134`). 이미 차 있으면 yield하지 않으므로, 차 있는 경우에는 코루틴 밖에서도 돌아간다 — 이 비대칭을 허용할지(또는 늘 코루틴을 요구할지)가 열린 결정이다.
- 타입: `read WaitUnwrap: (self: any) -> StripNil<T>`(`Unwrap`과 같은 꼴, `quad-types`).

## 4. 열린 결정 (desk Q23)

1. 넣을지 — 관측된 것은 문서의 잘못된 관용구(레퍼런스까지)이고 사용자 코드의 버그는 아직 없다. "구조는 관측된 문제에만" 원칙과, "레퍼런스까지 틀린 모양이라는 것 자체가 틀리기 쉽다는 증거"가 맞선다.
2. 이름 — `WaitUnwrap` / `UnwrapWait` / 그 밖.
3. 차 있을 때 코루틴 밖 호출을 허용할지.
4. 넣는다면 마이너 릴리스(새 메서드, 깨는 변경 없음). 튜토리얼 07장의 while 관용구를 이 슈거로 바꿀지.
