--[[
	InstanceShorthand 계약 -`base/ui-shorthand-plan.md`
	"메커니즘", "`v`가 `nil`인 경우", "Tween 지원" 절. CLI 실주행 심(spec.handlers
	관용구): Reflection 심(부모, 자식 클래스의 프로퍼티), `getfenv(D.New).Instance`,
	`q.Backend.isInst`, `getfenv(installShorthand).UDim`(엔진 전역 - 테이블로 대체),
	Property 모듈엔 `TweenInfo`/`TweenService` 심(mock).
	Ref: M10 round20
]]

local Quad = require("../luau_packages/quad_base")
local QuadRoblox = require("../src").QuadRoblox
local installProperty = require("../src/Handlers/Property")
local installEvent = require("../src/Handlers/Event")
local installShorthand = require("../src/Handlers/InstanceShorthand")
local mock = require("../../quad-base/test/mock")

local W = { Write = "" }
local REFLECTED: { [string]: { any } } = {
	Frame = { { Name = "Name", Permits = W }, { Name = "Size", Permits = W } },
	UICorner = { { Name = "Name", Permits = W }, { Name = "CornerRadius", Permits = W } },
	UIPadding = {
		{ Name = "Name", Permits = W },
		{ Name = "PaddingLeft", Permits = W },
		{ Name = "PaddingRight", Permits = W },
		{ Name = "PaddingTop", Permits = W },
		{ Name = "PaddingBottom", Permits = W },
	},
	UIScale = { { Name = "Name", Permits = W }, { Name = "Scale", Permits = W } },
}
local gameShim = mock.gameShim(REFLECTED)
local q: any = Quad.NewModule():UseProvider(QuadRoblox);
(getfenv(installProperty) :: any).game = gameShim;
(getfenv(installProperty) :: any).TweenInfo = mock.tweenInfoShim;
(getfenv(installProperty) :: any).Enum = {
	EasingStyle = { Quad = "Quad" },
	EasingDirection = { Out = "Out" },
	PlaybackState = { Completed = "Completed", Cancelled = "Cancelled" },
}
(getfenv(installEvent) :: any).game = gameShim;
(getfenv(q.Elem) :: any).Instance = { new = mock.Instance.new }
q.Backend.isInst = mock.isMockInstance
-- UDim 심 - 엔진 전역이 없는 CLI에서 `UDim.new(0, n)`을 테이블로
-- 엔진처럼 값 동등(`UDim.new(0, 8) == UDim.new(0, 8)`) - 값 dedup이 그 위에 선다
-- Ref: Q25
local UDIM_MT = {
	__eq = function(a: any, b: any): boolean
		return a.Scale == b.Scale and a.Offset == b.Offset
	end,
}
local function UDimNew(scale: number, offset: number): any
	return setmetatable({ Scale = scale, Offset = offset, __udim = true }, UDIM_MT)
end
(getfenv(installShorthand) :: any).UDim = { new = UDimNew }

local Tween = q.Tween
local function childNamed(inst: any, name: string): any
	for _, c in inst:GetChildren() do
		if c.Name == name then
			return c
		end
	end
	return nil
end

print(
	"=== 1. UICorner = 8 — 관리 자식 _quad_round 생성·부착, CornerRadius = UDim(0, 8); UDim은 그대로 ==="
)
do
	local f = q.Elem "Frame"({ UICorner = 8 }) :: any
	local c = childNamed(f, "_quad_round")
	assert(c ~= nil and c.ClassName == "UICorner" and c.Parent == f, "managed child created and parented")
	assert(c.CornerRadius.Offset == 8 and c.CornerRadius.Scale == 0, "number → offset UDim")
	local f2 = q.Elem "Frame"({ UICorner = UDimNew(0.5, 0) }) :: any
	assert(childNamed(f2, "_quad_round").CornerRadius.Scale == 0.5, "UDim passes through")
	print("PASS")
end

print()
print(
	"=== 2. 반응형 — State<number> 변경은 자식을 재생성하지 않고 프로퍼티만 갱신(Relate 조회) ==="
)
do
	local s = q.Source(4)
	local f = q.Elem "Frame"({ UICorner = s }) :: any
	local c = childNamed(f, "_quad_round")
	s:Set(12)
	assert(childNamed(f, "_quad_round") == c and c.CornerRadius.Offset == 12, "same child, property updated")
	assert(#f:GetChildren() == 1, "exactly one managed child")
	print("PASS")
end

print()
print(
	"=== 3. nil — 자식 파괴(retractFrom 뒤), 다시 숫자면 재생성(첫 값 스냅); None 경유도 같은 경로 ==="
)
do
	local s = q.Source(4 :: any)
	local f = q.Elem "Frame"({ UICorner = s }) :: any
	local c1 = childNamed(f, "_quad_round")
	s:Set(nil)
	assert(childNamed(f, "_quad_round") == nil and mock.isDestroyed(c1), "child destroyed on nil")
	s:Set(6)
	local c2 = childNamed(f, "_quad_round")
	assert(c2 ~= nil and c2 ~= c1 and c2.CornerRadius.Offset == 6, "recreated with the new value")
	s:Set(q.None)
	assert(childNamed(f, "_quad_round") == nil, "None → nil → destroyed")
	print("PASS")
end

print()
print(
	"=== 4. Tween — Tween<number>이 Mapped로 UDim Tween이 되어 (child, CornerRadius) 슬롯에서 애니메이션(첫 값은 스냅) ==="
)
do
	mock.resetTweenLog()
	local s = q.Source(4 :: any)
	local f = q.Elem "Frame"({ UICorner = s }) :: any
	local c = childNamed(f, "_quad_round")
	s:Set(Tween({ Value = 10, Time = 0.2 }))
	local log = mock.tweenLog
	assert(
		#log == 1 and log[1].inst == c and log[1].props.CornerRadius.Offset == 10 and log[1].info.args[1] == 0.2,
		"engine tween on the managed child with the wrapped Value"
	)
	assert(c.CornerRadius.Offset == 4, "mock does not interpolate — first value was snapped, second animates")
	print("PASS")
end

print()
print("=== 5. UIPadding(UDim)·UIPaddingOffset(number) — 같은 _quad_padding 자식, 네 프로퍼티; UIScale ===")
do
	local f = q.Elem "Frame"({ UIPadding = UDimNew(0, 4) }) :: any
	local p = childNamed(f, "_quad_padding")
	assert(
		p ~= nil
			and p.PaddingLeft.Offset == 4
			and p.PaddingRight.Offset == 4
			and p.PaddingTop.Offset == 4
			and p.PaddingBottom.Offset == 4,
		"all four paddings"
	)
	local f2 = q.Elem "Frame"({ UIPaddingOffset = 6 }) :: any
	assert(childNamed(f2, "_quad_padding").PaddingTop.Offset == 6, "offset form")
	local f3 = q.Elem "Frame"({ UIScale = 1.5 }) :: any
	assert(childNamed(f3, "_quad_scale").Scale == 1.5, "UIScale")
	-- 두 키가 한 인스턴스에 같이 - 자식 하나, 나중 process가 이김
	-- Ref: H-335
	local f4 = q.Elem "Frame"({ UIPadding = UDimNew(0, 1), UIPaddingOffset = 2 }) :: any
	local kids = 0
	for _, c in f4:GetChildren() do
		if c.Name == "_quad_padding" then
			kids += 1
		end
	end
	assert(kids == 1, "shared managed child")
	print("PASS")
end

print()
print(
	"=== 6. 우선순위가 Property보다 높다 (Q17 (a), 2026-09-07: 옛 `numberOnly` 값 게이트는 제거 — 타입이 1차 방어, 최종 프로퍼티 대입이 다른 프로퍼티처럼 raise) ==="
)
do
	local h = q.Dispatch.getHandler(mock.Instance.new("Frame"), "UICorner", 8)
	assert(h ~= nil and h.name == "InstanceShorthand", "shorthand wins the key")
	print("PASS")
end

print()
print(
	"=== 7. Q25 (2026-09-08) — Animate 아래 같은 값 재발행: Mapped가 매번 새 Tween을 만들어도 Property 핸들러가 목표 Value로 접는다(취소·재시작 0) ==="
)
do
	mock.resetTweenLog()
	local s = q.Source(4 :: any)
	local f = q.Elem "Frame"({ UICorner = s:Apply(q.Animate({ Time = 0.2 })) }) :: any
	local c = childNamed(f, "_quad_round")
	local log = mock.tweenLog
	s:Set(10)
	assert(#log == 1 and log[1].inst == c, "second value animates on the managed child")
	-- Same value through the shorthand: pins the case where the fresh Mapped object restarted the tween
	-- Ref: H-391 Q25
	s:Set(10)
	assert(#log == 1 and log[1].tween.cancels == 0, "same target through Mapped: folded by value")
	s:Set(12)
	assert(#log == 2 and log[1].tween.cancels == 1, "a new target still cancels + restarts")
	print("PASS")
end

print()
print(
	"=== 8. 관리 자식 소유권 자리(round10 Q48 (a)·G-6) — dispose 거부, nil로 내리면 자리도 풀린다 ==="
)
do
	local f = q.Elem "Frame"({ UICorner = 8 }) :: any
	local child = f:FindFirstChild("_quad_round")
	assert(child ~= nil, "managed child exists")
	local ok, err = pcall(function()
		q.dispose(child)
	end)
	assert(
		not ok
			and string.find(
					tostring(err),
					"dispose: this value is still held by a Slot or a mounted position",
					1,
					true
				)
				~= nil,
		"dispose refuses the managed child: " .. tostring(err)
	)
	local ok2, err2 = pcall(function()
		return q.Elem "Frame"({ child })
	end)
	assert(
		not ok2 and string.find(tostring(err2), "already mounted elsewhere", 1, true) ~= nil,
		"a static seat cannot take the managed child: " .. tostring(err2)
	)
	q.Dispatch.process(f, "UICorner", nil, 1) -- destroys the managed child and frees its seat
	assert(f:FindFirstChild("_quad_round") == nil, "managed child destroyed")
	print("PASS")
end

print()
print(
	"=== 9. round10 Q53 (a) (2026-09-17) — 체인 철거는 진행 중 엔진 Tween을 Cancel한다(Q65: 그 기록만 true로 — 진행 중이 아니던 { Value } 스냅 기록은 남아 같은 타깃은 dedup, 다음 타깃은 애니메이션): 관리 자식 파괴 전 취소(G-7) ==="
)
do
	mock.resetTweenLog()
	local s = q.Source(4 :: any)
	local f = q.Elem "Frame"({ UICorner = s:Apply(q.Animate({ Time = 0.2 })) }) :: any
	local log = mock.tweenLog
	s:Set(10) -- engine tween running on the managed child
	assert(#log == 1 and log[1].tween.cancels == 0, "tween playing")
	q.Dispatch.process(f, "UICorner", nil, 1) -- destroys the managed child: chains retracted first
	assert(log[1].tween.cancels == 1, "teardown cancelled the running tween before the child died")
	-- direct chain teardown on a plain property with NO running tween: the { Value = 7 } snap record survives
	-- - the property really holds 7, so a same-target Tween is (correctly) deduped and a new target animates
	-- Ref: Q65
	mock.resetTweenLog()
	local g = q.Elem "Frame"({ Size = q.Tween({ Value = 7, Time = 0.1 }) }) :: any -- first set snaps, slot { Value = 7 }
	q.Dispatch.retractFrom(g, "Size", 1)
	q.Dispatch.process(g, "Size", q.Tween({ Value = 7, Time = 0.1 }), 1)
	assert(
		g.Size == 7 and #log == 0,
		"same target after teardown: dedup holds (the property holds 7, nothing was running)"
	)
	q.Dispatch.process(g, "Size", q.Tween({ Value = 9, Time = 0.1 }), 1)
	assert(#log == 1, "and the next value animates")
	print("PASS")
end

print()
print(
	"=== 10. [round13 묶음 1 2026-09-28 round13 tween-callback-structure §8-1] Tween 콜백 — 발행마다 사본 하나를 네 변이 공유, 마지막 키(PaddingBottom)만 (부모, 숏핸드 키, 사용자 값)으로 알린다; Completed 연쇄는 통지 순서와 무관하게 네 변이 한 값 ==="
)
do
	for _, key in { "UIPaddingOffset", "UIPadding" } do
		for _, reverse in { false, true } do
			mock.resetTweenLog()
			local log = mock.tweenLog
			local mkVal = if key == "UIPadding"
				then function(n: number): any
					return UDimNew(0, n)
				end
				else function(n: number): any
					return n
				end
			local s = q.Source(mkVal(0))
			local f = q.Elem "Frame"({ Name = "P", [key] = s }) :: any
			local step, S, C, X = 0, 0, 0, 0
			local args: { string } = {}
			local function mk(n: number): any
				return Tween({
					Value = mkVal(n),
					Time = 0.2,
					Started = function()
						S += 1
					end,
					Cancelled = function()
						X += 1
					end,
					Completed = function(inst: any, prop: string, v: any)
						C += 1
						table.insert(args, `{inst.Name}.{prop}={if type(v) == "table" then v.Offset else v}`)
						if step < 3 then
							step += 1
							s:Set(mk(100 + step))
						end
					end,
				})
			end
			s:Set(mk(10))
			for _ = 1, 8 do
				local batch = {}
				for _, e in log do
					if e.tween.PlaybackState == "Playing" then
						table.insert(batch, e)
					end
				end
				if #batch == 0 then
					break
				end
				for _, e in batch do
					e.tween.PlaybackState = "Completed"
					for pk, pv in e.props do
						e.inst[pk] = pv
					end
				end
				if reverse then
					for i = #batch, 1, -1 do
						batch[i].tween.Completed:Fire("Completed")
					end
				else
					for _, e in batch do
						e.tween.Completed:Fire("Completed")
					end
				end
			end
			local pad = childNamed(f, "_quad_padding")
			for _, p in { "PaddingLeft", "PaddingRight", "PaddingTop", "PaddingBottom" } do
				assert(pad[p].Offset == 103, `{key} {p} reached 103 (reverse={reverse}): {pad[p].Offset}`)
			end
			assert(S == 4 and C == 4 and X == 0, `{key}: one callback per step (S {S} C {C} X {X})`)
			assert(
				table.concat(args, " ") == `P.{key}=10 P.{key}=101 P.{key}=102 P.{key}=103`,
				"args = (parent, shorthand key, user value): " .. table.concat(args, " ")
			)
			local playing = 0
			for _, e in log do
				if e.tween.PlaybackState == "Playing" then
					playing += 1
				end
			end
			assert(playing == 0, "no orphan tweens")
		end
	end
	print("PASS")
end

print("=== ALL PASS ===")
