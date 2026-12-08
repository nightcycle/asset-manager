--!strict
-- Value objects at a glance: a check or cross, a number, a swatch, an arrow on a graph.
local Types = require(script.Parent.Parent.Shared.Types)
local Draw = require(script.Parent.Draw)
local Gizmo = require(script.Parent.Gizmo)
local Sketch = require(script.Parent.Sketch)
local Details = require(script.Parent.Details)
local Values = {}

-- A string that names an image the preview can show.
function Values.Asset(text: string): string?
	local trimmed = text:match("^%s*(.-)%s*$") or ""
	if
		trimmed:match("^rbxassetid://%d+$")
		or trimmed:match("^rbxasset://%S+$")
		or trimmed:match("^rbxthumb://%S+$")
		or trimmed:match("^https?://www%.roblox%.com/asset/%?id=%d+$")
	then
		return trimmed
	end
	return nil
end

local function stroke(parent: Instance, from: Vector2, to: Vector2, color: Color3)
	Draw.Round(Draw.Line(parent, from, to, color, 13))
end
local function bool(source: Instance): Sketch.Plan
	local item = source :: BoolValue
	return {
		draw = function(board: Draw.Board)
			local on = item.Value
			local color = if on then Draw.GOOD else Draw.BAD
			local center = Vector2.new(100, 77)
			Draw.Disc(board.canvas, center, 60, color, 0.84)
			Draw.Ring(board.canvas, center, 60, color, 6)
			if on then
				stroke(board.canvas, Vector2.new(69, 79), Vector2.new(90, 100), color)
				stroke(board.canvas, Vector2.new(90, 100), Vector2.new(132, 55), color)
			else
				stroke(board.canvas, Vector2.new(73, 50), Vector2.new(127, 104), color)
				stroke(board.canvas, Vector2.new(127, 50), Vector2.new(73, 104), color)
			end
			Draw.Caption(board, item.Name, tostring(on))
		end,
	}
end
local function number(source: Instance, value: number, low: number?, high: number?): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			local bounded = low ~= nil and high ~= nil
			Draw.Text(
				board.canvas,
				Draw.Number(value),
				12,
				if bounded then 12 else 30,
				176,
				86,
				board.text,
				{ size = 76, bold = true, fit = true }
			)
			if low and high then
				local span = high - low
				Draw.Meter(
					board.canvas,
					22,
					106,
					156,
					12,
					if span > 0 then (value - low) / span else 0,
					Draw.COOL,
					board.text
				)
				Draw.Text(board.canvas, Draw.Number(low), 22, 122, 76, 18, board.text, {
					size = 14,
					align = "Left",
					transparency = 0.3,
				})
				Draw.Text(board.canvas, Draw.Number(high), 102, 122, 76, 18, board.text, {
					size = 14,
					align = "Right",
					transparency = 0.3,
				})
			end
			Draw.Caption(board, source.Name, source.ClassName)
		end,
	}
end
local function text(source: Instance): Sketch.Plan
	local item = source :: StringValue
	return {
		draw = function(board: Draw.Board)
			local value = item.Value
			local asset = Values.Asset(value)
			if asset then
				Draw.Image(board.canvas, asset, 40, 8, 120, 108)
				Draw.Text(board.canvas, value, 10, 120, 180, 22, board.text, { size = 13, mono = true })
			elseif value == "" then
				Draw.Text(board.canvas, "(empty)", 12, 50, 176, 50, board.text, { size = 24, transparency = 0.5 })
			else
				Draw.Text(board.canvas, "\u{201C}", 10, 0, 44, 58, board.text, { size = 72, transparency = 0.6 })
				Draw.Text(board.canvas, value, 18, 44, 166, 98, board.text, {
					size = 20,
					wrap = true,
					top = true,
					align = "Left",
				})
			end
			local length = utf8.len(value) or #value
			Draw.Caption(board, item.Name, `{length} character{if length == 1 then "" else "s"}`)
		end,
	}
end
local function swatch(source: Instance, color: Color3, detail: string): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			local chip = Draw.Box(board.canvas, 14, 12, 172, 130, color)
			Draw.Round(chip, 12)
			Draw.Stroke(chip, board.text, 1, 0.6)
			if not board.thumbnail then
				Draw.Text(chip, Draw.Hex(color), 0, 45, 172, 40, Draw.Contrast(color), { size = 30, bold = true })
			end
			Draw.Caption(board, source.Name, detail)
		end,
	}
end
local function vector(source: Instance): Sketch.Plan
	local item = source :: Vector3Value
	local value = item.Value
	local extent = Gizmo.Extent({ value })
	return {
		scene = function(): Model
			return (Gizmo.Vector(value))
		end,
		caption = {
			item.Name,
			`({Draw.Vector(value)}) · length {Draw.Number(value.Magnitude)} · grid {Draw.Number(extent / Gizmo.GRAPH)}`,
		},
	}
end
local function frame(source: Instance): Sketch.Plan
	local item = source :: CFrameValue
	local value = item.Value
	local position = value.Position
	local x, y, z = value:ToOrientation()
	return {
		scene = function(): Model
			local model = Gizmo.Graph()
			local tip = position * (Gizmo.GRAPH / Gizmo.Extent({ position }))
			Gizmo.Pointer(model, Vector3.zero, tip, Gizmo.NEUTRAL, 0.07)
			Gizmo.Axes(model, (value - position) + tip, 1.8, 0.11)
			Gizmo.Ball(model, tip, 0.36, Gizmo.ACCENT)
			return model
		end,
		caption = {
			item.Name,
			`position ({Draw.Vector(position)}) · rotation ({math.round(math.deg(x))}°, {math.round(math.deg(y))}°, {math.round(
				math.deg(z)
			)}°)`,
		},
	}
end
local function ray(source: Instance): Sketch.Plan
	local item = source :: RayValue
	local origin, direction = item.Value.Origin, item.Value.Direction
	return {
		scene = function(): Model
			local model = Gizmo.Graph()
			local scale = Gizmo.GRAPH / Gizmo.Extent({ origin, origin + direction })
			Gizmo.Ball(model, origin * scale, 0.36, Gizmo.COOL)
			Gizmo.Pointer(model, origin * scale, (origin + direction) * scale, Gizmo.ACCENT)
			return model
		end,
		caption = { item.Name, `origin ({Draw.Vector(origin)}) · direction ({Draw.Vector(direction)})` },
	}
end
local plans: { [string]: (Instance) -> Sketch.Plan } = {
	BoolValue = bool,
	IntValue = function(source: Instance): Sketch.Plan
		return number(source, (source :: IntValue).Value)
	end,
	NumberValue = function(source: Instance): Sketch.Plan
		return number(source, (source :: NumberValue).Value)
	end,
	IntConstrainedValue = function(source: Instance): Sketch.Plan
		local item = source :: IntConstrainedValue
		return number(source, item.Value, item.MinValue, item.MaxValue)
	end,
	DoubleConstrainedValue = function(source: Instance): Sketch.Plan
		local item = source :: DoubleConstrainedValue
		return number(source, item.Value, item.MinValue, item.MaxValue)
	end,
	StringValue = text,
	Color3Value = function(source: Instance): Sketch.Plan
		local color = (source :: Color3Value).Value
		return swatch(source, color, "RGB " .. Draw.Channels(color))
	end,
	BrickColorValue = function(source: Instance): Sketch.Plan
		local color = (source :: BrickColorValue).Value
		return swatch(source, color.Color, color.Name)
	end,
	Vector3Value = vector,
	CFrameValue = frame,
	RayValue = ray,
}
function Values.Supports(instance: Instance): boolean
	return plans[instance.ClassName] ~= nil
end
function Values.Plan(instance: Instance): Sketch.Plan
	return plans[instance.ClassName](instance)
end

-- An ObjectValue with nothing to show behind it: empty, or too deep in a chain of links.
function Values.Unlinked(item: ObjectValue): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			local target = item.Value
			local icon = Draw.Icon(board.canvas, if target then "link" else "link_off", 56, 26, 88, board.text, 0.35)
			if not icon then
				Draw.Text(board.canvas, if target then "link" else "no link", 12, 50, 176, 50, board.text, {
					size = 26,
					transparency = 0.4,
				})
			end
			Draw.Caption(board, item.Name, if target then `→ {target.Name} ({target.ClassName})` else "nil")
		end,
	}
end
-- Shows the referenced instance through its own renderer, marked with a link badge.
function Values.Link(context: Types.PreviewContext, resolve: (Instance) -> Types.Renderer)
	local item = context.source :: ObjectValue
	local target = item.Value
	local depth = context.depth or 0
	if not target or depth >= 2 then
		Sketch.Mount(context, Values.Unlinked(item))
		return
	end
	local thumbnail = context.options.thumbnail == true
	local badge = Instance.new("Frame")
	badge.Name = "LinkBadge"
	badge.Position = UDim2.fromOffset(5, 5)
	badge.BackgroundColor3 = Draw.INK
	badge.BackgroundTransparency = 0.2
	badge.BorderSizePixel = 0
	badge.ClipsDescendants = true
	badge.ZIndex = 4
	Draw.Round(badge, 6)
	local limit = Instance.new("UISizeConstraint")
	limit.Parent = badge
	local icon = Draw.Icon(badge, "link", 3, 3, 16, Draw.PAPER)
	if thumbnail then
		badge.Size = UDim2.fromScale(0.34, 0.34)
		badge.SizeConstraint = Enum.SizeConstraint.RelativeYY
		limit.MaxSize = Vector2.new(22, 22)
		if icon then
			icon.Position, icon.Size = UDim2.fromScale(0.1, 0.1), UDim2.fromScale(0.8, 0.8)
		end
	else
		badge.Size = UDim2.fromOffset(22, 22)
		badge.AutomaticSize = Enum.AutomaticSize.X
		limit.MaxSize = Vector2.new(170, 22)
		local name = Instance.new("TextLabel")
		name.BackgroundTransparency = 1
		name.Position = UDim2.fromOffset(if icon then 23 else 6, 0)
		name.Size = UDim2.fromOffset(0, 22)
		name.AutomaticSize = Enum.AutomaticSize.X
		name.Font = Enum.Font.SourceSansSemibold
		name.TextSize = 14
		name.TextColor3 = Draw.PAPER
		name.Text = `{item.Name} → {target.Name}  `
		name.ZIndex = 4
		name.Parent = badge
	end
	badge.Parent = context.host
	context.onCleanup(function()
		badge:Destroy()
	end)
	-- A service cannot be cloned for a preview, so it gets the details card.
	local parent = target.Parent
	if target:IsA("ServiceProvider") or (parent ~= nil and parent:IsA("ServiceProvider")) then
		Sketch.Mount(context, Details.Plan(target))
		return
	end
	resolve(target).mount({
		host = context.host,
		source = target,
		options = context.options,
		palette = context.palette,
		report = context.report,
		onCleanup = context.onCleanup,
		isAlive = context.isAlive,
		depth = depth + 1,
	})
end
return Values
