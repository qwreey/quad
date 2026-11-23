--!nonstrict
-- The deferred-notice window (`H-581`) seen from user code (2026-10-22): from inside the first sibling notice of a frame,
-- and from every frame signal (PreRender .. Heartbeat, RenderStepped). Engine only.
local TS = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local pg = game.Players.LocalPlayer:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui"); gui.Name = "tween_probe2"; gui.Parent = pg
local out = {}
local tws, notified = {}, {}
for i = 1, 6 do
	local f = Instance.new("Frame"); f.Size = UDim2.fromOffset(10, 10); f.Parent = gui
	tws[i] = TS:Create(f, TweenInfo.new(0.1, Enum.EasingStyle.Linear), { Position = UDim2.fromOffset(i * 12, 30) })
end
for i = 1, 6 do
	tws[i].Completed:Connect(function()
		notified[i] = true
		if i == 1 then
			local w = {}
			for j = 2, 6 do
				table.insert(w, j .. "=" .. tws[j].PlaybackState.Name .. (notified[j] and "(notified)" or "(pending)"))
			end
			table.insert(out, "inside notice 1: " .. table.concat(w, " "))
		end
	end)
end
for i = 1, 6 do tws[i]:Play() end
local t0 = os.clock()
repeat task.wait() until (notified[6] and notified[1]) or os.clock() - t0 > 2
local f = Instance.new("Frame"); f.Parent = gui
local t = TS:Create(f, TweenInfo.new(0.1, Enum.EasingStyle.Linear), { Position = UDim2.fromOffset(50, 0) })
local got, sawWindow = false, 0
t.Completed:Connect(function() got = true end)
local conns = {}
for _, sig in { RunService.PreRender, RunService.PreAnimation, RunService.PreSimulation, RunService.PostSimulation, RunService.Heartbeat, RunService.RenderStepped } do
	table.insert(conns, sig:Connect(function()
		if t.PlaybackState == Enum.PlaybackState.Completed and not got then sawWindow += 1 end
	end))
end
t:Play()
t0 = os.clock()
repeat task.wait() until got or os.clock() - t0 > 2
for _, c in conns do c:Disconnect() end
table.insert(out, "frame-signal callbacks that saw Completed-but-not-notified: " .. sawWindow)
gui:Destroy()
return table.concat(out, "\n")
