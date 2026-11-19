--!strict
--[[
	Material 3 kit for quad (Roblox). The public entry: everything the kit exports is in the table at the end, and the
	component types are re-exported above it (`Material.ButtonProps`, `Material.Hooks`, ...).

	Contents (one line per module; the file header of each module is its documentation)
	  Foundation
	    Tokens        static M3 tokens: Color (baseline light/dark), Typography, Shape, Elevation, Motion, State
	    Theme         `Theme.new{ Scheme, Overrides }` / `Theme.default`: animated reactive color roles
	    Text          type-scale text Modifiers (`Text.Label("BodyLarge")`)
	    Interaction   hover/pressed/focused States + drag tracker (hook-based)
	    Ripple        CanvasGroup-clipped pressed ripple (3 transient instances per press)
	    StateLayer    the hover/focus/pressed overlay Frame
	    Interactive   Interaction + StateLayer + Ripple + focus ring in one call (what components use)
	    Elevation     `Elevation.Shadow{ Level }` (UIShadow) + `Elevation.Backdrop` (9-slice image fallback)
	    Overlay       the layer for menus / dialogs / snackbars / tooltips (Escape/B, selection trap, layer death)
	    Icons         the built-in icon images (Material Design Icons) with glyph fallbacks + `Icons.override`
	    GlyphButton   the small round glyph / image button (date picker, Snackbar close, Chip remove)
	    KeyNav        key / D-pad delivery for focusable controls (Slider, day cells, hue slider, SV area)
	    Input         the one place the kit reads UserInputService (`Input.use(listener)` for UI Labs stories)
	    Unit          how a stored number is shown and read back (`Slider` / `NumberField`'s `Unit`)
	    Util          asState / negate / interactable / visible / hooks / preHook / postHook helpers, the `Hooks` type
	  Components
	    Button, IconButton, FAB, SplitButton          actions
	    ButtonGroup                                   the M3 Expressive connected button group (the segmented button's
	                                                 place): a row of toggle cells, one selection (`Value`) or several
	                                                 (`Values`)
	    Checkbox, Radio, RadioGroup, Switch, Slider, RangeSlider   selection controls (Switch / Slider / RangeSlider are
	                                                 the M3 look; `M2.Switch` / `M2.Slider` / `M2.RangeSlider` the M2
	                                                 look with the same props and behaviour -`M2/init.luau`)
	    TextField, NumberField, Select, Menu          text input (NumberField: a number through a `Unit`) and menus
	    Card, Divider, List, ListItem, ListData       surfaces (`ListData` with `OnReorder` is the drag-to-reorder list:
	                                                 a handle per row, the owner edits `Items` - ListReorder/)
	    Dialog, Snackbar, Tooltip                     things that float (opened through an Overlay)
	    Chip, Tabs, LinearProgress, CircularProgress  chips, tabs, progress (+ the M3 Expressive LoadingIndicator and
	                                                 WavyProgress)
	    DatePicker, ColorPicker                       pickers (docked / modal / panel, the pure Calendar / ColorModel math)
	    TimePicker                                    time pickers: Dial (clock face) / Input (two fields) / Modal, the pure
	                                                 Clock math
	    SheetState, BottomSheetScaffold, ModalBottomSheet   bottom sheets (Compose: the docked standard sheet in a scaffold, the
	                                                 modal sheet opened through the Overlay, the shared sheet state)
	    SideSheet, ModalSideSheet                     side sheets (MDC SideSheetBehavior / SideSheetDialog)
	    DrawerState, ModalNavigationDrawer, DismissibleNavigationDrawer, PermanentNavigationDrawer   navigation drawers
	                                                 (in-tree layouts, Compose) + ModalDrawerSheet / DismissibleDrawerSheet /
	                                                 PermanentDrawerSheet + NavigationDrawerItem / NavigationDrawerItems /
	                                                 NavigationDrawerHeadline / NavigationDrawerDivider
	    ShortNavigationBar, WideNavigationRail, WideNavigationRailState   the navigation bar (M3 Expressive, 64 tall) and the
	                                                 collapsed / expanded navigation rail (Compose), sharing the destination
	                                                 model with the drawer; Badge (the M3 badge, used on their icons)
	    TopAppBar, CenterAlignedTopAppBar, MediumTopAppBar, MediumFlexibleTopAppBar, LargeTopAppBar, LargeFlexibleTopAppBar,
	    TopAppBarState, TopAppBarDefaults, BottomAppBar, FlexibleBottomAppBar   app bars (Compose AppBar.kt: the six top bars,
	                                                 the scroll behaviors driven by a ScrollingFrame, the bottom app bar and
	                                                 the flexible one = the docked toolbar)
	    HorizontalFloatingToolbar, VerticalFloatingToolbar   M3 Expressive floating toolbars (standard / vibrant, optional FAB)
	    Scaffold                                      the screen frame (Compose Scaffold): top bar, bottom bar, FAB, snackbar
	                                                 host around the content, which sits between the bars (+ `FabPosition`,
	                                                 the content's `PaddingValues`)
	  (The Gallery is not part of the kit: it lives in `<kit>/gallery`, outside `src`, and uses this table like any consumer.)

	API CONVENTIONS (the same everywhere; a new component follows them, a reviewer checks them)
	  Value and callbacks
	    * Form controls - Checkbox, Switch, Radio, Slider, TextField, Select, DatePicker (Docked / Range), ColorPicker,
	      TimePicker (Dial / Input) -
	      take `Value` (a `Source`, two-way: the component reads it and a USER action writes it) and fire
	      `OnChange(new)` after a user-originated change only (never for a programmatic write). Checkbox and Switch ALSO
	      accept the controlled form `Checked: StateMarker<boolean>` + `OnChange` (nothing is written; the owner decides);
	      giving both `Value` and `Checked` is an error. The two-ended controls (RangeSlider, DatePicker.RangeDocked) take
	      two such Sources, `Start` and `End`, and pass both to `OnChange`.
      ButtonGroup takes ONE of two Sources, by selection model: `Value: SourceMarker<string?>` + `OnChange(key?)` (single) or
      `Values: SourceMarker<{ [string]: boolean }>` + `OnValuesChange(new)` (multiple); both or neither is an error.
	    * Choice / indicator components - Chip.Filter, Tabs, ListItem, IconButton (toggle), Menu.Item - use `Selected`.
	      Their change callback is also `OnChange` (Chip.Filter, Tabs).
	    * Text: action / button text is `Label` everywhere (Button, Chip, Tabs' tab, Menu.Item, Snackbar action, Dialog
	      action). The only plain `Text` is the message of a Snackbar (and display text of read-only labels).
	    * `Disabled: boolean | StateMarker<boolean>` on everything that can be disabled (including list/menu items and radio options).
	  Hosts
	    * `Theme: Theme?` (default `Theme.default`), `Modifier: q.ModifierInto<Class>?` (the host's class -`q.ModifierInto<TextButton>`,
	      `q.ModifierInto<Frame>`, ... from `Quad.luau`; never a local `typeof(q.Modifier "X" ())` alias), `Hooks: Hooks?` on every
	      component that returns a host instance. `Hooks = { any }` is the one exported alias: values placed in the host's
	      ARRAY part (a `Tooltip.hook(...).Hook`, `q.OnChange`, a ref, ...). Use `table.unpack(Util.hooks(props.Hooks))` as
	      the LAST entry of the host constructor (a multi-value call is truncated anywhere else).
	    * The host's `Name` lives in the component's base Modifier (`local hostName = q.Modifier "TextButton" ():Name("Button")`
	      at module level), NOT inline in the host's string keys: an inline key always beats a Modifier, so the caller's
	      `Modifier = q.Modifier "TextButton" ():Name("SaveButton")` could not rename it. Order in the array part: kit base
	      Modifier(s), then `props.Modifier` (later wins). Names of the host's inner children (`Label`, `Icon`, `Outline`,
	      `Content` ...) stay inline. A component that builds its host through another kit component passes its
	      Modifier along (the caller's still wins).
	    * App bars and toolbars take their icon buttons as DATA (`Material.AppBarAction` = { Icon, Label, OnClick?, Checked?,
	      OnCheckedChange?, Disabled? } - Compose's AppBarRow items: a tooltip of the Label, an overflow menu past
	      `MaxItemCount`) or as instances placed as given.
	  Opened things
	    * Everything that is opened - an Overlay entry, Menu.open, Dialog.open, DatePicker.Modal.open, ColorPicker.Modal.open,
	      TimePicker.Modal.open, ModalBottomSheet.open, ModalSideSheet.open,
	      a Snackbar item, a Tooltip hook - returns ONE handle shape: closures WITHOUT self, `handle.Close(result?)` and
	      `handle.IsOpen: State<boolean>` (Overlay handles also have `Closing`, Dialog `Result`, Snackbar `Visible` / `Done` /
	      the `Dismiss` alias, the modal sheets `SheetState`). `result` is `unknown`.
	  Sliding surfaces
	    * Sheets and drawers are driven by a state object, as in Compose: `SheetState` (Hidden / PartiallyExpanded /
	      Expanded) and `DrawerState` (Closed / Open) - and the rail's `WideNavigationRailState` (Collapsed / Expanded) - , with
	      `CurrentValue` (settled) / `TargetValue` States and closures (`Expand`, `Show`, `Hide`, `Open`, `Close`, `Toggle`,
	      ...). They are not form values: no `Value` / `OnChange`.
	    * Navigation destinations share ONE item model (`Material.NavigationDestination<K>` = { Key, Label, Icon, Badge }) and
	      the Tabs selection rule: `Selected: SourceMarker<K>` for the whole set, `OnChange` after a user click that changed it,
	      `OnClick` on every click (NavigationDrawerItems, ShortNavigationBar, WideNavigationRail). A single row
	      (`NavigationDrawerItem`) takes `Selected: boolean | StateMarker<boolean>` like every indicator component.
	  Types
	    * Props types are exported `read`-field tables; optional inputs are `T?`; reactive inputs are `T | StateMarker<T>`,
	      two-way inputs `SourceMarker<T>` (invariant: the Source passed must be exactly `Source<K>`). Where a generic component's
	      K is not inferred, spell it out (`Tabs<<string>>`).
	    * Type names are NOT uniform; the `export type` block below is the source. Props are `<Name>Props`, open options
	      `<Name>Options` / `<Name>OpenOptions`, handles `<Name>Handle`. Where a type would share its name with a VALUE
	      module the type gets a suffix: `Material.Overlay.new()` returns `Material.OverlayType` (`Material.Overlay` is not a
	      type), while `Material.Theme` is both the value and the type.

	HOW TO WRITE A MATERIAL COMPONENT (the checklist every component of this kit follows)
	1. Plain function `Component(props: Props)` returning the host instance. `Props` is an exported type with
	   `read` fields; optional inputs are `T?`. Reactive inputs are `T | StateMarker<T>` (convert once with
	   `Util.asState(props.Disabled)` - never branch on State vs plain per use). A Source the component writes back is
   typed `SourceMarker<T>` and taken back once at entry with `q.Marker.toSource(props.Value)`. A bad prop raises with
	   `Util.fail("Component", "what is wrong")` - never `error(msg, n)`; exports are tagged below, a method of a built
	   object is tagged by its constructor (`Util.tagSurface(obj)`).
	2. Theme: `local theme = Theme.resolve(props.Theme)`. Plug `theme.Color.<Role>` (animated State<Color3>)
	   straight into properties. For color MATH or choosing between roles use `theme.Raw.<Role>` inside a
	   `:Compute`, then `:Apply(q.Animate(...))` once on the result (see Button/Style.luau `disabledPick`).
	3. Typography: `Text.Label("LabelLarge")` Modifier in the label's array part; sizes/shapes/motion/state
	   opacities come from `Tokens.*` - never hard-code a number a token already names.
	4. Interaction visuals: `local fx = Interactive.new({ Theme, Disabled, OnColor, Corner })` and place
	   `fx.Hook` (array part of the host), then `fx.Layer` (array part, BEFORE the content). Use
	   `fx.Hovered/Pressed/Focused` for extra logic. Disabled hosts also get `Interactable = Util.interactable(disabled)`.
	5. Elevation: `Elevation.Shadow({ Level = <number | State<number>>, Theme })` as a child of the host.
	6. Shape: ONE `UICorner = Tokens.Shape.corner(role)` on the host and the SAME value to `Interactive`.
	7. Optional caller styling: `props.Modifier` goes in the array part AFTER the component's base Modifier
	   (later wins), never `or nil` -`props.Modifier or q.None`. Keep Size/AutomaticSize in the base Modifier
	   (not inline) so callers can override them. The host's `Name` goes in a base Modifier too (a module-level
	   `q.Modifier "Class" ():Name("...")`, first in the array part) - never `Name = "..."` inline on the host, which would beat
	   the caller's `:Name(...)`; inner children keep inline names. `props.Hooks` goes last (`table.unpack(Util.hooks(props.Hooks))`).
	8. Overlays (menus, dialogs, snackbars, tooltips): do not parent them yourself - `Overlay.default():Open({
	   Content = ..., Scrim = ..., DismissOnEscape = ..., TrapSelection = ... })` (or the app's own `Overlay.new()`);
	   the content mounts snapped and animates from a `Util.postHook`. Escape/B, selection trapping and layer-death
	   finalization belong to the Overlay - a component does not wire its own.
	9. Instance budget: a component is ONE host GuiObject + UICorner (+UIStroke/UIPadding) + the interaction
	   layer (3). Anything that appears/moves goes in a Slot; static children are bound to the host.
	10. Spec per component: mount, interaction, Source round trip, dispose, `H.assertNoDebugOutput`.
	Style notes: `const` and `<<T>>` explicit type arguments are fine (test/run.sh runs specs on a rewritten mirror
	because Lune 0.10.5 cannot parse them). For lifecycle hooks `Util.preHook`/`postHook` wrap
	`q.PreRef(nil :: GuiObject?):Callback(fn)` (`q.OnCreated<<Class>>` works too).
]]

local ThemeModuleM = require("@self/Theme")
local InteractionM = require("@self/Interaction")
local RippleM = require("@self/Ripple")
local OverlayM = require("@self/Overlay")
local Icons = require("@self/Icons")
local ButtonM = require("@self/Button")
local IconButtonM = require("@self/Button/IconButton")
local FABM = require("@self/Button/FAB")
local SplitButtonM = require("@self/Button/Split")
local ButtonGroupM = require("@self/Button/Group")
local CheckboxM = require("@self/Checkbox")
local RadioModuleM = require("@self/Radio")
local SwitchM = require("@self/Switch")
local SliderM = require("@self/Slider")
local UnitModule = require("@self/Unit")
local RangeSliderM = require("@self/Slider/Range")
local M2M = require("@self/M2")
local TextFieldM = require("@self/TextField")
local NumberFieldM = require("@self/NumberField")
local MenuM = require("@self/Menu")
local SelectM = require("@self/Select")
local CardM = require("@self/Card")
local DividerM = require("@self/Divider")
local ListModuleM = require("@self/List")
local DialogM = require("@self/Dialog")
local SnackbarM = require("@self/Snackbar")
local TooltipM = require("@self/Tooltip")
local ChipM = require("@self/Chip")
local TabsM = require("@self/Tabs")
local ProgressM = require("@self/Progress")
local DatePickerM = require("@self/DatePicker")
local ColorPickerModuleM = require("@self/ColorPicker")
local TimePickerModuleM = require("@self/TimePicker")
local SheetStateModuleM = require("@self/Sheet/State")
local BottomSheetM = require("@self/BottomSheet")
local SideSheetModuleM = require("@self/SideSheet")
local NavigationDrawerM = require("@self/NavigationDrawer")
local DestinationM = require("@self/Navigation/Destination")
local NavigationBarM = require("@self/NavigationBar")
local NavigationRailM = require("@self/NavigationRail")
local BadgeModuleM = require("@self/Badge")
local AppBarM = require("@self/AppBar")
local ToolbarM = require("@self/Toolbar")
local ScaffoldModuleM = require("@self/Scaffold")
local UtilM = require("@self/Util")
local Quad = require("@self/Quad")

export type Theme = ThemeModuleM.Theme
export type SchemeName = ThemeModuleM.SchemeName
export type Role = ThemeModuleM.Role
export type Hooks = UtilM.Hooks
export type ThemeOverrides = ThemeModuleM.Overrides
export type ThemeOptions = ThemeModuleM.Options
-- Overlay
export type Handle = OverlayM.Handle
export type OverlayHandle = OverlayM.Handle
export type OverlayType = OverlayM.Overlay
export type OverlayOptions = OverlayM.Options
export type OverlayOpenOptions = OverlayM.OpenOptions
export type OverlayCloseReason = OverlayM.CloseReason
export type OverlayOnCloseFn = OverlayM.OnCloseFn
-- variants
export type ButtonVariant = ButtonM.Variant
export type IconButtonVariant = IconButtonM.Variant
export type SplitButtonVariant = SplitButtonM.Variant
export type ButtonGroupVariant = ButtonGroupM.Variant
export type ButtonIconPosition = ButtonM.IconPosition
export type SliderSize = SliderM.Size
export type SliderOrientation = SliderM.Orientation
export type CardVariant = CardM.Variant
export type TabsVariant = TabsM.Variant
export type TextFieldVariant = TextFieldM.Variant
export type ButtonProps = ButtonM.Props
export type IconButtonProps = IconButtonM.Props
export type FABProps = FABM.Props
export type SplitButtonProps = SplitButtonM.Props
export type ButtonGroupProps = ButtonGroupM.Props
export type ButtonGroupItem = ButtonGroupM.Item
export type CheckboxProps = CheckboxM.Props
export type RadioProps<T> = RadioModuleM.Props<T>
export type RadioGroupProps<T> = RadioModuleM.GroupProps<T>
export type SwitchProps = SwitchM.Props
export type SliderProps = SliderM.Props
export type Unit = UnitModule.Unit
export type RangeSliderProps = RangeSliderM.Props
export type M2SliderProps = M2M.SliderProps
export type M2RangeSliderProps = M2M.RangeSliderProps
export type M2SwitchProps = M2M.SwitchProps
export type TextFieldProps = TextFieldM.Props
export type NumberFieldProps = NumberFieldM.Props
export type MenuItem = MenuM.Item
export type MenuEntry = MenuM.Entry
export type MenuOpenOptions = MenuM.OpenOptions
export type MenuButtonProps = MenuM.ButtonProps
export type SelectProps<T> = SelectM.Props<T>
export type CardProps = CardM.Props
export type DividerProps = DividerM.Props
export type ListItemProps = ListModuleM.ItemProps
export type ListProps = ListModuleM.Props
export type ListDataProps<T> = ListModuleM.DataProps<T>
export type DialogOptions = DialogM.OpenOptions
export type DialogHandle = DialogM.Handle
export type DialogAction = DialogM.Action
export type DialogConfirmOptions = DialogM.ConfirmOptions
export type SnackbarShowOptions = SnackbarM.ShowOptions
export type SnackbarOptions = SnackbarM.Options
export type SnackbarItem = SnackbarM.Item
export type SnackbarHost = SnackbarM.Host
export type SnackbarAction = SnackbarM.Action
export type SnackbarDismissReason = SnackbarM.DismissReason
export type SnackbarPosition = SnackbarM.Position
export type TooltipOptions = TooltipM.Options
export type TooltipHandle = TooltipM.Handle
export type TooltipPlainProps = TooltipM.PlainProps
export type ChipAssistProps = ChipM.AssistProps
export type ChipFilterProps = ChipM.FilterProps
export type ChipInputProps = ChipM.InputProps
export type ChipSetProps<T> = ChipM.ChipSetProps<T>
export type TabsProps<K> = TabsM.Props<K>
export type Tab<K> = TabsM.Tab<K>
export type LinearProgressProps = ProgressM.LinearProps
export type CircularProgressProps = ProgressM.CircularProps
export type LoadingIndicatorProps = ProgressM.LoadingIndicatorProps
export type WavyProgressProps = ProgressM.WavyProps
export type Date = DatePickerM.Date
export type DatePickerDockedProps = DatePickerM.DockedProps
export type DatePickerRangeProps = DatePickerM.RangeDockedProps
export type DatePickerModalOptions = DatePickerM.ModalOptions
export type DatePickerLocale = DatePickerM.Locale
export type ColorPickerProps = ColorPickerModuleM.PanelProps
export type ColorPickerModalOptions = ColorPickerModuleM.ModalOptions
export type HSV = ColorPickerModuleM.HSV
export type ColorPickerMode = ColorPickerModuleM.Mode
export type Time = TimePickerModuleM.Time
export type TimePickerLocale = TimePickerModuleM.Locale
export type TimePickerLayoutType = TimePickerModuleM.LayoutType
export type TimePickerDisplayMode = TimePickerModuleM.DisplayMode
export type TimePickerDialProps = TimePickerModuleM.DialProps
export type TimePickerInputProps = TimePickerModuleM.InputProps
export type TimePickerModalOptions = TimePickerModuleM.ModalOptions
-- sheets
export type SheetValue = SheetStateModuleM.SheetValue
export type SheetState = SheetStateModuleM.SheetState
export type SheetStateOptions = SheetStateModuleM.Options
export type BottomSheetScaffoldProps = BottomSheetM.ScaffoldProps
export type ModalBottomSheetOptions = BottomSheetM.ModalOptions
export type ModalBottomSheetHandle = BottomSheetM.ModalHandle
export type SideSheetEdge = SideSheetModuleM.Edge
export type SideSheetProps = SideSheetModuleM.Props
export type ModalSideSheetOptions = SideSheetModuleM.ModalOptions
export type ModalSideSheetHandle = SideSheetModuleM.ModalHandle
-- navigation
export type NavigationDestination<K> = DestinationM.Destination<K>
export type DrawerValue = NavigationDrawerM.DrawerValue
export type DrawerState = NavigationDrawerM.DrawerState
export type DrawerStateOptions = NavigationDrawerM.DrawerStateOptions
export type ModalNavigationDrawerProps = NavigationDrawerM.ModalProps
export type DismissibleNavigationDrawerProps = NavigationDrawerM.DismissibleProps
export type PermanentNavigationDrawerProps = NavigationDrawerM.PermanentProps
export type DrawerSheetProps = NavigationDrawerM.SheetProps
export type NavigationDrawerItemProps = NavigationDrawerM.ItemProps
export type NavigationDrawerHeadlineProps = NavigationDrawerM.HeadlineProps
export type NavigationDrawerDividerProps = NavigationDrawerM.DividerProps
export type NavigationDrawerItemsProps<K> = NavigationDrawerM.ItemsProps<K>
export type NavigationDrawerEntry<K> = NavigationDrawerM.Entry<K>
export type ShortNavigationBarProps<K> = NavigationBarM.Props<K>
export type ShortNavigationBarArrangement = NavigationBarM.Arrangement
export type NavigationItemIconPosition = NavigationBarM.IconPosition
export type WideNavigationRailProps<K> = NavigationRailM.Props<K>
export type WideNavigationRailArrangement = NavigationRailM.Arrangement
export type WideNavigationRailValue = NavigationRailM.Value
export type WideNavigationRailState = NavigationRailM.WideNavigationRailState
export type WideNavigationRailStateOptions = NavigationRailM.StateOptions
export type BadgeProps = BadgeModuleM.Props
-- app bars and toolbars
export type AppBarAction = AppBarM.Action
export type AppBarEntry = AppBarM.Entry
export type TopAppBarProps = AppBarM.TopAppBarProps
export type TopAppBarAlignment = AppBarM.TopAppBarAlignment
export type BottomAppBarProps = AppBarM.BottomAppBarProps
export type FlexibleBottomAppBarProps = AppBarM.FlexibleBottomAppBarProps
export type FlexibleBottomAppBarArrangement = AppBarM.FlexibleArrangement
export type AppBarFab = AppBarM.Fab
export type TopAppBarState = AppBarM.TopAppBarState
export type TopAppBarStateOptions = AppBarM.TopAppBarStateOptions
export type TopAppBarScrollBehavior = AppBarM.TopAppBarScrollBehavior
export type TopAppBarScrollBehaviorOptions = AppBarM.ScrollBehaviorOptions
export type HorizontalFloatingToolbarProps = ToolbarM.HorizontalProps
export type VerticalFloatingToolbarProps = ToolbarM.VerticalProps
export type FloatingToolbarColors = ToolbarM.Colors
-- scaffold
export type ScaffoldProps = ScaffoldModuleM.Props
export type FabPosition = ScaffoldModuleM.FabPosition
export type PaddingValues = ScaffoldModuleM.PaddingValues

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local ThemeModule = ThemeModuleM(q)
local Interaction = InteractionM(q)
local Ripple = RippleM(q)
local Overlay = OverlayM(q)
local Button = ButtonM(q)
local IconButton = IconButtonM(q)
local FAB = FABM(q)
local SplitButton = SplitButtonM(q)
local ButtonGroup = ButtonGroupM(q)
local Checkbox = CheckboxM(q)
local RadioModule = RadioModuleM(q)
local Switch = SwitchM(q)
local Slider = SliderM(q)
local RangeSlider = RangeSliderM(q)
local M2 = M2M(q)
local TextField = TextFieldM(q)
local NumberField = NumberFieldM(q)
local Menu = MenuM(q)
local Select = SelectM(q)
local Card = CardM(q)
local Divider = DividerM(q)
local ListModule = ListModuleM(q)
local Dialog = DialogM(q)
local Snackbar = SnackbarM(q)
local Tooltip = TooltipM(q)
local Chip = ChipM(q)
local Tabs = TabsM(q)
local Progress = ProgressM(q)
local DatePicker = DatePickerM(q)
local ColorPickerModule = ColorPickerModuleM(q)
local TimePickerModule = TimePickerModuleM(q)
local SheetStateModule = SheetStateModuleM(q)
local BottomSheet = BottomSheetM(q)
local SideSheetModule = SideSheetModuleM(q)
local NavigationDrawer = NavigationDrawerM(q)
local NavigationBar = NavigationBarM(q)
local NavigationRail = NavigationRailM(q)
local BadgeModule = BadgeModuleM(q)
local AppBar = AppBarM(q)
local Toolbar = ToolbarM(q)
local ScaffoldModule = ScaffoldModuleM(q)
local Util = UtilM(q)

local Material = {
	Tokens = require("@self/Tokens"),
	Theme = ThemeModule,
	Text = require("@self/Text")(q),
	Interaction = Interaction,
	Ripple = Ripple,
	StateLayer = require("@self/StateLayer")(q),
	Interactive = require("@self/Interactive")(q),
	Elevation = require("@self/Elevation")(q),
	Overlay = Overlay,
	Icons = Icons,
	Util = Util,
	GlyphButton = require("@self/GlyphButton")(q),
	KeyNav = require("@self/KeyNav")(q),
	Input = require("@self/Input"),
	Button = Button,
	IconButton = IconButton,
	FAB = FAB,
	SplitButton = SplitButton,
	ButtonGroup = ButtonGroup,
	-- selection
	Checkbox = Checkbox,
	Radio = RadioModule.Radio,
	RadioGroup = RadioModule.RadioGroup,
	Switch = Switch,
	Slider = Slider,
	RangeSlider = RangeSlider,
	-- how a stored number is shown and read back ({ Scale, Decimals?, Prefix?, Suffix? } -`Slider`'s `Unit` prop)
	Unit = UnitModule,
	-- Material 2 looks (same props / behaviour as the defaults above)
	M2 = M2,
	-- text input & menus
	TextField = TextField,
	-- a TextField whose value is a number, shown and read back through a `Unit` (kit addition)
	NumberField = NumberField,
	Menu = Menu,
	Select = Select,
	-- surfaces & overlays
	Card = Card,
	Divider = Divider,
	List = ListModule.List,
	ListItem = ListModule.ListItem,
	ListData = ListModule.ListData,
	Dialog = Dialog,
	Snackbar = Snackbar,
	Tooltip = Tooltip,
	-- chips, tabs, progress
	Chip = Chip,
	Tabs = Tabs,
	LinearProgress = Progress.LinearProgress,
	CircularProgress = Progress.CircularProgress,
	LoadingIndicator = Progress.LoadingIndicator,
	WavyProgress = Progress.WavyProgress,
	-- pickers
	DatePicker = DatePicker,
	ColorPicker = ColorPickerModule, -- .Panel / .Modal.open / .ColorModel
	TimePicker = TimePickerModule, -- .Dial / .Input / .Modal.open / .Clock
	-- sheets
	SheetState = SheetStateModule.SheetState,
	BottomSheetScaffold = BottomSheet.BottomSheetScaffold,
	ModalBottomSheet = BottomSheet.ModalBottomSheet, -- .open
	SideSheet = SideSheetModule.SideSheet,
	ModalSideSheet = SideSheetModule.ModalSideSheet, -- .open
	-- navigation drawer
	DrawerState = NavigationDrawer.DrawerState,
	ModalNavigationDrawer = NavigationDrawer.ModalNavigationDrawer,
	DismissibleNavigationDrawer = NavigationDrawer.DismissibleNavigationDrawer,
	PermanentNavigationDrawer = NavigationDrawer.PermanentNavigationDrawer,
	ModalDrawerSheet = NavigationDrawer.ModalDrawerSheet,
	DismissibleDrawerSheet = NavigationDrawer.DismissibleDrawerSheet,
	PermanentDrawerSheet = NavigationDrawer.PermanentDrawerSheet,
	NavigationDrawerItem = NavigationDrawer.NavigationDrawerItem,
	NavigationDrawerItems = NavigationDrawer.NavigationDrawerItems,
	NavigationDrawerHeadline = NavigationDrawer.NavigationDrawerHeadline,
	NavigationDrawerDivider = NavigationDrawer.NavigationDrawerDivider,
	-- navigation bar / rail
	ShortNavigationBar = NavigationBar,
	WideNavigationRail = NavigationRail.WideNavigationRail,
	WideNavigationRailState = NavigationRail.WideNavigationRailState,
	Badge = BadgeModule.Badge,
	-- app bars
	TopAppBar = AppBar.TopAppBar,
	CenterAlignedTopAppBar = AppBar.CenterAlignedTopAppBar,
	MediumTopAppBar = AppBar.MediumTopAppBar,
	MediumFlexibleTopAppBar = AppBar.MediumFlexibleTopAppBar,
	LargeTopAppBar = AppBar.LargeTopAppBar,
	LargeFlexibleTopAppBar = AppBar.LargeFlexibleTopAppBar,
	TopAppBarState = AppBar.TopAppBarState,
	TopAppBarDefaults = AppBar.TopAppBarDefaults,
	BottomAppBar = AppBar.BottomAppBar,
	FlexibleBottomAppBar = AppBar.FlexibleBottomAppBar,
	-- toolbars
	HorizontalFloatingToolbar = Toolbar.HorizontalFloatingToolbar,
	VerticalFloatingToolbar = Toolbar.VerticalFloatingToolbar,
	-- screen layout
	Scaffold = ScaffoldModule.Scaffold,
}

-- every exported function is public surface: tag the table as built, so a usage error (`Util.fail`) blames the
-- caller's line and a new export needs no hand list
Util.tagSurface(Material :: any)

return Material
-- stylua: ignore start
end

-- The kit's entry: `local Material = require(<this folder>)(q)` with the game's q (the Roblox provider installed).
-- Every copy of this kit with the same API generation shares one build per q (the string key - research
-- kit-packaging-plan 3.2: the key carries the generation B of the version A.B.C, 0 until the first release).
-- The entry takes the game's q as a QuadMarker, not the full `Quad.Q`: the full type is invariant in itself and
-- full of generic functions, so a q typed from another copy of quad_types fails the check even when it is the
-- same quad. The brand is checked here at run time; `Util.fail` needs a q, so this one raise
-- uses error level 2 - the entry is called directly by the game's code, so level 2 is that caller's line.
-- Ref: 2026-11-10 H-973 research/kit-packaging-plan.md 4.5
return function(marker: Quad.QuadMarker): typeof(build(nil :: any))
	if type(marker) ~= "table" or (marker :: any).__quadModule ~= true then
		error(`Material: pass the game's q (the quad module your setup module returns, quad 4.1.0 or later) - got {typeof(marker)}`, 2)
	end
	local q = (marker :: any) :: Quad.Q -- the brand and AssertProvider below are the run-time check behind this cast
	q:AssertProvider("quad-roblox", "4.0^.0^")
	return q:GetOrCreate("quad_kit_roblox_material_0", build)
end
-- stylua: ignore end
