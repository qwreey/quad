--!strict
--[[
	The bottom sheet surface both bottom sheets share (BottomSheetScaffold's StandardBottomSheet and ModalBottomSheet's
	BottomSheet — Compose material3 androidx/androidx@40ff481 compose/material3/material3/src/commonMain/kotlin/androidx/
	compose/material3/BottomSheetScaffold.kt 241-449 and BottomSheet.kt 186-406): the sliding Surface, its drag handle, its
	anchors and its drag gesture. Not exported; the two public components configure it.

	GEOMETRY (Compose `draggableAnchors`): the surface is as wide as the host up to `MaxWidth` (BottomSheetDefaults.
	SheetMaxWidth 640, SheetDefaults.kt 536) and centered (`widthIn(max).fillMaxWidth()`, the scaffold's `sheetOffsetX`
	and the modal's `Alignment.TopCenter`); its height is the drag handle box (48, when shown) + the content's laid-out
	height, at most the host height (the sheet is measured with the host's constraints). Offsets are kept as the sheet
	top's distance ABOVE the host bottom, negated (so a pointer moving down adds to the offset): Hidden 0 (Compose `Hidden
	at fullHeight`), Expanded -min(sheet height, host height) (`max(0, fullHeight - sheetHeight)`),
	PartiallyExpanded:
	  modal     -min(host height / 2, sheet height) when enabled — ComposeMaterial3Flags.isBottomSheetPartiallyExpanded
	            DeterministicEnabled is true (ComposeMaterial3Flags.kt 114), so the anchor always exists and a short sheet
	            converges with Expanded (BottomSheet.kt 417-443); the modal's Hidden anchor always exists (299-308)
	  standard  -peek height when enabled, the peek is > 0 and differs from the sheet height; Hidden only when enabled (or
	            the sheet or the peek is 0) (BottomSheetScaffold.kt 303-344)
	Nothing is anchored before the host AND the content have been laid out (AbsoluteSize > 0); the first layout then snaps
	to the target value (Compose places the sheet at its anchor on the first measure) — the modal waits for that layout
	before it calls `Show`, so its opening animates up from Hidden.
	DRAG: anywhere on the surface and on the handle (Compose `anchoredDraggable` on the Surface); the kit's press hooks sit on
	the surface's ClickSink and on the handle — the two GuiButtons a press on the sheet stops at (a press on a GuiButton of
	the content, a list item, stops at that item and drags nothing; Util.luau "INPUT RULE"). Every sheet, the standard one
	too, carries the sink: an M3 Surface blocks pointer input to what lies beneath it (Surface.kt 131 `pointerInput(Unit) {}`),
	and a plain Roblox Frame does not. Released, the target is
	Compose `computeTarget` with the sheet's thresholds — positional 56 (BottomSheetDefaults.PositionalThreshold, a fixed
	distance whatever the gap between anchors: `positionalThreshold = { _ -> state.positionalThreshold() }`, BottomSheet.kt
	211-216) and velocity 125 px/s (VelocityThreshold, also AnchoredDraggableMinFlingVelocity), SheetDefaults.kt 557-559.
	SHAPE: CornerExtraLargeTop (SheetBottomTokens DockedContainerShape) = UICorner 28 + a bottom `Parts.patch`.
	Color SurfaceContainerLow (DockedContainerColor). `Shadow` = an elevation level (the scaffold's sheetShadowElevation
	= BottomSheetDefaults.Elevation = Level1; the modal has none — tonalElevation 0, no shadow).

	Structure: Sheet (Frame, Active) + UICorner + ClickSink (TextButton, the drag hook) + UISizeConstraint [+ UIShadow] +
	CornerPatch [+ DragHandle (TextButton + state layer 3 + Bar + UICorner)] + ContentClip (ClipsDescendants) > Content
	(AutomaticSize Y + UIListLayout + the Children slot). 14 instances with the handle (+1 shadow), 8 without.
]]

local Quad = require("../Quad")
local Tokens = require("../Tokens")
local ThemeM = require("../Theme")
local UtilM = require("../Util")
local RippleM = require("../Ripple")
local ElevationM = require("../Elevation")
local AnchoredM = require("../Sheet/Anchored")
local SlideM = require("../Sheet/Slide")
local PartsM = require("../Sheet/Parts")
local StateModuleM = require("../Sheet/State")

type SheetValue = StateModuleM.SheetValue
export type Config = {
	Theme: ThemeM.Theme,
	State: StateModuleM.SheetState,
	Who: string,
	Modal: boolean,
	PeekHeight: number,
	MaxWidth: number,
	Gestures: boolean,
	DragHandle: boolean,
	Shadow: number?,
	Children: Quad.SlotMarker<Instance>?,
	OnHandleClick: (current: SheetValue) -> (),
	OnGo: ((value: string, kind: AnchoredM.Kind) -> ())?,
	OnLaidOut: (() -> ())?,
}
export type Built = {
	Sheet: Frame,
	Slide: SlideM.Slide,
	-- the host's AbsoluteSize hook: put it in the host's array part
	HostHook: any,
	LaidOut: () -> boolean,
	Destroy: () -> (),
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Util = UtilM(q)
local Ripple = RippleM(q)
local Elevation = ElevationM(q)
local Anchored = AnchoredM(q)
local Slide = SlideM(q)
local Parts = PartsM(q)

local Frame = q.Elem "Frame"
local UIListLayout = q.Elem "UIListLayout"
local UISizeConstraint = q.Elem "UISizeConstraint"




local POSITIONAL_THRESHOLD = 56 -- BottomSheetDefaults.PositionalThreshold
local VELOCITY_THRESHOLD = 125 -- BottomSheetDefaults.VelocityThreshold
local CORNER = Tokens.Shape.Radius.ExtraLarge :: number

local function build(cfg: Config): Built
	local theme = cfg.Theme
	local rec = Anchored.recOf(cfg.State, cfg.Who)
	local handleH = if cfg.DragHandle then Parts.HandleBox else 0
	local full = 0
	local contentH = 0
	local contentMeasured = false
	local sheetH = q.Source(handleH)
	local laidOutOnce = false

	local function laidOut(): boolean
		return full > 0 and contentMeasured
	end

	local function height(): number
		local h = handleH + contentH
		if full > 0 then
			h = math.min(h, full)
		end
		return h
	end

	local function anchors(): { AnchoredM.Anchor }?
		if not laidOut() then
			return nil
		end
		local h = height()
		local list: { AnchoredM.Anchor } = {}
		if cfg.Modal then
			table.insert(list, { Value = "Hidden", Pos = 0 })
			if rec.Enabled.PartiallyExpanded then
				table.insert(list, { Value = "PartiallyExpanded", Pos = -math.min(full / 2, h) })
			end
		else
			local peek = cfg.PeekHeight
			if rec.Enabled.PartiallyExpanded and peek > 0 and peek ~= h then
				table.insert(list, { Value = "PartiallyExpanded", Pos = -peek })
			end
			if h == 0 or peek == 0 or rec.Enabled.Hidden then
				table.insert(list, { Value = "Hidden", Pos = 0 })
			end
		end
		if h ~= 0 then
			table.insert(list, { Value = "Expanded", Pos = -math.min(h, full) })
		end
		return list
	end

	local slide = Slide.new({
		Rec = rec,
		Axis = "Y",
		Who = cfg.Who,
		Anchors = anchors,
		Motion = function(kind: AnchoredM.Kind): SlideM.Motion
			return Parts.pick(Parts.Motion.Sheet, kind)
		end,
		Release = function(list: { AnchoredM.Anchor }, offset: number, velocity: number): string?
			return Anchored.computeTarget(list, offset, velocity, function()
				return POSITIONAL_THRESHOLD
			end, VELOCITY_THRESHOLD)
		end,
		CanDrag = function(): boolean
			if not cfg.Gestures then
				return false
			end
			return not cfg.Modal or rec.Current:Get() ~= "Hidden"
		end,
		OnGo = cfg.OnGo,
		Initial = 0,
	})

	local function relayout()
		sheetH:Set(height())
		slide.Relayout()
		if not laidOutOnce and laidOut() then
			laidOutOnce = true
			if cfg.OnLaidOut then
				cfg.OnLaidOut()
			end
		end
	end

	local position: Quad.State<any> = slide.Pos:Compute(function(self)
		local p = self:Get()
		return q.Tween({
			Value = UDim2.new(0.5, 0, 1, p.Offset),
			Time = p.Time,
			Style = p.Style,
			Direction = p.Direction,
		})
	end)
	local size: Quad.State<UDim2> = sheetH:Compute(function(self)
		return UDim2.new(1, 0, 0, self:Get())
	end)

	local handle: Instance? = nil
	if cfg.DragHandle then
		handle = Parts.dragHandle({
			Theme = theme,
			OnClick = function()
				if slide.Moved() then
					return -- the click that ends a drag is not a click
				end
				cfg.OnHandleClick(rec.Current:Get() :: SheetValue)
			end,
			Dragging = slide.Dragging,
			Hooks = { slide.Hook() },
		})
	end

	local sheet = Frame {
		Name = "BottomSheet",
		Size = size,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = position,
		BackgroundColor3 = theme.Color.SurfaceContainerLow,
		BorderSizePixel = 0,
		Active = true, -- 3D / camera input only; GUI clicks are sunk by the ClickSink child, which also takes the drag
		ZIndex = 2,
		UICorner = UDim.new(0, CORNER),
		Util.clickSink({ slide.Hook() }),
		UISizeConstraint { MaxSize = Vector2.new(cfg.MaxWidth, math.huge) },
		if cfg.Shadow then Elevation.Shadow({ Level = cfg.Shadow, Theme = theme }) else q.None,
		Parts.patch("Bottom", CORNER, theme.Color.SurfaceContainerLow),
		handle or q.None,
		Frame {
			Name = "ContentClip",
			Position = UDim2.fromOffset(0, handleH),
			Size = UDim2.new(1, 0, 1, -handleH),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 2,
			Frame {
				Name = "Content",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				UIListLayout { FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder },
				Util.preHook(function(inst: GuiObject)
					-- screen pixels -> local units under a UIScale (Ripple.luau "OFFSETS IN LOCAL UNITS")
					inst:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
						local k = Ripple.localScale(inst)
						local v = if k > 0 then inst.AbsoluteSize / k else inst.AbsoluteSize
						contentMeasured = contentMeasured or v.X > 0
						contentH = v.Y
						relayout()
					end)
				end),
				cfg.Children or q.None,
			},
		},
		q.OnDestroyed(function()
			slide.Destroy()
		end),
	} :: Frame

	-- placed by the caller on its host Frame (Scaffold/Modal)
	local hostHook = Util.preHook(function(inst: GuiObject)
		-- screen pixels -> local units under a UIScale (Ripple.luau "OFFSETS IN LOCAL UNITS")
		inst:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			local k = Ripple.localScale(inst)
			local v = if k > 0 then inst.AbsoluteSize / k else inst.AbsoluteSize
			full = v.Y
			relayout()
		end)
	end)

	return {
		Sheet = sheet,
		Slide = slide,
		HostHook = hostHook,
		LaidOut = laidOut,
		Destroy = slide.Destroy,
	}
end

return { build = build }
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
