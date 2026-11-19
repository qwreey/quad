--!strict
--[[
	Date pickers (Material 3): docked calendar, date-range calendar, modal dialog (with text-input mode).

	    local DatePicker = Material.DatePicker
	    DatePicker.Docked({ Value = date })                          -- Source<Date?>, calendar in place
	    DatePicker.RangeDocked({ Start = s, End = e })
	    DatePicker.Modal.open({ Value = date, OnConfirm = save })    -- through the Overlay
	    DatePicker.Calendar                                          -- the pure date math (no engine)

	All date math (leap years, weekdays, month grids, clamping, parsing, formatting) lives in Calendar.luau and is
	covered by test/spec.pure.calendar.luau; the UI never computes a date itself. Dates are the frozen
	`Calendar.Date = { Year, Month, Day }` tables; compare them with `Calendar.equals`.
	Time zones: there is none in the UI - "today" is `Calendar.today(nil, UtcOffset)` (UTC + the offset you pass in
	seconds) or the `Today` prop. The module never reads the machine's time zone.

	Files: Calendar (math) / Strings (locale texts) / View (visible month + grid State) / Chip (round cell, 3
	instances) / MonthView (weekday row + 42 persistent day cells + keyboard) / YearView (windowed year grid) /
	(the shared ../GlyphButton) / Body (header + month + years) / Status (what a cell looks like) / Docked / RangeDocked /
	InputMode / Modal.
]]

local DockedM = require("@self/Docked")
local RangeDockedM = require("@self/RangeDocked")
local ModalM = require("@self/Modal")
local Calendar = require("@self/Calendar")
local Quad = require("./Quad")

export type Date = Calendar.Date
export type Locale = DockedM.Locale
export type DockedProps = DockedM.Props
export type RangeDockedProps = RangeDockedM.Props
export type ModalOptions = ModalM.OpenOptions

-- stylua: ignore start
local function build(q: Quad.Q)
-- stylua: ignore end
local Docked = DockedM(q)
local RangeDocked = RangeDockedM(q)
local Modal = ModalM(q)

return {
	Docked = Docked,
	RangeDocked = RangeDocked,
	Modal = Modal,
	Calendar = Calendar,
}
-- stylua: ignore start
end

return function(q: Quad.Q): typeof(build(nil :: any))
	return q:GetOrCreate(build, build)
end
-- stylua: ignore end
