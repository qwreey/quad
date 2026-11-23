--!strict
--[[
	InstanceShorthand 타입 표면 - strict 양성. 생성 D의
	GuiObject 계열 `<Class>Param`-`<Class>Modifier`에 `UICorner`(number | UDim)/
	`UIPadding`(UDim)/`UIPaddingOffset`(number)/`UIScale`(number)가 실프로퍼티와
	같은 값 유니언(`PVn` - T | TweenData<T> | StateMarker<T | Tween<T>> | None;
	유니언 T도 같은 네 팔 - 마커가 공변이라 멤버별 팔이나 숏핸드 전용 setter가 필요 없다,
	`typing-limits.md` 8.11)으로
	들어가고, GuiObject가 아닌 클래스(ScreenGui 등)엔 없다. 음성은 스크래치 실측.
	Ref: 2026-09-07 round20 unit 2 H-336 PV73 SHF0 H-353 H-362 H-363
]]

local Quad = require("../luau_packages/quad_base")
local QuadRoblox = require("../src").QuadRoblox
local QuadTypes = require("../luau_packages/quad_types")
local Types = require("../roblox_packages/quad_roblox_types")

local q = Quad.NewModule():UseProvider(QuadRoblox)

local function _types()
	local radius = q.Source(8)
	local f = q.Elem "Frame"({
		UICorner = 8,
		UIPadding = UDim.new(0, 4),
		UIPaddingOffset = 4,
		UIScale = radius:Apply(q.Animate({ Time = 0.2 })),
	})
	local f2 = q.Elem "TextLabel"({ UICorner = UDim.new(0.5, 0), UIScale = q.Source(1.5) })
	-- `ContentId` props are strings (asset ids): pins the case where the generator mapped them
	-- to the unrelated `Content` userdata class and rejected the only value the engine takes
	-- Ref: H-420
	local il = q.Elem "ImageLabel"({ Image = "rbxassetid://123" })
	local ib = q.Elem "ImageButton"({ Image = q.Source("rbxassetid://1"), HoverImage = "rbxassetid://2" })
	local _, _ = il, ib
	local f3 = q.Elem "ImageButton"({ UICorner = q.Tween({ Value = 12, Time = 0.3 }) })
	local m = q.Modifier "Frame"()
		:UICorner(8)
		:UIPadding(UDim.new(0, 2))
		:UIPaddingOffset(radius)
		:UIScale(q.Tween({ Value = 1 }))
	local mAbove = q.Modifier "GuiObject"():UICorner(4) -- 상위 클래스 Modifier에도
	-- 유니언 타입 숏핸드(`number | UDim`)에 State<number>, State<UDim>이 각각 들어간다
	-- Ref: H-353
	local udim = q.Source(UDim.new(0, 8))
	local f4 = q.Elem "Frame"({ UICorner = radius })
	local f5 = q.Elem "Frame"({ UICorner = udim })
	local m2 = q.Modifier "Frame"():UICorner(radius):UICorner(udim)
	local f6 = q.Elem "Frame"({ UICorner = radius:Apply(q.Animate({ Time = 0.2 })) })
	-- 변환 함수는 전체 유니언 하나로(modifier-plan 4절 `old` 관용구 - UDim을
	-- 돌려주거나 `old`를 UDim으로 좁힌다), 전체 유니언 값의 Tween도 그대로
	-- Ref: H-362 H-363
	local m3 = q.Modifier "Frame"():UICorner(function(old)
		if typeof(old) == "UDim" then
			return old
		end
		return UDim.new(0, 8)
	end)
	local v: number | UDim = 8
	local f7 = q.Elem "Frame"({ UICorner = q.Tween({ Value = v }) })
	local m4 = q.Modifier "Frame"():UICorner(q.Tween({ Value = v }))
	return f, f2, f3, m, mAbove, f4, f5, m2, f6, m3, f7, m4
end

print(
	"=== 1. 런타임 대응 — 생성 D의 숏핸드 키가 실제 핸들러에 닿는다(mock 없이 타입만 — 본문은 실행하지 않음) ==="
)
print("PASS")
print()
-- 유니언 T 자리에 `State<number | UDim>` 하나가 든다(멤버별 팔이나 숏핸드 전용 setter 없이),
-- 정직한 `State<T | Tween<T>>`("too complex"에 걸리던 팔)도 든다.
-- Ref: 2026-09-07 PV73 SHF0 H-334
local function _markerUnion()
	local radius = q.Source(8)
	local either = q.Source((8 :: any) :: number | UDim)
	local f8 = q.Elem "Frame"({ UICorner = either })
	local m5 = q.Modifier "Frame"():UICorner(either):UIScale(q.Source((nil :: any) :: number | Types.Tween<number>))
	local honest: QuadTypes.State<number | Types.Tween<number>> = radius:Compute(
		function(h: QuadTypes.StateData<number>): number | Types.Tween<number>
			return h:Get()
		end
	)
	local f9 = q.Elem "Frame"({ UICorner = honest, ZIndex = honest })
	-- 변환 함수의 old는 State 팔 하나(`State<T | Tween<T>>`) - 캐스트 뒤 :Get()이 선다
	-- Ref: Q23 (a) round3
	local m6 = q.Modifier "Frame"():UICorner(function(old)
		if q.isState(old) then
			return (old :: QuadTypes.State<number | UDim | Types.Tween<number | UDim>>):Get()
		end
		return old
	end)
	return f8, m5, f9, m6
end

print("=== ALL PASS ===")
