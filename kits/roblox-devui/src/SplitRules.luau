--!strict
--[[
	SplitRules - the rules a two-way split follows, shared by the pane split (Devui.Split / Devui.Pane) and meant for
	the window manager's split units (internal, not exported from init.luau; no Roblox API, no quad). The rules are
	user decisions, so their one definition lives here; each caller keeps its own body (where things go, what is
	drawn) and reaches its tree through the accessors of a `Tree<N>`.
	Ref: 2026-12-01 research/devui-panes-plan.md 1 2

		SplitRules.keep(at, a, b, min1, min2) -> number
			THE bound of a seam over [a, b]: `at` kept inside both sides' floors (`a + min1` .. `b - min2`; when those
			cross, at `a + min1` - the first side's floor wins)
		SplitRules.seam(a, b, ratio, min1, min2) -> number
			the seam of a split laid over [a, b] in pixels: at `ratio` of the way, kept (`keep`), rounded
		SplitRules.dragRatio(start, delta, length, min1, min2) -> number
			the Ratio a seam drag gives: the seam started `start` px into a split `length` px long and moved by
			`delta`, kept (`keep`), as a share in [0.01, 0.99]
		SplitRules.giveWay(min1, min2, span, plain) -> (min1, min2)
			floors that cannot both fit in `span` give way: each may then shrink to `plain` (2 x FrameHeight), so
			the seam always moves
		SplitRules.combine(axis, ax, ay, bx, by, gutter) -> (x, y)
			a split's floor from its sides' floors: along its axis the sum (plus the gutter between them), across it
			the larger
		SplitRules.visibleOf(tree, node) -> N?
			the node as it shows: a shown leaf; a split whose two sides both show; else the side that shows
		SplitRules.edgeLeaf(tree, node, last) -> N
			the first (last = false) or last visible leaf of a visible node
		SplitRules.minOf(tree, node, parentAxis, gutter) -> (x, y)
			the floor of a visible node: a leaf's own (a folded one inside a split: its row along the fold), a split's
			by `combine`
		SplitRules.canFold(tree, leaf) -> boolean
			THE fold rule: a leaf may be folded only while the other side of its nearest split that still has a side
			standing holds a standing leaf that is not folded (something must take the room)
		SplitRules.normalizeFolds(tree, leaves, unfold) -> boolean
			the fold rule kept after a change: a shown leaf that may no longer be folded is unfolded (`unfold(leaf)`
			must make `tree.folded(leaf)` false), the later leaves first, so of two folded sides the second one opens

	Units are pixels. The window manager's docked panel lays its height as a share of the container (no pixels known);
	that path stays in the manager and uses only `giveWay` and `combine` from here.
]]

export type Axis = "LeftRight" | "TopBottom"

-- how a caller's tree looks to the rules. A node is a LEAF when `sides` gives nil for it
export type Tree<N> = {
	-- a split's two children (first = left / top); nil, nil for a leaf
	sides: (node: N) -> (N?, N?),
	parent: (node: N) -> N?,
	axis: (split: N) -> Axis,
	-- the leaf is on screen (an open window, a visible pane)
	shown: (leaf: N) -> boolean,
	-- the leaf counts as there for the fold rule (the manager also counts a pending key saved open)
	stands: (leaf: N) -> boolean,
	folded: (leaf: N) -> boolean,
	-- the leaf's own floor in pixels
	floor: (leaf: N) -> (number, number),
	-- how thick a folded leaf stays (its title or header row)
	foldRow: (leaf: N) -> number,
}

local SplitRules = {}

-- a seam drag never makes a side vanish entirely: the saved share stays inside these
SplitRules.RATIO_MIN = 0.01
SplitRules.RATIO_MAX = 0.99

function SplitRules.keep(at: number, a: number, b: number, min1: number, min2: number): number
	local lo, hi = a + min1, b - min2
	return if hi < lo then lo else math.clamp(at, lo, hi)
end

function SplitRules.seam(a: number, b: number, ratio: number, min1: number, min2: number): number
	return math.round(SplitRules.keep(a + ratio * (b - a), a, b, min1, min2))
end

function SplitRules.dragRatio(start: number, delta: number, length: number, min1: number, min2: number): number
	local seam = SplitRules.keep(start + delta, 0, length, min1, min2)
	return math.clamp(seam / length, SplitRules.RATIO_MIN, SplitRules.RATIO_MAX)
end

function SplitRules.giveWay(min1: number, min2: number, span: number, plain: number): (number, number)
	if min1 + min2 > span then
		return math.min(min1, plain), math.min(min2, plain)
	end
	return min1, min2
end

function SplitRules.combine(
	axis: Axis,
	ax: number,
	ay: number,
	bx: number,
	by: number,
	gutter: number
): (number, number)
	if axis == "LeftRight" then
		return ax + bx + gutter, math.max(ay, by)
	end
	return math.max(ax, bx), ay + by + gutter
end

function SplitRules.visibleOf<N>(tree: Tree<N>, node: N): N?
	local a, b = tree.sides(node)
	if a == nil or b == nil then
		return if tree.shown(node) then node else nil
	end
	local va, vb = SplitRules.visibleOf(tree, a), SplitRules.visibleOf(tree, b)
	if va ~= nil and vb ~= nil then
		return node
	end
	return va or vb
end

function SplitRules.edgeLeaf<N>(tree: Tree<N>, node: N, last: boolean): N
	local cursor = node
	while true do
		local a, b = tree.sides(cursor)
		if a == nil or b == nil then
			return cursor
		end
		cursor = SplitRules.visibleOf(tree, if last then b else a) :: N
	end
end

function SplitRules.minOf<N>(tree: Tree<N>, node: N, parentAxis: Axis?, gutter: (split: N) -> number): (number, number)
	-- a leaf: its own floor, or its row when folded inside a split
	local a, b = tree.sides(node)
	if a == nil or b == nil then
		local fx, fy = tree.floor(node)
		if parentAxis ~= nil and tree.folded(node) then
			local row = tree.foldRow(node)
			if parentAxis == "LeftRight" then
				return row, row
			end
			return fx, row
		end
		return fx, fy
	end

	-- a split: its visible sides' floors, combined along its axis
	local axis = tree.axis(node)
	local ax, ay = SplitRules.minOf(tree, SplitRules.visibleOf(tree, a) :: N, axis, gutter)
	local bx, by = SplitRules.minOf(tree, SplitRules.visibleOf(tree, b) :: N, axis, gutter)
	return SplitRules.combine(axis, ax, ay, bx, by, gutter(node))
end

-- a standing leaf anywhere under `node`
local function present<N>(tree: Tree<N>, node: N): boolean
	local a, b = tree.sides(node)
	if a == nil or b == nil then
		return tree.stands(node)
	end
	return present(tree, a) or present(tree, b)
end

-- a standing leaf under `node` that is not folded
local function hasUnfolded<N>(tree: Tree<N>, node: N): boolean
	local a, b = tree.sides(node)
	if a == nil or b == nil then
		return tree.stands(node) and not tree.folded(node)
	end
	return hasUnfolded(tree, a) or hasUnfolded(tree, b)
end

function SplitRules.canFold<N>(tree: Tree<N>, leaf: N): boolean
	local child = leaf
	local parent = tree.parent(leaf)
	while parent ~= nil do
		local a, b = tree.sides(parent)
		local other = if a == child then b else a
		if other ~= nil and present(tree, other) then
			return hasUnfolded(tree, other)
		end
		child = parent
		parent = tree.parent(parent)
	end
	return false
end

function SplitRules.normalizeFolds<N>(tree: Tree<N>, leaves: { N }, unfold: (leaf: N) -> ()): boolean
	local changed = false
	for i = #leaves, 1, -1 do
		local leaf = leaves[i]
		if tree.folded(leaf) and tree.shown(leaf) and not SplitRules.canFold(tree, leaf) then
			unfold(leaf)
			changed = true
		end
	end
	return changed
end

return SplitRules
