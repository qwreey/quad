--!strict
-- SplitRules: the seam and its floors, a seam drag's Ratio, the floors giving way, floor composition, the fold rule.
-- The expected values follow the window manager's own arithmetic (Window/Manager.luau `arrange`, `dragSplitter`,
-- `minOf`, `canFold`, `normalizeFolds`), which is to call these functions in stage 2.
local SplitRules = require("../src/SplitRules")

-- a test tree: a node is a leaf { Name, Shown, Folded, Floor, Row } or a split { Axis, First, Second }
type TNode = {
	Name: string,
	Axis: SplitRules.Axis?,
	First: TNode?,
	Second: TNode?,
	Parent: TNode?,
	Shown: boolean,
	Folded: boolean,
	Floor: { number },
	Row: number,
}

type LeafOpts = { Shown: boolean?, Folded: boolean?, Floor: { number }?, Row: number? }
local NO_OPTS: LeafOpts = {}

local function leaf(name: string, opts: LeafOpts?): TNode
	local o = opts or NO_OPTS
	return {
		Name = name,
		Shown = o.Shown ~= false,
		Folded = o.Folded == true,
		Floor = o.Floor or { 40, 40 },
		Row = o.Row or 20,
	}
end

local function split(axis: SplitRules.Axis, first: TNode, second: TNode): TNode
	local node: TNode = {
		Name = "split",
		Axis = axis,
		First = first,
		Second = second,
		Shown = true,
		Folded = false,
		Floor = {},
		Row = 0,
	}
	first.Parent = node
	second.Parent = node
	return node
end

local tree: SplitRules.Tree<TNode> = {
	sides = function(n: TNode): (TNode?, TNode?)
		return n.First, n.Second
	end,
	parent = function(n: TNode): TNode?
		return n.Parent
	end,
	axis = function(n: TNode): SplitRules.Axis
		return n.Axis :: SplitRules.Axis
	end,
	shown = function(n: TNode): boolean
		return n.Shown
	end,
	stands = function(n: TNode): boolean
		return n.Shown
	end,
	folded = function(n: TNode): boolean
		return n.Folded
	end,
	floor = function(n: TNode): (number, number)
		return n.Floor[1], n.Floor[2]
	end,
	foldRow = function(n: TNode): number
		return n.Row
	end,
}

local function noGutter(_: TNode): number
	return 0
end

local function run(test: (string, () -> ()) -> ())
	test("seam sits at the ratio and is rounded", function()
		assert(SplitRules.seam(0, 300, 0.5, 40, 40) == 150)
		-- 0.333 of 100 = 33.3 -> 33
		assert(SplitRules.seam(10, 110, 0.333, 0, 0) == 43)
	end)

	test("seam is kept inside both floors", function()
		assert(SplitRules.seam(0, 300, 0.05, 40, 60) == 40, "the first floor")
		assert(SplitRules.seam(0, 300, 0.95, 40, 60) == 240, "the second floor")
	end)

	test("keep bounds a point by both floors, the first winning when they cross", function()
		assert(SplitRules.keep(150.5, 0, 300, 40, 40) == 150.5, "not rounded")
		assert(SplitRules.keep(10, 0, 300, 40, 40) == 40)
		assert(SplitRules.keep(290, 0, 300, 40, 40) == 260)
		assert(SplitRules.keep(50, 0, 100, 80, 70) == 80)
	end)

	test("seam takes the first floor when the floors cross", function()
		-- lo = 80, hi = 100 - 70 = 30 < lo
		assert(SplitRules.seam(0, 100, 0.5, 80, 70) == 80)
	end)

	test("a drag gives the share of the seam it reaches", function()
		-- start at 150 of 300, moved 30 right -> 180 / 300
		assert(SplitRules.dragRatio(150, 30, 300, 40, 40) == 0.6)
	end)

	test("a drag stops at the floors", function()
		assert(SplitRules.dragRatio(150, -500, 300, 40, 40) == 40 / 300)
		assert(SplitRules.dragRatio(150, 500, 300, 40, 60) == 240 / 300)
	end)

	test("a drag between crossed floors stays at the first floor", function()
		assert(SplitRules.dragRatio(50, 20, 100, 80, 70) == 0.8)
	end)

	test("a drag's share is kept in [0.01, 0.99]", function()
		assert(SplitRules.dragRatio(0, -10, 300, 0, 0) == 0.01)
		assert(SplitRules.dragRatio(0, 400, 300, 0, 0) == 0.99)
	end)

	test("floors that fit stay as they are", function()
		local a, b = SplitRules.giveWay(100, 150, 300, 38)
		assert(a == 100 and b == 150)
	end)

	test("floors that do not fit both shrink to the plain floor", function()
		local a, b = SplitRules.giveWay(560, 300, 600, 38)
		assert(a == 38 and b == 38)
		-- a floor already under the plain one keeps its own
		local c, d = SplitRules.giveWay(20, 700, 600, 38)
		assert(c == 20 and d == 38)
	end)

	test("combine sums along the axis and takes the larger across", function()
		local x, y = SplitRules.combine("LeftRight", 100, 40, 60, 80, 6)
		assert(x == 166 and y == 80, `{x} {y}`)
		local x2, y2 = SplitRules.combine("TopBottom", 100, 40, 60, 80, 0)
		assert(x2 == 100 and y2 == 120, `{x2} {y2}`)
	end)

	test("visibleOf skips a hidden side", function()
		local a, b = leaf("a"), leaf("b", { Shown = false })
		local root = split("LeftRight", a, b)
		assert(SplitRules.visibleOf(tree, root) == a)
		b.Shown = true
		assert(SplitRules.visibleOf(tree, root) == root)
		a.Shown, b.Shown = false, false
		assert(SplitRules.visibleOf(tree, root) == nil)
	end)

	test("edgeLeaf finds the first and last visible leaf", function()
		local a, b, c = leaf("a"), leaf("b"), leaf("c")
		local root = split("LeftRight", a, split("TopBottom", b, c))
		assert(SplitRules.edgeLeaf(tree, root, false) == a)
		assert(SplitRules.edgeLeaf(tree, root, true) == c)
		c.Shown = false
		assert(SplitRules.edgeLeaf(tree, root, true) == b)
	end)

	test("minOf composes nested floors", function()
		-- a | (b / c): x = 50 + max(30, 70), y = max(60, 20 + 45)
		local root = split(
			"LeftRight",
			leaf("a", { Floor = { 50, 60 } }),
			split("TopBottom", leaf("b", { Floor = { 30, 20 } }), leaf("c", { Floor = { 70, 45 } }))
		)
		local x, y = SplitRules.minOf(tree, root, nil, noGutter)
		assert(x == 120 and y == 65, `{x} {y}`)
	end)

	test("minOf gives a folded leaf its row along the fold", function()
		local a = leaf("a", { Floor = { 50, 60 }, Folded = true, Row = 20 })
		local x, y = SplitRules.minOf(tree, a, "LeftRight", noGutter)
		assert(x == 20 and y == 20, "a left | right fold is a bar")
		x, y = SplitRules.minOf(tree, a, "TopBottom", noGutter)
		assert(x == 50 and y == 20, "a top / bottom fold keeps its width floor")
		x, y = SplitRules.minOf(tree, a, nil, noGutter)
		assert(x == 50 and y == 60, "a leaf that is the whole tree is not folded")
	end)

	test("minOf adds each split's gutter along its axis", function()
		local root = split("LeftRight", leaf("a"), split("TopBottom", leaf("b"), leaf("c")))
		local x, y = SplitRules.minOf(tree, root, nil, function(_)
			return 6
		end)
		assert(x == 86 and y == 86, `{x} {y}`)
	end)

	test("minOf of a split with a hidden side is that side's", function()
		local a = leaf("a", { Floor = { 50, 60 } })
		local root = split("LeftRight", leaf("b", { Shown = false }), a)
		local x, y = SplitRules.minOf(tree, SplitRules.visibleOf(tree, root) :: TNode, nil, noGutter)
		assert(x == 50 and y == 60)
	end)

	test("canFold needs an unfolded leaf on the other side", function()
		local a, b = leaf("a"), leaf("b")
		split("LeftRight", a, b)
		assert(SplitRules.canFold(tree, a))
		b.Folded = true
		assert(not SplitRules.canFold(tree, a), "the other side is folded")
	end)

	test("canFold refuses a leaf with no parent", function()
		assert(not SplitRules.canFold(tree, leaf("alone")))
	end)

	test("canFold walks up past a hidden sibling", function()
		-- a / (b | c): c hidden -> b's nearest split has nothing there, so b looks at a
		local a, b, c = leaf("a"), leaf("b"), leaf("c", { Shown = false })
		split("TopBottom", a, split("LeftRight", b, c))
		assert(SplitRules.canFold(tree, b))
		a.Folded = true
		assert(not SplitRules.canFold(tree, b))
		a.Shown = false
		assert(not SplitRules.canFold(tree, b), "nothing stands anywhere else")
	end)

	test("canFold stops at the nearest split with a side standing", function()
		-- (a | b) / c: b unfolded next to a, so a may fold even with c folded
		local a, b, c = leaf("a"), leaf("b"), leaf("c", { Folded = true })
		split("TopBottom", split("LeftRight", a, b), c)
		assert(SplitRules.canFold(tree, a))
		b.Folded = true
		assert(not SplitRules.canFold(tree, a), "the nearest side with a leaf decides, not c")
	end)

	test("normalizeFolds opens the second of two folded sides", function()
		local a, b = leaf("a", { Folded = true }), leaf("b", { Folded = true })
		split("LeftRight", a, b)
		local opened: { string } = {}
		local changed = SplitRules.normalizeFolds(tree, { a, b }, function(l: TNode)
			l.Folded = false
			table.insert(opened, l.Name)
		end)
		assert(changed and #opened == 1 and opened[1] == "b", table.concat(opened, ","))
		assert(a.Folded and not b.Folded)
	end)

	test("normalizeFolds leaves a hidden folded leaf alone", function()
		local a, b = leaf("a", { Folded = true, Shown = false }), leaf("b", { Shown = false })
		split("LeftRight", a, b)
		local changed = SplitRules.normalizeFolds(tree, { a, b }, function(l: TNode)
			l.Folded = false
		end)
		assert(not changed and a.Folded)
	end)

	test("normalizeFolds opens a fold whose sibling went away", function()
		local a, b = leaf("a", { Folded = true }), leaf("b", { Shown = false })
		split("LeftRight", a, b)
		assert(SplitRules.normalizeFolds(tree, { a, b }, function(l: TNode)
			l.Folded = false
		end))
		assert(not a.Folded)
	end)
end

run(function(name: string, fn: () -> ())
	fn()
	print("PASS " .. name)
end)
