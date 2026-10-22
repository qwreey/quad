--!strict
--[[
	Input widgets (Iris: InputText / InputNum / DragNum / SliderNum / InputVector2 / InputUDim2 / InputColor3).
	Every widget takes its value as a two-way `Source` (an internal one when omitted), `Disabled`, `Style` and a row
	`Modifier`, and returns one row Frame. See the header of each file. Internal helpers (NumberField, the root Common module) are not
	re-exported; NumberFormat is (pure number/colour text helpers).
]]

local InputTextM = require("@self/InputText")
local InputNumM = require("@self/InputNum")
local DragNumM = require("@self/DragNum")
local SliderNumM = require("@self/SliderNum")
local InputVectorM = require("@self/InputVector")
local InputColor3M = require("@self/InputColor3")
local NumberFormat = require("@self/NumberFormat")
local Quad = require("./Quad")

export type InputTextProps = InputTextM.InputTextProps
export type InputNumProps = InputNumM.InputNumProps
export type DragNumProps = DragNumM.DragNumProps
export type SliderNumProps = SliderNumM.SliderNumProps
export type InputVector2Props = InputVectorM.InputVector2Props
export type InputUDim2Props = InputVectorM.InputUDim2Props
export type InputColor3Props = InputColor3M.InputColor3Props

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local InputText = InputTextM(q)
local InputNum = InputNumM(q)
local DragNum = DragNumM(q)
local SliderNum = SliderNumM(q)
local InputVector = InputVectorM(q)
local InputColor3 = InputColor3M(q)

return {
	InputText = InputText,
	InputNum = InputNum,
	DragNum = DragNum,
	SliderNum = SliderNum,
	InputVector2 = InputVector.InputVector2,
	InputUDim2 = InputVector.InputUDim2,
	InputColor3 = InputColor3,
	NumberFormat = NumberFormat,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
