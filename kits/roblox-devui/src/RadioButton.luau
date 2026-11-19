--!strict
--[[
	RadioButton (Iris: RadioButton) - a round box with a dot and a label. A group is several RadioButtons that share
	one Source; each is selected while `Value:Get() == Option`.

		RadioButton<T> {
			Text: string | State<string>,
			Value: Source<T>,                      the shared selection of the group (required - a lone radio makes no sense)
			Option: T,                             what this button selects (compared with ==)
			OnChange: ((option: T) -> ())?,        after the user selected this option (not when it was already selected)
			Disabled: (boolean | State<boolean>)?,
			Hooks: { any }?,                       appended at the end of the element's array part (see Button)
			Style: Style?, Modifier: ModifierInto<TextButton>?,
		}

		local pick = q.Source("a")
		Devui.RadioButton<<string>> { Text = "A", Value = pick, Option = "a" }
		Devui.RadioButton<<string>> { Text = "B", Value = pick, Option = "b" }

	The type argument is REQUIRED in strict code: the solver cannot infer `T` from a `Source<T>` argument (a call without
	it fails with "No valid instantiation could be inferred").

	One TextButton + box Frame + dot Frame (Inputs/Choice.luau). Clicking the selected button does nothing.
]]

local Quad = require("./Quad")
local ChoiceM = require("./Inputs/Choice")
local CommonM = require("./Common")
local StyleM = require("./Style")

type State<T> = Quad.State<T>
type StateMarker<T> = Quad.StateMarker<T>
type Source<T> = Quad.Source<T>
type SourceMarker<T> = Quad.SourceMarker<T>
type Style = StyleM.Style
export type RadioButtonProps<T> = {
	read Text: string | StateMarker<string>,
	read Value: SourceMarker<T>,
	read Option: T,
	read OnChange: ((option: T) -> ())?,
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

local function RadioButton<T>(props: RadioButtonProps<T>): TextButton
	local value = q.Marker.toSource(props.Value)
	local option = props.Option
	local onChange = props.OnChange
	local selected: State<boolean> = value:Compute(function(self)
		return self:Get() == option
	end)
	return Choice.build({
		Name = "RadioButton",
		Text = props.Text,
		Selected = selected,
		Enabled = Common.enabled(props.Disabled),
		Round = true,
		OnActivate = function()
			if value:Get() ~= option then
				value:Set(option)
				if onChange then
					onChange(option)
				end
			end
		end,
		Style = props.Style or Style.default,
		Modifier = props.Modifier,
		Hooks = props.Hooks,
	})
end

return RadioButton
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
