--!strict
-- Window OnOutsidePress / ConsumeOutsidePress (Window/Manager.luau header "OUTSIDE PRESS"): which presses are outside,
-- the sheet right under the focused window, one press eaten, its release, the right button, the rectangle fallback.
local H = require("./support/harness")
local q = H.attach(require("./support/Quad"))
q.debug = true
local DevuiM = require("../src")
local Devui = DevuiM(q)
local CompositorM = require("../src/Window/Compositor")
local Compositor = CompositorM(q)
local PopupHits = require("../src/PopupHits")

local UIS = H.UserInputService
local M1 = Enum.UserInputType.MouseButton1
local M2 = Enum.UserInputType.MouseButton2

local function mouse(t: Enum.UserInputType, x: number, y: number, state: Enum.UserInputState?): any
	return H.input({ UserInputType = t, Position = Vector3.new(x, y, 0), UserInputState = state })
end
local function press(x: number, y: number)
	UIS.InputBegan:Fire(mouse(M1, x, y), true)
end
local function release(x: number, y: number)
	UIS.InputEnded:Fire(mouse(M1, x, y, Enum.UserInputState.End), false)
end
local function part(win: Instance, name: string): any
	for _, p: any in Compositor.partsOf(win) do
		if p.Name == name then
			return p
		end
	end
	return nil
end
-- the mock has no layout engine: the frame, the grip and the surface get the rectangle they would have
local function place(win: Instance, x: number, y: number, w: number, h: number)
	H.setAbs(part(win, "WindowDecoration"), x, y, w, h)
	H.setAbs(win, x, y + 19, w, h - 19)
	local grip = part(win, "WindowResizeGrip")
	if grip ~= nil then
		H.setAbs(grip, x + w - 15, y + h - 15, 15, 15)
	end
end
local function sheetIn(container: Instance): any
	local sheet = container:FindFirstChild("WindowOutsideCatcher")
	if sheet ~= nil then
		H.setAbs(sheet, -2000, -2000, 6000, 6000)
	end
	return sheet
end
-- the top of a window's chunk (the drop preview, shown only while dragging, sits one above it by design)
local function maxZ(win: Instance): number
	local z = (win :: any).ZIndex
	for _, p: any in Compositor.partsOf(win) do
		if p.Name ~= "WindowDockPreview" then
			z = math.max(z, p.ZIndex)
		end
	end
	return z
end
local function minZ(win: Instance): number
	local z = (win :: any).ZIndex
	for _, p: any in Compositor.partsOf(win) do
		z = math.min(z, p.ZIndex)
	end
	return z
end

-- A at (0, 0) 300 x 200 and B at (400, 0) 300 x 200 in a ScreenGui of a PlayerGui stand-in
local function pairIn(gui: Instance, propsA: { [string]: any }): (any, any, any, any, any)
	local m = Devui.WindowManager.new()
	local fa, fb = q.Source(false), q.Source(false)
	local all: { [string]: any } = { Title = "A", Manager = m, Focused = fa }
	for k, v in propsA do
		all[k] = v
	end
	local b = Devui.Window({ Title = "B", Manager = m, Focused = fb })
	local a = Devui.Window(all :: any)
	b.Parent = gui
	a.Parent = gui
	place(a, 0, 0, 300, 200)
	place(b, 400, 0, 300, 200)
	return a, b, fa, fb, m
end

H.section("OnOutsidePress: a press outside the focused window calls it; the press goes on as before", function()
	local pg = H.playerGui()
	local gui = Instance.new("ScreenGui")
	gui.Parent = pg
	local calls = 0
	local a, b, fa, fb = pairIn(gui, {
		OnOutsidePress = function()
			calls += 1
		end,
	})
	press(100, 100)
	assert(fa:Get() and calls == 0, "a press on A focuses it, not outside")
	press(150, 5)
	assert(calls == 0, "its title bar is inside")
	press(350, 100)
	assert(calls == 1 and fa:Get(), "an empty spot: outside, the focus stays (nothing took the press)")
	press(500, 100)
	assert(calls == 2 and fb:Get() and not fa:Get(), "B: outside, and B takes the press and the focus")
	press(350, 100)
	assert(calls == 2, "A without the focus hears nothing")
	assert(gui:FindFirstChild("WindowOutsideCatcher") == nil, "no sheet without ConsumeOutsidePress")

	-- an open popup's part is inside (a list the window opened); another ScreenGui's button is outside
	press(100, 100)
	local popup = Instance.new("TextButton")
	popup.ZIndex = 1000
	popup.Parent = gui
	H.setAbs(popup, 50, 50, 100, 100)
	local record = { Area = popup :: GuiObject }
	PopupHits.add(record)
	press(120, 120)
	assert(calls == 2 and fa:Get(), "a popup press is not outside")
	PopupHits.remove(record)
	popup.Parent = nil
	local hud = Instance.new("ScreenGui")
	hud.DisplayOrder = 5
	hud.Parent = pg
	local button = Instance.new("TextButton")
	button.Parent = hud
	H.setAbs(button, 330, 150, 40, 40)
	press(340, 160)
	assert(calls == 3 and fa:Get(), "another ScreenGui's button is outside (the focus stays)")
	q.dispose(a)
	q.dispose(b)
	gui:Destroy()
	hud:Destroy()
	H.assertNoDebugOutput("outside")
end)

H.section(
	"ConsumeOutsidePress: a sheet right under the focused window eats one outside press, then the focus goes",
	function()
		local pg = H.playerGui()
		local gui = Instance.new("ScreenGui")
		gui.Parent = pg
		local calls = 0
		local a, b, fa, fb, m = pairIn(gui, {
			ConsumeOutsidePress = true,
			OnOutsidePress = function()
				calls += 1
			end,
		})
		assert(sheetIn(gui) == nil, "no sheet before A has the focus")
		press(100, 100)
		local sheet = sheetIn(gui)
		assert(fa:Get() and sheet ~= nil and sheet.Parent == gui, "focused: the sheet is laid in A's container")
		assert(sheet.ZIndex > maxZ(b) and sheet.ZIndex < minZ(a), `between B and A ({sheet.ZIndex})`)
		press(150, 100)
		assert(calls == 0 and sheet.Parent == gui, "a press on A keeps it")

		-- the eaten press: B is neither raised nor focused, A's focus goes, the sheet waits for the release
		local zb = (b :: any).ZIndex
		press(500, 100)
		assert(calls == 1, "outside")
		assert(not fb:Get() and not fa:Get() and m.Focused:Get() == 0, "nothing focused")
		assert(sheet.Parent == gui, "held until the press ends")
		release(500, 100)
		assert(sheet.Parent == nil, "released: lifted")
		assert(maxZ(a) == 3 * 2 and (b :: any).ZIndex <= zb, `the ranks close up again ({maxZ(a)})`)
		press(500, 100)
		assert(calls == 1 and fb:Get(), "the next press goes through")

		-- the right button on the sheet is eaten too, so it is the outside press
		press(100, 100)
		sheet = sheetIn(gui)
		assert(sheet ~= nil and sheet.Parent == gui)
		H.fire(sheet, "InputBegan", mouse(M2, 500, 100))
		assert(calls == 2 and m.Focused:Get() == 0, "a right press on the sheet")
		UIS.InputEnded:Fire(mouse(M2, 500, 100, Enum.UserInputState.End), false)
		assert(sheet.Parent == nil)

		-- a press held past RELEASE_WAIT (5 s) lets the sheet go anyway
		press(100, 100)
		assert(sheetIn(gui) ~= nil)
		press(500, 100)
		assert(calls == 3 and sheet.Parent == gui)
		H.advance(6)
		assert(sheet.Parent == nil, "the release never came: lifted after the wait")
		q.dispose(a)
		q.dispose(b)
		gui:Destroy()
		H.assertNoDebugOutput("consume")
	end
)

H.section("ConsumeOutsidePress: closing the window lifts the sheet; a newer window on top is above it", function()
	local pg = H.playerGui()
	local gui = Instance.new("ScreenGui")
	gui.Parent = pg
	local open = q.Source(true)
	local a, b, fa, _fb, m = pairIn(gui, { ConsumeOutsidePress = true, Open = open })
	press(100, 100)
	assert(fa:Get() and sheetIn(gui) ~= nil)
	open:Set(false)
	assert(sheetIn(gui) == nil, "closed: lifted")
	open:Set(true)
	local sheet = sheetIn(gui)
	assert(fa:Get() and sheet ~= nil, "opened again with the focus: laid again")
	local c = Devui.Window({ Title = "C", Manager = m })
	c.Parent = gui
	assert(minZ(c) > maxZ(a) and minZ(c) > sheet.ZIndex, "a window registered later is on top of the sheet too")
	q.dispose(c)
	q.dispose(a)
	q.dispose(b)
	gui:Destroy()
	H.assertNoDebugOutput("close")
end)

H.section("ConsumeOutsidePress without a PlayerGui (a story host): the rectangles judge, the sheet covers", function()
	local gui = Instance.new("ScreenGui")
	gui.Parent = Instance.new("Folder")
	local calls = 0
	local a, b, fa, fb, m = pairIn(gui, {
		ConsumeOutsidePress = true,
		OnOutsidePress = function()
			calls += 1
		end,
	})
	press(100, 100)
	assert(fa:Get() and sheetIn(gui) ~= nil)
	press(500, 100)
	assert(calls == 1 and not fb:Get() and m.Focused:Get() == 0, "B under the sheet: eaten")
	release(500, 100)
	press(500, 100)
	assert(fb:Get(), "then B")
	q.dispose(a)
	q.dispose(b)
	gui:Destroy()
	H.assertNoDebugOutput("rects")
end)

H.section("OnOutsidePress must be a function", function()
	local ok, e = pcall(function()
		Devui.Window({ Title = "x", OnOutsidePress = 1 :: any })
	end)
	assert(not ok and string.find(tostring(e), "OnOutsidePress must be a function", 1, true), tostring(e))
end)

H.done()
