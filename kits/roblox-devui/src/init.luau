--!strict
--[[
	quad devui - a developer/debug UI kit in quad's reactive, retained-mode idiom (the widget SET of Iris / Dear ImGui,
	not its immediate-mode API). Look: Dear ImGui dark style - compact text, flat frames, blue accents (Style tokens).

	READ FIRST FOR APP CODE: this header covers the kit only. quad's own idioms - module-level subscriptions
	(`:Subscribe()`), echo-free write-back (`q.Out`), `q.Debounce`/`q.Throttle`, `q.OnDestroyed` and Effect cleanup,
	`q.OnChange`, Slot rules - are in the quad repo's `docs/skills/quad-ui-dev/SKILL.md` and `docs/how-to/`
	(the first section of the kit README lists them by need).

	QUICK START
		local q = require(<the game's setup module>)         -- quad-base with Quad:UseProvider(QuadRoblox) done
		local Devui = require("<path to this folder>")(q)    -- the kit is a factory of the game's q (one build per q)
		local Kids = Devui.Kids                              -- Kids(a, b) = q.Slot({ a, b })

		local overlay = Devui.Overlay.new()                  -- one popup layer per ScreenGui (see "OVERLAY" below)
		local open = q.Source(true)
		local screen = q.Elem "ScreenGui" {
			ResetOnSpawn = false,                            -- the layer is a quad-made instance: no respawn rebuilds
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,    -- REQUIRED: a code-made ScreenGui is Global, and windows /
			                                                 -- popups are layered by sibling ZIndex (Window/Manager)
			Devui.Window {
				Title = "Debug", Open = open,
				Children = Kids(
					Devui.Text { Text = "hello" },
					Devui.SameLine { Children = Kids(
						Devui.Button { Text = "Go", OnClick = function() print("go") end,
							Hooks = { Devui.Tooltip({ Text = "Runs it", Overlay = overlay }).Hook } },
						Devui.SmallButton { Text = "x" }
					) }
				),
			},
			overlay.Layer,                                   -- popups (Combo/Menu/Tooltip) are drawn here
		}
		-- widgets that open popups take `Overlay = overlay`; without it they use Devui.Overlay.getDefault(), whose
		-- `.Layer` you must then put in the ONE ScreenGui that shows it (two live ScreenGuis cannot both hold the default
		-- layer - Quad0156; a fresh default is made when the old layer died)
		Devui.Style.default:SetScheme("Light")               -- repaints everything live

	OVERLAY. `Overlay.new()` per ScreenGui is the explicit form; `Overlay.getDefault()` is the shared lazy one (created on
	first use, recreated after its layer was destroyed - never a dead layer; its Layer belongs in ONE ScreenGui). There is no `Overlay.default` value.

	NAMING (kit-wide, Iris convention): the TRAILING LABEL of an input / combo / checkbox-like widget is the `Text` prop
	(`InputNum { Text = "speed", Value = ... }`). `Value` is the Source the widget reads and writes, `Option` is what a
	choice widget selects (RadioButton / SelectableOption: `Value: SourceMarker<T>` + `Option: T` - the caller passes a `q.Source`), `OnChange` reports a USER
	change, `Disabled` greys a widget out, `Hooks` is the escape hatch for hooks a leaf widget has no prop for.

	HOW TO WRITE A DEVUI WIDGET (follow this so the kit stays uniform)
	1. A widget is a plain function `Widget(props: WidgetProps): Frame | TextButton | ...` returning ONE instance
	   (or a Slot when it produces siblings). Props type: `read` fields, optional ones `?`. A bad prop raises with
	   `Util.fail("Widget", "what is wrong")` - never `error(msg, n)`; exports are tagged below, a method of a built
	   object is tagged by its constructor (`Util.tagSurface(obj)`).
	2. Standard props, in this order of appearance in the type: the widget's own data (`Text`, `Value`, ...), callbacks
	   (`OnClick`, `OnChange` - plain functions, called from engine events), then `Style: Style?` and
	   `Modifier: ModifierInto<Class>?` (`Quad.ModifierInto<Frame>` etc. - the generic re-exports in `src/Quad.luau`, the kit's type module;
	   an inner element's slot is `FieldModifier`/`TrackModifier` beside `FieldSpread`/`TrackSpread: SpreadInto<Class>?`).
	   The host's `Name` lives in a module-level base Modifier (`local fooName = q.Modifier "Frame" ():Name("Foo")`), first in the
	   array part and BEFORE `props.Modifier` (later wins) - never `Name = "Foo"` inline on the host: an inline key always beats
	   a Modifier, so the caller's `q.Modifier "Frame" ():Name("X")` could not rename it. Inner children keep inline names; a
	   name that is an argument (Choice, Tree, NumberField) goes through a small per-name Modifier cache.
	   Display values that can change take `T | StateMarker<T>` and a body that needs the methods gets them with
   `q.Marker.toState` after narrowing (input slots take markers: the checker has no method set to expand for every
   props table, docs/how-to/01-component-conventions.md). Values a widget WRITES BACK are Sources typed
   `SourceMarker<T>` in props and taken back once at entry with `q.Marker.toSource(props.X)` (e.g. Window
	   `Open`/`Position`): the widget creates an internal Source when the caller passes none, so it works both
	   controlled and uncontrolled. Write back with `:Set`/`:SetIfChanged` from event handlers, never from a Compute.
	3. Styling: `local style = props.Style or Style.default`, then bind tokens directly as props
	   (`BackgroundColor3 = style.Color.Button`, `TextSize = style.Metrics.TextSize`). Never hard-code a colour/size.
	   Hover/active looks: `Style.interactive(style, "Button", hover.Hovered, hover.Pressed)` (uses Name / NameHovered /
	   NameActive tokens). Padding/spacing tokens are Vector2 States: turn them into UDim States with Util.pxX/pxY.
	4. Interaction: `local hover = Interaction.hover()` / `Interaction.drag{...}` / `Interaction.pointerDown(fn)` return a
	   handle whose `Hook` goes in the ARRAY PART of the element (`hover.Hook,`). One handle per element. Global
	   connections (drag tracking) are opened only while dragging and closed on release, focus loss and destroy - never
	   open your own `UserInputService` connection at construction (and always reach the service via `Input.service()`).
	5. Popups (Combo list, Menu, Tooltip): `local popup = (props.Overlay or Overlay.getDefault()):Open{ Content = ..., Position
	   = absoluteScreenPos, Anchor = ..., CloseOnClickOutside = true }` (resolve the overlay when the popup OPENS, and bail
	   when `not overlay.Alive:Get()`); close with `popup:Close()` (idempotent; the overlay also closes every open popup
	   when its layer dies, so put cleanup in `OnClose`). The overlay owns the Content element: build a fresh one per open.
	6. Children: containers take `Children: SlotMarker<Instance>?` and place it in the array part: `props.Children or q.None`.
	   Every optional array-part entry ends in `or q.None` (a nil hole breaks the drive).
	7. Layout: children flow top-down in a UIListLayout (the Window content, Group, Indent); rows use Layout.SameLine.
	   Containers use AutomaticSize Y with full width; leaf widgets size themselves (AutomaticSize XY + padding tokens).
	8. Instance budget: one GuiObject per visual part (+ UICorner / UIStroke / UIPadding helpers), no decorative frames.
	9. Reactive rules: a Compute only reads (annotate the result: `local s: State<X> = src:Compute(...)`), Observers are
	   final consumers, engine -> state write-back goes through `q.Out` / `q.OnChange` or Interaction callbacks.
	10. Tests: `test/spec.<widget>.luau` under Lune (test/support/harness.luau) - mount, interact (`H.fire`, `H.input`),
	   state round trip, `q.dispose(root)`, connection counts back to baseline, `H.assertNoDebugOutput`.
	`const` and explicit instantiation `f<<T>>(x)` are fine: test/run.sh runs specs on a rewritten mirror because
	Lune 0.10.5 cannot parse them (test/support/mirror.py).

	ADDING AN EXPORT: one line in the table below (`Name = Module.Name`).

	MODULE SHAPE: every module that uses quad is a factory of q, cached per
	q - its body sits in `local function build(q: Quad.Q) ... end` (not indented: `-- stylua: ignore` around the head
	and the tail) and the module returns `function(q) return q:GetOrCreate(build, build) end` annotated
	`: typeof(build(nil :: any))` (without it the result types are lost). A sibling is required at the top as
	`local StyleM = require("./Style")` (its TYPES: `StyleM.Style`) and bound in the body as `local Style = StyleM(q)`.
	Modules with no quad use stay plain (Input, Pointer, Selection, ...).
	Ref: 2026-10-22 research/kit-packaging-plan.md
]]

local StyleM = require("@self/Style")
local InteractionM = require("@self/Interaction")
local OverlayM = require("@self/Overlay")
local LayoutM = require("@self/Layout")
local TextM = require("@self/Text")
local ButtonM = require("@self/Button")
local WindowModuleM = require("@self/Window")
local UtilM = require("@self/Util")
local Types = require("@self/Types")
local CheckboxM = require("@self/Checkbox")
local RadioButtonM = require("@self/RadioButton")
local InputsM = require("@self/Inputs")
local InputService = require("@self/Input")
local TreeModuleM = require("@self/Tree")
local TabModuleM = require("@self/Tab")
local TableModuleM = require("@self/Table")
local SelectableModuleM = require("@self/Selectable")
local ProgressModuleM = require("@self/Progress")
local PlotModuleM = require("@self/Plot")
local ComboM = require("@self/Combo")
local MenuM = require("@self/Menu")
local DialogM = require("@self/Dialog")
local Selection = require("@self/Selection")
local TreeRows = require("@self/TreeRows")
local ColorModel = require("@self/ColorModel")
local ColorPickerM = require("@self/ColorPicker")
local SearchListM = require("@self/SearchList")
local VirtualTableM = require("@self/VirtualTable")
local TooltipM = require("@self/Tooltip")
local VirtualRowsModuleM = require("@self/VirtualRows")
local SplitModuleM = require("@self/Split")
local Quad = require("@self/Quad")

export type Style = StyleM.Style
export type Overlay = OverlayM.Overlay
export type Popup = OverlayM.Popup
export type PopupOptions = OverlayM.PopupOptions
export type Manager = WindowModuleM.Manager
export type ManagerSlot = WindowModuleM.ManagerSlot
export type WindowLayout = WindowModuleM.WindowLayout
export type WindowState = WindowModuleM.WindowState
export type TableColumn = TableModuleM.Column
export type TabDef<K> = TabModuleM.TabDef<K>
export type MenuScope = MenuM.MenuScope
export type GuiHook = Types.GuiHook
-- props types of every widget (so a wrapper can name them: `Devui.ButtonProps`)
export type ContainerProps = LayoutM.ContainerProps
export type SameLineProps = LayoutM.SameLineProps
export type IndentProps = LayoutM.IndentProps
export type SeparatorProps = LayoutM.SeparatorProps
export type SeparatorTextProps = LayoutM.SeparatorTextProps
export type TextProps = TextM.TextProps
export type TextColoredProps = TextM.TextColoredProps
export type LabelTextProps = TextM.LabelTextProps
export type ButtonProps = ButtonM.ButtonProps
export type WindowProps = WindowModuleM.WindowProps
export type CheckboxProps = CheckboxM.CheckboxProps
export type RadioButtonProps<T> = RadioButtonM.RadioButtonProps<T>
export type TreeProps = TreeModuleM.TreeProps
export type CollapsingHeaderProps = TreeModuleM.CollapsingHeaderProps
export type TabProps<K> = TabModuleM.TabProps<K>
export type TabBarProps<K> = TabModuleM.TabBarProps<K>
export type TableProps<T> = TableModuleM.TableProps<T>
export type SelectableProps = SelectableModuleM.SelectableProps
export type SelectableOptionProps<T> = SelectableModuleM.SelectableOptionProps<T>
export type ProgressBarProps = ProgressModuleM.ProgressBarProps
export type PlotProps = PlotModuleM.PlotProps
export type ComboProps<T> = ComboM.ComboProps<T>
export type ComboArrayProps<T> = ComboM.ComboArrayProps<T>
export type ComboEnumProps = ComboM.ComboEnumProps
export type MenuBarProps = MenuM.MenuBarProps
export type MenuProps = MenuM.MenuProps
export type MenuItemProps = MenuM.MenuItemProps
export type MenuToggleProps = MenuM.MenuToggleProps
export type MenuHandle = MenuM.MenuHandle
export type OpenMenuProps = MenuM.OpenMenuProps
export type MenuButtonProps = MenuM.MenuButtonProps
export type PopupPanelProps = MenuM.PopupPanelProps
export type DialogModal = DialogM.DialogModal
export type DialogHandle = DialogM.DialogHandle
export type OpenDialogProps = DialogM.OpenDialogProps
export type OpenConfirmProps = DialogM.OpenConfirmProps
export type OpenCopyDialogProps = DialogM.OpenCopyDialogProps
export type SelectionMode = Selection.Mode
export type TreeAccessor<N> = TreeRows.Accessor<N>
export type TreeRow<N> = TreeRows.Row<N>
export type TreePaging = TreeRows.Paging
export type ColorPicker3Props = ColorPickerM.ColorPicker3Props
export type OpenColorPickerProps = ColorPickerM.OpenColorPickerProps
export type OpenSearchListProps<T> = SearchListM.OpenSearchListProps<T>
export type SearchListHandle = SearchListM.SearchListHandle
export type SearchComboProps<T> = ComboM.SearchComboProps<T>
export type VirtualTableProps<T> = VirtualTableM.VirtualTableProps<T>
export type VirtualColumn<T> = VirtualTableM.VirtualColumn<T>
export type TooltipProps = TooltipM.TooltipProps
export type TooltipHandle = TooltipM.TooltipHandle
export type VirtualRowsProps = VirtualRowsModuleM.VirtualRowsProps
export type PaneProps = SplitModuleM.PaneProps
export type SplitProps = SplitModuleM.SplitProps
export type SplitAxis = SplitModuleM.SplitAxis
export type SplitLayout = SplitModuleM.SplitLayout
-- Every devui type is reachable from this module; quad's own types (State, Source, Ref,
-- Slot, ...) are NOT re-exported here - the game takes them from its own setup module (README); inside the kit they
-- come from the kit's type module (`src/Quad.luau`)
-- Ref: 2026-10-20 S17 feedback/devplorer-2026-10-20.md
export type HoverHandle = InteractionM.HoverHandle
export type DragOptions = InteractionM.DragOptions
export type DragHandle = InteractionM.DragHandle
export type InputListener = InputService.Listener
export type InputTextProps = InputsM.InputTextProps
export type InputNumProps = InputsM.InputNumProps
export type DragNumProps = InputsM.DragNumProps
export type SliderNumProps = InputsM.SliderNumProps
export type InputVector2Props = InputsM.InputVector2Props
export type InputUDim2Props = InputsM.InputUDim2Props
export type InputColor3Props = InputsM.InputColor3Props

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Style = StyleM(q)
local Interaction = InteractionM(q)
local Overlay = OverlayM(q)
local Layout = LayoutM(q)
local Text = TextM(q)
local Button = ButtonM(q)
local WindowModule = WindowModuleM(q)
local Util = UtilM(q)
local Checkbox = CheckboxM(q)
local RadioButton = RadioButtonM(q)
local Inputs = InputsM(q)
local TreeModule = TreeModuleM(q)
local TabModule = TabModuleM(q)
local TableModule = TableModuleM(q)
local SelectableModule = SelectableModuleM(q)
local ProgressModule = ProgressModuleM(q)
local PlotModule = PlotModuleM(q)
local Combo = ComboM(q)
local Menu = MenuM(q)
local Dialog = DialogM(q)
local ColorPicker = ColorPickerM(q)
local SearchList = SearchListM(q)
local VirtualTable = VirtualTableM(q)
local Tooltip = TooltipM(q)
local VirtualRowsModule = VirtualRowsModuleM(q)
local SplitModule = SplitModuleM(q)

local Devui = {
	-- infrastructure
	Style = Style,
	Interaction = Interaction,
	Input = InputService,
	Overlay = Overlay,
	Util = Util,
	Types = Types,
	WindowManager = WindowModule.Manager,
	-- layout
	Kids = Layout.Kids,
	SameLine = Layout.SameLine,
	Group = Layout.Group,
	Indent = Layout.Indent,
	Separator = Layout.Separator,
	SeparatorText = Layout.SeparatorText,
	Split = SplitModule.Split,
	Pane = SplitModule.Pane,
	-- text
	Text = Text.Text,
	TextWrapped = Text.TextWrapped,
	TextColored = Text.TextColored,
	TextDisabled = Text.TextDisabled,
	LabelText = Text.LabelText,
	-- widgets
	Button = Button.Button,
	SmallButton = Button.SmallButton,
	Window = WindowModule.Window,
	-- inputs
	Checkbox = Checkbox,
	RadioButton = RadioButton,
	InputText = Inputs.InputText,
	InputNum = Inputs.InputNum,
	DragNum = Inputs.DragNum,
	SliderNum = Inputs.SliderNum,
	InputVector2 = Inputs.InputVector2,
	InputUDim2 = Inputs.InputUDim2,
	InputColor3 = Inputs.InputColor3,
	NumberFormat = Inputs.NumberFormat,
	-- structure
	Tree = TreeModule.Tree,
	CollapsingHeader = TreeModule.CollapsingHeader,
	Tab = TabModule.Tab,
	TabBar = TabModule.TabBar,
	Table = TableModule.Table,
	VirtualRows = VirtualRowsModule.VirtualRows,
	RowIndexAt = VirtualRowsModule.RowIndexAt,
	Selectable = SelectableModule.Selectable,
	SelectableOption = SelectableModule.SelectableOption,
	ProgressBar = ProgressModule.ProgressBar,
	PlotLines = PlotModule.PlotLines,
	PlotHistogram = PlotModule.PlotHistogram,
	-- popups
	Combo = Combo.Combo,
	ComboArray = Combo.ComboArray,
	ComboEnum = Combo.ComboEnum,
	MenuBar = Menu.MenuBar,
	Menu = Menu.Menu,
	MenuItem = Menu.MenuItem,
	MenuToggle = Menu.MenuToggle,
	OpenMenu = Menu.OpenMenu,
	MenuButton = Menu.MenuButton,
	PopupPanel = Menu.PopupPanel,
	OpenDialog = Dialog.OpenDialog,
	OpenConfirm = Dialog.OpenConfirm,
	OpenCopyDialog = Dialog.OpenCopyDialog,
	Selection = Selection,
	TreeRows = TreeRows,
	ColorModel = ColorModel,
	ColorPicker3 = ColorPicker.ColorPicker3,
	OpenColorPicker = ColorPicker.OpenColorPicker,
	OpenSearchList = SearchList.OpenSearchList,
	SearchCombo = Combo.SearchCombo,
	VirtualTable = VirtualTable,
	Tooltip = Tooltip.Tooltip,
}

-- every exported function is public surface: tag the table as built, so a usage error (`Util.fail`) blames the
-- caller's line and a new export needs no hand list
Util.tagSurface(Devui :: any)

return Devui
-- stylua: ignore start
end

-- The kit's entry: `local Devui = require(<this folder>)(q)` with the game's q (the Roblox provider installed).
-- Every copy of this kit with the same API generation shares one build per q (the string key - research
-- kit-packaging-plan 3.2: the key carries the generation B of the version A.B.C).
-- The entry takes the game's q as a QuadMarker, not the full `Quad.Q`: the full type is invariant in itself and
-- full of generic functions, so a q typed from another copy of quad_types fails the check even when it is the
-- same quad. The brand is checked here at run time; `Util.fail` needs a q, so this one raise
-- uses error level 2 - the entry is called directly by the game's code, so level 2 is that caller's line.
-- Ref: 2026-11-10 H-973 research/kit-packaging-plan.md 4.5
return function(marker: Quad.QuadMarker): typeof(build(nil :: any))
	if type(marker) ~= "table" or (marker :: any).__quadModule ~= true then
		error(`Devui: pass the game's q (the quad module your setup module returns, quad 4.1.0 or later) - got {typeof(marker)}`, 2)
	end
	local q = (marker :: any) :: Quad.Q -- the brand and AssertProvider below are the run-time check behind this cast
	q:AssertProvider("quad-roblox", "4.0^.0^")
	return q:GetOrCreate("quad_kit_roblox_devui_0", build)
end
-- stylua: ignore end
