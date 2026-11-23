#!/usr/bin/env python3
"""Item 1 probes: RefMarker as intersection (current) vs flat record. Writes p1/<variant>-controls.luau and
p1/<variant>-stress-<N>.luau. Types are copied from quad-types/src/init.luau (Ref<T> verbatim, StripNil verbatim)."""
import sys
from pathlib import Path

D = Path(__file__).resolve().parent / "p1"
D.mkdir(exist_ok=True)
N = int(sys.argv[1]) if len(sys.argv) > 1 else 300

HEAD = """--!strict
type function StripNil(t: type): type
	if t:is("union") then
		local comps: { type } = {}
		for _, c in t:components() do
			if not c:is("nil") then
				table.insert(comps, c)
			end
		end
		if #comps == 1 then
			return comps[1]
		end
		return types.unionof(table.unpack(comps))
	end
	return t
end
type RefCallback<T> = (value: T, ref: Ref<T>) -> ()
type Ref<T> = {
	read __quadRefIn: (T) -> (),
	read __quadRefOut: () -> T,
	read Value: T,
	read Revision: number,
	read Callbacks: { [RefCallback<T> | thread]: true },
	read WeakCallbacks: { [RefCallback<T>]: true },
	Set: <Self>(self: Self, value: T) -> Self,
	Callback: <Self>(self: Self, fn: RefCallback<T>) -> Self,
	WeakCallback: <Self>(self: Self, fn: RefCallback<T>) -> Self,
	Uncallback: <Self>(self: Self, fn: RefCallback<T>) -> Self,
	Wait: <Self>(self: Self, thread: thread?) -> Self,
	Unwrap: (self: any) -> StripNil<T>,
}
type RefOutMarker<T> = { read __quadRefOut: () -> T }
type RefInMarker<T> = { read __quadRefIn: (T) -> () }
"""
VARIANT = {
    "inter": "type RefMarker<T> = RefOutMarker<T> & RefInMarker<T>\n",
    "flat": "type RefMarker<T> = { read __quadRefOut: () -> T, read __quadRefIn: (T) -> () }\n",
}
COMMON = """local toRef: <T>(m: RefMarker<T>) -> Ref<T> = nil :: any
local toRefOut: <T>(m: RefOutMarker<T>) -> RefOutMarker<T> = nil :: any
local fr: Ref<Frame?> = nil :: any
local gr: Ref<GuiObject?> = nil :: any
local tr: Ref<TextLabel?> = nil :: any
local mk: RefMarker<Frame?> = nil :: any
"""
CONTROLS = """local ok1: RefMarker<Frame?> = fr -- OK
local n1: RefMarker<GuiObject?> = fr -- NEG invariant (wider T, in side)
local n2: RefMarker<Frame?> = gr -- NEG invariant (wider box, out side)
local n3: RefMarker<Frame?> = tr -- NEG sibling
local n4: RefMarker<Frame?> = {} -- NEG empty table
local n5: RefMarker<Frame?> = { __quadRefOut = function(): Frame? return nil end } -- NEG missing in-phantom
local i1: Ref<Frame?> = toRef(fr) -- OK inferred T = Frame?
local i2: Ref<TextLabel?> = toRef(fr) -- NEG inferred T must stay Frame?
local i3 = toRef(mk)
local i4: Ref<Frame?> = i3 -- OK marker -> Ref keeps T
local i5: Ref<GuiObject?> = i3 -- NEG
local o1: RefOutMarker<GuiObject?> = mk -- OK marker is also an out-marker (covariant)
local mg: RefMarker<GuiObject?> = nil :: any
local o2: RefInMarker<Frame?> = mg -- OK marker is also an in-marker (contravariant)
local o4: RefInMarker<TextLabel?> = mk -- NEG sibling in-marker
local o3: RefInMarker<GuiObject?> = mk -- NEG in-marker of a wider T
local function takeOpt(m: RefMarker<Frame?>?) end
takeOpt(fr) -- OK
takeOpt(gr) -- NEG optional slot still checks
takeOpt(tr) -- NEG
type Bag = { read R: RefMarker<Frame?> }
local b1: Bag = { R = fr } -- OK
local b2: Bag = { R = tr } -- NEG
local function gen<T>(m: RefMarker<T>): T return (nil :: any) end
local g1: Frame? = gen(fr) -- OK
local g2: number = gen(fr) -- NEG
"""


def stress(n):
    lines = []
    for i in range(n):
        lines.append(f"local function f{i}(m: RefMarker<Frame?>, o: RefMarker<GuiObject?>?) end")
        lines.append(f"f{i}(fr, gr)")
        lines.append(f"local v{i}: RefMarker<Frame?> = toRef(fr)")
    lines.append("f0(tr) -- NEG proves the checker is alive")
    return "\n".join(lines) + "\n"


for v, decl in VARIANT.items():
    (D / f"{v}-controls.luau").write_text(HEAD + decl + COMMON + CONTROLS)
    (D / f"{v}-stress-{N}.luau").write_text(HEAD + decl + COMMON + stress(N))
print("written", D)
