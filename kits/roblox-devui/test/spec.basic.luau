--!strict
local H = require("./support/harness")
local q = H.attach(require("./support/Quad"))
q.debug = true
local DevuiM = require("../src")
local Devui = DevuiM(q)
local Style = Devui.Style
local Kids = Devui.Kids

local function nameOf(inst: any): string
	return inst.Name
end

H.section("Text family binds style tokens and State text", function()
	local msg = q.Source("hello")
	local t = Devui.Text({ Text = msg })
	assert(t.Text == "hello" and t.TextColor3 == Color3.fromRGB(255, 255, 255))
	assert(t.TextSize == 13 and t.BackgroundTransparency == 1)
	msg:Set("bye")
	assert(t.Text == "bye", "State text follows")

	local w = Devui.TextWrapped({ Text = "long" })
	assert(w.TextWrapped == true and w.Size == UDim2.new(1, 0, 0, 0))

	local color = q.Source(Color3.new(1, 0, 0))
	local c = Devui.TextColored({ Text = "red", Color = color })
	assert(c.TextColor3 == Color3.new(1, 0, 0))
	color:Set(Color3.new(0, 1, 0))
	assert(c.TextColor3 == Color3.new(0, 1, 0))

	local d = Devui.TextDisabled({ Text = "dim" })
	assert(d.TextColor3 == Color3.fromRGB(128, 128, 128))

	local l = Devui.LabelText({ Label = "Name", Text = "Value" })
	local kids = l:GetChildren()
	local labels = H.findAll(l, function(i)
		return i.Name == "Text"
	end)
	assert(
		#labels == 2 and (labels[1] :: any).Text == "Value" and (labels[2] :: any).Text == "Name",
		"value then label"
	)
	assert(#kids >= 3)

	for _, i in { t, w, c, d, l } do
		q.dispose(i)
	end
	H.assertNoDebugOutput("text")
end)

H.section("Theme switch repaints text live", function()
	local s = Style.new()
	local t = Devui.Text({ Text = "x", Style = s })
	assert(t.TextColor3 == Color3.fromRGB(255, 255, 255))
	s:SetScheme("Light")
	assert(t.TextColor3 == Color3.fromRGB(0, 0, 0))
	s:SetDensity("Clear")
	assert(t.TextSize == 15)
	q.dispose(t)
	H.assertNoDebugOutput("theme")
end)

H.section("Button: click, hover/pressed colours, theme", function()
	local clicks = 0
	local s = Style.new()
	local b = Devui.Button({
		Text = "Go",
		Style = s,
		OnClick = function()
			clicks += 1
		end,
	})
	assert(b.Text == "Go" and b.AutoButtonColor == false)
	assert(b.BackgroundColor3 == Color3.fromRGB(66, 150, 250) and b.BackgroundTransparency == 0.6, "idle")
	H.fire(b, "Activated", H.input({}), 1)
	assert(clicks == 1)
	H.fire(b, "MouseEnter", 1, 1)
	assert(b.BackgroundTransparency == 0, "hover")
	H.fire(b, "InputBegan", H.input({}))
	assert(b.BackgroundColor3 == Color3.fromRGB(15, 135, 250), "pressed")
	H.fire(b, "InputEnded", H.input({ UserInputState = Enum.UserInputState.End }))
	assert(b.BackgroundColor3 == Color3.fromRGB(66, 150, 250) and b.BackgroundTransparency == 0, "back to hover")
	H.fire(b, "MouseLeave")
	assert(b.BackgroundTransparency == 0.6)

	local sb = Devui.SmallButton({ Text = "s", Style = s })
	local pad = H.find(sb, "UIPadding") or H.findAll(sb, function(i: any)
		return i.ClassName == "UIPadding"
	end)[1]
	assert(pad ~= nil and (pad :: any).PaddingTop == UDim.new(0, 0), "small button: no vertical padding")

	local fixed = Devui.Button({ Text = "f", Size = UDim2.fromOffset(80, 20), Style = s })
	assert(fixed.Size == UDim2.fromOffset(80, 20) and fixed.AutomaticSize == Enum.AutomaticSize.None)
	s:SetDensity("Clear")
	local stroke = H.findAll(b, function(i: any)
		return i.ClassName == "UIStroke"
	end)[1] :: any
	assert(stroke.Thickness == 1, "density switch reaches the stroke")
	for _, i in { b, sb, fixed } do
		q.dispose(i)
	end
	H.assertNoDebugOutput("button")
end)

H.section("Button Toggled: the pressed look while on, follows a State; hover still works; never written", function()
	local s = Style.new()
	local on = q.Source(false)
	local b = Devui.Button({ Text = "chip", Style = s, Toggled = on })
	assert(b.BackgroundColor3 == Color3.fromRGB(66, 150, 250) and b.BackgroundTransparency == 0.6, "off: resting")
	on:Set(true)
	assert(b.BackgroundColor3 == Color3.fromRGB(15, 135, 250), "on: the ButtonActive look")
	H.fire(b, "MouseEnter", 1, 1)
	H.fire(b, "MouseLeave")
	assert(b.BackgroundColor3 == Color3.fromRGB(15, 135, 250), "hover in and out keeps the on look")
	H.fire(b, "Activated", H.input({}), 1)
	assert(on:Get() == true, "the button never writes Toggled")
	on:Set(false)
	assert(b.BackgroundColor3 == Color3.fromRGB(66, 150, 250))
	local fixed = Devui.Button({ Text = "c", Style = s, Toggled = true })
	assert(fixed.BackgroundColor3 == Color3.fromRGB(15, 135, 250), "a plain true")
	q.dispose(b)
	q.dispose(fixed)
	H.assertNoDebugOutput("toggled")
end)

H.section("Layout containers take Slot children", function()
	local a, b = Devui.Text({ Text = "a" }), Devui.Text({ Text = "b" })
	local row = Devui.SameLine({ Children = Kids(a, b) })
	assert(a.Parent == row and b.Parent == row)
	local layout = H.findAll(row, function(i: any)
		return i.ClassName == "UIListLayout"
	end)[1] :: any
	assert(layout.FillDirection == Enum.FillDirection.Horizontal and layout.Padding == UDim.new(0, 8))

	local explicit = Devui.SameLine({ Spacing = 3 })
	local l2 = H.findAll(explicit, function(i: any)
		return i.ClassName == "UIListLayout"
	end)[1] :: any
	assert(l2.Padding == UDim.new(0, 3))

	local c3 = Devui.Text({ Text = "c" })
	local group = Devui.Group({ Children = Kids(c3) })
	assert(c3.Parent == group and nameOf(group) == "Group")
	local gl = H.findAll(group, function(i: any)
		return i.ClassName == "UIListLayout"
	end)[1] :: any
	assert(gl.FillDirection == Enum.FillDirection.Vertical and gl.Padding == UDim.new(0, 4))

	local e = Devui.Text({ Text = "e" })
	local indent = Devui.Indent({ Children = Kids(e) })
	local ip = H.findAll(indent, function(i: any)
		return i.ClassName == "UIPadding"
	end)[1] :: any
	assert(ip.PaddingLeft == UDim.new(0, 21))
	local sty = Style.new()
	local ind2 = Devui.Indent({ Style = sty })
	local ip2 = H.findAll(ind2, function(i: any)
		return i.ClassName == "UIPadding"
	end)[1] :: any
	sty:SetDensity("Clear")
	assert(ip2.PaddingLeft == UDim.new(0, 25), "indent follows density")

	local sep = Devui.Separator({})
	assert(sep.Size == UDim2.new(1, 0, 0, 1) and sep.BackgroundColor3 == Color3.fromRGB(110, 110, 128))
	-- under a parent that sizes its width to its children (a menu panel): 0 wide, stretched to the widest sibling
	local panel = q.Elem "Frame"({ AutomaticSize = Enum.AutomaticSize.XY })
	sep.Parent = panel
	H.fire(sep, "AncestryChanged", sep, panel) -- (the mock fires none)
	assert(sep.Size == UDim2.new(0, 0, 0, 1), `stretched under an auto-width parent ({sep.Size})`)
	local fixed = q.Elem "Frame"({ AutomaticSize = Enum.AutomaticSize.Y })
	sep.Parent = fixed
	H.fire(sep, "AncestryChanged", sep, fixed)
	assert(sep.Size == UDim2.new(1, 0, 0, 1), "the parent's width again")
	q.dispose(panel)
	q.dispose(fixed)
	local st = Devui.SeparatorText({ Text = "Section" })
	local order = {}
	for _, ch in st:GetChildren() do
		local c: any = ch
		if c.ClassName == "TextLabel" or c.ClassName == "Frame" then
			order[c.LayoutOrder] = c.Name
		end
	end
	assert(order[1] == "Left" and order[2] == "Text" and order[3] == "Right", "rule - text - rule")

	-- Slot children can be added later
	local dyn = q.Slot({} :: { Instance })
	local g2 = Devui.Group({ Children = dyn })
	local late = Devui.Text({ Text = "late" })
	dyn:Add(late)
	assert(late.Parent == g2)

	for _, i in { row, explicit, group, indent, ind2, sep, st, g2 } do
		q.dispose(i)
	end
	H.assertNoDebugOutput("layout")
end)

H.section(
	"Button Icon: icon only (square padding), icon + text (icon first), tinted and dimmed like the text",
	function()
		local only = Devui.Button({ Icon = "rbxassetid://1", OnClick = function() end })
		local icon = H.find(only, "Icon") :: any
		assert(
			only.Text == "" and icon ~= nil and icon.Image == "rbxassetid://1" and icon.Size == UDim2.fromOffset(15, 15),
			"an inner ImageLabel, a pixel bigger on every side than TextSize"
		)
		local pad = H.findAll(only, function(i: any)
			return i.ClassName == "UIPadding"
		end)[1] :: any
		assert(
			pad.PaddingLeft == UDim.new(0, 2)
				and pad.PaddingLeft == pad.PaddingTop
				and pad.PaddingRight == pad.PaddingBottom,
			"even padding (FramePadding.Y - 1): square, the frame height kept"
		)
		assert(
			H.find(Devui.Button({ Icon = "rbxassetid://1", Text = "x" }), "Icon").Size == UDim2.fromOffset(13, 13),
			"with text: TextSize"
		)
		assert(H.find(only, "Label") == nil)
		local on = q.Source(false)
		local both = Devui.Button({ Icon = q.Source("rbxassetid://2"), Text = "Copy", Disabled = on })
		local label = H.find(both, "Label") :: any
		local icon2 = H.find(both, "Icon") :: any
		assert(label.Text == "Copy" and icon2.LayoutOrder < label.LayoutOrder, "icon, then text")
		assert(
			icon2.ImageColor3 == label.TextColor3 and icon2.ImageTransparency == label.TextTransparency,
			"the text colour"
		)
		local before = icon2.ImageColor3
		on:Set(true)
		assert(
			icon2.ImageColor3 == label.TextColor3 and icon2.ImageColor3 ~= before,
			"dimmed together (the disabled text colour)"
		)
		local ok, e = pcall(function()
			Devui.Button({})
		end)
		assert(not ok and string.find(tostring(e), "give Text, Icon or both", 1, true) ~= nil, tostring(e))
		q.dispose(only)
		q.dispose(both)
		H.assertNoDebugOutput("button icon")
	end
)

H.section(
	"Button Disabled: no OnClick, resting colours under hover, dim text; LabelText Modifier targets the row Frame",
	function()
		local clicks = 0
		local off = q.Source(true)
		local b = Devui.Button({
			Text = "x",
			Disabled = off,
			OnClick = function()
				clicks += 1
			end,
		})
		local rest = b.BackgroundTransparency
		H.fire(b, "MouseEnter", 1, 1)
		assert(b.BackgroundTransparency == rest, "hover look suppressed")
		H.fire(b, "Activated", H.input({}), 1)
		assert(clicks == 0)
		assert(b.TextColor3 == Style.default.Color.TextDisabled:Get())
		off:Set(false)
		assert(b.BackgroundTransparency ~= rest, "enabled again: the live hover look shows")
		H.fire(b, "Activated", H.input({}), 1)
		assert(clicks == 1)
		q.dispose(b)

		local l = Devui.LabelText({ Label = "k", Text = "v", Modifier = q.Modifier "Frame"():Visible(false) })
		assert((l :: any).Visible == false and (l :: any).Name == "LabelText", "the Modifier lands on the row Frame")
		q.dispose(l)
		H.assertNoDebugOutput("button disabled")
	end
)

H.section("usage errors: `Devui.<Widget>: ` prefix, the caller's line is blamed at any depth", function()
	local QuadTypes = require("../luau_packages/quad_types")
	-- src/Util.luau mirrors quad-types' surface layer (the setup module hands out only `q`): pinned here
	assert(
		q.errorNamespace.getFuncLevel(Devui.Button) == QuadTypes.ERROR_LEVEL_SURFACE,
		"the exports are tagged at quad's public-surface layer"
	)
	-- each blame closure records its line just before the call it expects to raise; the helper reads it
	-- (a closure that skips the capture fails on line 0 instead of passing silently)
	local errLine = 0
	local function blame(label: string, fn: () -> (), want: string)
		local ok, err = pcall(fn)
		assert(not ok, label .. ": expected an error")
		H.mock.assertBlamesUser(err, "spec.basic", label, errLine)
		errLine = 0
		assert(string.find(tostring(err), want, 1, true) ~= nil, label .. ": " .. tostring(err))
	end
	blame("direct", function()
		errLine = (debug.info(1, "l") :: any) + 1
		Devui.MenuToggle({ Text = "x", Value = q.Source(false), Checked = q.Source(true) })
	end, "Devui.MenuToggle: give `Value`")
	-- the check sits in a helper one frame below `Style.new`
	blame("helper", function()
		errLine = (debug.info(1, "l") :: any) + 1
		Style.new({ Dark = { ButtonColour = Color3.new() } :: any })
	end, 'Devui.Style.new: Dark override "ButtonColour" must end in')
	-- a method of a built object (Style.new tags it) and a lazy token read (the metamethod is tagged)
	local style = Style.new()
	blame("method", function()
		errLine = (debug.info(1, "l") :: any) + 1
		style:SetScheme("Blue" :: any)
	end, 'Devui.Style:SetScheme: expected "Dark" or "Light"')
	blame("token", function()
		errLine = (debug.info(1, "l") :: any) + 1
		local _ = (style.Color :: any).Nope
	end, 'Devui.Style: unknown colour token "Nope"')
	-- quad's own error inside a widget: the widget is a library frame too, so the widget call is blamed
	blame("quad inside a widget", function()
		errLine = (debug.info(1, "l") :: any) + 1
		Devui.Button({ Text = "x", Modifier = 5 :: any })
	end, "Quad0076")
	-- the entry takes a QuadMarker: anything without the brand is refused at the caller's line
	-- Ref: H-973 round16
	blame("entry: not a q", function()
		errLine = (debug.info(1, "l") :: any) + 1
		DevuiM(5 :: any)
	end, "Devui: pass the game's q")
	blame("entry: a table that is not a q", function()
		errLine = (debug.info(1, "l") :: any) + 1
		DevuiM({ Version = "4.1.0" } :: any)
	end, "got table")
	H.assertNoDebugOutput("usage errors")
end)

H.done()
