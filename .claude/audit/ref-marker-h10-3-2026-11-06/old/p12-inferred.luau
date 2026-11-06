local QuadTypes = require("../luau_packages/quad_types")
local function mk(): QuadTypes.Quad return nil :: any end
local q = mk()
local again = mk()
assert(again == q and q.bindLifetime == nil)
local _neg: string = 1
