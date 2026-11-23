--!strict
-- Context flow A: the provider carries the invariant marker; the receiver converts back with q.Marker.toRef.
local Quad = require("../src/Quad")
local QT = require("../luau_packages/quad_types")
local q: Quad.Q = nil :: any

local P = q.Context.Provider<<QT.RefMarker<Frame?>>>("frame")
local ctx = q.Context()
local r = q.Ref<<Frame?>>(nil)
ctx:Set(P, r) -- line 10: same T
ctx:Set(P, q.PreRef<<Frame?>>(nil)) -- line 11: PreRef
ctx:Set(P, q.Ref<<TextLabel?>>(nil)) -- line 12: NEG sibling
ctx:Set(P, q.Ref<<GuiObject?>>(nil)) -- line 13: NEG wider box (invariant)
ctx:Set(P, q.Ref<<Frame>>(nil :: any)) -- line 14: NEG non-optional T (invariant)
ctx:Set(P, 1) -- line 15: NEG number

-- receiver
local m = ctx:Get(P)
local back = q.Marker.toRef(m)
back:Set(Instance.new("Frame")) -- line 20
back:Set(nil) -- line 21
back:Set(Instance.new("TextLabel")) -- line 22: NEG
local v: Frame? = back.Value -- line 23
local u: Frame = back:Unwrap() -- line 24
local w: TextLabel? = back.Value -- line 25: NEG
back:Callback(function(value, _ref)
	local _f: Frame? = value -- line 27
end)
local direct = q.Marker.toRef(r) -- line 29: a full Ref straight in
local _d: QT.Ref<Frame?> = direct -- line 30
local _bad = q.Marker.toRef(1) -- line 31: NEG
local peeked = ctx:Peek(P)
if peeked then
	local _p = q.Marker.toRef(peeked):Unwrap() -- line 34
end
local _neg: string = 1 -- line 36: negative control
return { v, u, w }
