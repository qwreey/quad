--!nocheck
--[[
	Slot spec - M6 fork, built per slice and accumulated (slices 2~4, `H6-1`~
	`H6-6`): plain-element end-to-end (`Frame { slot }` mounts children,
	Add/Remove reflect physically, ordering via Length/Offset, unmount on
	State<Slot> swap, dispose guard), Slot-in-Slot nesting, `:List`/`:Single`
	reconcile (Detach reuse, remount catch-up), wrapper-Slot reorder (`H6-6`).
	Sections 17~21 are the M6 remainder: the public CRUD
	five (Move/Swap/Extract/Replace/Splice) + `collectLeaves` reaching native*,
	the `KeyGone` disposition branches, and pre-materialization CRUD.

	`--!nocheck`: this spec pokes internal fields (`_elements`, `_mounted`,
	`bk`) that the public `Quad` type does not expose - the M5 specs use the
	same pragma for the same reason. Contract source: `base/slot-plan.md`.
	Ref: 2026-09-03
]]

local mock = require("./mock")
local q = mock.newQuad()
local Instance = mock.Instance
local Slot, dispatch = q.Slot, q.Dispatch

local function childCount(inst)
	return #inst:GetChildren()
end

print("=== 1. 생성 — 빈 Slot, 브랜드, Length 0 ===")
do
	local s = Slot()
	assert(q.isSlot(s), "isSlot true")
	assert(not q.isSlot({}), "plain table not a slot")
	assert(s.Length:Get() == 0, "empty Length 0")
	print("PASS")
end

print()
print("=== 2. Slot 마운트 — Frame { slot }, 요소가 물리 자식이 된다 ===")
do
	local s = Slot()
	local a, b = Instance.new("Frame"), Instance.new("Frame")
	a.Name, b.Name = "A", "B"
	s:Add(a)
	s:Add(b)
	assert(#s._elements == 2, "Add appends to _elements")
	-- H6 observation: Length is 0 until mount (rawAdd early-returns before
	-- materialize; recompute is what fills Length). Assert post-mount.
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s }) -- Frame { slot } shape (array slot 1)
	assert(s.Length:Get() == 2, "Length = 2 after mount: " .. s.Length:Get())
	assert(childCount(parent) == 2, "both elements mounted physically: " .. childCount(parent))
	assert(a.Parent == parent and b.Parent == parent, "elements parented")
	print("PASS")
end

print()
print("=== 3. 마운트 후 Add/Remove가 물리에 반영 ===")
do
	local s = Slot()
	local a = Instance.new("Frame")
	a.Name = "A"
	s:Add(a)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s })
	assert(childCount(parent) == 1, "1 mounted")
	local b = Instance.new("Frame")
	b.Name = "B"
	s:Add(b)
	assert(childCount(parent) == 2 and s.Length:Get() == 2, "Add reflects after mount")
	s:Remove(1)
	assert(childCount(parent) == 1 and s.Length:Get() == 1, "Remove reflects (destroy)")
	assert(a.Parent == nil, "removed element destroyed (Parent nil)")
	print("PASS")
end

print()
print("=== 4. 형제 순서 — Frame { slotA, static, slotB }, Offset 누적 ===")
do
	-- two slots + a static-length leaf between them via a spec leaf handler
	local sA, sB = Slot(), Slot()
	local a1 = Instance.new("Frame")
	a1.Name = "a1"
	sA:Add(a1)
	local b1 = Instance.new("Frame")
	b1.Name = "b1"
	local b2 = Instance.new("Frame")
	b2.Name = "b2"
	sB:Add(b1)
	sB:Add(b2)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { sA, sB })
	assert(sA.Offset:Get() == 0, "sA offset 0")
	assert(sB.Offset:Get() == 1, "sB offset = sA.Length (1): " .. sB.Offset:Get())
	sA:Add(Instance.new("Frame")) -- sA grows -> sB offset shifts
	assert(sB.Offset:Get() == 2, "sB offset shifts to 2 after sA grows: " .. sB.Offset:Get())
	print("PASS")
end

print()
print("=== 5. State<Slot> 교체 = 언마운트(파괴 아님), 재마운트 가능 ===")
do
	local src = q.Source(nil)
	local s = Slot()
	local a = Instance.new("Frame")
	a.Name = "A"
	s:Add(a)
	local parent = Instance.new("Folder")
	-- store-bind: StateHandler unwraps State -> the Slot lands at the array slot
	dispatch.drive(parent, { src })
	src:Set(s)
	assert(childCount(parent) == 1, "slot mounted via State")
	src:Set(nil) -- swap away -> unmount, NOT destroy
	assert(childCount(parent) == 0, "unmounted")
	assert(a.Parent == nil, "element detached")
	assert(not s._destroyed, "swap is unmount, not destroy")
	src:Set(s) -- remount the same slot (portal)
	assert(childCount(parent) == 1 and a.Parent == parent, "remounted same slot")
	print("PASS")
end

print()
print("=== 6. dispose — 마운트 중이면 거부, 뗀 뒤엔 파괴 ===")
do
	local s = Slot()
	local a = Instance.new("Frame")
	s:Add(a)
	local src = q.Source(s)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { src }) -- State<Slot> so we can retract via Set(nil)
	local ok = pcall(function()
		q.dispose(s)
	end)
	assert(not ok, "dispose refuses a still-mounted slot")
	src:Set(nil) -- retract -> unmount + releaseOwner (SlotHandler retractor)
	assert(not s._destroyed, "retract unmounts")
	q.dispose(s) -- now free (owner released)
	assert(s._destroyed, "dispose destroys after unmount")
	local ok2 = pcall(function()
		s:Add(Instance.new("Frame"))
	end)
	assert(not ok2, "destroyed slot rejects CRUD")
	print("PASS")
end

print()
print("=== 7. 타입 가드 — nil/None·핸들러 계층 값 거부 (State는 :List 슬라이스) ===")
do
	local s = Slot()
	assert(not pcall(function()
		s:Add(nil)
	end), "nil rejected")
	assert(not pcall(function()
		s:Add(q.None)
	end), "None rejected")
	assert(not pcall(function()
		s:Add(q.Blocker())
	end), "handler-layer value rejected")
	print("PASS")
end

print()
print("=== 7b. 디스패치 깊이의 Slot 오류는 사용자 줄을 blame(H-330 — errorBefore) ===")
do
	local s = Slot({ mock.Instance.new("Frame") })
	dispatch.drive(mock.Instance.new("Frame"), { s })
	local errLine = 0
	local ok, err = pcall(function()
		errLine = (debug.info(1, "l") :: any) + 1
		dispatch.drive(mock.Instance.new("Frame"), { s }) -- second mount -> SlotHandler raise inside drive
	end)
	assert(
		not ok and string.find(tostring(err), "already mounted", 1, true) ~= nil,
		"second mount rejected: " .. tostring(err)
	)
	mock.assertBlamesUser(err, "spec.slot.luau", "dispatch-depth Slot error blames the user's drive line", errLine)
	print("PASS")
end

print()
print("=== 8. Slot-in-Slot 중첩 — 재귀 마운트, Length = 기여도 합 ===")
do
	local outer, inner = Slot(), Slot()
	local h = Instance.new("Frame")
	h.Name = "header"
	local i1 = Instance.new("Frame")
	i1.Name = "i1"
	local i2 = Instance.new("Frame")
	i2.Name = "i2"
	outer:Add(h)
	inner:Add(i1)
	inner:Add(i2)
	outer:Add(inner) -- outer = { header, inner{ i1, i2 } }
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { outer })
	-- all leaves flatten to the same physical parent (no wrapper)
	assert(childCount(parent) == 3, "3 physical leaves (header + i1 + i2): " .. childCount(parent))
	assert(h.Parent == parent and i1.Parent == parent and i2.Parent == parent, "all leaves under parent")
	-- outer.Length = header(1) + inner.Length(2) = 3
	assert(outer.Length:Get() == 3, "outer Length = contribution sum (3): " .. outer.Length:Get())
	assert(inner.Length:Get() == 2, "inner Length 2")
	-- growing inner bumps outer's contribution sum
	inner:Add(Instance.new("Frame"))
	assert(inner.Length:Get() == 3 and outer.Length:Get() == 4, "inner grow → outer sum 4: " .. outer.Length:Get())
	print("PASS")
end

print()
print("=== 9. 중첩 언마운트 — outer 언마운트가 inner까지 재귀로 뗀다 ===")
do
	local outer, inner = Slot(), Slot()
	inner:Add(Instance.new("Frame"))
	outer:Add(inner)
	local src = q.Source(outer)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { src })
	assert(childCount(parent) == 1, "inner leaf mounted through outer")
	src:Set(nil)
	assert(childCount(parent) == 0, "outer unmount recurses into inner")
	assert(not outer._destroyed and not inner._destroyed, "unmount, not destroy")
	src:Set(outer)
	assert(childCount(parent) == 1, "nested remount (portal)")
	print("PASS")
end

print()
print("=== 10. :List — 키 기반 재조정(추가/갱신/제거/필터) ===")
do
	local data = q.Source({ { id = "a", n = 1 }, { id = "b", n = 2 } })
	local s = Slot()
	local built = {}
	s:List(data, function(ctx)
		local item, prev = ctx.Item, ctx.Prev
		if item == q.KeyGone then
			return nil
		end
		if prev then
			return prev
		end -- reuse
		local f = Instance.new("Frame")
		f.Name = item.id
		built[item.id] = (built[item.id] or 0) + 1
		return f
	end, function(item)
		return item.id
	end)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s })
	assert(childCount(parent) == 2, "2 items mounted: " .. childCount(parent))
	assert(built.a == 1 and built.b == 1, "each built once")
	-- add c, remove a
	data:Set({ { id = "b", n = 2 }, { id = "c", n = 3 } })
	assert(childCount(parent) == 2, "still 2 after add c / remove a")
	assert(built.b == 1, "b reused (not rebuilt)")
	assert(built.c == 1, "c built")
	print("PASS")
end

print()
print("=== 11. :Single(state) + Slot:Add(state) — State 요소 래핑 ===")
do
	local src = q.Source(Instance.new("Frame"))
	local s = Slot()
	s:Single(src)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s })
	assert(childCount(parent) == 1, ":Single mounts current state value")
	local newFrame = Instance.new("Frame")
	src:Set(newFrame)
	assert(childCount(parent) == 1 and newFrame.Parent == parent, "coarse swap to new value")
	src:Set(nil)
	assert(childCount(parent) == 0, "nil state → empty")
	-- Slot:Add(state) sugar (wrapElement path)
	local s2 = Slot()
	local st = q.Source(Instance.new("Frame"))
	s2:Add(st)
	local p2 = Instance.new("Folder")
	dispatch.drive(p2, { s2 })
	assert(childCount(p2) == 1, "Add(state) wraps + mounts")
	print("PASS")
end

print()
print("=== 12. Detach — 파괴 없이 뗐다 되붙임(재사용) ===")
do
	local show = q.Source(true)
	local data = q.Source({ { id = "x" } })
	local s = Slot()
	local theFrame
	local builds = 0
	s:List(data, function(ctx)
		local item, prev = ctx.Item, ctx.Prev
		if item == q.KeyGone then
			return q.Detach
		end
		if not show:Get() then
			return q.Detach
		end
		if prev then
			return prev
		end
		builds += 1
		theFrame = Instance.new("Frame")
		theFrame.Name = item.id
		return theFrame
	end, function(item)
		return item.id
	end)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s })
	assert(childCount(parent) == 1 and builds == 1, "built once, mounted")
	show:Set(false)
	data:Set({ { id = "x" } }) -- re-eval -> Detach
	assert(childCount(parent) == 0, "detached from tree")
	assert(theFrame.Parent == nil and not mock.isDestroyed(theFrame), "detached, not destroyed")
	show:Set(true)
	data:Set({ { id = "x" } }) -- re-eval -> prev returned -> remount
	assert(childCount(parent) == 1 and builds == 1, "remounted same frame, no rebuild")
	print("PASS")
end

print()
print(
	"=== 12b. 5순회 H-393 — Detach된 OwnsElements=false 요소 Slot을 settle이 nil로 버릴 때 소유권을 먼저 놓는다(죽은 owner가 영구히 남던 것) ==="
)
do
	local show, drop = q.Source(true), q.Source(false)
	local data = q.Source({ { id = "x" } })
	local sub = Slot()
	sub:List(q.Source({ { id = "a" } }), function(ctx)
		local item, prev = ctx.Item, ctx.Prev
		if item == q.KeyGone then
			return nil
		end
		if prev then
			return prev
		end
		local f = Instance.new("Frame")
		f.Name = item.id
		return f
	end, function(item)
		return item.id
	end, { OwnsElements = false })
	local outer = Slot()
	outer:List(data, function(ctx)
		local item, prev = ctx.Item, ctx.Prev
		if item == q.KeyGone then
			return q.Detach
		end
		if not show:Get() then
			return q.Detach
		end
		if drop:Get() then
			return nil
		end -- settle drops the detached prev -> releaseElement(wasDetached)
		return prev or sub
	end, function(item)
		return item.id
	end)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { outer })
	assert(childCount(parent) == 1, "sub mounted through outer")
	show:Set(false)
	data:Set({ { id = "x" } }) -- Detach
	drop:Set(true)
	show:Set(true)
	data:Set({ { id = "x" } }) -- key back, updateFn returns nil -> dropped
	assert(childCount(parent) == 0, "dropped")
	-- sub is OwnsElements=false: it survives its parent - and must be mountable again
	local other = Slot()
	other:Add(sub)
	dispatch.drive(Instance.new("Folder"), { other })
	assert(other:Get(1) == sub, "the surviving OwnsElements=false Slot remounts elsewhere (owner released)")
	print("PASS")
end

print()
print("=== 13. :List 상호배타 가드 — CRUD 후 :List, :List 후 CRUD 금지 ===")
do
	local s1 = Slot()
	s1:Add(Instance.new("Frame"))
	assert(not pcall(function()
		s1:List(q.Source({}), function() end)
	end), "no :List after manual CRUD")
	local s2 = Slot()
	s2:List(q.Source({}), function() end)
	assert(not pcall(function()
		s2:Add(Instance.new("Frame"))
	end), "no manual CRUD after :List")
	-- The same gates through the `:Single` sugar blame the user's
	-- `:Single(...)` line, not Single's delegation to `:List` inside Slot/List.luau
	-- Ref: H-385
	local errS1Line = (debug.info(1, "l") :: any) + 2
	local _, errS1 = pcall(function()
		s1:Single(q.Source(nil))
	end)
	assert(
		string.find(tostring(errS1), ":List/:Single/:Lazy on a manual Slot", 1, true) ~= nil,
		"Single after CRUD is the same gate, and the message names both entries: " .. tostring(errS1)
	)
	mock.assertBlamesUser(errS1, "spec.slot.luau", "Single-after-CRUD blame", errS1Line)
	local s3 = Slot()
	s3:Single(q.Source(nil))
	local errS2Line = (debug.info(1, "l") :: any) + 2
	local _, errS2 = pcall(function()
		s3:Single(q.Source(nil))
	end)
	assert(
		string.find(tostring(errS2), "already has :List/:Single/:Lazy installed", 1, true) ~= nil,
		"Single twice is the same gate: " .. tostring(errS2)
	)
	mock.assertBlamesUser(errS2, "spec.slot.luau", "Single-twice blame", errS2Line)
	print("PASS")
end

print()
print("=== 14. :List 리오더 — State 요소(래퍼 Slot)의 Offset이 자기 자리를 따라간다 ===")
do
	-- advisor 1: rawMove must permute sourceList too. State elements produce
	-- wrapper Slots (non-None sourceList entries) - plain-element test 10 can't
	-- see a missing permutation. Stable keys, reversed data order.
	local sx = q.Source(Instance.new("Frame"))
	local sy = q.Source(Instance.new("Frame"))
	local data = q.Source({ { id = "x", s = sx }, { id = "y", s = sy } })
	local s = Slot()
	s:List(data, function(ctx)
		local item, prev = ctx.Item, ctx.Prev
		if item == q.KeyGone then
			return nil
		end
		if prev then
			return prev
		end
		return item.s -- a State element -> wrapElement makes a wrapper Slot
	end, function(item)
		return item.id
	end)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s })
	-- x at slotPos 1 (Offset 0), y at slotPos 2 (Offset 1)
	local wx = s._elements[1]
	local wy = s._elements[2]
	assert(q.isSlot(wx) and q.isSlot(wy), "both wrapped")
	assert(
		wx.Offset:Get() == 0 and wy.Offset:Get() == 1,
		"initial offsets 0,1: " .. wx.Offset:Get() .. "," .. wy.Offset:Get()
	)
	-- reverse order -> y should move to pos 1 (Offset 0), x to pos 2 (Offset 1)
	data:Set({ { id = "y", s = sy }, { id = "x", s = sx } })
	-- the SAME wrapper Slots must be reused (reorder, not rebuild)
	assert(s._elements[1] == wy and s._elements[2] == wx, "reordered same wrappers")
	assert(wy.Offset:Get() == 0, "y moved to Offset 0: " .. wy.Offset:Get())
	assert(wx.Offset:Get() == 1, "x moved to Offset 1: " .. wx.Offset:Get())
	print("PASS")
end

print()
print("=== 15. :List Slot의 언마운트→재마운트(H-163) — 상태 보존 + 캐치업 1회 ===")
do
	local builds = 0
	local data = q.Source({ { id = "a" }, { id = "b" } })
	local list = Slot()
	list:List(data, function(ctx)
		local item, prev = ctx.Item, ctx.Prev
		if item == q.KeyGone then
			return nil
		end
		if prev then
			return prev
		end
		builds += 1
		local f = Instance.new("Frame")
		f.Name = item.id
		return f
	end, function(item)
		return item.id
	end)
	local src = q.Source(list)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { src })
	assert(childCount(parent) == 2 and builds == 2, "initial mount, 2 built")
	-- (a) unmount
	src:Set(nil)
	assert(childCount(parent) == 0 and not list._destroyed, "unmounted, not destroyed")
	-- (c) data changes WHILE unmounted
	data:Set({ { id = "a" }, { id = "b" }, { id = "c" } })
	-- (a) remount - no error, (b) state preserved (a,b not rebuilt), (c) caught up
	src:Set(list)
	assert(childCount(parent) == 3, "remounted + caught up to 3: " .. childCount(parent))
	assert(builds == 3, "only c built on catch-up (a,b preserved): builds=" .. builds)
	print("PASS")
end

print()
print(
	"=== 16. 통합 리뷰 — 이름 키의 Slot은 매치 안 됨(H-52, 소유권·생명주기 고아 없음) + :List keyFn nil은 도메인 에러 ==="
)
do
	local parent = Instance.new("Folder")
	local s = Slot()
	local ok, err = pcall(function()
		dispatch.drive(parent, { Text = s })
	end)
	assert(not ok, "a Slot at a NAME key must not be handled")
	assert(
		string.find(tostring(err), "position must be a positive integer", 1, true) == nil,
		"must fail as a dispatch match error, not an internal bookkeeping error: " .. tostring(err)
	)
	assert(q.Backend.canBound(s) == true, "no orphaned lifetime bind (claim/bind must not have committed)")

	local data = q.Source({ { id = "a" }, { n = 2 } })
	local s2 = Slot()
	local err2Line = 0
	local ok2, err2 = pcall(function()
		s2:List(data, function(ctx)
			local item, prev = ctx.Item, ctx.Prev
			if item == q.KeyGone then
				return nil
			end
			return prev or Instance.new("Frame")
		end, function(item)
			return item.id
		end)
		err2Line = (debug.info(1, "l") :: any) + 1
		dispatch.drive(Instance.new("Folder"), { s2 }) -- reconcile runs on mount
	end)
	assert(
		not ok2 and string.find(tostring(err2), "keyFn returned nil", 1, true) ~= nil,
		"domain error instead of raw 'table index is nil': " .. tostring(err2)
	)
	mock.assertBlamesUser(err2, "spec.slot.luau", "keyFn nil blame", err2Line)
	print("PASS")
end

-- M6 remainder: the public CRUD five, collectLeaves, KeyGone branches

-- spy(name, fn): temporarily replace an injected op on `q` (Slot reads
-- `module.<op>` late), returning the captured call list.
-- Ref: H-174
local function spy(name, body)
	local orig, calls = q.Backend[name], {}
	q.Backend[name] = function(...)
		table.insert(calls, { ... })
		if orig then
			return orig(...)
		end
		return nil
	end
	body()
	q.Backend[name] = orig
	return calls
end

print()
print(
	"=== 17. Move/Swap — 중첩 Slot 요소의 리프가 native*에 배열로 넘어가고(collectLeaves) 부기가 따라간다 ==="
)
do
	local s, inner = Slot(), Slot()
	local a = Instance.new("Frame")
	a.Name = "a"
	local i1 = Instance.new("Frame")
	i1.Name = "i1"
	local i2 = Instance.new("Frame")
	i2.Name = "i2"
	local c = Instance.new("Frame")
	c.Name = "c"
	inner:Add(i1)
	inner:Add(i2)
	s:Add(a)
	s:Add(inner)
	s:Add(c) -- leaves: a(0) i1(1) i2(2) c(3)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s })
	assert(inner.Offset:Get() == 1 and s.Length:Get() == 4, "initial layout")

	-- Move(2, 1): the nested block moves up - toOffset is where it lands (0)
	local moves = spy("nativeMove", function()
		s:Move(2, 1)
	end)
	assert(#moves == 1, "one nativeMove call")
	local m = moves[1]
	assert(
		m[1] == parent and m[2] == 1 and m[4] == 0,
		"nativeMove(target, fromOffset=1, leaves, toOffset=0): " .. tostring(m[2]) .. "," .. tostring(m[4])
	)
	assert(
		#m[3] == 2 and m[3][1] == i1 and m[3][2] == i2,
		"elements = flattened leaves of the nested Slot (collectLeaves)"
	)
	assert(s:IndexOf(inner) == 1 and s:IndexOf(a) == 2, "reordered")
	assert(inner.Offset:Get() == 0, "inner Offset follows its new position: " .. inner.Offset:Get())
	assert(q.Bookkeeping.getOffsetAt(s, 3) == 3, "c still at absolute 3")

	-- Move(1, 3): the block moves down past a(1) and c(1) -> lands at 2
	moves = spy("nativeMove", function()
		s:Move(1, 3)
	end)
	assert(
		moves[1][2] == 0 and moves[1][4] == 2,
		"toOffset = post-move first-leaf offset (2): " .. tostring(moves[1][4])
	)
	assert(s:IndexOf(inner) == 3 and inner.Offset:Get() == 2, "inner now last, Offset 2: " .. inner.Offset:Get())

	-- Swap(1, 3): a(0) <-> inner(2..3); the middle (c) stays
	local swaps = spy("nativeSwap", function()
		s:Swap(1, 3)
	end)
	local w = swaps[1]
	assert(
		w[2] == 0 and w[3][1] == a and w[4] == 2 and #w[5] == 2 and w[5][1] == i1,
		"nativeSwap(target, 0, {a}, 2, {i1,i2})"
	)
	assert(s:IndexOf(inner) == 1 and s:IndexOf(c) == 2 and s:IndexOf(a) == 3, "swapped ends, middle fixed")
	assert(inner.Offset:Get() == 0 and q.Bookkeeping.getOffsetAt(s, 3) == 3, "offsets after swap")

	-- Swap(i, i) is a no-op (no physical op); range errors are fail-fast
	assert(#spy("nativeSwap", function()
		s:Swap(2, 2)
	end) == 0, "Swap(i,i) no-op")
	assert(not pcall(function()
		s:Move(0, 1)
	end), "Move index 0 rejected")
	assert(not pcall(function()
		s:Swap(1, 9)
	end), "Swap out of range rejected")
	assert(not pcall(function()
		s:Move(1.5, 2)
	end), "non-integer index rejected")
	local errLine = (debug.info(1, "l") :: any) + 2
	local _, err = pcall(function()
		s:Move(0, 1)
	end)
	mock.assertBlamesUser(err, "spec.slot.luau", "public CRUD argument error blames the caller (H-238)", errLine)
	assert(s.Length:Get() == 4 and childCount(parent) == 4, "nothing lost")
	print("PASS")
end

print()
print(
	"=== 18. Extract/Replace — 비파괴 추출(소유권 반납), 제자리 교체, 파괴 교체, State 요소 언래핑 ==="
)
do
	local s = Slot()
	local a = Instance.new("Frame")
	a.Name = "a"
	local b = Instance.new("Frame")
	b.Name = "b"
	local c = Instance.new("Frame")
	c.Name = "c"
	s:Add(a)
	s:Add(b)
	s:Add(c)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s })

	assert(s:Extract(2) == b, "Extract returns the element")
	assert(b.Parent == nil and not mock.isDestroyed(b), "extracted: out of the tree, alive")
	assert(s.Length:Get() == 2 and childCount(parent) == 2, "tail pulled in")
	assert(s:Add(b) == 3, "ownership was released — re-Add works")

	local d = Instance.new("Frame")
	d.Name = "d"
	assert(s:Extract(1, d) == a, "Extract(index, new) returns the previous element")
	assert(a.Parent == nil and not mock.isDestroyed(a) and d.Parent == parent, "swapped in place, old alive")
	assert(s:Get(1) == d and s:Get(2) == c and s:Get(3) == b and s.Length:Get() == 3, "order d,c,b")

	local e = Instance.new("Frame")
	e.Name = "e"
	s:Replace(1, e)
	assert(mock.isDestroyed(d) and e.Parent == parent and s:Get(1) == e, "Replace destroys the old occupant")
	assert(s.Length:Get() == 3 and childCount(parent) == 3, "position count unchanged")

	-- pre-pass: an already-mounted element is rejected before anything mutates
	local other = Slot()
	local f = Instance.new("Frame")
	other:Add(f)
	dispatch.drive(Instance.new("Folder"), { other })
	assert(not pcall(function()
		s:Replace(1, f)
	end), "Replace with a mounted element rejected")
	assert(s:Get(1) == e and not mock.isDestroyed(e), "rejected Replace mutated nothing")

	-- State element: Extract returns the unwrapped State, the instance is detached
	local g = Instance.new("Frame")
	g.Name = "g"
	local st = q.Source(g)
	s:Add(st)
	assert(s:IndexOf(st) == 4 and g.Parent == parent, "state element mounted via wrapper")
	assert(s:Extract(4) == st, "Extract unwraps the State")
	assert(g.Parent == nil and not mock.isDestroyed(g), "user instance detached, alive")
	-- H6-12 (b): the discarded sugar wrapper released its claim - the State is
	-- re-addable right away (no GC dependence), and dispose(g) is allowed
	assert(s:Add(st) == 4 and g.Parent == parent, "re-Add(state) after Extract works (wrapper claim released)")
	assert(s:Extract(4) == st, "extract again")
	q.dispose(g)
	assert(mock.isDestroyed(g), "dispose(inst) allowed after the wrapper let go")
	-- Remove(state element): the wrapper is asked to die -> user instance survives, unclaimed
	local h = Instance.new("Frame")
	h.Name = "h"
	local sth = q.Source(h)
	s:Add(sth)
	s:Remove(s:IndexOf(sth))
	assert(not mock.isDestroyed(h) and h.Parent == nil, "OwnsElements=false wrapper: Remove unmounts, does not destroy")
	local reclaim = Slot()
	reclaim:Add(h)
	dispatch.drive(Instance.new("Folder"), { reclaim })
	assert(h.Parent ~= nil, "the instance is claimable elsewhere after the wrapper died")
	print("PASS")
end

print()
print(
	"=== 19. Splice — 구간 비파괴 추출 + 삽입, recompute 1회, 검증 선행 패스(반쪽 상태 없음) ==="
)
do
	local s = Slot()
	local a, b, c, d = Instance.new("Frame"), Instance.new("Frame"), Instance.new("Frame"), Instance.new("Frame")
	a.Name, b.Name, c.Name, d.Name = "a", "b", "c", "d"
	s:Add(a)
	s:Add(b)
	s:Add(c)
	s:Add(d)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s })
	local x, y, z = Instance.new("Frame"), Instance.new("Frame"), Instance.new("Frame")
	x.Name, y.Name, z.Name = "x", "y", "z"

	local recomputes = 0
	local bkTable = q.Bookkeeping
	local origRecompute = bkTable._recompute
	bkTable._recompute = function(...)
		recomputes += 1
		return origRecompute(...)
	end
	local removed
	local inserts
	local extracts = spy("nativeExtract", function()
		inserts = spy("nativeInsert", function()
			removed = s:Splice(2, 2, x, y, z)
		end)
	end)
	bkTable._recompute = origRecompute
	assert(#removed == 2 and removed[1] == b and removed[2] == c, "removed span returned in order")
	assert(b.Parent == nil and not mock.isDestroyed(b) and c.Parent == nil and not mock.isDestroyed(c), "removed alive")
	assert(s:Get(1) == a and s:Get(2) == x and s:Get(3) == y and s:Get(4) == z and s:Get(5) == d, "a,x,y,z,d")
	assert(s.Length:Get() == 5 and childCount(parent) == 5, "5 mounted")
	assert(recomputes == 1, "one explicit recompute for the whole splice (batched): " .. recomputes)
	-- H6-9 (b): ONE physical op - nativeExtract(target, offset, removed, new)
	assert(
		#extracts == 1 and #inserts == 0,
		"exactly one nativeExtract, no nativeInsert: " .. #extracts .. "/" .. #inserts
	)
	local e = extracts[1]
	assert(e[1] == parent and e[2] == 1, "offset of the span (1): " .. tostring(e[2]))
	assert(#e[3] == 2 and e[3][1] == b and e[3][2] == c, "removed leaves in order")
	assert(#e[4] == 3 and e[4][1] == x and e[4][2] == y and e[4][3] == z, "new leaves in order")
	assert(q.Bookkeeping.getOffsetAt(s, 5) == 4, "offsets settled after the batch")

	-- nested Slots on both sides still fold into the one op (collectLeaves)
	local inner = Slot()
	local i1, i2 = Instance.new("Frame"), Instance.new("Frame")
	inner:Add(i1)
	inner:Add(i2)
	local w = Instance.new("Frame")
	local ex2 = spy("nativeExtract", function()
		s:Splice(2, 2, inner, w)
	end) -- removes x,y; inserts inner{i1,i2}, w
	assert(
		#ex2 == 1 and #ex2[1][3] == 2 and #ex2[1][4] == 3 and ex2[1][4][1] == i1 and ex2[1][4][3] == w,
		"nested leaves flattened into the single op"
	)
	assert(
		inner._mounted and inner._mountedInst == parent and inner.Offset:Get() == 1,
		"new nested Slot marked mounted at its offset"
	)
	assert(s.Length:Get() == 6 and childCount(parent) == 6, "6 leaves")
	-- pure insertion (removeCount 0) is one nativeInsert; pure removal one nativeExtract
	local ins = spy("nativeInsert", function()
		s:Splice(1, 0, Instance.new("Frame"))
	end)
	assert(#ins == 1 and ins[1][2] == 0, "removeCount 0 → one nativeInsert at the span offset")
	local ex3 = spy("nativeExtract", function()
		s:Splice(1, 1)
	end)
	assert(#ex3 == 1 and ex3[1][4] == nil, "no new elements → nativeExtract without newElements")

	-- insertion at the end (index n+1, removeCount 0) is the Add-like range
	local n, L = #s._elements, s.Length:Get() -- positions vs leaves (inner holds 2)
	assert(#s:Splice(n + 1, 0, Instance.new("Frame")) == 0 and s.Length:Get() == L + 1, "append via Splice")
	assert(not pcall(function()
		s:Splice(n + 3, 0)
	end), "index n+2 rejected")
	assert(not pcall(function()
		s:Splice(n, 3)
	end), "removeCount past the end rejected")
	assert(not pcall(function()
		s:Splice(1, -1)
	end), "negative removeCount rejected")

	-- pre-pass = the wrapElement type gate: a bad TYPE anywhere in the batch -> nothing changes
	-- Ref: H-30 H-31
	local p, mountedElsewhere = Instance.new("Frame"), Instance.new("Frame")
	local before = childCount(parent)
	assert(not pcall(function()
		s:Splice(1, 0, p, nil, p)
	end), "nil hole in the vararg rejected")
	assert(not pcall(function()
		s:Splice(1, 1, p, q.Ref())
	end), "handler-layer value in the batch rejected")
	assert(childCount(parent) == before and s:Get(1) == a and p.Parent == nil, "type gate: untouched")
	-- An element held elsewhere / twice in the call is caught by rawAdd's
	-- claimOwner mid-batch (no pre-pass owner scan): still rejected; the state after the raise is observed,
	-- not a contract (the architecture exception-safety contract) - so only the rejection is asserted here
	-- Ref: 2026-10-06 Q170 round14
	local other = Slot()
	other:Add(mountedElsewhere)
	dispatch.drive(Instance.new("Folder"), { other })
	local okM, errM = pcall(function()
		s:Splice(1, 1, p, mountedElsewhere)
	end)
	assert(
		not okM
			and string.find(tostring(errM), "Quad0156 Slot: this element is already mounted", 1, true)
			and not string.find(tostring(errM), "settled when its Slot mounts", 1, true),
		"mounted element in the batch rejected: " .. tostring(errM)
	)
	local sd, p2 = Slot(), Instance.new("Frame")
	local okD, errD = pcall(function()
		sd:Splice(1, 0, p2, p2)
	end)
	assert(
		not okD and string.find(tostring(errD), "Quad0170 Slot: this element is already in this Slot", 1, true),
		"duplicate within the batch (debug off): the claim answers, not the debug pre-check: " .. tostring(errD)
	)
	print("PASS")
end

print()
print(
	"=== 20. KeyGone 처분 세 갈래 — nil(파괴) / Detach(홀드→재마운트) / 새 값(error), OwnsElements=false는 언마운트만 ==="
)
do
	local frames, builds = {}, 0
	local data = q.Source({ { id = "a" }, { id = "b" } })
	local goneReply = "nil" -- what updateFn returns for KeyGone
	local s = Slot()
	s:List(data, function(ctx)
		local item, prev = ctx.Item, ctx.Prev
		if item == q.KeyGone then
			if goneReply == "nil" then
				return nil
			end
			if goneReply == "detach" then
				return q.Detach
			end
			return Instance.new("Frame") -- a NEW value on KeyGone is a contract error
		end
		if prev then
			return prev
		end
		builds += 1
		local f = Instance.new("Frame")
		f.Name = item.id
		frames[item.id] = f
		return f
	end, function(item)
		return item.id
	end)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s })
	assert(childCount(parent) == 2 and builds == 2, "initial")

	-- (1) nil -> destroyed
	data:Set({ { id = "b" } })
	assert(mock.isDestroyed(frames.a) and childCount(parent) == 1, "KeyGone→nil destroys")

	-- (2) Detach -> held (alive, out of the tree), key returns -> the SAME frame remounts
	goneReply = "detach"
	data:Set({})
	assert(
		not mock.isDestroyed(frames.b) and frames.b.Parent == nil and childCount(parent) == 0,
		"KeyGone→Detach holds"
	)
	assert(s._detached and s._detached.b == frames.b, "held in slot._detached")
	data:Set({ { id = "b" } })
	assert(
		childCount(parent) == 1 and frames.b.Parent == parent and builds == 2,
		"remounted the held frame, no rebuild"
	)

	-- (3) a new value on KeyGone -> error
	goneReply = "new"
	assert(not pcall(function()
		data:Set({})
	end), "KeyGone accepts only nil/None/Detach")

	-- OwnsElements = false: the user's frames are never destroyed, only unmounted
	local u1 = Instance.new("Frame")
	u1.Name = "u1"
	local udata = q.Source({ { id = "u1", f = u1 } })
	local us = Slot()
	us:List(udata, function(ctx)
		local item, prev = ctx.Item, ctx.Prev
		if item == q.KeyGone then
			return nil
		end
		return prev or item.f
	end, function(item)
		return item.id
	end, { OwnsElements = false })
	local uparent = Instance.new("Folder")
	dispatch.drive(uparent, { us })
	assert(u1.Parent == uparent, "user frame mounted")
	udata:Set({})
	assert(
		not mock.isDestroyed(u1) and u1.Parent == nil and childCount(uparent) == 0,
		"OwnsElements=false: KeyGone→nil unmounts only"
	)
	-- and the element is free again (ownership released on the way out)
	local reuse = Slot()
	reuse:Add(u1)
	dispatch.drive(Instance.new("Folder"), { reuse })
	assert(u1.Parent ~= nil, "unowned element reusable after leaving the list")
	print("PASS")
end

print()
print(
	"=== 21. 실체화 전 CRUD — Move/Swap/Splice/Extract가 _elements만 만지고, 마운트 때 그 순서대로 선다 ==="
)
do
	local s = Slot()
	local a, b, c, d = Instance.new("Frame"), Instance.new("Frame"), Instance.new("Frame"), Instance.new("Frame")
	a.Name, b.Name, c.Name, d.Name = "a", "b", "c", "d"
	s:Add(a)
	s:Add(b)
	s:Add(c)
	s:Move(3, 1) -- c,a,b
	s:Swap(2, 3) -- c,b,a
	assert(s:Extract(2) == b, "Extract before mount") -- c,a
	local removed = s:Splice(2, 1, d, b) -- c,d,b
	assert(removed[1] == a and s:Get(1) == c and s:Get(2) == d and s:Get(3) == b, "c,d,b")
	assert(s.Length:Get() == 0, "Length is 0 until mount (H6-4)")
	local parent = Instance.new("Folder")
	local calls = spy("nativeMove", function()
		dispatch.drive(parent, { s })
	end)
	assert(#calls == 0, "no reposition op replayed at mount")
	assert(s.Length:Get() == 3 and childCount(parent) == 3, "mounted in the final order")
	assert(
		q.Bookkeeping.getOffsetAt(s, 1) == 0 and q.Bookkeeping.getOffsetAt(s, 3) == 2,
		"offsets from the final layout"
	)
	assert(a.Parent == nil and not mock.isDestroyed(a), "spliced-out element alive, unmounted")
	print("PASS")
end

print()
print(
	"=== 22. 통합 리뷰(H6-19) — 선행 검증이 raw 값을 본다·파괴된 Slot 요소·언마운트 부기 리셋·생성자 blame ==="
)
do
	-- (a) a destroyed Slot as a new element fails in the pre-pass - the batch
	-- gate must not be left On by a raise inside rawSplice
	local s = Slot()
	local a, b = Instance.new("Frame"), Instance.new("Frame")
	s:Add(a)
	s:Add(b)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s })
	local dead = Slot()
	q.dispose(dead)
	assert(not pcall(function()
		s:Splice(1, 0, dead)
	end), "destroyed Slot element rejected")
	assert(not (q.Bookkeeping :: any)._getBlocker(s).Blocking, "batch gate NOT left On")
	assert(#s._elements == 2 and s.Length:Get() == 2, "nothing mutated")
	s:Add(Instance.new("Frame"))
	assert(s.Length:Get() == 3 and childCount(parent) == 3, "bookkeeping still alive after the rejected Splice")

	-- (b) State elements: the pre-pass does not read a State element's
	-- current value (lazy - checked when the wrapper settles it, here at once since `s` is mounted). The
	-- same State twice in one call: with q.debug on the in-call duplicate check rejects it at the CRUD line
	-- before any mutation (values as given, no :Get()); with it off the second wrapper's settle meets the
	-- first one's claim -`Quad0156` (the state after that raise is observed, not a contract)
	-- Ref: 2026-10-06 Q170 round14
	local f = Instance.new("Frame")
	local st = q.Source(f)
	q.debug = true
	local errDupLine = (debug.info(1, "l") :: any) + 2
	local okDup, errDup = pcall(function()
		s:Splice(1, 0, st, st)
	end)
	q.debug = false
	assert(
		not okDup and string.find(tostring(errDup), "Quad0170", 1, true),
		"debug: same State twice rejected: " .. tostring(errDup)
	)
	mock.assertBlamesUser(errDup, "spec.slot.luau", "debug Quad0170 blames the CRUD line", errDupLine)
	assert(#s._elements == 3 and childCount(parent) == 3, "debug: nothing mutated")
	local sOff = Slot()
	dispatch.drive(Instance.new("Folder"), { sOff })
	local okOffDup, errOffDup = pcall(function()
		sOff:Splice(1, 0, st, st)
	end)
	assert(
		not okOffDup and string.find(tostring(errOffDup), "settled when its Slot mounts", 1, true),
		"debug off: the mount-time claim rejects it: " .. tostring(errOffDup)
	)
	local f2 = Instance.new("Frame")
	local st2 = q.Source(f2)
	local elsewhere = Slot()
	elsewhere:Add(st2)
	dispatch.drive(Instance.new("Folder"), { elsewhere })
	assert(f2.Parent ~= nil, "st2's value mounted elsewhere")
	local okEl, errEl = pcall(function()
		s:Add(st2)
	end)
	assert(
		not okEl and string.find(tostring(errEl), "Quad0156", 1, true),
		"Add(State) whose value is mounted elsewhere: rejected when the wrapper settles it: " .. tostring(errEl)
	)

	-- (c) nested Slot extracted, mutated while unmounted, re-added: Length and
	-- sibling offsets come from the CURRENT elements, not the old mount's N
	local p, child = Slot(), Slot()
	local pa, pc = Instance.new("Frame"), Instance.new("Frame")
	child:Add(Instance.new("Frame"))
	child:Add(Instance.new("Frame"))
	child:Add(Instance.new("Frame"))
	p:Add(pa)
	p:Add(child)
	p:Add(pc)
	local pp = Instance.new("Folder")
	dispatch.drive(pp, { p })
	assert(p.Length:Get() == 5, "5 leaves")
	assert(p:Extract(2) == child, "nested Slot extracted alive")
	child:Remove(3) -- while unmounted
	p:Add(child)
	assert(child.Length:Get() == 2, "child Length from current elements: " .. child.Length:Get())
	assert(p.Length:Get() == 4 and childCount(pp) == 4, "parent Length 4: " .. p.Length:Get())
	assert(child.Offset:Get() == 2, "re-added at the end → offset 2: " .. child.Offset:Get())

	-- (d) `Slot{bad}` blames the user's line, not the constructor's Add call
	local errLine = (debug.info(1, "l") :: any) + 2
	local _, err = pcall(function()
		return Slot({ 123 })
	end)
	mock.assertBlamesUser(err, "spec.slot.luau", "constructor element error blames the caller (H-238)", errLine)
	-- (e) The element-type gate raised by a direct CRUD call made
	-- INSIDE a reactive callback blames the CRUD line, not the `:Set` that ran
	-- the callback (nearest, like the sibling "appears twice" check) - the
	-- reconcile-depth path (`settle`) keeps outermost blame (the drive assertion above section 1)
	-- Ref: H-375
	local src = q.Source(0)
	local s2 = Slot({})
	local lineAdd = 0
	local okN, errN = pcall(function()
		-- the Observer's initial run happens under THIS call, not under a `:Set`
		local o = src:Observer(function()
			lineAdd = (debug.info(1, "l") :: number) + 1
			s2:Add(nil)
		end)
		o:Subscribe()
	end)
	assert(
		not okN and string.find(tostring(errN), "nil/None cannot be an element", 1, true) ~= nil,
		"gate fired: " .. tostring(errN)
	)
	assert(
		string.find(tostring(errN), `spec.slot.luau:{lineAdd}:`, 1, true) ~= nil,
		"nested direct CRUD blames its own line, not the Subscribe/Set that ran the callback: " .. tostring(errN)
	)
	print("PASS")
end

print()
print(
	"=== 22b. 4순회 H-386 — Slot(initial)의 컨테이너 모양 게이트: 잊은 {}·quad 값·해시 테이블이 요소 0개로 통과해 :List를 잠그던 것 ==="
)
do
	local frame = Instance.new("Frame")
	for label, bad in
		{
			bareElement = frame,
			slotValue = Slot(),
			tagValue = q.Tag("x"),
			source = q.Source(1),
			hash = { gamma = frame },
			str = "s",
			zeroKey = { [0] = frame },
			fracKey = { [1.5] = frame },
		} :: { [string]: any }
	do
		local errLine = (debug.info(1, "l") :: any) + 2
		local ok, err = pcall(function()
			return Slot(bad)
		end)
		assert(
			not ok and string.find(tostring(err), "initial elements must be", 1, true) ~= nil,
			label .. " rejected at construction: " .. tostring(err)
		)
		mock.assertBlamesUser(err, "spec.slot.luau", label .. " blame", errLine)
	end
	-- positive: a real array (and an empty one) - and a nil hole stays UB (ipairs stops), not an error
	assert(Slot({}):Get(1) == nil and Slot({ frame }):Get(1) == frame, "arrays still construct")
	local holed = Slot({ Instance.new("Frame"), nil, Instance.new("Frame") })
	assert(holed:Get(1) ~= nil and holed:Get(2) == nil, "nil hole: ipairs stops (slot-plan UB), no gate")
	print("PASS")
end

print()
print(
	"=== 23. 회신 반영 리뷰(H6-24) — 점유자 단위 dedup: 같은 Instance를 든 State 둘·raw+State, 마운트 전 aliasing, 미실체화 Extract(i,new)의 래퍼 반납 ==="
)
do
	-- The pre-pass has no occupant-level dedup (no scan of the
	-- existing elements, no `:Get()` of a State element) - lazy model. Two States over one instance
	-- are caught when the wrappers settle (mount, or at once on a mounted Slot) by `claimOwner`'s
	-- mount-time `Quad0156`; the state after that raise is observed, not a contract.
	-- Ref: 2026-10-06 Q170 H6-24 round14
	-- (a) on a mounted Slot: rejected inside the CRUD call (the wrapper settles at once)
	local s = Slot()
	s:Add(Instance.new("Frame"))
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s })
	local f = Instance.new("Frame")
	local okA1, errA1 = pcall(function()
		s:Splice(2, 0, q.Source(f), q.Source(f))
	end)
	assert(
		not okA1 and string.find(tostring(errA1), "Quad0156", 1, true),
		"two States over one instance rejected: " .. tostring(errA1)
	)
	assert(
		string.find(tostring(errA1), "two elements that became the same Instance", 1, true),
		"Quad0156 names the mount-time cause: " .. tostring(errA1)
	)
	local s2 = Slot()
	dispatch.drive(Instance.new("Folder"), { s2 })
	local f2 = Instance.new("Frame")
	local okA2, errA2 = pcall(function()
		s2:Splice(1, 0, f2, q.Source(f2))
	end)
	assert(
		not okA2 and string.find(tostring(errA2), "settled when its Slot mounts", 1, true),
		"raw + State over the same instance rejected: " .. tostring(errA2)
	)

	-- (b) aliasing States added BEFORE mount: the Adds pass (no :Get() - a lazy State element is not
	-- read at the CRUD line, debug or not), the mount raises `Quad0156` with the mount-time cause
	for _, dbg in { false, true } do
		q.debug = dbg
		local u = Slot()
		local g = Instance.new("Frame")
		u:Add(q.Source(g))
		u:Add(q.Source(g))
		q.debug = false
		local okB, errB = pcall(function()
			dispatch.drive(Instance.new("Folder"), { u })
		end)
		assert(
			not okB and string.find(tostring(errB), "settled when its Slot mounts", 1, true),
			"debug=" .. tostring(dbg) .. ": the mount rejects it: " .. tostring(errB)
		)
	end
	-- a lazy Compute element is not run by the CRUD line (the pre-pass reads no State value, debug or not -
	-- wrapElement runs no value-chain walk; the chain check runs when the Slot reads
	-- the value, at mount or a value change -`Slot/List.luau` `checkItemChains`)
	-- Ref: Q170 P3 round14
	local runs = 0
	local src = q.Source(1)
	local lazyEl = src:Compute(function(_v)
		runs += 1
		return Instance.new("Frame")
	end)
	local lazySlot = Slot()
	lazySlot:Add(lazyEl)
	assert(runs == 0, "Add(Compute) does not run the Compute fn before mount: " .. runs)

	-- (c) unmaterialized Extract(i, new) on a previously mounted nested Slot
	-- releases the outgoing sugar wrapper's claim
	local outer, p = Slot(), Slot()
	local x, h = Instance.new("Frame"), Instance.new("Frame")
	local st = q.Source(h)
	p:Add(x)
	p:Add(st)
	outer:Add(p)
	dispatch.drive(Instance.new("Folder"), { outer })
	assert(outer:Extract(1) == p and p._physicalTarget == nil, "p alive, unmaterialized")
	assert(p:Extract(2, Instance.new("Frame")) == st, "Extract(i, new) returns the State")
	q.dispose(h)
	assert(mock.isDestroyed(h), "the wrapper let go of h (dispose allowed)")
	print("PASS")
end

print(
	"=== 24. 회신 3차(2026-09-07) — Q9 (b) 마운트 대상이 quad 밖에서 Destroy된 Slot은 죽은 것(메시지가 그렇게 말한다), Q14 (a) destroySlotTree가 OwnsElements=false 자식의 소유권을 놓는다, G-11 List 인자 게이트 ==="
)
do
	-- Q9: zombie - the two messages name the cause
	local frame = mock.Instance.new("Frame")
	local s = q.Slot()
	s:Add(mock.Instance.new("Frame"))
	q.Dispatch.drive(frame, { s })
	frame:Destroy()
	local okD, errD = pcall(function()
		q.dispose(s)
	end)
	assert(
		not okD and string.find(tostring(errD), "destroyed outside quad", 1, true) ~= nil,
		"dispose names the destroyed-owner case: " .. tostring(errD)
	)
	local okA, errA = pcall(function()
		q.Slot():Add(s)
	end)
	assert(
		not okA and string.find(tostring(errA), "cannot be reused after its parent is destroyed", 1, true) ~= nil,
		"Add names the destroyed-owner case: " .. tostring(errA)
	)
	-- An OwnsElements=false child Slot survives its parent's destruction AND is free again
	-- Ref: Q14
	local parent = q.Slot()
	local child = q.Slot()
	child:List({ 1 }, function(_ctx)
		return mock.Instance.new("Frame")
	end, nil, { OwnsElements = false })
	parent:Add(child)
	local host = mock.Instance.new("Frame")
	local holder = q.Source(parent :: any)
	q.Dispatch.drive(host, { holder })
	holder:Set(nil) -- unmount (retract)
	q.dispose(parent) -- destroySlotTree(parent): child is OwnsElements=false -> unmount-only, must be released
	assert(not child._destroyed, "OwnsElements=false child survives (S-07 / slot-plan)")
	q.Slot():Add(child) -- used to raise "already mounted elsewhere" (dead elementOwner)
	-- List argument gates blame the caller, not Slot/List.luau
	-- Ref: G-11
	local errLLine = (debug.info(1, "l") :: any) + 2
	local okL, errL = pcall(function()
		q.Slot():List(nil :: any, function() end)
	end)
	assert(
		not okL and string.find(tostring(errL), "data must be a plain array", 1, true) ~= nil,
		"nil data: " .. tostring(errL)
	)
	mock.assertBlamesUser(errL, "spec.slot.luau", "List nil data blame", errLLine)
	local errFLine = (debug.info(1, "l") :: any) + 2
	local okF, errF = pcall(function()
		q.Slot():List({}, "x" :: any)
	end)
	assert(
		not okF and string.find(tostring(errF), "updateFn must be a function", 1, true) ~= nil,
		"non-function updateFn: " .. tostring(errF)
	)
	mock.assertBlamesUser(errF, "spec.slot.luau", "List updateFn blame", errFLine)
	-- The same gates on Single's updateFn, List's keyFn, and branded "data"
	-- Ref: H-446 round3
	local errSLine = (debug.info(1, "l") :: any) + 2
	local okS, errS = pcall(function()
		q.Slot():Single(nil, 42 :: any)
	end)
	assert(
		not okS and string.find(tostring(errS), "Slot:Single: updateFn must be a function", 1, true) ~= nil,
		"Single updateFn: " .. tostring(errS)
	)
	mock.assertBlamesUser(errS, "spec.slot.luau", "Single updateFn blame", errSLine)
	local okK, errK = pcall(function()
		q.Slot():List({}, function() end, "id" :: any)
	end)
	assert(
		not okK and string.find(tostring(errK), "keyFn must be a function", 1, true) ~= nil,
		"keyFn: " .. tostring(errK)
	)
	local okN, errN = pcall(function()
		q.Slot():List(q.None :: any, function() end)
	end)
	assert(
		not okN and string.find(tostring(errN), "plain array", 1, true) ~= nil,
		"None is not an array: " .. tostring(errN)
	)
	print("PASS")
end

print(
	"=== 25. Gemini 5차 G-16/G-20 — :Single의 None은 nil과 같다(Q30, H-467): KeyGone 언마운트; Slot:Get(nil)은 에러(Q32, H-468), 범위 밖은 여전히 nil ==="
)
do
	local src = q.Source(Instance.new("Frame"))
	local s = Slot()
	local gone = 0
	s:Single(src, function(ctx)
		local item = ctx.Item
		if item == q.KeyGone then
			gone += 1
			return nil
		end
		assert(item ~= q.None, "None must never reach updateFn as an item")
		return item
	end)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s })
	assert(childCount(parent) == 1, ":Single mounts")
	src:Set(q.None)
	assert(
		childCount(parent) == 0 and gone == 1,
		"None → empty + KeyGone once: " .. childCount(parent) .. "/" .. gone
	)
	src:Set(Instance.new("Frame"))
	assert(childCount(parent) == 1, "re-set after None mounts again")
	-- plain None at install
	local s2 = Slot()
	s2:Single(q.None)
	local p2 = Instance.new("Folder")
	dispatch.drive(p2, { s2 })
	assert(childCount(p2) == 0, "plain None installs empty")
	-- Get(nil) is an error, out-of-range still nil
	local s3 = Slot({ Instance.new("Frame") })
	local errLine = (debug.info(1, "l") :: any) + 2
	local ok, err = pcall(function()
		return s3:Get(nil)
	end)
	assert(
		not ok and string.find(tostring(err), "Slot:Get: index must be a number (got nil)", 1, true) ~= nil,
		"Get(nil) errors: " .. tostring(err)
	)
	mock.assertBlamesUser(err, "spec.slot.luau", "Get(nil) blame", errLine)
	assert(s3:Get(2) == nil, "out-of-range stays nil (SlotItem<T>?)")
	print("PASS")
end

print()
print(
	"=== 26. 자문 RFC(2026-09-08) — Clear/ExtractAll은 배치 한 번의 recompute(H-479), IndexOf는 역맵 경유·State 요소는 언랩 폴백(H-481), List의 KeyGone 사이클(H-480 clone 제거, 2026-10-02 사이클 끝 교체로 되돌림) ==="
)
do
	local s = Slot()
	local a, b, c = Instance.new("Frame"), Instance.new("Frame"), Instance.new("Frame")
	local inner = Slot({ Instance.new("Frame"), Instance.new("Frame") })
	s:Add(a)
	s:Add(inner)
	s:Add(b)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s })
	assert(childCount(parent) == 4, "4 leaves mounted: " .. childCount(parent))
	assert(s:IndexOf(inner) == 2 and s:IndexOf(b) == 3, "IndexOf answers the current positions")
	local map = q.Bookkeeping.getBookkeeping(s).indexOfElement
	assert(
		map[inner] == 2 and map[b] == 3,
		"the reverse map itself holds them (the O(1) path is real, not the scan fallback)"
	)
	local st = q.Source(c)
	s:Add(st)
	assert(s:IndexOf(st) == 4, "a State element is found by unwrapping its sugar wrapper")
	assert(s:IndexOf(c) == nil, "the State's VALUE is not a member")
	assert(s:IndexOf(Instance.new("Frame")) == nil, "non-member → nil")

	-- ExtractAll: one recompute for the whole batch - Length lands on 0 in ONE emit
	local emits = 0
	s.Length
		:Observer(function()
			emits += 1
		end)
		:Subscribe() -- runs at create + Subscribe; count from here
	emits = 0
	local out = s:ExtractAll()
	assert(
		#out == 4 and out[1] == a and out[2] == inner and out[3] == b and out[4] == st,
		"order preserved; the State element comes back as the State"
	)
	assert(emits == 1, "exactly one Length emit for ExtractAll: " .. emits)
	assert(childCount(parent) == 0 and s.Length:Get() == 0 and #s._elements == 0, "everything extracted")
	assert(a.Parent == nil and not mock.isDestroyed(a) and not inner._destroyed, "extracted alive, not destroyed")
	local again = Slot()
	again:Add(a)
	again:Add(inner)
	local parent2 = Instance.new("Folder")
	dispatch.drive(parent2, { again })
	assert(childCount(parent2) == 3, "extracted elements are reusable elsewhere: " .. childCount(parent2))

	-- Clear: same batch, destroys
	local s2 = Slot()
	local x, y = Instance.new("Frame"), Instance.new("Frame")
	local inner2 = Slot({ Instance.new("Frame") })
	s2:Add(x)
	s2:Add(inner2)
	s2:Add(y)
	local parent3 = Instance.new("Folder")
	dispatch.drive(parent3, { s2 })
	local emits2 = 0
	s2.Length
		:Observer(function()
			emits2 += 1
		end)
		:Subscribe()
	emits2 = 0
	s2:Clear()
	assert(emits2 == 1, "exactly one Length emit for Clear: " .. emits2)
	assert(
		childCount(parent3) == 0 and mock.isDestroyed(x) and mock.isDestroyed(y) and inner2._destroyed,
		"Clear destroys elements and nested Slots"
	)
	s2:Clear() -- empty: no-op, no error
	assert(s2.Length:Get() == 0 and emits2 == 1, "Clear on an empty Slot is a no-op")

	-- pre-materialization forms (no batch gate - no bookkeeping yet)
	local s3 = Slot({ Instance.new("Frame"), Instance.new("Frame") })
	local out3 = s3:ExtractAll()
	assert(#out3 == 2 and #s3._elements == 0, "unmaterialized ExtractAll")
	local s4 = Slot({ Instance.new("Frame") })
	s4:Clear()
	assert(#s4._elements == 0 and out3[1].Parent == nil, "unmaterialized Clear")

	-- :List KeyGone across cycles works with the cycle-end `prevKeys = seen` swap:
	-- a key gone in cycle 2 is asked once, and not again in cycle 3
	-- Ref: 2026-10-02 H-480
	local data = q.Source({ { id = "a" }, { id = "b" } })
	local gone = {}
	local ls = Slot()
	ls:List(data, function(ctx)
		local item, prev = ctx.Item, ctx.Prev
		if item == q.KeyGone then
			gone[#gone + 1] = prev.Name
			return nil
		end
		if prev then
			return prev
		end
		local f = Instance.new("Frame")
		f.Name = item.id
		return f
	end, function(item)
		return item.id
	end)
	local parent4 = Instance.new("Folder")
	dispatch.drive(parent4, { ls })
	data:Set({ { id = "b" } })
	assert(#gone == 1 and gone[1] == "a" and childCount(parent4) == 1, "a asked once on KeyGone")
	data:Set({ { id = "b" }, { id = "c" } })
	assert(#gone == 1, "a is not asked again in the next cycle")
	data:Set({})
	assert(#gone == 3 and childCount(parent4) == 0, "b and c gone: " .. #gone)
	print("PASS")
end

print()
print()
print(
	"=== 27. 2026-09-08 2차 감사 H-500 — 자기 자신·조상을 요소로 넣는 순환은 q.debug일 때 선행 검증이 거부(2026-10-01 debug 층으로; 꺼져 있으면 다음 CRUD에서 스택오버플로/내부 불변식 에러) ==="
)
do
	-- A debug-layer check: the owner-chain walk runs only with q.debug on
	-- Ref: 2026-10-01
	local qOff = mock.newQuad()
	local sOff = qOff.Slot()
	local okOff, errOff = pcall(function()
		return sOff:Add(sOff)
	end)
	assert(okOff, "debug off: no walk, nothing stops the cycle at the Add line: " .. tostring(errOff))
	local aOff, bOff = qOff.Slot(), qOff.Slot()
	aOff:Add(bOff)
	assert(
		pcall(function()
			return bOff:Add(aOff)
		end),
		"debug off: the ancestor case is not walked either"
	)
	-- (those trees are now looped - further CRUD on them is the documented failure mode; left to GC)
	local q2 = mock.newQuad()
	q2.debug = true
	local s = q2.Slot()
	local errLine = (debug.info(1, "l") :: any) + 2
	local ok, err = pcall(function()
		return s:Add(s)
	end)
	assert(
		not ok
			and string.find(
					tostring(err),
					"Slot:Add: cannot add a Slot to itself or to one of its own descendants",
					1,
					true
				)
				~= nil,
		"self: " .. tostring(err)
	)
	mock.assertBlamesUser(err, "spec.slot.luau", "cycle gate", errLine)
	assert(s.Length:Get() == 0 and s:IndexOf(s) == nil, "nothing was added")
	local a, b, c = q2.Slot(), q2.Slot(), q2.Slot()
	a:Add(b)
	b:Add(c)
	local ok2, err2 = pcall(function()
		return c:Add(a)
	end) -- a is c's grandparent
	assert(not ok2 and string.find(tostring(err2), "cycle", 1, true) ~= nil, "ancestor: " .. tostring(err2))
	local ok3, err3 = pcall(function()
		return b:Splice(1, 0, a)
	end) -- Splice path shares the pre-pass
	assert(
		not ok3 and string.find(tostring(err3), "Slot:Splice: cannot add a Slot", 1, true) ~= nil,
		"splice: " .. tostring(err3)
	)
	-- a sibling (not on the owner chain) is still fine, and so is a fresh Slot
	local d = q2.Slot()
	c:Add(d)
	assert(a.Length:Get() == 0 and c:IndexOf(d) == 1, "legal nesting untouched")
	-- The pre-pass is wrapElement only; with debug on its cycle walk (checkBatchDebug) runs
	-- before rawAdd's claimOwner, so here the cycle is what rejects (the "already owned" claim would come after)
	-- Ref: Q170 round14
	local ok4 = pcall(function()
		return d:Add(c)
	end) -- c is d's parent AND already owned by b
	assert(not ok4, "parent rejected (debug cycle walk in the pre-pass, before the raw claim)")
	print("PASS")
end

print()
print(
	"=== 28. 2026-09-08 round8 H-505/H-506 — Move 뒤 역맵은 회전 구간만 다시 쓰고도 정확, 생성자는 배치 선행 패스 한 번(Slot{ a, a } 거부 유지) ==="
)
do
	local q2 = mock.newQuad()
	local s = q2.Slot()
	local f = {}
	for i = 1, 8 do
		f[i] = mock.Instance.new("Frame")
		s:Add(f[i])
	end
	local function check(label: string)
		for i = 1, 8 do
			local e = s:Get(i)
			assert(s:IndexOf(e) == i, `{label}: IndexOf(e{i}) == {i} (got {tostring(s:IndexOf(e))})`)
		end
	end
	s:Move(2, 6)
	check("move up")
	s:Move(7, 1)
	check("move down")
	s:Move(4, 4)
	check("no-op move")
	s:Move(1, 8)
	check("front to back")
	s:Swap(3, 5)
	check("swap")
	-- mounted + nested: the consumer that could go wrong is gatedRecompute's
	-- `indexOfElement[element]` - a one-off there silently miscomputes offsets. Six child
	-- Slots of lengths 1..6 under a mounted root; permute and check every child's Offset
	-- against a prefix sum, plus the root Length.
	-- Ref: O-7 round8
	local root = q2.Slot()
	local kids = {}
	for i = 1, 6 do
		local c = q2.Slot()
		for _ = 1, i do
			c:Add(mock.Instance.new("Frame"))
		end
		kids[i] = c
		root:Add(c)
	end
	local parent = mock.Instance.new("Folder")
	q2.Dispatch.drive(parent, { root })
	local function checkLayout(label: string)
		local sum = 0
		for i = 1, 6 do
			local c = root:Get(i)
			assert(root:IndexOf(c) == i, `{label}: IndexOf child {i}`)
			assert(c.Offset:Get() == sum, `{label}: child {i} offset {c.Offset:Get()} ~= {sum}`)
			sum += c.Length:Get()
		end
		assert(root.Length:Get() == sum, `{label}: root Length {root.Length:Get()} ~= {sum}`)
		assert(#parent:GetChildren() == sum, `{label}: physical children`)
	end
	checkLayout("mounted steady")
	root:Move(1, 6)
	checkLayout("mounted move down")
	root:Move(5, 2)
	checkLayout("mounted move up")
	root:Swap(1, 6)
	checkLayout("mounted swap")
	root:Get(3):Add(mock.Instance.new("Frame"))
	checkLayout("nested add after permutation") -- gatedRecompute via indexOfElement
	-- `Slot{ a, a }`: debug off -> the second rawAdd's claimOwner (`Quad0170`,
	-- the same raise as `Add(a); Add(a)`); debug on -> the in-call duplicate check (`Quad0170`). Both blame the user
	-- Ref: 2026-10-06 Q170 round14
	local a = mock.Instance.new("Frame")
	local errLine = (debug.info(1, "l") :: any) + 2
	local ok, err = pcall(function()
		return q2.Slot({ a, a })
	end)
	assert(
		not ok and string.find(tostring(err), "Quad0170 Slot: this element is already in this Slot", 1, true) ~= nil,
		"constructor duplicate caught by claimOwner: " .. tostring(err)
	)
	mock.assertBlamesUser(err, "spec.slot.luau", "constructor claimOwner blame", errLine)
	local okSame, errSame = pcall(function()
		local s3 = q2.Slot()
		local a3 = mock.Instance.new("Frame")
		s3:Add(a3)
		s3:Add(a3)
	end)
	assert(
		not okSame and string.find(tostring(errSame), "Quad0170", 1, true) ~= nil,
		"Add(a); Add(a) is the same raise: " .. tostring(errSame)
	)
	q2.debug = true
	local a2 = mock.Instance.new("Frame")
	local errDbgLine = (debug.info(1, "l") :: any) + 2
	local okDbg, errDbg = pcall(function()
		return q2.Slot({ a2, a2 })
	end)
	q2.debug = false
	assert(
		not okDbg and string.find(tostring(errDbg), "Quad0170 Slot: the same element appears twice", 1, true) ~= nil,
		"debug: in-call duplicate check: " .. tostring(errDbg)
	)
	mock.assertBlamesUser(errDbg, "spec.slot.luau", "constructor pre-pass blame (debug)", errDbgLine)
	local big = {}
	for i = 1, 300 do
		big[i] = mock.Instance.new("Frame")
	end
	local s2 = q2.Slot(big)
	assert(s2:IndexOf(big[300]) == 300 and s2:IndexOf(big[1]) == 1, "batch constructor: all 300 in, indexed")
	print("PASS")
end

print()
print("=== 29. 미claim 요소 거부 — isClaimed 게이트(2026-09-16 사용자 결정, question.md §2) ===")
do
	-- The mock's own notion -`Instance.foreign` is not claimed, `Instance.new` is (no override needed)
	-- Ref: Q64 round11
	local q3 = mock.newQuad()
	local foreign, owned = mock.Instance.foreign("Frame"), mock.Instance.new("Frame")
	local s = q3.Slot()
	local errLine = (debug.info(1, "l") :: any) + 2
	local ok, err = pcall(function()
		return s:Add(foreign)
	end)
	assert(
		not ok and string.find(tostring(err), "Slot: this element is not claimed by quad", 1, true) ~= nil,
		"unclaimed element rejected: " .. tostring(err)
	)
	mock.assertBlamesUser(err, "spec.slot.luau", "isClaimed gate blames the Add line", errLine)
	assert(s.Length:Get() == 0, "nothing entered")
	assert(s:Add(owned) == 1, "claimed element accepted")
	local owned2 = mock.Instance.new("Frame")
	local ok2, err2 = pcall(function()
		return q3.Slot({ owned2, foreign })
	end)
	assert(
		not ok2 and string.find(tostring(err2), "not claimed", 1, true) ~= nil,
		"constructor pre-pass hits the same gate: " .. tostring(err2)
	)
	local ok3, err3 = pcall(function()
		return s:Splice(2, 0, foreign)
	end)
	assert(
		not ok3 and string.find(tostring(err3), "not claimed", 1, true) ~= nil,
		"Splice hits the same gate: " .. tostring(err3)
	)
	-- A State whose current value is unclaimed: checked when the wrapper
	-- settles it (lazy - the pre-pass does not `:Get()`); unmounted, the Add passes and the
	-- mount raises with the same message form as the raw path
	-- Ref: 2026-10-06 2026-09-16 Q170 round14
	local u = q3.Slot()
	u:Add(q3.Source(foreign))
	local ok4, err4 = pcall(function()
		q3.Dispatch.drive(mock.Instance.new("Frame"), { u })
	end)
	assert(
		not ok4 and string.find(tostring(err4), "Slot: this element is not claimed", 1, true) ~= nil,
		"State-wrapped unclaimed occupant rejected at mount (one message form): " .. tostring(err4)
	)
	print("PASS")
end

print()
print(
	"=== 30. State 요소의 현재값은 래퍼가 정착시킬 때 검사(round14 Q170 최종 — 2026-09-16 hunt A pre-pass 되돌림): 마운트된 Slot은 그 CRUD 호출 안에서, 마운트 전은 마운트 때 ==="
)
do
	local q4 = mock.newQuad()
	local host = mock.Instance.new("Frame")
	-- mounted: the wrapper settles at once, so the CRUD call raises (outermost - reconcile depth); the state
	-- after the raise is observed, not a contract (not asserted)
	local s = q4.Slot({ mock.Instance.new("Frame") })
	q4.Dispatch.drive(host, { s })
	local ok, err = pcall(function()
		return s:Add(q4.Source(42 :: any))
	end)
	assert(
		not ok and string.find(tostring(err), "Slot: this backend cannot mount this value", 1, true) ~= nil,
		"State holding a non-element rejected when settled (same message as the raw path): " .. tostring(err)
	)
	local s1 = q4.Slot()
	q4.Dispatch.drive(mock.Instance.new("Frame"), { s1 })
	local ok2, err2 = pcall(function()
		return s1:Add(q4.Source(q4.Ref(nil) :: any))
	end)
	assert(
		not ok2 and string.find(tostring(err2), "handler-layer values", 1, true) ~= nil,
		"handler-layer occupant rejected: " .. tostring(err2)
	)
	-- None in a State is the absent element - accepted like nil
	-- Ref: H-467 Q30
	local s2 = q4.Slot({ mock.Instance.new("Frame") })
	q4.Dispatch.drive(mock.Instance.new("Frame"), { s2 })
	assert(
		s2:Add(q4.Source(q4.None :: any)) == 2 and s2.Length:Get() == 1,
		"State<None> is an empty position, not an error"
	)
	-- unmounted: the Add passes (no :Get() at the CRUD line), the mount raises
	local u = q4.Slot()
	u:Add(q4.Source(42 :: any))
	local ok3, err3 = pcall(function()
		q4.Dispatch.drive(mock.Instance.new("Frame"), { u })
	end)
	assert(
		not ok3 and string.find(tostring(err3), "cannot mount this value", 1, true) ~= nil,
		"unmounted: rejected at mount: " .. tostring(err3)
	)
	-- a destroyed Slot inside a State: the wrapper's settle rejects it (Quad0140, the raw-Slot message)
	local victim = q4.Slot()
	local holder = q4.Slot({ victim })
	holder:Remove(1) -- destroys victim as an element
	local s5 = q4.Slot()
	q4.Dispatch.drive(mock.Instance.new("Frame"), { s5 })
	local ok5, err5 = pcall(function()
		return s5:Add(q4.Source(victim :: any))
	end)
	assert(
		not ok5 and string.find(tostring(err5), "Quad0140 Slot: destroyed Slot cannot be an element", 1, true) ~= nil,
		"destroyed Slot occupant rejected: " .. tostring(err5)
	)
	print("PASS")
end

print()
print(
	"=== 31. keyFn NaN은 nil과 같은 도메인 에러(hunt A); 같은 Slot의 요소를 되넣으면 '이미 이 Slot에 있다'(Move/Swap 안내) ==="
)
do
	local q5 = mock.newQuad()
	local host = mock.Instance.new("Frame")
	local data = q5.Source({ { id = 0 / 0 } })
	local l = q5.Slot()
	l:List(data, function(ctx)
		return mock.Instance.new("Frame")
	end, function(item)
		return item.id
	end)
	local ok, err = pcall(function()
		q5.Dispatch.drive(host, { l })
	end)
	assert(
		not ok and string.find(tostring(err), "keyFn returned NaN for item #1", 1, true) ~= nil,
		"NaN key domain error: " .. tostring(err)
	)
	local a, b = mock.Instance.new("Frame"), mock.Instance.new("Frame")
	local s = q5.Slot({ a, b })
	-- No pre-pass scan of the held elements: a Splice that puts back what
	-- it removes in the same call goes through (the removed span is released first - Extract + Add)
	-- Ref: 2026-10-06 Q170 round14
	local removed = s:Splice(1, 2, b, a)
	assert(
		removed[1] == a and removed[2] == b and s:Get(1) == b and s:Get(2) == a,
		"Splice re-adding its own removed span reorders"
	)
	-- re-adding an element this Slot still holds: claimOwner's owner == self arm names the real reason
	local err3Line = (debug.info(1, "l") :: any) + 2
	local ok3, err3 = pcall(function()
		return s:Replace(1, s:Get(1))
	end)
	assert(
		not ok3
			and string.find(
					tostring(err3),
					"Quad0170 Slot: this element is already in this Slot (a second mount) - reorder with Move/Swap",
					1,
					true
				)
				~= nil,
		"Replace with the same element: " .. tostring(err3)
	)
	mock.assertBlamesUser(err3, "spec.slot.luau", "Quad0170 blames the CRUD line", err3Line)
	assert(
		s:Get(1) == b and not mock.isDestroyed(b),
		"claimOwner runs before the old element is released — Replace left it alone"
	)
	local ok3b, err3b = pcall(function()
		return s:Add(a)
	end)
	assert(
		not ok3b and string.find(tostring(err3b), "Quad0170", 1, true) ~= nil,
		"Add of a held element: " .. tostring(err3b)
	)
	-- a batch duplicate: the same number either way - debug on before any mutation, off at the second claim
	local c = mock.Instance.new("Frame")
	q5.debug = true
	local ok4, err4 = pcall(function()
		return s:Splice(3, 0, c, c)
	end)
	q5.debug = false
	assert(
		not ok4 and string.find(tostring(err4), "Quad0170 Slot:Splice: the same element appears twice", 1, true) ~= nil,
		"debug: a real batch duplicate keeps its message: " .. tostring(err4)
	)
	assert(#s._elements == 2, "debug: nothing mutated")
	local ok5, err5 = pcall(function()
		return s:Splice(3, 0, c, c)
	end)
	assert(
		not ok5 and string.find(tostring(err5), "Quad0170 Slot: this element is already in this Slot", 1, true) ~= nil,
		"debug off: the second claim raises: " .. tostring(err5)
	)
	print("PASS")
end

print()
print(
	"=== 32. round10 Q52 (a) (2026-09-17) — 마운트 walk 중인 조상 Slot의 CRUD는 즉시 error(사용자 줄 blame); 정상 사용(자기 자식 Slot 구성·마운트 뒤 Observer CRUD·형제 CRUD)은 그대로 ==="
)
do
	local q6 = mock.newQuad()
	-- (1) a nested :List's first updateFn adds to the outer Slot
	-- Ref: round10 repro
	local host = mock.Instance.new("Frame")
	local outer = q6.Slot()
	local inner = q6.Slot()
	local data = q6.Source({ 1 })
	local errLine = 0
	inner:List(data, function(ctx)
		errLine = (debug.info(1, "l") :: any) + 1
		outer:Add(mock.Instance.new("Frame"), 1)
		return mock.Instance.new("Frame")
	end, function(item)
		return item
	end)
	outer:Add(inner)
	local ok, err = pcall(function()
		q6.Dispatch.drive(host, { outer })
	end)
	assert(
		not ok and string.find(tostring(err), "Slot: cannot mutate a Slot while it is being mounted", 1, true) ~= nil,
		"ancestor CRUD mid-mount is the Q52 error: " .. tostring(err)
	)
	mock.assertBlamesUser(err, "spec.slot.luau", "blames the updateFn's Add line", errLine)
	-- (2) installing :List on a mounting ancestor is the same error
	local host2 = mock.Instance.new("Frame")
	local outer2 = q6.Slot()
	local inner2 = q6.Slot()
	inner2:List(q6.Source({ 1 }), function(ctx)
		outer2:List(q6.Source({}), function()
			return nil
		end, function(i)
			return i
		end)
		return mock.Instance.new("Frame")
	end, function(item)
		return item
	end)
	outer2:Add(inner2)
	local ok2, err2 = pcall(function()
		q6.Dispatch.drive(host2, { outer2 })
	end)
	assert(
		not ok2 and string.find(tostring(err2), "while it is being mounted", 1, true) ~= nil,
		"install mid-mount: " .. tostring(err2)
	)
	-- (3) normal use: an updateFn that BUILDS its own child Slot (not on the walk) and CRUDs it,
	-- a sibling Slot already mounted, and an Observer CRUD after the mount - all fine
	local host3 = mock.Instance.new("Frame")
	local sibling = q6.Slot({ mock.Instance.new("Frame") })
	local root = q6.Slot()
	local list = q6.Slot()
	local items = q6.Source({ 1, 2 })
	list:List(items, function(ctx)
		local child = q6.Slot()
		child:Add(mock.Instance.new("Frame"))
		child:Add(mock.Instance.new("Frame"), 1)
		sibling:Add(mock.Instance.new("Frame")) -- sibling on another branch, already materialized
		return child
	end, function(item)
		return item
	end)
	root:Add(list)
	q6.Dispatch.drive(host3, { sibling, root })
	assert(
		sibling.Length:Get() == 3 and root.Length:Get() == 4,
		`mounted through normal use (sibling {sibling.Length:Get()}, root {root.Length:Get()})`
	)
	items:Set({ 1, 2, 3 })
	assert(root.Length:Get() == 6, "reconciliation after mount still works")
	root:Add(mock.Instance.new("Frame"), 1) -- CRUD after the mount, outside any walk
	assert(root.Length:Get() == 7, "post-mount CRUD on the mounted ancestor is allowed")
	assert(not root._materializing and not list._materializing, "flags are down after the walk")
	-- (4) the same mistake at RUNTIME (checkpoint code-review): a :List child added to an already
	-- mounted parent runs its first updateFn inside the parent's raw mutation window - same error
	local host4 = mock.Instance.new("Frame")
	local p4 = q6.Slot({ mock.Instance.new("Frame") })
	q6.Dispatch.drive(host4, { p4 })
	local child4 = q6.Slot()
	child4:List(q6.Source({ 1 }), function(ctx)
		p4:Add(mock.Instance.new("Frame"), 1)
		return mock.Instance.new("Frame")
	end, function(item)
		return item
	end)
	local ok4, err4 = pcall(function()
		return p4:Add(child4)
	end)
	assert(
		not ok4 and string.find(tostring(err4), "while it is being mounted", 1, true) ~= nil,
		"runtime Add of a :List that CRUDs its new parent: " .. tostring(err4)
	)
	-- (the raise unwound before the window's restore - the flag stays up on p4, as any throw mid-mount does)
	print("PASS")
end

print()
print(
	"=== 33. round11 H-571 (2026-09-17) — :List data가 배열이 아니면(딕셔너리·해시 키 혼입) 조용히 비우지 않고 거부; updateFn이 q.KeyGone을 돌려주면 안내 에러 ==="
)
do
	local data = q.Source({ { id = "a" }, { id = "b" } })
	local s = Slot()
	s:List(data, function(ctx)
		if ctx.Item == q.KeyGone then
			return nil
		end
		if ctx.Prev then
			return ctx.Prev
		end
		return Instance.new("Frame")
	end, function(item)
		return item.id
	end)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s })
	assert(s.Length:Get() == 2)
	local ok, err = pcall(function()
		data:Set({ a = { id = "a" }, b = { id = "b" } } :: any) -- an id-keyed map, not an array
	end)
	assert(
		not ok and string.find(tostring(err), 'Slot:List: data must be a plain array - key "', 1, true) ~= nil,
		tostring(err)
	)
	assert(s.Length:Get() == 2 and childCount(parent) == 2, "nothing was destroyed by the rejected data")
	-- An array WITH an extra non-array key is caught only by the full key pass,
	-- which is debug-only (every reconcile pays the O(1) "empty array part + a non-array key" check above)
	-- Ref: 2026-10-01
	data:Set({ { id = "a" }, extra = 1 } :: any)
	assert(s.Length:Get() == 1, "debug off: the extra key is ignored, the array part reconciles")
	data:Set({ { id = "a" }, { id = "b" } })
	q.debug = true
	local err2Line = 0
	local ok2, err2 = pcall(function()
		err2Line = (debug.info(1, "l") :: any) + 1
		data:Set({ { id = "a" }, extra = 1 } :: any)
	end)
	q.debug = false
	assert(
		not ok2 and string.find(tostring(err2), 'key "extra" is not an array position', 1, true) ~= nil,
		tostring(err2)
	)
	mock.assertBlamesUser(err2, "spec.slot.luau", "debug Quad0143 blame", err2Line)
	-- updateFn returning the input marker
	local data2 = q.Source({ { id = "x" } })
	local s2 = Slot()
	local ok3, err3 = pcall(function()
		s2:List(data2, function(ctx)
			return q.KeyGone :: any
		end, function(item)
			return item.id
		end)
		dispatch.drive(Instance.new("Folder"), { s2 })
	end)
	assert(
		not ok3 and string.find(tostring(err3), "Slot:List: updateFn returned q.KeyGone", 1, true) ~= nil,
		tostring(err3)
	)
	print("PASS")
end

print()
print(
	"=== 38. round11 Q61 (2026-09-18) — OwnsElements=false Slot을 dispose하거나 소유하는 부모가 Remove하면 자기 원소의 소유권을 놓고 비운다(원소는 자유, Slot은 빈 채 재사용 가능); Extract 경로는 원소째 옮겨간다 ==="
)
do
	-- (1) q.dispose(slot): elements released, Slot empty + reusable, remount reconciles from scratch
	local made = 0
	local frames: { any } = {}
	local data = q.Source({ { id = "a" }, { id = "b" } })
	local s = Slot()
	s:List(data, function(ctx)
		local item, prev = ctx.Item, ctx.Prev
		if item == q.KeyGone then
			return nil
		end
		if prev then
			return prev
		end
		made += 1
		local f = Instance.new("Frame")
		f.Name = item.id
		table.insert(frames, f)
		return f
	end, function(item)
		return item.id
	end, { OwnsElements = false })
	local host = Instance.new("Folder")
	local holder = q.Source(s :: any)
	dispatch.drive(host, { holder })
	assert(made == 2 and frames[1].Parent == host and frames[2].Parent == host, "mounted two user frames")
	holder:Set(nil) -- unmount (portal retract) - elements stay the Slot's
	assert(frames[1].Parent == nil and not pcall(function()
		q.dispose(frames[1])
	end), "after unmount the Slot still owns its elements")
	q.dispose(s)
	assert(not s._destroyed, "OwnsElements=false Slot survives dispose (reusable)")
	assert(
		#s._elements == 0,
		"…but it is EMPTY now (Length stays stale while unmounted — existing behaviour): " .. tostring(#s._elements)
	)
	assert(not mock.isDestroyed(frames[1]) and not mock.isDestroyed(frames[2]), "elements are not destroyed")
	local reuse = Slot()
	reuse:Add(frames[1]) -- used to raise "already mounted elsewhere"
	q.dispose(frames[2]) -- used to raise "still held by a Slot"
	assert(mock.isDestroyed(frames[2]), "released element can be disposed")
	-- the disposed Slot remounts and reconciles from scratch (fresh closure state, Prev = nil)
	local host2 = Instance.new("Folder")
	dispatch.drive(host2, { s })
	assert(made == 4 and #s._elements == 2 and childCount(host2) == 2, "remount rebuilt both keys anew: made=" .. made)
	assert(frames[1].Parent ~= host2, "the element that moved to another Slot was not re-seated here")

	-- (2) an OWNING parent's Remove of an OwnsElements=false child Slot releases the child's elements too
	local parent = Slot()
	local child = Slot()
	local c1 = Instance.new("Frame")
	child:List({ 1 }, function(ctx)
		if ctx.Item == q.KeyGone then
			return nil
		end
		return ctx.Prev or c1
	end, nil, { OwnsElements = false })
	parent:Add(child)
	dispatch.drive(Instance.new("Folder"), { parent })
	assert(c1.Parent ~= nil, "child element mounted through the parent")
	parent:Remove(1) -- parent owns child -> destroySlotTree(child) -> unmount-only branch
	assert(
		not child._destroyed and #child._elements == 0 and not mock.isDestroyed(c1) and c1.Parent == nil,
		"child survives empty, element alive and unseated"
	)
	Slot():Add(c1) -- free again

	-- (3) Extract is NOT a destroy: the child leaves WITH its elements and can be re-added elsewhere
	local parent2 = Slot()
	local child2 = Slot()
	local c2 = Instance.new("Frame")
	child2:List({ 1 }, function(ctx)
		if ctx.Item == q.KeyGone then
			return nil
		end
		return ctx.Prev or c2
	end, nil, { OwnsElements = false })
	parent2:Add(child2)
	dispatch.drive(Instance.new("Folder"), { parent2 })
	local extracted = parent2:Extract(1)
	assert(
		extracted == child2 and #child2._elements == 1 and child2._elements[1] == c2,
		"Extract keeps the child's elements"
	)
	local elsewhere = Slot()
	elsewhere:Add(child2)
	local host3 = Instance.new("Folder")
	dispatch.drive(host3, { elsewhere })
	assert(c2.Parent == host3, "moved with its element intact")

	-- (4) code-review: an element that is a sugar WRAPPER (updateFn returned a State) - the wrapper is
	-- released from the list AND lets go of its inner Instance (else "already mounted" until GC)
	local inner = Instance.new("TextLabel")
	local st = q.Source(inner :: any)
	local wl = Slot()
	wl:List({ 1 }, function(ctx)
		if ctx.Item == q.KeyGone then
			return nil
		end
		return ctx.Prev or st
	end, nil, { OwnsElements = false })
	local wp = Slot({ wl })
	dispatch.drive(Instance.new("Folder"), { wp })
	assert(inner.Parent ~= nil, "inner mounted through the wrapper")
	wp:Clear() -- owning parent destroys wl -> non-owning branch -> wrapper released -> inner released
	assert(inner.Parent == nil and not mock.isDestroyed(inner), "inner unseated, alive")
	Slot():Add(inner) -- used to raise "already mounted"
	print("PASS")
end

print(
	"=== round13 Q134 ③④ (2026-09-30) — OwnsElements는 불리언만, 데이터 항목 자체가 q.KeyGone이면 거부 ==="
)
do
	for _, bad in { "false", 0 } :: { any } do
		local errOLine = 0
		local okO, errO = pcall(function()
			errOLine = (debug.info(1, "l") :: any) + 1
			Slot():List(q.Source({}), function(ctx)
				return nil
			end, nil, { OwnsElements = bad })
		end)
		assert(
			not okO and string.find(tostring(errO), "Quad0259", 1, true) ~= nil,
			"non-boolean OwnsElements rejected: " .. tostring(errO)
		)
		mock.assertBlamesUser(errO, "spec.slot.luau", "Quad0259 blame", errOLine)
		-- `:Single` gates at its own entry - names Slot:Single, blames this line
		-- Ref: 2026-09-30 code review
		local errSLine = 0
		local okS, errS = pcall(function()
			errSLine = (debug.info(1, "l") :: any) + 1
			Slot():Single(q.Source(1), nil, { OwnsElements = bad })
		end)
		assert(
			not okS and string.find(tostring(errS), "Quad0259 Slot:Single:", 1, true) ~= nil,
			":Single names itself: " .. tostring(errS)
		)
		mock.assertBlamesUser(errS, "spec.slot.luau", "Quad0259 :Single blame", errSLine)
	end
	Slot():List(q.Source({}), function(ctx)
		return nil
	end, nil, { OwnsElements = false }) -- booleans pass
	local s = Slot()
	s:List(q.Source({ 1, q.KeyGone }), function(ctx)
		if ctx.Item == q.KeyGone then
			return nil
		end
		return Instance.new("Frame")
	end)
	local okK, errK = pcall(function()
		dispatch.drive(Instance.new("Folder"), { s })
	end)
	assert(
		not okK
			and string.find(tostring(errK), "Quad0260", 1, true) ~= nil
			and string.find(tostring(errK), "item #2", 1, true) ~= nil,
		"a KeyGone data item is refused, not silently dropped: " .. tostring(errK)
	)
	print("PASS")
end

print()
print(
	"=== round13 3′ Q73 (a) (2026-09-30; 2026-10-01 — 설치 루프 없이 먼저 합류 + 보류 + 부기 되감기로, 정의된 Slot 고리) — 설치 발화 창 유실 없음: 길이 Observer의 설치 발화 도중 형제 Offset Observer가 새 서브트리를 CRUD해도 형제 Offset이 stale로 남지 않는다 ==="
)
do
	local function F(n)
		local f = Instance.new("Frame")
		f.Name = n
		return f
	end
	local function leaves(s, out)
		out = out or {}
		for _, e in ipairs(s._elements) do
			if q.isSlot(e) then
				leaves(e, out)
			else
				table.insert(out, e)
			end
		end
		return out
	end
	-- (1) nested runtime Add: S1:Add(S12), S12 = Slot{ S14, f36 }, sibling R2 = Slot{ S22, f58 };
	-- S22.Offset's Observer adds to S14 inside the install fire of S12's length Observer
	local S1, S22 = Slot(), Slot()
	local R2 = Slot({ S22, F("f58") })
	dispatch.drive(Instance.new("Folder"), { S1, R2 })
	local S14 = Slot()
	local S12 = Slot({ S14, F("f36") })
	local fired = false
	local ob = S22.Offset
		:Observer(function()
			if not fired and S22.Offset:Get() > 0 then
				fired = true
				S14:Add(F("new"))
			end
		end)
		:Subscribe()
	S1:Add(S12, 1)
	assert(fired, "the sibling Offset Observer ran inside the install window")
	assert(S1.Length:Get() == 2 and #leaves(S1) == 2, `S1.Length follows the grandchild Add ({S1.Length:Get()})`)
	assert(R2.Offset:Get() == 2, `the sibling R2.Offset is not stale (got {R2.Offset:Get()}, want 2)`)
	ob:Unsubscribe()
	-- (2) top level: a State<Slot> seat swapped in, the sibling's Offset Observer adds to the new subtree
	local child = Slot()
	local R = Slot({ child, F("r") })
	local Z = Slot({ F("z") })
	local holder = q.Source(nil)
	dispatch.drive(Instance.new("Folder"), { holder, Z })
	local fired2 = false
	local ob2 = Z.Offset
		:Observer(function()
			if not fired2 and Z.Offset:Get() > 0 then
				fired2 = true
				child:Add(F("new"))
			end
		end)
		:Subscribe()
	holder:Set(R)
	assert(fired2 and R.Length:Get() == 2, `R.Length follows ({R.Length:Get()})`)
	assert(Z.Offset:Get() == 2, `the sibling Z.Offset is not stale (got {Z.Offset:Get()}, want 2)`)
	ob2:Unsubscribe()
	print("PASS")
end

print(
	"=== round13 Q74 (a) + Q113 (a) (2026-10-01) — attach 창의 Q52 가드는 owner 사슬 전체(조부모 Remove·깊이 4 조상 Clear 거부, 형제 Add 통과); State 요소의 값 사슬 순환은 q.debug일 때 Quad0070(Set 줄 blame, 이전 원소 유지, 회복 — round14 Q173 (a)로 debug 층; 마운트 전 Add 줄은 값을 읽지 않음 — round14 P3) ==="
)
do
	local q7 = mock.newQuad()
	local function F(name)
		local f = mock.Instance.new("Frame")
		f.Name = name
		return f
	end
	local function names(inst)
		local t = {}
		for _, c in inst:GetChildren() do
			table.insert(t, c.Name)
		end
		return table.concat(t, ",")
	end
	-- (1) a runtime-added :List child whose first updateFn removes from its GRANDPARENT
	local host1 = mock.Instance.new("Frame")
	local p1 = q7.Slot({ F("x") })
	local gp1 = q7.Slot({ p1, F("y") })
	q7.Dispatch.drive(host1, { gp1 })
	local c1 = q7.Slot()
	local err1Line = 0
	c1:List(q7.Source({ 1 }), function()
		err1Line = (debug.info(1, "l") :: any) + 1
		gp1:Remove(2)
		return F("c")
	end, function(item)
		return item
	end)
	local ok1, err1 = pcall(function()
		return p1:Add(c1)
	end)
	assert(
		not ok1 and string.find(tostring(err1), "Quad0167", 1, true) ~= nil,
		"grandparent Remove inside the attach window: " .. tostring(err1)
	)
	mock.assertBlamesUser(err1, "spec.slot.luau", "blames the updateFn's Remove line", err1Line)
	assert(gp1._elements[2] ~= nil, "the grandparent kept its element (refused before any mutation)")
	-- accepted consequence (contract): the throw left the flag up on the whole chain
	assert(p1._materializing and gp1._materializing, "flag stays up on the owner chain after the throw")
	-- (2) depth 4: d's attach window refuses a Clear on the top ancestor a
	local host2 = mock.Instance.new("Frame")
	local d2 = q7.Slot({ F("d0") })
	local c2s = q7.Slot({ d2 })
	local b2 = q7.Slot({ c2s })
	local a2 = q7.Slot({ b2, F("a1") })
	q7.Dispatch.drive(host2, { a2 })
	local child2 = q7.Slot()
	child2:List(q7.Source({ 1 }), function()
		a2:Clear()
		return F("n")
	end, function(item)
		return item
	end)
	local ok2, err2 = pcall(function()
		return d2:Add(child2)
	end)
	assert(
		not ok2 and string.find(tostring(err2), "Quad0167", 1, true) ~= nil,
		"depth-4 ancestor Clear: " .. tostring(err2)
	)
	assert(names(host2) == "d0,a1", "nothing cleared: " .. names(host2))
	-- (3) a sibling Slot (not on the owner chain) may still be mutated from the window
	local host3 = mock.Instance.new("Frame")
	local p3 = q7.Slot({ F("p0") })
	local sib3 = q7.Slot({ F("s0") })
	local gp3 = q7.Slot({ p3, sib3 })
	q7.Dispatch.drive(host3, { gp3 })
	local c3 = q7.Slot()
	c3:List(q7.Source({ 1 }), function()
		sib3:Add(F("s1"))
		return F("c")
	end, function(item)
		return item
	end)
	p3:Add(c3)
	assert(
		gp3.Length:Get() == 4 and p3.Length:Get() == 2 and sib3.Length:Get() == 2,
		"sibling Add from the attach window passes: " .. names(host3)
	)
	assert(not p3._materializing and not gp3._materializing, "flags restored after the window")
	gp3:Add(F("after"))
	assert(gp3.Length:Get() == 5, "the chain is usable after the window")

	-- (4) A mounted State element set to itself - refused at the Set line, previous element kept, recovers.
	-- The chain walk is debug-layer - (4)~(6) run with q.debug on
	-- Ref: 2026-10-06 Q113 Q173 (a) round14
	q7.debug = true
	local host4 = mock.Instance.new("Frame")
	local st = q7.Source(F("a"))
	local sl4 = q7.Slot({ st })
	q7.Dispatch.drive(host4, { sl4 })
	local err4Line = 0
	local ok4, err4 = pcall(function()
		err4Line = (debug.info(1, "l") :: any) + 1
		st:Set(st)
	end)
	assert(
		not ok4 and string.find(tostring(err4), "Quad0070 State: the value chain is circular", 1, true) ~= nil,
		"st:Set(st): " .. tostring(err4)
	)
	mock.assertBlamesUser(err4, "spec.slot.luau", "blames the Set line", err4Line)
	assert(names(host4) == "a" and sl4.Length:Get() == 1, "previous element kept: " .. names(host4))
	st:Set(F("b"))
	assert(names(host4) == "b" and sl4.Length:Get() == 1, "recovers on the next Set: " .. names(host4))
	sl4:Add(F("c"))
	assert(names(host4) == "b,c" and sl4.Length:Get() == 2, "CRUD still works: " .. names(host4))
	-- (5) a two-State cycle a -> b -> a through the inner wrapper
	local host5 = mock.Instance.new("Frame")
	local b5 = q7.Source(F("bf"))
	local a5 = q7.Source(b5)
	local sl5 = q7.Slot({ a5 })
	q7.Dispatch.drive(host5, { sl5 })
	assert(names(host5) == "bf", "State<State<Frame>> mounts")
	local err5Line = 0
	local ok5, err5 = pcall(function()
		err5Line = (debug.info(1, "l") :: any) + 1
		b5:Set(a5)
	end)
	assert(not ok5 and string.find(tostring(err5), "Quad0070", 1, true) ~= nil, "b:Set(a) cycle: " .. tostring(err5))
	mock.assertBlamesUser(err5, "spec.slot.luau", "blames b:Set", err5Line)
	assert(names(host5) == "bf", "previous element kept: " .. names(host5))
	b5:Set(F("b2"))
	assert(names(host5) == "b2" and sl5.Length:Get() == 1, "recovers: " .. names(host5))
	-- (6) Add of a State whose chain is already circular - refused at the Add line, nothing inserted
	local cyc = q7.Source(nil :: any)
	cyc:Set(cyc)
	local err6Line = 0
	local ok6, err6 = pcall(function()
		err6Line = (debug.info(1, "l") :: any) + 1
		return sl5:Add(cyc)
	end)
	assert(not ok6 and string.find(tostring(err6), "Quad0070", 1, true) ~= nil, "Add(cyclic State): " .. tostring(err6))
	mock.assertBlamesUser(err6, "spec.slot.luau", "blames the Add line", err6Line)
	assert(sl5.Length:Get() == 1, "nothing inserted")
	-- (7) debug must not turn lazy reads eager: with q.debug ON, a State element added to an UNMOUNTED Slot is
	-- not read - its Compute fn
	-- does not run at the Add line; the chain check runs when the Slot mounts (the value is read then anyway)
	-- Ref: 2026-10-06 Q170 P3 round14
	local runs = 0
	local base7 = q7.Source(1)
	local comp7 = base7:Compute(function(_self: any): any
		runs += 1
		return F("c7")
	end)
	local sl7 = q7.Slot()
	sl7:Add(comp7)
	assert(runs == 0, "debug on: Add on an unmounted Slot does not run the Compute fn (ran " .. runs .. ")")
	local host7 = mock.Instance.new("Frame")
	q7.Dispatch.drive(host7, { sl7 })
	assert(runs == 1 and names(host7) == "c7", "the value is read at mount: runs " .. runs .. ", " .. names(host7))
	-- a circular State added before mount: no raise at the Add line, `Quad0070` when the Slot mounts
	local cyc8 = q7.Source(nil :: any)
	cyc8:Set(cyc8)
	local sl8 = q7.Slot()
	local okAdd8, errAdd8 = pcall(function()
		return sl8:Add(cyc8)
	end)
	assert(okAdd8, "no raise at the Add line before mount: " .. tostring(errAdd8))
	local ok8, err8 = pcall(function()
		q7.Dispatch.drive(mock.Instance.new("Frame"), { sl8 })
	end)
	assert(
		not ok8 and string.find(tostring(err8), "Quad0070 State: the value chain is circular", 1, true) ~= nil,
		"Quad0070 at mount: " .. tostring(err8)
	)
	print("PASS")
end

print()
print()
print(
	"=== 소비자 킷 C0 (2026-10-06 사용자 회신) — q.debug일 때 Slot CRUD 입구에서 마운트 호스트가 claim되지 않았으면(q.dispose 등) 한 줄; 동작은 그대로; 꺼져 있으면·살아 있는 호스트·마운트 전은 0줄 ==="
)
do
	local LINE = "Slot: CRUD on a Slot whose host Instance is no longer claimed by quad"
	local qc = mock.newQuad()
	local env: any = getfenv(qc._debugPrint) -- every `q.debug` line leaves through DebugPrint.luau
	local lines: { string } = {}
	local function capture(f: () -> ())
		table.clear(lines)
		local old = rawget(env, "print")
		env.print = function(...: any)
			table.insert(lines, table.concat({ ... }, " "))
		end
		local ok, err = pcall(f)
		env.print = old
		assert(ok, tostring(err))
	end
	local function count(): number
		local n = 0
		for _, l in lines do
			if string.find(l, LINE, 1, true) ~= nil then
				n += 1
			end
		end
		return n
	end
	qc.debug = true
	local live = qc.Slot()
	capture(function()
		live:Add(Instance.new("Frame"))
	end)
	assert(count() == 0, "unmounted Slot: 0 lines")
	local host = Instance.new("Frame")
	qc.Dispatch.drive(host, { live })
	capture(function()
		live:Add(Instance.new("Frame"))
	end)
	assert(count() == 0, "live host: 0 lines")
	qc.dispose(host)
	capture(function()
		live:Add(Instance.new("Frame"))
	end)
	assert(count() == 1, "disposed host: one line per CRUD: " .. table.concat(lines, " | "))
	capture(function()
		live:Move(1, 2)
	end)
	assert(count() == 1, "every public CRUD entry (Move): " .. table.concat(lines, " | "))
	qc.debug = false
	capture(function()
		live:Add(Instance.new("Frame"))
	end)
	assert(count() == 0, "debug off: 0 lines (the CRUD still goes through — undefined)")
	print("PASS")
end

-- The mid-operation flag also covers the backend call
-- A backend signal that fires synchronously inside an insert/remove (the mock fires `Parent` changed
-- inside native*; Roblox does under Immediate SignalBehavior) must not CRUD the Slot whose operation is
-- on the stack: refused with Quad0167, and the outer operation finishes with consistent records. Each
-- callback catches its own error, the way an engine isolates a listener's.
-- Ref: 2026-10-12 Q185 (d) Q52 round14
do
	print("=== round14 Q185 (d): no CRUD on a Slot from inside its own backend call")
	local q8 = mock.newQuad()
	local function F(name: string): any
		local f = mock.Instance.new("Frame")
		f.Name = name
		return f
	end
	local function names(inst: any): string
		local t = {}
		for _, c in inst:GetChildren() do
			table.insert(t, c.Name)
		end
		table.sort(t)
		return table.concat(t, ",")
	end
	local function leaves(slot: any, acc: { string }?): { string }
		local out = acc or {}
		for _, e in slot._elements do
			if q8.isSlot(e) then
				leaves(e, out)
			else
				table.insert(out, e.Name)
			end
		end
		return out
	end
	-- `when` = "in" (parent became non-nil) | "out" (became nil); fires `fn` once, records its error id
	local function onParent(inst: any, when: string, fn: () -> ()): { err: string?, fired: boolean }
		local rec = { err = nil :: string?, fired = false }
		inst:GetPropertyChangedSignal("Parent"):Connect(function()
			if rec.fired or (inst.Parent ~= nil) ~= (when == "in") then
				return
			end
			rec.fired = true
			local ok, err = pcall(fn)
			if not ok then
				rec.err = tostring(err)
			end
		end)
		return rec
	end
	local function refused(rec: any, what: string)
		assert(rec.fired, what .. ": the callback ran inside the operation")
		assert(
			rec.err ~= nil and string.find(rec.err, "Quad0167", 1, true) ~= nil,
			what .. ": refused with Quad0167, got " .. tostring(rec.err)
		)
	end

	-- (1) Add of a plain element; the callback front-inserts next to a nested Slot
	do
		local host = mock.Instance.new("Frame")
		local slot = q8.Slot({ q8.Slot({ F("p"), F("q") }) })
		q8.Dispatch.drive(host, { slot })
		local b = F("b")
		local recErrLine = (debug.info(1, "l") :: any) + 2
		local rec = onParent(b, "in", function()
			slot:Add(F("c"), 1)
		end)
		slot:Add(b)
		refused(rec, "(1) Add")
		mock.assertBlamesUser(rec.err, "spec.slot.luau", "(1) blames the callback's Add line", recErrLine)
		assert(
			table.concat(leaves(slot), ",") == "p,q,b" and slot.Length:Get() == 3,
			"(1) records: " .. table.concat(leaves(slot), ",") .. " Length " .. tostring(slot.Length:Get())
		)
		assert(names(host) == "b,p,q", "(1) attached: " .. names(host))
		assert(slot._materializing == false, "(1) the flag came back down")
		slot:Add(F("z"), 1)
		assert(slot.Length:Get() == 4 and names(host) == "b,p,q,z", "(1) usable afterwards")
	end
	-- (2) Remove; the callback removes / clears / front-inserts on the same Slot
	for _, variant in { "Remove", "Clear", "Add" } do
		local host = mock.Instance.new("Frame")
		local slot
		local b = F("b")
		local rec = onParent(b, "out", function()
			if variant == "Remove" then
				slot:Remove(1)
			elseif variant == "Clear" then
				slot:Clear()
			else
				slot:Add(F("c"), 1)
			end
		end)
		slot = q8.Slot({ F("a"), b, F("d") })
		q8.Dispatch.drive(host, { slot })
		slot:Remove(2)
		refused(rec, "(2) Remove/" .. variant)
		assert(
			table.concat(leaves(slot), ",") == "a,d" and slot.Length:Get() == 2 and names(host) == "a,d",
			"(2) "
				.. variant
				.. ": the removed element is the one asked for: "
				.. table.concat(leaves(slot), ",")
				.. " | "
				.. names(host)
		)
		assert(slot:IndexOf(b) == nil and slot._materializing == false, "(2) " .. variant .. ": records clean")
	end
	-- (2b) Extract (the element leaves alive) - same window
	do
		local host = mock.Instance.new("Frame")
		local slot
		local b = F("b")
		local rec = onParent(b, "out", function()
			slot:Add(F("c"), 1)
		end)
		slot = q8.Slot({ F("a"), b, F("d") })
		q8.Dispatch.drive(host, { slot })
		assert(slot:Extract(2) == b, "(2b) Extract returns the element asked for")
		refused(rec, "(2b) Extract")
		assert(
			table.concat(leaves(slot), ",") == "a,d"
				and slot.Length:Get() == 2
				and names(host) == "a,d"
				and slot._materializing == false,
			"(2b) records: " .. table.concat(leaves(slot), ",")
		)
	end
	-- (2c) Splice of plain elements: the batch call is one window on this Slot
	do
		local host = mock.Instance.new("Frame")
		local slot = q8.Slot({ F("a"), F("d") })
		q8.Dispatch.drive(host, { slot })
		local x = F("x")
		local rec = onParent(x, "in", function()
			slot:Add(F("c"), 1)
		end)
		slot:Splice(2, 0, x)
		refused(rec, "(2c) Splice")
		assert(
			table.concat(leaves(slot), ",") == "a,x,d"
				and slot.Length:Get() == 3
				and names(host) == "a,d,x"
				and slot._materializing == false,
			"(2c) records: " .. table.concat(leaves(slot), ",")
		)
	end
	-- (2d) Replace on an unmounted Slot destroys the old element - its `Destroying` callback is inside the window too
	do
		local slot
		local b = F("b")
		local rec = { err = nil :: string?, fired = false }
		b.Destroying:Connect(function()
			rec.fired = true
			local ok, err = pcall(function()
				slot:Add(F("c"), 1)
			end)
			if not ok then
				rec.err = tostring(err)
			end
		end)
		slot = q8.Slot({ F("a"), b })
		slot:Replace(2, F("e"))
		refused(rec, "(2d) unmounted Replace")
		assert(
			table.concat(leaves(slot), ",") == "a,e" and slot._materializing == false,
			"(2d) records: " .. table.concat(leaves(slot), ",")
		)
	end
	-- (3) first mount; an element's callback adds to the Slot being mounted
	do
		local host = mock.Instance.new("Frame")
		local slot
		local b = F("b")
		local rec = onParent(b, "in", function()
			slot:Add(F("c"))
		end)
		slot = q8.Slot({ F("a"), b })
		q8.Dispatch.drive(host, { slot })
		refused(rec, "(3) mount")
		assert(
			slot.Length:Get() == 2 and names(host) == "a,b" and slot._mounted and slot._materializing == false,
			"(3) mounted whole: " .. names(host)
		)
		slot:Add(F("c"))
		assert(names(host) == "a,b,c", "(3) usable afterwards")
	end
	-- (4) a Slot arriving through Add / Splice; the callback adds to the ARRIVING Slot
	for _, variant in { "Add", "Splice" } do
		local host = mock.Instance.new("Frame")
		local outer = q8.Slot({ F("a") })
		q8.Dispatch.drive(host, { outer })
		local inner
		local x = F("x")
		local rec = onParent(x, "in", function()
			inner:Add(F("y"))
		end)
		inner = q8.Slot({ x })
		if variant == "Add" then
			outer:Add(inner)
		else
			outer:Splice(2, 0, inner)
		end
		refused(rec, "(4) " .. variant)
		assert(
			inner.Length:Get() == 1 and outer.Length:Get() == 2 and names(host) == "a,x",
			"(4) " .. variant .. ": " .. names(host)
		)
		assert(
			inner._mounted and inner._materializing == false and outer._materializing == false,
			"(4) " .. variant .. ": flags down, mounted"
		)
		inner:Add(F("y"))
		assert(outer.Length:Get() == 3 and names(host) == "a,x,y", "(4) " .. variant .. ": usable afterwards")
	end
	-- (5) Replace; the leaving element's callback front-inserts next to a nested Slot
	do
		local host = mock.Instance.new("Frame")
		local slot
		local b = F("b")
		local rec = onParent(b, "out", function()
			slot:Add(F("c"), 1)
		end)
		slot = q8.Slot({ q8.Slot({ F("p"), F("q") }), b, F("d") })
		q8.Dispatch.drive(host, { slot })
		slot:Replace(2, F("e"))
		refused(rec, "(5) Replace")
		assert(
			table.concat(leaves(slot), ",") == "p,q,e,d" and slot.Length:Get() == 4 and names(host) == "d,e,p,q",
			"(5) records: " .. table.concat(leaves(slot), ",") .. " Length " .. tostring(slot.Length:Get())
		)
	end
	-- (6) a nested Slot being destroyed; the callback adds to the dying Slot
	do
		local host = mock.Instance.new("Frame")
		local inner
		local x, y = F("x"), F("y")
		local rec = onParent(x, "out", function()
			inner:Add(y)
		end)
		inner = q8.Slot({ x })
		local outer = q8.Slot({ F("a"), inner })
		q8.Dispatch.drive(host, { outer })
		outer:Remove(2)
		refused(rec, "(6) destroy")
		assert(outer.Length:Get() == 1 and names(host) == "a", "(6) outer: " .. names(host))
		q8.Slot({ y }) -- y was never taken by the dying Slot: still free to be owned
	end
	-- (7) unmount needs no refusal: the logical half runs first, so the callback's Add is a plain
	-- unmounted-Slot Add (records only) and the next mount shows it
	do
		local host = mock.Instance.new("Frame")
		local slot
		local b = F("b")
		local rec = onParent(b, "out", function()
			slot:Add(F("c"))
		end)
		slot = q8.Slot({ F("a"), b })
		local holder = q8.Source(slot :: any)
		q8.Dispatch.drive(host, { holder })
		assert(names(host) == "a,b", "(7) mounted through the State: " .. names(host))
		holder:Set(nil)
		assert(rec.fired and rec.err == nil, "(7) the callback's Add went through: " .. tostring(rec.err))
		assert(
			names(host) == "" and #slot._elements == 3 and slot._mounted == false,
			"(7) unmounted, c in the records only: " .. names(host)
		)
		local host2 = mock.Instance.new("Frame")
		q8.Dispatch.drive(host2, { slot })
		assert(names(host2) == "a,b,c" and slot.Length:Get() == 3, "(7) remount: " .. names(host2))
	end
	-- (8) The window covers the whole owner chain - an ANCESTOR is
	-- refused too during a descendant's plain-element operation (the descendant's Length is stale inside
	-- its backend call, so an ancestor insert behind it would hand the backend a wrong offset), and the
	-- ancestor's WhenIdle request runs once the descendant's operation is over, with the offset right.
	-- A sibling Slot and an unrelated Slot are not on the chain: fine.
	-- Ref: 2026-10-13 Q186 round14
	do
		local host = mock.Instance.new("Frame")
		local offsets: { [string]: number } = {}
		local realInsert = q8.Backend.nativeInsert
		q8.Backend.nativeInsert = function(target: any, offset: number, elements: { any })
			for k, e in elements do
				offsets[e.Name] = offset + k - 1
			end
			return realInsert(target, offset, elements)
		end
		local outer, top
		local b = F("b")
		local idleLength: number? = nil
		local rec = onParent(b, "in", function()
			outer:WhenIdle(function(s)
				idleLength = s.Length:Get()
				s:Add(F("c"), 3) -- behind `inner`: its offset needs inner's NEW length
			end)
			outer:Add(F("no"), 3)
		end)
		local recTop = onParent(b, "in", function()
			top:Add(F("no2"))
		end)
		local inner = q8.Slot({ F("p") })
		local sibling = q8.Slot({ F("s") })
		outer = q8.Slot({ F("a"), inner, F("z"), sibling })
		top = q8.Slot({ outer })
		q8.Dispatch.drive(host, { top })
		inner:Add(b)
		refused(rec, "(8) parent during the child's Add")
		refused(recTop, "(8) grandparent during the child's Add")
		assert(
			idleLength == 5,
			"(8) the parent's WhenIdle ran after the child's Add, on the new Length: " .. tostring(idleLength)
		)
		assert(
			table.concat(leaves(top), ",") == "a,p,b,c,z,s" and top.Length:Get() == 6,
			"(8) records: " .. table.concat(leaves(top), ",")
		)
		assert(offsets.c == 3, "(8) the deferred insert got the offset behind the grown child: " .. tostring(offsets.c))
		assert(
			outer._materializing == false and top._materializing == false and inner._materializing == false,
			"(8) the chain came back down"
		)

		-- Remove and Extract of a plain element raise the chain as well
		local recRemove = onParent(b, "out", function()
			outer:Add(F("no3"))
		end)
		inner:Remove(2)
		refused(recRemove, "(8) parent during the child's Remove")
		local p1 = inner._elements[1]
		local recExtract = onParent(p1, "out", function()
			top:Add(F("no4"))
		end)
		inner:Extract(1)
		refused(recExtract, "(8) grandparent during the child's Extract")
		assert(
			table.concat(leaves(top), ",") == "a,c,z,s" and top.Length:Get() == 4,
			"(8) records after Remove/Extract: " .. table.concat(leaves(top), ",")
		)

		-- NOT refused: a sibling Slot under the same parent, and an unrelated Slot
		local d = F("d")
		local recSib = onParent(d, "in", function()
			sibling:Add(F("s2"))
		end)
		inner:Add(d)
		assert(
			recSib.fired and recSib.err == nil and table.concat(leaves(top), ",") == "a,d,c,z,s,s2",
			"(8) a sibling Slot is fine: " .. tostring(recSib.err) .. " " .. table.concat(leaves(top), ",")
		)
		local otherHost = mock.Instance.new("Frame")
		local other = q8.Slot()
		q8.Dispatch.drive(otherHost, { other })
		local x = F("x")
		local rec2 = onParent(x, "in", function()
			other:Add(F("y"))
		end)
		outer:Add(q8.Slot({ x }))
		assert(
			rec2.fired and rec2.err == nil and names(otherHost) == "y",
			"(8) an unrelated Slot is fine: " .. tostring(rec2.err)
		)
		q8.Backend.nativeInsert = realInsert
	end

	-- (9) A Slot that LEAVES the arriving subtree during the insert comes back
	-- idle. A :Single reconcile is raw-layer (not refused), so a signal inside the insert that flips its
	-- State takes the held Slot out - pins the case where lowering the flag by walking `_elements` again
	-- never reached it: `Quad0167` on it for good and its `WhenIdle` requests never ran. Three ways in:
	-- first mount, a runtime Add, a Splice. Only the flag is asserted - where the leaves of a subtree
	-- that changed under its own insert end up is not a contract.
	-- Ref: 2026-10-12 code review
	for _, way in { "drive", "Add", "Splice" } do
		local host = mock.Instance.new("Frame")
		local held = q8.Slot({ F("u") })
		local state = q8.Source(held :: any)
		local inner = q8.Slot():Single(state, nil, { OwnsElements = false })
		local x = F("x")
		local arriving = q8.Slot({ x, inner })
		local rec = onParent(x, "in", function()
			state:Set(nil)
		end)
		if way == "drive" then
			q8.Dispatch.drive(host, { arriving })
		else
			local parent = q8.Slot({ F("head") })
			q8.Dispatch.drive(host, { parent })
			if way == "Add" then
				parent:Add(arriving)
			else
				parent:Splice(1, 1, arriving)
			end
		end
		assert(rec.fired and rec.err == nil, `(9 {way}) the reconcile ran inside the insert: {rec.err}`)
		assert(
			held._materializing == false and inner._materializing == false and arriving._materializing == false,
			`(9 {way}) no Slot of the subtree stays flagged`
		)
		local ran = false
		held:WhenIdle(function()
			ran = true
		end)
		assert(ran, `(9 {way}) WhenIdle on the Slot that left runs at once`)
		held:Add(F("v"))
		assert(#held._elements == 2, `(9 {way}) and it takes CRUD again`)
	end
	print("PASS")
end

-- slot:WhenIdle(fn) - the way out of Quad0167
-- fn(slot) runs NOW when the Slot is not mid-operation, otherwise right after that operation has finished
-- (its tail included) - at the end of every entry that can raise the flag. A destroyed Slot counts as idle.
-- Ref: 2026-10-12 Q185 round14
do
	print("=== round14 Q185: slot:WhenIdle runs fn now when idle, else right after the operation")
	local q9 = mock.newQuad()
	local function F(name: string): any
		local f = mock.Instance.new("Frame")
		f.Name = name
		return f
	end
	local function names(inst: any): string
		local t = {}
		for _, c in inst:GetChildren() do
			table.insert(t, c.Name)
		end
		table.sort(t)
		return table.concat(t, ",")
	end
	local function leaves(slot: any, acc: { string }?): { string }
		local out = acc or {}
		for _, e in slot._elements do
			if q9.isSlot(e) then
				leaves(e, out)
			else
				table.insert(out, e.Name)
			end
		end
		return out
	end
	local function onParent(inst: any, when: string, fn: () -> ())
		local fired = false
		inst:GetPropertyChangedSignal("Parent"):Connect(function()
			if fired or (inst.Parent ~= nil) ~= (when == "in") then
				return
			end
			fired = true
			fn()
		end)
	end

	-- (1) idle: runs before WhenIdle returns, with the Slot as its argument - unmounted and mounted alike
	do
		local slot = q9.Slot({ F("a") })
		local got: any = nil
		local ret = table.pack(slot:WhenIdle(function(s: any)
			got = s
		end))
		assert(got == slot and ret.n == 0, "(1) unmounted Slot is idle: fn(slot) ran, nothing returned")
		local host = mock.Instance.new("Frame")
		q9.Dispatch.drive(host, { slot })
		local ran = false
		slot:WhenIdle(function(s: any)
			ran = true
			s:Add(F("b"))
		end)
		assert(ran and names(host) == "a,b", "(1) mounted idle Slot: fn ran at once and may CRUD")
		local errLine = (debug.info(1, "l") :: any) + 2
		local ok, err = pcall(function()
			(slot :: any):WhenIdle("nope")
		end)
		assert(
			not ok and string.find(tostring(err), "Quad0268", 1, true) ~= nil,
			"(1) fn must be a function: " .. tostring(err)
		)
		mock.assertBlamesUser(err, "spec.slot.luau", "(1) blames the WhenIdle line", errLine)
	end
	-- (2) the menu shape: an element leaving closes its companion in the SAME Slot (fresh IndexOf inside fn)
	do
		local host = mock.Instance.new("Frame")
		local slot
		local root, sub = F("root"), F("sub")
		local atCallback: string? = nil
		onParent(root, "out", function()
			slot:WhenIdle(function(s: any)
				local i = s:IndexOf(sub)
				if i then
					s:Remove(i)
				end
			end)
			atCallback = table.concat(leaves(slot), ",")
		end)
		slot = q9.Slot({ F("a"), sub, root }) -- the companion sits BEFORE the leaving element: the order that broke silently
		q9.Dispatch.drive(host, { slot })
		slot:Remove(3)
		assert(atCallback == "a,sub,root", "(2) fn had not run inside the backend call: " .. tostring(atCallback))
		assert(
			table.concat(leaves(slot), ",") == "a" and slot.Length:Get() == 1 and names(host) == "a",
			"(2) both gone when Remove returned: " .. table.concat(leaves(slot), ",")
		)
		assert(slot._materializing == false, "(2) flag down")
	end
	-- (3) every public CRUD entry settles: Add / Replace / Extract / Splice / Clear / ExtractAll
	for _, op in { "Add", "Replace", "Extract", "ExtractSwap", "Splice", "Clear", "ExtractAll" } do
		local host = mock.Instance.new("Frame")
		local slot
		local b = F("b")
		local ran = 0
		local when = if op == "Add" then "in" else "out"
		onParent(b, when, function()
			slot:WhenIdle(function(s: any)
				ran += 1
				s:Add(F("late"), 1)
			end)
		end)
		slot = q9.Slot(if op == "Add" then { F("a") } else { F("a"), b, F("d") })
		q9.Dispatch.drive(host, { slot })
		if op == "Add" then
			slot:Add(b)
		elseif op == "Replace" then
			slot:Replace(2, F("e"))
		elseif op == "Extract" then
			slot:Extract(2)
		elseif op == "ExtractSwap" then
			slot:Extract(2, F("e"))
		elseif op == "Splice" then
			slot:Splice(2, 1)
		elseif op == "Clear" then
			slot:Clear()
		else
			slot:ExtractAll()
		end
		assert(ran == 1, "(3) " .. op .. ": fn ran once by the time the call returned (ran " .. ran .. ")")
		local got = table.concat(leaves(slot), ",")
		local want = if op == "Add"
			then "late,a,b"
			elseif op == "Replace" or op == "ExtractSwap" then "late,a,e,d"
			elseif op == "Extract" or op == "Splice" then "late,a,d"
			else "late"
		assert(
			got == want and slot.Length:Get() == #leaves(slot) and #host:GetChildren() == #leaves(slot),
			"(3) " .. op .. ": " .. got
		)
	end
	-- (4) mount through the dispatch handler (no public CRUD on the stack), the Slot itself and an ancestor
	do
		local host = mock.Instance.new("Frame")
		local slot
		local b = F("b")
		onParent(b, "in", function()
			slot:WhenIdle(function(s: any)
				s:Add(F("c"))
			end)
		end)
		slot = q9.Slot({ F("a"), b })
		q9.Dispatch.drive(host, { slot })
		assert(
			table.concat(leaves(slot), ",") == "a,b,c" and names(host) == "a,b,c" and slot.Length:Get() == 3,
			"(4) first mount: " .. names(host)
		)
		-- an arriving Slot and its ancestor, both asked from inside the arriving subtree's insert
		local inner
		local x = F("x")
		local order: { string } = {}
		onParent(x, "in", function()
			inner:WhenIdle(function(s: any)
				table.insert(order, "inner")
				s:Add(F("y"))
			end)
			slot:WhenIdle(function(s: any)
				table.insert(order, "outer")
				s:Add(F("z"), 1)
			end)
		end)
		inner = q9.Slot({ x })
		slot:Add(inner)
		assert(
			table.concat(order, ",") == "inner,outer",
			"(4) requests run in the order they were made: " .. table.concat(order, ",")
		)
		assert(
			table.concat(leaves(slot), ",") == "z,a,b,c,x,y" and slot.Length:Get() == 6 and #host:GetChildren() == 6,
			"(4) arriving Slot + ancestor: " .. table.concat(leaves(slot), ",")
		)
	end
	-- (5) a request parked on a Slot that is mid-operation stays parked through unrelated operations that end
	-- meanwhile (their settle skips it) and runs at ITS operation's end; unmount itself needs no waiting - by the
	-- time its backend call runs the Slot is plain unmounted, so a request made there runs at once
	do
		local host = mock.Instance.new("Frame")
		local other = q9.Slot({ F("o") })
		local otherHost = mock.Instance.new("Frame")
		local a = F("a")
		local slotA = q9.Slot({ a })
		local holder = q9.Source(slotA :: any)
		q9.Dispatch.drive(host, { holder })
		local ran: { string } = {}
		onParent(a, "out", function()
			slotA:WhenIdle(function()
				table.insert(ran, "unmounting:" .. tostring(slotA._mounted))
			end)
		end)
		local o2 = F("o2")
		onParent(o2, "in", function()
			other:WhenIdle(function()
				table.insert(ran, "other")
			end)
			holder:Set(nil)
			slotA:Add(F("b")) -- an unrelated operation ends here: its settle must skip `other`
			table.insert(ran, "callback-done")
		end)
		other:Add(o2) -- unmounted: no backend call, nothing fires yet
		q9.Dispatch.drive(otherHost, { other })
		assert(
			table.concat(ran, ",") == "unmounting:false,callback-done,other",
			"(5) order: " .. table.concat(ran, ",")
		)
		assert(names(host) == "" and slotA._mounted == false, "(5) the swap unmounted")
	end
	-- (6) :List - a reconcile is an entry (the Slot refuses CRUD, so fn does what a :List owner does: set the data)
	do
		local host = mock.Instance.new("Frame")
		local data = q9.Source({ "a", "b" } :: { string })
		local list = q9.Slot()
		local log: { string } = {}
		local armed = false
		list:List(data, function(ctx: any)
			if ctx.Item == q9.KeyGone then
				return nil, nil
			end
			if ctx.Prev ~= nil then
				return ctx.Prev, nil
			end
			local f = F(ctx.Item)
			onParent(f, "out", function()
				if armed then
					armed = false
					list:WhenIdle(function()
						table.insert(log, "after:" .. tostring(list.Length:Get()))
						data:Set({ "z" })
					end)
					table.insert(log, "queued")
				end
			end)
			return f, nil
		end, function(item: string)
			return item
		end)
		q9.Dispatch.drive(host, { list })
		armed = true
		data:Set({ "a" })
		assert(
			table.concat(log, ",") == "queued,after:1",
			"(6) ran when the reconcile had finished: " .. table.concat(log, ",")
		)
		assert(names(host) == "z" and list.Length:Get() == 1, "(6) fn's data:Set reconciled normally: " .. names(host))
		-- installing :List on a mounted Slot is an entry too
		local host2 = mock.Instance.new("Frame")
		local list2 = q9.Slot()
		q9.Dispatch.drive(host2, { list2 })
		local seen: number? = nil
		list2:List({ "p", "q" }, function(ctx: any)
			if ctx.Item == q9.KeyGone then
				return nil, nil
			end
			local f = F(ctx.Item)
			if ctx.Item == "p" then
				onParent(f, "in", function()
					list2:WhenIdle(function(s: any)
						seen = s.Length:Get()
					end)
				end)
			end
			return f, nil
		end, function(item: string)
			return item
		end)
		assert(seen == 2, "(6) install on a mounted Slot settled after both items: " .. tostring(seen))
	end
	-- (7) destroyed Slots count as idle: a request made while the Slot is being destroyed runs once it is gone,
	-- through Remove of the owner and through q.dispose; a request on an already destroyed Slot runs at once
	do
		local host = mock.Instance.new("Frame")
		local inner
		local x = F("x")
		local sawDestroyed: any = nil
		onParent(x, "out", function()
			inner:WhenIdle(function(s: any)
				sawDestroyed = s._destroyed
			end)
			assert(sawDestroyed == nil, "(7) not inside the destroy")
		end)
		inner = q9.Slot({ x })
		local outer = q9.Slot({ F("a"), inner })
		q9.Dispatch.drive(host, { outer })
		outer:Remove(2)
		assert(sawDestroyed == true, "(7) ran after the owner's Remove, on the destroyed Slot")
		local again = false
		inner:WhenIdle(function()
			again = true
		end)
		assert(again, "(7) an already destroyed Slot: fn runs at once")
		-- q.dispose
		local loose
		local y = F("y")
		local ranAfterDispose = false
		y.Destroying:Connect(function()
			loose:WhenIdle(function()
				ranAfterDispose = true
			end)
			assert(not ranAfterDispose, "(7) not inside dispose's destroy")
		end)
		loose = q9.Slot({ y })
		q9.dispose(loose)
		assert(ranAfterDispose, "(7) dispose settles")
	end
	-- (8) a raise from fn reaches the caller of the operation that settled it; the other requests stay queued
	do
		local host = mock.Instance.new("Frame")
		local slot
		local b = F("b")
		local second = false
		onParent(b, "out", function()
			slot:WhenIdle(function()
				error("boom-from-fn")
			end)
			slot:WhenIdle(function()
				second = true
			end)
		end)
		slot = q9.Slot({ F("a"), b })
		q9.Dispatch.drive(host, { slot })
		local ok, err = pcall(function()
			slot:Remove(2)
		end)
		assert(
			not ok and string.find(tostring(err), "boom-from-fn", 1, true) ~= nil,
			"(8) fn's raise propagates: " .. tostring(err)
		)
		assert(
			table.concat(leaves(slot), ",") == "a" and slot.Length:Get() == 1 and not second,
			"(8) the Remove itself had finished; the second request still waits"
		)
		slot:Add(F("c"))
		assert(second, "(8) the next operation's end runs what was left")
	end
	print("PASS")
end

-- `q.debug` reports a nil hole in `:List` data and in `Slot{...}`
-- With debug off the hole stays undefined (ipairs stops there; for `:List` the items behind it are treated as
-- gone and their elements destroyed). The debug check rides the key pass that already runs - no second pass.
-- Ref: 2026-10-12 Q125 round14
do
	print("=== round14 Q125: q.debug raises on a nil hole in :List data (Quad0269) and in Slot initial (Quad0270)")
	local qh = mock.newQuad()
	local function F(name: string): any
		local f = mock.Instance.new("Frame")
		f.Name = name
		return f
	end
	local function listOf(data: any): (any, any)
		local host = mock.Instance.new("Frame")
		local slot = qh.Slot()
		slot:List(data, function(ctx: any)
			if ctx.Item == qh.KeyGone then
				return nil, nil
			end
			return ctx.Prev or F(ctx.Item), nil
		end, function(item: string)
			return item
		end)
		qh.Dispatch.drive(host, { slot })
		return slot, host
	end
	-- debug off: unchanged - the list ends at the hole and "c" is destroyed, silently
	local data = qh.Source({ "a", "b", "c" } :: { any })
	local slot, host = listOf(data)
	data:Set({ "a", nil :: any, "c" })
	assert(
		slot.Length:Get() == 1 and #host:GetChildren() == 1,
		"debug off: the hole ends the list (undefined, observed): " .. tostring(slot.Length:Get())
	)
	-- debug on: the reconcile raises and names the index; nothing is destroyed
	qh.debug = true
	local data2 = qh.Source({ "a", "b", "c" } :: { any })
	local slot2, host2 = listOf(data2)
	local ok, err = pcall(function()
		data2:Set({ "a", nil :: any, "c" })
	end)
	assert(
		not ok
			and string.find(tostring(err), "Quad0269", 1, true) ~= nil
			and string.find(tostring(err), "hole at index 2", 1, true) ~= nil,
		"debug on: " .. tostring(err)
	)
	assert(
		string.find(tostring(err), "goes on to index 3", 1, true) ~= nil,
		"names where the array really ends: " .. tostring(err)
	)
	assert(slot2.Length:Get() == 3 and #host2:GetChildren() == 3, "raised before anything was destroyed")
	-- a leading hole, and the first reconcile (plain array at install)
	local ok2, err2 = pcall(function()
		data2:Set({ nil :: any, "b" })
	end)
	assert(
		not ok2 and string.find(tostring(err2), "hole at index 1", 1, true) ~= nil,
		"leading hole: " .. tostring(err2)
	)
	local ok3, err3 = pcall(function()
		listOf({ "x", nil :: any, "z" })
	end)
	assert(
		not ok3 and string.find(tostring(err3), "Quad0269", 1, true) ~= nil,
		"plain array at mount: " .. tostring(err3)
	)
	-- no false positives: full arrays, the empty array, a trailing nil (not a hole - the array just ends)
	data2:Set({ "a", "b" })
	data2:Set({})
	data2:Set({ "a", "b", nil :: any })
	assert(slot2.Length:Get() == 2, "full / empty / trailing nil pass")
	-- Slot initial: same check, Quad0270, blames the caller's line; debug off stays silent
	local errILine = (debug.info(1, "l") :: any) + 2
	local okI, errI = pcall(function()
		return qh.Slot({ F("a"), nil :: any, F("c") })
	end)
	assert(
		not okI
			and string.find(tostring(errI), "Quad0270", 1, true) ~= nil
			and string.find(tostring(errI), "hole at index 2", 1, true) ~= nil,
		"Slot initial: " .. tostring(errI)
	)
	mock.assertBlamesUser(errI, "spec.slot.luau", "Quad0270 blames the Slot{…} line", errILine)
	assert(#qh.Slot({ F("a"), F("b") })._elements == 2 and #qh.Slot({})._elements == 0, "full / empty initial pass")
	qh.debug = false
	assert(
		#qh.Slot({ F("a"), nil :: any, F("c") })._elements == 1,
		"debug off: initial stops at the hole (undefined, observed)"
	)
	print("PASS")
end

-- Spec-gap fill from the mutation runs. Each section below asserts a CONTRACT a mutant could break
-- unnoticed - the
-- source it rests on is named in the section. Nothing here pins the state after a throw of user code,
-- nor the result of an undefined input.
-- Ref: 2026-10-12 Q154 E69 E73 round13 round14 explore E, audit/q154-spec-gaps-2026-10-12/README.md

-- A Slot's Offset is an ABSOLUTE position inside the mount target (core/06 `slot.Offset`), and for a
-- Slot owner `getOffsetAt` starts from that Slot's own `.Offset` (extend/02) - so a Slot nested in a
-- Slot that does not start at 0 carries its parent's base, follows it when an earlier sibling of the
-- parent grows, and hands the backend an absolute 0-based offset (extend/01 2).
-- Mutants: `ensureBase`'s `ownerKey.Offset:Get()` -> 0, the base Observer's cache reset.
-- Ref: E69 BK16 SE01
do
	print(
		"=== round14 Q154: a Slot nested under a non-zero base — Offset / getOffsetAt / backend offset carry the base and follow it"
	)
	local qa = mock.newQuad()
	local function F(): any
		return mock.Instance.new("Frame")
	end
	local host = mock.Instance.new("Frame")
	local uncle = qa.Slot({ F() })
	local inner = qa.Slot({ F() })
	local parentSlot = qa.Slot({ inner })
	qa.Dispatch.drive(host, { uncle, parentSlot })
	assert(parentSlot.Offset:Get() == 1, "the parent Slot sits after its sibling's one leaf")
	assert(inner.Offset:Get() == 1, "the nested Slot starts at its parent's base, not at 0: " .. inner.Offset:Get())
	parentSlot:Add(F(), 1) -- a leaf before `inner`, inside the parent
	assert(inner.Offset:Get() == 2, "base 1 + the leaf before it: " .. inner.Offset:Get())
	uncle:Add(F()) -- the earlier sibling grows: the parent's base 1 -> 2
	assert(parentSlot.Offset:Get() == 2, "the parent follows its sibling")
	assert(inner.Offset:Get() == 3, "the nested Slot follows its parent's base: " .. inner.Offset:Get())
	assert(
		qa.Bookkeeping.getOffsetAt(inner, 1) == 3,
		"getOffsetAt(slot, 1) is the Slot's own Offset: " .. qa.Bookkeeping.getOffsetAt(inner, 1)
	)
	assert(qa.Bookkeeping.getOffsetAt(inner, 2) == 4, "getOffsetAt(slot, 2) = base + the first element's length")
	assert(
		qa.Bookkeeping.getOffsetAt(parentSlot, 2) == 3 and qa.Bookkeeping.getOffsetAt(host, 2) == 2,
		"the same positions seen from the parent Slot and from the host (base 0)"
	)
	-- the backend is handed the absolute offset of the new leaf
	local seen: { number } = {}
	local orig = qa.Backend.nativeInsert
	qa.Backend.nativeInsert = function(target: any, offset: number, elements: { any })
		table.insert(seen, offset)
		return orig(target, offset, elements)
	end
	inner:Add(F()) -- behind inner's one leaf: absolute 4
	inner:Add(F(), 1) -- in front of it: absolute 3
	qa.Backend.nativeInsert = orig
	assert(
		#seen == 2 and seen[1] == 4 and seen[2] == 3,
		"nativeInsert offsets are absolute: " .. table.concat(seen, ",")
	)
	-- three levels: the base accumulates through every Slot owner
	local deep = qa.Slot({ F() })
	inner:Add(qa.Slot({ F(), deep })) -- behind inner's three leaves, one leaf before `deep`
	assert(deep.Offset:Get() == 7, "3 (inner's base) + 3 (inner's leaves) + 1: " .. deep.Offset:Get())
	uncle:Remove(1)
	assert(
		inner.Offset:Get() == 2 and deep.Offset:Get() == 6,
		"the whole chain follows a shrink too: " .. inner.Offset:Get() .. "/" .. deep.Offset:Get()
	)
	print("PASS")
end

-- `slot:IndexOf(element)` is "the index, or nil when the element is not there" (core/06) - an element
-- that left through Extract(index, new) / Replace is not there. (Remove is covered by the backend-call section.)
-- Mutant: rawReplace's `bk.indexOfElement[oldElement] = nil`.
-- Ref: Q185 (d) E69 SW07
do
	print(
		"=== round14 Q154: IndexOf answers nil for an element that was swapped out (Extract with a replacement, Replace)"
	)
	local qa = mock.newQuad()
	local function F(): any
		return mock.Instance.new("Frame")
	end
	for _, mountedCase in { false, true } do
		local a, b, c, d = F(), F(), F(), F()
		local slot = qa.Slot({ a, b })
		if mountedCase then
			qa.Dispatch.drive(mock.Instance.new("Frame"), { slot })
		end
		assert(slot:Extract(1, c) == a, "Extract(1, c) hands `a` back")
		assert(slot:IndexOf(a) == nil, "the extracted element has no index: " .. tostring(slot:IndexOf(a)))
		assert(slot:IndexOf(c) == 1 and slot:IndexOf(b) == 2, "the replacement sits at 1, the neighbour stays at 2")
		slot:Replace(2, d)
		assert(
			slot:IndexOf(b) == nil and slot:IndexOf(d) == 2,
			"the replaced-out element has no index: " .. tostring(slot:IndexOf(b))
		)
		slot:Add(a) -- the extracted element is free: it comes back at the end, under its new index
		assert(slot:IndexOf(a) == 3, "re-added at 3: " .. tostring(slot:IndexOf(a)))
	end
	print("PASS")
end

-- A `q.Detach`-held element belongs to the Slot that holds it (core/06 `q.Detach`, `:List` return
-- table; slot-plan: a held element lives until its owner dies): it is destroyed when its key is dropped
-- (nil) or given a NEW element, when the Slot is destroyed, and when the host the Slot is mounted on dies
-- (core/06 dead-Slot mount rules - the one exception to "a Slot does not know its host died"). An
-- unmount moves that tie: the old host's death no longer reaches it, the next host's does.
-- Mutants: releaseElement's owned arm inverted; and five of this run on the same paths -
-- settle's release before a new element, destroySlotTree's held loop, `_detachCleanup`'s bind / body,
-- the remount re-anchor.
-- Ref: E69 SW14
do
	print("=== round14 Q154: a q.Detach-held element is destroyed with its key, its Slot or its host — and only then")
	local qa = mock.newQuad()
	-- a one-key :List; `st.mode` says what updateFn answers for the key. Returns with the element HELD.
	local function heldList(): (any, any, any, any)
		local st = { mode = "make", made = {} :: { any } }
		local data = qa.Source({ "k" })
		local slot = qa.Slot()
		slot:List(data, function(ctx: any): (any, any)
			if ctx.Item == qa.KeyGone then
				return nil, nil
			end
			if st.mode == "detach" then
				return qa.Detach, nil
			end
			if st.mode == "drop" then
				return nil, nil
			end
			if st.mode == "keep" and ctx.Prev ~= nil then
				return ctx.Prev, nil
			end
			local f = mock.Instance.new("Frame")
			table.insert(st.made, f)
			return f, nil
		end, function(item: string)
			return item
		end)
		return slot,
			data,
			st,
			function()
				st.mode = "detach"
				data:Set({ "k" })
				local el = st.made[1]
				assert(el.Parent == nil and not mock.isDestroyed(el), "held: off the tree, alive")
				return el
			end
	end
	-- (1) the key is dropped with nil -> destroyed
	do
		local slot, data, st, hold = heldList()
		qa.Dispatch.drive(mock.Instance.new("Frame"), { slot })
		local el = hold()
		st.mode = "drop"
		data:Set({ "k" })
		assert(mock.isDestroyed(el), "(1) a held element dropped with nil is destroyed by the owning Slot")
	end
	-- (2) the key gets a NEW element -> the held one is destroyed, the new one is mounted
	do
		local slot, data, st, hold = heldList()
		local host = mock.Instance.new("Frame")
		qa.Dispatch.drive(host, { slot })
		local el = hold()
		st.mode = "make"
		data:Set({ "k" })
		assert(mock.isDestroyed(el), "(2) a held element replaced by a new one is destroyed")
		assert(
			#st.made == 2 and st.made[2].Parent == host and slot.Length:Get() == 1,
			"(2) the new element took the key"
		)
	end
	-- (3) the Slot is destroyed (an owning parent removes it) -> destroyed
	do
		local slot, _, _, hold = heldList()
		local outer = qa.Slot({ slot })
		qa.Dispatch.drive(mock.Instance.new("Frame"), { outer })
		local el = hold()
		outer:Remove(1)
		assert(slot._destroyed and mock.isDestroyed(el), "(3) the held element goes with its Slot")
	end
	-- (4) the host dies -> destroyed
	do
		local slot, _, _, hold = heldList()
		local host = mock.Instance.new("Frame")
		qa.Dispatch.drive(host, { slot })
		local el = hold()
		qa.dispose(host)
		assert(mock.isDestroyed(el), "(4) the held element goes with the host the Slot is mounted on")
	end
	-- (5) unmounted first: the OLD host's death does not reach it; remounted, the NEW host's does -
	-- and in between the key coming back re-attaches the very same element
	do
		local slot, data, st, hold = heldList()
		local hostA, hostB = mock.Instance.new("Frame"), mock.Instance.new("Frame")
		local seat = qa.Source(slot :: any)
		qa.Dispatch.drive(hostA, { seat })
		local el = hold()
		seat:Set(nil) -- unmount (not a destroy)
		qa.dispose(hostA)
		assert(not mock.isDestroyed(el), "(5) the old host died after the unmount: still held, alive")
		qa.Dispatch.drive(hostB, { slot })
		st.mode = "keep"
		data:Set({ "k" })
		assert(el.Parent == hostB and #st.made == 1, "(5) the held element re-attached on the new host, not rebuilt")
		hold()
		qa.dispose(hostB)
		assert(mock.isDestroyed(el), "(5) held again on the new host: goes with it")
	end
	print("PASS")
end

-- `:List` reconcile (core/06 `slot:List`): a cycle first computes every key and checks duplicates
-- (`Quad0145`) BEFORE any `updateFn` runs; `updateFn`'s second return is that key's next
-- `ctx.UserData`, kept per key; and one cycle is ONE batch - the Slot's Length is published once for
-- the whole cycle, however many elements it added.
-- Mutants: the duplicate gate, `userdata[key] = ud`, List's `ownsGate` inverted,
-- gatedRecompute's batch-blocker gate.
-- Ref: E69 SL04 SL06 SL10 BK10
do
	print(
		"=== round14 Q154: :List — duplicate key is Quad0145 before any updateFn, UserData round-trips per key, one cycle publishes Length once"
	)
	local qa = mock.newQuad()
	local function F(): any
		return mock.Instance.new("Frame")
	end
	-- duplicate key: at the first reconcile (mount) and on a later cycle, both before updateFn
	do
		local calls = 0
		local first = qa.Slot()
		first:List({ "a", "a" }, function(ctx: any): (any, any)
			calls += 1
			return ctx.Prev or F(), nil
		end, function(item: string)
			return item
		end)
		local ok, err = pcall(function()
			qa.Dispatch.drive(mock.Instance.new("Frame"), { first })
		end)
		assert(
			not ok and string.find(tostring(err), "Quad0145", 1, true) ~= nil,
			"duplicate key at mount: " .. tostring(err)
		)
		assert(calls == 0, "the key pass comes before every updateFn: " .. calls)

		local data = qa.Source({ "a", "b" })
		local later = qa.Slot()
		later:List(data, function(ctx: any): (any, any)
			calls += 1
			return ctx.Prev or F(), nil
		end, function(item: string)
			return item
		end)
		qa.Dispatch.drive(mock.Instance.new("Frame"), { later })
		calls = 0
		local err2Line = (debug.info(1, "l") :: any) + 2
		local ok2, err2 = pcall(function()
			data:Set({ "a", "b", "a" })
		end)
		assert(
			not ok2
				and string.find(tostring(err2), "Quad0145", 1, true) ~= nil
				and string.find(tostring(err2), "duplicate key a", 1, true) ~= nil,
			"duplicate key on a later cycle names the key: " .. tostring(err2)
		)
		assert(calls == 0, "later cycle: no updateFn ran before the raise: " .. calls)
		mock.assertBlamesUser(err2, "spec.slot.luau", "Quad0145 blames the data:Set line", err2Line)
	end
	-- UserData: nil on the first call, then whatever this key returned last - independent of position
	do
		local data = qa.Source({ "a", "b" })
		local seen: { [string]: any } = {}
		local calls: { [string]: number } = {}
		local slot = qa.Slot()
		slot:List(data, function(ctx: any): (any, any)
			calls[ctx.Item] = if calls[ctx.Item] == nil then 0 else calls[ctx.Item] + 1
			seen[ctx.Item] = if ctx.UserData == nil then "none" else ctx.UserData
			return ctx.Prev or F(), ctx.Item .. "#" .. calls[ctx.Item] -- "<key>#<how many times this key was asked before>"
		end, function(item: string)
			return item
		end)
		qa.Dispatch.drive(mock.Instance.new("Frame"), { slot })
		assert(seen.a == "none" and seen.b == "none", "first call for a key: no UserData")
		data:Set({ "a", "b" })
		assert(
			seen.a == "a#0" and seen.b == "b#0",
			"second cycle sees each key's own first return: " .. tostring(seen.a) .. "/" .. tostring(seen.b)
		)
		data:Set({ "b", "a", "c" })
		assert(
			seen.a == "a#1" and seen.b == "b#1" and seen.c == "none",
			"kept per key, not per position: " .. tostring(seen.a) .. "/" .. tostring(seen.b) .. "/" .. tostring(seen.c)
		)
	end
	-- one batch per cycle: five keys arriving at once publish Length once (and it lands on the final value)
	do
		local data = qa.Source({} :: { number })
		local slot = qa.Slot()
		slot:List(data, function(ctx: any): (any, any)
			if ctx.Item == qa.KeyGone then
				return nil, nil
			end
			return ctx.Prev or F(), nil
		end)
		qa.Dispatch.drive(mock.Instance.new("Frame"), { slot })
		local values: { number } = {}
		local handle = slot.Length
			:Observer(function(length: any)
				table.insert(values, length:Get())
			end)
			:Subscribe()
		table.clear(values) -- drop the install run
		data:Set({ 1, 2, 3, 4, 5 })
		assert(
			#values == 1 and values[1] == 5,
			"five elements added in one cycle: one Length publish: " .. table.concat(values, ",")
		)
		table.clear(values)
		data:Set({ 5, 1 })
		assert(
			#values == 1 and values[1] == 2,
			"three keys gone in one cycle: one Length publish: " .. table.concat(values, ",")
		)
		handle:Unsubscribe()
	end
	print("PASS")
end

-- Error ids of the Slot layer that an "it raised" check alone would not pin - each id is the registry
-- entry for that cause (`docs/reference/errors/03-slot.md`; ids are stable, `base/error-id-plan.md`):
--   Quad0163  `q.Bookkeeping.releaseOwner` with an ownerKey that does not hold the value (extend/02)
--   Quad0174  `Splice` whose removeCount does not fit what is there - no clamping, nothing removed
--   Quad0140  a destroyed Slot placed at a numeric key - the handler's pre-check, before the seat is taken
--   Quad0238  a handler-layer value as an element / Quad0239 nil or `q.None` / Quad0240 anything else
--             the backend cannot mount / Quad0140 a destroyed Slot
-- Ref: E69 SN03 SI09 E73 SH03 EL02 EL04 (mutants)
do
	print(
		"=== round14 Q154: Slot-layer error ids — Quad0163 (releaseOwner), Quad0174 (Splice range), Quad0140 (destroyed Slot at a seat), Quad0238/0239/0240 and Quad0140 (element gate)"
	)
	local qa = mock.newQuad()
	local function F(): any
		return mock.Instance.new("Frame")
	end
	local function raises(id: string, what: string, fn: () -> ()): string
		local ok, err = pcall(fn)
		assert(
			not ok and string.find(tostring(err), id, 1, true) ~= nil,
			what .. ": expected " .. id .. ", got " .. tostring(err)
		)
		return tostring(err)
	end
	-- Quad0163
	do
		local owner, other, el = F(), F(), F()
		assert(qa.Bookkeeping.claimOwnerAt(el, owner, 1) == true, "claimed")
		raises("Quad0163", "release through another ownerKey", function()
			qa.Bookkeeping.releaseOwner(el, other)
		end)
		qa.Bookkeeping.releaseOwner(el, owner) -- the holder releases
		raises("Quad0163", "release of a value nobody holds", function()
			qa.Bookkeeping.releaseOwner(el, owner)
		end)
		assert(qa.Bookkeeping.claimOwnerAt(el, other, 1) == true, "free again after the release")
	end
	-- Quad0174 - range edge on both sides, and the argument domain
	do
		local a, b = F(), F()
		local slot = qa.Slot({ a, b })
		for _, case in { { 1, 3 }, { 2, 2 }, { 3, 1 }, { 1, -1 }, { 1, 0.5 }, { 1, "1" } } :: { { any } } do
			raises("Quad0174", "Splice(" .. tostring(case[1]) .. ", " .. tostring(case[2]) .. ")", function()
				slot:Splice(case[1], case[2])
			end)
		end
		assert(slot:Get(1) == a and slot:Get(2) == b, "a refused Splice removed nothing")
		assert(#slot:Splice(3, 0) == 0, "index n+1 with nothing to remove is in range")
		local removed = slot:Splice(1, 2)
		assert(#removed == 2 and removed[1] == a and removed[2] == b, "exactly what is there fits")
	end
	-- Quad0140
	do
		local dead = qa.Slot()
		qa.dispose(dead)
		local errLine = (debug.info(1, "l") :: any) + 2
		local err = raises("Quad0140", "destroyed Slot at a numeric key", function()
			qa.Dispatch.drive(F(), { dead })
		end)
		mock.assertBlamesUser(err, "spec.slot.luau", "Quad0140 blames the drive line", errLine)
		local seat = qa.Source(nil :: any)
		qa.Dispatch.drive(F(), { seat })
		raises("Quad0140", "destroyed Slot arriving through a State seat", function()
			seat:Set(dead)
		end)
	end
	-- the element gate, through every public arrival
	do
		local src = qa.Source(0)
		local handlerLayer: { [string]: any } = {
			Ref = qa.Ref(),
			PreRef = qa.PreRef(),
			PostRef = qa.PostRef(),
			Observer = src:Observer(function() end),
			Effect = qa.Effect(function() end),
			Modifier = qa.Raw.Modifier(),
		}
		for name, value in handlerLayer do
			raises("Quad0238", name .. " as an element (Add)", function()
				qa.Slot():Add(value)
			end)
		end
		raises("Quad0238", "Modifier in Slot{…}", function()
			return qa.Slot({ handlerLayer.Modifier })
		end)
		raises("Quad0238", "Ref through Replace", function()
			qa.Slot({ F() }):Replace(1, handlerLayer.Ref)
		end)
		raises("Quad0238", "Effect through Splice", function()
			qa.Slot():Splice(1, 0, handlerLayer.Effect)
		end)
		raises("Quad0239", "nil as an element", function()
			qa.Slot():Add(nil)
		end)
		raises("Quad0239", "q.None as an element", function()
			qa.Slot():Add(qa.None)
		end)
		raises("Quad0239", "q.None through Replace", function()
			qa.Slot({ F() }):Replace(1, qa.None)
		end)
		for _, value in { 1, "text", true, {}, function() end } :: { any } do
			raises("Quad0240", typeof(value) .. " as an element", function()
				qa.Slot():Add(value)
			end)
		end
		local dead = qa.Slot()
		qa.dispose(dead)
		raises("Quad0140", "destroyed Slot as an element", function()
			qa.Slot():Add(dead)
		end)
	end
	print("PASS")
end

-- The same Slot arriving again at the seat it already holds is a no-op: `claimOwnerAt` answers false
-- for "exactly this seat" and the handler then skips the physical attach as well (extend/02
-- `q.Bookkeeping.claimOwnerAt`), and the seated retractor keeps what the next value still needs
-- (extend/02 retractor: `nextValue` sets the basis of its own teardown). Both arrivals: a State seat
-- re-publishing its value (`Source:Set` propagates an equal value) and a second `drive` of the same props.
-- Mutant: the retractor's `slotValue == nextValue` early return (the Slot left and came back).
-- Ref: E73 SH06
do
	print(
		"=== round14 Q154: the same Slot again at its own seat is a no-op — no backend call, nothing unmounted, usable afterwards"
	)
	local qa = mock.newQuad()
	local function F(): any
		return mock.Instance.new("Frame")
	end
	local calls: { string } = {}
	local origs: { [string]: any } = {}
	local function watch(on: boolean)
		for _, name in { "nativeInsert", "nativeExtract", "nativeRemove" } do
			if on then
				origs[name] = qa.Backend[name]
				qa.Backend[name] = function(...: any)
					table.insert(calls, name)
					return origs[name](...)
				end
			else
				qa.Backend[name] = origs[name]
			end
		end
	end
	-- (1) a State<Slot> seat that publishes the same Slot again
	do
		local host = mock.Instance.new("Frame")
		local lead = qa.Slot({ F() })
		local a, b = F(), F()
		local slot = qa.Slot({ a, b })
		local seat = qa.Source(slot :: any)
		qa.Dispatch.drive(host, { lead, seat })
		watch(true)
		seat:Set(slot)
		watch(false)
		assert(#calls == 0, "(1) no backend call for the same Slot: " .. table.concat(calls, ","))
		assert(
			slot._mounted and a.Parent == host and b.Parent == host and #host:GetChildren() == 3,
			"(1) still mounted, children untouched"
		)
		local c = F()
		slot:Add(c)
		assert(
			c.Parent == host and slot.Length:Get() == 3 and slot.Offset:Get() == 1,
			"(1) CRUD afterwards reaches the host"
		)
	end
	-- (2) the same props driven again
	do
		local host = mock.Instance.new("Frame")
		local lead = qa.Slot({ F() })
		local a = F()
		local slot = qa.Slot({ a })
		qa.Dispatch.drive(host, { lead, slot })
		table.clear(calls)
		watch(true)
		qa.Dispatch.drive(host, { lead, slot })
		watch(false)
		assert(#calls == 0, "(2) no backend call on the second drive: " .. table.concat(calls, ","))
		assert(slot._mounted and a.Parent == host and #host:GetChildren() == 2, "(2) still mounted")
		slot:Add(F())
		assert(slot.Length:Get() == 2 and slot.Offset:Get() == 1 and #host:GetChildren() == 3, "(2) bookkeeping intact")
	end
	print("PASS")
end

-- The ancestor-CRUD refusal (core/06 `:List`: no CRUD on an ancestor of this Slot, every ancestor up to the
-- top is blocked) on the paths no section reached. The refused CRUD is caught where it is
-- made (inside the callback), so the operation around it finishes - what is asserted is the refusal
-- itself (`Quad0167`, the ancestor untouched), never a state after an escaped throw.
--   (a) a NESTED window keeps the outer one: the ancestor is mid-mount, a callback adds a Slot to an
--       already-walked sibling (its own window opens and closes over the same ancestor) and then
--       CRUDs the ancestor - still refused. (`restoreChain` puts back what `raiseChain` saved.)
--   (b) `Replace(i, newSlot)` on a mounted Slot, and a State element whose value becomes a Slot.
--   (c) `Replace(i, newSlot)` on a Slot that is materialized but not yet marked mounted (inside a Splice batch).
-- Mutants: restore to false / save false, and `raiseChain`
-- dropped on rawReplace's mounted / not-yet-mounted arm.
-- Ref: Q52 Q74 (a) round13, round14 explore E mutants R05 R15 R09 R08
do
	print(
		"=== round14 Q154: Quad0167 on the remaining attach windows — a nested window keeps the outer flag; Replace with a Slot (mounted, State element, not yet mounted)"
	)
	local qa = mock.newQuad()
	local function F(name: string): any
		local f = mock.Instance.new("Frame")
		f.Name = name
		return f
	end
	local function names(slot: any, acc: { string }?): string
		local out = acc or {}
		for _, e in slot._elements do
			if qa.isSlot(e) then
				names(e, out)
			else
				table.insert(out, e.Name)
			end
		end
		return table.concat(out, ",")
	end
	-- a :List Slot of one item whose first updateFn runs `inWindow` once and returns a Frame named `name`
	local function listThat(name: string, inWindow: () -> ()): any
		local slot = qa.Slot()
		local ran = false
		slot:List({ 1 }, function(ctx: any): (any, any)
			if ctx.Item == qa.KeyGone then
				return nil, nil
			end
			if not ran then
				ran = true
				inWindow()
			end
			return ctx.Prev or F(name), nil
		end)
		return slot
	end
	local function refusal(fn: () -> ()): string?
		local ok, err = pcall(fn)
		return if ok then nil else tostring(err)
	end
	local function isRefused(err: string?, what: string)
		assert(
			err ~= nil and string.find(err, "Quad0167", 1, true) ~= nil,
			what .. ": refused with Quad0167, got " .. tostring(err)
		)
	end

	-- (a) nested window inside a mount walk
	do
		local host = mock.Instance.new("Frame")
		local sib = qa.Slot({ F("s") })
		local gp
		local stage, err = "start", nil :: string?
		local lst = listThat("l", function()
			sib:Add(qa.Slot({ F("n") })) -- a sibling already walked: allowed; opens a window over sib -> gp
			stage = "sibling-added"
			err = refusal(function()
				gp:Add(F("bad"))
			end)
		end)
		gp = qa.Slot({ sib, lst })
		qa.Dispatch.drive(host, { gp })
		assert(stage == "sibling-added", "(a) the sibling Add went through")
		isRefused(err, "(a) ancestor Add after a nested window closed")
		assert(
			names(gp) == "s,n,l" and gp.Length:Get() == 3 and #host:GetChildren() == 3,
			"(a) mounted whole, the ancestor as built: " .. names(gp)
		)
		assert(not gp._materializing and not sib._materializing, "(a) flags down after the mount")
		gp:Add(F("after"))
		assert(gp.Length:Get() == 4, "(a) the ancestor is usable after the mount")
	end
	-- (b) Replace with a Slot on a mounted Slot: the new Slot's first updateFn may not touch the grandparent
	do
		local host = mock.Instance.new("Frame")
		local p = qa.Slot({ F("x") })
		local gp = qa.Slot({ p, F("y"), F("z") })
		qa.Dispatch.drive(host, { gp })
		local err: string? = nil
		local c = listThat("c", function()
			err = refusal(function()
				gp:Remove(2)
			end)
		end)
		p:Replace(1, c)
		isRefused(err, "(b) grandparent Remove from a Replace's attach window")
		assert(
			names(gp) == "c,y,z" and gp.Length:Get() == 3 and #host:GetChildren() == 3,
			"(b) the replace finished, the grandparent kept its element: " .. names(gp)
		)
		assert(not p._materializing and not gp._materializing, "(b) flags down")
		-- the same through a State element whose value becomes a Slot
		local host2 = mock.Instance.new("Frame")
		local st = qa.Source(F("x") :: any)
		local p2 = qa.Slot({ st })
		local gp2 = qa.Slot({ p2, F("y"), F("z") })
		qa.Dispatch.drive(host2, { gp2 })
		local err2: string? = nil
		st:Set(listThat("c", function()
			err2 = refusal(function()
				gp2:Remove(2)
			end)
		end))
		isRefused(err2, "(b) grandparent Remove from a State element's swap to a Slot")
		assert(
			gp2.Length:Get() == 3 and #host2:GetChildren() == 3 and gp2:Get(2).Name == "y",
			"(b) State element: the grandparent kept its element"
		)
	end
	-- (c) Replace with a Slot on a Slot that is materialized but not mounted yet (it is arriving in a Splice batch)
	do
		local host = mock.Instance.new("Frame")
		local p = qa.Slot({ F("p0") })
		qa.Dispatch.drive(host, { p })
		local first = qa.Slot({ F("f0") })
		local err: string? = nil
		local second = listThat("s", function()
			first:Replace(
				1,
				listThat("r", function()
					err = refusal(function()
						first:Add(F("bad"))
					end)
				end)
			)
		end)
		p:Splice(2, 0, first, second)
		isRefused(err, "(c) CRUD on the owner of a Slot being attached before its mount")
		assert(
			names(p) == "p0,r,s" and p.Length:Get() == 3 and #host:GetChildren() == 3,
			"(c) the batch finished as asked: " .. names(p)
		)
	end
	print("PASS")
end

print()
print(
	"=== Q76 (2026-10-15) — :List 통째 교체·섞인 교체: 최종 상태와 호출 횟수(호출 순서는 계약 아님) ==="
)
do
	local function items(ids)
		local t = {}
		for i, id in ids do
			t[i] = { id = id }
		end
		return t
	end
	local ids0 = {}
	for i = 1, 200 do
		ids0[i] = "old" .. i
	end
	local data = q.Source(items(ids0))
	local s = Slot()
	local calls, gone, frames = {}, {}, {}
	s:List(data, function(ctx)
		if ctx.Item == q.KeyGone then
			table.insert(gone, ctx.Prev.Name)
			return nil
		end
		local id = ctx.Item.id
		calls[id] = (calls[id] or 0) + 1
		if ctx.Prev then
			return ctx.Prev
		end
		local f = Instance.new("Frame")
		f.Name = id
		frames[id] = f
		return f
	end, function(item)
		return item.id
	end)
	local parent = Instance.new("Folder")
	dispatch.drive(parent, { s })
	-- full replace: every key new
	local ids1 = {}
	for i = 1, 200 do
		ids1[i] = "new" .. i
	end
	table.clear(calls)
	data:Set(items(ids1))
	assert(#gone == 200, "each gone key asked once: " .. #gone)
	local seenGone = {}
	for _, name in gone do
		assert(not seenGone[name], "gone twice: " .. name)
		seenGone[name] = true
	end
	for i = 1, 200 do
		assert(calls["new" .. i] == 1, "each item called once")
		assert(s:Get(i) == frames["new" .. i], "data order kept at " .. i)
		assert(frames["old" .. i].Parent == nil, "old element destroyed")
	end
	assert(s.Length:Get() == 200 and childCount(parent) == 200, "200 mounted")
	-- mixed: keep evens of new, drop odds, insert fresh ones between, reverse
	table.clear(gone)
	table.clear(calls)
	local ids2 = {}
	for i = 200, 2, -2 do
		table.insert(ids2, "new" .. i)
		table.insert(ids2, "mid" .. i)
	end
	data:Set(items(ids2))
	assert(#gone == 100, "the 100 odd keys gone: " .. #gone)
	for k, id in ids2 do
		assert(calls[id] == 1, "called once: " .. id)
		assert(s:Get(k) == frames[id], "mixed order at " .. k)
	end
	assert(s.Length:Get() == 200 and childCount(parent) == 200, "200 after mixed")
	print("PASS")
end

print()
print("=== slot:Lazy (2026-10-15) — 처음 꽂힐 때 한 번 짓기 ===")
do
	local function raises(code, f)
		local ok, err = pcall(f)
		assert(not ok and string.find(tostring(err), code, 1, true), `expected {code}, got {tostring(err)}`)
	end
	-- 1. not built at install; built at the first mount; not rebuilt on remount (one shot, reuse)
	local calls, built = 0, nil
	local d = Slot():Lazy(function()
		calls += 1
		built = Instance.new("Frame")
		return built
	end)
	assert(calls == 0, "not built at install")
	local parent = Instance.new("Folder")
	local src = q.Source(d)
	dispatch.drive(parent, { src })
	assert(calls == 1 and childCount(parent) == 1 and d:Get(1) == built and d.Length:Get() == 1, "built once at mount")
	src:Set(nil)
	assert(childCount(parent) == 0, "unmounted")
	local other = Instance.new("Folder")
	dispatch.drive(other, { d })
	assert(
		calls == 1 and childCount(other) == 1 and d:Get(1) == built,
		"remounted elsewhere: the same element, fn not run again"
	)

	-- 2. runs inside the parent's drive: after the component body filled a value, after a PreRef on the same parent
	local filled, seen = nil, nil
	local order = {}
	local function Window(children)
		local root = Instance.new("Frame")
		filled = "handle"
		local r = q.PreRef(nil)
		r:Callback(function(inst)
			if inst ~= nil then
				table.insert(order, "preref")
			end
		end)
		dispatch.drive(root, { children, r })
		return root
	end
	Window(Slot():Lazy(function()
		seen = filled
		table.insert(order, "fn")
		return Instance.new("Frame")
	end))
	assert(seen == "handle", "fn sees what the component body filled")
	assert(order[1] == "preref" and order[#order] == "fn", "PreRef pre-pass first: " .. table.concat(order, ","))

	-- 3. a Slot of several; nil = empty; inside a manual Slot (nested)
	local many = Slot():Lazy(function()
		return Slot({ Instance.new("Frame"), Instance.new("Frame"), Instance.new("Frame") })
	end)
	local empty = Slot():Lazy(function()
		return nil
	end)
	local p3 = Instance.new("Folder")
	dispatch.drive(p3, { Slot({ Instance.new("Frame"), many, empty }) })
	assert(childCount(p3) == 4 and many.Length:Get() == 3 and empty.Length:Get() == 0, "nested, several, empty")

	-- 4. install on an already mounted (empty) Slot builds now
	local late = Slot()
	local p4 = Instance.new("Folder")
	dispatch.drive(p4, { late })
	late:Lazy(function()
		return Instance.new("Frame")
	end)
	assert(childCount(p4) == 1 and late.Length:Get() == 1, "install on a mounted Slot builds at once")

	-- 5. the built element goes with the tree (owned, like any :Single element)
	local b5
	local p5 = Instance.new("Frame")
	dispatch.drive(p5, { Slot():Lazy(function()
		b5 = Instance.new("Frame")
		return b5
	end) })
	q.dispose(p5)
	assert(b5.Parent == nil, "built element torn down with its owner tree")

	-- 6. gates: fn type, one value only, install rules and the CRUD lock shared with :List/:Single
	raises("Quad0271", function()
		Slot():Lazy(42 :: any)
	end)
	local two = Slot():Lazy(function()
		return Instance.new("Frame"), Instance.new("Frame")
	end :: any)
	raises("Quad0272", function()
		dispatch.drive(Instance.new("Folder"), { two })
	end)
	local once = Slot():Lazy(function()
		return nil
	end)
	raises("Quad0148", function()
		once:Lazy(function()
			return nil
		end)
	end)
	raises("Quad0148", function()
		once:Single(q.Source(1))
	end)
	raises("Quad0166", function()
		once:Add(Instance.new("Frame"))
	end)
	raises("Quad0149", function()
		Slot({}):Lazy(function()
			return nil
		end)
	end)

	-- 7. q.None is empty content like nil - and the public type accepts it (strict)
	-- Ref: 2026-10-16 code review
	local noneSlot = Slot():Lazy(function()
		return q.None
	end)
	local p7 = Instance.new("Folder")
	dispatch.drive(p7, { noneSlot })
	assert(childCount(p7) == 0 and noneSlot.Length:Get() == 0, "None = empty")
	-- 8. fn returning an element mounted elsewhere: Quad0156 names the :Lazy cause
	-- Ref: 2026-10-16 code review
	local taken = Instance.new("Frame")
	dispatch.drive(Instance.new("Folder"), { Slot({ taken }) })
	local okDup, errDup = pcall(function()
		dispatch.drive(Instance.new("Folder"), { Slot():Lazy(function()
			return taken
		end) })
	end)
	assert(
		not okDup
			and string.find(tostring(errDup), "a :Lazy fn returning an element already mounted elsewhere", 1, true),
		"Quad0156 names :Lazy: " .. tostring(errDup)
	)
	print("PASS")
end

print(
	"=== 2026-11-08 audit — Replace unbinds the old element's Length observer first (like Remove): a cleanup that grows a Slot nested in the replaced one no longer recomputes a vacated element ==="
)
do
	for _, useReplace in { false, true } do
		local outer = q.Slot()
		local old = q.Slot()
		local inner = q.Slot()
		local x = Instance.new("Frame")
		local y = Instance.new("Frame")
		q.Dispatch.drive(x, {
			q.OnDestroyed(function()
				inner:Add(y) -- inner is still alive: old's destroy loop has not reached it yet
			end),
		})
		old:Add(x)
		old:Add(inner)
		outer:Add(old)
		local host = Instance.new("Folder")
		q.Dispatch.drive(host, { outer })
		local ok, err = pcall(function()
			if useReplace then
				outer:Replace(1, Instance.new("Frame"))
			else
				outer:Remove(1)
			end
		end)
		assert(ok, (if useReplace then "Replace" else "Remove") .. ": " .. tostring(err))
		assert(outer.Length:Get() == 1 or not useReplace, "the replacement fills the position")
	end
	print("PASS")
end

print("=== ALL PASS ===")
