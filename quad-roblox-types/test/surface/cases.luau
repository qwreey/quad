--!strict
--[[
	3.4.0 typed surface - the gate fixture `scripts/surface-gate.py` analyzes (not a spec: never run).
	Every NEG-marked line must get a diagnostic on that line and no other line may get one; OK-marked lines
	document the positives. The built-in surface (`Surface.BuiltinSurface`) and `q.ForClasses` are typed here
	without any runtime.
	Ref: release-3.4.0-plan 3 unit 2
]]

local QuadTypes = require("../../luau_packages/quad_types")
local Surface = require("../../src/Surface")
local q = (nil :: any) :: Surface.BuiltinSurface & {
	ForClasses: Surface.ForClasses,
	Source: <T>(v: T) -> QuadTypes.Source<T>,
	None: QuadTypes.None,
}

local Frame = q.Elem "Frame"
local TextLabel = q.Elem "TextLabel"
local TextButton = q.Elem "TextButton"
local ScrollingFrame = q.Elem "ScrollingFrame"
local FrameModifier = q.Modifier "Frame"
local GuiModifier = q.Modifier "GuiObject"
local LabelModifier = q.Modifier "TextLabel"
local FrameSpread = q.Spread "Frame"
local GuiSpread = q.Spread "GuiObject"
local ButtonSpread = q.Spread "TextButton"

-- elements
local f1 = Frame { Size = UDim2.fromOffset(10, 10), Visible = true, TextLabel { Text = "x" } } -- OK
local f2 = Frame { Visible = 5 } -- NEG wrong value
local f3 = Frame { Text = "x" } -- NEG not a Frame member
local f4 = Frame { AbsoluteSize = Vector2.zero } -- NEG read-only
local f5 = Frame { Parent = f1 } -- NEG Parent is not a prop
local f6 = Frame { UICorner = 8, UIPadding = UDim.new(0, 4) } -- OK shorthand
local f7 = Frame { Transparency = 0.5 } -- OK legacy member injected
local l1 = TextLabel { FontSize = Enum.FontSize.Size14, TextWrap = true } -- OK legacy members injected
local e0 = q.Elem "GuiObject" -- NEG abstract class is not creatable
local e1 = q.Elem "Fraem" -- NEG unknown class name

-- Modifier
local m1 = FrameModifier():BackgroundTransparency(0.5):Size(UDim2.new()) -- OK
local m2 = FrameModifier():Visible(5) -- NEG setter value
local g1 = GuiModifier():AsFrame():BackgroundTransparency(0.1) -- OK checked down-cast
local f8 = Frame { m1, g1, GuiModifier() } -- OK same class and ancestors
local f9 = Frame { LabelModifier() } -- NEG sibling-class Modifier
local m3 = FrameModifier():Size(function(old) return old end) -- OK the stored value as-is goes back in
local m4 = FrameModifier():Size(function(old) local _u: UDim2 = old; return nil end) -- NEG old may be a Tween/State/None
local pk = FrameModifier():Peek<<UDim2>>("Size")
local pkNeg: UDim2? = pk -- NEG Peek may return a Tween/State/None

-- Spread
local s1 = FrameSpread { Visible = true, LayoutOrder = 1 }
s1:Append(GuiSpread { ZIndex = 2 }) -- OK ancestor Spread
s1:Append(ButtonSpread {}) -- NEG sibling Spread into :Append
local r1 = s1:Append(GuiSpread {}) -- NEG :Append returns nothing
local s2 = FrameSpread { Visible = "x" } -- NEG Spread value
local f10 = Frame { s1, GuiSpread { Active = true } } -- OK
local l2 = TextLabel { ButtonSpread {} } -- NEG sibling Spread on an element
local rawMod = (nil :: any) :: QuadTypes.Modifier -- base's untyped `q.Raw.Modifier` value (tag `true`)
local rawSpread = (nil :: any) :: { read __quadSpread: true } -- base's untyped `q.Raw.Spread` value
local f11 = Frame { rawMod } -- NEG untyped Modifier: use q.Modifier "Class"
local f12 = Frame { rawSpread } -- NEG untyped Spread: use q.Spread "Class"

-- descriptors
local FrameOnEvent = q.OnEvent "Frame"
local f11 = Frame {
	FrameOnEvent "MouseEnter" (function(x, y) local _n: number = x + y end), -- OK callback typed from the class
	q.OnChange "Frame" "AbsoluteSize" (function(v) local _w: number = v.X end), -- OK read surface keeps ReadOnly
}
local d1 = FrameOnEvent "MouseEnterr" (function() end) -- NEG event name
local d2 = q.OnChange "Frame" "Visible" (function(v) local _s: string = v end) -- NEG callback type
local canvas = q.Source(UDim2.new())
local sf1 = ScrollingFrame { q.Out "ScrollingFrame" "CanvasSize" (canvas) } -- OK
local d3 = q.Out "ScrollingFrame" "CanvasSize" (q.Source(5)) -- NEG Out source type

-- Mapper
local mp = q.Mapper "Frame" ("Card") { Visible = true } -- OK
local mp2 = q.Mapper "Frame" ("Card") { Visible = 1 } -- NEG mapper prop value

-- component input positions
type CardProps = { Modifier: Surface.ModifierInto<Frame>?, FieldSpread: Surface.SpreadInto<TextBox>? }
local function Card(props: CardProps)
	return Frame { props.Modifier or q.None, TextLabel {} }
end
local c1 = Card { Modifier = GuiModifier() } -- OK ancestor Modifier into ModifierInto<Frame>
local c2 = Card { Modifier = LabelModifier() } -- NEG sibling Modifier into ModifierInto<Frame>
local c3 = Card { FieldSpread = GuiSpread {} } -- OK
local c4 = Card { FieldSpread = ButtonSpread {} } -- NEG sibling Spread into SpreadInto<TextBox>

-- maps
local pm: index<Surface.PropertyMap<Frame>, "Size"> = UDim2.new() -- OK
local pm2: index<Surface.PropertyMap<Frame>, "Size"> = 5 -- NEG

-- the escape: the user's own class map
type World = { Part: Part, BasePart: BasePart, Beam: Beam }
local W = q.ForClasses<<World>>()
local Part = W.Elem "Part"
local p1 = Part { Anchored = true, Size = Vector3.one, Position = Vector3.zero, Shape = Enum.PartType.Ball } -- OK
local p2 = Part { Anchored = 5 } -- NEG
local p3 = Part { AssemblyMass = 1 } -- NEG read-only
local bp = W.Modifier "BasePart" ()
local bs = W.Spread "BasePart" { CanCollide = false }
local p4 = Part { bp, bs, W.OnEvent "Part" "Touched" (function(hit) local _p: BasePart = hit end) } -- OK
local p5 = W.Elem "Frame" -- NEG not in the user map
local p6 = Frame { bs } -- NEG a BasePart Spread on a Frame

-- Ref markers and views (typing-limits 8.42): a full Ref meets every marker without a cast; the read
-- view and RefOutMarker are covariant, the write view and RefInMarker contravariant, RefMarker invariant.
-- Input-slot markers are checked in an optional slot too (8.26 - the full types are not).
local frameRef = (nil :: any) :: QuadTypes.Ref<Frame?>
local guiRef = (nil :: any) :: QuadTypes.Ref<GuiObject?>
local r1: QuadTypes.RefOut<GuiObject?> = frameRef -- OK
local r2: QuadTypes.RefOut<TextLabel?> = frameRef -- NEG read view of a narrower class
local r3: QuadTypes.RefIn<Frame?> = guiRef -- OK
local r4: QuadTypes.RefIn<GuiObject?> = frameRef -- NEG write view of a wider class
local r5: QuadTypes.RefMarker<Frame?> = frameRef -- OK
local r6: QuadTypes.RefMarker<GuiObject?> = frameRef -- NEG invariant
local r7: QuadTypes.RefOutMarker<GuiObject?> = frameRef -- OK
local r8: QuadTypes.RefInMarker<TextLabel?> = frameRef -- NEG
local r9: { read Handle: QuadTypes.RefInMarker<Frame?>? } = { Handle = guiRef } -- OK
local r10: { read Handle: QuadTypes.RefInMarker<GuiObject?>? } = { Handle = frameRef } -- NEG optional slot
local m1: QuadTypes.SourceMarker<number> = (nil :: any) :: QuadTypes.State<number> -- NEG derived State
-- SourceMarker is invariant (write slots, 8.41): a narrower Source must not fill a wider write slot, the same T must
local m3: QuadTypes.SourceMarker<number?> = (nil :: any) :: QuadTypes.Source<number> -- NEG narrower Source
local m4: { read V: QuadTypes.SourceMarker<number?>? } = { V = (nil :: any) :: QuadTypes.Source<number> } -- NEG optional slot
local m5: QuadTypes.SourceMarker<number?> = (nil :: any) :: QuadTypes.Source<number?> -- OK
local m6: QuadTypes.StateMarker<number?> = (nil :: any) :: QuadTypes.Source<number> -- OK read slot is covariant
local m2: { read C: QuadTypes.SlotMarker<TextLabel>? } = { C = (nil :: any) :: QuadTypes.Slot<Frame> } -- NEG optional slot

-- QuadMarker: a library entry slot for the game's q - the full module type satisfies it, others do not
-- Ref: H-973 round16
local qm1: QuadTypes.QuadMarker = (nil :: any) :: QuadTypes.Quad -- OK
local qm2: QuadTypes.QuadMarker = 5 -- NEG not a q
local qm3: QuadTypes.QuadMarker = { Version = "4.0.0" } -- NEG a table without the brand

-- Method fields are read-only: assigning over a method of a quad value is a type error (a read-write method field lets it pass).
-- An Observer callback's target is the full State, so a user may annotate it as one.
-- Ref: 2026-11-23 Q17 research/quad-types-shape-plan.md 3
local anyFn = (nil :: any) :: (...any) -> any
local numRef = (nil :: any) :: QuadTypes.Ref<number>
local numSrc = (nil :: any) :: QuadTypes.Source<number>
local blocker = (nil :: any) :: QuadTypes.Blocker
local fullQ = (nil :: any) :: QuadTypes.Quad
numRef.Callback = anyFn -- NEG Ref method is read-only
numSrc.Set = anyFn -- NEG Source method is read-only
numSrc.Observer = anyFn -- NEG State method is read-only
blocker.On = anyFn -- NEG Blocker method is read-only
fullQ.RunInit = anyFn -- NEG Quad method is read-only
local ob1 = numSrc:Observer(function(t: QuadTypes.State<number>) local _n: number = t:Get() end) -- OK full State annotation
local ob2 = numSrc:Observer(function(t) local _n: number = t:Get() end) -- OK unannotated still infers
local ob3 = numSrc:Observer(function(t) local _s: string = t:Get() end) -- NEG target value type

return {}
