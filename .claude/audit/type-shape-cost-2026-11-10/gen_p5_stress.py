#!/usr/bin/env python3
"""Item 5 stress: N `do` blocks where a full type flows into a DIFFERENT full type's slot (the comparisons where a
read-write method field is compared invariantly and a `read` one covariantly): Source -> State/StateData, PreRef -> Ref,
Quad & ext -> Quad, a user record with extra fields -> Blocker/Context. usage: gen_p5_stress.py <N>"""
import sys
from pathlib import Path

N = int(sys.argv[1])
D = Path(__file__).resolve().parent / "p5"
head = """--!strict
local QT = require("../../../../quad-types/src")
local q: QT.Quad = nil :: any
local qx: QT.Quad & { Extra: number } = nil :: any
local src: QT.Source<number> = nil :: any
local pre: QT.PreRef<Frame?> = nil :: any
local b: QT.Blocker & { Extra: number } = nil :: any
local ctx: QT.Context & { Extra: number } = nil :: any
local sl: QT.Slot<Instance> = nil :: any
local function takeState(x: QT.State<number>) end
local function takeData(x: QT.StateData<number>) end
local function takeRef(x: QT.Ref<Frame?>) end
local function takeQuad(x: QT.Quad) end
local function takeBlocker(x: QT.Blocker) end
local function takeContext(x: QT.Context) end
local function takeSlot(x: QT.Slot<Instance>) end
"""
unit = """do
	takeState(src)
	takeData(src)
	takeRef(pre)
	takeQuad(qx)
	takeBlocker(b)
	takeContext(ctx)
	takeSlot(sl)
	local s: QT.State<number> = src:Set({i})
	local r: QT.Ref<Frame?> = pre:Callback(function(v) end)
end
"""
body = "".join(unit.replace("{i}", str(i)) for i in range(N))
(D / f"real-stress-{N}.luau").write_text(head + body + "local dead: QT.State<string> = src -- NEG checker alive\n")
print("ok")
