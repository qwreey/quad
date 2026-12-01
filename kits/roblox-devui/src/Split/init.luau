--!strict
--[[
	Split / Pane - the room of a window (or any frame) cut into PANES by seams the user drags (VS Code's views; not
	windows: no title bar, no tabs, never dragged elsewhere - the code decides the layout, the user only resizes and folds).

		Pane {
			Key: string?,                        -- its name in the SavedLayout (needed only to save its fold)
			Title: (string | State<string>)?,    -- given: a header row with this text (given or not is read once)
			MinSize: Vector2?,                   -- floor (default 2 x FrameHeight square), as Window's
			Collapsible: boolean?,               -- static: true = a header row with an arrow that folds the pane
			Collapsed: Source<boolean>?,         -- two-way: the arrow writes it; write it to fold / unfold (default internal)
			Visible: (boolean | State<boolean>)?, -- false = the pane is gone, its room goes as a fold's does (default true)
			Children: Slot<Instance>?,           -- the content (laid out top-down, as Window's)
			Style: Style?, Modifier: ModifierInto<Frame>?,
		}                                        -> Frame "Pane"
		Split {
			Key: string?,                        -- its name in the SavedLayout (needed only to save its ratio)
			Axis: SplitAxis | State<SplitAxis>,  -- "LeftRight" | "TopBottom"; may change (the panes are moved, never rebuilt)
			First: Instance,                     -- the left / top side: a Devui.Pane or Devui.Split, fixed at construction
			Second: Instance,                    -- the right / bottom side, the same
			InitialRatio: number?,               -- First's share at the start, strictly between 0 and 1 (default 0.5)
			SavedLayout: Source<SplitLayout?>?,  -- two-way, the outermost Split only: the saved state (below)
			Style: Style?, Modifier: ModifierInto<Frame>?,
		}                                        -> Frame "Split"

	InitialRatio is only where the seam starts: from then on the ratio the user drags to (and a SavedLayout's) wins.

	Splits nest two by two: three panes are two Splits (InitialRatio 1/3, then 1/2). The outermost Split fills its parent
	(`UDim2.fromScale(1, 1)`); inside a Window give it the height left over with a wrapper Frame holding a
	`UIFlexItem { FlexMode = Fill }` (as VirtualRows; a Modifier cannot carry that child). It lays everything out from its
	own AbsoluteSize: nothing shows until the engine has laid it out once. Under an ancestor UIScale the layout and a
	seam drag are divided by the scale (every Split holds an invisible Frame "Ruler" of known offsets; the outermost
	one's AbsoluteSize gives it), so the panes fit as they do at scale 1. A pane's content is a Frame "Content" in a
	vertical UIListLayout, clipped; it fills the pane under its header row.
	Ref: 2026-12-01 research/devui-panes-plan.md 1

	THE RULES are the window splits' (src/SplitRules.luau, one definition): a seam is kept so neither side goes below
	its floor (a split's floor: along its axis the sum of its sides', across the larger); floors that cannot both fit
	give way to 2 x FrameHeight; a pane folds only while the other side of its nearest split with something on screen
	holds an unfolded pane (else the arrow is not offered and an app's true is written back to false - the folds already
	there stay; when that stops holding the fold opens - of two folded sides the second).
	A split's ratio is a share: a resized outside moves every seam with it, and a seam stopped by a floor keeps its ratio.
	Two things differ from window splits (user decisions): Splits nested on ONE axis are one RUN (`A | (B | C)`), and
	room changes hands only between two neighbours of it - dragging a seam changes only the two items beside it, and a
	folded or hidden pane's room (a hidden one's with the gutter) goes to its neighbour across its own split (for a
	middle pane, its sibling's side); the rest keep their pixels (src/Split/Run.luau). Splits of the other axis inside
	a run move as one item. A folded or hidden pane comes back at its size: its split's ratio keeps that size in pixels
	through drags and hand-overs (only a resized outside scales it), and the neighbour gives the room back down to its
	floor.
	Ref: 2026-12-01 research/devui-panes-plan.md 1 (a seam changes only the two panes beside it, hiding is the same)

	THE LOOK. A pane with a Title or Collapsible has a header row (FrameHeight, the Header look); its content starts under
	it. A Collapsible pane's row has an arrow left of the title (down when open) and lights up under the pointer; a row
	of a Title alone has the title only (no arrow, no room for one) and pressing it does nothing. Folded along a top /
	bottom split a pane is that row; along a left | right split it is a bar FrameHeight wide (the Header look, an arrow
	pointing where it opens - the window's `WindowFoldBar` shape); pressing the bar unfolds it.
	Between two sides lies a gutter as thick as `WindowResizePadding` (along the axis) holding the "Splitter" (the
	ResizeGrip look, the window splitter's), dragged to move the seam; it is hidden while a pane next to it is folded.

	SAVING (devui never stores it; the app keeps it where it likes). The outermost Split's `SavedLayout` Source holds the
	state as a plain JSON-ready table, flat by name, so a slightly changed tree keeps what its names still find:
		SplitLayout = {
			Ratios = { [splitKey] = { LeftRight = 0.3, TopBottom = 0.6 } },   -- each axis keeps its own ratio
			Collapsed = { [paneKey] = true },                                 -- folded panes only
		}
	The Split writes the current state into it whenever it changes (a frozen table; a seam drag writes on every move -
	debounce an auto-save), and a value the app writes is applied: a named Split takes the Ratios it carries, a named
	pane is folded exactly when it is listed (the fold rule may refuse and write the state back). A value that moves a
	ratio is a saved arrangement and its folds hand no room over; one that moves none (only Collapsed, or the state as
	it was with a fold changed) folds as the arrow does. A value there at construction is the starting state. Names the
	tree does not have are ignored and dropped from the next state.
]]

local CommonM = require("./Common")
local InteractionM = require("./Interaction")
local Quad = require("./Quad")
local StyleM = require("./Style")
local TreeM = require("@self/Tree")
local UtilM = require("./Util")

type State<T> = Quad.State<T>
type StateMarker<T> = Quad.StateMarker<T>
type Source<T> = Quad.Source<T>
type SourceMarker<T> = Quad.SourceMarker<T>
type SlotMarker<T> = Quad.SlotMarker<T>
type Style = StyleM.Style
type FoldSide = TreeM.FoldSide
type PaneNode = TreeM.PaneNode
type SplitNode = TreeM.SplitNode
type Node = TreeM.Node

export type SplitAxis = TreeM.SplitAxis
-- the saved state's shape (header SAVING; its names are all in src/Split/Tree.luau's "saved state" region)
export type SplitLayout = TreeM.SplitLayout
export type PaneProps = {
	read Key: string?,
	read Title: (string | StateMarker<string>)?,
	read MinSize: Vector2?,
	read Collapsible: boolean?,
	read Collapsed: SourceMarker<boolean>?,
	read Visible: (boolean | StateMarker<boolean>)?,
	read Children: SlotMarker<Instance>?,
	read Style: Style?,
	read Modifier: Quad.ModifierInto<Frame>?,
}
export type SplitProps = {
	read Key: string?,
	read Axis: SplitAxis | StateMarker<SplitAxis>,
	read First: Instance,
	read Second: Instance,
	read InitialRatio: number?,
	read SavedLayout: SourceMarker<SplitLayout?>?,
	read Style: Style?,
	read Modifier: Quad.ModifierInto<Frame>?,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Common = CommonM(q)
local Interaction = InteractionM(q)
local Style = StyleM(q)
local Util = UtilM(q)
local Tree = TreeM(q)
local walkTree = Tree.walkTree
local requestLayout = Tree.requestLayout

local Frame = q.Elem "Frame"
local ImageLabel = q.Elem "ImageLabel"
local TextButton = q.Elem "TextButton"
local TextLabel = q.Elem "TextLabel"
local UIListLayout = q.Elem "UIListLayout"
local UIPadding = q.Elem "UIPadding"
local FrameModifier = q.Modifier "Frame"
local paneName = FrameModifier():Name("Pane")
local splitName = FrameModifier():Name("Split")

-- the node behind each Pane / Split frame: a Split finds its children's through their instances
local nodeOf: { [any]: Node } = setmetatable({}, { __mode = "k" }) :: any


--#region the instances
local function flag(v: (boolean | StateMarker<boolean>)?, default: boolean): State<boolean>
	if v == nil then
		return q.Source(default)
	elseif type(v) == "boolean" then
		return q.Source(v)
	end
	return q.Marker.toState(v)
end

local function checkAxis(axis: any)
	if axis ~= "LeftRight" and axis ~= "TopBottom" then
		Util.fail("Split", `Axis must be "LeftRight" or "TopBottom", got {tostring(axis)}`)
	end
end

-- the header row of a Collapsible pane (Title or not): the arrow folds / unfolds it (offered only where the fold rule
-- allows)
local function paneHeader(p: PaneNode, title: (string | StateMarker<string>)?): TextButton
	local style = p.Style
	local metrics = style.Metrics
	local hover = Interaction.hover()
	local look = Common.headerLook(style, hover, nil, true)
	local shown: State<boolean> = p.Fold:Compute(function(self)
		local f = self:Get()
		return f ~= "Left" and f ~= "Right"
	end)
	local downIcon, rightIcon = style.Icons.DownTriangle, style.Icons.RightTriangle
	local icon: State<string> = p.Fold:Compute(function(self)
		return if self:Get() == nil then downIcon else rightIcon
	end)
	local rowSize: State<UDim2> = style.FrameHeight:Compute(function(self)
		return UDim2.new(1, 0, 0, self:Get())
	end)
	-- the arrow sits left of the text, inside the left padding (as Tree's)
	local padLeft: State<UDim> = metrics.TextSize:Compute(function(self, _prev, framePad, inner)
		return UDim.new(0, framePad:Get().X + self:Get() + inner:Get().X)
	end, metrics.FramePadding, metrics.ItemInnerSpacing)
	local arrowPos: State<UDim2> = metrics.TextSize:Compute(function(self, _prev, inner)
		return UDim2.new(0, -(self:Get() + inner:Get().X), 0.5, 0)
	end, metrics.ItemInnerSpacing)
	local arrowSize: State<UDim2> = metrics.TextSize:Compute(function(self)
		return UDim2.fromOffset(self:Get(), self:Get())
	end)
	local padX = Util.pxX(metrics.FramePadding)

	return TextButton({
		hover.Hook,
		q.Effect(function()
			if not shown:Get() then
				hover.Reset()
			end
		end, shown),
		Name = "Header",
		Size = rowSize,
		Visible = shown,
		Text = title or "",
		FontFace = metrics.TextFont,
		TextSize = metrics.TextSize,
		TextColor3 = style.Color.Text,
		TextTransparency = style.Transparency.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundColor3 = look.Color,
		BackgroundTransparency = look.Transparency,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Activated = function()
			if p.Collapsed:Get() then
				p.Collapsed:Set(false)
			elseif p.Foldable:Get() then
				p.Collapsed:Set(true)
			end
		end,
		UIPadding({ PaddingLeft = padLeft, PaddingRight = padX }),
		ImageLabel({
			Name = "Arrow",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = arrowPos,
			Size = arrowSize,
			Visible = p.Foldable,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Image = icon,
			ImageColor3 = style.Color.Text,
			ImageTransparency = style.Transparency.Text,
		}),
	})
end

-- the header row of a pane with a Title that is not Collapsible: the title only, at rest, never pressed
local function paneTitleRow(style: Style, title: string | StateMarker<string>): TextLabel
	local metrics = style.Metrics
	local rowSize: State<UDim2> = style.FrameHeight:Compute(function(self)
		return UDim2.new(1, 0, 0, self:Get())
	end)
	local padX = Util.pxX(metrics.FramePadding)

	return TextLabel({
		Name = "Header",
		Size = rowSize,
		Text = title,
		FontFace = metrics.TextFont,
		TextSize = metrics.TextSize,
		TextColor3 = style.Color.Text,
		TextTransparency = style.Transparency.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundColor3 = style.Color.Header,
		BackgroundTransparency = style.Transparency.Header,
		BorderSizePixel = 0,
		UIPadding({ PaddingLeft = padX, PaddingRight = padX }),
	})
end

-- a pane folded along a left | right split: a bar with the arrow pointing where it opens; pressing it unfolds
local function paneFoldBar(p: PaneNode): TextButton
	local style = p.Style
	local hover = Interaction.hover()
	local look = Common.headerLook(style, hover, nil, true)
	local shown: State<boolean> = p.Fold:Compute(function(self)
		local f = self:Get()
		return f == "Left" or f == "Right"
	end)
	local rotation: State<number> = p.Fold:Compute(function(self)
		return if self:Get() == "Right" then 180 else 0
	end)
	local arrowSize: State<UDim2> = style.FrameHeight:Compute(function(self)
		local s = math.floor(self:Get() * 0.6)
		return UDim2.fromOffset(s, s)
	end)
	-- (in the middle of the top row, where the header's arrow would be)
	local arrowPos: State<UDim2> = style.FrameHeight:Compute(function(self)
		return UDim2.new(0.5, 0, 0, math.floor(self:Get() / 2))
	end)

	return TextButton({
		hover.Hook,
		q.Effect(function()
			if not shown:Get() then
				hover.Reset()
			end
		end, shown),
		Name = "FoldBar",
		Size = UDim2.fromScale(1, 1),
		Visible = shown,
		Active = true,
		AutoButtonColor = false,
		BackgroundColor3 = look.Color,
		BackgroundTransparency = look.Transparency,
		BorderSizePixel = 0,
		Text = "",
		Activated = function()
			p.Collapsed:Set(false)
		end,
		ImageLabel({
			Name = "Arrow",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = arrowPos,
			Size = arrowSize,
			Rotation = rotation,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Image = style.Icons.RightTriangle,
			ImageColor3 = style.Color.Text,
			ImageTransparency = style.Transparency.Text,
		}),
	})
end

local function Pane(props: PaneProps): Frame
	local key = props.Key
	if key ~= nil and type(key) ~= "string" then
		Util.fail("Pane", `Key must be a string (its name in the SavedLayout), got {typeof(key)}`)
	end
	local minSize = props.MinSize
	if minSize ~= nil and typeof(minSize) ~= "Vector2" then
		Util.fail("Pane", `MinSize must be a Vector2, got {typeof(minSize)}`)
	end
	local style = props.Style or Style.default
	local collapsible = props.Collapsible == true
	local p: PaneNode = {
		Kind = "Pane",
		Key = key,
		MinSize = minSize,
		Collapsible = collapsible,
		Collapsed = if props.Collapsed then q.Marker.toSource(props.Collapsed) else q.Source(false),
		Visible = flag(props.Visible, true),
		Style = style,
		Parent = nil,
		Box = nil,
		Position = q.Source(UDim2.new()),
		Size = q.Source(UDim2.new()),
		Shown = q.Source(false),
		Fold = q.Source(nil :: FoldSide?),
		Foldable = q.Source(false),
	}
	local open: State<boolean> = p.Fold:Compute(function(self)
		return self:Get() == nil
	end)
	-- the content starts under the header row; whether there is one is fixed at construction
	local title = props.Title
	local header = if collapsible then paneHeader(p, title) elseif title ~= nil then paneTitleRow(style, title) else nil
	local contentPosition: State<UDim2> = style.FrameHeight:Compute(function(self)
		return UDim2.fromOffset(0, if header then self:Get() else 0)
	end)
	local contentSize: State<UDim2> = style.FrameHeight:Compute(function(self)
		return UDim2.new(1, 0, 1, if header then -self:Get() else 0)
	end)
	local function changed()
		requestLayout(p)
	end

	local frame = Frame({
		paneName,
		props.Modifier or q.None,
		-- (an Effect: the layout pass may write Collapsed back - the fold rule - while this runs)
		q.Effect(changed, p.Collapsed),
		p.Visible:Observer(changed),
		style.FrameHeight:Observer(changed),
		Position = p.Position,
		Size = p.Size,
		Visible = p.Shown,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		header or q.None,
		if collapsible then paneFoldBar(p) else q.None,
		Frame({
			Name = "Content",
			Position = contentPosition,
			Size = contentSize,
			Visible = open,
			ClipsDescendants = true,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			UIListLayout({
				FillDirection = Enum.FillDirection.Vertical,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = Util.pxY(style.Metrics.ItemSpacing),
			}),
			props.Children or q.None,
		}),
	})
	nodeOf[frame] = p
	return frame
end

-- the node behind a Split's First / Second: it must be a Pane or Split frame
local function sideNode(field: string, side: Instance?): Node
	local node = if side ~= nil then nodeOf[side :: any] else nil
	if node == nil then
		Util.fail("Split", `{field} must be a Devui.Pane or Devui.Split, got {typeof(side)}`)
	end
	-- (found: Util.fail does not return)
	return node :: Node
end

-- a Split's two sides: Pane / Split frames, and no Key twice in the tree
local function adopt(s: SplitNode, firstSide: Instance?, secondSide: Instance?): (Node, Node)
	local first = sideNode("First", firstSide)
	local second = sideNode("Second", secondSide)
	for _, child in { first, second } do
		if child.Kind == "Split" and child.Layout ~= nil then
			Util.fail("Split", "SavedLayout goes on the outermost Split only")
		end
	end
	first.Parent = s
	second.Parent = s

	local seen: { [string]: boolean } = {}
	local function claim(n: Node)
		local key = n.Key
		if key ~= nil then
			local id = `{n.Kind}:{key}`
			if seen[id] then
				Util.fail("Split", `{n.Kind} Key "{key}" is used twice in one Split tree`)
			end
			seen[id] = true
		end
	end
	walkTree(first, claim)
	walkTree(second, claim)
	claim(s)
	return first, second
end

local function Split(props: SplitProps): Frame
	local key = props.Key
	if key ~= nil and type(key) ~= "string" then
		Util.fail("Split", `Key must be a string (its name in the SavedLayout), got {typeof(key)}`)
	end
	local ratio = props.InitialRatio or 0.5
	if type(ratio) ~= "number" or ratio <= 0 or ratio >= 1 then
		Util.fail("Split", `InitialRatio must be a number strictly between 0 and 1, got {tostring(ratio)}`)
	end
	local axisProp = props.Axis
	local axis: State<SplitAxis>
	if type(axisProp) == "string" then
		checkAxis(axisProp)
		axis = q.Source(axisProp)
	else
		axis = q.Marker.toState(axisProp)
	end
	local style = props.Style or Style.default

	local s: SplitNode = {
		Kind = "Split",
		Key = key,
		Axis = axis,
		Ratios = { LeftRight = ratio, TopBottom = ratio },
		First = nil :: any,
		Second = nil :: any,
		Style = style,
		Parent = nil,
		Box = nil,
		Drag = nil,
		Position = q.Source(UDim2.new()),
		Size = q.Source(UDim2.fromScale(1, 1)),
		Shown = q.Source(true),
		HandlePosition = q.Source(UDim2.new()),
		HandleSize = q.Source(UDim2.new()),
		HandleShown = q.Source(false),
		Measured = q.Source(Vector2.zero),
		Ruler = q.Source(Vector2.zero),
		Layout = if props.SavedLayout then q.Marker.toSource(props.SavedLayout) else nil,
		Busy = false,
		Again = false,
		Writing = false,
		SkipTransfer = false,
	}
	local firstSide, secondSide = props.First, props.Second
	s.First, s.Second = adopt(s, firstSide, secondSide)
	local function changed()
		requestLayout(s)
	end
	local function relayoutRoot()
		if s.Parent == nil then
			Tree.relayout(s)
		end
	end

	-- the saved state: applied at construction and whenever the app writes it (not our own writes). Checked in an
	-- Observer, so a bad one raises at the app's write; applied in an Effect, because the layout pass writes the state
	-- back (corrected by the fold rule) while it runs
	local layout = s.Layout
	local layoutCheck = if layout
		then layout:Observer(function(self)
			local value = self:Get()
			if not s.Writing and value ~= nil then
				Tree.checkLayout(value)
			end
		end)
		else q.None
	local layoutWatch = if layout
		then q.Effect(function()
			local value = layout:Get()
			if not s.Writing and value ~= nil then
				Tree.batch(s, function()
					Tree.applyLayout(s, value)
				end)
			end
		end, layout)
		else q.None

	-- the splitter
	local hover = Interaction.hover()
	local look = Style.interactive(style, "ResizeGrip", hover.Hovered, hover.Pressed)
	local drag = Interaction.drag({
		Enabled = s.HandleShown,
		OnBegin = function()
			s.Drag = Tree.beginDrag(s)
		end,
		OnMove = function(_x, _y, dx, dy)
			Tree.moveDrag(s, dx, dy)
		end,
		OnEnd = function()
			s.Drag = nil
		end,
	})

	local frame = Frame({
		splitName,
		props.Modifier or q.None,
		q.Out "Frame" "AbsoluteSize" (s.Measured),
		-- (only the outermost Split lays the tree out from its size and its Ruler's)
		s.Measured:Observer(relayoutRoot),
		s.Ruler:Observer(relayoutRoot),
		axis:Observer(function(self)
			checkAxis(self:Get())
			changed()
		end),
		style.Metrics.WindowResizePadding:Observer(changed),
		layoutCheck,
		layoutWatch,
		Position = s.Position,
		Size = s.Size,
		Visible = s.Shown,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		firstSide,
		secondSide,
		-- screen pixels per unit under an ancestor UIScale: an invisible square of known offsets, measured
		Frame({
			q.Out "Frame" "AbsoluteSize" (s.Ruler),
			Name = "Ruler",
			Size = UDim2.fromOffset(Tree.RULER, Tree.RULER),
			Visible = false,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		}),
		TextButton({
			hover.Hook,
			drag.Hook,
			q.Effect(function()
				if not s.HandleShown:Get() then
					hover.Reset()
				end
			end, s.HandleShown),
			Name = "Splitter",
			Position = s.HandlePosition,
			Size = s.HandleSize,
			ZIndex = 2,
			Visible = s.HandleShown,
			Active = true,
			AutoButtonColor = false,
			BackgroundColor3 = look.Color,
			BackgroundTransparency = look.Transparency,
			BorderSizePixel = 0,
			Text = "",
		}),
	})
	nodeOf[frame] = s
	return frame
end
--#endregion the instances

return {
	Pane = Pane,
	Split = Split,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
