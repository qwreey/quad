#!/usr/bin/env python3
"""Ref view/marker flow probe (scratch, 2026-11-06, user design) — kit q type, real classes, kit gate flags.
Each case is one line; `want` is the expected verdict (E = should be rejected, . = should pass).
Usage: refflow_probe.py <label>
"""
import os, re, subprocess, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
PATH = os.path.join(ROOT, 'kits/roblox-devui/scratch-marker/refflow.luau')
HEAD = '''--!strict
local Quad = require("../src/Quad")
local QT = require("../luau_packages/quad_types")
local q: Quad.Q = nil :: any
local FrameE = q.Elem "Frame"
local fr: Frame = nil :: any
local tl: TextLabel = nil :: any
local outFrame: QT.RefOut<Frame?> = nil :: any
local outGui: QT.RefOut<GuiObject?> = nil :: any
local inFrame: QT.RefIn<Frame?> = nil :: any
local inGui: QT.RefIn<GuiObject?> = nil :: any
local function takeOut(_o: QT.RefOut<GuiObject?>) end
local function takeOutF(_o: QT.RefOut<Frame?>) end
local function takeIn(_i: QT.RefIn<Frame?>) end
local function takeInG(_i: QT.RefIn<GuiObject?>) end
local function takeOutMk(_m: QT.RefOutMarker<GuiObject?>) end
local function takeInMk(_m: QT.RefInMarker<Frame?>) end
local function takeRef(_r: Quad.Ref<Frame?>) end
type OutProps = { read Ref: QT.RefOutMarker<GuiObject?>? }
type InProps = { read Ref: QT.RefInMarker<Frame?>? }
type InPropsReq = { read Ref: QT.RefInMarker<Frame?> }
local function OutComp(_p: OutProps) end
local function InComp(_p: InProps) end
local outMk: QT.RefOutMarker<GuiObject?> = nil :: any
local inMk: QT.RefInMarker<Frame?> = nil :: any
local inMkOpt: QT.RefInMarker<Frame?>? = nil :: any
local inMkGui: QT.RefInMarker<GuiObject?> = nil :: any
local inMkTl: QT.RefInMarker<TextLabel?> = nil :: any
'''
CASES = [
    # F1 RefOutMarker prop -> toRefOut -> read
    ('F1_callback_annot', '.', 'local r = q.Marker.toRefOut(outMk); r:Callback(function(v: GuiObject?) end)'),
    ('F1_callback_bare', '.', 'local r = q.Marker.toRefOut(outMk); r:Callback(function(v) local _g: GuiObject? = v end)'),
    ('F1_callback_bare_narrow', 'E', 'local r = q.Marker.toRefOut(outMk); r:Callback(function(v) local _f: Frame? = v end)'),
    ('F1_callback_narrowParam', 'E', 'local r = q.Marker.toRefOut(outMk); r:Callback(function(v: Frame?) end)'),
    ('F1_value_read', '.', 'local r = q.Marker.toRefOut(outMk); local _g: GuiObject? = r.Value'),
    ('F1_value_narrow', 'E', 'local r = q.Marker.toRefOut(outMk); local _f: Frame? = r.Value'),
    ('F1_unwrap', '.', 'local r = q.Marker.toRefOut(outMk); local _g: GuiObject = r:Unwrap()'),
    ('F1_wait_weak_uncb', '.', 'local r = q.Marker.toRefOut(outMk); local f = function(_v: GuiObject?) end; r:WeakCallback(f); r:Uncallback(f); r:Wait()'),
    ('F1_no_set', 'E', 'local r = q.Marker.toRefOut(outMk); r:Set(fr)'),
    ('F1_consumer_frameRef', '.', 'OutComp({ Ref = q.Ref<<Frame?>>(nil) })'),
    ('F1_consumer_part', 'E', 'OutComp({ Ref = q.Ref<<Part?>>(nil) })'),
    ('F1_toRefOut_source', 'E', 'local _r = q.Marker.toRefOut(q.Source(fr))'),
    # F2 RefInMarker prop -> children array / toRefIn:Set
    ('F2_child_req', '.', 'local _x = FrameE { inMk }'),
    ('F2_child_opt_guard', '.', 'if inMkOpt then local _x = FrameE { inMkOpt } end'),
    ('F2_child_widerBox', '.', 'local _x = FrameE { inMkGui }'),
    ('F2_child_sibling', 'E', 'local _x = FrameE { inMkTl }'),
    ('F2_set_frame', '.', 'q.Marker.toRefIn(inMk):Set(fr)'),
    ('F2_set_nil', '.', 'q.Marker.toRefIn(inMk):Set(nil)'),
    ('F2_set_textlabel', 'E', 'q.Marker.toRefIn(inMk):Set(tl)'),
    ('F2_read_value', 'E', 'local _v = q.Marker.toRefIn(inMk).Value'),
    ('F2_consumer_frameRef', '.', 'InComp({ Ref = q.Ref<<Frame?>>(nil) })'),
    ('F2_consumer_guiRef', '.', 'InComp({ Ref = q.Ref<<GuiObject?>>(nil) })'),
    ('F2_consumer_tlRef', 'E', 'InComp({ Ref = q.Ref<<TextLabel?>>(nil) })'),
    ('F2_body_forward', '.', 'local function C(p: InPropsReq): Frame return FrameE { p.Ref } end'),
    # F3 view -> same view elsewhere
    ('F3_out_cov', '.', 'takeOut(outFrame)'),
    ('F3_out_rev', 'E', 'takeOutF(outGui)'),
    ('F3_in_contra', '.', 'takeIn(inGui)'),
    ('F3_in_rev', 'E', 'takeInG(inFrame)'),
    ('F3_out_to_mk', '.', 'takeOutMk(outFrame)'),
    ('F3_in_to_mk', '.', 'takeInMk(inGui)'),
    ('F3_in_to_child', '.', 'local _x = FrameE { inFrame }'),
    ('F3_out_to_child', 'E', 'local _x = FrameE { outFrame }'),
    ('F3_out_to_fullRef', 'E', 'takeRef(outFrame)'),
    ('F3_mk_to_fullRef', 'E', 'takeRef(outMk)'),
    # F4 full Ref -> views without a cast
    ('F4_out_inline', '.', 'local _o: QT.RefOut<GuiObject?> = q.Ref<<Frame?>>(nil)'),
    ('F4_out_var', '.', 'local r = q.Ref<<Frame?>>(nil); local _o: QT.RefOut<GuiObject?> = r'),
    ('F4_out_same', '.', 'local r = q.Ref<<Frame?>>(nil); local _o: QT.RefOut<Frame?> = r'),
    ('F4_out_wrong', 'E', 'local r = q.Ref<<GuiObject?>>(nil); local _o: QT.RefOut<Frame?> = r'),
    ('F4_in_inline', '.', 'local _i: QT.RefIn<Frame?> = q.Ref<<GuiObject?>>(nil)'),
    ('F4_in_var', '.', 'local r = q.Ref<<GuiObject?>>(nil); local _i: QT.RefIn<Frame?> = r'),
    ('F4_in_wrong', 'E', 'local r = q.Ref<<Frame?>>(nil); local _i: QT.RefIn<GuiObject?> = r'),
    ('F4_preref_out', '.', 'local r = q.PreRef<<Frame?>>(nil); local _o: QT.RefOut<GuiObject?> = r'),
    ('F4_postref_in', '.', 'local r = q.PostRef<<GuiObject?>>(nil); local _i: QT.RefIn<Frame?> = r'),
    ('F4_param_out', '.', 'local r = q.Ref<<Frame?>>(nil); takeOut(r)'),
    ('F4_param_out_inline', '.', 'takeOut(q.Ref<<Frame?>>(nil))'),
    ('F4_param_in_inline', '.', 'takeIn(q.Ref<<GuiObject?>>(nil))'),
]


def main():
    label = sys.argv[1] if len(sys.argv) > 1 else 'now'
    lines = HEAD.rstrip('\n').split('\n')
    lm = {}
    for name, want, code in CASES:
        lines.append(f'do {code} end')
        lm[len(lines)] = (name, want)
    lines.append('return nil')
    open(PATH, 'w').write('\n'.join(lines) + '\n')
    rel = os.path.relpath(PATH, ROOT)
    cmd = ['mise', 'exec', '--', 'luau-lsp', 'analyze', '--flag:LuauSolverV2=true', '--flag:LuauTarjanChildLimit=160000',
           '--flag:LuauSubtypingIterationLimit=100000', '--flag:LuauTypeInferIterationLimit=1000000',
           '--definitions=scripts/roblox-defs/globalTypes.d.luau', '--ignore', '**/luau_packages/**',
           '--ignore', '**/roblox_packages/**', rel]
    p = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    text = p.stdout + p.stderr
    open(f'/tmp/marker-asym-out/refflow-{label}.txt', 'w').write(text)
    errs = {}
    for m in re.finditer(r'^' + re.escape(rel) + r'\((\d+),\d+\): (?:TypeError|SyntaxError): (.*(?:\n(?!\S+\(\d+,\d+\):).*)*)', text, re.M):
        errs.setdefault(int(m.group(1)), []).append(m.group(2).replace('\n', ' ').replace('\t', ''))
    for ln in sorted(errs):
        if ln not in lm:
            print(f'outside cases line {ln}: {errs[ln][0][:200]}')
    bad = 0
    for ln, (name, want) in lm.items():
        got = 'E' if ln in errs else '.'
        ok = got == want
        bad += not ok
        print(f'{"ok " if ok else "XX "} {name:26} want={want} got={got} ' + (errs[ln][0][:160] if ln in errs else ''))
    print(f'mismatches: {bad}/{len(lm)}')


if __name__ == '__main__':
    main()
