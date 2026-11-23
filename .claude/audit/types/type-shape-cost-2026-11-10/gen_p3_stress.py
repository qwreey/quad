#!/usr/bin/env python3
"""Item 3 stress: N `do` blocks of unannotated Compute / Observer callbacks, receivers, and Operator factories through
Apply — every place StateData<T> appears. usage: gen_p3_stress.py <N>"""
import sys
from pathlib import Path

N = int(sys.argv[1])
D = Path(__file__).resolve().parent / "p3"
head = """--!strict
local QT = require("../../../../quad-types/src")
local q: QT.Quad = nil :: any
local src: QT.Source<number> = nil :: any
local other: QT.Source<number> = nil :: any
local opt: QT.Source<number?> = nil :: any
local Op = q.Operator
"""
unit = """do
	local a: QT.State<number> = src:Compute(function(self, prev) return self:Get() + {i} end)
	local b: QT.State<string> = a:Compute(function(self, prev, d: QT.State<number>) return tostring(self:Get() + d:Get()) end, other)
	local o = b:Observer(function(t) local s: string = t:Get() end)
	local c: QT.State<number> = src:Depend(other):Apply(Op.Sum({i}, other))
	local e: QT.State<number> = opt:Apply(Op.Alternative({i}))
	local g: QT.State<number> = c:Gate(function(emit) return function() end end)
end
"""
body = "".join(unit.replace("{i}", str(i)) for i in range(N))
(D / f"real-stress-{N}.luau").write_text(head + body + "local dead: QT.State<string> = src -- NEG checker alive\n")
print("ok")
