--!strict
-- Split / Pane: a window cut into panes. Files | (the work area | Arguments) left to right, the work area cut top /
-- bottom into the editor (a title row only: it does not fold) and a foldable Output. Drag a seam: only the two panes
-- beside it change. Fold Files or Arguments by their header arrow (a left | right fold is a bar; press it to open).
-- "flip arguments" moves the Arguments pane between the right and the bottom (the Axis is a Source; the panes keep
-- their content and each direction keeps its own share). The readout is the SavedLayout the outermost Split writes.
local DevuiM = require("../src")
local q = require("./Quad")
local Devui = DevuiM(q)
local StoryKit = require("./StoryKit")
local Frame = q.Elem "Frame"
local UIFlexItem = q.Elem "UIFlexItem"
local Kids = Devui.Kids

return StoryKit.story({
	controls = {
		ArgumentsShown = true,
	},
	render = function(c)
		local argsShown: q.Source<boolean> = c.ArgumentsShown
		local argsAxis = q.Source<<DevuiM.SplitAxis>>("LeftRight")
		local layout = q.Source(nil :: DevuiM.SplitLayout?)
		local layoutText: q.State<string> = layout:Compute(function(self)
			local saved = self:Get()
			if saved == nil then
				return "(not laid out yet)"
			end
			local parts: { string } = {}
			for key, r in saved.Ratios or {} do
				table.insert(
					parts,
					`{key} {string.format("%.2f", r.LeftRight or 0)}/{string.format("%.2f", r.TopBottom or 0)}`
				)
			end
			for key in saved.Collapsed or {} do
				table.insert(parts, `{key} folded`)
			end
			table.sort(parts)
			return table.concat(parts, ", ")
		end)

		local work = Devui.Split({
			Key = "work",
			Axis = "TopBottom",
			InitialRatio = 0.65,
			First = Devui.Pane({
				Key = "editor",
				Title = "Editor",
				MinSize = Vector2.new(120, 60),
				Children = Kids(Devui.InputText({ Text = "query", Value = q.Source("type here, then flip") })),
			}),
			Second = Devui.Pane({
				Key = "output",
				Title = "Output",
				Collapsible = true,
				Children = Kids(Devui.TextWrapped({ Text = "Fold me with the arrow; the editor takes my room." })),
			}),
		})
		local center = Devui.Split({
			Key = "center",
			Axis = argsAxis,
			InitialRatio = 0.7,
			First = work,
			Second = Devui.Pane({
				Key = "args",
				Title = "Arguments",
				Collapsible = true,
				Visible = argsShown,
				MinSize = Vector2.new(100, 60),
				Children = Kids(Devui.Text({ Text = "an argument panel" })),
			}),
		})
		local root = Devui.Split({
			Key = "main",
			Axis = "LeftRight",
			InitialRatio = 0.25,
			SavedLayout = layout,
			First = Devui.Pane({
				Key = "files",
				Title = "Files",
				Collapsible = true,
				Children = Kids(Devui.Text({ Text = "a.luau" }), Devui.Text({ Text = "b.luau" })),
			}),
			Second = center,
		})

		return Devui.Window({
			Title = "Panes",
			-- a manager of its own: the story's layout does not mix with other stories' windows
			Manager = Devui.WindowManager.new(),
			Position = q.Source(UDim2.fromOffset(20, 20)),
			Size = q.Source(Vector2.new(560, 360)),
			Children = Kids(
				Devui.SameLine({
					Children = Kids(Devui.SmallButton({
						Text = "flip arguments",
						OnClick = function()
							argsAxis:Set(if argsAxis:Get() == "LeftRight" then "TopBottom" else "LeftRight")
						end,
					})),
				}),
				Devui.LabelText({ Label = "Layout", Text = layoutText }),
				-- the split takes the height the rows above leave (Window header "FILLING THE HEIGHT")
				Frame({
					Name = "SplitHost",
					Size = UDim2.new(1, 0, 0, 0),
					BackgroundTransparency = 1,
					UIFlexItem({ FlexMode = Enum.UIFlexMode.Fill }),
					root,
				})
			),
		})
	end,
})
