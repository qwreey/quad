--!strict
-- Split/Run: inside a run of one axis a seam drag changes only the two items beside it, a fold's room goes to one
-- neighbour, and the run's Ratios are written back so the arrangement gives those pixels.
local Run = require("../src/Split/Run")

local function same(a: { number }, b: { number }): boolean
	if #a ~= #b then
		return false
	end
	for i, v in a do
		if math.abs(v - b[i]) > 1e-9 then
			return false
		end
	end
	return true
end

local function show(list: { number }): string
	local parts: { string } = {}
	for _, v in list do
		table.insert(parts, tostring(v))
	end
	return table.concat(parts, ", ")
end

-- lay a run the way the pane split's arrangement does: each split cuts its span (minus its own gutter) at its Ratio,
-- the seam rounded
local function lay(
	total: number,
	ratios: { number },
	gutters: { number },
	splits: { Run.RunSplit },
	count: number
): { number }
	local starts: { number } = {}
	local ends: { number } = {}
	starts[1], ends[count] = 0, total
	-- the splits are listed inner first; lay from the outermost (the last one)
	for i = #splits, 1, -1 do
		local sp = splits[i]
		local a, b = starts[sp.First], ends[sp.Last]
		local seam = math.round(a + ratios[i] * (b - gutters[sp.Seam] - a))
		ends[sp.Seam] = seam
		starts[sp.Seam + 1] = seam + gutters[sp.Seam]
	end
	local sizes: { number } = {}
	for k = 1, count do
		sizes[k] = ends[k] - starts[k]
	end
	return sizes
end

local function run(test: (string, () -> ()) -> ())
	-- [A 200] 1 [B 600] 2 [C 200] as A | (B | C): split 1 = the outer (seam after A), split 2 = the inner (after B)
	local SPLITS: { Run.RunSplit } = { { First = 2, Seam = 2, Last = 3 }, { First = 1, Seam = 1, Last = 3 } }
	local NO_GAPS = { 0, 0 }

	test("dragging seam 1 by +100 changes only A and B (the user's example)", function()
		local sizes = Run.dragSizes({ 200, 600, 200 }, 1, 100, 40, 40, 38)
		assert(same(sizes, { 300, 500, 200 }), show(sizes))
	end)

	test("the Ratios written back lay A 300, B 500, C 200", function()
		local ratios = Run.ratios({ 300, 500, 200 }, NO_GAPS, SPLITS)
		assert(same(ratios, { 500 / 700, 300 / 1000 }), show(ratios))
		local laid = lay(1000, ratios, NO_GAPS, SPLITS, 3)
		assert(same(laid, { 300, 500, 200 }), show(laid))
	end)

	test("the old binary way would have shrunk C to 175", function()
		-- moving only the outer Ratio: (B | C) keeps its 3:1 share of the room left
		local laid = lay(1000, { 600 / 800, 300 / 1000 }, NO_GAPS, SPLITS, 3)
		assert(same(laid, { 300, 525, 175 }), show(laid))
	end)

	test("dragging seam 2 changes only B and C", function()
		local sizes = Run.dragSizes({ 200, 600, 200 }, 2, -150, 40, 40, 38)
		assert(same(sizes, { 200, 450, 350 }), show(sizes))
	end)

	test("a drag stops at the two items' floors", function()
		local sizes = Run.dragSizes({ 200, 600, 200 }, 1, 1000, 40, 100, 38)
		assert(same(sizes, { 700, 100, 200 }), show(sizes))
		sizes = Run.dragSizes({ 200, 600, 200 }, 1, -1000, 40, 100, 38)
		assert(same(sizes, { 40, 760, 200 }), show(sizes))
	end)

	test("floors that do not fit the two items give way", function()
		-- 300 + 200 > 200 + 100: both may go down to the plain floor 38
		local sizes = Run.dragSizes({ 200, 100, 500 }, 1, -500, 300, 200, 38)
		assert(same(sizes, { 38, 262, 500 }), show(sizes))
	end)

	test("Ratios count the gutters inside each side", function()
		-- gutters 6: A 200, B 600, C 200 in a run 1012 wide
		local gaps = { 6, 6 }
		local ratios = Run.ratios({ 200, 600, 200 }, gaps, SPLITS)
		assert(same(ratios, { 600 / 800, 200 / (200 + 600 + 6 + 200) }), show(ratios))
		local laid = lay(1012, ratios, gaps, SPLITS, 3)
		assert(same(laid, { 200, 600, 200 }), show(laid))
	end)

	test("folding A hands its room to B alone", function()
		-- A folds to a 19 px bar: B takes 181, C keeps 200
		local sizes = Run.giveRoom({ 600, 200 }, 1, 200 - 19, 40)
		assert(same(sizes, { 781, 200 }), show(sizes))
	end)

	test("unfolding A takes its room back from B alone, never below B's floor", function()
		local sizes = Run.giveRoom({ 781, 200 }, 1, -(200 - 19), 40)
		assert(same(sizes, { 600, 200 }), show(sizes))
		sizes = Run.giveRoom({ 100, 200 }, 1, -181, 40)
		assert(same(sizes, { 40, 200 }), show(sizes))
		sizes = Run.giveRoom({ 30, 200 }, 1, -181, 40)
		assert(same(sizes, { 30, 200 }), "an item already under its floor stays")
	end)

	test("a span counts its items and the gutters between them", function()
		assert(Run.span({ 200, 600, 200 }, { 6, 6 }, 2, 3) == 806)
		assert(Run.span({ 200, 600, 200 }, { 6, 6 }, 1, 1) == 200)
	end)

	test("a parked split keeps its folded side's open pixels when its room changes", function()
		-- (B | C) with C folded, room 800 at 0.75 (C open 200); the room goes to 700: C still opens at 200
		local ratio = Run.keepOpen(0.75, false, 800, 700)
		assert(math.abs(ratio - 500 / 700) < 1e-9, tostring(ratio))
		-- the first side parked: A open 200 of 1000, the room grows to 1250
		ratio = Run.keepOpen(0.2, true, 1000, 1250)
		assert(math.abs(ratio - 200 / 1250) < 1e-9, tostring(ratio))
	end)

	test("a parked split's Ratio is untouched when its room is", function()
		assert(Run.keepOpen(0.3, true, 813, 813) == 0.3)
	end)

	test("a parked split's Ratio stays inside [0.01, 0.99] when its room gets too small", function()
		assert(Run.keepOpen(0.5, true, 1000, 100) == 0.99)
		assert(Run.keepOpen(0.5, false, 1000, 100) == 0.01)
	end)

	test("Ratios stay inside [0.01, 0.99]", function()
		local ratios = Run.ratios({ 0, 1000 }, { 0 }, { { First = 1, Seam = 1, Last = 2 } })
		assert(ratios[1] == 0.01)
	end)
end

run(function(name: string, fn: () -> ())
	fn()
	print("PASS " .. name)
end)
