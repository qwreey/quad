--!nonstrict
--[[
	quad Studio perf probe — research/perf-measurement-plan.md P1 (mass mount), P4 (property storm), P5 (many tweens),
	P6 (GC residue after each), run in a Studio Play client (desktop). Installed as ReplicatedStorage.perf_probe by the
	session (Edit DataModel, so Play copies it), called once per (scenario, N) through MCP execute_luau:
		return require(game.ReplicatedStorage.perf_probe)("mount-quad", 1000)
	Returns a JSON string. Every scenario has a raw-engine twin ("-raw") doing the same thing with Instance.new /
	direct writes / TweenService, so the quad overhead reads off the same run.

	SAFETY (archive/surveys/2026-10-22-release-4.0.0-plan.md §2 — Studio runs outside the container, prlimit does not reach it): caps live here.
	Every loop checks a wall deadline and the Lua heap; past either it stops and returns what it has with
	`aborted = <reason>`. The caller doubles N only when the previous step's time and memory extrapolate under the caps.

	GC: Luau's collector only advances when something allocates, and an idle client allocates almost nothing — a heap
	reading after a teardown stays flat for minutes (measured 2026-10-22: 56 MB flat for 12 s, back to ~10 MB once
	churned). churn() allocates short-lived garbage to drive collection and returns the lowest heap seen (≈ live heap).
	Scenario builders are separate functions so their locals (the item lists) die when they return — otherwise the
	probe itself would keep the torn-down tree alive and the residue would read as a leak.

	quad comes from the devui kit's own package copies (consumer-kits.project.json syncs them).
]]
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Stats = game:GetService("Stats")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local CAP = { seconds = 40, instances = 60000, heapKB = 1500000 }

local function heapKB(): number
	return collectgarbage("count")
end

local function engineMB(): number
	return Stats:GetTotalMemoryUsageMb()
end

local function churn(): number
	local low = collectgarbage("count")
	local t0 = os.clock()
	for round = 1, 48 do
		for _ = 1, 2000 do
			local t = table.create(512, 0)
			t = nil
		end
		if round % 4 == 0 then
			low = math.min(low, collectgarbage("count"))
			task.wait()
		end
		if os.clock() - t0 > 12 then
			break
		end
	end
	return low
end

local function newQuad()
	local kit = RS.kits["roblox-devui"]
	local Quad = require(kit.luau_packages.quad_base)
	local QuadRoblox = require(kit.roblox_packages.quad_roblox).QuadRoblox
	return Quad.NewModule():UseProvider(QuadRoblox)
end

local function ms(x: number): number
	return math.floor(x * 100000 + 0.5) / 100
end

local function summarize(dts: { number })
	if #dts == 0 then
		return { n = 0 }
	end
	local s = table.clone(dts)
	table.sort(s)
	local sum = 0
	for _, d in s do
		sum += d
	end
	return { n = #s, mean = ms(sum / #s), p50 = ms(s[math.ceil(#s * 0.5)]), p95 = ms(s[math.ceil(#s * 0.95)]), max = ms(s[#s]) }
end

local COLS = 100
local function cell(i: number): (UDim2, UDim2)
	local x, y = (i - 1) % COLS, (i - 1) // COLS
	return UDim2.fromOffset(8, 8), UDim2.fromOffset(x * 9, y * 9)
end

-- ctx: { q, N, guard(i) -> boolean, frames(n, during?) -> {dt}, out }
-- each builder returns gui, during (per-frame work for the steady phase, or nil)
local BUILD = {}

-- P1: N × (Frame + TextLabel), absolute positions (no layout — isolates the per-instance path)
function BUILD.mount(ctx, quad: boolean)
	local q, N = ctx.q, ctx.N
	local gui
	local tb = os.clock()
	if quad then
		local Frame, TextLabel = q.Elem "Frame", q.Elem "TextLabel"
		local items = table.create(N)
		for i = 1, N do
			local size, pos = cell(i)
			items[i] = Frame({
				Size = size,
				Position = pos,
				BackgroundColor3 = Color3.new(0.2, 0.4, 0.8),
				BorderSizePixel = 0,
				TextLabel({ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "x", TextSize = 6 }),
			})
			if i % 250 == 0 and ctx.guard(i) then
				break
			end
		end
		gui = q.Elem "ScreenGui" { Name = "perf", ResetOnSpawn = false, q.Slot(items) }
	else
		gui = Instance.new("ScreenGui")
		gui.Name, gui.ResetOnSpawn = "perf", false
		for i = 1, N do
			local size, pos = cell(i)
			local f = Instance.new("Frame")
			f.Size, f.Position, f.BackgroundColor3, f.BorderSizePixel = size, pos, Color3.new(0.2, 0.4, 0.8), 0
			local t = Instance.new("TextLabel")
			t.Size, t.BackgroundTransparency, t.Text, t.TextSize = UDim2.fromScale(1, 1), 1, "x", 6
			t.Parent = f
			f.Parent = gui
			if i % 250 == 0 and ctx.guard(i) then
				break
			end
		end
	end
	ctx.out.buildMs = ms(os.clock() - tb)
	local tp = os.clock()
	gui.Parent = Players.LocalPlayer.PlayerGui
	ctx.out.parentMs = ms(os.clock() - tp)
	ctx.out.firstFrameMs = ms(RunService.RenderStepped:Wait())
	return gui, nil
end

-- P4: N TextLabels whose Text follows ONE value, written every frame of the steady phase
function BUILD.storm(ctx, quad: boolean)
	local q, N = ctx.q, ctx.N
	local gui
	local labels = {}
	local src
	if quad then
		local TextLabel = q.Elem "TextLabel"
		src = q.Source("0")
		local items = table.create(N)
		for i = 1, N do
			local size, pos = cell(i)
			items[i] = TextLabel({ Size = size, Position = pos, BorderSizePixel = 0, TextSize = 6, Text = src })
		end
		gui = q.Elem "ScreenGui" { Name = "perf", ResetOnSpawn = false, q.Slot(items) }
	else
		gui = Instance.new("ScreenGui")
		gui.Name, gui.ResetOnSpawn = "perf", false
		for i = 1, N do
			local size, pos = cell(i)
			local t = Instance.new("TextLabel")
			t.Size, t.Position, t.BorderSizePixel, t.TextSize, t.Text = size, pos, 0, 6, "0"
			t.Parent = gui
			labels[i] = t
		end
	end
	gui.Parent = Players.LocalPlayer.PlayerGui
	ctx.frames(10)
	local k = 0
	local steps = {}
	ctx.out.stepTimes = steps
	return gui, function()
		k += 1
		local v = tostring(k)
		local ts = os.clock()
		if quad then
			src:Set(v)
		else
			for _, t in labels do
				t.Text = v
			end
		end
		table.insert(steps, os.clock() - ts)
	end
end

-- P5: N frames each animating Position (0.4 s); start all, override all mid-way (new target), let them finish
function BUILD.tween(ctx, quad: boolean)
	local q, N = ctx.q, ctx.N
	local gui
	local srcs, insts = {}, {}
	local info = TweenInfo.new(0.4, Enum.EasingStyle.Quad)
	if quad then
		local Frame = q.Elem "Frame"
		local items = table.create(N)
		for i = 1, N do
			local size, pos = cell(i)
			local s = q.Source(pos)
			srcs[i] = s
			items[i] = Frame({
				Size = size,
				BorderSizePixel = 0,
				Position = s:Apply(q.Animate({ Time = 0.4, Style = Enum.EasingStyle.Quad })),
			})
		end
		gui = q.Elem "ScreenGui" { Name = "perf", ResetOnSpawn = false, q.Slot(items) }
	else
		gui = Instance.new("ScreenGui")
		gui.Name, gui.ResetOnSpawn = "perf", false
		for i = 1, N do
			local size, pos = cell(i)
			local f = Instance.new("Frame")
			f.Size, f.Position, f.BorderSizePixel = size, pos, 0
			f.Parent = gui
			insts[i] = f
		end
	end
	gui.Parent = Players.LocalPlayer.PlayerGui
	ctx.frames(10)
	local function kick(dx: number)
		local ts = os.clock()
		for i = 1, N do
			local _, pos = cell(i)
			local target = pos + UDim2.fromOffset(dx, 0)
			if quad then
				srcs[i]:Set(target)
			else
				TweenService:Create(insts[i], info, { Position = target }):Play()
			end
		end
		return os.clock() - ts
	end
	ctx.out.startMs = ms(kick(40))
	local mid = ctx.frames(12) -- ~0.2 s
	ctx.out.overrideMs = ms(kick(-40))
	local rest = ctx.frames(40)
	table.move(rest, 1, #rest, #mid + 1, mid)
	ctx.out.tweenFrames = summarize(mid)
	return gui, nil
end

local PER_ITEM = { mount = 2, storm = 1, tween = 1 }

return function(scenario: string, N: number)
	local kind, variant = scenario:match("^(%a+)%-(%a+)$")
	assert(BUILD[kind] and (variant == "quad" or variant == "raw"), "unknown scenario " .. scenario)
	local quad = variant == "quad"
	local out = { scenario = scenario, N = N }
	if N * PER_ITEM[kind] > CAP.instances then
		out.aborted = "instance cap: " .. N * PER_ITEM[kind] .. " > " .. CAP.instances
		return HttpService:JSONEncode(out)
	end
	local t0 = os.clock()
	local deadline = t0 + CAP.seconds
	local abort: string? = nil
	local ctx = { N = N, out = out }
	function ctx.guard(i: number): boolean
		if os.clock() > deadline then
			abort = "deadline at i=" .. i
		elseif heapKB() > CAP.heapKB then
			abort = "heap cap at i=" .. i
		end
		return abort ~= nil
	end
	function ctx.frames(n: number, during: (() -> ())?)
		local dts = {}
		for i = 1, n do
			if during then
				during()
			end
			dts[i] = RunService.RenderStepped:Wait()
			if os.clock() > deadline then
				abort = abort or "deadline in frames"
				break
			end
		end
		return dts
	end

	local base = churn()
	ctx.frames(20)
	out.idleFrame = summarize(ctx.frames(60))
	local eng0 = engineMB()
	if quad then
		ctx.q = newQuad()
	end
	local gui, during = BUILD[kind](ctx, quad)
	out.steadyFrame = summarize(ctx.frames(120, during))
	if out.stepTimes then
		out.stepMs = summarize(out.stepTimes)
		out.stepTimes = nil
	end
	during = nil
	out.liveHeapKB = math.floor(churn() - base) -- the tree is still mounted: what it costs on the Lua heap
	out.engineLiveMB = math.floor((engineMB() - eng0) * 10) / 10

	-- P6: tear down, drop every reference, drive the GC, and see what is left
	local td = os.clock()
	if quad then
		ctx.q.dispose(gui)
	else
		gui:Destroy()
	end
	out.teardownMs = ms(os.clock() - td)
	gui = nil
	ctx.q = nil
	task.wait(0.5)
	out.residueHeapKB = math.floor(churn() - base)
	out.engineAfterTeardownMB = math.floor((engineMB() - eng0) * 10) / 10
	out.totalSec = math.floor((os.clock() - t0) * 100) / 100
	out.aborted = abort
	return HttpService:JSONEncode(out)
end
