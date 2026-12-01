--!strict
--[[
	Window - a draggable, resizable, collapsible window with a scrolling content area (Iris: Window).

		Window {
			Title: string | State<string>,
			Children: Slot<Instance>?,          -- the content (laid out top-down; use Layout.* / Text / Button inside)
			MenuBar: Instance?,                 -- a bar right under the title bar, outside the padding (see MENU BAR)
			Position: Source<UDim2>?,           -- two-way: dragging the title bar writes it (default: an internal Source)
			Size: Source<Vector2>?,             -- pixels; two-way: the resize grip writes it (default 300 x 200)
			Open: Source<boolean>?,             -- the close button sets it false (unless OnCloseRequest is given); every `:Set(true)` shows the window AND brings it
			                                    -- to the front with the focus (also when it is already open -`:SetIfChanged(true)`
			                                    -- only syncs the state without raising; a layout import that opens it does
			                                    -- not raise it - Manager header STACKING)
			Focused: Source<boolean>?,          -- two-way: the window writes whether it is the focused one; set true to raise
			                                    -- and focus it, false to drop its focus (no window focused)
			AvailableSize: Source<Vector2>?,    -- output: the room the children get (the content area's visible size)
			Collapsed: Source<boolean>?,        -- the arrow sets it; collapsed = a small icon (press: expand, drag: move)
			NoTitleBar / NoResize / NoMove / NoClose / NoCollapse: boolean?,   -- static flags
			NoDock: boolean?,                   -- static: dragging the title bar to a screen edge does not dock it (a layout may;
			                                    -- it still joins tab groups)
			NoGroup: boolean?,                  -- static: never in a tab group or split - a drag of it joins nothing, a drag
			                                    -- onto it joins nothing, a layout places it plainly (it may still dock)
			OnCloseRequest: (() -> ())?,        -- given: the close button only calls it and leaves Open alone - the app decides
			                                    -- (ask in a dialog, then `Open:Set(false)`, destroy, `ForgetWindow`); nil: it closes
			OnOutsidePress: (() -> ())?,        -- called when a press lands outside the window while it has the focus (see
			                                    -- OUTSIDE PRESS); closing it, or not, is the app's call
			ConsumeOutsidePress: boolean?,      -- static: true = that press is eaten (it reaches no other window nor the game)
			MinSize: Vector2?,                  -- resize floor (default 2 x frame height square)
			Icon: string?,                      -- the collapsed icon's image (default: the title's first letter)
			Key: string?,                       -- the window's identity in its manager (unique; saved in the layout)
			Kind: string?,                      -- the window's type (default Key): the factory a layout loader calls
			Manager: WindowManager?,            -- z-order/focus group and decorations (default Manager.default)
			Style: Style?,
			Modifier: ModifierInto<Frame>?,           -- extra styling of the returned surface root (inline props still win)
		}

	SURFACE AND DECORATION (the WindowManager is a compositor): the returned root is the
	window's content SURFACE only (the scrolling content area). The frame (background, border), the title bar and the
	resize grip are DECORATION that the window's manager draws (Window/Decoration.luau, like Wayland's server-side
	decorations) as SIBLINGS of the root, in whatever parent you give the root: they follow its `Parent` (nil parent =
	nothing on screen) and are disposed with it. Put the root in a ScreenGui / a Frame container as before - the
	decoration instances appear next to it (`WindowDecoration` holding the TitleBar, `WindowResizeGrip`); never parent
	them yourself. Title, the No* flags and MinSize are hints the surface gives its compositor (same names, same
	meaning). Position / Size are the window's OUTER rectangle, title bar included (the root sits under the title bar
	and gets the rest).
	Ref: 2026-10-20 research/devui-docking-plan.md 8

	COLLAPSED: a collapsed floating window is a small square icon drawn by the compositor at
	`Position` (the outer top-left) - the `Icon` image, or the title's first letter on a rounded square. Pressing it
	expands the window; dragging it moves the window. There is no "title bar only" look any more.
	Ref: 2026-10-20 research/devui-docking-plan.md 2.7 8

	DOCKED AT A SCREEN EDGE: drag the title bar until the pointer is at the
	left or right edge of the container (a preview shows) and release: the window docks there - a strip over the
	container's full height at the edge (`WindowDockStrip`, floating windows of that container never enter it) and the
	panel right inside it, as wide as the dock width and as tall as the container (below the Roblox top bar when the
	container reaches under it). One open window or tab group per edge (a drag to a held edge joins its group). Pressing the strip expands a collapsed panel (and focuses
	it), focuses an expanded one without the focus, and collapses the focused one (`Collapsed`: the panel hides, the
	strip stays). A handle on the panel's inner edge (`WindowDockResize`) sets the width; dragging the title bar off the
	edge makes the window float again. While docked, `Position` / `Size` keep the FLOATING rectangle (an app writing
	them moves nothing until it floats); the real size is `AvailableSize` (or the surface root's AbsoluteSize). Closing
	keeps the edge: `Open:Set(true)` docks it there again, or opens it floating when another window took that edge.
	`NoDock` stops the drag from docking (a layout may still dock it); `NoMove` stops docking and undocking by drag.
	Rules in Window/Decoration.luau header "DOCKED" and Window/Manager header "DOCK".
	Ref: 2026-10-20 research/devui-docking-plan.md 8 (stage 2)

	TAB GROUPS: drag a window's title bar onto another window of the same
	manager and container - its title bar (where among the tabs) or its centre (the last tab), a preview shows - and
	release: both become one GROUP, one rectangle with a tab strip in the title bar's place (`WindowTab` per window,
	shown while two or more are open; in a split always - SPLITS below), only the selected window's surface shown. Press a tab to select it, drag it
	along the strip to reorder, drag it out of the strip to take the window out (it floats at its own size under the
	pointer and the drag goes on). While grouped, `Position` / `Size` keep the window's own rectangle from before it
	joined (the group's rectangle is the manager's); closing a tab hides it and keeps its slot (`Open:Set(true)` brings
	it back there, selected); `Collapsed` is the whole group's (the selected window's icon). NoTitleBar and NoGroup
	windows never group (a NoGroup window keeps its title bar and moves as usual); NoDock does not stop grouping. Rules in Window/Manager header "TABS" and Window/Decoration.luau "TABS".
	Ref: 2026-10-21 research/devui-docking-plan.md 8 (stage 3)

	SPLITS: release over the 20% band along one side of another window (or
	of one leaf of a split) and that window is cut in half there, the dropped one taking the half the preview shows;
	over the band 2 x frame height inside a split's outer edge, the whole split is cut. Every part (LEAF) of a split
	shows its tab strip, even with one window; the splitter between two parts (`WindowSplitter`) moves the seam; a
	part's collapse arrow folds only that part (a strip row or a thin bar -`WindowFoldBar`) and its neighbour takes the
	room, so a window's `Collapsed` in a split is its part's fold (or its docked panel's collapse). Dragging a strip's
	empty area moves the whole split; dragging a tab out takes that window out (a split left with one part is a tab
	group again). Rules in Window/Manager header "SPLITS" and Window/Decoration.luau "SPLITS".
	Ref: 2026-10-21 research/devui-docking-plan.md 8 (stage 4)

	SAVING THE LAYOUT: give a window `Key` (its identity - unique among its manager's live windows, a duplicate raises)
	and optionally `Kind` (its type, default = the Key; two windows of one type get the same Kind and different Keys).
	The manager then exports / imports its Position, Size, Open and Collapsed, its edge and its tab group and split as plain
	JSON-ready tables (Window/Manager header "LAYOUT"). A window without a Key works the same and is just left out of the layout.

	FILLING THE HEIGHT (measured in Studio): give one child `q.Elem "UIFlexItem" ({ FlexMode = Enum.UIFlexMode.Fill })`
	and it takes the height the other children leave (the content list is a UIListLayout): in a 300 x 300 window (281
	under the title bar, the content area 265 inside the 8 px padding) a 20 px-tall fill under one Text row (17 + 4
	spacing) gave 244 px, ending at the content area's bottom edge, and it follows a resize (also docked and in a tab
	group); when the window is smaller than the children it shrinks below its own Size instead of scrolling. The content
	area is inset by the padding rather than holding a UIPadding because a Fill under a ScrollingFrame with
	AutomaticCanvasSize does not take a UIPadding off (it ran 16 px too tall). `AvailableSize` (an output Source the
	window writes; named after ImGui's content region "avail" - Roblox's AbsoluteContentSize means the children's total,
	the opposite) is the room the children get - the content area's visible size (AbsoluteWindowSize: a shown scrollbar
	is left out; the padding is already outside the area) - for layouts that need a number; a docked panel (sized by its
	edge, not by `Size`) moves both the same way.
	Ref: 2026-10-20 feedback/devplorer-2026-10-20.md
	Ref: 2026-12-01 audit/studio/devui-split-2026-12-01/REPORT.md

	MENU BAR: `MenuBar = an
	element` (usually `Devui.MenuBar({ ... })`, which is built for this slot but works anywhere; any GuiObject fits - a
	row of icon buttons too) is put at the top of the surface, outside the window padding, full width (its own Size
	decides; `Devui.MenuBar` is the full width and its rows' height) and not scrolling. The content starts under it:
	the window follows the bar's AbsoluteSize, so the content area and `AvailableSize` lose its height by themselves. In
	a tab group each window's bar comes with its surface, so the selected tab's bar shows.
	Ref: 2026-10-21 U21 feedback/devplorer-2026-10-21.md audit/naming/devui-2026-10-21/

	Returns the surface root Frame (named "Window"): root > [MenuBar] + Content (ScrollingFrame + UIListLayout, inset by
	WindowPadding on every side: its scrollbar sits that far inside the window's edge and scrolled content is cut off
	there, not at the edge). It is
	shown while the window is open and not collapsed. Closing keeps the instances and hides them -`Open:Set(true)`
	brings the window back with its state intact.

	Dragging uses Interaction.drag (global tracking only while a drag is active, closed on release / focus loss /
	destroy). Pressing anywhere in the window - a button, a text box or any other widget in it, or its decoration -
	focuses it (raises it to the front): the manager's one global press listener (Manager header "PRESS TO FRONT").
	Closing the focused window passes the focus to the topmost open one; opening it again brings it to the front with
	the focus (not when a layout import opens it) - the window reports its `Open` state to the manager (collapsing hides the root but is not a close). A
	press on the window's empty area stops at an invisible full-cover `ClickSink` button in the decoration frame, right
	under the surface, instead of falling through to a widget of a window beneath. Staying on screen while dragging and
	when the container shrinks: Window/Decoration.luau header "STAYING ON SCREEN".

	OUTSIDE PRESS: `OnOutsidePress` is called when a press lands outside the window while it has the focus (another
	window, an empty spot, the game world; not a popup it opened, not its own tab group or split) - closing it or not
	is the app's call. The press goes on as usual unless `ConsumeOutsidePress = true`: then a transparent sheet lies
	right under the focused window and eats that one press (it reaches no other window and not the game), the window
	loses the focus and the next press goes through. Rules in Window/Manager header "OUTSIDE PRESS".
	Ref: 2026-11-30 devplorer feedback/devui.md (the press-eating window)
]]

local Quad = require("./Quad")
local StyleM = require("./Style")
local UtilM = require("./Util")
local Visibility = require("./Visibility")
local ManagerM = require("@self/Manager")
local CompositorM = require("@self/Compositor")

type State<T> = Quad.State<T>
type StateMarker<T> = Quad.StateMarker<T>
type Source<T> = Quad.Source<T>
type SourceMarker<T> = Quad.SourceMarker<T>
type SlotMarker<T> = Quad.SlotMarker<T>
type Style = StyleM.Style
export type Manager = ManagerM.Manager
export type ManagerSlot = ManagerM.Slot
export type WindowLayout = ManagerM.WindowLayout
export type WindowState = ManagerM.WindowState
export type WindowProps = {
	read Title: string | StateMarker<string>,
	read Children: SlotMarker<Instance>?,
	read MenuBar: Instance?,
	read Position: SourceMarker<UDim2>?,
	read Size: SourceMarker<Vector2>?,
	read Open: SourceMarker<boolean>?,
	read Focused: SourceMarker<boolean>?,
	read AvailableSize: SourceMarker<Vector2>?,
	read Collapsed: SourceMarker<boolean>?,
	read NoTitleBar: boolean?,
	read NoResize: boolean?,
	read NoMove: boolean?,
	read NoClose: boolean?,
	read NoCollapse: boolean?,
	read NoDock: boolean?,
	read NoGroup: boolean?,
	read OnCloseRequest: (() -> ())?,
	read OnOutsidePress: (() -> ())?,
	read ConsumeOutsidePress: boolean?,
	read MinSize: Vector2?,
	read Icon: string?,
	read Key: string?,
	read Kind: string?,
	read Manager: ManagerM.Manager?,
	read Style: Style?,
	read Modifier: Quad.ModifierInto<Frame>?,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Style = StyleM(q)
local Util = UtilM(q)
local Manager = ManagerM(q)
local Compositor = CompositorM(q)

local Frame = q.Elem "Frame"
local ScrollingFrame = q.Elem "ScrollingFrame"
local TextButton = q.Elem "TextButton"
local UIListLayout = q.Elem "UIListLayout"
local FrameModifier = q.Modifier "Frame"
local windowName = FrameModifier():Name("Window")




local function Window(props: WindowProps): Frame
	local key, kind = props.Key, props.Kind
	if key ~= nil and type(key) ~= "string" then
		Util.fail("Window", `Key must be a string (the window's identity), got {typeof(key)}`)
	end
	if kind ~= nil and type(kind) ~= "string" then
		Util.fail("Window", `Kind must be a string (the window's type), got {typeof(kind)}`)
	end
	local onCloseRequest = props.OnCloseRequest
	if onCloseRequest ~= nil and type(onCloseRequest) ~= "function" then
		Util.fail("Window", `OnCloseRequest must be a function, got {typeof(onCloseRequest)}`)
	end
	local onOutsidePress = props.OnOutsidePress
	if onOutsidePress ~= nil and type(onOutsidePress) ~= "function" then
		Util.fail("Window", `OnOutsidePress must be a function, got {typeof(onOutsidePress)}`)
	end
	local style = props.Style or Style.default
	local manager = props.Manager or Manager.default
	local slot = manager:Register()

	local position: Source<UDim2> = if props.Position then q.Marker.toSource(props.Position) else q.Source(UDim2.fromOffset(60, 60))
	local size: Source<Vector2> = if props.Size then q.Marker.toSource(props.Size) else q.Source(Vector2.new(300, 200))
	local open: Source<boolean> = if props.Open then q.Marker.toSource(props.Open) else q.Source(true)
	local collapsed: Source<boolean> = if props.Collapsed then q.Marker.toSource(props.Collapsed) else q.Source(false)

	-- the compositor draws the frame, title bar and grip from these hints and answers where the surface goes
	local placement = Compositor.decorate(slot, {
		Style = style,
		Title = props.Title,
		Position = position,
		Size = size,
		Open = open,
		Collapsed = collapsed,
		NoTitleBar = props.NoTitleBar == true,
		NoResize = props.NoResize == true,
		NoMove = props.NoMove == true,
		NoClose = props.NoClose == true,
		NoCollapse = props.NoCollapse == true,
		NoDock = props.NoDock == true,
		NoGroup = props.NoGroup == true,
		OnCloseRequest = onCloseRequest,
		OnOutsidePress = props.OnOutsidePress,
		ConsumeOutsidePress = props.ConsumeOutsidePress == true,
		MinSize = props.MinSize,
		Icon = props.Icon,
		Key = props.Key,
		Kind = props.Kind,
	})

	-- The owner drives the window through the Sources it already holds, no handle:
	-- `open:Set(true)` raises (quad's `Set` re-emits an equal value, `SetIfChanged` does not). The install run of the
	-- Observer is skipped - a window open from the start does not steal the focus. Every later emission is reported
	-- to the compositor (open raises with the focus, closed passes the focus on): the window's open state, not its
	-- root's Visible, is what "closed" means to the manager.
	-- Ref: 2026-10-15 session/2026-10-15-01-release-recheck-kits-list-lazy.md
	-- `Focused` is TWO-WAY like InputText's (one meaning for `Focused` across the kit): the window writes its focus
	-- state, and a write from outside asks - true raises and focuses (`slot:Focus()`), false drops the focus
	-- (`slot:Blur()`). A
	-- `true` the Source already holds when the window is built is a request too (an explicit ask, unlike the default).
	-- Ref: 2026-10-20 feedback/devplorer-2026-10-20.md audit/naming/devui-2026-10-20/
	local openInstalled = false
	local reportOpen = open:Observer(function(self)
		if not openInstalled then
			openInstalled = true
			return
		end
		Compositor.setOpen(slot, self:Get())
	end)
	local focusedOut = if props.Focused then q.Marker.toSource(props.Focused) else nil
	-- the outside asks through `Focused` (runs before the mirror below; the mirror's own writes come back here as no-ops:
	-- true on the focused top window and false on an unfocused one change nothing). A closed window ignores a true -
	-- open it with `Open:Set(true)`, which focuses it.
	local focusRequest = if focusedOut
		then focusedOut:Observer(function(self)
			if self:Get() then
				if open:Get() then
					slot:Focus()
				end
			elseif slot.Focused:Get() then
				slot:Blur()
			end
		end)
		else q.None
	local focusedMirror = if focusedOut
		then slot.Focused:Observer(function(self)
			focusedOut:SetIfChanged(self:Get())
		end)
		else q.None

	-- The menu bar: drawn at the top of the
	-- surface, outside the window padding, full width and not scrolling; the content starts under it, so the content
	-- area (and `AvailableSize`, which is measured from it) loses its height by itself. In a tab group each window's
	-- bar comes with its surface (the selected tab's shows)
	-- Ref: 2026-10-21 U21 feedback/devplorer-2026-10-21.md
	local menuBar = props.MenuBar
	local barHeight: Source<number> = q.Source(0)
	if menuBar ~= nil then
		if not Visibility.isGuiObject(menuBar) then
			Util.fail("Window", `MenuBar must be a GuiObject (e.g. Devui.MenuBar(...)), got {menuBar.ClassName}`)
		end
		local bar = menuBar :: GuiObject
		bar.Position = UDim2.fromOffset(0, 0)
		barHeight:Set(bar.AbsoluteSize.Y)
		bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			barHeight:SetIfChanged(bar.AbsoluteSize.Y)
		end)
	end
	-- The content area sits the padding inside the surface instead of holding a UIPadding, which a Fill child ignores
	-- (header FILLING THE HEIGHT; measured in Studio: 360 where a plain Frame gives 344)
	-- Ref: 2026-12-01 audit/studio/devui-split-2026-12-01/REPORT.md
	local contentPosition: State<UDim2> = barHeight:Compute(function(self, _prev, pad)
		local p = pad:Get()
		return UDim2.fromOffset(p.X, self:Get() + p.Y)
	end, style.Metrics.WindowPadding)
	local contentSize: State<UDim2> = barHeight:Compute(function(self, _prev, pad)
		local p = pad:Get()
		return UDim2.new(1, -2 * p.X, 1, -(self:Get() + 2 * p.Y))
	end, style.Metrics.WindowPadding)

	-- `AvailableSize` (output): the content area's visible size - the padding is already outside it (see the header)
	local availableOut = if props.AvailableSize then q.Marker.toSource(props.AvailableSize) else nil
	local visibleArea: Source<Vector2> = q.Source(Vector2.zero)
	local availableMirror = if availableOut
		then visibleArea:Observer(function(self)
			local v = self:Get()
			availableOut:SetIfChanged(Vector2.new(math.max(0, v.X), math.max(0, v.Y)))
		end)
		else q.None

	return Frame({
		windowName,
		reportOpen,
		focusRequest,
		focusedMirror,
		availableMirror,
		props.Modifier or q.None,
		slot.Hook,
		Position = placement.Position,
		Size = placement.Size,
		ZIndex = slot.ZIndex,
		Visible = placement.Visible,
		Active = true,
		-- the decoration frame under the surface paints the window background (Window/Decoration.luau header)
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		menuBar or q.None,
		ScrollingFrame({
			Name = "Content",
			-- a shown scrollbar takes its width from the content instead of covering it (AvailableSize already leaves it out)
			VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
			Position = contentPosition,
			Size = contentSize,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Active = true,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.fromOffset(0, 0),
			ScrollBarThickness = style.Metrics.ScrollbarSize,
			ScrollBarImageColor3 = style.Color.ScrollbarGrab,
			ScrollBarImageTransparency = style.Transparency.ScrollbarGrab,
			if availableOut then q.Out "ScrollingFrame" "AbsoluteWindowSize" (visibleArea) else q.None,
			UIListLayout({
				FillDirection = Enum.FillDirection.Vertical,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = Util.pxY(style.Metrics.ItemSpacing),
			}),
			props.Children or q.None,
		}),
		-- A small side's veil (Manager header SPLITS "SMALL SIDE"): it eats the press so
		-- nothing unseen under it is clicked - the press focuses this window, which swaps the sides. Inside the root
		-- (under every decoration part, so the seam's splitter stays on top)
		-- Ref: 2026-10-21 research/devui-docking-plan.md 8
		TextButton({
			Name = "WindowDim",
			Size = UDim2.fromScale(1, 1),
			ZIndex = 2,
			Visible = placement.Dimmed,
			Active = true,
			AutoButtonColor = false,
			Text = "",
			BackgroundColor3 = style.Color.NavWindowingDimBg,
			-- (a seam drag's preview fades it in or out: strength 0..1 over the token's own transparency)
			BackgroundTransparency = placement.DimStrength:Compute(function(self, _prev, full)
				return 1 - (1 - full:Get()) * self:Get()
			end, style.Transparency.NavWindowingDimBg),
			BorderSizePixel = 0,
		}),
		-- leaving the manager disposes the decoration too
		q.OnDestroyed(function()
			slot:Release()
		end),
	})
end

return {
	Window = Window,
	Manager = Manager,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
