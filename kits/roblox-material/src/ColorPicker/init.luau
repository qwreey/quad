--!strict
--[[
	Material 3 color picker for quad.

	    local ColorPicker = require("./ColorPicker")
	    -- inline panel (a Frame; width comes from the parent, height is automatic)
	    local brand = q.Source(Color3.fromRGB(103, 80, 164))
	    ColorPicker.Panel({ Value = brand, Swatches = { ... }, OnChange = function(c) ... end })
	    -- modal (kit Dialog): draft vs committed
	    ColorPicker.Modal.open({ Value = brand:Get(), Title = "Brand color", OnConfirm = function(c) brand:Set(c) end })
	    ColorPicker.ColorModel   -- the pure color math (HSV, hue-preserving writes, hex/channel parsing)

	== Panel ==
	Layout (top to bottom): SV area, hue slider, [preview | hex field], RGB/HSV toggle + three number boxes,
	preset swatches + recent colors. Parts live in `Material/`: Model (all state), SVArea, HueSlider, Preview,
	HexField, Fields, Swatches (the shared `src/KeyNav.luau` delivers their key presses). Every part reads/writes ONE model; the model's single truth is a
	`Source<HSV>`.

	PanelProps (all `read`):
	  Value      Source<Color3>?   the EXTERNAL API most callers have. Two-way: the picker writes it
	                               (`:SetIfChanged`) and follows outside writes. Hue and saturation survive trips through
	                               black / grey because the picker's own state stays HSV; the sync is ONE `Effect`
	                               (Material/Model.luau header: why an Effect, how an outside write is told from our own
	                               echo, why no Observer feeds its own upstream). Outside writes do not call OnChange.
	  HSV        Source<HSV>?      the lossless alternative: you own the canonical `{ H, S, V }` (0..1) Source and the
	                               picker needs no sync node at all. Use it when the hue matters to you (a gradient
	                               editor, a palette generator). Pass `Value` OR `HSV`, not both (error). Neither = the
	                               picker keeps its own, starting white.
	  Initial    Color3 | State<Color3>?   the "before" half of the preview (default: the color at construction)
	  OnChange   ((Color3) -> ())?  after every USER change (not outside writes, not mount)
	  Swatches   { Color3 }?       presets (static; default 8 colors)
	  Recent     Source<{ Color3 }>?  newest-first list the picker fills at the END of a gesture (drag release, key step,
	                               swatch click, field blur); pass your own to persist/share it. MaxRecent default 6.
	  ShowChannels boolean?        the RGB/HSV toggle + boxes (default true); Mode "RGB" | "HSV" starts the toggle
	  AreaHeight number?           SV area height, default 160
	  Surface    Color3 | State<Color3>?  the backdrop color behind the panel: the color of the Disabled veil (default
	                               theme Surface -`Modal` passes SurfaceContainerHigh)
	  Disabled   boolean | State<boolean>?  input blocked (SV/hue not selectable, a surface veil at 38 % sinks the
	                               pointer over everything)
	  Theme, Modifier, Hooks       as the kit (Modifier = Frame Modifier applied after the base)

	Why the canonical state is HSV and not Color3 (the original picker's bug, see ColorModel.luau): black and grey have
	no hue; a Color3-only state snaps the hue slider to red whenever the user touches the black edge.
	Why `Value: Source<Color3>` AND `HSV: Source<HSV>`: nearly every consumer holds a Color3 (a theme field, a
	Frame's BackgroundColor3), so that is the primary prop; HSV is the escape hatch that makes the lossless state
	public instead of re-deriving it.

	== Modal ==
	`ColorPicker.Modal.open(opts)` opens a kit `Dialog` (scrim, Escape, focus handling are the Dialog's) whose body is a
	Panel editing a DRAFT (`Source<HSV>`) - nothing outside changes until OK. Cancel / scrim / Escape discard the draft.
	  opts.Value        Color3?      the committed color (default white); shown as the "before" half of the preview
	  opts.Title        string?      headline (default "Select color")
	  opts.ConfirmLabel / CancelLabel   string?   defaults "OK" / "Cancel"
	  opts.OnConfirm    ((Color3) -> ())?   once, at the start of closing, only when OK was pressed; the color is pushed to
	                               the recent list
	  opts.OnCancel     (() -> ())?         once, on Cancel / scrim / Escape
	  opts.Swatches, Recent, MaxRecent, ShowChannels, Mode, AreaHeight, Width (default 360), Overlay, Theme   as above / Dialog
	Returns the Dialog's handle (`Close(result?)`, `Result`, `IsOpen`, `Closing`).
	Small layers: the Dialog's `Fit` - the whole card scales down to fit (a UIScale factor, floor 0.25), like the DatePicker
	modal; the Panel's SV area / hue slider are drag surfaces, so the body is not put in a scrolling frame. M3 has no
	color picker component (no md.comp color-picker tokens: material-components/material-web@763a973
	tokens/versions/latest/sass lists date-picker-docked/-modal and time-picker only), so this is the kit's own call.
	`ColorPicker.Recent` is the module-level default recent list the Modal uses when `Recent` is not given.

	Instances at rest (asserted in test/spec.colorpicker.luau): panel 117 including the host = SV area 12 + hue slider 11 +
	preview 4 + hex field 23 (incl. the error mark; an Outlined TextField with the cut-outline notch) + channels 29 + swatches 32 (8 presets x 3, no recents) + 6 of glue (host, content + list,
	value row + list, disabled veil). Recents add 3 per swatch. No image assets, no ZIndex numbers.
	M3 deviations (forced by Roblox / cost): no alpha channel (Color3 has none; an alpha slider would write a separate
	Source - out of scope); no 2D gradient shadow under the SV thumb; hex commits on blur / Enter, not per keystroke
	(Material/HexField.luau); dense 40 px channel boxes; 32 px swatches. Verified only on the mock backend -
	geometry (pointer mapping on a real AbsolutePosition, the GUI inset) and the look are not checked on a device.
]]

local Quad = require("./Quad")
local ThemeM = require("./Theme")
local UtilM = require("./Util")
local DialogM = require("./Dialog")
local OverlayM = require("./Overlay")
local ColorModel = require("@self/ColorModel")
local ModelM = require("@self/Material/Model")
local SVAreaM = require("@self/Material/SVArea")
local HueSliderM = require("@self/Material/HueSlider")
local PreviewM = require("@self/Material/Preview")
local HexFieldM = require("@self/Material/HexField")
local FieldsM = require("@self/Material/Fields")
local SwatchesModuleM = require("@self/Material/Swatches")

export type HSV = ColorModel.HSV
export type Mode = ModelM.Mode
export type PanelProps = {
	read Value: Quad.SourceMarker<Color3>?,
	read HSV: Quad.SourceMarker<HSV>?,
	read Initial: (Color3 | Quad.StateMarker<Color3>)?,
	read OnChange: ((color: Color3) -> ())?,
	read Swatches: { Color3 }?,
	read Recent: Quad.SourceMarker<{ Color3 }>?,
	read MaxRecent: number?,
	read ShowChannels: boolean?,
	read Mode: Mode?,
	read AreaHeight: number?,
	read Surface: (Color3 | Quad.StateMarker<Color3>)?,
	read Disabled: (boolean | Quad.StateMarker<boolean>)?,
	read Theme: ThemeM.Theme?,
	read Modifier: Quad.ModifierInto<Frame>?,
	read Hooks: UtilM.Hooks?,
}
export type ModalOptions = {
	read Value: Color3?,
	read Title: string?,
	read ConfirmLabel: string?,
	read CancelLabel: string?,
	read OnConfirm: ((color: Color3) -> ())?,
	read OnCancel: (() -> ())?,
	read Swatches: { Color3 }?,
	read Recent: Quad.SourceMarker<{ Color3 }>?,
	read MaxRecent: number?,
	read ShowChannels: boolean?,
	read Mode: Mode?,
	read AreaHeight: number?,
	read Width: number?,
	read Overlay: OverlayM.Overlay?,
	read Theme: ThemeM.Theme?,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Theme = ThemeM(q)
local Util = UtilM(q)
local Dialog = DialogM(q)
local Model = ModelM(q)
local SVArea = SVAreaM(q)
local HueSlider = HueSliderM(q)
local Preview = PreviewM(q)
local HexField = HexFieldM(q)
local Fields = FieldsM(q)
local SwatchesModule = SwatchesModuleM(q)

local Frame = q.Elem "Frame"
local TextButton = q.Elem "TextButton"
local UIListLayout = q.Elem "UIListLayout"
local FrameModifier = q.Modifier "Frame"
local pickerName = FrameModifier():Name("ColorPicker")




local baseModifier = FrameModifier()
	:Size(UDim2.fromScale(1, 0))
	:AutomaticSize(Enum.AutomaticSize.Y)
	:BackgroundTransparency(1)
	:BorderSizePixel(0)

local Recent: Quad.Source<{ Color3 }> = q.Source({} :: { Color3 })

local function Panel(props: PanelProps)
	local theme = Theme.resolve(props.Theme)
	local model = Model.new({
		HSV = if props.HSV then q.Marker.toSource(props.HSV) else nil,
		Value = if props.Value then q.Marker.toSource(props.Value) else nil,
		Initial = props.Initial,
		Recent = if props.Recent then q.Marker.toSource(props.Recent) else nil,
		MaxRecent = props.MaxRecent,
		Mode = props.Mode,
		OnChange = props.OnChange,
	})
	local disabled = Util.asState(props.Disabled)
	local surface = props.Surface or theme.Color.Surface
	local hex = HexField({
		Model = model,
		Theme = theme,
		Disabled = props.Disabled,
		Modifier = FrameModifier():Size(UDim2.new(1, -68, 0, 0)),
	})
	local veil: Quad.State<number> = disabled:Compute(function(self)
		return if self:Get() then 0.38 else 1
	end)

	return Frame {
		pickerName,
		baseModifier,
		props.Modifier or q.None,
		model.Sync or q.None,
		hex.Sync,
		Frame {
			Name = "Content",
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			UIListLayout {
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 12),
			},
			SVArea({ Model = model, Theme = theme, Height = props.AreaHeight, Disabled = disabled, LayoutOrder = 1 }),
			HueSlider({ Model = model, Theme = theme, Disabled = disabled, LayoutOrder = 2 }),
			Frame {
				Name = "ValueRow",
				Size = UDim2.new(1, 0, 0, 56),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				LayoutOrder = 3,
				UIListLayout {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 12),
				},
				Preview({ Model = model, Theme = theme }),
				hex.Field,
			},
			if props.ShowChannels == false then q.None else Fields({ Model = model, Theme = theme, Disabled = disabled, LayoutOrder = 4 }),
			SwatchesModule.Swatches({ Model = model, Theme = theme, Swatches = props.Swatches, Disabled = disabled, LayoutOrder = 5 }),
		},
		-- a TextButton, not a Frame: on Roblox only a GuiButton sinks a GUI click (Util.luau clickSink, measured in
		-- Studio) - a Frame veil lets presses through to the swatches and the mode toggle below it
		-- Ref: 2026-10-08 feedback/consumer-kits-studio-qa-2026-10-07.md
		TextButton {
			Name = "DisabledVeil",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = surface,
			BackgroundTransparency = veil,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			Selectable = false,
			Active = true,
			Visible = disabled,
		},
		table.unpack(Util.hooks(props.Hooks)),
	}
end

local function open(o: ModalOptions): DialogM.Handle
	local theme = Theme.resolve(o.Theme)
	local start = o.Value or Color3.new(1, 1, 1)
	local draft = q.Source(ColorModel.fromColor3(start, nil))
	local recent = if o.Recent then q.Marker.toSource(o.Recent) else Recent
	local maxRecent = o.MaxRecent or 6
	local panel = Panel({
		HSV = draft,
		Initial = start,
		Swatches = o.Swatches,
		Recent = recent,
		MaxRecent = maxRecent,
		ShowChannels = o.ShowChannels,
		Mode = o.Mode,
		AreaHeight = o.AreaHeight,
		Surface = theme.Color.SurfaceContainerHigh,
		Theme = theme,
	})
	return Dialog.open({
		Headline = o.Title or "Select color",
		Body = panel,
		Width = o.Width or 360,
		Overlay = o.Overlay,
		Theme = theme,
		DismissResult = false,
		-- a small layer scales the whole card down (Dialog `Fit`, as the DatePicker modal does) rather than scrolling a body
		-- of drag surfaces (Studio QA: a scrolling modal was cut off on a small screen)
		-- Ref: 2026-10-08 feedback/consumer-kits-studio-qa-2026-10-07.md (9th round)
		Fit = true,
		Actions = {
			{ Label = o.CancelLabel or "Cancel", Result = false },
			{ Label = o.ConfirmLabel or "OK", Result = true },
		},
		OnClose = function(result: unknown?)
			if result == true then
				local c = ColorModel.toColor3(draft:Get())
				Model.pushRecent(recent, c, maxRecent)
				if o.OnConfirm then
					o.OnConfirm(c)
				end
			elseif o.OnCancel then
				o.OnCancel()
			end
		end,
	})
end

return {
	Panel = Panel,
	Modal = { open = open },
	Recent = Recent,
	ColorModel = ColorModel,
	Defaults = SwatchesModule.Defaults,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
