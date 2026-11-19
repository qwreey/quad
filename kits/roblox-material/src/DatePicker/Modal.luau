--!strict
--[[
	M3 modal date picker: a dialog over a scrim, opened through the kit's `Overlay`.

	    local handle = DatePicker.Modal.open({
	        Value = birthday,                       -- Source<Date?>: committed on OK (optional)
	        Min = Calendar.date(1900, 1, 1), Max = today,
	        Locale = "ko",
	        OnConfirm = function(date) ... end,      -- after OK
	        OnCancel = function() ... end,           -- Cancel, scrim click, Escape / B, or the overlay layer dying
	                                                 -- ("Destroyed") - i.e. every close that is not OK
	    })
	    handle.Close()                              -- Overlay Handle (idempotent)

	OpenOptions (all optional unless noted)
	  Value          Source<Date?>?     the committed value. The dialog edits a separate DRAFT (initial = Value, or
	                                    `Initial`); OK writes the draft into Value, Cancel / scrim discard it.
	  Initial        Date?              initial draft when there is no Value source
	  Min, Max, IsDisabled, FirstDayOfWeek, Locale, Today, UtcOffset, Theme    as Docked
	  StartInInput   boolean?           open in text-input mode
	  OnConfirm      (Date) -> ()       after OK
	  OnCancel       () -> ()           on every close that did not commit: Cancel, scrim, Escape / gamepad B, and the
	                                    Overlay layer's death (reason "Destroyed": the owning ScreenGui was destroyed)
	  Overlay        Overlay?           default `Overlay.default()` (mount its Layer once at the app root)
	Returns the Overlay `Handle`.

	Anatomy (360 x 569): supporting text ("Select date" / "Enter date") + headline (the draft date formatted in
	the locale: "Mon, Oct 5" / "10월 5일 (월)", an en dash (U+2013) when nothing is picked) + a mode toggle button (edit glyph -> input
	mode, calendar glyph -> calendar) / divider / the calendar (Body) or the text field (InputMode) / Cancel + OK
	(Text buttons, right aligned; OK is disabled while nothing is picked or the typed text is invalid).
	The toggle draws the `Icons` images "edit" / "calendar" (Material edit / date_range - Compose's DatePicker mode toggle
	Icons.Filled.Edit / DateRange), or their text glyphs when either image is overridden away.

	Motion (docs/how-to 09): the card is a CanvasGroup mounted snapped (transparent, scale .92) and animated in from a
	postHook: GroupTransparency 1 -> 0 and a UIScale .92 -> 1 over Short4 / Standard; `Handle.IsOpen` going false (OK /
	Cancel / scrim) animates it back out while the Overlay keeps it mounted for its ExitTime (0.2 s), then
	destroys it. Escape / gamepad B / scrim dismiss like Cancel (Overlay `DismissOnEscape`); the gamepad selection is
	trapped in the card while it is open and starts on Cancel when the last input was a gamepad (Overlay `TrapSelection` /
	`InitialSelection`).

	Small screens: when the overlay layer is laid out and smaller than the 360 x 569 card (+16 px margin per side) the
	card's UIScale is multiplied by the fitting factor (<= 1; measured at open, not re-measured).

	CanvasGroup lifetime: the group (needed for the fade) stays a CanvasGroup for the card's whole life - an offscreen
	texture composited every frame while it is up. Fine for one short-lived card; swapping to a plain Frame once the enter
	animation ends is possible but not done (it would also lose the exit fade). Deviations: no UIShadow on the card (a
	CanvasGroup clips its children; the scrim carries the separation).
]]

local Quad = require("../Quad")
local Tokens = require("../Tokens")
local ThemeM = require("../Theme")
local UtilM = require("../Util")
local ButtonM = require("../Button")
local OverlayM = require("../Overlay")
local Icons = require("../Icons")
local TextM = require("../Text")
local BodyM = require("./Body")
local Calendar = require("./Calendar")
local GlyphButtonM = require("../GlyphButton")
local InputModeM = require("./InputMode")
local StatusM = require("./Status")
local StringsM = require("./Strings")
local ViewM = require("./View")

type Date = Calendar.Date
type State<T> = Quad.State<T>
type Mode = "Calendar" | "Input"
export type OpenOptions = {
	read Value: Quad.SourceMarker<Date?>?,
	read Initial: Date?,
	read Min: Date?,
	read Max: Date?,
	read IsDisabled: ((date: Date) -> boolean)?,
	read FirstDayOfWeek: number?,
	read Locale: ("en" | "ko")?,
	read Today: Date?,
	read UtcOffset: number?,
	read StartInInput: boolean?,
	read OnConfirm: ((date: Date) -> ())?,
	read OnCancel: (() -> ())?,
	read Theme: ThemeM.Theme?,
	read Overlay: OverlayM.Overlay?,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Theme = ThemeM(q)
local Util = UtilM(q)
local Button = ButtonM(q)
local Overlay = OverlayM(q)
local Text = TextM(q)
local Body = BodyM(q)
local GlyphButton = GlyphButtonM(q)
local InputMode = InputModeM(q)
local Status = StatusM(q)
local Strings = StringsM(q)
local View = ViewM(q)

local CanvasGroup = q.Elem "CanvasGroup"
local Frame = q.Elem "Frame"
local TextLabel = q.Elem "TextLabel"
local UIListLayout = q.Elem "UIListLayout"
local UIPadding = q.Elem "UIPadding"
local TextButtonModifier = q.Modifier "TextButton"



local WIDTH = Body.Width
local HEAD_H = 120
local BODY_H = Body.Height
local ACTIONS_H = 52
local CARD_H = HEAD_H + 1 + BODY_H + ACTIONS_H

local supportStyle = Text.Label("LabelMedium")
local headlineStyle = Text.Label("HeadlineLarge")

local function card(o: OpenOptions, valueSource: Quad.Source<Date?>?, handle: OverlayM.Handle, layerSize: Vector2, onConfirm: (Date) -> (), onCancelButton: (GuiObject) -> ()): CanvasGroup
	local theme = Theme.resolve(o.Theme)
	local locale = o.Locale or "en"
	local strings = Strings.get(locale)
	local today = o.Today or Calendar.today(nil, o.UtcOffset)
	local startValue: Date? = if valueSource ~= nil then valueSource:Get() else o.Initial
	local draft = q.Source<<Date?>>(startValue)
	local mode = q.Source((if o.StartInInput then "Input" else "Calendar") :: Mode)
	local inputError = q.Source<<string?>>(nil)
	local selectable = Status.selectable(o.Min, o.Max, o.IsDisabled)
	local initialDate = if startValue ~= nil then startValue else Calendar.clamp(today, o.Min, o.Max)

	local isCalendar: State<boolean> = mode:Compute(function(self)
		return self:Get() == "Calendar"
	end)
	local isInput: State<boolean> = mode:Compute(function(self)
		return self:Get() == "Input"
	end)

	local body = Body.new({
		Min = o.Min,
		Max = o.Max,
		IsDisabled = o.IsDisabled,
		FirstDayOfWeek = o.FirstDayOfWeek or 0,
		Locale = locale,
		Today = today,
		Theme = theme,
		InitialMonth = View.containing(initialDate),
		Follow = draft,
		StatusFor = Status.single({ Value = draft, Today = today, Selectable = selectable }),
		OnPick = function(date: Date)
			draft:Set(date)
		end,
		Visible = isCalendar,
		Position = UDim2.fromOffset(0, HEAD_H + 1),
	})

	local input = InputMode.new({
		Draft = draft,
		Error = inputError,
		Locale = locale,
		Min = o.Min,
		Max = o.Max,
		IsDisabled = o.IsDisabled,
		Theme = theme,
		Width = WIDTH,
		Height = BODY_H,
		Visible = isInput,
		Position = UDim2.fromOffset(0, HEAD_H + 1),
	})
	if o.StartInInput then
		input.Sync()
	end

	local headline: State<string> = draft:Compute(function(self)
		local d = self:Get()
		return if d ~= nil then Calendar.format(d, strings.Headline, locale) else "\u{2013}"
	end)
	local supporting: State<string> = mode:Compute(function(self)
		return if self:Get() == "Input" then strings.EnterDate else strings.SelectDate
	end)
	local toggleGlyph: State<string> = mode:Compute(function(self)
		return Icons.glyph(if self:Get() == "Input" then "calendar" else "edit")
	end)
	-- the Material images when both are registered (the default - Icons.luau), else the glyphs
	local editAsset, calendarAsset = Icons.asset("edit"), Icons.asset("calendar")
	local toggleAsset: State<string>? = nil
	if editAsset ~= nil and calendarAsset ~= nil then
		toggleAsset = mode:Compute(function(self)
			return if self:Get() == "Input" then calendarAsset else editAsset
		end)
	end

	-- OK needs a picked date and, in input mode, valid text
	local okDisabled: State<boolean> = draft:Compute(function(self, _prev, err, m)
		if self:Get() == nil then
			return true
		end
		return m:Get() == "Input" and err:Get() ~= nil
	end, inputError, mode)

	-- enter / exit: snapped mount, animated from the postHook; `IsOpen` false animates out
	local entered = q.Source(false)
	local shown: State<boolean> = handle.IsOpen:Compute(function(self, _prev, ent)
		return self:Get() and ent:Get()
	end, entered)
	local fade: State<number> = shown:Compute(function(self)
		return if self:Get() then 0 else 1
	end)
	-- the card must fit a small layer: a constant extra factor on the animated UIScale (1 when unmeasured / roomy)
	local fit = 1
	if layerSize.X > 0 and layerSize.Y > 0 then
		fit = Util.fitScale(layerSize, Vector2.new(WIDTH, CARD_H), 32)
	end
	local scale: State<number> = shown:Compute(function(self)
		return (if self:Get() then 1 else 0.92) * fit
	end)
	local motion = Tokens.Motion.options("Short4", "Standard")

	return CanvasGroup {
		Name = "DatePickerModal",
		Active = true, -- 3D / camera input only; a GUI click is sunk by the ClickSink child (a plain frame passes it down)
		Util.clickSink(),
		Size = UDim2.fromOffset(WIDTH, CARD_H),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = theme.Color.SurfaceContainerHigh,
		BorderSizePixel = 0,
		GroupTransparency = fade:Apply(q.Animate(motion)),
		UICorner = Tokens.Shape.corner("ExtraLarge"),
		UIScale = scale:Apply(q.Animate(motion)),
		Util.postHook(function()
			entered:Set(true)
		end),
		TextLabel {
			Name = "Supporting",
			supportStyle,
			Size = UDim2.fromOffset(WIDTH - 48, 16),
			Position = UDim2.fromOffset(24, 16),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = supporting,
			TextColor3 = theme.Color.OnSurfaceVariant,
			TextXAlignment = Enum.TextXAlignment.Left,
		},
		TextLabel {
			Name = "Headline",
			headlineStyle,
			Size = UDim2.fromOffset(WIDTH - 24 - 72, 40),
			Position = UDim2.fromOffset(24, 48),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = headline,
			TextColor3 = theme.Color.OnSurface,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		},
		GlyphButton.new({
			Name = "ModeToggle",
			Glyph = toggleGlyph,
			Asset = toggleAsset,
			Position = UDim2.fromOffset(WIDTH - 12 - 40, 56),
			Theme = theme,
			OnClick = function()
				if mode:Get() == "Calendar" then
					input.Sync()
					mode:Set("Input")
				else
					mode:Set("Calendar")
				end
			end,
		}),
		Frame {
			Name = "Divider",
			Size = UDim2.fromOffset(WIDTH, 1),
			Position = UDim2.fromOffset(0, HEAD_H),
			BackgroundColor3 = theme.Color.OutlineVariant,
			BorderSizePixel = 0,
		},
		body.Frame,
		input.Frame,
		Frame {
			Name = "Actions",
			Size = UDim2.fromOffset(WIDTH, ACTIONS_H),
			Position = UDim2.fromOffset(0, HEAD_H + 1 + BODY_H),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			UIListLayout {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 8),
			},
			UIPadding { PaddingRight = UDim.new(0, 12) },
			Button({
				Variant = "Text",
				Label = strings.Cancel,
				Theme = theme,
				OnClick = function()
					handle.Close()
				end,
				Modifier = TextButtonModifier():LayoutOrder(1),
				Hooks = {
					Util.preHook(function(inst: GuiObject)
						onCancelButton(inst)
					end),
				},
			}),
			Button({
				Variant = "Text",
				Label = strings.OK,
				Theme = theme,
				Disabled = okDisabled,
				OnClick = function()
					local d = draft:Get()
					if d ~= nil then
						onConfirm(d)
					end
				end,
				Modifier = TextButtonModifier():LayoutOrder(2),
			}),
		},
	}
end

local function open(options: OpenOptions?): OverlayM.Handle
	local o: OpenOptions = options or {} -- every option is optional (header), so is the table
	-- taken back once here, so a bad `Value` raises from open() itself rather than later inside the Content callback
	local valueSource = if o.Value then q.Marker.toSource(o.Value) else nil
	local overlay = o.Overlay or Overlay.default()
	local committed = false
	local cancelButton: GuiObject? = nil
	local handle = overlay:Open({
		Scrim = true,
		DismissOnEscape = true,
		TrapSelection = true,
		InitialSelection = function(): GuiObject?
			return cancelButton
		end,
		Content = function(h: OverlayM.Handle): Instance
			return card(o, valueSource, h, overlay.Layer.AbsoluteSize, function(date: Date)
				-- the card stays mounted (and clickable) while it animates out: a second OK, or an OK after Cancel,
				-- within the exit time must not commit (again)
				if not h.IsOpen:Get() then
					return
				end
				committed = true
				if valueSource ~= nil then
					valueSource:Set(date)
				end
				if o.OnConfirm then
					o.OnConfirm(date)
				end
				h.Close()
			end, function(inst: GuiObject)
				cancelButton = inst
			end)
		end,
		OnClose = function()
			if not committed and o.OnCancel then
				o.OnCancel()
			end
		end,
	})
	return handle
end

return { open = open }
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
