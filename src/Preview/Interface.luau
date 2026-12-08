--!strict
-- UI modifiers shown by cloning them onto sample elements, so the engine renders the real thing.
local Draw = require(script.Parent.Draw)
local Sketch = require(script.Parent.Sketch)
local Interface = {}
local SLATE = Color3.fromRGB(70, 78, 94)

local function udim(value: UDim): string
	return `{Draw.Number(value.Scale)}, {Draw.Number(value.Offset)}`
end
-- A 480 x 372 sample screen drawn at one third size, so real-world offsets stay in proportion.
local function stage(board: Draw.Board): Frame
	local outer = Draw.Box(board.canvas, 20, 14, 160, 124, board.text, 0.94)
	outer.ClipsDescendants = true
	Draw.Stroke(outer, board.text, 1, 0.7)
	local inner = Instance.new("Frame")
	inner.Name = "Screen"
	inner.Size = UDim2.fromOffset(480, 372)
	inner.BackgroundTransparency = 1
	inner.Parent = outer
	local scale = Instance.new("UIScale")
	scale.Scale = 1 / 3
	scale.Parent = inner
	return inner
end
local function tile(parent: Instance, index: number, size: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.Name = "Item" .. tostring(index)
	frame.LayoutOrder = index
	frame.Size = size
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = Color3.fromHSV((index * 0.13) % 1, 0.55, 0.9)
	frame.Parent = parent
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.SourceSansSemibold
	label.Text = tostring(index)
	label.TextSize = 30
	label.TextColor3 = Draw.INK
	label.Parent = frame
	return frame
end
local function clone<T>(item: T & Instance, parent: Instance): T
	local copy = item:Clone()
	assert(copy, `{item.ClassName} is not Archivable`)
	copy.Parent = parent
	return copy
end

local function gradient(source: Instance): Sketch.Plan
	local item = source :: UIGradient
	return {
		draw = function(board: Draw.Board)
			Draw.Checker(board.canvas, 20, 24, 160, 96, 12)
			local sample = Draw.Box(board.canvas, 20, 24, 160, 96, Color3.new(1, 1, 1))
			Draw.Stroke(sample, board.text, 1, 0.6)
			clone(item, sample)
			local count = #item.Color.Keypoints
			Draw.Caption(board, item.Name, `{count} colours · {Draw.Number(item.Rotation)}°`)
		end,
	}
end
local function stroke(source: Instance): Sketch.Plan
	local item = source :: UIStroke
	return {
		draw = function(board: Draw.Board)
			local panel = Draw.Box(board.canvas, 40, 24, 120, 54, SLATE)
			Draw.Round(panel, 10)
			clone(item, panel).ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			local label = Draw.Text(board.canvas, "Aa", 40, 90, 120, 48, board.text, { size = 46, bold = true })
			clone(item, label).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
			Draw.Caption(board, item.Name, `Thickness {Draw.Number(item.Thickness)} · {item.LineJoinMode.Name}`)
		end,
	}
end
local function corner(source: Instance): Sketch.Plan
	local item = source :: UICorner
	return {
		draw = function(board: Draw.Board)
			clone(item, Draw.Box(board.canvas, 36, 22, 128, 104, Draw.COOL))
			Draw.Caption(board, item.Name, `Radius {udim(item.CornerRadius)}`)
		end,
	}
end
local function layout(source: Instance, detail: string, fill: (Frame) -> ()): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			local screen = stage(board)
			fill(screen)
			clone(source, screen)
			Draw.Caption(board, source.Name, detail)
		end,
	}
end
local function tiles(count: number, size: UDim2): (Frame) -> ()
	return function(screen: Frame)
		for index = 1, count do
			tile(screen, index, size)
		end
	end
end
local function padding(source: Instance): Sketch.Plan
	local item = source :: UIPadding
	return layout(
		source,
		`L {udim(item.PaddingLeft)} · T {udim(item.PaddingTop)} · R {udim(item.PaddingRight)} · B {udim(
			item.PaddingBottom
		)}`,
		tiles(1, UDim2.fromScale(1, 1))
	)
end
local function flexItem(source: Instance): Sketch.Plan
	local item = source :: UIFlexItem
	return {
		draw = function(board: Draw.Board)
			local screen = stage(board)
			local list = Instance.new("UIListLayout")
			list.FillDirection = Enum.FillDirection.Horizontal
			list.SortOrder = Enum.SortOrder.LayoutOrder
			list.Padding = UDim.new(0, 12)
			list.Parent = screen
			for index = 1, 3 do
				local child = tile(screen, index, UDim2.new(0, 100, 1, 0))
				-- The middle item carries the flex settings; its neighbours show what it yields to.
				if index == 2 then
					clone(item, child)
				end
			end
			Draw.Caption(board, item.Name, `{item.FlexMode.Name} · item 2 of 3`)
		end,
	}
end
-- One sample element inside the screen, with the modifier applied to it.
local function applied(source: Instance, detail: string, size: UDim2, text: string?): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			local screen = stage(board)
			local sample = Instance.new("TextLabel")
			sample.AnchorPoint = Vector2.new(0.5, 0.5)
			sample.Position = UDim2.fromScale(0.5, 0.5)
			sample.Size = size
			sample.BorderSizePixel = 0
			sample.BackgroundColor3 = if text then SLATE else Draw.COOL
			sample.Font = Enum.Font.SourceSansSemibold
			sample.Text = text or ""
			sample.TextColor3 = Draw.PAPER
			sample.TextScaled = text ~= nil
			sample.Parent = screen
			clone(source, sample)
			Draw.Caption(board, source.Name, detail)
		end,
	}
end
local function scale(source: Instance): Sketch.Plan
	local item = source :: UIScale
	return {
		draw = function(board: Draw.Board)
			local panel = Draw.Panel(board)
			-- The outline is the element at scale 1.
			Draw.Stroke(Draw.Box(panel, 62, 47, 56, 40), board.text, 1, 0.4)
			local sample = Draw.Box(panel, 90, 67, 56, 40, Draw.COOL, 0.25)
			sample.AnchorPoint = Vector2.new(0.5, 0.5)
			clone(item, sample)
			Draw.Caption(board, item.Name, `Scale {Draw.Number(item.Scale)}`)
		end,
	}
end

-- The pixel size a Path2D's UDim2 points are measured against.
local function basis(item: Path2D): Vector2
	local parent = item.Parent
	if parent and parent:IsA("GuiObject") then
		local ok, size = pcall(function(): Vector2
			return parent.AbsoluteSize
		end)
		if ok and size.X > 0 and size.Y > 0 then
			return size
		end
	end
	return Vector2.new(200, 200)
end
local function pixels(value: UDim2, size: Vector2): Vector2
	return Vector2.new(value.X.Scale * size.X + value.X.Offset, value.Y.Scale * size.Y + value.Y.Offset)
end
-- Samples a Path2D's cubic spline. Returns the curve and its control positions, in pixels.
function Interface.Spline(
	controls: { { Position: UDim2, LeftTangent: UDim2, RightTangent: UDim2 } },
	size: Vector2,
	closed: boolean
): ({ Vector2 }, { Vector2 })
	local anchors: { Vector2 } = {}
	for _, control in controls do
		table.insert(anchors, pixels(control.Position, size))
	end
	local curve: { Vector2 } = {}
	local last = if closed and #controls > 2 then #controls else #controls - 1
	for index = 1, last do
		local following = index % #controls + 1
		local p0, p3 = anchors[index], anchors[following]
		local p1 = p0 + pixels(controls[index].RightTangent, size)
		local p2 = p3 + pixels(controls[following].LeftTangent, size)
		for step = if index == 1 then 0 else 1, 12 do
			local t = step / 12
			local u = 1 - t
			table.insert(curve, p0 * (u * u * u) + p1 * (3 * u * u * t) + p2 * (3 * u * t * t) + p3 * (t * t * t))
		end
	end
	return curve, anchors
end
local function path(source: Instance): Sketch.Plan
	local item = source :: Path2D
	return {
		draw = function(board: Draw.Board)
			local ok, controls = pcall(function(): { any }
				return item:GetControlPoints()
			end)
			local count = if ok then #controls else 0
			if count < 2 then
				Draw.Text(board.canvas, "No path yet", 12, 50, 176, 50, board.text, { size = 24, transparency = 0.5 })
			else
				local curve, anchors = Interface.Spline(controls, basis(item), item.Closed)
				local low, high = curve[1], curve[1]
				for _, point in curve do
					low, high = low:Min(point), high:Max(point)
				end
				for _, point in anchors do
					low, high = low:Min(point), high:Max(point)
				end
				-- Fit the path's bounds into the picture area, keeping its proportions.
				local span = high - low
				local zoom = math.min(160 / math.max(span.X, 1), 120 / math.max(span.Y, 1))
				local origin = Vector2.new(100, 77) - (low + high) / 2 * zoom
				local function place(point: Vector2): Vector2
					return origin + point * zoom
				end
				local placed: { Vector2 } = {}
				for _, point in curve do
					table.insert(placed, place(point))
				end
				Draw.Path(board.canvas, placed, item.Color3, math.clamp(item.Thickness, 1, 6))
				for _, point in anchors do
					Draw.Disc(board.canvas, place(point), 4, board.text, 0.2)
				end
			end
			Draw.Caption(board, item.Name, `{count} control points{if item.Closed then " · closed" else ""}`)
		end,
	}
end
local plans: { [string]: (Instance) -> Sketch.Plan } = {
	UIGradient = gradient,
	UIStroke = stroke,
	UICorner = corner,
	UIListLayout = function(source: Instance): Sketch.Plan
		local item = source :: UIListLayout
		return layout(
			source,
			`{item.FillDirection.Name} · padding {udim(item.Padding)}`,
			tiles(6, UDim2.fromOffset(100, 60))
		)
	end,
	UIGridLayout = function(source: Instance): Sketch.Plan
		local item = source :: UIGridLayout
		return layout(
			source,
			`Cell {udim(item.CellSize.X)} × {udim(item.CellSize.Y)}`,
			tiles(6, UDim2.fromOffset(100, 60))
		)
	end,
	UITableLayout = function(source: Instance): Sketch.Plan
		return layout(source, "Table of 3 × 3", function(screen: Frame)
			for row = 1, 3 do
				local line = Instance.new("Frame")
				line.Name = "Row" .. tostring(row)
				line.LayoutOrder = row
				line.Size = UDim2.new(1, 0, 0, 70)
				line.BackgroundTransparency = 1
				line.Parent = screen
				for column = 1, 3 do
					tile(line, (row - 1) * 3 + column, UDim2.fromOffset(100, 60))
				end
			end
		end)
	end,
	UIPageLayout = function(source: Instance): Sketch.Plan
		return layout(source, "First of 3 pages", tiles(3, UDim2.fromScale(1, 1)))
	end,
	UIPadding = padding,
	UIFlexItem = flexItem,
	UIAspectRatioConstraint = function(source: Instance): Sketch.Plan
		local item = source :: UIAspectRatioConstraint
		return applied(source, `Ratio {Draw.Number(item.AspectRatio)}`, UDim2.fromScale(0.9, 0.9))
	end,
	UISizeConstraint = function(source: Instance): Sketch.Plan
		local item = source :: UISizeConstraint
		return applied(
			source,
			`Min {Draw.Number(item.MinSize.X)} × {Draw.Number(item.MinSize.Y)} · Max {Draw.Number(item.MaxSize.X)} × {Draw.Number(
				item.MaxSize.Y
			)}`,
			UDim2.fromScale(1, 1)
		)
	end,
	UITextSizeConstraint = function(source: Instance): Sketch.Plan
		local item = source :: UITextSizeConstraint
		return applied(
			source,
			`Text {Draw.Number(item.MinTextSize)} to {Draw.Number(item.MaxTextSize)} px`,
			UDim2.fromScale(0.9, 0.9),
			"Aa"
		)
	end,
	UIScale = scale,
	Path2D = path,
}
function Interface.Supports(instance: Instance): boolean
	return plans[instance.ClassName] ~= nil
end
function Interface.Plan(instance: Instance): Sketch.Plan
	return plans[instance.ClassName](instance)
end
return Interface
