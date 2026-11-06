--!strict
--[[
	Checkbox (Iris: Checkbox) — a square box with a check mark and a label, bound to a boolean Source.

		Checkbox {
			Text: string | State<string>,
			Value: Source<boolean>?,               two-way; an internal Source (false) when omitted
			OnChange: ((checked: boolean) -> ())?, after Value was toggled by the user (not for external :Set)
			Disabled: (boolean | State<boolean>)?,
			Hooks: { any }?,                       appended at the end of the element's array part (see Button)
			Style: Style?, Modifier: ModifierInto<TextButton>?,
		}

	One TextButton (the whole row is clickable) + box Frame + check ImageLabel — see Inputs/Choice.luau. Activated
	(mouse, touch, gamepad) toggles; hover/press colours follow the FrameBg tokens; the mark follows `Value`.
]]

local Quad = require("./Quad")
local ChoiceM = require("./Inputs/Choice")
local CommonM = require("./Common")
local StyleM = require("./Style")

type StateMarker<T> = Quad.StateMarker<T>
type Source<T> = Quad.Source<T>
type SourceMarker<T> = Quad.SourceMarker<T>
type Style = StyleM.Style
export type CheckboxProps = {
	read Text: string | StateMarker<string>,
	read Value: SourceMarker<boolean>?,
	read OnChange: ((checked: boolean) -> ())?,
	read Disabled: (boolean | StateMarker<boolean>)?,
	read Hooks: { any }?,
	read Style: Style?,
	read Modifier: Quad.ModifierInto<TextButton>?,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Choice = ChoiceM(q)
local Common = CommonM(q)
local Style = StyleM(q)

local function Checkbox(props: CheckboxProps): TextButton
	local value: Source<boolean> = if props.Value then q.Marker.toSource(props.Value) else q.Source(false)
	local onChange = props.OnChange
	return Choice.build({
		Name = "Checkbox",
		Text = props.Text,
		Selected = value,
		Enabled = Common.enabled(props.Disabled),
		Round = false,
		OnActivate = function()
			local checked = not value:Get()
			value:Set(checked)
			if onChange then
				onChange(checked)
			end
		end,
		Style = props.Style or Style.default,
		Modifier = props.Modifier,
		Hooks = props.Hooks,
	})
end

return Checkbox
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
