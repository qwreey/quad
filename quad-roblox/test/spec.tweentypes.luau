--!strict
--[[
	Tween 타입 표면 - strict 양성(Tween은
	quad-roblox의 값 타입 -`types.luau`가 정본, 엔진 타입 필드 정밀). `Types.Tween<T>` 값이
	생성 `Declaration`의 스칼라 유니언
	`T | TweenData<T> | StateMarker<T | Tween<T>> | None`(타입별 별칭 PVn; State 팔은 공변 마커 하나) - 에 들어가고,
	`Mapped`의 U 전환,`State<Tween<T>>`- 센티널 필드가 UseProvider 교집합을
	거쳐도 정확히 타이핑되는지. 음성(다른 T의 Tween, 옵션 타입, 문자열 Override,
	Mapped 결과 오타입, State<Tween<number>>)은 `luau-test/done/33`이 실측 -
	순수 제네릭 함수 `TweenConstructor`(교집합 형이 아니라 8.6절 예외가 필요 없다)가 잡는다.
	Ref: 2026-09-07 M11 unit 1 round19 Q3 H-326 H-343 H-324
]]

local Quad = require("../luau_packages/quad_base")
local QuadTypes = require("../luau_packages/quad_types")
local QuadRoblox = require("../src").QuadRoblox
local Types = require("../roblox_packages/quad_roblox_types")

local q = Quad.NewModule():UseProvider(QuadRoblox)

local function _types()
	-- 생성자 제네릭 추론(리터럴, 엔진 타입 필드 포함)
	local t: Types.Tween<UDim2> =
		q.Tween({ Value = UDim2.new(0, 10, 0, 10), Time = 0.3, Style = Enum.EasingStyle.Bounce })
	local refined: Types.TweenData<UDim2> = t -- 데이터부 자리(D 유니언 멤버)에 전체형이 든다
	-- 엔진 타입 필드가 정밀하다(any가 아니다)
	-- Ref: 2026-09-07
	local info: TweenInfo? = t.Info
	-- D 슬롯: Tween 직접 / Info 우선 + Override 센티널 / State<Tween<T>> / Mapped 결과
	local f1 = q.Elem "Frame"({
		Position = t,
		Size = q.Tween({ Value = UDim2.new(), Info = TweenInfo.new(0.2), Override = "Finish" }),
		BackgroundTransparency = q.Tween({ Value = 0 }):Mapped(function(v: number): number
			return v * 0.5
		end),
		-- 콜백 셋 - 인자 없는 함수도 들어간다(호출은 (inst, prop, value))
		-- Ref: 2026-09-21 2026-09-28 round13 bundle 1
		Rotation = q.Tween({
			Value = 90,
			Time = 0.2,
			Started = function() end,
			Completed = function() end,
			Cancelled = function() end,
		}),
	})
	local src = q.Source(UDim2.new())
	local anim: QuadTypes.State<Types.Tween<UDim2>> = src:Compute(
		function(h: QuadTypes.StateData<UDim2>): Types.Tween<UDim2>
			return q.Tween({ Value = h:Get(), Time = 0.3 })
		end
	)
	local f2 = q.Elem "Frame"({ Position = anim })
	-- Animate: factory 결과는 State<Tween<T>>로 선언 - D 슬롯, setter에 들어간다
	-- Ref: unit 3 H-334
	local animated: QuadTypes.State<Types.Tween<UDim2>> =
		src:Apply(q.Animate({ Time = 0.3, Style = Enum.EasingStyle.Bounce, CanAnimate = q.Source(true) }))
	local f3 = q.Elem "Frame"({ Position = animated })
	local m3 = q.Modifier "Frame"():Position(animated)
	-- 센티널, 옵션 타입
	local o: Types.TweenOverride = "Cancel"
	local opts: Types.TweenOptions<number> = { Value = 1, Reverses = true }
	local t2: Types.Tween<number> = q.Tween(opts)
	-- 콜백 인자 (inst, prop, value) - 인자 없는 함수도 그대로,
	-- 세 인자는 생성자 옵션에서 T로 정밀; Wrapped / Mapped(fn, wrap)의 핸들, 셋
	-- Ref: 2026-09-28 round13 bundle 1 tween-callback-structure 8-1
	local t3 = q.Tween({
		Value = 90,
		Completed = function(inst: Instance, prop: string, value: number)
			local _a, _b, _c = inst.Name, prop:upper(), value + 1
		end,
	})
	local w: Types.Tween<number> = t3:Wrapped(function(cb)
		return cb:Map(function(f)
			return f
		end)
	end)
	local w2: Types.Tween<number> = t3:Wrapped(function(cb)
		return { Completed = cb.Completed }
	end)
	local m4: Types.Tween<UDim> = t3:Mapped(function(v: number): UDim
		return UDim.new(0, v)
	end, function(cb)
		return cb:Map(function(f)
			return function(inst: Instance, prop: string, _value: any)
				f(inst, prop, 1)
			end
		end)
	end)
	local f4 = q.Elem "Frame"({ Rotation = w, BackgroundTransparency = w2 })
	local c4 = q.Elem "UICorner"({ CornerRadius = m4 })
	return refined, info, f1, f2, f3, m3, o, t2, f4, c4
end

print("=== 1. 런타임 대응 — 타입이 약속한 값이 실제로 있다(H-300) ===")
do
	local t = q.Tween({ Value = 1, Override = "Finish" })
	assert(q.isTween(t) and t.Override == "Finish" and (t :: any).__quadTween == true, "value matches the type")
	assert("Cancel" ~= "Finish", "sentinels distinct")
	print("PASS")
end

print()
print("=== ALL PASS ===")
