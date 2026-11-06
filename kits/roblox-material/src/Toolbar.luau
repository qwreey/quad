--!strict
--[[
	M3 Expressive floating toolbars — Compose material3 `HorizontalFloatingToolbar` / `VerticalFloatingToolbar`, both forms
	(with leading / trailing content, and with a floating action button) (androidx/androidx@40ff481 compose/material3/
	material3/src/commonMain/kotlin/androidx/compose/material3/FloatingToolbar.kt 175-487 the public functions, 632-1161
	FloatingToolbarDefaults, 1476-1935 the four layouts; tokens FloatingToolbarTokens.kt; MDC material-components/
	material-components-android@60ff094 docs/components/FloatingToolbar.md). The docked toolbar is `FlexibleBottomAppBar`
	(AppBar/Bottom.luau — Compose's name for it).

	    local expanded = q.Source(true)
	    Material.HorizontalFloatingToolbar({
	        Expanded = expanded,
	        LeadingContent = { { Icon = "rbxassetid://…", Label = "Bold", Checked = bold, OnCheckedChange = setBold } },
	        Content = { { Icon = "rbxassetid://…", Label = "Edit", OnClick = edit } },
	        TrailingContent = { … },
	    })
	    Material.VerticalFloatingToolbar({ Expanded = expanded, Colors = "Vibrant", Content = { … },
	        FloatingActionButton = { Icon = "rbxassetid://…", OnClick = add } })

	Props (`read`):
	  Expanded        boolean | State<boolean>          Compose `expanded`: shows the leading / trailing content; with a FAB the
	                                                    whole toolbar
	  Colors          ("Standard" | "Vibrant")?          standardFloatingToolbarColors (default): container surfaceContainer,
	                                                    icons onSurface, FAB primaryContainer; vibrantFloatingToolbarColors:
	                                                    container primaryContainer, icons onPrimaryContainer, FAB
	                                                    tertiaryContainer (defaultFloatingToolbar*Colors 1108-1142)
	  Content         { AppBarAction | Instance }        the main content (AppBar/Actions.luau — data becomes 48 px icon buttons)
	  LeadingContent, TrailingContent   { ... }?          shown only while expanded (no-FAB form)
	  FloatingActionButton  { Icon, OnClick }?           the FAB form (Compose's overload with `floatingActionButton`;
	                                                    Leading / TrailingContent are not used there); a kit FAB in the
	                                                    toolbar's FAB colors
	  FloatingActionButtonPosition  "Start" | "End" (horizontal, default End) / "Top" | "Bottom" (vertical, default Bottom)
	  Overlay, LayoutOrder, Theme, Modifier (Frame — position the toolbar with it; Compose's samples float it 16 from the
	  screen edge: FloatingToolbarDefaults.ScreenOffset), Hooks
	Returns the toolbar host Frame (its Size follows the content and the motion).

	NO-FAB FORM (HorizontalFloatingToolbarLayout 1476-1560): 64 thick (ContainerSize, heightIn / widthIn min), corner full
	(ContainerShape), padding 8 on all sides (ContentPadding), no shadow (ContainerExpanded/CollapsedElevation Level0); the
	leading content, the content, the trailing content in a row (column). Collapsing shrinks the leading / trailing groups
	to nothing (AnimatedVisibility expand / shrink — horizontal: leading revealed from its start, trailing from its end;
	vertical: leading from its bottom, trailing from its top), the content stays.
	FAB FORM (HorizontalFloatingToolbarWithFabLayout 1563-1695): the toolbar and the FAB 8 apart (ToolbarToFabGap) in an 80
	thick box; expanded: the toolbar at its full length and a 56 FAB (FabBaselineTokens), collapsed: no toolbar and an 80 FAB
	(FabMediumTokens) — FabSizeRange.lerp(1 - progress); the toolbar shrinks toward the FAB, its content staying at the toolbar's
	start (top) and clipped; its shadow goes from Level1 (expanded, ContainerExpandedElevationWithFab) to none.
	MOTION: one expanded progress (FloatingToolbarDefaults.animationSpec = the FastSpatial spring -> Navigation/Motion.luau,
	Short3 0.15 s) drives every size and offset.
	Not here: the scroll behavior (exitAlways), the touch-exploration rule (the kit has no TalkBack), the balanced minimum
	padding (minimumInteractiveBalancedPadding), the overflow by width.
	Instances: no-FAB = Frame + UICorner + 3 groups x (clip Frame + Row + UIListLayout) + the actions (the empty groups are
	left out); FAB = Frame + Toolbar (+ UICorner + UIShadow) + Clip + Row (+ UIListLayout) + the actions + the FAB (7).
]]

local Quad = require("./Quad")
local Tokens = require("./Tokens")
local ThemeM = require("./Theme")
local UtilM = require("./Util")
local Icons = require("./Icons")
local ElevationM = require("./Elevation")
local FABM = require("./Button/FAB")
local OverlayM = require("./Overlay")
local ActionsM = require("./AppBar/Actions")
local MotionM = require("./Navigation/Motion")
local ColorTokens = require("./Tokens/Color")

export type Colors = "Standard" | "Vibrant"
export type Fab = {
	read Icon: string,
	read OnClick: (() -> ())?,
}
export type HorizontalProps = {
	read Expanded: boolean | Quad.StateMarker<boolean>,
	read Colors: Colors?,
	read Content: { ActionsM.Entry },
	read LeadingContent: { ActionsM.Entry }?,
	read TrailingContent: { ActionsM.Entry }?,
	read FloatingActionButton: Fab?,
	read FloatingActionButtonPosition: ("Start" | "End")?,
	read Overlay: OverlayM.Overlay?,
	read LayoutOrder: (number | Quad.StateMarker<number>)?,
	read Theme: ThemeM.Theme?,
	read Modifier: Quad.ModifierInto<Frame>?,
	read Hooks: UtilM.Hooks?,
}
export type VerticalProps = {
	read Expanded: boolean | Quad.StateMarker<boolean>,
	read Colors: Colors?,
	read Content: { ActionsM.Entry },
	read LeadingContent: { ActionsM.Entry }?,
	read TrailingContent: { ActionsM.Entry }?,
	read FloatingActionButton: Fab?,
	read FloatingActionButtonPosition: ("Top" | "Bottom")?,
	read Overlay: OverlayM.Overlay?,
	read LayoutOrder: (number | Quad.StateMarker<number>)?,
	read Theme: ThemeM.Theme?,
	read Modifier: Quad.ModifierInto<Frame>?,
	read Hooks: UtilM.Hooks?,
}
type Common = {
	Expanded: boolean | Quad.StateMarker<boolean>,
	Colors: Colors?,
	Content: { ActionsM.Entry },
	LeadingContent: { ActionsM.Entry }?,
	TrailingContent: { ActionsM.Entry }?,
	FloatingActionButton: Fab?,
	FabAtStart: boolean,
	Overlay: OverlayM.Overlay?,
	LayoutOrder: (number | Quad.StateMarker<number>)?,
	Theme: ThemeM.Theme?,
	Modifier: Quad.ModifierInto<Frame>?,
	Hooks: UtilM.Hooks?,
}
type Palette = { Container: ColorTokens.Role, Content: ColorTokens.Role, Fab: "Primary" | "Tertiary" }

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Theme = ThemeM(q)
local Util = UtilM(q)
local Elevation = ElevationM(q)
local FAB = FABM(q)
local Overlay = OverlayM(q)
local Actions = ActionsM(q)
local Motion = MotionM(q)

local Frame = q.Elem "Frame"
local UIListLayout = q.Elem "UIListLayout"
local FrameModifier = q.Modifier "Frame"
local TextButtonModifier = q.Modifier "TextButton"





local THICK = 64 -- FloatingToolbarTokens.ContainerHeight
local PAD = 8 -- ContainerLeadingSpace / TrailingSpace
local ITEM = Actions.SIZE -- 48: the content's cross size (64 - 2 x 8)
local GAP = 8 -- ToolbarToFabGap
local FAB_MIN = 56 -- FabBaselineTokens.ContainerWidth
local FAB_MAX = 80 -- FabMediumTokens.ContainerWidth

local Palettes: { [Colors]: Palette } = {
	Standard = { Container = "SurfaceContainer", Content = "OnSurface", Fab = "Primary" },
	Vibrant = { Container = "PrimaryContainer", Content = "OnPrimaryContainer", Fab = "Tertiary" },
}

local function toolbar(name: string, vertical: boolean, props: Common): Frame
	local theme = Theme.resolve(props.Theme)
	local colors: Colors = props.Colors or "Standard"
	local palette = Palettes[colors]
	local axis: "X" | "Y" = if vertical then "Y" else "X"
	local expanded = Util.asState(props.Expanded)
	local e, motion = Motion.progress(expanded, Tokens.Motion.Duration.Short3)
	local corner = Tokens.Shape.corner("Full")
	local opts: ActionsM.Options = { Theme = theme, Color = theme.Raw[palette.Content], Overlay = props.Overlay }

	-- a group of entries laid out along the axis
	local function row(list: { Instance }, length: number, anchor: Vector2, position: UDim2): Frame
		return Frame {
			Name = "Row",
			AnchorPoint = anchor,
			Position = position,
			Size = if vertical then UDim2.fromOffset(ITEM, length) else UDim2.fromOffset(length, ITEM),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			UIListLayout {
				FillDirection = if vertical then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
			},
			q.Slot<<Instance>>(list),
		}
	end
	-- a size / position on the main axis (`along`) and the cross axis (`across`)
	local function size2(along: number, across: number): UDim2
		return if vertical then UDim2.fromOffset(across, along) else UDim2.fromOffset(along, across)
	end
	local function pos2(along: number, across: number): UDim2
		return if vertical then UDim2.fromOffset(across, along) else UDim2.fromOffset(along, across)
	end

	local content, contentLength = Actions.build(props.Content, opts, axis)

	local spec = props.FloatingActionButton
	if spec == nil then
		local leading, leadLength = Actions.build(props.LeadingContent or {}, opts, axis)
		local trailing, trailLength = Actions.build(props.TrailingContent or {}, opts, axis)
		local hostSize: Quad.State<UDim2> = e:Compute(function(self)
			local p = self:Get()
			return size2(math.round(PAD + (leadLength + trailLength) * p + contentLength + PAD), THICK)
		end)
		local shown: Quad.State<boolean> = e:Compute(function(self)
			return self:Get() > 0
		end)
		-- a clipped group that grows with the progress; `far` = its content is anchored at the group's far end
		local function group(groupName: string, list: { Instance }, length: number, at: (p: number) -> number, far: boolean): Instance
			if #list == 0 then
				return q.None :: any
			end
			local clipSize: Quad.State<UDim2> = e:Compute(function(self)
				return size2(math.round(length * self:Get()), ITEM)
			end)
			local clipPos: Quad.State<UDim2> = e:Compute(function(self)
				return pos2(math.round(at(self:Get())), PAD)
			end)
			local anchor = if far then (if vertical then Vector2.new(0, 1) else Vector2.new(1, 0)) else Vector2.new(0, 0)
			local position = if far then (if vertical then UDim2.fromScale(0, 1) else UDim2.fromScale(1, 0)) else UDim2.new()
			return Frame {
				Name = groupName,
				Position = clipPos,
				Size = clipSize,
				Visible = shown,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ClipsDescendants = true,
				row(list, length, anchor, position),
			}
		end
		local contentPos: Quad.State<UDim2> = e:Compute(function(self)
			return pos2(math.round(PAD + leadLength * self:Get()), PAD)
		end)
		return Frame {
			Util.frameName(name),
			FrameModifier():Size(hostSize),
			BackgroundColor3 = theme.Color[palette.Container],
			BorderSizePixel = 0,
			LayoutOrder = props.LayoutOrder,
			props.Modifier or q.None,
			motion,
			UICorner = corner,
			-- horizontal: leading revealed from its start, trailing from its end; vertical: leading from its bottom, trailing
			-- from its top (FloatingToolbar.kt 1515-1557 / 1738-1781)
			group("Leading", leading, leadLength, function(_p: number): number
				return PAD
			end, vertical),
			Frame {
				Name = "Content",
				Position = contentPos,
				Size = size2(contentLength, ITEM),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				row(content, contentLength, Vector2.new(0, 0), UDim2.new()),
			},
			group("Trailing", trailing, trailLength, function(p: number): number
				return PAD + leadLength * p + contentLength
			end, not vertical),
			table.unpack(Util.hooks(props.Hooks)),
		}
	end

	-- FAB form
	local maxLength = PAD + contentLength + PAD
	local total = maxLength + GAP + FAB_MIN
	local fabAtStart = props.FabAtStart
	local toolbarSize: Quad.State<UDim2> = e:Compute(function(self)
		return size2(math.round(maxLength * self:Get()), THICK)
	end)
	local toolbarPos: Quad.State<UDim2> = e:Compute(function(self)
		local current = math.round(maxLength * self:Get())
		local at = if fabAtStart then total - maxLength else maxLength - current
		return pos2(at, (FAB_MAX - THICK) / 2)
	end)
	local fabSizeNow: Quad.State<number> = e:Compute(function(self)
		return math.round(FAB_MIN + (FAB_MAX - FAB_MIN) * (1 - self:Get()))
	end)
	local fabSize: Quad.State<UDim2> = fabSizeNow:Compute(function(self)
		return UDim2.fromOffset(self:Get(), self:Get())
	end)
	local fabPos: Quad.State<UDim2> = fabSizeNow:Compute(function(self)
		local s = self:Get()
		return pos2(if fabAtStart then 0 else total - s, (FAB_MAX - s) / 2)
	end)
	local level: Quad.State<number> = e:Compute(function(self)
		return self:Get()
	end)
	return Frame {
		Util.frameName(name),
		FrameModifier():Size(size2(total, FAB_MAX)),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = props.LayoutOrder,
		props.Modifier or q.None,
		motion,
		Frame {
			Name = "Toolbar",
			Position = toolbarPos,
			Size = toolbarSize,
			BackgroundColor3 = theme.Color[palette.Container],
			BorderSizePixel = 0,
			UICorner = corner,
			Elevation.Shadow({ Level = level, Theme = theme }),
			Frame {
				Name = "Clip",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ClipsDescendants = true,
				-- the content stays at the toolbar's start (top) and is clipped (a scrolling Row / Column in Compose)
				row(content, contentLength, Vector2.new(0, 0), pos2(PAD, PAD)),
			},
		},
		FAB({
			Icon = Icons.imageOf(spec.Icon),
			Color = palette.Fab,
			Theme = theme,
			OnClick = spec.OnClick,
			Modifier = TextButtonModifier():Size(fabSize):Position(fabPos),
		}),
		table.unpack(Util.hooks(props.Hooks)),
	}
end

local function HorizontalFloatingToolbar(props: HorizontalProps): Frame
	return toolbar("HorizontalFloatingToolbar", false, {
		Expanded = props.Expanded,
		Colors = props.Colors,
		Content = props.Content,
		LeadingContent = props.LeadingContent,
		TrailingContent = props.TrailingContent,
		FloatingActionButton = props.FloatingActionButton,
		FabAtStart = props.FloatingActionButtonPosition == "Start",
		Overlay = props.Overlay,
		LayoutOrder = props.LayoutOrder,
		Theme = props.Theme,
		Modifier = props.Modifier,
		Hooks = props.Hooks,
	})
end

local function VerticalFloatingToolbar(props: VerticalProps): Frame
	return toolbar("VerticalFloatingToolbar", true, {
		Expanded = props.Expanded,
		Colors = props.Colors,
		Content = props.Content,
		LeadingContent = props.LeadingContent,
		TrailingContent = props.TrailingContent,
		FloatingActionButton = props.FloatingActionButton,
		FabAtStart = props.FloatingActionButtonPosition == "Top",
		Overlay = props.Overlay,
		LayoutOrder = props.LayoutOrder,
		Theme = props.Theme,
		Modifier = props.Modifier,
		Hooks = props.Hooks,
	})
end

return {
	HorizontalFloatingToolbar = HorizontalFloatingToolbar,
	VerticalFloatingToolbar = VerticalFloatingToolbar,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
