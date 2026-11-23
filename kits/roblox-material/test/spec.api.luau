--!strict
-- Cross-component API conventions (src/init.luau "API CONVENTIONS"): controlled Checked form, `Hooks` on every host,
-- ONE handle shape for everything that is opened, `Label` / `Disabled` State / `OnChange` / `Selected` naming.
local H = require("./support/harness")
local Q = require("./support/Quad")
local q = H.attach(Q)
q.debug = true
local Frame = q.Elem "Frame"
local TextButton = q.Elem "TextButton"
local UtilM = require("../src/Util")
local Util = UtilM(q)
local OverlayM = require("../src/Overlay")
local Overlay = OverlayM(q)
local ButtonM = require("../src/Button")
local Button = ButtonM(q)
local IconButtonM = require("../src/Button/IconButton")
local IconButton = IconButtonM(q)
local FABM = require("../src/Button/FAB")
local FAB = FABM(q)
local SplitButtonM = require("../src/Button/Split")
local SplitButton = SplitButtonM(q)
local ButtonGroupM = require("../src/Button/Group")
local ButtonGroup = ButtonGroupM(q)
local CheckboxM = require("../src/Checkbox")
local Checkbox = CheckboxM(q)
local SwitchM = require("../src/Switch")
local Switch = SwitchM(q)
local RadioModuleM = require("../src/Radio")
local RadioModule = RadioModuleM(q)
local SliderM = require("../src/Slider")
local Slider = SliderM(q)
local RangeSliderM = require("../src/Slider/Range")
local RangeSlider = RangeSliderM(q)
local M2M = require("../src/M2")
local M2 = M2M(q)
local TextFieldM = require("../src/TextField")
local TextField = TextFieldM(q)
local SelectM = require("../src/Select")
local Select = SelectM(q)
local MenuM = require("../src/Menu")
local Menu = MenuM(q)
local CardM = require("../src/Card")
local Card = CardM(q)
local DividerM = require("../src/Divider")
local Divider = DividerM(q)
local ListModuleM = require("../src/List")
local ListModule = ListModuleM(q)
local DialogM = require("../src/Dialog")
local Dialog = DialogM(q)
local SnackbarM = require("../src/Snackbar")
local Snackbar = SnackbarM(q)
local TooltipM = require("../src/Tooltip")
local Tooltip = TooltipM(q)
local ChipM = require("../src/Chip")
local Chip = ChipM(q)
local TabsM = require("../src/Tabs")
local Tabs = TabsM(q)
local ProgressM = require("../src/Progress")
local Progress = ProgressM(q)
local DatePickerM = require("../src/DatePicker")
local DatePicker = DatePickerM(q)
local ColorPickerM = require("../src/ColorPicker")
local ColorPicker = ColorPickerM(q)
local TimePickerM = require("../src/TimePicker")
local TimePicker = TimePickerM(q)
local BottomSheetM = require("../src/BottomSheet")
local BottomSheet = BottomSheetM(q)
local SideSheetModuleM = require("../src/SideSheet")
local SideSheetModule = SideSheetModuleM(q)
local NavM = require("../src/NavigationDrawer")
local Nav = NavM(q)
local ShortNavigationBarM = require("../src/NavigationBar")
local ShortNavigationBar = ShortNavigationBarM(q)
local RailM = require("../src/NavigationRail")
local Rail = RailM(q)
local BadgeModuleM = require("../src/Badge")
local BadgeModule = BadgeModuleM(q)
local AppBarM = require("../src/AppBar")
local AppBar = AppBarM(q)
local ToolbarM = require("../src/Toolbar")
local Toolbar = ToolbarM(q)
local ScaffoldModuleM = require("../src/Scaffold")
local ScaffoldModule = ScaffoldModuleM(q)

local Calendar = DatePicker.Calendar

-- controlled Checked form -------------------------------------------------
H.section(
	"Checkbox / Switch `Checked`: displayed only, a click calls OnChange and writes nothing; Value + Checked errors",
	function()
		for _, which in { "Checkbox", "Switch" } do
			local make = function(props: any): any
				return if which == "Checkbox" then Checkbox(props) else Switch(props)
			end
			local owner = q.Source(false)
			local calls: { boolean } = {}
			local c = make({
				Checked = owner,
				OnChange = function(v: boolean)
					table.insert(calls, v)
				end,
			})
			H.fire(c, "Activated", H.input({}), 1)
			assert(#calls == 1 and calls[1] == true, which .. ": the click reports the NEW value")
			assert(owner:Get() == false, which .. ": nothing was written")
			H.finishTweens()
			local track = if which == "Checkbox" then H.find(c, "Box").BackgroundTransparency else c.BackgroundColor3
			-- the owner decides: write it, and the control follows
			owner:Set(true)
			H.advance(0.4) -- the Checkbox toggle motion swaps its look at the midpoint (Heartbeat)
			H.finishTweens()
			local trackOn = if which == "Checkbox" then H.find(c, "Box").BackgroundTransparency else c.BackgroundColor3
			assert(trackOn ~= track, which .. ": follows the State")
			H.fire(c, "Activated", H.input({}), 1)
			assert(calls[2] == false, which .. ": from true the next click reports false")
			assert(not pcall(make, { Value = q.Source(false), Checked = owner }), which .. ": both forms is an error")
			-- a State derived from something else (the Gallery's theme switch)
			local derived: Q.State<boolean> = owner:Compute(function(self)
				return not self:Get()
			end)
			local d = make({ Checked = derived })
			H.fire(d, "Activated", H.input({}), 1) -- no OnChange: harmless
			q.dispose(c)
			q.dispose(d)
		end
		H.assertNoDebugOutput("controlled")
	end
)

-- Hooks on every host -----------------------------------------------------
H.section("every host component takes `Hooks` (array-part values) and the hook sees the returned host", function()
	local checked = 0
	local function probe(name: string, build: (hooks: UtilM.Hooks) -> any)
		local seen: { any } = {}
		local hooks: UtilM.Hooks = {
			Util.preHook(function(inst: GuiObject)
				table.insert(seen, inst)
			end),
		}
		local host = build(hooks)
		assert(seen[1] == host, name .. ": Hooks reached the host (saw " .. #seen .. ")")
		checked += 1
		q.dispose(host)
	end
	local TODAY = Calendar.date(2026, 2, 10)
	probe("Button", function(h)
		return Button({ Label = "x", Hooks = h })
	end)
	probe("IconButton", function(h)
		return IconButton({ Icon = "rbxassetid://1", Hooks = h })
	end)
	probe("FAB", function(h)
		return FAB({ Icon = "rbxassetid://1", Hooks = h })
	end)
	probe("SplitButton", function(h)
		return SplitButton({ Label = "x", Hooks = h })
	end)
	probe("ButtonGroup", function(h)
		return ButtonGroup({
			Items = { { Key = "a", Label = "A" }, { Key = "b", Label = "B" } },
			Value = q.Source(nil :: string?),
			Hooks = h,
		})
	end)
	probe("Checkbox", function(h)
		return Checkbox({ Hooks = h })
	end)
	probe("Switch", function(h)
		return Switch({ Hooks = h })
	end)
	probe("Radio", function(h)
		return RadioModule.Radio<<string>>({ Value = q.Source("a") :: any, Option = "a", Hooks = h })
	end)
	probe("RadioGroup", function(h)
		return RadioModule.RadioGroup<<string>>({
			Value = q.Source("a") :: any,
			Options = { { Option = "a", Label = "A" } },
			Hooks = h,
		})
	end)
	probe("Slider", function(h)
		return Slider({ Hooks = h })
	end)
	probe("RangeSlider", function(h)
		return RangeSlider({ Hooks = h })
	end)
	probe("M2.Slider", function(h)
		return M2.Slider({ Hooks = h })
	end)
	probe("M2.RangeSlider", function(h)
		return M2.RangeSlider({ Hooks = h })
	end)
	probe("M2.Switch", function(h)
		return M2.Switch({ Hooks = h })
	end)
	probe("TextField", function(h)
		return TextField({ Label = "x", Hooks = h })
	end)
	probe("Select", function(h)
		return Select<<string>>({ Options = { "a" }, Value = q.Source(nil :: string?), Hooks = h })
	end)
	probe("Menu.Button", function(h)
		return Menu.Button({ Label = "m", Items = { "divider" }, Hooks = h })
	end)
	probe("Card", function(h)
		return Card({ Hooks = h })
	end)
	probe("Card (interactive)", function(h)
		return Card({ OnClick = function() end, Hooks = h })
	end)
	probe("Divider", function(h)
		return Divider({ Hooks = h })
	end)
	probe("Divider (inset)", function(h)
		return Divider({ Inset = "Start", Hooks = h })
	end)
	probe("List", function(h)
		return ListModule.List({ Hooks = h })
	end)
	probe("ListData", function(h)
		return ListModule.ListData<<number>>({
			Items = q.Source({ 1 }),
			Key = function(n: number)
				return n
			end,
			Render = function(item: Q.State<number>)
				return Frame {}
			end,
			Hooks = h,
		})
	end)
	probe("ListItem", function(h)
		return ListModule.ListItem({ Headline = "x", Hooks = h })
	end)
	probe("ListItem (interactive)", function(h)
		return ListModule.ListItem({ Headline = "x", OnClick = function() end, Hooks = h })
	end)
	probe("Chip.Assist", function(h)
		return Chip.Assist({ Label = "x", Hooks = h })
	end)
	probe("Chip.Filter", function(h)
		return Chip.Filter({ Label = "x", Selected = q.Source(false), Hooks = h })
	end)
	probe("Chip.Input", function(h)
		return Chip.Input({ Label = "x", Hooks = h })
	end)
	probe("Chip.Suggestion", function(h)
		return Chip.Suggestion({ Label = "x", Hooks = h })
	end)
	probe("ChipSet", function(h)
		return Chip.ChipSet<<number>>({
			Items = q.Source({ 1 }),
			Key = function(n: number)
				return n
			end,
			Render = function()
				return Frame {}
			end,
			Hooks = h,
		})
	end)
	probe("Tabs", function(h)
		return Tabs<<string>>({ Selected = q.Source("a"), Tabs = { { Key = "a", Label = "A" } }, Hooks = h })
	end)
	probe("LinearProgress", function(h)
		return Progress.LinearProgress({ Value = 0.5, Hooks = h })
	end)
	probe("LinearProgress (indeterminate)", function(h)
		return Progress.LinearProgress({ Hooks = h })
	end)
	probe("CircularProgress", function(h)
		return Progress.CircularProgress({ Value = 0.5, Hooks = h })
	end)
	probe("CircularProgress (indeterminate)", function(h)
		return Progress.CircularProgress({ Hooks = h })
	end)
	probe("LoadingIndicator", function(h)
		return Progress.LoadingIndicator({ Hooks = h })
	end)
	probe("WavyProgress", function(h)
		return Progress.WavyProgress({ Value = 0.5, Hooks = h })
	end)
	probe("DatePicker.Docked", function(h)
		return DatePicker.Docked({ Value = q.Source(nil :: DatePickerM.Date?), Today = TODAY, Hooks = h })
	end)
	probe("DatePicker.RangeDocked", function(h)
		return DatePicker.RangeDocked({
			Start = q.Source(nil :: DatePickerM.Date?),
			End = q.Source(nil :: DatePickerM.Date?),
			Today = TODAY,
			Hooks = h,
		})
	end)
	probe("ColorPicker.Panel", function(h)
		return ColorPicker.Panel({ Hooks = h })
	end)
	probe("Tooltip.Plain", function(h)
		return Tooltip.Plain({ Text = "t", Hooks = h })
	end)
	probe("TimePicker.Dial", function(h)
		return TimePicker.Dial({ Value = q.Source(TimePicker.Clock.time(9, 0)), Hooks = h })
	end)
	probe("TimePicker.Input", function(h)
		return TimePicker.Input({ Value = q.Source(TimePicker.Clock.time(9, 0)), Hooks = h })
	end)
	probe("BottomSheetScaffold", function(h)
		return BottomSheet.BottomSheetScaffold({ Hooks = h })
	end)
	probe("SideSheet", function(h)
		return SideSheetModule.SideSheet({ Hooks = h })
	end)
	probe("ModalNavigationDrawer", function(h)
		return Nav.ModalNavigationDrawer({ DrawerContent = Nav.ModalDrawerSheet(), Hooks = h })
	end)
	probe("DismissibleNavigationDrawer", function(h)
		return Nav.DismissibleNavigationDrawer({ DrawerContent = Nav.DismissibleDrawerSheet(), Hooks = h })
	end)
	probe("PermanentNavigationDrawer", function(h)
		return Nav.PermanentNavigationDrawer({ DrawerContent = Nav.PermanentDrawerSheet(), Hooks = h })
	end)
	probe("ModalDrawerSheet", function(h)
		return Nav.ModalDrawerSheet({ Hooks = h })
	end)
	probe("DismissibleDrawerSheet", function(h)
		return Nav.DismissibleDrawerSheet({ Hooks = h })
	end)
	probe("PermanentDrawerSheet", function(h)
		return Nav.PermanentDrawerSheet({ Hooks = h })
	end)
	probe("NavigationDrawerItem", function(h)
		return Nav.NavigationDrawerItem({ Label = "x", Hooks = h })
	end)
	probe("NavigationDrawerItems", function(h)
		return Nav.NavigationDrawerItems<<string>>({
			Items = { { Key = "a", Label = "A" } },
			Selected = q.Source("a"),
			Hooks = h,
		})
	end)
	probe("NavigationDrawerHeadline", function(h)
		return Nav.NavigationDrawerHeadline({ Text = "x", Hooks = h })
	end)
	probe("NavigationDrawerDivider", function(h)
		return Nav.NavigationDrawerDivider({ Hooks = h })
	end)
	local dests: { any } = { { Key = "a", Label = "A" } }
	probe("ShortNavigationBar", function(h)
		return ShortNavigationBar<<string>>({ Items = dests, Selected = q.Source("a"), Hooks = h })
	end)
	probe("WideNavigationRail", function(h)
		return Rail.WideNavigationRail<<string>>({ Items = dests, Selected = q.Source("a"), Hooks = h })
	end)
	probe("Badge", function(h)
		return BadgeModule.Badge({ Hooks = h })
	end)
	probe("Badge (large)", function(h)
		return BadgeModule.Badge({ Text = "1", Hooks = h })
	end)
	probe("TopAppBar", function(h)
		return AppBar.TopAppBar({ Title = "x", Hooks = h })
	end)
	probe("CenterAlignedTopAppBar", function(h)
		return AppBar.CenterAlignedTopAppBar({ Title = "x", Hooks = h })
	end)
	probe("MediumTopAppBar", function(h)
		return AppBar.MediumTopAppBar({ Title = "x", Hooks = h })
	end)
	probe("MediumFlexibleTopAppBar", function(h)
		return AppBar.MediumFlexibleTopAppBar({ Title = "x", Hooks = h })
	end)
	probe("LargeTopAppBar", function(h)
		return AppBar.LargeTopAppBar({ Title = "x", Hooks = h })
	end)
	probe("LargeFlexibleTopAppBar", function(h)
		return AppBar.LargeFlexibleTopAppBar({ Title = "x", Hooks = h })
	end)
	probe("BottomAppBar", function(h)
		return AppBar.BottomAppBar({ Hooks = h })
	end)
	probe("FlexibleBottomAppBar", function(h)
		return AppBar.FlexibleBottomAppBar({ Actions = {}, Hooks = h })
	end)
	probe("HorizontalFloatingToolbar", function(h)
		return Toolbar.HorizontalFloatingToolbar({ Expanded = true, Content = {}, Hooks = h })
	end)
	probe("VerticalFloatingToolbar", function(h)
		return Toolbar.VerticalFloatingToolbar({ Expanded = true, Content = {}, Hooks = h })
	end)
	probe("HorizontalFloatingToolbar (FAB)", function(h)
		return Toolbar.HorizontalFloatingToolbar({
			Expanded = true,
			Content = {},
			FloatingActionButton = { Icon = "x" },
			Hooks = h,
		})
	end)
	probe("Scaffold", function(h)
		return ScaffoldModule.Scaffold({ Content = Frame {}, Hooks = h })
	end)
	assert(checked == 71, "probed " .. checked)
	H.assertNoDebugOutput("hooks")
end)

-- one handle shape --------------------------------------------------------
H.section("every opened thing returns closures without self: Close(result?) + IsOpen State", function()
	local overlay = Overlay.new()
	local screen = Frame { overlay.Layer }
	H.setAbs(overlay.Layer, 0, 0, 800, 600)
	local anchor = Frame {}
	H.setAbs(anchor, 100, 50, 200, 56)
	local bar = Snackbar.new({ Overlay = overlay })
	local tipTarget = Frame { Name = "TipTarget" }
	local tip = Tooltip.hook({ Text = "t", Overlay = overlay })
	local tipHost = TextButton { tip.Hook }
	H.fire(tipHost, "MouseEnter")
	H.advance(1)
	local handles: { [string]: any } = {
		Overlay = overlay:Open({ Content = Frame {}, ExitTime = 0 }),
		Menu = Menu.open({ Anchor = anchor, Items = { { Label = "a" } }, Overlay = overlay }),
		Dialog = Dialog.open({ Headline = "x", Overlay = overlay }),
		DatePickerModal = DatePicker.Modal.open({ Overlay = overlay }),
		ColorPickerModal = ColorPicker.Modal.open({ Overlay = overlay }),
		TimePickerModal = TimePicker.Modal.open({ Overlay = overlay }),
		ModalBottomSheet = BottomSheet.ModalBottomSheet.open({ Overlay = overlay }),
		ModalSideSheet = SideSheetModule.ModalSideSheet.open({ Overlay = overlay }),
		Snackbar = bar:Show({ Text = "hi" }),
		Tooltip = tip,
	}
	local n = 0
	for name, hnd in handles do
		n += 1
		assert(type(hnd.Close) == "function", name .. ": Close is a closure")
		assert(q.isState(hnd.IsOpen) and hnd.IsOpen:Get() == true, name .. ": IsOpen State is true while it is up")
		-- no self: `handle.Close(x)` - and calling it twice is harmless
		hnd.Close(nil)
		hnd.Close(nil)
		H.advance(0.5)
		assert(hnd.IsOpen:Get() == false, name .. ": IsOpen false after Close")
	end
	assert(n == 10)
	assert(handles.Snackbar.Dismiss ~= nil, "Snackbar keeps Dismiss as an alias")
	bar:Destroy()
	q.dispose(screen)
	q.dispose(tipHost)
	q.dispose(tipTarget)
	H.assertNoDebugOutput("handles")
end)

H.section("Dialog.Close(result) reports the result (unknown) and the Overlay hands it to OnClose", function()
	local overlay = Overlay.new()
	local screen = Frame { overlay.Layer }
	local got: { unknown } = {}
	local d = Dialog.open({
		Headline = "x",
		Overlay = overlay,
		DismissResult = "dismissed",
		OnClose = function(r: unknown?)
			table.insert(got, r)
		end,
	})
	d.Close({ picked = 3 })
	d.Close("again") -- first close wins
	assert(#got == 1 and (got[1] :: any).picked == 3 and (d.Result:Get() :: any).picked == 3)
	local seen: { unknown } = {}
	local h = overlay:Open({
		Content = Frame {},
		ExitTime = 0,
		OnClose = function(reason: string, result: unknown?)
			table.insert(seen, reason)
			table.insert(seen, result)
		end,
	})
	h.Close(42)
	assert(seen[1] == "Close" and seen[2] == 42, "Overlay passes the Close result to OnClose")
	q.dispose(screen)
	H.assertNoDebugOutput("dialog result")
end)

-- naming ------------------------------------------------------------------
H.section("MenuM.Item: `Label`, `Disabled` as a State (skipped by keyboard navigation, no-op on activate)", function()
	local overlay = Overlay.new()
	local screen = Frame { overlay.Layer }
	H.setAbs(overlay.Layer, 0, 0, 800, 600)
	local anchor = Frame {}
	H.setAbs(anchor, 100, 50, 200, 56)
	local locked = q.Source(true)
	local log: { string } = {}
	local handle = Menu.open({
		Anchor = anchor,
		Overlay = overlay,
		Items = {
			{
				Label = "First",
				OnClick = function()
					table.insert(log, "first")
				end,
			},
			{
				Label = "Locked",
				Disabled = locked,
				OnClick = function()
					table.insert(log, "locked")
				end,
			},
			{
				Label = "Last",
				OnClick = function()
					table.insert(log, "last")
				end,
			},
		},
	})
	local items = H.findAll(screen, function(c: any)
		return c.Name == "Item"
	end)
	assert(#items == 3 and H.find(items[2], "Label").Text == "Locked")
	assert(items[2].Interactable == false, "the State drives Interactable")
	local function key(code: Enum.KeyCode)
		H.UserInputService.InputBegan:Fire(
			H.input({ KeyCode = code, UserInputType = Enum.UserInputType.Keyboard }),
			false
		)
	end
	H.fire(items[1], "SelectionGained")
	key(Enum.KeyCode.Down)
	assert(H.GuiService.SelectedObject == items[3], "Down skips the disabled item")
	locked:Set(false)
	assert(items[2].Interactable == true, "live: enabling it later works")
	key(Enum.KeyCode.Up)
	assert(H.GuiService.SelectedObject == items[2], "now reachable")
	locked:Set(true)
	H.fire(items[2], "Activated", H.input({}), 1)
	assert(#log == 0 and handle.IsOpen:Get(), "activating a disabled item does nothing")
	handle.Close()
	H.advance(0.5)
	H.GuiService.SelectedObject = nil
	q.dispose(screen)
	H.assertNoDebugOutput("menu disabled")
end)

H.section("RadioGroup option `Disabled` accepts a State (group OR option)", function()
	local pick = q.Source("a")
	local off = q.Source(false)
	local g = RadioModule.RadioGroup<<string>>({
		Value = pick :: any,
		Options = { { Option = "a", Label = "A" }, { Option = "b", Label = "B", Disabled = off } },
	})
	local radios = H.findAll(g, function(c: any)
		return c.Name == "Radio"
	end)
	assert(radios[2].Interactable == true)
	off:Set(true)
	assert(radios[2].Interactable == false, "the option State disables it live")
	H.fire(radios[2], "Activated", H.input({}), 1)
	assert(pick:Get() == "a")
	q.dispose(g)
	H.assertNoDebugOutput("radio group")
end)

H.section(
	"OnChange: TextField (user edits only), Select (item click), Chip.Filter, Tabs, DatePicker.Docked, TimePicker",
	function()
		-- TextField
		local text = q.Source("")
		local edits: { string } = {}
		local tf = TextField({
			Value = text,
			MaxLength = 5,
			OnChange = function(s: string)
				table.insert(edits, s)
			end,
		})
		local input = H.find(tf, "Input")
		input.Text = "abc"
		assert(text:Get() == "abc" and edits[1] == "abc", "user edit: written and reported")
		text:Set("xyz") -- programmatic
		assert(#edits == 1, "a programmatic write is not a user edit")
		input.Text = "abcdefgh" -- over the limit: clipped, reported once
		assert(text:Get() == "abcde" and edits[2] == "abcde" and #edits == 2)
		input.Text = "abcdefgh" -- the same overflow again: nothing changed
		assert(#edits == 2, "no change, no report")
		q.dispose(tf)
		-- Select
		local overlay = Overlay.new()
		local screen = Frame { overlay.Layer }
		H.setAbs(overlay.Layer, 0, 0, 800, 600)
		local choice = q.Source(nil :: string?)
		local picked: { string } = {}
		local sel = Select<<string>>({
			Options = { "Apple", "Pear" },
			Value = choice,
			Overlay = overlay,
			OnChange = function(o: string)
				table.insert(picked, o)
			end,
		})
		local root = Frame { sel }
		H.setAbs(H.find(sel, "Container"), 100, 50, 200, 56)
		H.fire(H.find(sel, "Container"), "InputBegan", H.input({ UserInputType = Enum.UserInputType.MouseButton1 }))
		H.fire(H.find(sel, "Container"), "InputEnded", H.input({ UserInputType = Enum.UserInputType.MouseButton1 }))
		local opts = H.findAll(screen, function(c: any)
			return c.Name == "Item"
		end)
		assert(#opts == 2, "the menu opened with both options: " .. #opts)
		H.fire(opts[2], "Activated", H.input({}), 1)
		assert(choice:Get() == "Pear" and picked[1] == "Pear", "Select OnChange after the item click")
		choice:Set("Apple")
		assert(#picked == 1, "programmatic Value writes do not report")
		H.advance(0.5)
		q.dispose(root)
		q.dispose(screen)
		-- Chip.Filter
		local on = q.Source(false)
		local toggles: { boolean } = {}
		local chip = Chip.Filter({
			Label = "x",
			Selected = on,
			OnChange = function(v: boolean)
				table.insert(toggles, v)
			end,
		})
		H.fire(chip, "Activated", H.input({}), 1)
		assert(on:Get() == true and toggles[1] == true)
		q.dispose(chip)
		-- Tabs: inline literal, OnChange, TabsState
		local page = q.Source("a")
		local pages: { string } = {}
		local tabs = Tabs<<string>>({
			Selected = page,
			Tabs = { { Key = "a", Label = "Alpha" }, { Key = "b", Label = "Beta" } },
			OnChange = function(k: string)
				table.insert(pages, k)
			end,
		})
		local buttons = H.findAll(tabs, function(c: any)
			return c.Name == "Tab"
		end)
		assert(H.find(buttons[2], "Label").Text == "Beta", "tab `Label`")
		H.fire(buttons[2], "Activated", H.input({}), 1)
		assert(page:Get() == "b" and pages[1] == "b")
		q.dispose(tabs)
		local live = q.Source({ { Key = "a", Label = "A" } } :: { TabsM.Tab<string> })
		local tabs2 = Tabs<<string>>({ Selected = page, TabsState = live })
		live:Set({ { Key = "a", Label = "A" }, { Key = "b", Label = "B" } })
		assert(#H.findAll(tabs2, function(c: any)
			return c.Name == "Tab"
		end) == 2, "TabsState follows the State")
		assert(not pcall(Tabs :: any, { Selected = page }), "neither Tabs nor TabsState is an error")
		q.dispose(tabs2)
		-- DatePicker.Docked
		local day = q.Source(nil :: DatePickerM.Date?)
		local days: { DatePickerM.Date } = {}
		local docked = DatePicker.Docked({
			Value = day,
			Today = Calendar.date(2026, 2, 10),
			OnChange = function(d: DatePickerM.Date)
				table.insert(days, d)
			end,
		})
		local cells = H.findAll(docked, function(c: any)
			return c.Name == "Day"
		end)
		H.fire(cells[15], "Activated", H.input({}), 1)
		assert(#days == 1 and Calendar.equals(days[1], day:Get() :: DatePickerM.Date))
		q.dispose(docked)
		-- TimePicker.Dial / Input: a programmatic write never calls OnChange, a user action does
		local time = q.Source(TimePicker.Clock.time(7, 0))
		local times = 0
		local dial = TimePicker.Dial({
			Value = time,
			OnChange = function()
				times += 1
			end,
		})
		time:Set(TimePicker.Clock.time(8, 0))
		assert(times == 0, "TimePicker: no OnChange for a programmatic write")
		H.fire(H.find(dial, "PM"), "Activated", H.input({}), 1)
		assert(times == 1 and time:Get().Hour == 20, "TimePicker: the AM/PM click reports")
		q.dispose(dial)
		local input = TimePicker.Input({
			Value = time,
			Is24Hour = true,
			OnChange = function()
				times += 1
			end,
		})
		H.find(input, "MinuteField").Text = "30"
		assert(times == 2 and time:Get().Minute == 30, "TimePicker.Input: typing reports")
		q.dispose(input)
		H.assertNoDebugOutput("onchange")
	end
)

H.section("Util helpers: negate / interactable / visible / hooks", function()
	local s = q.Source(true)
	assert(Util.negate(s):Get() == false and Util.interactable(s):Get() == false)
	s:Set(false)
	assert(Util.negate(s):Get() == true)
	assert(Util.visible(nil) == true and Util.visible(false) == false)
	local st = q.Source(false)
	assert(Util.visible(st) == st)
	assert(#Util.hooks(nil) == 0 and #Util.hooks({ 1, 2 }) == 2)
	assert(Util.peekBool(nil) == false and Util.peekBool(s) == false)
	H.assertNoDebugOutput("util")
end)

H.section("usage errors: `Material.<Component>: ` prefix, the caller's line is blamed at any depth", function()
	local Material = require("../src")(q)
	local QuadTypes = require("../luau_packages/quad_types")
	-- src/Util.luau mirrors quad-types' surface layer (the setup module hands out only `q`): pinned here
	assert(
		q.errorNamespace.getFuncLevel(Material.Checkbox) == QuadTypes.ERROR_LEVEL_SURFACE,
		"the exports are tagged at quad's public-surface layer"
	)
	-- each blame closure records its line just before the call it expects to raise; the helper reads it
	-- (a closure that skips the capture fails on line 0 instead of passing silently)
	local errLine = 0
	local function blame(label: string, fn: () -> (), want: string)
		local ok, err = pcall(fn)
		assert(not ok, label .. ": expected an error")
		H.mock.assertBlamesUser(err, "spec.api", label, errLine)
		errLine = 0
		assert(string.find(tostring(err), want, 1, true) ~= nil, label .. ": " .. tostring(err))
	end
	blame("direct", function()
		errLine = (debug.info(1, "l") :: any) + 1
		Material.Checkbox({ Value = q.Source(false), Checked = q.Source(true) })
	end, "Material.Checkbox: pass `Value`")
	-- the check sits three frames below the constructor (Slider -> Behavior.single -> config)
	blame("deep", function()
		errLine = (debug.info(1, "l") :: any) + 1
		Material.Slider({ Min = 1, Max = 1 })
	end, "Material.Slider: Max must be greater than Min")
	-- a shared helper two frames down (Anchored.recOf) - this once blamed a line inside the kit
	local content = Frame({})
	blame("helper", function()
		errLine = (debug.info(1, "l") :: any) + 1
		Material.ModalNavigationDrawer({ DrawerContent = content, DrawerState = {} :: any })
	end, "Material.ModalNavigationDrawer: expected a state")
	q.dispose(content)
	-- a method of a built object (its constructor tags it)
	local drawer = Material.DrawerState()
	blame("method", function()
		errLine = (debug.info(1, "l") :: any) + 1
		drawer.SnapTo("Half" :: any)
	end, 'Material.DrawerState.SnapTo: "Closed" or "Open"')
	-- the entry takes a QuadMarker: anything without the brand is refused at the caller's line
	-- Ref: H-973 round16
	blame("entry: not a q", function()
		errLine = (debug.info(1, "l") :: any) + 1
		require("../src")(5 :: any)
	end, "Material: pass the game's q")
	H.assertNoDebugOutput("usage errors")
end)

H.done()
