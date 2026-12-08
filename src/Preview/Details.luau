--!strict
-- The card for a class with no dedicated preview: its Explorer icon, class, tags and attributes.
local Draw = require(script.Parent.Draw)
local Sketch = require(script.Parent.Sketch)
local Details = {}
local NEUTRAL = Color3.fromRGB(150, 156, 168)

-- One attribute as short text and the colour of its type.
function Details.Describe(value: unknown): (string, Color3)
	if type(value) == "boolean" then
		return tostring(value), if value then Draw.GOOD else Draw.BAD
	elseif type(value) == "number" then
		return Draw.Number(value), Draw.COOL
	elseif type(value) == "string" then
		return `"{if #value > 16 then value:sub(1, 15) .. "…" else value}"`, Draw.ACCENT
	elseif typeof(value) == "Color3" then
		return Draw.Hex(value :: Color3), value :: Color3
	end
	return typeof(value), NEUTRAL
end
local function chip(parent: Instance, order: number, text: string, color: Color3)
	local label = Instance.new("TextLabel")
	label.LayoutOrder = order
	label.Size = UDim2.fromOffset(0, 15)
	label.AutomaticSize = Enum.AutomaticSize.X
	label.BackgroundColor3 = color
	label.BackgroundTransparency = 0.25
	label.BorderSizePixel = 0
	label.Font = Enum.Font.SourceSansSemibold
	label.TextSize = 12
	label.TextColor3 = Draw.Contrast(color)
	label.Text = text
	Draw.Round(label, 4)
	local inset = Instance.new("UIPadding")
	inset.PaddingLeft, inset.PaddingRight = UDim.new(0, 5), UDim.new(0, 5)
	inset.Parent = label
	label.Parent = parent
end
function Details.Plan(source: Instance): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			-- Studio's Explorer icon, else a generic file mark, else the class initial.
			local function mark(x: number, y: number, size: number)
				if
					not Draw.ClassIcon(board.canvas, source.ClassName, x, y, size)
					and not Draw.Icon(board.canvas, "insert_drive_file", x, y, size, board.text, 0.2)
				then
					Draw.Text(board.canvas, source.ClassName:sub(1, 1), x, y, size, size, board.text, {
						size = size,
						bold = true,
						fit = true,
						transparency = 0.4,
					})
				end
			end
			if board.thumbnail then
				mark(40, 17, 120)
				return
			end
			mark(76, 8, 48)
			Draw.Text(
				board.canvas,
				source.ClassName,
				8,
				60,
				184,
				26,
				board.text,
				{ size = 21, bold = true, fit = true }
			)
			local tags = source:GetTags()
			local attributes = source:GetAttributes()
			local names: { string } = {}
			for name in attributes do
				table.insert(names, name)
			end
			table.sort(names)
			local children = #source:GetChildren()
			Draw.Text(
				board.canvas,
				`{children} child{if children == 1 then "" else "ren"} · {#tags} tag{if #tags == 1 then "" else "s"} · {#names} attribute{if #names
						== 1
					then ""
					else "s"}`,
				8,
				86,
				184,
				18,
				board.text,
				{ size = 14, transparency = 0.35, fit = true }
			)
			-- Tags and attributes wrap as chips; the eight that fit best are enough at a glance.
			local chips = Draw.Box(board.canvas, 10, 108, 180, 36)
			chips.ClipsDescendants = true
			local flow = Instance.new("UIListLayout")
			flow.FillDirection = Enum.FillDirection.Horizontal
			flow.SortOrder = Enum.SortOrder.LayoutOrder
			flow.Padding = UDim.new(0, 4)
			flow.Wraps = true
			flow.Parent = chips
			local order = 0
			for _, tag in tags do
				if order >= 8 then
					break
				end
				order += 1
				chip(chips, order, "#" .. tostring(tag), NEUTRAL)
			end
			for _, name in names do
				if order >= 8 then
					break
				end
				order += 1
				local text, color = Details.Describe(attributes[name])
				chip(chips, order, `{name}: {text}`, color)
			end
			local parent = source.Parent
			Draw.Caption(board, source.Name, if parent then "in " .. parent.Name else "No parent")
		end,
		status = "No dedicated preview for " .. source.ClassName,
	}
end
return Details
