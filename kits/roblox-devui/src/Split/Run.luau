--!strict
--[[
	Split/Run - how a pane split moves room inside a RUN (internal; no Roblox API, no quad). The window manager does
	not do this: its outer seam moves a whole side by its Ratio.

	A run is a row of splits nested on ONE axis (`A | (B | C)`): its ITEMS are the panes and the splits of the other
	axis along that row, left to right / top to bottom, and its seams are the run's splits. The pane split keeps each
	split's Ratio as the only saved fact, so "only these items change" is written back as Ratios that give those pixel
	sizes. Room changes owner only between two neighbours; every other item keeps its pixels.
	Ref: 2026-12-01 research/devui-panes-plan.md 1 (a seam changes only the two panes beside it; a fold's room goes to
	its neighbour)

		Run.dragSizes(sizes, seam, delta, floor1, floor2, plain) -> { number }
			the items' sizes after the seam between items `seam` and `seam + 1` moved by `delta` px: only those two
			change, kept inside their floors (the floors give way as in SplitRules, `plain` = 2 x FrameHeight), rounded
		Run.giveRoom(sizes, index, amount, floor) -> { number }
			item `index` grows by `amount` (a fold or a hide handing over its room) or shrinks by it (taking it back),
			never shrinking below `floor` (an item already under it is not pushed further)
		Run.ratios(sizes, gutters, splits) -> { number }
			each split's Ratio that lays the items at `sizes`: its first side's pixels over both sides' (gutters[k] =
			the gap between items k and k + 1, inside a side counted with it), kept in [0.01, 0.99]
		Run.span(sizes, gutters, first, last) -> number
			the pixels of items first..last and the gutters between them
		Run.keepOpen(ratio, parkedFirst, before, after) -> number
			the Ratio of a PARKED split (one side folded or hidden: its Ratio is not laid, it keeps that side's open
			size) after the room it shares went from `before` to `after` px: that side keeps its open pixels, kept in
			[0.01, 0.99]. Room is the split's length less its gutter; while a side is hidden the split is as long as
			the side left, and the gutter comes back with the hidden side

	A split of the run is { First, Seam, Last }: its first side holds items First..Seam, its second Seam + 1..Last.
	A parked split's Ratio is never written from the items' pixels (they hold its folded row, or nothing for a hidden
	side), else the pane would open at that size.
	Ref: 2026-12-01 research/devui-panes-plan.md 1 (a fold's room goes to its neighbour, hiding is the same)
]]

local SplitRules = require("../SplitRules")

export type RunSplit = { First: number, Seam: number, Last: number }

local Run = {}

function Run.dragSizes(
	sizes: { number },
	seam: number,
	delta: number,
	floor1: number,
	floor2: number,
	plain: number
): { number }
	local out = table.clone(sizes)
	local length = sizes[seam] + sizes[seam + 1]
	local min1, min2 = SplitRules.giveWay(floor1, floor2, length, plain)
	local at = math.round(SplitRules.keep(sizes[seam] + delta, 0, length, min1, min2))
	out[seam] = at
	out[seam + 1] = length - at
	return out
end

function Run.giveRoom(sizes: { number }, index: number, amount: number, floor: number): { number }
	local out = table.clone(sizes)
	local had = sizes[index]
	out[index] = math.max(had + amount, math.min(floor, had))
	return out
end

local function sum(list: { number }, from: number, to: number): number
	local total = 0
	for i = from, to do
		total += list[i] or 0
	end
	return total
end

function Run.span(sizes: { number }, gutters: { number }, first: number, last: number): number
	return sum(sizes, first, last) + sum(gutters, first, last - 1)
end

function Run.ratios(sizes: { number }, gutters: { number }, splits: { RunSplit }): { number }
	local out: { number } = {}
	for i, sp in splits do
		local first = Run.span(sizes, gutters, sp.First, sp.Seam)
		local second = Run.span(sizes, gutters, sp.Seam + 1, sp.Last)
		local whole = first + second
		local ratio = if whole > 0 then first / whole else 0.5
		out[i] = math.clamp(ratio, SplitRules.RATIO_MIN, SplitRules.RATIO_MAX)
	end
	return out
end

function Run.keepOpen(ratio: number, parkedFirst: boolean, before: number, after: number): number
	-- (an unchanged room keeps the Ratio exactly: no saved state rewritten by a rounding error)
	if before == after or after <= 0 then
		return ratio
	end
	local open = (if parkedFirst then ratio else 1 - ratio) * before
	local share = open / after
	local out = if parkedFirst then share else 1 - share
	return math.clamp(out, SplitRules.RATIO_MIN, SplitRules.RATIO_MAX)
end

return Run
