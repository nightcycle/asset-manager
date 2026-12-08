--!strict
-- Instance-only 3D helpers for diagram previews: anchored primitives in a Model.
-- Nothing here reads bounds or connects events, so scenes can be built without a viewport.
local Gizmo = {}
Gizmo.X = Color3.fromRGB(226, 82, 82)
Gizmo.Y = Color3.fromRGB(96, 196, 92)
Gizmo.Z = Color3.fromRGB(78, 132, 255)
Gizmo.ACCENT = Color3.fromRGB(255, 176, 46)
Gizmo.COOL = Color3.fromRGB(86, 156, 255)
Gizmo.NEUTRAL = Color3.fromRGB(150, 156, 168)
-- Studs from the origin to the edge of a value graph.
Gizmo.GRAPH = 5

-- Unlit by default so diagram colours stay exact under any place lighting.
function Gizmo.Part(
	parent: Instance,
	shape: Enum.PartType,
	cframe: CFrame,
	size: Vector3,
	color: Color3,
	transparency: number?,
	lit: boolean?
): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = if lit then Enum.Material.SmoothPlastic else Enum.Material.Neon
	part.Color = color
	part.Transparency = transparency or 0
	part.Size = size
	part.CFrame = cframe
	part.Parent = parent
	return part
end
-- Lifts a near-black colour so it stays readable on a dark preview background.
-- A RodConstraint is black by default.
function Gizmo.Visible(color: Color3): Color3
	local luma = 0.299 * color.R + 0.587 * color.G + 0.114 * color.B
	return if luma < 0.2 then color:Lerp(Color3.new(1, 1, 1), 0.45) else color
end
-- A frame at a position that looks along a direction, with an up hint.
-- Built from explicit axes: CFrame.lookAt returns different axes in Lune 0.10.5 than in
-- Studio, which would make the Lune specs disagree with the engine.
function Gizmo.Facing(position: Vector3, direction: Vector3, up: Vector3): CFrame
	local back = -direction.Unit
	local right = up:Cross(back).Unit
	return CFrame.fromMatrix(position, right, back:Cross(right), back)
end
function Gizmo.Line(
	parent: Instance,
	from: Vector3,
	to: Vector3,
	thickness: number,
	color: Color3,
	transparency: number?
): Part?
	local delta = to - from
	local length = delta.Magnitude
	if length < 1e-4 or length ~= length then
		return nil
	end
	-- A cylinder's axis is its X axis. The frame is built from explicit axes.
	local axis = delta / length
	local hint = if math.abs(axis.Y) > 0.99 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)
	local z = axis:Cross(hint).Unit
	local cframe = CFrame.fromMatrix((from + to) / 2, axis, z:Cross(axis), z)
	return Gizmo.Part(
		parent,
		Enum.PartType.Cylinder,
		cframe,
		Vector3.new(length, thickness, thickness),
		color,
		transparency
	)
end
function Gizmo.Path(parent: Instance, points: { Vector3 }, thickness: number, color: Color3, transparency: number?)
	for index = 2, #points do
		Gizmo.Line(parent, points[index - 1], points[index], thickness, color, transparency)
	end
end
function Gizmo.Dashed(parent: Instance, from: Vector3, to: Vector3, thickness: number, color: Color3, dash: number?)
	local delta = to - from
	local length = delta.Magnitude
	if length < 1e-4 or length ~= length then
		return
	end
	local step = dash or 0.25
	local count = math.clamp(math.floor(length / (step * 2)), 1, 40)
	for index = 0, count - 1 do
		local start = (index * 2) / (count * 2)
		Gizmo.Line(parent, from + delta * start, from + delta * (start + 1 / (count * 2)), thickness, color)
	end
end
-- Stacked cylinders narrowing to the tip: primitive parts have no cone.
function Gizmo.Cone(parent: Instance, base: Vector3, tip: Vector3, radius: number, color: Color3, transparency: number?)
	local steps = 8
	for index = 0, steps - 1 do
		Gizmo.Line(
			parent,
			base:Lerp(tip, index / steps),
			base:Lerp(tip, (index + 1) / steps),
			2 * radius * (1 - (index + 0.5) / steps),
			color,
			transparency
		)
	end
end
function Gizmo.Arrow(parent: Instance, from: Vector3, to: Vector3, thickness: number, color: Color3)
	local delta = to - from
	local length = delta.Magnitude
	if length < 1e-4 or length ~= length then
		return
	end
	local head = math.min(length * 0.4, thickness * 5)
	local neck = to - delta.Unit * head
	Gizmo.Line(parent, from, neck, thickness, color)
	Gizmo.Cone(parent, neck, to, thickness * 1.7, color)
end
-- Red, green and blue arrows along a frame's X, Y and Z axes.
function Gizmo.Axes(parent: Instance, cframe: CFrame, length: number, thickness: number)
	local origin = cframe.Position
	Gizmo.Arrow(parent, origin, cframe:PointToWorldSpace(Vector3.new(length, 0, 0)), thickness, Gizmo.X)
	Gizmo.Arrow(parent, origin, cframe:PointToWorldSpace(Vector3.new(0, length, 0)), thickness, Gizmo.Y)
	Gizmo.Arrow(parent, origin, cframe:PointToWorldSpace(Vector3.new(0, 0, length)), thickness, Gizmo.Z)
end
function Gizmo.Ball(parent: Instance, position: Vector3, diameter: number, color: Color3, transparency: number?): Part
	return Gizmo.Part(
		parent,
		Enum.PartType.Ball,
		CFrame.new(position),
		Vector3.new(diameter, diameter, diameter),
		color,
		transparency
	)
end
-- A lit block: the shaded faces give a ghost part its depth.
function Gizmo.Box(parent: Instance, cframe: CFrame, size: Vector3, color: Color3, transparency: number?): Part
	return Gizmo.Part(parent, Enum.PartType.Block, cframe, size, color, transparency, true)
end
function Gizmo.Wire(parent: Instance, cframe: CFrame, size: Vector3, thickness: number, color: Color3)
	local half = size / 2
	local function corner(x: number, y: number, z: number): Vector3
		return cframe:PointToWorldSpace(Vector3.new(x * half.X, y * half.Y, z * half.Z))
	end
	for _, a in { -1, 1 } do
		for _, b in { -1, 1 } do
			Gizmo.Line(parent, corner(-1, a, b), corner(1, a, b), thickness, color)
			Gizmo.Line(parent, corner(a, -1, b), corner(a, 1, b), thickness, color)
			Gizmo.Line(parent, corner(a, b, -1), corner(a, b, 1), thickness, color)
		end
	end
end
-- An arc around the frame's Y axis, measured from its X axis toward its Z axis.
function Gizmo.Arc(
	parent: Instance,
	cframe: CFrame,
	radius: number,
	thickness: number,
	color: Color3,
	from: number?,
	to: number?
)
	local start, finish = from or 0, to or math.pi * 2
	local segments = math.clamp(math.ceil(math.abs(finish - start) / (math.pi / 16)), 1, 48)
	local points: { Vector3 } = {}
	for index = 0, segments do
		local angle = start + (finish - start) * index / segments
		table.insert(
			points,
			cframe:PointToWorldSpace(Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius))
		)
	end
	Gizmo.Path(parent, points, thickness, color)
end
function Gizmo.Grid(parent: Instance, half: number, step: number, color: Color3, transparency: number?, height: number?)
	local count = math.floor(half / step)
	local y = height or 0
	for index = -count, count do
		local offset = index * step
		Gizmo.Part(
			parent,
			Enum.PartType.Block,
			CFrame.new(0, y, offset),
			Vector3.new(half * 2, 0.03, 0.03),
			color,
			transparency
		)
		Gizmo.Part(
			parent,
			Enum.PartType.Block,
			CFrame.new(offset, y, 0),
			Vector3.new(0.03, 0.03, half * 2),
			color,
			transparency
		)
	end
end
-- The factor that makes the largest side of a size equal to the target.
function Gizmo.Fit(size: Vector3, target: number): number
	local largest = math.max(math.abs(size.X), math.abs(size.Y), math.abs(size.Z))
	return if largest > 1e-4 and largest < math.huge then target / largest else 1
end
-- The next 1, 2 or 5 times a power of ten at or above the value.
function Gizmo.Nice(value: number): number
	if value ~= value or value <= 0 or value == math.huge then
		return 1
	end
	local power = 10 ^ math.floor(math.log10(value))
	local fraction = value / power
	return (if fraction <= 1 then 1 elseif fraction <= 2 then 2 elseif fraction <= 5 then 5 else 10) * power
end
-- The graph range that holds every point: the largest coordinate, rounded up.
function Gizmo.Extent(points: { Vector3 }): number
	local largest = 0
	for _, point in points do
		largest = math.max(largest, math.abs(point.X), math.abs(point.Y), math.abs(point.Z))
	end
	return Gizmo.Nice(largest)
end
-- A ground grid with X, Y and Z arrows: the stage for vector-like values.
function Gizmo.Graph(): Model
	local model = Instance.new("Model")
	model.Name = "Graph"
	local reach = Gizmo.GRAPH
	Gizmo.Grid(model, reach, 1, Gizmo.NEUTRAL, 0.7)
	Gizmo.Axes(model, CFrame.new(), reach + 0.8, 0.07)
	Gizmo.Line(model, Vector3.new(-reach, 0, 0), Vector3.zero, 0.05, Gizmo.X, 0.5)
	Gizmo.Line(model, Vector3.new(0, -reach, 0), Vector3.zero, 0.05, Gizmo.Y, 0.5)
	Gizmo.Line(model, Vector3.new(0, 0, -reach), Vector3.zero, 0.05, Gizmo.Z, 0.5)
	return model
end
-- An arrow in graph space, with dashed drop lines that place its tip above the grid.
function Gizmo.Pointer(model: Instance, from: Vector3, to: Vector3, color: Color3, thickness: number?)
	local width = thickness or 0.16
	if (to - from).Magnitude < 1e-3 then
		Gizmo.Ball(model, to, width * 3, color)
		return
	end
	Gizmo.Arrow(model, from, to, width, color)
	local ground = Vector3.new(to.X, 0, to.Z)
	Gizmo.Dashed(model, to, ground, 0.045, color, 0.18)
	Gizmo.Dashed(model, Vector3.new(from.X, 0, from.Z), ground, 0.045, color, 0.18)
end
-- A complete graph of one vector, scaled to fit. Returns the model and the graph range.
function Gizmo.Vector(value: Vector3, color: Color3?): (Model, number)
	local extent = Gizmo.Extent({ value })
	local model = Gizmo.Graph()
	Gizmo.Pointer(model, Vector3.zero, value * (Gizmo.GRAPH / extent), color or Gizmo.ACCENT)
	return model, extent
end
return Gizmo
