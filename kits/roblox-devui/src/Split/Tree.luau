--!strict
--[[
	Split/Tree - the pane split's model (internal): the nodes behind Pane / Split frames, the layout pass that writes
	where every instance goes, the saved state, and seam drags. The rules come from src/SplitRules.luau, the run's
	hand-overs from src/Split/Run.luau; the behaviour is told in src/Split/init.luau's header.

		Tree.RULER                      the side, in offsets, of the Ruler frame a Split holds (its measured width over
		                                this is the screen pixels per unit under an ancestor UIScale)
		Tree.tree                       the SplitRules accessors of a node tree
		Tree.walkTree(node, visit)      every node under `node`, tree order
		Tree.requestLayout(node)        lay out the tree `node` is in again (nothing before its outermost frame has a size)
		Tree.relayout(root)             the same from the outermost Split
		Tree.batch(root, body)          run `body` with the layout held back, then lay out once
		Tree.checkLayout(layout)        raise on a saved state that is not one (before anything changes)
		Tree.applyLayout(root, layout)  apply a saved state (checked first); one that moves a Ratio skips the next
		                                pass's hand-overs (it already holds where the room went)
		Tree.beginDrag(split) / Tree.moveDrag(split, dx, dy)   a seam drag (`split.Drag` holds it)
]]

local Quad = require("../Quad")
local Run = require("./Run")
local SplitRules = require("../SplitRules")
local StyleM = require("../Style")
local UtilM = require("../Util")
local WindowLayoutM = require("../Window/Layout")

type State<T> = Quad.State<T>
type Source<T> = Quad.Source<T>
type Style = StyleM.Style

export type SplitAxis = SplitRules.Axis
--#region saved state
-- the saved state's shape (header SAVING); every name of it is read and written in the "saved state" region below
export type SplitLayout = {
	Ratios: { [string]: { LeftRight: number?, TopBottom: number? } }?,
	Collapsed: { [string]: boolean }?,
}
--#endregion saved state
-- where a folded pane sits in the split it folds in (as the window's FoldSide)
export type FoldSide = "Left" | "Right" | "Top" | "Bottom"
-- a node's rectangle in the outermost Split's frame at the last arrangement: { x0, y0, x1, y1 }
export type Box = { number }
export type PaneNode = {
	Kind: "Pane",
	Key: string?,
	MinSize: Vector2?,
	Collapsible: boolean,
	Collapsed: Source<boolean>,
	Visible: State<boolean>,
	Style: Style,
	Parent: SplitNode?,
	Box: Box?,
	-- what the arrangement tells the pane's instances
	Position: Source<UDim2>,
	Size: Source<UDim2>,
	Shown: Source<boolean>,
	Fold: Source<FoldSide?>,
	Foldable: Source<boolean>,
}
-- a split of a run whose one side is folded or hidden (src/Split/Run.luau PARKED): items First..Last make up the
-- split, Gutter is its own, ParkedFirst tells which side, Ratio is the one it had when the run was collected
export type RunParked = {
	Node: SplitNode,
	First: number,
	Last: number,
	Gutter: number,
	ParkedFirst: boolean,
	Ratio: number,
}
-- the run under a node along an axis (src/Split/Run.luau): its items in order, its Splits ({ First, Seam, Last } and
-- their nodes, inner ones first), the gutter after each item, and its parked splits
export type RunOf = {
	Axis: SplitAxis,
	Items: { Node },
	Splits: { Run.RunSplit },
	Nodes: { SplitNode },
	Gutters: { number },
	Parked: { RunParked },
}
-- a seam drag in progress: its run and the items' sizes at the press, and the two floors beside the seam
export type RunDrag = {
	Run: RunOf,
	Sizes: { number },
	Seam: number,
	Floor1: number,
	Floor2: number,
	Plain: number,
}
export type SplitNode = {
	Kind: "Split",
	Key: string?,
	Axis: State<SplitAxis>,
	Ratios: { LeftRight: number, TopBottom: number },
	First: Node,
	Second: Node,
	Style: Style,
	Parent: SplitNode?,
	Box: Box?,
	Drag: RunDrag?,
	Position: Source<UDim2>,
	Size: Source<UDim2>,
	Shown: Source<boolean>,
	HandlePosition: Source<UDim2>,
	HandleSize: Source<UDim2>,
	HandleShown: Source<boolean>,
	-- the outermost Split's: its frame's AbsoluteSize, its Ruler's (Tree.RULER units square: screen pixels per unit
	-- under an ancestor UIScale), the saved state, and the layout pass's bookkeeping
	Measured: Source<Vector2>,
	Ruler: Source<Vector2>,
	Layout: Source<SplitLayout?>?,
	Busy: boolean,
	Again: boolean,
	Writing: boolean,
	SkipTransfer: boolean,
}
export type Node = PaneNode | SplitNode

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Util = UtilM(q)
local WindowLayout = WindowLayoutM(q)

-- the side of the Ruler frame every Split holds (an invisible square, Size in offsets; the outermost one's is read)
local RULER = 100

--#region the tree
local tree: SplitRules.Tree<Node> = {
	sides = function(n: Node): (Node?, Node?)
		if n.Kind == "Split" then
			return n.First, n.Second
		end
		return nil, nil
	end,
	parent = function(n: Node): Node?
		return n.Parent
	end,
	axis = function(n: Node): SplitAxis
		return (n :: SplitNode).Axis:Get()
	end,
	shown = function(n: Node): boolean
		return (n :: PaneNode).Visible:Get()
	end,
	stands = function(n: Node): boolean
		return (n :: PaneNode).Visible:Get()
	end,
	folded = function(n: Node): boolean
		local p = n :: PaneNode
		return p.Collapsible and p.Collapsed:Get()
	end,
	floor = function(n: Node): (number, number)
		local p = n :: PaneNode
		local min = p.MinSize
		if min ~= nil then
			return min.X, min.Y
		end
		local plain = 2 * p.Style.FrameHeight:Get()
		return plain, plain
	end,
	foldRow = function(n: Node): number
		return (n :: PaneNode).Style.FrameHeight:Get()
	end,
}

local function gutterOf(n: Node): number
	local s = n :: SplitNode
	local pad = s.Style.Metrics.WindowResizePadding:Get()
	return if s.Axis:Get() == "LeftRight" then pad.X else pad.Y
end

local function ratioOf(s: SplitNode, axis: SplitAxis): number
	return if axis == "LeftRight" then s.Ratios.LeftRight else s.Ratios.TopBottom
end

local function setRatio(s: SplitNode, axis: SplitAxis, ratio: number)
	if axis == "LeftRight" then
		s.Ratios.LeftRight = ratio
	else
		s.Ratios.TopBottom = ratio
	end
end

local function isFoldedPane(n: Node): boolean
	return n.Kind == "Pane" and tree.folded(n)
end

-- a visible node's floor along `axis`
local function floorAlong(n: Node, axis: SplitAxis): number
	local x, y = SplitRules.minOf<<Node>>(tree, n, axis, gutterOf)
	return if axis == "LeftRight" then x else y
end

-- the plain floor two floors give way to (2 x the FrameHeight of the side's first pane)
local function plainOf(n: Node): number
	return 2 * tree.foldRow(SplitRules.edgeLeaf<<Node>>(tree, n, false))
end

local function lengthOf(box: Box, axis: SplitAxis): number
	return if axis == "LeftRight" then box[3] - box[1] else box[4] - box[2]
end

-- the item of a run at a visible node's near end: inside Splits of the same axis, their first / last visible item
local function edgeItem(n: Node, axis: SplitAxis, last: boolean): Node
	local cursor = n
	while cursor.Kind == "Split" and cursor.Axis:Get() == axis do
		cursor = SplitRules.visibleOf<<Node>>(tree, if last then cursor.Second else cursor.First) :: Node
	end
	return cursor
end

-- the run under `n` along `axis` (RunOf)
local function collectRun(n: Node, axis: SplitAxis): RunOf
	local run: RunOf = { Axis = axis, Items = {}, Splits = {}, Nodes = {}, Gutters = {}, Parked = {} }
	local items = run.Items
	local function park(s: SplitNode, first: number, parkedFirst: boolean)
		table.insert(run.Parked, {
			Node = s,
			First = first,
			Last = #items,
			Gutter = gutterOf(s),
			ParkedFirst = parkedFirst,
			Ratio = ratioOf(s, axis),
		})
	end
	local function walk(node: Node)
		local v = SplitRules.visibleOf<<Node>>(tree, node)
		if v == nil then
			return
		end

		-- a split with a side hidden: the side left is in the run (one of this axis keeps the hidden side's size)
		if node.Kind == "Split" and v ~= node then
			local hiddenFirst = SplitRules.visibleOf<<Node>>(tree, node.First) == nil
			local first = #items + 1
			walk(if hiddenFirst then node.Second else node.First)
			if node.Axis:Get() == axis then
				park(node, first, hiddenFirst)
			end
			return
		end

		-- a split of this axis: both sides in the run (one with a folded pane beside its seam keeps that pane's size)
		if v.Kind == "Split" and v.Axis:Get() == axis then
			local first = #items + 1
			walk(v.First)
			local seam = #items
			run.Gutters[seam] = gutterOf(v)
			walk(v.Second)
			table.insert(run.Splits, { First = first, Seam = seam, Last = #items })
			table.insert(run.Nodes, v)
			if isFoldedPane(SplitRules.visibleOf<<Node>>(tree, v.First) :: Node) then
				park(v, first, true)
			elseif isFoldedPane(SplitRules.visibleOf<<Node>>(tree, v.Second) :: Node) then
				park(v, first, false)
			end
			return
		end

		table.insert(items, v)
	end
	walk(n)
	return run
end

-- the items' sizes along `axis` at the last arrangement (nil when one was not laid)
local function sizesOf(items: { Node }, axis: SplitAxis): { number }?
	local sizes: { number } = {}
	for i, item in items do
		local box = item.Box
		if box == nil then
			return nil
		end
		sizes[i] = lengthOf(box, axis)
	end
	return sizes
end

-- write the Ratios that lay a run's items at `after` (they were at `before`); a parked split's keeps its folded or
-- hidden side's open size instead. True when one changed
local function writeRun(run: RunOf, before: { number }, after: { number }): boolean
	local ratios = Run.ratios(after, run.Gutters, run.Splits)
	local kept: { [SplitNode]: number } = {}
	for _, p in run.Parked do
		local roomBefore = Run.span(before, run.Gutters, p.First, p.Last) - p.Gutter
		local roomAfter = Run.span(after, run.Gutters, p.First, p.Last) - p.Gutter
		kept[p.Node] = Run.keepOpen(p.Ratio, p.ParkedFirst, roomBefore, roomAfter)
	end

	local changed = false
	local function write(s: SplitNode, ratio: number)
		if ratioOf(s, run.Axis) ~= ratio then
			setRatio(s, run.Axis, ratio)
			changed = true
		end
	end
	for i, s in run.Nodes do
		write(s, kept[s] or ratios[i])
	end
	for s, ratio in kept do
		write(s, ratio)
	end
	return changed
end

local function walkTree(n: Node, visit: (Node) -> ())
	visit(n)
	if n.Kind == "Split" then
		walkTree(n.First, visit)
		walkTree(n.Second, visit)
	end
end

local function panesOf(root: SplitNode): { Node }
	local out: { Node } = {}
	walkTree(root, function(n)
		if n.Kind == "Pane" then
			table.insert(out, n)
		end
	end)
	return out
end

local function rootOf(n: Node): SplitNode?
	local cursor = n.Parent
	if n.Kind == "Split" then
		cursor = n
	end
	while cursor ~= nil and cursor.Parent ~= nil do
		cursor = cursor.Parent
	end
	return cursor
end

-- AbsoluteSize and pointer positions are screen pixels, Position / Size offsets the tree's own units: an ancestor
-- UIScale divides (the window decoration's measure, on a frame of known width). 1 until the engine lays the Ruler out
local function scaleOf(root: SplitNode): number
	local abs = root.Ruler:Get().X
	return if abs > 0 then abs / RULER else 1
end
--#endregion the tree

--#region saved state
local function checkLayout(layout: any)
	if type(layout) ~= "table" then
		Util.fail("Split", `SavedLayout must be a table \{ Ratios = ..., Collapsed = ... } or nil, got {typeof(layout)}`)
	end
	local ratios, collapsed = layout.Ratios, layout.Collapsed
	if ratios ~= nil and type(ratios) ~= "table" then
		Util.fail("Split", `SavedLayout.Ratios must be a table \{ [splitKey] = \{ LeftRight = n, TopBottom = n } }, got {typeof(ratios)}`)
	end
	for key, entry in ratios or {} do
		if type(key) ~= "string" or type(entry) ~= "table" then
			Util.fail("Split", `SavedLayout.Ratios must map a Split Key to \{ LeftRight = n, TopBottom = n }, got [{typeof(key)}] = {typeof(entry)}`)
		end
		for _, axis in { "LeftRight", "TopBottom" } do
			local r = entry[axis]
			if r ~= nil and (type(r) ~= "number" or r <= 0 or r >= 1) then
				Util.fail("Split", `SavedLayout.Ratios["{key}"].{axis} must be a number strictly between 0 and 1, got {tostring(r)}`)
			end
		end
	end
	if collapsed ~= nil and type(collapsed) ~= "table" then
		Util.fail("Split", `SavedLayout.Collapsed must be a table \{ [paneKey] = true }, got {typeof(collapsed)}`)
	end
	for key, folded in collapsed or {} do
		if type(key) ~= "string" or type(folded) ~= "boolean" then
			Util.fail("Split", `SavedLayout.Collapsed must map a Pane Key to true, got [{typeof(key)}] = {typeof(folded)}`)
		end
	end
end

-- the state as saved (header SAVING): every named Split's Ratios, every named folded pane
local function layoutOf(root: SplitNode): SplitLayout
	local ratios: { [string]: { LeftRight: number?, TopBottom: number? } } = {}
	local collapsed: { [string]: boolean } = {}
	walkTree(root, function(n)
		local key = n.Key
		if key == nil then
			return
		end
		if n.Kind == "Split" then
			ratios[key] = { LeftRight = n.Ratios.LeftRight, TopBottom = n.Ratios.TopBottom }
		elseif tree.folded(n) then
			collapsed[key] = true
		end
	end)
	return { Ratios = ratios, Collapsed = collapsed }
end

-- apply a saved state (checked first, so a bad one changes nothing)
local function applyLayout(root: SplitNode, layout: SplitLayout)
	checkLayout(layout)
	local ratios = layout.Ratios or {}
	local collapsed = layout.Collapsed or {}
	local moved = false
	walkTree(root, function(n)
		local key = n.Key
		if key == nil then
			return
		end
		if n.Kind == "Split" then
			local entry = ratios[key]
			if entry ~= nil then
				local leftRight = entry.LeftRight or n.Ratios.LeftRight
				local topBottom = entry.TopBottom or n.Ratios.TopBottom
				moved = moved or leftRight ~= n.Ratios.LeftRight or topBottom ~= n.Ratios.TopBottom
				n.Ratios.LeftRight = leftRight
				n.Ratios.TopBottom = topBottom
			end
		else
			n.Collapsed:SetIfChanged(collapsed[key] == true)
		end
	end)
	-- moved Ratios already hold where every room went; a write moving none (only Collapsed) still hands it over
	if moved then
		root.SkipTransfer = true
	end
end

local function emitLayout(root: SplitNode)
	local out = root.Layout
	if out == nil then
		return
	end
	local now = layoutOf(root)
	if WindowLayout.same(now, out:Get()) then
		return
	end
	root.Writing = true
	local ok, err = pcall(function()
		out:Set(WindowLayout.freeze(now))
	end)
	root.Writing = false
	if not ok then
		error(err, 0)
	end
end
--#endregion saved state

--#region the layout pass
-- the other side of `s` takes `amount` px from `side` (a fold or a hide hands room over: amount > 0; an unfold or a
-- show takes it back: < 0): only its item next to `side` changes, every other item keeps its pixels
-- (src/Split/Run.luau). `s`'s own Ratio is left as it is - it keeps the side's open size
local function handOver(s: SplitNode, side: Node, amount: number)
	local axis = s.Axis:Get()
	local isFirst = s.First == side
	local run = collectRun(if isFirst then s.Second else s.First, axis)
	local sizes = sizesOf(run.Items, axis)
	if sizes == nil or #sizes == 0 or (#run.Nodes == 0 and #run.Parked == 0) then
		return -- one item there takes the room anyway
	end
	local index = if isFirst then 1 else #sizes
	local moved = Run.giveRoom(sizes, index, amount, floorAlong(run.Items[index], axis))
	writeRun(run, sizes, moved)
end

-- the size `side` of `s` takes when both sides show: what `s`'s Ratio gives it, kept inside the floors
local function openSize(s: SplitNode, side: Node): number
	local axis = s.Axis:Get()
	local length = lengthOf(s.Box :: Box, axis) - gutterOf(s)
	local v1 = SplitRules.visibleOf<<Node>>(tree, s.First) :: Node
	local v2 = SplitRules.visibleOf<<Node>>(tree, s.Second) :: Node
	local min1, min2 = SplitRules.giveWay(floorAlong(v1, axis), floorAlong(v2, axis), length, plainOf(v1))
	local seam = SplitRules.seam(0, length, ratioOf(s, axis), min1, min2)
	return if s.First == side then seam else length - seam
end

-- a fold that came or went since the last arrangement: the room changes hands with the pane's neighbour across its
-- split, the nearest one with both sides on screen
local function handOverFold(p: PaneNode)
	local side: Node = p
	local s = p.Parent
	while s ~= nil and SplitRules.visibleOf<<Node>>(tree, s) ~= s do
		side = s
		s = s.Parent
	end
	local box = p.Box
	if s == nil or s.Box == nil or box == nil then
		return
	end
	local now = if tree.folded(p) then tree.foldRow(p) else openSize(s, side)
	handOver(s, side, lengthOf(box, s.Axis:Get()) - now)
end

-- a side of its split that came or went since the last arrangement (a pane's Visible), its split still on screen:
-- the room and the gutter change hands as a fold's do
-- Ref: 2026-12-01 research/devui-panes-plan.md 1 (hiding a pane is the same as folding it)
local function handOverShown(side: Node)
	local s = side.Parent :: SplitNode
	local gutter = gutterOf(s)
	local box = side.Box
	if box ~= nil then
		handOver(s, side, lengthOf(box, s.Axis:Get()) + gutter)
		return
	end

	-- back: its open size, or its row when it comes back folded
	local v = SplitRules.visibleOf<<Node>>(tree, side) :: Node
	local now = if isFoldedPane(v) then tree.foldRow(v) else openSize(s, side)
	handOver(s, side, -(now + gutter))
end

-- the top node that came or went: it was laid out last time exactly when it has a Box, its split was laid out and
-- its other side is still on screen
local function cameOrWent(n: Node): boolean
	local s = n.Parent
	if s == nil or s.Box == nil then
		return false
	end
	local other = if s.First == n then s.Second else s.First
	if SplitRules.visibleOf<<Node>>(tree, other) == nil then
		return false
	end
	return (n.Box ~= nil) ~= (SplitRules.visibleOf<<Node>>(tree, n) ~= nil)
end

-- where every pane, Split frame and splitter goes; boxes are in the outermost frame, instance positions in each
-- node's parent frame
local function arrange(root: SplitNode, w: number, h: number)
	local folds: { [Node]: FoldSide } = {}
	local placed: { [Node]: boolean } = {}
	local function place(n: Node, x0: number, y0: number, x1: number, y1: number, ox: number, oy: number)
		placed[n] = true
		n.Box = { x0, y0, x1, y1 }
		if n ~= root then
			n.Position:SetIfChanged(UDim2.fromOffset(x0 - ox, y0 - oy))
			n.Size:SetIfChanged(UDim2.fromOffset(x1 - x0, y1 - y0))
			n.Shown:SetIfChanged(true)
		end
		if n.Kind == "Pane" then
			return
		end

		-- a split with a side gone: the other side takes it all
		local v1 = SplitRules.visibleOf<<Node>>(tree, n.First)
		local v2 = SplitRules.visibleOf<<Node>>(tree, n.Second)
		if v1 == nil or v2 == nil then
			n.HandleShown:SetIfChanged(false)
			n.Drag = nil
			if v1 ~= nil then
				place(n.First, x0, y0, x1, y1, x0, y0)
			elseif v2 ~= nil then
				place(n.Second, x0, y0, x1, y1, x0, y0)
			end
			return
		end

		-- the seam: a folded side keeps its row, else the Ratio kept inside both floors
		local axis = n.Axis:Get()
		local alongX = axis == "LeftRight"
		local t = gutterOf(n)
		local a = if alongX then x0 else y0
		local b = (if alongX then x1 else y1) - t
		local seam
		if isFoldedPane(v1) then
			seam = a + tree.foldRow(v1)
			folds[v1] = if alongX then "Left" else "Top"
		elseif isFoldedPane(v2) then
			seam = b - tree.foldRow(v2)
			folds[v2] = if alongX then "Right" else "Bottom"
		else
			local min1, min2 = SplitRules.giveWay(floorAlong(v1, axis), floorAlong(v2, axis), b - a, plainOf(v1))
			seam = SplitRules.seam(a, b, ratioOf(n, axis), min1, min2)
		end

		-- the splitter in the gutter, off while a pane beside it is folded
		local near1, near2 = edgeItem(v1, axis, true), edgeItem(v2, axis, false)
		n.HandleShown:SetIfChanged(not isFoldedPane(near1) and not isFoldedPane(near2))
		if alongX then
			n.HandlePosition:SetIfChanged(UDim2.fromOffset(seam - x0, 0))
			n.HandleSize:SetIfChanged(UDim2.fromOffset(t, y1 - y0))
			place(n.First, x0, y0, seam, y1, x0, y0)
			place(n.Second, seam + t, y0, x1, y1, x0, y0)
		else
			n.HandlePosition:SetIfChanged(UDim2.fromOffset(0, seam - y0))
			n.HandleSize:SetIfChanged(UDim2.fromOffset(x1 - x0, t))
			place(n.First, x0, y0, x1, seam, x0, y0)
			place(n.Second, x0, seam + t, x1, y1, x0, y0)
		end
	end
	place(root, 0, 0, w, h, 0, 0)

	-- what is not on screen, and every pane's fold look
	walkTree(root, function(n)
		if not placed[n] then
			n.Box = nil
			if n ~= root then
				n.Shown:SetIfChanged(false)
			end
		end
		if n.Kind == "Pane" then
			n.Fold:SetIfChanged(folds[n])
		elseif not placed[n] then
			n.HandleShown:SetIfChanged(false)
		end
	end)
end

-- folds that came since the last arrangement (an app's write, a saved state) and that the fold rule does not allow are
-- written back to false, in tree order; the folds already there stay. Without this the rule's repair below would
-- open an older fold instead (of two folded sides it opens the second)
local function refuseNewFolds(panes: { Node })
	local pending: { [Node]: boolean } = {}
	for _, n in panes do
		local p = n :: PaneNode
		if p.Box ~= nil and p.Fold:Get() == nil and tree.shown(p) and tree.folded(p) then
			pending[p] = true
		end
	end
	if next(pending) == nil then
		return
	end

	-- each new fold is judged with the old folds and the new ones let through before it
	local held = table.clone(tree)
	held.folded = function(n: Node): boolean
		return tree.folded(n) and not pending[n]
	end
	for _, n in panes do
		if pending[n] then
			pending[n] = nil
			if not SplitRules.canFold<<Node>>(held, n) then
				(n :: PaneNode).Collapsed:Set(false)
			end
		end
	end
end

-- one pass; false while the outermost frame has no size yet (the tree is not complete or not on screen)
local function layoutOnce(root: SplitNode): boolean
	local measured = root.Measured:Get()
	if measured.X <= 0 or measured.Y <= 0 then
		return false
	end
	local size = measured / scaleOf(root)
	local panes = panesOf(root)

	-- the fold rule (a pane that is not Collapsible never folds; a new fold it refuses is written back)
	for _, n in panes do
		local p = n :: PaneNode
		if not p.Collapsible and p.Collapsed:Get() then
			p.Collapsed:Set(false)
		end
	end
	refuseNewFolds(panes)
	SplitRules.normalizeFolds<<Node>>(tree, panes, function(n)
		(n :: PaneNode).Collapsed:Set(false)
	end)

	-- sides that came or went, then folds that came or went, hand their room to a neighbour
	if root.SkipTransfer then
		root.SkipTransfer = false
	else
		walkTree(root, function(n)
			if cameOrWent(n) then
				handOverShown(n)
			end
		end)
		for _, n in panes do
			local p = n :: PaneNode
			if p.Box ~= nil and tree.shown(p) and tree.folded(p) ~= (p.Fold:Get() ~= nil) then
				handOverFold(p)
			end
		end
	end

	arrange(root, size.X, size.Y)
	for _, n in panes do
		local p = n :: PaneNode
		local foldable = p.Collapsible and tree.shown(p) and (tree.folded(p) or SplitRules.canFold<<Node>>(tree, p))
		p.Foldable:SetIfChanged(foldable)
	end
	return true
end

-- lay the tree out again (a change while it is being laid runs one more pass), then hand out the saved state
local function relayout(root: SplitNode)
	if root.Busy then
		root.Again = true
		return
	end
	root.Busy = true
	local active = false
	local ok, err = pcall(function()
		repeat
			root.Again = false
			active = layoutOnce(root)
		until not root.Again
	end)
	root.Busy = false
	if not ok then
		error(err, 0)
	end
	if active then
		emitLayout(root)
	end
end

local function requestLayout(n: Node)
	local root = rootOf(n)
	if root ~= nil then
		relayout(root)
	end
end

-- run `body` with the layout held back, then lay out once
local function batch(root: SplitNode, body: () -> ())
	if root.Busy then
		body()
		root.Again = true
		return
	end
	root.Busy = true
	local ok, err = pcall(body)
	root.Busy = false
	if not ok then
		error(err, 0)
	end
	relayout(root)
end
--#endregion the layout pass

--#region seam drags
-- a drag's run: from the dragged Split up through the Splits of its axis on screen
local function beginDrag(s: SplitNode): RunDrag?
	if s.Box == nil or SplitRules.visibleOf<<Node>>(tree, s) ~= s then
		return nil
	end
	local axis = s.Axis:Get()
	local top = s
	local cursor = s.Parent
	while cursor ~= nil do
		if SplitRules.visibleOf<<Node>>(tree, cursor) == cursor then
			if cursor.Axis:Get() ~= axis then
				break
			end
			top = cursor
		end
		cursor = cursor.Parent
	end

	local run = collectRun(top, axis)
	local items = run.Items
	local sizes = sizesOf(items, axis)
	local seam = 0
	for i, node in run.Nodes do
		if node == s then
			seam = run.Splits[i].Seam
		end
	end
	if sizes == nil or seam == 0 then
		return nil
	end
	return {
		Run = run,
		Sizes = sizes,
		Seam = seam,
		Floor1 = floorAlong(items[seam], axis),
		Floor2 = floorAlong(items[seam + 1], axis),
		Plain = plainOf(items[seam]),
	}
end

-- every move is laid from the press (the run's sizes and the parked Ratios then), so a drag back undoes it exactly;
-- dx / dy are screen pixels
local function moveDrag(s: SplitNode, dx: number, dy: number)
	local d = s.Drag
	local root = rootOf(s)
	if d == nil or root == nil then
		return
	end
	local delta = (if d.Run.Axis == "LeftRight" then dx else dy) / scaleOf(root)
	local sizes = Run.dragSizes(d.Sizes, d.Seam, delta, d.Floor1, d.Floor2, d.Plain)
	if writeRun(d.Run, d.Sizes, sizes) then
		requestLayout(s)
	end
end
--#endregion seam drags

return {
	RULER = RULER,
	tree = tree,
	walkTree = walkTree,
	requestLayout = requestLayout,
	relayout = relayout,
	batch = batch,
	checkLayout = checkLayout,
	applyLayout = applyLayout,
	beginDrag = beginDrag,
	moveDrag = moveDrag,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
