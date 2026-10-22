--!strict
--[[
	Side sheets (Material 3) — material-components-android `SideSheetBehavior` / `SideSheetDialog` (material-components/
	material-components-android@60ff094 lib/java/com/google/android/material/sidesheet/; Compose material3 has no side sheet)
	— m3.material.io/components/side-sheets.

	    Material.SideSheet({ Headline = "Filters", Children = slot })              -- standard: docked at the parent's edge
	    Material.ModalSideSheet.open({ Headline = "Details", Children = slot })    -- modal: over a scrim, in the Overlay

	Both use the kit's `SheetState` with the two MDC states (EnabledValues { "Hidden", "Expanded" }) and both take
	`Detached = true` (MDC `Widget.Material3.SideSheet.Detached` / `.Modal.Detached`: 16 px off the edge, all four corners
	16). Files: Surface (the shared sheet: geometry, shape, drag, header) / Standard / Modal.
]]

local StandardM = require("@self/Standard")
local ModalM = require("@self/Modal")
local SurfaceM = require("@self/Surface")
local Quad = require("./Quad")

export type Edge = SurfaceM.Edge
export type Props = StandardM.Props
export type ModalOptions = ModalM.OpenOptions
export type ModalHandle = ModalM.Handle

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Standard = StandardM(q)
local Modal = ModalM(q)
local Surface = SurfaceM(q)

return {
	SideSheet = Standard,
	ModalSideSheet = Modal,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
