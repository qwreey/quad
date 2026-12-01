--!strict
-- Pane splits (Devui.Split / Devui.Pane): the arrangement (InitialRatio, gutter, splitter), seam drags (only the two
-- items beside a seam change inside a run of one axis), floors and giving way, a resized outside, the header row (Title,
-- Collapsible), folding on both axes and the fold rule, a fold's or a hidden pane's room going to its neighbour and
-- coming back at its size (through drags too), Visible, an Axis switch (the content kept, a ratio per axis), the
-- SavedLayout (written, applied, corrected, checked, a Collapsed-only write handing over), usage errors, and the
-- connections after a drag and a destroy.
local H = require("./support/harness")
local q = H.attach(require("./support/Quad"))
q.debug = true
local DevuiM = require("../src")
local Devui = DevuiM(q)
local Kids = Devui.Kids

type SplitAxis = DevuiM.SplitAxis
type SplitLayout = DevuiM.SplitLayout

local UIS = H.UserInputService
local M1 = Enum.UserInputType.MouseButton1
local MOVE = Enum.UserInputType.MouseMovement
-- the default style: header row / fold bar 19 px, gutter 6 px, plain floor 38 px
local FH = Devui.Style.default.FrameHeight:Get()
local T = Devui.Style.default.Metrics.WindowResizePadding:Get().X

local function conns(): number
	local function n(sig: any): number
		return #sig.connections
	end
	return n(UIS.InputChanged) + n(UIS.InputEnded) + n(UIS.WindowFocusReleased)
end
local function mouse(t: Enum.UserInputType, x: number, y: number, state: Enum.UserInputState?): any
	return H.input({ UserInputType = t, Position = Vector3.new(x, y, 0), UserInputState = state })
end
local function child(f: any, name: string): any
	for _, c in f:GetChildren() do
		if c.Name == name then
			return c
		end
	end
	error(`no {name} under {f.Name}`)
end
local function err(fn: () -> ()): string
	local ok, e = pcall(fn)
	assert(not ok, "expected an error")
	return tostring(e)
end
-- an instance's rectangle in the outermost Split's frame: x, y, w, h
local function rect(f: any): (number, number, number, number)
	local x, y = f.Position.X.Offset, f.Position.Y.Offset
	local cursor = f.Parent
	while cursor ~= nil and (cursor.Name == "Pane" or cursor.Name == "Split") do
		x += cursor.Position.X.Offset
		y += cursor.Position.Y.Offset
		cursor = cursor.Parent
	end
	return x, y, f.Size.X.Offset, f.Size.Y.Offset
end
local function at(f: any, x: number, y: number, w: number, h: number): boolean
	local ax, ay, aw, ah = rect(f)
	return f.Visible == true and ax == x and ay == y and aw == w and ah == h
end
local function where(f: any): string
	local x, y, w, h = rect(f)
	return `{x},{y} {w}x{h} visible={f.Visible}`
end
-- press `split`'s splitter, move by (dx, dy), release (unless keepDown: then the release is returned)
local function dragSeam(split: any, dx: number, dy: number, keepDown: boolean?): () -> ()
	local sp = child(split, "Splitter")
	assert(sp.Visible, "the splitter shows")
	local x0, y0 = rect(sp)
	x0 += 2
	y0 += 2
	H.fire(sp, "InputBegan", mouse(M1, x0, y0))
	UIS.InputChanged:Fire(mouse(MOVE, x0 + dx, y0 + dy), false)
	local function release()
		UIS.InputEnded:Fire(mouse(M1, x0 + dx, y0 + dy, Enum.UserInputState.End), false)
	end
	if not keepDown then
		release()
	end
	return release
end
local function pane(key: string, extra: { [string]: any }?): any
	local props: { [string]: any } = { Key = key, Children = Kids(Devui.Text({ Text = key })) }
	for k, v in extra or {} do
		props[k] = v
	end
	return Devui.Pane(props :: any)
end
local function lay(root: any, w: number, h: number)
	H.setAbs(root, 0, 0, w, h)
end

H.section("left | right at its InitialRatio, the splitter in the gutter between", function()
	local a, b = pane("a"), pane("b")
	local root = Devui.Split({ Axis = "LeftRight", InitialRatio = 0.25, First = a, Second = b })
	assert(not a.Visible and not b.Visible, "nothing shows before the first layout")
	lay(root, 400 + T, 300)
	assert(at(a, 0, 0, 100, 300), where(a))
	assert(at(b, 100 + T, 0, 300, 300), where(b))
	assert(at(child(root, "Splitter"), 100, 0, T, 300), where(child(root, "Splitter")))
	assert(child(a, "Content").Visible, "the content shows")
	q.dispose(root)
	H.assertNoDebugOutput("left | right")
end)

H.section("top / bottom and nested splits of the other axis move as one", function()
	local a, b, c = pane("a"), pane("b"), pane("c")
	local inner = Devui.Split({ Axis = "TopBottom", InitialRatio = 0.5, First = b, Second = c })
	local root = Devui.Split({ Axis = "LeftRight", InitialRatio = 0.5, First = a, Second = inner })
	lay(root, 200 + T, 100 + T)
	assert(at(a, 0, 0, 100, 100 + T), where(a))
	assert(at(inner, 100 + T, 0, 100, 100 + T), where(inner))
	assert(at(b, 100 + T, 0, 100, 50), where(b))
	assert(at(c, 100 + T, 50 + T, 100, 50), where(c))
	q.dispose(root)
	H.assertNoDebugOutput("nested")
end)

-- [A 200] 1 [B 600] 2 [C 200] as A | (B | C), gutters included: 200 + 6 + 600 + 6 + 200
local function threeInARow(
	extraA: { [string]: any }?,
	extraB: { [string]: any }?,
	extraC: { [string]: any }?,
	layout: any?
): (any, any, any, any, any)
	local a, b, c = pane("a", extraA), pane("b", extraB), pane("c", extraC)
	local inner = Devui.Split({ Key = "inner", Axis = "LeftRight", InitialRatio = 0.75, First = b, Second = c })
	local root = Devui.Split({
		Key = "outer",
		Axis = "LeftRight",
		InitialRatio = 200 / (1000 + T),
		SavedLayout = layout,
		First = a,
		Second = inner,
	})
	lay(root, 1000 + 2 * T, 300)
	return root, inner, a, b, c
end
local function widths(a: any, b: any, c: any): string
	return `{a.Size.X.Offset} {b.Size.X.Offset} {c.Size.X.Offset}`
end

H.section("a seam drag changes only the two panes beside it (A 200 | B 600 | C 200, seam 1 +100)", function()
	local root, inner, a, b, c = threeInARow()
	assert(widths(a, b, c) == "200 600 200", widths(a, b, c))
	dragSeam(root, 100, 0)
	assert(widths(a, b, c) == "300 500 200", widths(a, b, c))
	assert(at(c, 812, 0, 200, 300), where(c))
	-- seam 2 moves B and C only
	dragSeam(inner, -50, 0)
	assert(widths(a, b, c) == "300 450 250", widths(a, b, c))
	-- a resized outside moves every seam by the Ratios
	lay(root, 2 * (1000 + T) + T, 300)
	-- (the inner seam: 606 + round(1406 x 450 / 700) = 1510)
	assert(widths(a, b, c) == "600 904 502", widths(a, b, c))
	q.dispose(root)
	H.assertNoDebugOutput("run drag")
end)

H.section("under an ancestor UIScale the layout and a drag are in the tree's own units", function()
	-- (the mock has no layout engine: a UIScale of 1.5 is the screen sizes it would give, the Ruler's included)
	local a, b = pane("a"), pane("b")
	local root = Devui.Split({ Axis = "LeftRight", InitialRatio = 0.25, First = a, Second = b })
	local ruler = child(root, "Ruler")
	assert(not ruler.Visible, "the Ruler is not drawn")
	H.setAbs(ruler, 0, 0, 150, 150)
	lay(root, 1.5 * (400 + T), 1.5 * 300)
	assert(at(a, 0, 0, 100, 300), where(a))
	assert(at(b, 100 + T, 0, 300, 300), where(b))
	-- 150 screen px is 100 units
	dragSeam(root, 150, 0)
	assert(a.Size.X.Offset == 200 and b.Size.X.Offset == 200, where(a))
	-- the scale changes: the Ruler's signal alone lays it again (450 screen px is 225 units at 2), then the outside's
	H.setAbs(ruler, 0, 0, 200, 200)
	assert(a.Size.Y.Offset == 225, where(a))
	lay(root, 2 * (400 + T), 2 * 300)
	assert(at(a, 0, 0, 200, 300) and at(b, 200 + T, 0, 200, 300), where(a))
	q.dispose(root)
	H.assertNoDebugOutput("UIScale")
end)

H.section("a drag stops at the floors; floors that do not fit give way to 2 x FrameHeight", function()
	local a, b = pane("a", { MinSize = Vector2.new(100, 10) }), pane("b", { MinSize = Vector2.new(120, 10) })
	local root = Devui.Split({ Axis = "LeftRight", First = a, Second = b })
	lay(root, 400 + T, 100)
	dragSeam(root, -1000, 0)
	assert(a.Size.X.Offset == 100, where(a))
	dragSeam(root, 1000, 0)
	assert(b.Size.X.Offset == 120, where(b))
	-- 150 wide: 100 + 120 cannot both fit, so either may shrink to 38
	lay(root, 150 + T, 100)
	dragSeam(root, -1000, 0)
	assert(a.Size.X.Offset == 2 * FH and b.Size.X.Offset == 150 - 2 * FH, where(a))
	q.dispose(root)
	H.assertNoDebugOutput("floors")
end)

H.section("a floor stops the seam on a small outside; the ratio is kept for a bigger one", function()
	local layout = q.Source(nil :: SplitLayout?)
	local a, b = pane("a"), pane("b", { MinSize = Vector2.new(150, 10) })
	local root = Devui.Split({
		Key = "root",
		Axis = "LeftRight",
		InitialRatio = 0.5,
		SavedLayout = layout,
		First = a,
		Second = b,
	})
	lay(root, 400 + T, 100)
	assert(a.Size.X.Offset == 200)
	lay(root, 200 + T, 100)
	assert(a.Size.X.Offset == 50 and b.Size.X.Offset == 150, where(a))
	local saved = layout:Get() :: any
	assert(saved.Ratios.root.LeftRight == 0.5, "the ratio is not moved by a floor")
	lay(root, 400 + T, 100)
	assert(a.Size.X.Offset == 200, where(a))
	q.dispose(root)
	H.assertNoDebugOutput("floor stops")
end)

H.section("a top / bottom fold keeps the header row; the arrow folds and unfolds", function()
	local folded = q.Source(false)
	local a = pane("a", { Collapsible = true, Title = "Args", Collapsed = folded })
	local b = pane("b")
	local root = Devui.Split({ Axis = "TopBottom", First = a, Second = b })
	lay(root, 200, 200 + T)
	local header = child(a, "Header")
	assert(header.Text == "Args" and header.Visible and child(header, "Arrow").Visible, "the header and its arrow")
	assert(child(a, "Content").Position == UDim2.fromOffset(0, FH), "the content starts under the header")
	H.fire(header, "Activated", H.input({}), 1)
	assert(folded:Get() == true, "the arrow writes Collapsed")
	assert(at(a, 0, 0, 200, FH), where(a))
	assert(at(b, 0, FH + T, 200, 200 - FH), where(b))
	assert(not child(a, "Content").Visible and header.Visible, "folded: the row only")
	assert(child(header, "Arrow").Image == Devui.Style.default.Icons.RightTriangle)
	assert(not child(root, "Splitter").Visible, "no splitter next to a folded pane")
	H.fire(header, "Activated", H.input({}), 1)
	assert(folded:Get() == false and at(a, 0, 0, 200, 100), where(a))
	q.dispose(root)
	H.assertNoDebugOutput("top / bottom fold")
end)

H.section("a Title alone gives a header row with the title only; the pane never folds", function()
	local folded = q.Source(false)
	local a = pane("a", { Title = "History", Collapsed = folded })
	local b = pane("b")
	local root = Devui.Split({ Axis = "TopBottom", First = a, Second = b })
	lay(root, 200, 200 + T)
	local header = child(a, "Header")
	assert(header.ClassName == "TextLabel" and header.Text == "History", `a row, not a button: {header.ClassName}`)
	assert(#H.findAll(header, function(i: any)
		return i.Name == "Arrow"
	end) == 0, "no arrow")
	-- (no room for an arrow: the left padding is the frame padding alone, as the right)
	local pad = child(header, "UIPadding")
	local framePad = Devui.Style.default.Metrics.FramePadding:Get().X
	assert(pad.PaddingLeft == UDim.new(0, framePad) and pad.PaddingRight == pad.PaddingLeft, `{pad.PaddingLeft}`)
	assert(#H.findAll(a, function(i: any)
		return i.Name == "FoldBar"
	end) == 0, "no fold bar")
	assert(child(a, "Content").Position == UDim2.fromOffset(0, FH), "the content starts under the row")
	assert(child(a, "Content").Size == UDim2.new(1, 0, 1, -FH))
	-- an app's true is written back: it is not Collapsible
	folded:Set(true)
	assert(folded:Get() == false and at(a, 0, 0, 200, 100), where(a))
	q.dispose(root)

	-- Collapsible without a Title: the row holds the arrow only; neither: no row
	local c = pane("c", { Collapsible = true })
	local d = pane("d")
	local again = Devui.Split({ Axis = "TopBottom", First = c, Second = d })
	lay(again, 200, 200 + T)
	local row = child(c, "Header")
	assert(row.ClassName == "TextButton" and row.Text == "" and child(row, "Arrow").Visible, "the arrow only")
	assert(#H.findAll(d, function(i: any)
		return i.Name == "Header"
	end) == 0, "no row")
	assert(child(d, "Content").Position == UDim2.fromOffset(0, 0) and child(d, "Content").Size == UDim2.fromScale(1, 1))
	q.dispose(again)
	H.assertNoDebugOutput("title row")
end)

H.section("a left | right fold is a bar FrameHeight wide; pressing it unfolds", function()
	local a = pane("a")
	local b = pane("b", { Collapsible = true, Collapsed = q.Source(true) })
	local root = Devui.Split({ Axis = "LeftRight", First = a, Second = b })
	lay(root, 300 + T, 100)
	assert(at(b, 300 + T - FH, 0, FH, 100), where(b))
	local bar = child(b, "FoldBar")
	assert(bar.Visible and not child(b, "Header").Visible and not child(b, "Content").Visible)
	assert(child(bar, "Arrow").Rotation == 180, "a right fold opens to the left")
	H.fire(bar, "Activated", H.input({}), 1)
	assert(at(b, 150 + T, 0, 150, 100) and not bar.Visible, where(b))
	q.dispose(root)
	H.assertNoDebugOutput("left | right fold")
end)

H.section("the fold rule: something unfolded must take the room", function()
	local fa, fb = q.Source(false), q.Source(false)
	local a = pane("a", { Collapsible = true, Collapsed = fa })
	local b = pane("b", { Collapsible = true, Collapsed = fb })
	local root = Devui.Split({ Axis = "TopBottom", First = a, Second = b })
	lay(root, 200, 200 + T)
	fa:Set(true)
	assert(not child(child(b, "Header"), "Arrow").Visible, "b's arrow is not offered while a is folded")
	H.fire(child(b, "Header"), "Activated", H.input({}), 1)
	assert(fb:Get() == false, "pressing it does nothing")
	fb:Set(true)
	assert(fb:Get() == false and fa:Get() == true, "an app's true is written back")
	q.dispose(root)

	-- both folded from the start: the second side opens
	local c = pane("c", { Collapsible = true, Collapsed = q.Source(true) })
	local dFold = q.Source(true)
	local d = pane("d", { Collapsible = true, Collapsed = dFold })
	local again = Devui.Split({ Axis = "TopBottom", First = c, Second = d })
	lay(again, 200, 200 + T)
	assert(dFold:Get() == false and at(c, 0, 0, 200, FH), where(c))
	q.dispose(again)

	-- a pane that is not Collapsible never folds
	local plain = q.Source(true)
	local e = pane("e", { Collapsed = plain })
	local third = Devui.Split({ Axis = "TopBottom", First = e, Second = pane("f") })
	lay(third, 200, 200)
	assert(plain:Get() == false)
	q.dispose(third)
	H.assertNoDebugOutput("fold rule")
end)

H.section("a fold's room goes to the neighbour across its split; the rest keep their pixels", function()
	local root, inner, a, b, c = threeInARow({ Collapsible = true }, { Collapsible = true })
	-- A folds: B takes A's room, C stays 200
	H.fire(child(a, "Header"), "Activated", H.input({}), 1)
	assert(widths(a, b, c) == `{FH} {600 + 200 - FH} 200`, widths(a, b, c))
	H.fire(child(a, "FoldBar"), "Activated", H.input({}), 1)
	assert(widths(a, b, c) == "200 600 200", widths(a, b, c))
	-- B (a middle pane) folds: its sibling side C takes the room, A stays 200
	H.fire(child(b, "Header"), "Activated", H.input({}), 1)
	assert(widths(a, b, c) == `200 {FH} {600 + 200 - FH}`, widths(a, b, c))
	H.fire(child(b, "FoldBar"), "Activated", H.input({}), 1)
	assert(widths(a, b, c) == "200 600 200", widths(a, b, c))
	assert(inner.Visible)
	q.dispose(root)
	H.assertNoDebugOutput("fold hand-over")
end)

H.section(
	"a drag in a run with a folded pane keeps the pane's open size (its split's ratio is not rewritten)",
	function()
		-- the folded pane's split spans the whole run: A folds, the inner seam moves, A opens at 200 again
		local root, inner, a, b, c = threeInARow({ Collapsible = true }, { Collapsible = true })
		H.fire(child(a, "Header"), "Activated", H.input({}), 1)
		assert(widths(a, b, c) == `{FH} 781 200`, widths(a, b, c))
		dragSeam(inner, -50, 0)
		assert(widths(a, b, c) == `{FH} 731 250`, widths(a, b, c))
		H.fire(child(a, "FoldBar"), "Activated", H.input({}), 1)
		-- B gives back the 181 px it took
		assert(widths(a, b, c) == "200 550 250", widths(a, b, c))
		q.dispose(root)

		-- the folded pane's split gets shorter: C folds, seam 1 moves, C opens at 200 again
		root, inner, a, b, c = threeInARow(nil, nil, { Collapsible = true })
		H.fire(child(c, "Header"), "Activated", H.input({}), 1)
		assert(widths(a, b, c) == `200 781 {FH}`, widths(a, b, c))
		dragSeam(root, 100, 0)
		assert(widths(a, b, c) == `300 681 {FH}`, widths(a, b, c))
		H.fire(child(c, "FoldBar"), "Activated", H.input({}), 1)
		assert(widths(a, b, c) == "300 500 200", widths(a, b, c))
		q.dispose(root)
		H.assertNoDebugOutput("fold and drag")
	end
)

H.section("a fold's hand-over keeps a folded pane's open size in the run that takes the room", function()
	-- C folds (B takes it), then A folds (B takes it again): C still opens at 200
	local root, _, a, b, c = threeInARow({ Collapsible = true }, nil, { Collapsible = true })
	H.fire(child(c, "Header"), "Activated", H.input({}), 1)
	H.fire(child(a, "Header"), "Activated", H.input({}), 1)
	assert(widths(a, b, c) == `{FH} {1000 - 2 * FH} {FH}`, widths(a, b, c))
	H.fire(child(c, "FoldBar"), "Activated", H.input({}), 1)
	assert(widths(a, b, c) == `{FH} {800 - FH} 200`, widths(a, b, c))
	q.dispose(root)
	H.assertNoDebugOutput("fold under a fold")
end)

H.section("an app's true the fold rule refuses is written back; the folds already there stay", function()
	-- A and C folded: B (the middle) may not fold, as C may not while A and B are folded
	local fa, fb, fc = q.Source(false), q.Source(false), q.Source(false)
	local root, _, a, b, c = threeInARow(
		{ Collapsible = true, Collapsed = fa },
		{ Collapsible = true, Collapsed = fb },
		{ Collapsible = true, Collapsed = fc }
	)
	fa:Set(true)
	fc:Set(true)
	assert(widths(a, b, c) == `{FH} {1000 - 2 * FH} {FH}`, widths(a, b, c))
	fb:Set(true)
	assert(fb:Get() == false and fa:Get() == true and fc:Get() == true, `a={fa:Get()} b={fb:Get()} c={fc:Get()}`)
	assert(widths(a, b, c) == `{FH} {1000 - 2 * FH} {FH}`, widths(a, b, c))
	-- C opens at its own size, as before the refused write
	fc:Set(false)
	assert(widths(a, b, c) == `{FH} {800 - FH} 200`, widths(a, b, c))
	q.dispose(root)

	-- the same when the middle pane is the second side: B and C folded, A refused
	fa, fb, fc = q.Source(false), q.Source(false), q.Source(false)
	root, _, a, b, c = threeInARow(
		{ Collapsible = true, Collapsed = fa },
		{ Collapsible = true, Collapsed = fb },
		{ Collapsible = true, Collapsed = fc }
	)
	fc:Set(true)
	fb:Set(true)
	assert(fb:Get() == false, "b may not fold while c is folded (inner has nothing open)")
	q.dispose(root)
	H.assertNoDebugOutput("refused app fold")
end)

H.section("a SavedLayout that folds one side and unfolds the other in one write keeps both open sizes", function()
	-- A and C folded; the app's state then lists A and B: C opens at 200, B folds, then B opens at its size
	local layout = q.Source(nil :: SplitLayout?)
	local root, _, a, b, c = threeInARow({ Collapsible = true }, { Collapsible = true }, { Collapsible = true }, layout)
	H.fire(child(c, "Header"), "Activated", H.input({}), 1)
	H.fire(child(a, "Header"), "Activated", H.input({}), 1)
	assert(widths(a, b, c) == `{FH} {1000 - 2 * FH} {FH}`, widths(a, b, c))
	local now = layout:Get() :: any
	layout:Set({ Ratios = now.Ratios, Collapsed = { a = true, b = true } })
	-- as the arrow would: C takes 200 back from B (781), then B folds and C takes its room
	assert(widths(a, b, c) == `{FH} {FH} {1000 - 2 * FH}`, widths(a, b, c))
	H.fire(child(b, "FoldBar"), "Activated", H.input({}), 1)
	assert(widths(a, b, c) == `{FH} {800 - FH} 200`, widths(a, b, c))
	q.dispose(root)
	H.assertNoDebugOutput("fold and unfold in one write")
end)

H.section("hiding a pane hands its room to the neighbour across its split; showing it takes the room back", function()
	local shownA, shownC = q.Source(true), q.Source(true)
	local root, _, a, b, c = threeInARow({ Visible = shownA }, nil, { Visible = shownC })
	-- A goes: B takes A and the gutter, C stays 200
	shownA:Set(false)
	assert(not a.Visible and at(b, 0, 0, 806, 300) and at(c, 812, 0, 200, 300), where(b))
	shownA:Set(true)
	assert(widths(a, b, c) == "200 600 200", widths(a, b, c))
	-- C goes, seam 1 moves, C comes back at 200
	shownC:Set(false)
	assert(b.Size.X.Offset == 806, where(b))
	dragSeam(root, 100, 0)
	assert(a.Size.X.Offset == 300 and b.Size.X.Offset == 706, where(b))
	shownC:Set(true)
	assert(widths(a, b, c) == "300 500 200", widths(a, b, c))
	q.dispose(root)
	H.assertNoDebugOutput("hide hand-over")
end)

H.section("an app's SavedLayout that carries only Collapsed hands the fold's room to the neighbour", function()
	local layout = q.Source(nil :: SplitLayout?)
	local root, _, a, b, c = threeInARow({ Collapsible = true }, nil, nil, layout)
	layout:Set({ Collapsed = { a = true } })
	assert(widths(a, b, c) == `{FH} 781 200`, widths(a, b, c))
	-- the app's copy of the state with only the fold changed: Ratios as they are, so the room changes hands
	local now = layout:Get() :: any
	layout:Set({ Ratios = now.Ratios, Collapsed = {} })
	assert(widths(a, b, c) == "200 600 200", widths(a, b, c))
	q.dispose(root)
	H.assertNoDebugOutput("collapsed-only layout")
end)

H.section("Visible: a hidden pane's neighbour takes all the room, and a fold with nothing beside it opens", function()
	local shown = q.Source(true)
	local folded = q.Source(true)
	local a = pane("a", { Collapsible = true, Collapsed = folded })
	local b = pane("b", { Visible = shown })
	local root = Devui.Split({ Axis = "LeftRight", First = a, Second = b })
	lay(root, 300 + T, 100)
	assert(at(a, 0, 0, FH, 100), where(a))
	shown:Set(false)
	assert(not b.Visible and not child(root, "Splitter").Visible)
	assert(folded:Get() == false and at(a, 0, 0, 300 + T, 100), where(a))
	shown:Set(true)
	assert(at(b, 150 + T, 0, 150, 100), where(b))
	q.dispose(root)
	H.assertNoDebugOutput("visible")
end)

H.section("an Axis switch moves the panes without rebuilding them and keeps a ratio per axis", function()
	local axis = q.Source<<SplitAxis>>("LeftRight")
	local box = q.Elem "TextBox"({})
	local a = Devui.Pane({ Key = "a", Children = Kids(box) })
	local b = pane("b")
	local root = Devui.Split({ Axis = axis, InitialRatio = 0.5, First = a, Second = b })
	lay(root, 400 + T, 400 + T)
	dragSeam(root, -100, 0)
	assert(a.Size.X.Offset == 100, where(a))
	axis:Set("TopBottom")
	assert(at(a, 0, 0, 400 + T, 200) and at(b, 0, 200 + T, 400 + T, 200), where(a))
	assert(box.Parent == child(a, "Content"), "the content is the same instance")
	dragSeam(root, 0, 100)
	assert(a.Size.Y.Offset == 300, where(a))
	axis:Set("LeftRight")
	assert(at(a, 0, 0, 100, 400 + T), where(a))
	axis:Set("TopBottom")
	assert(a.Size.Y.Offset == 300, where(a))
	q.dispose(root)
	H.assertNoDebugOutput("axis")
end)

H.section("the SavedLayout: written on a change, applied when written, corrected by the fold rule", function()
	local layout = q.Source(nil :: SplitLayout?)
	local fa = q.Source(false)
	local a = pane("a", { Collapsible = true, Collapsed = fa })
	local b = pane("b", { Collapsible = true })
	local inner = Devui.Split({ Key = "inner", Axis = "TopBottom", First = b, Second = pane("c") })
	local root = Devui.Split({ Key = "root", Axis = "LeftRight", SavedLayout = layout, First = a, Second = inner })
	assert(layout:Get() == nil, "nothing before the first layout")
	lay(root, 400 + T, 400 + T)
	local saved = layout:Get() :: any
	assert(table.isfrozen(saved) and table.isfrozen(saved.Ratios.root), "frozen")
	assert(saved.Ratios.root.LeftRight == 0.5 and saved.Ratios.root.TopBottom == 0.5 and saved.Ratios.inner ~= nil)
	assert(next(saved.Collapsed) == nil)

	dragSeam(root, 100, 0)
	saved = layout:Get() :: any
	assert(saved.Ratios.root.LeftRight == 0.75 and saved.Ratios.root.TopBottom == 0.5, "only the axis in use")
	fa:Set(true)
	assert((layout:Get() :: any).Collapsed.a == true)

	-- an app's write: Ratios of the names it carries, folds exactly as listed
	layout:Set({ Ratios = { root = { LeftRight = 0.25 }, gone = { LeftRight = 0.1 } }, Collapsed = { b = true } })
	assert(a.Size.X.Offset == 100 and fa:Get() == false, where(a))
	assert(at(b, 100 + T, 0, 300, FH), where(b))
	saved = layout:Get() :: any
	assert(saved.Ratios.gone == nil and saved.Collapsed.b == true and saved.Collapsed.a == nil)

	-- a fold the rule refuses is written back
	layout:Set({ Collapsed = { a = true, b = true } })
	assert(fa:Get() == true, "a folds (b's side still has c)")
	layout:Set({ Collapsed = { a = true, b = true, c = true } })
	saved = layout:Get() :: any
	assert(saved.Collapsed.a == true and saved.Collapsed.c == nil, "c is not Collapsible")

	-- checked before anything changes
	local e = err(function()
		layout:Set({ Ratios = { root = { LeftRight = 0.5 } }, Collapsed = { a = "yes" } } :: any)
	end)
	assert(string.find(e, "SavedLayout.Collapsed", 1, true), e)
	assert(fa:Get() == true and a.Size.X.Offset == FH, "nothing changed")
	e = err(function()
		layout:Set({ Ratios = { root = { LeftRight = 1.5 } } } :: any)
	end)
	assert(string.find(e, "strictly between 0 and 1", 1, true), e)
	q.dispose(root)
	H.assertNoDebugOutput("layout")
end)

H.section("a SavedLayout there at construction is the starting state", function()
	local layout = q.Source(
		{ Ratios = { root = { LeftRight = 0.25, TopBottom = 0.75 } }, Collapsed = { b = true } } :: SplitLayout?
	)
	local a = pane("a")
	local b = pane("b", { Collapsible = true })
	local root = Devui.Split({ Key = "root", Axis = "TopBottom", SavedLayout = layout, First = a, Second = b })
	lay(root, 200, 400 + T)
	assert(at(b, 0, 400 + T - FH, 200, FH), where(b))
	assert((layout:Get() :: any).Ratios.root.TopBottom == 0.75)
	q.dispose(root)
	H.assertNoDebugOutput("starting layout")
end)

H.section("usage errors", function()
	-- (the types require both sides; a caller without types can still leave one out)
	local e = err(function()
		Devui.Split({ Axis = "LeftRight", First = pane("a") } :: any)
	end)
	assert(string.find(e, "Second must be a Devui.Pane or Devui.Split", 1, true), e)
	assert(string.find(e, "spec.split", 1, true), `blames the caller's line: {e}`)
	e = err(function()
		Devui.Split({ Axis = "LeftRight", First = Devui.Text({ Text = "x" }), Second = pane("b") })
	end)
	assert(string.find(e, "First must be a Devui.Pane or Devui.Split", 1, true), e)
	e = err(function()
		Devui.Split({ Axis = "Sideways" :: any, First = pane("a"), Second = pane("b") })
	end)
	assert(string.find(e, "LeftRight", 1, true), e)
	e = err(function()
		Devui.Split({ Axis = "LeftRight", InitialRatio = 1, First = pane("a"), Second = pane("b") })
	end)
	assert(string.find(e, "InitialRatio must be", 1, true), e)
	e = err(function()
		Devui.Split({ Axis = "LeftRight", First = pane("a"), Second = pane("a") })
	end)
	assert(string.find(e, 'Key "a" is used twice', 1, true), e)
	e = err(function()
		local nested = Devui.Split({
			Axis = "LeftRight",
			SavedLayout = q.Source(nil :: SplitLayout?),
			First = pane("a"),
			Second = pane("b"),
		})
		Devui.Split({ Axis = "TopBottom", First = nested, Second = pane("c") })
	end)
	assert(string.find(e, "outermost", 1, true), e)
	e = err(function()
		Devui.Pane({ Key = 3 :: any })
	end)
	assert(string.find(e, "Devui.Pane: Key", 1, true), e)
	e = err(function()
		Devui.Pane({ MinSize = UDim2.new() :: any })
	end)
	assert(string.find(e, "MinSize", 1, true), e)
	local axis = q.Source<<SplitAxis>>("LeftRight")
	local root = Devui.Split({ Axis = axis, First = pane("a"), Second = pane("b") })
	e = err(function()
		axis:Set("Diagonal" :: any)
	end)
	assert(string.find(e, "Axis must be", 1, true), e)
	q.dispose(root)
end)

H.section("a drag's connections close on release and on destroy", function()
	local base = conns()
	local root, inner = threeInARow()
	local release = dragSeam(inner, 10, 0, true)
	assert(conns() > base, "tracking while held")
	release()
	assert(conns() == base, "closed on release")
	dragSeam(root, 10, 0, true)
	assert(conns() > base)
	q.dispose(root)
	assert(conns() == base, "closed on destroy")
	H.assertNoDebugOutput("connections")
end)

H.done()
