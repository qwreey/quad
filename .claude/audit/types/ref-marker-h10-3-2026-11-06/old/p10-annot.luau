local QuadTypes = require("../luau_packages/quad_types")
local q: QuadTypes.Quad = nil :: any
local again: QuadTypes.Quad = nil :: any
assert(again == q and q.bindLifetime == nil)
local _neg: string = 1
