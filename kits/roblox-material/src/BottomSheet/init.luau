--!strict
--[[
	Bottom sheets (Material 3) - Compose material3 (androidx/androidx@40ff481 compose/material3/material3/src/commonMain/
	kotlin/androidx/compose/material3/): the standard sheet `BottomSheetScaffold` (BottomSheetScaffold.kt) and the modal
	sheet `ModalBottomSheet` (ModalBottomSheet.kt + BottomSheet.kt), both driven by a `SheetState` (SheetDefaults.kt) -
	m3.material.io/components/bottom-sheets.

	    Material.BottomSheetScaffold({ SheetContent = slot, Content = page })     -- docked in a host, no scrim
	    Material.ModalBottomSheet.open({ Children = slot })                        -- over a scrim, in the Overlay
	    Material.SheetState({ InitialValue = "Hidden" })                           -- Hidden / PartiallyExpanded / Expanded

	Files: Sheet (the shared surface: anchors, drag, handle) / Scaffold / Modal. The state lives in Sheet/State.luau (the
	side sheets share it), the drag + motion driver in Sheet/Slide.luau, the anchor math in Sheet/Anchored.luau.
]]

local ScaffoldM = require("@self/Scaffold")
local ModalM = require("@self/Modal")
local Quad = require("./Quad")

export type ScaffoldProps = ScaffoldM.Props
export type ModalOptions = ModalM.OpenOptions
export type ModalHandle = ModalM.Handle

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Scaffold = ScaffoldM(q)
local Modal = ModalM(q)

return {
	BottomSheetScaffold = Scaffold,
	ModalBottomSheet = Modal,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
