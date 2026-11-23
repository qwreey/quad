local Quad = require("../luau_packages/quad_base")
local QuadRoblox = require("../src").QuadRoblox
local q = QuadRoblox(Quad.New())
local again = QuadRoblox(q)
local _x = again.bindLifetime
