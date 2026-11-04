--!nonstrict
-- 4.0.0 `settle` without the synchronous PlaybackState read, against the real engine (Studio Play client).
-- Bounded: under 200 instances, every wait has a deadline, whole run under 20 s.
local RunService = game:GetService("RunService")
local deadlineAll = os.clock() + 20
local kit = game.ReplicatedStorage.kits["roblox-devui"]
local Quad = require(kit.luau_packages.quad_base)
local QuadRoblox = require(kit.roblox_packages.quad_roblox).QuadRoblox
local q = Quad.NewModule():UseProvider(QuadRoblox)
local gui = Instance.new("ScreenGui")
gui.Name = "settle_probe"
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
local out = {}
local fails = 0
local function check(name, ok, detail)
	if not ok then fails += 1 end
	table.insert(out, (if ok then "ok   " else "FAIL ") .. name .. (if detail then " — " .. tostring(detail) else ""))
end
local function sleep(s)
	local t = os.clock() + math.min(s, 3)
	repeat task.wait() until os.clock() >= t or os.clock() > deadlineAll
end
local function counters(name, log)
	local c = { S = 0, C = 0, X = 0 }
	return c, {
		Started = function() c.S += 1; if log then table.insert(log, name .. ":S") end end,
		Completed = function() c.C += 1; if log then table.insert(log, name .. ":C") end end,
		Cancelled = function() c.X += 1; if log then table.insert(log, name .. ":X") end end,
	}
end
local function tw(value, time, cbs, extra)
	local o = { Value = value, Time = time, Style = Enum.EasingStyle.Linear }
	for k, v in cbs or {} do o[k] = v end
	for k, v in extra or {} do o[k] = v end
	return q.Tween(o)
end
local function frame(src)
	local f = q.Elem "Frame" { BackgroundTransparency = src }
	f.Parent = gui
	return f
end
local PROP = "BackgroundTransparency"

check("version", q.Version == "4.0.0", q.Version)

do -- S1 natural finish, then a replacement after it
	local log = {}
	local src = q.Source(0)
	local f = frame(src)
	local a, cb = counters("a", log)
	src:Set(tw(0.5, 0.1, cb))
	sleep(0.35)
	check("S1 natural: Started 1, Completed 1, Cancelled 0", a.S == 1 and a.C == 1 and a.X == 0, table.concat(log, ","))
	check("S1 value at target", math.abs(f[PROP] - 0.5) < 1e-3, f[PROP])
	src:Set(0.25)
	sleep(0.05)
	check("S1 replacing a finished tween fires nothing more", a.C == 1 and a.X == 0)
end

do -- S2 replacement while running: old Cancelled, then new Started, new Completed later
	local log = {}
	local src = q.Source(0)
	local f = frame(src)
	local a, ca = counters("a", log)
	local b, cb = counters("b", log)
	src:Set(tw(1, 1, ca))
	sleep(0.05)
	src:Set(tw(0.2, 0.1, cb))
	check("S2 sync order a:S,a:X,b:S", table.concat(log, ",") == "a:S,a:X,b:S", table.concat(log, ","))
	sleep(0.35)
	check("S2 old never Completed, new Completed once", a.C == 0 and a.X == 1 and b.C == 1 and b.X == 0, table.concat(log, ","))
	check("S2 value at new target", math.abs(f[PROP] - 0.2) < 1e-3, f[PROP])
end

do -- S3/S4 teardown while running and after finish
	local src = q.Source(0)
	local f = frame(src)
	local a, ca = counters("a")
	src:Set(tw(1, 1, ca))
	sleep(0.05)
	q.Dispatch.retractFrom(f, PROP, 1)
	check("S3 teardown while running: Cancelled once", a.X == 1 and a.C == 0, `X={a.X} C={a.C}`)
	sleep(0.15)
	check("S3 no late Completed", a.C == 0 and a.X == 1)
	local src2 = q.Source(0)
	local f2 = frame(src2)
	local b, cb = counters("b")
	src2:Set(tw(1, 0.1, cb))
	sleep(0.35)
	q.Dispatch.retractFrom(f2, PROP, 1)
	check("S4 teardown after finish: nothing more", b.C == 1 and b.X == 0, `X={b.X} C={b.C}`)
end

do -- S5 exactly one of Completed/Cancelled when replaced right around the end, from Heartbeat
	local N = 40
	local rows = {}
	local src, frames = {}, {}
	for i = 1, N do
		src[i] = q.Source(0)
		frames[i] = frame(src[i])
		local c, cb = counters("x")
		rows[i] = c
		src[i]:Set(tw(1, 0.1, cb))
	end
	local t0 = os.clock()
	local done = 0
	local atTargetCancelled = 0
	local replacedAtTarget = 0
	local conn = RunService.Heartbeat:Connect(function()
		local dt = os.clock() - t0
		for i = 1, N do
			local due = 0.07 + (i - 1) * 0.0015
			if src[i] and dt >= due then
				local atTarget = frames[i][PROP] == 1
				local beforeC = rows[i].C
				if atTarget then replacedAtTarget += 1 end
				src[i]:Set(0.5)
				if atTarget and beforeC == 0 and rows[i].X == 1 then atTargetCancelled += 1 end
				src[i] = nil
				done += 1
			end
		end
	end)
	repeat task.wait() until done == N or os.clock() - t0 > 2
	conn:Disconnect()
	sleep(0.3)
	local bad, c, x = 0, 0, 0
	for i = 1, N do
		c += rows[i].C
		x += rows[i].X
		if rows[i].C + rows[i].X ~= 1 then bad += 1 end
	end
	check("S5 around the end: exactly one of Completed/Cancelled", bad == 0, `Completed {c}, Cancelled {x}, bad {bad}, replaced {done}/{N}`)
	table.insert(out, `info S5 value already at target when replaced: {replacedAtTarget}; of those Cancelled with no Completed yet: {atTargetCancelled}`)
end

do -- S6 replacing siblings from inside the first notice of a frame
	local N = 6
	local rows, src = {}, {}
	local fired = false
	local replaced = 0
	for i = 1, N do
		src[i] = q.Source(0)
		frame(src[i])
	end
	for i = 1, N do
		local c = { S = 0, C = 0, X = 0 }
		rows[i] = c
		src[i]:Set(tw(1, 0.1, {
			Completed = function()
				c.C += 1
				if not fired then
					fired = true
					for j = 1, N do
						if j ~= i then src[j]:Set(0.5); replaced += 1 end
					end
				end
			end,
			Cancelled = function() c.X += 1 end,
		}))
	end
	sleep(0.4)
	local bad, cc, xx = 0, 0, 0
	for i = 1, N do
		cc += rows[i].C
		xx += rows[i].X
		if rows[i].C + rows[i].X ~= 1 then bad += 1 end
	end
	check("S6 from inside a sibling notice: exactly one each", fired and bad == 0, `Completed {cc}, Cancelled {xx}, replaced {replaced}`)
end

do -- S7 no-callback finished tween replaced: the extra Cancel must not move the value
	local src = q.Source(0)
	local f = frame(src)
	src:Set(tw(0.5, 0.1))
	sleep(0.3)
	src:Set(tw(1, 1))
	check("S7 value unmoved right after replacing a finished no-callback tween", f[PROP] == 0.5, f[PROP])
	sleep(0.05)
	check("S7 next tween continues from the old target", f[PROP] >= 0.5 and f[PROP] < 0.7, f[PROP])
end

do -- S8 Reverses finished: value back at start; replacing keeps it there
	local src = q.Source(0)
	local f = frame(src)
	local a, ca = counters("a")
	src:Set(tw(1, 0.1, ca, { Reverses = true }))
	sleep(0.45)
	check("S8 Reverses: Completed once, value at start", a.C == 1 and a.X == 0 and f[PROP] == 0, `C={a.C} X={a.X} v={f[PROP]}`)
	src:Set(tw(0.5, 1))
	check("S8 replacing keeps the value", f[PROP] == 0, f[PROP])
end

do -- S9 Override Finish while running: old target first, old gets Cancelled
	local src = q.Source(0)
	local f = frame(src)
	local a, ca = counters("a")
	src:Set(tw(1, 1, ca))
	sleep(0.05)
	src:Set(tw(0.5, 1, nil, { Override = "Finish" }))
	check("S9 Finish snaps to the old target, old Cancelled", f[PROP] == 1 and a.X == 1 and a.C == 0, `v={f[PROP]} X={a.X} C={a.C}`)
end

do -- S10 chaining from Completed
	local src = q.Source(0)
	local f = frame(src)
	local b, cb = counters("b")
	src:Set(tw(0.5, 0.1, { Completed = function() src:Set(tw(1, 0.1, cb)) end }))
	sleep(0.5)
	check("S10 chain from Completed runs to the end", b.S == 1 and b.C == 1 and b.X == 0 and math.abs(f[PROP] - 1) < 1e-3, `v={f[PROP]}`)
end

do -- S11 destroyed while running: no callbacks at all
	local src = q.Source(0)
	local f = frame(src)
	local a, ca = counters("a")
	src:Set(tw(1, 0.1, ca))
	sleep(0.03)
	q.dispose(f)
	sleep(0.3)
	check("S11 destroyed while running: no Completed, no Cancelled", a.C == 0 and a.X == 0, `C={a.C} X={a.X}`)
end

gui:Destroy()
table.insert(out, `fails {fails}, elapsed {string.format("%.1f", 20 - (deadlineAll - os.clock()))}s`)
return table.concat(out, "\n")
