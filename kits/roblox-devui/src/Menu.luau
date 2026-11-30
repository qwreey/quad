--!strict
--[[
	Menus (Iris: MenuBar / Menu / MenuItem / MenuToggle).

		MenuBar    { Children: Slot<Instance>?, Style?, Modifier: ModifierInto<Frame>? }       a horizontal bar (MenubarBg),
		           clipped at its edge (see CLIPPING)
		Menu       { Text, Children: (scope: MenuScope) -> Slot<Instance>, Scope: MenuScope?, Disabled?, Overlay?, Style? }
		MenuItem   { Text, OnClick: () -> (), Shortcut: string?, Disabled?, Scope: MenuScope?, KeepOpen: boolean?, Hooks: { any }?, Style? }
		MenuToggle { Text, Value: Source<boolean>? | Checked: State<boolean>? + OnToggle?, Shortcut?, Disabled?, Scope?, KeepOpen?, Hooks?, Style? }
		           an item with a check mark. Two forms: `Value = source` (the item flips the Source, then calls OnToggle),
		           or CONTROLLED `Checked = state` + `OnToggle = function(new) ... end` (the item only reports; the caller
		           decides, e.g. maps it onto an enum Source). Neither given: an internal Source. Both given: an error.
		OpenMenu   { At: Vector2 | Rect, Children: (scope: MenuScope) -> Slot<Instance>, Overlay?, Style? } -> MenuHandle
		           opens a menu NOW at a screen point (a right-click menu) or under a rectangle - the same factory,
		           items and nested menus as `Menu`; MenuHandle = { IsOpen: State<boolean>, Close: (self) -> () }
		MenuButton { Text?, Icon?, OnClick: (() -> ())?, Children: (scope) -> Slot<Instance>, Disabled?, Hooks?, Overlay?, Style?, Modifier? }
		           a button with a menu. With `OnClick` a split button: the body runs it (its `Disabled` is the body's -
		           the menu still opens) and a down-arrow part (its own hover) opens the menu; without, the whole button
		           (text / icon + arrow) opens it. A right-click anywhere on it opens the menu too. The menu opens under it.
		           The arrow is a small glyph (0.45 TextSize) so it does not read as another icon button, and the split
		           form's arrow part is a narrow column (0.58 FrameHeight wide - devplorer's measured 14 of 24), not a
		           second square button.
		           Ref: 2026-10-21 feedback/devplorer-2026-10-21.md
		PopupPanel { Children: Slot<Instance>?, Style?, Modifier? }   the popup body a menu draws (PopupBg, corner, border,
		           padding, a vertical list sized to its widest row) - for popups an app opens itself with `Overlay:Open`

	`KeepOpen = true` on an item or a toggle: clicking it
	runs it and leaves the menu open (several toggles in a row - Dear ImGui's DontClosePopups).
	Ref: 2026-10-21 U26 research/devui-popup-model-plan.md audit/naming/devui-2026-10-21b/

	THE SCOPE (decision): a menu's items are built LAZILY -`Children` is a factory called every time the menu opens, and
	the Overlay owns (and destroys) what it returns when the menu closes. So a closed menu costs one bar item, and
	nothing stays alive in the popup layer. The factory receives a `MenuScope` - the explicit handle of the open chain
	(quad passes values explicitly, no hidden "current menu"): put it in the `Scope` prop of every MenuItem / MenuToggle /
	nested Menu you build inside, e.g.

		Devui.Menu({ Text = "File", Children = function(scope)
			return Kids(
				Devui.MenuItem({ Text = "Open", Shortcut = "Ctrl+O", Scope = scope, OnClick = openFile }),
				Devui.Menu({ Text = "Recent", Scope = scope, Children = function(sub)
					return Kids(Devui.MenuItem({ Text = "a.txt", Scope = sub, OnClick = openA }))
				end })
			)
		end })

	The Scope is what makes (1) clicking an item close the WHOLE chain (root popup and every submenu) before `OnClick`
	runs, (2) a nested Menu open to the right of its item (on hover or click) instead of below it, and (3) hovering a
	sibling item close an open submenu. Without a Scope an item just runs its callback (a standalone row).

	Open behaviour: a bar item opens its popup under itself on click (toggle). The root popup has the Overlay's
	click-outside catcher, so any click outside the chain closes it (the click does not reach the UI underneath);
	Escape closes the whole chain. HOVER TO SWITCH (Dear ImGui's behaviour): while a bar's
	menu is open, the pointer entering another title of the same bar closes the open menu and opens that one. The
	catcher covers the bar then, but the engine still sends MouseEnter to covered elements (measured in Studio), and a
	bar item's hover is that raw MouseEnter. `Hooks` on MenuItem / MenuToggle (as on Button - a
	tooltip's `.Hook`) are appended to the row.
	Ref: 2026-10-20 2026-10-21 U25 U27 feedback/devplorer-2026-10-21.md

	Escape is listened for only while a root menu is open (one UserInputService.InputBegan connection). The Overlay is
	resolved when a menu OPENS (`Scope.Overlay`, else `props.Overlay`, else `Overlay.getDefault()`), and the scope handed to
	`Children` is made fresh for every open. If the overlay layer dies while a menu is open, the Overlay closes the popup
	(`OnClose` runs, so the Escape listener is dropped). Hiding the bar item or an ancestor of it (closing the window the
	menu bar is in) closes the open chain too (watched only while a root menu is open).

	CLIPPING: `MenuBar` clips its children (ClipsDescendants), so on a window narrower than the bar the titles past the
	edge are cut off - not drawn outside the window, and not pressable (the press-to-switch above checks the bar's own
	rectangle too). The open popups are drawn in the Overlay layer, not under the bar, so the clip never cuts them. A
	`>>` menu that gathers the hidden titles is not built (for now the bar only clips, as Dear ImGui's does).
	Ref: 2026-11-30 Q26
]]

local Quad = require("./Quad")
local ButtonM = require("./Button")
local CommonM = require("./Common")
local OverlayM = require("./Overlay")
local PopupPartsM = require("./PopupParts")
local StyleM = require("./Style")
local UtilM = require("./Util")
local Visibility = require("./Visibility")

type State<T> = Quad.State<T>
type StateMarker<T> = Quad.StateMarker<T>
type Source<T> = Quad.Source<T>
type SourceMarker<T> = Quad.SourceMarker<T>
type SlotMarker<T> = Quad.SlotMarker<T>
type Style = StyleM.Style
-- The handle of one open menu level (see the header). Read-only to callers: the level's open submenu popup is tracked
-- in the module-private `openChild` table below, not in a field a caller could overwrite.
export type MenuScope = {
	read Overlay: OverlayM.Overlay,
	read Style: Style,
	read CloseAll: () -> (),
	read CloseSubmenu: (self: MenuScope) -> (),
}
export type MenuHandle = {
	IsOpen: State<boolean>,
	Close: (self: MenuHandle) -> (),
}
export type OpenMenuProps = {
	read At: Vector2 | Rect,
	read Children: (scope: MenuScope) -> SlotMarker<Instance>,
	read Overlay: OverlayM.Overlay?,
	read Style: Style?,
}
export type MenuButtonProps = {
	read Text: (string | StateMarker<string>)?,
	read Icon: (string | StateMarker<string>)?,
	read OnClick: (() -> ())?,
	read Children: (scope: MenuScope) -> SlotMarker<Instance>,
	read Disabled: (boolean | StateMarker<boolean>)?,
	read Hooks: { any }?,
	read Overlay: OverlayM.Overlay?,
	read Style: Style?,
	read Modifier: Quad.ModifierInto<Frame>?,
}
export type PopupPanelProps = {
	read Children: SlotMarker<Instance>?,
	read Style: Style?,
	read Modifier: Quad.ModifierInto<Frame>?,
}
export type MenuBarProps = {
	read Children: SlotMarker<Instance>?,
	read Style: Style?,
	read Modifier: Quad.ModifierInto<Frame>?,
}
export type MenuProps = {
	read Text: string | StateMarker<string>,
	read Children: (scope: MenuScope) -> SlotMarker<Instance>,
	read Scope: MenuScope?,
	read Disabled: (boolean | StateMarker<boolean>)?,
	read Overlay: OverlayM.Overlay?,
	read Style: Style?,
}
export type MenuItemProps = {
	read Text: string | StateMarker<string>,
	read OnClick: () -> (),
	read Shortcut: string?,
	read Disabled: (boolean | StateMarker<boolean>)?,
	read Scope: MenuScope?,
	read KeepOpen: boolean?,
	read Hooks: { any }?,
	read Style: Style?,
}
export type MenuToggleProps = {
	read Text: string | StateMarker<string>,
	read Value: SourceMarker<boolean>?,
	read Checked: StateMarker<boolean>?,
	read OnToggle: ((checked: boolean) -> ())?,
	read Shortcut: string?,
	read Disabled: (boolean | StateMarker<boolean>)?,
	read Scope: MenuScope?,
	read KeepOpen: boolean?,
	read Hooks: { any }?,
	read Style: Style?,
}
-- a bar (the bar items' parent) -> its open root menu: the title and how to close it (hover to switch - header)
type OpenRoot = { Item: Instance, Close: () -> () }

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Button = ButtonM(q)
local Common = CommonM(q)
local Overlay = OverlayM(q)
local PopupParts = PopupPartsM(q)
local Style = StyleM(q)
local Util = UtilM(q)

local Frame = q.Elem "Frame"
local ImageLabel = q.Elem "ImageLabel"
local ScrollingFrame = q.Elem "ScrollingFrame"
local UIListLayout = q.Elem "UIListLayout"
local UIPadding = q.Elem "UIPadding"
local FrameModifier = q.Modifier "Frame"
local menuBarName = FrameModifier():Name("MenuBar")
-- host names (rule 2): a base Modifier before the caller's, so the caller's `:Name()` wins
local menuPanelName = FrameModifier():Name("MenuPanel")
local menuButtonName = FrameModifier():Name("MenuButton")
local menuButtonBodyName = q.Modifier "TextButton" ():Name("MenuButtonBody")











local Menu = {}

-- scope -> its open submenu popup (weak keys: a dropped scope takes its entry along)
local openChild: { [MenuScope]: OverlayM.Popup? } = setmetatable({}, { __mode = "k" }) :: any
local openRootIn: { [Instance]: OpenRoot? } = setmetatable({}, { __mode = "k" }) :: any
-- a bar title -> how to open its menu (a press on another title of the bar while one is open switches - header)
local openTitle: { [Instance]: () -> () } = setmetatable({}, { __mode = "k" }) :: any

-- a press while a bar's menu is open: on another title of that bar it switches menus at once (touch has no hover; the
-- catcher would otherwise eat the press and only close). The new menu's catcher was not pressed, so the release does
-- not activate it
local function pressSwitch(bar: Instance, current: Instance, input: InputObject)
	local t = input.UserInputType
	if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then
		return
	end
	local x, y = input.Position.X, input.Position.Y

	-- a clipping bar hides the titles past its edge (Devui.MenuBar), and a hidden title is not pressed
	if Visibility.isGuiObject(bar) and (bar :: GuiObject).ClipsDescendants then
		local b = bar :: GuiObject
		local p, s = b.AbsolutePosition, b.AbsoluteSize
		if x < p.X or y < p.Y or x >= p.X + s.X or y >= p.Y + s.Y then
			return
		end
	end

	for _, child in bar:GetChildren() do
		local openIt = openTitle[child]
		if openIt ~= nil and child ~= current and Visibility.isShown(child) then
			local g = child :: GuiObject
			local p, s = g.AbsolutePosition, g.AbsoluteSize
			if x >= p.X and y >= p.Y and x < p.X + s.X and y < p.Y + s.Y then
				local root = openRootIn[bar]
				if root ~= nil then
					root.Close()
				end
				openIt()
				return
			end
		end
	end
end

local function disabledState(d: (boolean | StateMarker<boolean>)?): State<boolean>?
	if d == nil then
		return nil
	elseif type(d) == "boolean" then
		return q.Source(d)
	end
	return q.Marker.toState(d)
end

function Menu.MenuBar(props: MenuBarProps): Frame
	local style = props.Style or Style.default
	return Frame({
		menuBarName,
		props.Modifier or q.None,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundColor3 = style.Color.MenubarBg,
		BackgroundTransparency = style.Transparency.MenubarBg,
		BorderSizePixel = 0,
		-- titles past the bar's edge are cut off rather than drawn outside the window (header CLIPPING)
		ClipsDescendants = true,
		UIListLayout({
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
		props.Children or q.None,
	})
end

-- the popup body: a vertical list that sizes to its widest row
local function panel(style: Style, children: SlotMarker<Instance> | typeof(q.None), modifier: any?, room: number?): Frame
	local pad: State<UDim> = Util.pxY(style.Metrics.ItemInnerSpacing)
	local scroll: ScrollingFrame? = nil
	if room ~= nil then
		-- taller than the room on screen: the rows scroll (Overlay "STAYING ON SCREEN" - shrink only what can scroll).
		-- The height is set directly: an AutomaticSize ScrollingFrame ignores a UISizeConstraint (Combo, Studio)
		local cap = math.max(style.FrameHeight:Get(), room - 2 * style.Metrics.ItemInnerSpacing:Get().Y)
		local content: Source<Vector2> = q.Source(Vector2.zero)
		scroll = ScrollingFrame({
			Name = "MenuScroll",
			AutomaticSize = Enum.AutomaticSize.X,
			Size = content:Compute(function(self)
				return UDim2.fromOffset(0, math.min(self:Get().Y, cap))
			end),
			CanvasSize = UDim2.fromOffset(0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
			-- (a bar only when it scrolls: an AutomaticSize ScrollingFrame widens itself by the bar's thickness - Studio)
			ScrollBarThickness = content:Compute(function(self)
				return if self:Get().Y > cap then style.Metrics.ScrollbarSize:Get() else 0
			end),
			ScrollBarImageColor3 = style.Color.ScrollbarGrab,
			ScrollBarImageTransparency = style.Transparency.ScrollbarGrab,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			UIListLayout({
				FillDirection = Enum.FillDirection.Vertical,
				SortOrder = Enum.SortOrder.LayoutOrder,
				q.Out "UIListLayout" "AbsoluteContentSize" (content),
			}),
			children,
		})
	end
	return Frame({
		menuPanelName,
		modifier or q.None,
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		BackgroundColor3 = style.Color.PopupBg,
		BackgroundTransparency = style.Transparency.PopupBg,
		BorderSizePixel = 0,
		Active = true,
		UICorner = style.Metrics.PopupRounding,
		PopupParts.stroke(style),
		UIPadding({ PaddingTop = pad, PaddingBottom = pad }),
		scroll or UIListLayout({
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		if scroll then q.None else children,
	})
end

-- the layer's height for a menu opening now (nil while the layer is not laid out: no cap)
local function roomOf(overlay: OverlayM.Overlay): number?
	local h = overlay.Layer.AbsoluteSize.Y
	return if h > 0 then h else nil
end

function Menu.PopupPanel(props: PopupPanelProps): Frame
	return panel(props.Style or Style.default, props.Children or q.None, props.Modifier)
end

-- the handle of one open level: its own submenu is closed through CloseSubmenu (openChild - see the top)
local function newScope(overlay: OverlayM.Overlay, style: Style, closeAll: () -> ()): MenuScope
	return {
		Overlay = overlay,
		Style = style,
		CloseAll = closeAll,
		CloseSubmenu = function(self: MenuScope)
			local c = openChild[self]
			if c then
				c:Close()
			end
		end,
	}
end

local function closeChildOf(scope: MenuScope)
	local c = openChild[scope]
	openChild[scope] = nil
	if c then
		c:Close()
	end
end

function Menu.OpenMenu(props: OpenMenuProps): MenuHandle
	local style = props.Style or Style.default
	local overlay = props.Overlay or Overlay.getDefault()
	local isOpen: Source<boolean> = q.Source(false)
	local popup: OverlayM.Popup? = nil
	local function closeAll()
		local p = popup
		if p then
			p:Close()
		end
	end
	local handle: MenuHandle = {
		IsOpen = isOpen,
		Close = function(_self: MenuHandle)
			closeAll()
		end,
	}
	if not overlay.Alive:Get() then
		return handle
	end
	local at = props.At
	local position: Vector2, rect: Rect
	if typeof(at) == "Rect" then
		local r = at :: Rect
		position, rect = Vector2.new(r.Min.X, r.Max.Y), r
	else
		local p = at :: Vector2
		position, rect = p, Rect.new(p, p)
	end
	local scope = newScope(overlay, style, closeAll)
	local offEscape: (() -> ())? = nil
	popup = overlay:Open({
		Content = panel(style, props.Children(scope), nil, roomOf(overlay)),
		Position = position,
		AnchorRect = rect,
		OnClose = function()
			popup = nil
			isOpen:Set(false)
			closeChildOf(scope)
			local off = offEscape
			if off then
				offEscape = nil
				off()
			end
		end,
	})
	isOpen:Set(true)
	offEscape = PopupParts.onEscape(closeAll)
	return handle
end

function Menu.MenuButton(props: MenuButtonProps): Frame
	local style = props.Style or Style.default
	local split = props.OnClick ~= nil
	local disabled = Common.enabled(props.Disabled)
	local root: Frame? = nil
	local open: MenuHandle? = nil
	-- the open menu follows its owner like Combo's list does: hiding the button (or a window above it) closes it,
	-- and so does destroying it (below) - OpenMenu itself only watches Escape
	local offHidden: (() -> ())? = nil
	local function closeOpen()
		local off = offHidden
		if off ~= nil then
			offHidden = nil
			off()
		end
		local o = open
		if o ~= nil then
			o:Close()
		end
	end
	local function openMenu()
		local r = root
		if r == nil or (not split and not disabled:Get()) then
			return
		end
		local o = open
		if o ~= nil and o.IsOpen:Get() then
			o:Close()
			return
		end
		local p, s = r.AbsolutePosition, r.AbsoluteSize
		open = Menu.OpenMenu({
			At = Rect.new(p.X, p.Y, p.X + s.X, p.Y + s.Y),
			Children = props.Children,
			Overlay = props.Overlay,
			Style = style,
		})
		local previous = offHidden
		if previous ~= nil then
			previous()
		end
		offHidden = Visibility.whenHidden(r, closeOpen)
	end
	-- a right-click anywhere on it opens the menu
	local placed = q.PostRef(nil :: Frame?)
	placed:Callback(function(inst)
		root = inst
		if inst ~= nil then
			inst.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.MouseButton2 then
					openMenu()
				end
			end)
		end
	end)
	local arrowSide: State<UDim2> = style.Metrics.TextSize:Compute(function(self)
		local side = math.max(5, math.floor(self:Get() * 0.45 + 0.5))
		return UDim2.fromOffset(side, side)
	end)
	local function arrowGlyph(order: number?): ImageLabel
		return ImageLabel({
			Name = "Arrow",
			LayoutOrder = order,
			AnchorPoint = if order == nil then Vector2.new(0.5, 0.5) else nil,
			Position = if order == nil then UDim2.fromScale(0.5, 0.5) else nil,
			Size = arrowSide,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Image = style.Icons.DownTriangle,
			ImageColor3 = style.Color.Text,
			ImageTransparency = style.Transparency.Text,
		})
	end
	local parts: { Instance }
	if split then
		parts = {
			Button.Button({
				Text = props.Text,
				Icon = props.Icon,
				OnClick = props.OnClick,
				Disabled = props.Disabled,
				Hooks = props.Hooks,
				Style = style,
				Modifier = menuButtonBodyName,
			}),
			Button.arrowPart(style, openMenu, arrowGlyph(nil)),
		}
	else
		parts = {
			Button.withTrailing({
				Text = props.Text,
				Icon = props.Icon,
				OnClick = openMenu,
				Disabled = props.Disabled,
				Hooks = props.Hooks,
				Style = style,
				Modifier = menuButtonBodyName,
			}, false, arrowGlyph(3)),
		}
	end
	return Frame({
		menuButtonName,
		props.Modifier or q.None,
		placed,
		q.OnDestroyed(closeOpen),
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		UIListLayout({
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 1),
		}),
		q.Slot<<Instance>>(parts),
	})
end

function Menu.Menu(props: MenuProps): TextButton
	local parent = props.Scope
	local style = props.Style or (if parent then parent.Style else Style.default)
	local disabled = disabledState(props.Disabled)
	local factory = props.Children

	local isOpen: Source<boolean> = q.Source(false)
	-- the open popup of THIS menu (nil while closed)
	local popup: OverlayM.Popup? = nil
	-- assigned right after the element is built; read only from event handlers
	local item: TextButton? = nil

	local function closeRoot()
		local p = popup
		if p then
			p:Close()
		end
	end

	local function open()
		local anchor = item
		if popup or anchor == nil then
			return
		end
		if disabled and disabled:Get() then
			return
		end
		-- resolved now, not at construction: a rebuilt default overlay is picked up
		local overlay = if parent then parent.Overlay else (props.Overlay or Overlay.getDefault())
		if not overlay.Alive:Get() then
			return
		end
		if parent then
			-- a sibling's submenu makes way
			parent:CloseSubmenu()
		end
		-- the scope handed to this menu's children (fresh per open)
		local scope = newScope(overlay, style, if parent then parent.CloseAll else closeRoot)
		local pos, size = anchor.AbsolutePosition, anchor.AbsoluteSize
		local at = if parent then Vector2.new(pos.X + size.X, pos.Y) else Vector2.new(pos.X, pos.Y + size.Y)
		local disconnectEscape: (() -> ())? = nil
		local opened: OverlayM.Popup? = nil
		local newPopup = overlay:Open({
			Content = panel(style, factory(scope), nil, roomOf(overlay)),
			Position = at,
			-- (flipped above / to the left of its title or item when it does not fit - Overlay "STAYING ON SCREEN")
			AnchorRect = Rect.new(pos.X, pos.Y, pos.X + size.X, pos.Y + size.Y),
			-- only the root has the catcher: submenus sit above it, so a click inside the chain never reaches it
			CloseOnClickOutside = parent == nil,
			OnClose = function()
				popup = nil
				isOpen:Set(false)
				closeChildOf(scope)
				if parent and openChild[parent] == opened then
					openChild[parent] = nil
				end
				local off = disconnectEscape
				if off then
					disconnectEscape = nil
					off()
				end
				local bar = anchor.Parent
				local root = if bar ~= nil then openRootIn[bar] else nil
				if root ~= nil and root.Item == anchor then
					openRootIn[bar :: Instance] = nil
				end
			end,
		})
		opened = newPopup
		popup = newPopup
		isOpen:Set(true)
		if parent then
			openChild[parent] = newPopup
		else
			local bar = anchor.Parent
			disconnectEscape = PopupParts.whileOpen(anchor, scope.CloseAll, if bar ~= nil
				then function(input: InputObject)
					pressSwitch(bar, anchor, input)
				end
				else nil)
			if bar ~= nil then
				openRootIn[bar] = { Item = anchor, Close = closeRoot }
			end
		end
	end

	local function toggle()
		local p = popup
		if p then
			p:Close()
		else
			open()
		end
	end

	item = PopupParts.row({
		Style = style,
		Name = "Menu",
		Text = props.Text,
		Active = isOpen,
		Disabled = disabled,
		Arrow = parent ~= nil,
		Width = if parent then "Stretch" else nil,
		OnClick = if parent then open else toggle,
		-- nested menus open on hover; a bar item opens on hover only while another menu of its bar is open
		OnHover = if parent
			then open
			else function()
				local self = item
				local bar = if self ~= nil then self.Parent else nil
				local root = if bar ~= nil then openRootIn[bar] else nil
				if root ~= nil and root.Item ~= self then
					root.Close()
					open()
				end
			end,
		OnDestroyed = closeRoot,
	})
	if not parent then
		openTitle[item :: TextButton] = open
	end
	return item :: TextButton
end

local function closeThen(scope: MenuScope?, fn: () -> ()): () -> ()
	return function()
		if scope then
			scope.CloseAll()
		end
		fn()
	end
end

function Menu.MenuItem(props: MenuItemProps): TextButton
	local scope = props.Scope
	local style = props.Style or (if scope then scope.Style else Style.default)
	return PopupParts.row({
		Style = style,
		Name = "MenuItem",
		Hooks = props.Hooks,
		Text = props.Text,
		Shortcut = props.Shortcut,
		Disabled = disabledState(props.Disabled),
		Width = "Stretch",
		OnClick = if props.KeepOpen then props.OnClick else closeThen(scope, props.OnClick),
		OnHover = if scope
			then function()
				scope:CloseSubmenu()
			end
			else nil,
	})
end

function Menu.MenuToggle(props: MenuToggleProps): TextButton
	local scope = props.Scope
	local style = props.Style or (if scope then scope.Style else Style.default)
	if props.Value ~= nil and props.Checked ~= nil then
		Util.fail("MenuToggle", "give `Value` (a Source) or `Checked` (a State, controlled), not both")
	end
	local own: Source<boolean>? = if props.Value then q.Marker.toSource(props.Value) else nil
	if own == nil and props.Checked == nil then
		own = q.Source(false)
	end
	local shown: State<boolean> = if props.Checked then q.Marker.toState(props.Checked) else (own :: Source<boolean>)
	local onToggle = props.OnToggle
	local function flip()
		local nextValue = not shown:Get()
		if own then
			own:Set(nextValue)
		end
		if onToggle then
			onToggle(nextValue)
		end
	end
	return PopupParts.row({
		Style = style,
		Name = "MenuToggle",
		Hooks = props.Hooks,
		Text = props.Text,
		Shortcut = props.Shortcut,
		Checked = shown,
		Disabled = disabledState(props.Disabled),
		Width = "Stretch",
		OnClick = if props.KeepOpen then flip else closeThen(scope, flip),
		OnHover = if scope
			then function()
				scope:CloseSubmenu()
			end
			else nil,
	})
end

return Menu
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
