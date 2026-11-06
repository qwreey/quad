local Quad = require("../luau_packages/quad_base")
local QuadRoblox = require("../src").QuadRoblox
local q = QuadRoblox(Quad.New())
local before = q.bindLifetime
local again = QuadRoblox(q)
assert(q.bindLifetime == before)
local _ = again
