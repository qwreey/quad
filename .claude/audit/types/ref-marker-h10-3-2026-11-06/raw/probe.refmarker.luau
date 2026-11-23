-- SCRATCH 2026-11-06 runtime probe (audit ref-marker-h10-3): q.Marker.toRef and the Ref views are identity + brand check.
-- Runs under form i (q.RefView) and forms ii/iii (q.Ref callable table) — pass the form as the first script arg.
local Quad = require("../src")
local q: any = Quad.NewModule()
local form = (... :: any) or "i"
local View = if form == "i" then q.RefView else q.Ref

local function throws(fn: () -> (), needle: string)
	local ok, err = pcall(fn)
	assert(not ok, "expected an error containing " .. needle)
	assert(string.find(tostring(err), needle, 1, true), tostring(err))
	return tostring(err)
end

local r = q.Ref(nil)
assert(q.Marker.toRef(r) == r, "toRef: same value")
assert(View.asOut(r) == r, "asOut: same value")
assert(View.asIn(r) == r, "asIn: same value")
local pre, post = q.PreRef(nil), q.PostRef(nil)
assert(q.Marker.toRef(pre) == pre and View.asOut(post) == post and View.asIn(pre) == pre, "PreRef/PostRef pass the brand")
-- the converted value is the live Ref: writes through the In view are seen through the Out view and the Ref
local seen = nil
View.asOut(r):Callback(function(v) seen = v end)
View.asIn(r):Set(42)
assert(r.Value == 42 and seen == 42, "views share the one Ref")
assert(q.Marker.toRef(r):Unwrap() == 42, "Unwrap through toRef")

-- brand check: plain values, other quad values, and look-alike tables are refused (no wrapping)
local e1 = throws(function() q.Marker.toRef(1) end, "Marker.toRef: expected a Ref (got number)")
throws(function() q.Marker.toRef({ Value = 1, __quadRefAccepts = function() end }) end, "expected a Ref (got table)")
throws(function() q.Marker.toRef(q.Source(1)) end, "expected a Ref")
throws(function() View.asOut(nil) end, "Ref.asOut: expected a Ref (got nil)")
throws(function() View.asIn("x") end, "Ref.asIn: expected a Ref (got string)")
-- blame lands on this file (errorBeforeNearest at the surface level)
assert(string.find(e1, "probe.refmarker", 1, true), "blame names the caller: " .. e1)

-- a Ref from another module instance is still a Ref (the brand lives in quad-base's Brand module, shared)
local other = Quad.NewModule()
local r2 = other.Ref(nil)
assert(q.Marker.toRef(r2) == r2, "cross-instance Ref passes")

if form ~= "i" then
	-- the callable table still constructs Refs
	local r3 = q.Ref(7)
	assert(q.isRef(r3) and r3.Value == 7, "q.Ref(...) through __call builds a Ref")
end
print("probe.refmarker PASS (form " .. form .. ")")
