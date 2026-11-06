--!strict
-- Task 2.3 probe template — the VIEW slot = q.Ref (forms ii/iii) or q.RefView (form i); the HEAD slot = how q is obtained.
local Quad = require("../luau_packages/quad_base")
local QuadRoblox = require("../src").QuadRoblox
local q = Quad.NewModule():UseProvider(QuadRoblox):UseProvider(QuadRoblox)
local QT = require("../luau_packages/quad_types")
local function _f()
	local r1 = q.Ref<<Frame?>>(nil) -- line 6: explicit T
	local _a: Frame? = r1.Value -- line 7
	local _b: TextLabel? = r1.Value -- line 8: NEG (T = Frame? must not widen)
	local r2 = q.Ref(1) -- line 9: inferred T
	local _c: string = r2.Value -- line 10: NEG (T = number)
	local _d: QT.Ref<string> = q.Ref(1) -- line 11: NEG
	local o = q.RefView.asOut(r1) -- line 12
	local _e: Frame? = o.Value -- line 13
	local _g: TextLabel? = o.Value -- line 14: NEG
	local i = q.RefView.asIn(r1) -- line 15
	i:Set(Instance.new("Frame")) -- line 16
	i:Set(Instance.new("TextLabel")) -- line 17: NEG
	local _h = q.RefView.asOut(1) -- line 18: NEG (not a Ref)
	local _k: QT.RefOut<GuiObject?> = q.RefView.asOut(r1) -- line 19: covariant widening of the read view
	local _l: QT.RefIn<TextLabel?> = q.RefView.asIn(r1) -- line 20: NEG (contravariant: Frame? sink is not a TextLabel? sink)
	local _hole: string = q.Ref -- line 21: NEG (the constructor is not a string — a never-typed field would pass)
end
-- H10-3 triggers on the receiver itself
local q0 = q
if q0 == q and q0.Ref then end -- line 25: equality refinement
local function build(m: typeof(q)) return m.Version end
local _v = q:GetOrCreate("k", build) -- line 27: generic Self
local _neg: string = 1 -- line 28: negative control
return _f
