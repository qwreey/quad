--!strict
--[[
	M3 exposed dropdown ("select"): a read-only TextField (with a dropdown arrow) that opens a `Menu` under
	the field. The chosen option is highlighted in the menu.

	    local choice = q.Source<<string?>>(nil)
	    Select({ Label = "Fruit", Options = { "Apple", "Pear", "Plum" }, Value = choice })
	    Select({ Variant = "Outlined", Label = "Unit", Options = unitsState, Value = unit,
	             Format = function(u: Unit) return u.Name end })

	Props (all `read`; generic in the option type `T`)
	  Options    { T } | State<{ T }>     read when the menu opens (a State is read at that moment, not tracked live)
	  Value      Source<T?>               two-way: shows `Format(value)`, an item click writes the option
	  OnChange   ((option: T) -> ())?     after a USER pick that changes the value (an item click), not on programmatic
	                                      Value writes nor on re-picking the current option
	  Format     ((T) -> string)?         default `tostring`
	  Label, Variant, Placeholder, SupportingText, Error, ErrorText, LeadingIcon, Disabled, Theme, Modifier, Hooks
	             as TextField (Variant "Filled" | "Outlined")
	  Overlay    Overlay.Overlay?         default `Overlay.default()`
	  MaxMenuHeight number?               the list scrolls past this
	Returns the TextField host `Frame`.

	Behavior: clicking (or gamepad A on) the field opens the menu with the field's width, below the field
	container (above if there is no room). The field shows the focused look (primary indicator/outline, floated
	label) while the menu is open. Selecting writes the option and closes; an outside click closes without
	changing. Options are compared with `==` for the highlight.
	The arrow is the `Icons` image arrowDown (Material arrow_drop_down - Compose's ExposedDropdownMenu icon) as the
	`TextField` `TrailingIcon`; with it overridden away it is the text glyph (`TrailingGlyph`). The arrow does not rotate while open.
	Not implemented: typing to filter (that is the autocomplete variant), keyboard open/arrow keys.
]]

local Quad = require("./Quad")
local ThemeM = require("./Theme")
local UtilM = require("./Util")
local MenuM = require("./Menu")
local Icons = require("./Icons")
local OverlayM = require("./Overlay")
local FieldM = require("./TextField/Field")

export type Props<T> = {
	read Options: { T } | Quad.StateMarker<{ T }>,
	read Value: Quad.SourceMarker<T?>,
	read OnChange: ((option: T) -> ())?,
	read Format: ((option: T) -> string)?,
	read Label: (string | Quad.StateMarker<string>)?,
	read Variant: FieldM.Variant?,
	read Placeholder: string?,
	read SupportingText: (string | Quad.StateMarker<string>)?,
	read Error: (boolean | Quad.StateMarker<boolean>)?,
	read ErrorText: (string | Quad.StateMarker<string>)?,
	read LeadingIcon: string?,
	read Disabled: (boolean | Quad.StateMarker<boolean>)?,
	read Overlay: OverlayM.Overlay?,
	read MaxMenuHeight: number?,
	read Theme: ThemeM.Theme?,
	read Modifier: Quad.ModifierInto<Frame>?,
	read Hooks: UtilM.Hooks?,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Menu = MenuM(q)
local Field = FieldM(q)

local function Select<T>(props: Props<T>): Frame
	local format: (T) -> string = props.Format or function(o: T): string
		return tostring(o)
	end
	local value = q.Marker.toSource(props.Value)
	local open = q.Source(false)

	local display: Quad.State<string> = value:Compute(function(self)
		local v = self:Get()
		if v == nil then
			return ""
		end
		return format(v)
	end)

	local function currentOptions(): { T }
		local opts = props.Options
		if q.isState(opts) then
			return q.Marker.toState(opts :: Quad.StateMarker<{ T }>):Get()
		end
		return opts :: { T }
	end

	local parts: FieldM.Parts
	parts = Field.build({
		Variant = props.Variant,
		Label = props.Label,
		Text = display,
		Placeholder = props.Placeholder,
		SupportingText = props.SupportingText,
		Error = props.Error,
		ErrorText = props.ErrorText,
		LeadingIcon = props.LeadingIcon,
		TrailingIcon = Icons.asset("arrowDown"),
		TrailingGlyph = Icons.glyph("arrowDown"),
		Disabled = props.Disabled,
		ForceFocused = open,
		Theme = props.Theme,
		Modifier = props.Modifier,
		Hooks = props.Hooks,
		OnClick = function()
			if open:Get() then
				return
			end
			local current = value:Get()
			local entries: { MenuM.Entry } = {}
			for _, option in currentOptions() do
				local chosen = option
				table.insert(entries, {
					Label = format(chosen),
					Selected = chosen == current,
					OnClick = function()
						-- picking the option already shown is not a change (the kit-wide OnChange meaning)
						if value:Get() == chosen then
							return
						end
						value:Set(chosen)
						if props.OnChange then
							props.OnChange(chosen)
						end
					end,
				})
			end
			-- flag AFTER the menu opened: a dead overlay makes Menu.open throw, and the field must not stay "open"
			-- the field's own width: an exposed dropdown matches its field (Compose `exposedDropdownSize(matchAnchorWidth
			-- = true)`); Menu's default would fit the options instead. A field not laid out yet (0) gets the M3 minimum.
			local fieldWidth = parts.Container.AbsoluteSize.X
			Menu.open({
				Anchor = parts.Container,
				Width = if fieldWidth > 0 then fieldWidth else 112,
				Items = entries,
				Overlay = props.Overlay,
				Theme = props.Theme,
				MaxHeight = props.MaxMenuHeight,
				OnClose = function()
					open:Set(false)
				end,
			})
			open:Set(true)
		end,
	})
	return parts.Host
end

return Select
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
