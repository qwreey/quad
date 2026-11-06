--!strict
--[[
	M3 text field: Filled and Outlined (one function, `Variant` prop), floating label, supporting/error text,
	counter, leading/trailing icon, prefix/suffix, optional multi-line.

	    local TextField = require("@self")                  -- via the kit root: Material.TextField
	    local name = q.Source("")
	    TextField({ Label = "Name", Value = name, SupportingText = "As on your card", MaxLength = 20 })
	    TextField({ Variant = "Outlined", Label = "Email", Value = email, Error = emailBad, ErrorText = "Invalid" })

	Props (all `read`):
	  Variant         "Filled" | "Outlined"                       default "Filled"
	  Label           string | State<string>?                      floats (BodyLarge -> BodySmall) when focused or non-empty
	  Value           Source<string>?                             two-way (`Text = value` + `q.Out "TextBox" "Text" (value)`); an
	                                                              internal Source when omitted
	  Placeholder     string?                                     while the field is empty: fades in on focus under a label
	                                                              (shown at rest without one), out on blur (Field.luau PLACEHOLDER)
	  SupportingText  string | State<string>?
	  Error           boolean | State<boolean>?                   error colors; swaps the supporting text for `ErrorText`
	  ErrorText       string | State<string>?
	  LeadingIcon     string?                                     image id, 24 px at x = 12
	  TrailingIcon    string?                                     image id, 24 px at the right edge
	  Prefix/Suffix   string?                                     under a label: fade in once it floated, out when it
	                                                              drops back (Slots.luau AFFIX); always shown without one
	  MaxLength       number?                                     utf8 characters; clips typing, shows `n/max`
	  ShowCounter     boolean?                                    default true; false keeps the MaxLength clipping but drops `n/max`
	  Disabled        boolean | State<boolean>?                   not editable/focusable, M3 disabled opacities
	  MultiLine       boolean?, Height: number?                   height default 56 (120 multi-line)
	  OnChange        ((text: string) -> ())?                     after a USER edit (typing, paste, clip) — not on a
	                                                              programmatic `Value:Set`; the new (clipped) text
	  OnSubmit        ((text: string) -> ())?                     FocusLost with enterPressed
	  OnFocusChanged  ((focused: boolean) -> ())?
	  Theme, Modifier (Frame Modifier applied after the base; `Size` default is 210 wide, height automatic), Hooks
	Returns the host `Frame` (a vertical list: the 56 px container, then the supporting row).

	Behavior notes
	  * Focus look comes from the TextBox `Focused`/`FocusLost` events written into an internal Source.
	  * MaxLength is enforced in the write-back path (see Field.luau header for why `value:Set`, not
	    `SetIfChanged`, and why it is not an Observer/Effect).
	  * A click anywhere on the container (label, padding, icons) focuses the TextBox (`CaptureFocus` on the container's
	    press release, unless the click already focused it) — the TextBox itself covers only the row's padded box.
	  * Hover is tracked on the container (Interaction hook). The editable TextBox covers the input area; whether
	    the engine keeps `MouseEnter` alive over it is not verified on a device (미완 — see report).

	M3 deviations (Roblox / cost): the Filled container rounds only its TOP corners by drawing the rounded fill taller than
	its clipping parent (Container.luau); the error "icon" is a bold "!" text mark; label animation interpolates TextSize (glyphs re-rasterize while it runs);
	no text selection color/handle theming (engine-owned).
	The Outlined outline is cut open where the label floats (nothing is painted over it — the field works on any
	backdrop): three clipped copies of the outline, see Container.luau "OUTLINED NOTCH".
	Instances at rest (asserted in the spec): Filled+label 14 incl. host; Outlined+label 22 incl. host (the notch: three
	clip windows, each with its outline copy = Frame + UICorner + UIStroke, 12, plus one UISizeConstraint — in place of
	the one UICorner + UIStroke an Outlined field without a label keeps). A `Placeholder` adds one TextLabel (inside the TextBox).
]]

local Quad = require("./Quad")
local ThemeM = require("./Theme")
local UtilM = require("./Util")
local FieldM = require("@self/Field")

export type Variant = FieldM.Variant
-- The PUBLIC props. (`FieldM.Props`, in FieldM.luau / Ctx.luau, is the internal superset: it adds `Text` (a read-only
-- display), `TrailingGlyph`, `OnClick` and `ForceFocused`, which only `Select` uses.)
export type Props = {
	read Variant: Variant?,
	read Label: (string | Quad.StateMarker<string>)?,
	read Value: Quad.SourceMarker<string>?,
	read Placeholder: string?,
	read SupportingText: (string | Quad.StateMarker<string>)?,
	read Error: (boolean | Quad.StateMarker<boolean>)?,
	read ErrorText: (string | Quad.StateMarker<string>)?,
	read LeadingIcon: string?,
	read TrailingIcon: string?,
	read Prefix: string?,
	read Suffix: string?,
	read MaxLength: number?,
	read ShowCounter: boolean?,
	read Disabled: (boolean | Quad.StateMarker<boolean>)?,
	read MultiLine: boolean?,
	read Height: number?,
	read OnChange: ((text: string) -> ())?,
	read OnSubmit: ((text: string) -> ())?,
	read OnFocusChanged: ((focused: boolean) -> ())?,
	read Theme: ThemeM.Theme?,
	read Modifier: Quad.ModifierInto<Frame>?,
	read Hooks: UtilM.Hooks?,
}

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Theme = ThemeM(q)
local Util = UtilM(q)
local Field = FieldM(q)

local function TextField(props: Props): Frame
	return Field.build(props).Host
end

return TextField
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
