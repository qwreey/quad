--!strict
-- H10-3 current-tree probe (scratch, audit 2026-11-06): provider chain, double pass, the two failure triggers.
local Quad = require("../luau_packages/quad_base")
local QuadRoblox = require("../src").QuadRoblox

local q = Quad.NewModule():UseProvider(QuadRoblox)
local q2 = q:UseProvider(QuadRoblox) -- double pass through the generic UseProvider
local _t = q2.Tag("a", "b") -- line 8: fine
local _bad = q2.Tag(123) -- line 9: NEG — wrong arg type (setmetatable form: was unchecked in 1.69, check 1.70.1)
local _ctx = q2.Context()
local _p = q2.Context.Provider("x")
local _hole: string = q2.Tag -- line 12: NEG — a callable namespace is not a string
-- trigger 1: equality refinement on an unannotated local
if q2 == q and q2.Elem then end -- line 14
-- trigger 2: generic Self method whose callback names the receiver type
local function build(m: typeof(q2)) return m.Version end
local _v = q2:GetOrCreate("k", build) -- line 17
local _neg: string = 1 -- line 18: negative control
