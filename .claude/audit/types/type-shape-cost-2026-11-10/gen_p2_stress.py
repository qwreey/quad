#!/usr/bin/env python3
"""Item 2 stress probe against the installed quad-types: N `do` blocks of `:` chains over every listed method table.
One NEG line at the end proves the checker is alive. usage: gen_p2_stress.py <N>"""
import sys
from pathlib import Path

N = int(sys.argv[1])
D = Path(__file__).resolve().parent / "p2"
head = """--!strict
local QT = require("../../../../quad-types/src")
local q: QT.Quad = nil :: any
local b: QT.Blocker = nil :: any
local src: QT.Source<number> = nil :: any
local o: QT.Observer = nil :: any
local e: QT.Effect = nil :: any
local tg: QT.TimedGate = nil :: any
local gh: QT.GateHandle = nil :: any
local ctx: QT.Context = nil :: any
local pn: QT.Provider<number> = nil :: any
local tag: QT.Tag = nil :: any
local attr: QT.Attr = nil :: any
local m: QT.Modifier = nil :: any
"""
unit = """do
	local x1: QT.Blocker = b:On():Off():OffWithoutEmit():On()
	local x2: QT.Observer = o:Subscribe():WeakUnsubscribe():Unsubscribe()
	local x3: QT.Effect = e:Rerun():Subscribe():WeakSubscribe()
	local x4: QT.Context = ctx:Set(pn, {i}):Set(pn, 2)
	local x5: number = ctx:Get(pn)
	local x6: QT.Source<number> = src:Set({i}):SetIfChanged(2):SetAndDispose(3):Emit()
	local x7: QT.Tag = tag:Added("a"):Removed("b"):Added("c")
	local x8 = attr:NameMap()
	tg:Flush()
	gh:Cancel()
	local x9 = m:Peek<<number>>("k")
	local x10: QT.State<number> = src:Apply(b)
end
"""
body = "".join(unit.replace("{i}", str(i)) for i in range(N))
(D / f"real-stress-{N}.luau").write_text(head + body + 'local dead: number = b:On() -- NEG checker alive\n')
print("ok")
