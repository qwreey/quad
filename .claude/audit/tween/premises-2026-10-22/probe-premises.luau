--!nonstrict
-- Engine Tween premises (release-4.0.0-plan unit 2, Studio Play client via MCP execute_luau, 2026-10-22). Engine only.
-- A: does Play write synchronously?  B: can Play / Cancel / Create throw?  C: is an error in one Completed connection
-- isolated?  D: same-frame notice order and the deferred-notice window seen from a frame signal.
local TS = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local pg = game.Players.LocalPlayer:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui"); gui.Name = "tween_probe"; gui.Parent = pg
local out = {}
local function log(s) table.insert(out, s) end
local function frame(x) local f = Instance.new("Frame"); f.Size = UDim2.fromOffset(10, 10); f.Position = UDim2.fromOffset(x or 0, 0); f.Parent = gui; return f end
local info = TweenInfo.new(0.2, Enum.EasingStyle.Linear)
do
	local f = frame(0)
	local t = TS:Create(f, info, { Position = UDim2.fromOffset(100, 0) })
	t:Play()
	log("A sync after Play: X=" .. f.Position.X.Offset .. " state=" .. tostring(t.PlaybackState))
	RunService.Heartbeat:Wait()
	log("A after 1 Heartbeat: X=" .. string.format("%.2f", f.Position.X.Offset))
	t:Cancel()
end
local function try(name, fn)
	local ok, err = pcall(fn)
	log("B " .. name .. ": " .. (ok and "ok" or ("THROWS " .. tostring(err))))
end
do
	local f = frame(0)
	local t = TS:Create(f, info, { Position = UDim2.fromOffset(50, 0) })
	f:Destroy()
	try("Play on destroyed instance", function() t:Play() end)
	try("Cancel on destroyed instance", function() t:Cancel() end)
	local f2 = frame(0)
	local t2 = TS:Create(f2, info, { Position = UDim2.fromOffset(50, 0) })
	t2:Play()
	try("Play twice", function() t2:Play() end)
	t2:Cancel()
	try("Cancel twice", function() t2:Cancel() end)
	local f3 = frame(0)
	local t3 = TS:Create(f3, info, { Position = UDim2.fromOffset(50, 0) })
	f3.Parent = nil
	try("Play on parent-less instance", function() t3:Play() end)
	t3:Cancel()
	try("Create with wrong value type", function() TS:Create(frame(0), info, { Position = 5 }) end)
	try("Create on non-tweenable prop", function() TS:Create(frame(0), info, { Name = "x" }) end)
	local f4 = frame(0)
	local t4 = TS:Create(f4, info, { Position = UDim2.fromOffset(50, 0) })
	t4:Destroy()
	try("Play on destroyed Tween object", function() t4:Play() end)
end
do
	local f = frame(0)
	local t = TS:Create(f, TweenInfo.new(0.05), { Position = UDim2.fromOffset(20, 0) })
	local seen = {}
	t.Completed:Connect(function() table.insert(seen, "first"); error("boom in first (tween probe, expected)") end)
	t.Completed:Connect(function() table.insert(seen, "second") end)
	t:Play()
	local t0 = os.clock()
	repeat task.wait() until #seen >= 2 or os.clock() - t0 > 2
	log("C handlers ran: " .. table.concat(seen, ","))
end
do
	local order = {}
	local tws = {}
	for i = 1, 6 do
		local t = TS:Create(frame(i * 12), TweenInfo.new(0.1, Enum.EasingStyle.Linear), { Position = UDim2.fromOffset(i * 12, 30) })
		t.Completed:Connect(function(st) table.insert(order, i .. ":" .. st.Name) end)
		tws[i] = t
	end
	for i = 6, 1, -1 do tws[i]:Play() end
	local window = 0
	local t0 = os.clock()
	repeat
		RunService.Heartbeat:Wait()
		if tws[1].PlaybackState == Enum.PlaybackState.Completed and #order == 0 then window += 1 end
	until #order >= 6 or os.clock() - t0 > 2
	log("D notice order (played 6..1): " .. table.concat(order, " "))
	log("D Heartbeats in the Completed-but-not-notified window: " .. window)
end
gui:Destroy()
return table.concat(out, "\n")
