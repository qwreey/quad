local Quad = require("../luau_packages/quad_base")
local QuadRoblox = require("../src").QuadRoblox
local q = QuadRoblox(Quad.New())
local before = q.bindLifetime
local again = QuadRoblox(q)
local foreign = Quad.New()
pcall(function() QuadRoblox(foreign) end)
local _ = again; local _b = before
