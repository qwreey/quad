--!strict
--[[
	M3 list: `ListItem` (one / two / three-line row) and `List` (the vertical container, static children or keyed data).

	    List({ Children = q.Slot<<Instance>>({ ListItem({ Headline = "Inbox", Leading = "rbxassetid://1", OnClick = open }),
	                                           Divider({ Inset = "Start" }), ListItem({ ... }) }) })
	    ListData({ Items = emails, Key = function(e) return e.Id end,
	               Render = function(email, index)       -- email: State<Email> (follows data edits), index: State<number>
	                   return ListItem({ Headline = email:Compute(...), LayoutOrder = index, OnClick = ... })
	               end })

	ListItem props (all `read`):
	  Headline    string | State<string>                       BodyLarge, onSurface (single line, truncated)
	  Supporting  (string | State<string>)?                    BodyMedium, onSurfaceVariant
	  Overline    (string | State<string>)?                    LabelSmall, onSurfaceVariant
	  Lines       number? (1, 2 or 3)    row height 56 / 72 / 88; default inferred (overline + supporting -> 3, either one -> 2, else 1).
	                             Supporting may take two lines in a three-line item WITHOUT an overline (truncated) - with an
	                             overline it is one line, as M3 (the three lines must fit 88 - 2 x 12 px); every other line is one line.
	  Leading     string | State<string> | Instance ?    an image asset id (ImageLabel, `LeadingSize` square, onSurfaceVariant)
	                             or a ready element (avatar, checkbox, ...) which becomes a static child of the row
	  LeadingSize number?        image size, default 24 (use 40 for avatars)
	  Trailing    string | State<string> | Instance ?    same, `TrailingText` is the M3 trailing supporting text (LabelSmall)
	  TrailingText (string | State<string>)?
	  OnClick     (() -> ())?    presence (at construction) makes the row a TextButton host with state layer + ripple
	  Selected    boolean | State<boolean>?   secondaryContainer fill, content onSecondaryContainer
	  Dragged     boolean | State<boolean>?   the row is being dragged (a reorderable `ListData` hands this State to `Render`):
	                             EVERY content role - headline, supporting, overline, leading / trailing image, trailing
	                             text - turns onTertiaryContainer (Compose ReorderListTokens.kt 22-47, the defaults of
	                             ListItemDefaults.kt 231-240). Content only: the tertiaryContainer fill, the shape and the
	                             shadow of a dragged row are drawn around the row by the list (ListReorder/), so the
	                             item's own `Selected` fill steps aside while dragged. Precedence, as Compose resolves
	                             every list color (ListItemDefaults.kt 751-835): disabled, then dragged, then selected.
	                             Same motion as the other color changes (Short4 / Standard).
	  Disabled    boolean | State<boolean>?   content onSurface @ 38 %, not clickable
	  LayoutOrder number | State<number>?     direct prop (the data form binds it to the row index)
	  Theme, Modifier, Hooks                   Modifier applies after the base style; Size is fixed by `Lines`; Hooks = array-part values
	Returns the host (Frame, or TextButton with `OnClick`).

	Instances at rest (one-line, headline only, no leading/trailing): host + UIPadding + UIListLayout + text column
	(Frame + UIListLayout + UIFlexItem) + Headline = 7; interactive +4 (state layer 3 + a `Content` frame that
	then carries the padding/layout/row children: the layer must be a direct child of a host with no UIPadding /
	UIListLayout, see Interactive.luau); each optional line / leading image +1; an Instance leading/trailing +1 wrapper. The row has no UICorner (M3 list rows are square).
	Text-column layout needs the engine UIFlexItem (`Fill`) so long text truncates instead of pushing the trailing
	element out; the mock has no layout so specs only check the properties.

	List props: `Children: Slot<Instance>?`, `Gap: number?` (default 0), `Theme`, `Modifier`, `LayoutOrder`, `Hooks`. The host
	is a Frame with a vertical UIListLayout, full width, AutomaticSize Y - put it in a ScrollingFrame for long lists.
	ListData props: Items State<{T}>, Key (item -> string | number, unique and stable - duplicate keys error, see
	`Slot:List`), Render (item State, index State -> Instance), Gap, Theme, Modifier. Rows are keyed and recycled: the
	row is built once per key (Render runs once); data edits update the `item` State, reorders update `index`. (+ `Hooks`)
	  OnReorder  ((from: number, to: number) -> ())?   presence (at construction) makes the list DRAG-TO-REORDER: every
	             row gets a drag handle at its end (and is wrapped - the rendered instance is no longer the List's direct
	             child, its own `LayoutOrder` is not needed); dragging a handle moves that row with the pointer while the
	             others give way, and the release calls `OnReorder(from, to)` - places from 1, `to` counted AFTER the move
	             (`table.insert(t, to, table.remove(t, from))`), never with `from == to`. The list does not edit `Items`:
	             set it in the callback (or when a server answers) and the rows settle in that order; leave it and they go
	             back after a moment. Everything else - sources, the waiting rule, keys, limits - is in ListReorder/init.luau.
	             Without `OnReorder` nothing of this exists (same instances as before).
	  Reordering State<boolean>?   (with `OnReorder`) the owner's "an answer is on its way": while true after a release the
	             rows stay where they were dropped, with no time limit; turning false with `Items` unchanged = refused, the
	             rows go back. Without it (or never true after the release) they go back after 1 s.
	  Render's third argument `dragged: State<boolean>` - true while that row is lifted (pointer drag or engaged by a
	             key); pass it to `ListItem`'s `Dragged`. Always false in a list without `OnReorder`. A two-parameter
	             `Render` keeps working.
]]

local Quad = require("./Quad")
local ThemeM = require("./Theme")
local UtilM = require("./Util")
local InteractiveM = require("./Interactive")
local TextM = require("./Text")
local StyleM = require("./Button/Style")
local ListReorderM = require("./ListReorder")
local KeyedSlotM = require("./KeyedSlot")

export type Text = string | Quad.StateMarker<string>
export type Slotted = string | Quad.StateMarker<string> | Instance
export type ItemProps = {
	read Headline: Text,
	read Supporting: Text?,
	read Overline: Text?,
	read Lines: number?,
	read Leading: Slotted?,
	read LeadingSize: number?,
	read Trailing: Slotted?,
	read TrailingText: Text?,
	read OnClick: (() -> ())?,
	read Selected: (boolean | Quad.StateMarker<boolean>)?,
	read Dragged: (boolean | Quad.StateMarker<boolean>)?,
	read Disabled: (boolean | Quad.StateMarker<boolean>)?,
	read LayoutOrder: (number | Quad.StateMarker<number>)?,
	read Theme: ThemeM.Theme?,
	read Modifier: Quad.ModifierInto<GuiObject>?,
	read Hooks: UtilM.Hooks?,
}
export type Props = {
	read Children: Quad.SlotMarker<Instance>?,
	read Gap: number?,
	read LayoutOrder: (number | Quad.StateMarker<number>)?,
	read Theme: ThemeM.Theme?,
	read Modifier: Quad.ModifierInto<Frame>?,
	read Hooks: UtilM.Hooks?,
}
export type DataProps<T> = {
	read Items: Quad.StateMarker<{ T }>,
	read Key: (item: T) -> string | number,
	read Render: (item: Quad.State<T>, index: Quad.State<number>, dragged: Quad.State<boolean>) -> Instance,
	read OnReorder: ((from: number, to: number) -> ())?,
	read Reordering: Quad.StateMarker<boolean>?,
	read Gap: number?,
	read LayoutOrder: (number | Quad.StateMarker<number>)?,
	read Theme: ThemeM.Theme?,
	read Modifier: Quad.ModifierInto<Frame>?,
	read Hooks: UtilM.Hooks?,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Theme = ThemeM(q)
local Util = UtilM(q)
local Interactive = InteractiveM(q)
local Text = TextM(q)
local Style = StyleM(q)
local ListReorder = ListReorderM(q)
local KeyedSlot = KeyedSlotM(q)

local Frame = q.Elem "Frame"
local ImageLabel = q.Elem "ImageLabel"
local TextButton = q.Elem "TextButton"
local TextLabel = q.Elem "TextLabel"
local UIFlexItem = q.Elem "UIFlexItem"
local UIListLayout = q.Elem "UIListLayout"
local UIPadding = q.Elem "UIPadding"
local FrameModifier = q.Modifier "Frame"
local TextButtonModifier = q.Modifier "TextButton"
local listName = FrameModifier():Name("List")
local itemFrameName = FrameModifier():Name("ListItem")
local itemButtonName = TextButtonModifier():Name("ListItem")




local Heights = { 56, 72, 88 }

local headlineStyle = Text.Label("BodyLarge")
local supportingStyle = Text.Label("BodyMedium")
local overlineStyle = Text.Label("LabelSmall")

local baseFrame = FrameModifier():BorderSizePixel(0)
local baseButton = TextButtonModifier():BorderSizePixel(0):AutoButtonColor(false):Text("")

local function label(name: string, style: any, text: Text, color: any, transparency: any, height: number, wrap: boolean, order: number): TextLabel
	return TextLabel {
		Name = name,
		style,
		Size = UDim2.new(1, 0, 0, height),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = text,
		TextColor3 = color,
		TextTransparency = transparency,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextWrapped = wrap,
		TextTruncate = Enum.TextTruncate.AtEnd,
		LayoutOrder = order,
	}
end

local function ListItem(props: ItemProps): GuiObject
	local theme = Theme.resolve(props.Theme)
	local disabled = Util.asState(props.Disabled)
	local selected = Util.asState(props.Selected)
	local dragged = Util.asState(props.Dragged)
	local interactive = props.OnClick ~= nil
	local hasSupporting = props.Supporting ~= nil
	local hasOverline = props.Overline ~= nil
	local lines: number = math.clamp(props.Lines or (if hasOverline and hasSupporting then 3 elseif hasOverline or hasSupporting then 2 else 1), 1, 3)
	local threeLine = lines == 3
	local height = Heights[lines]

	-- content roles: headline follows Selected, supporting/icons stay onSurfaceVariant; dragged -> everything
	-- onTertiaryContainer; disabled -> onSurface @ 38 %. Precedence disabled > dragged > selected (header "Dragged")
	local headlineRole: Quad.State<Color3> = Style.choose(
		dragged,
		theme.Raw.OnTertiaryContainer,
		Style.choose(selected, theme.Raw.OnSecondaryContainer, theme.Raw.OnSurface)
	)
	local variantRole: Quad.State<Color3> = Style.choose(
		dragged,
		theme.Raw.OnTertiaryContainer,
		Style.choose(selected, theme.Raw.OnSecondaryContainer, theme.Raw.OnSurfaceVariant)
	)
	local headlineColor = Style.disabledPick(disabled, headlineRole, theme.Raw.OnSurface)
	local variantColor = Style.disabledPick(disabled, variantRole, theme.Raw.OnSurface)
	local contentTransparency = Style.disabledNumber(disabled, 0, Style.DisabledContentTransparency)

	-- the selected fill; a dragged row's container is the list's (drawn around the item), so the item's own steps aside
	local containerTransparency: Quad.State<number> = selected:Compute(function(self, _prev, d)
		return if self:Get() and not d:Get() then 0 else 1
	end, dragged)
	local containerAnim = containerTransparency:Apply(Style.animation())

	-- text column
	local textParts: { Instance } = {}
	if hasOverline then
		table.insert(textParts, label("Overline", overlineStyle, props.Overline :: Text, variantColor, contentTransparency, 16, false, 1))
	end
	table.insert(textParts, label("Headline", headlineStyle, props.Headline, headlineColor, contentTransparency, 24, false, 2))
	if hasSupporting then
		-- two supporting lines only when there is no overline: the three-line row's 64 px content box (88 - 2 x 12) holds
		-- headline 24 + supporting 40, or overline 16 + headline 24 + supporting 20 - the overline + 40 px form is 80 px and
		-- runs out of the row onto its bottom edge (seen in Studio QA)
		-- Ref: 2026-10-07 feedback/consumer-kits-studio-qa-2026-10-07.md (2nd round)
		local twoLines = threeLine and not hasOverline
		table.insert(
			textParts,
			label("Supporting", supportingStyle, props.Supporting :: Text, variantColor, contentTransparency, if twoLines then 40 else 20, twoLines, 3)
		)
	end
	local column = Frame {
		Name = "Text",
		Size = UDim2.fromScale(0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = 2,
		UIListLayout { FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder },
		UIFlexItem { FlexMode = Enum.UIFlexMode.Fill },
		table.unpack(textParts),
	}

	local function side(name: string, v: Slotted?, size: number, order: number): Instance?
		if v == nil then
			return nil
		end
		if type(v) == "string" or q.isState(v) then
			return ImageLabel {
				Name = name,
				Size = UDim2.fromOffset(size, size),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Image = v :: Text,
				ImageColor3 = variantColor,
				ImageTransparency = contentTransparency,
				LayoutOrder = order,
			}
		end
		return Frame {
			Name = name,
			Size = UDim2.fromOffset(0, 0),
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = order,
			v :: Instance,
		}
	end
	local leading = side("Leading", props.Leading, props.LeadingSize or 24, 1)

	-- trailing: image/element and/or the trailing supporting text, in one row-end group only when both exist
	local trailing = side("Trailing", props.Trailing, 24, 3)
	local trailingText: Instance? = nil
	if props.TrailingText ~= nil then
		trailingText = TextLabel {
			Name = "TrailingText",
			overlineStyle,
			Size = UDim2.fromOffset(0, 16),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = props.TrailingText,
			TextColor3 = variantColor,
			TextTransparency = contentTransparency,
			LayoutOrder = if trailing then 4 else 3,
		}
	end
	local hasTrailing = trailing ~= nil or trailingText ~= nil

	local layout = UIListLayout {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = if threeLine then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 16),
	}
	local padding = UIPadding {
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, if hasTrailing then 16 else 24),
		PaddingTop = UDim.new(0, if threeLine then 12 else 0),
		PaddingBottom = UDim.new(0, if threeLine then 12 else 0),
	}
	local size = UDim2.new(1, 0, 0, height)

	if interactive then
		local fx = Interactive.new({ Theme = theme, Disabled = disabled, OnColor = theme.Color.OnSurface, Corner = UDim.new(0, 0) })
		local interactable: Quad.State<boolean> = Util.interactable(disabled)
		return TextButton {
			itemButtonName,
			baseButton,
			TextButtonModifier():Size(size),
			if props.Modifier then props.Modifier else q.None,
			fx.Hook,
			BackgroundColor3 = theme.Color.SecondaryContainer,
			BackgroundTransparency = containerAnim,
			LayoutOrder = props.LayoutOrder,
			Interactable = interactable,
			Activated = function()
				if props.OnClick and not Util.peekBool(disabled) then
					props.OnClick()
				end
			end,
			fx.Layer,
			Frame {
				Name = "Content",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				padding,
				layout,
				leading or q.None,
				column,
				trailing or q.None,
				trailingText or q.None,
			},
			table.unpack(Util.hooks(props.Hooks)),
		} :: GuiObject
	end

	return Frame {
		itemFrameName,
		baseFrame,
		FrameModifier():Size(size),
		if props.Modifier then props.Modifier else q.None,
		BackgroundColor3 = theme.Color.SecondaryContainer,
		BackgroundTransparency = containerAnim,
		LayoutOrder = props.LayoutOrder,
		padding,
		layout,
		leading or q.None,
		column,
		trailing or q.None,
		trailingText or q.None,
		table.unpack(Util.hooks(props.Hooks)),
	} :: GuiObject
end

local listBase = FrameModifier():Size(UDim2.fromScale(1, 0)):AutomaticSize(Enum.AutomaticSize.Y):BackgroundTransparency(1):BorderSizePixel(0)

local function container(
	theme: ThemeM.Theme?,
	gap: number?,
	order: (number | Quad.StateMarker<number>)?,
	modifier: Quad.ModifierInto<Frame>?,
	hooks: UtilM.Hooks?,
	content: Quad.SlotMarker<Instance>
): Frame
	return Frame {
		listName,
		listBase,
		modifier or q.None,
		LayoutOrder = order,
		UIListLayout {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, gap or 0),
		},
		content,
		table.unpack(Util.hooks(hooks)),
	}
end

local function List(props: Props?): Frame
	local p: Props = props or {}
	return container(p.Theme, p.Gap, p.LayoutOrder, p.Modifier, p.Hooks, p.Children or q.Slot({} :: { Instance }))
end


local function ListData<T>(props: DataProps<T>): Frame
	local onReorder = props.OnReorder
	if onReorder ~= nil then
		-- drag-to-reorder: the rows are wrapped and driven by ListReorder (its hooks go on the List host, before the caller's)
		local reorder = ListReorder.new({
			Items = props.Items :: any,
			Key = props.Key :: any,
			Render = props.Render :: any,
			OnReorder = onReorder,
			Reordering = props.Reordering,
			Gap = props.Gap,
			Theme = props.Theme,
		})
		local hooks = table.clone(reorder.Hooks)
		table.move(Util.hooks(props.Hooks), 1, #Util.hooks(props.Hooks), #hooks + 1, hooks)
		return container(props.Theme, props.Gap, props.LayoutOrder, props.Modifier, hooks, reorder.Slot)
	end
	-- `Render`'s third argument in a list that cannot be reordered: one never-true State for the whole list
	local neverDragged: Quad.State<boolean> = q.Source(false)
	local slot = KeyedSlot.new(props.Items, props.Key, function(item: Quad.State<T>, index: Quad.State<number>): Instance
		return props.Render(item, index, neverDragged)
	end)
	-- a keyed Slot is a manual-CRUD-free `:List` slot: the host owns it
	return container(props.Theme, props.Gap, props.LayoutOrder, props.Modifier, props.Hooks, slot)
end

return {
	List = List,
	ListItem = ListItem,
	ListData = ListData,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
