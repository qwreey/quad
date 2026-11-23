--!nonstrict
-- Per-instance attribution run (Studio Play client, pasted into MCP execute_luau after probe.luau's round, 2026-10-22):
-- N = 2000 elements per variant, Lua heap after a GC churn (see probe.luau header) and build time per instance.
local RS = game.ReplicatedStorage
local function churn()
	local low = collectgarbage("count")
	for round = 1, 40 do
		for _ = 1, 2000 do local t = table.create(512, 0) end
		if round % 4 == 0 then low = math.min(low, collectgarbage("count")); task.wait() end
	end
	return low
end
local kit = RS.kits["roblox-devui"]
local Quad = require(kit.luau_packages.quad_base)
local QuadRoblox = require(kit.roblox_packages.quad_roblox).QuadRoblox
local N = 2000
local out = {}
local function run(name, make)
	local q = Quad.NewModule():UseProvider(QuadRoblox)
	local base = churn()
	local t0 = os.clock()
	local items = table.create(N)
	for i = 1, N do items[i] = make(q, i) end
	local gui = q.Elem "ScreenGui" { ResetOnSpawn = false, q.Slot(items) }
	local build = os.clock() - t0
	gui.Parent = game.Players.LocalPlayer.PlayerGui
	items = nil
	local live = churn() - base
	q.dispose(gui)
	table.insert(out, string.format("%-22s %6.2f KB/inst  build %5.1f us/inst", name, live / N, build / N * 1e6))
end
do -- raw engine baseline (a plain Instance cannot go into q.Slot — Quad0241)
	local base = churn()
	local t0 = os.clock()
	local gui = Instance.new("ScreenGui")
	for i = 1, N do local f = Instance.new("Frame"); f.Size = UDim2.fromOffset(8, 8); f.Parent = gui end
	local build = os.clock() - t0
	gui.Parent = game.Players.LocalPlayer.PlayerGui
	local live = churn() - base
	gui:Destroy()
	table.insert(out, string.format("%-22s %6.2f KB/inst  build %5.1f us/inst", "raw Instance.new", live / N, build / N * 1e6))
end
run("Elem, no props", function(q, i) return q.Elem "Frame" {} end)
run("Elem, 4 static props", function(q, i) return q.Elem "Frame" { Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(i, 0), BorderSizePixel = 0, BackgroundTransparency = 0.5 } end)
local shared
run("Elem, 1 bound prop", function(q, i) shared = shared or q.Source(0.5); return q.Elem "Frame" { BackgroundTransparency = shared } end)
shared = nil
run("Elem, 4 bound props", function(q, i)
	shared = shared or { q.Source(UDim2.fromOffset(8, 8)), q.Source(UDim2.new()), q.Source(0), q.Source(0.5) }
	return q.Elem "Frame" { Size = shared[1], Position = shared[2], BorderSizePixel = shared[3], BackgroundTransparency = shared[4] }
end)
shared = nil
run("Elem + child Elem", function(q, i) return q.Elem "Frame" { q.Elem "Frame" {} } end)
return table.concat(out, "\n")
