--!strict
-- Attachments, joints, constraints and forces as small 3D schematics.
local Draw = require(script.Parent.Draw)
local Gizmo = require(script.Parent.Gizmo)
local Sketch = require(script.Parent.Sketch)
local Mechanics = {}
local SPAN = 6
local WHITE = Color3.fromRGB(240, 242, 246)

local function named(instance: Instance?): string
	return if instance then instance.Name else "unassigned"
end
local function side(size: Vector3): number
	return math.max(size.X, size.Y, size.Z)
end
-- Keeps a frame's rotation and scales its position.
local function scaled(cframe: CFrame, scale: number): CFrame
	return (cframe - cframe.Position) + cframe.Position * scale
end

local function attachment(source: Instance): Sketch.Plan
	local item = source :: Attachment
	local parent = item.Parent
	local part = if parent and parent:IsA("BasePart") then parent else nil
	local cframe = item.CFrame
	return {
		scene = function(): Model
			if part then
				local model = Instance.new("Model")
				local scale = Gizmo.Fit(part.Size, SPAN)
				local size = part.Size * scale
				Gizmo.Box(model, CFrame.new(), size, Gizmo.NEUTRAL, 0.6)
				Gizmo.Wire(model, CFrame.new(), size, 0.04, Gizmo.NEUTRAL)
				local at = scaled(cframe, scale)
				Gizmo.Ball(model, at.Position, 0.4, Gizmo.ACCENT)
				Gizmo.Axes(model, at, 1.6, 0.09)
				return model
			end
			local model = Gizmo.Graph()
			local at = scaled(cframe, Gizmo.GRAPH / Gizmo.Extent({ cframe.Position }))
			Gizmo.Pointer(model, Vector3.zero, at.Position, Gizmo.NEUTRAL, 0.06)
			Gizmo.Ball(model, at.Position, 0.4, Gizmo.ACCENT)
			Gizmo.Axes(model, at, 1.6, 0.09)
			return model
		end,
		caption = { item.Name, `({Draw.Vector(cframe.Position)}) in {named(parent)}` },
	}
end

-- Two ghost parts: the first at the origin, the second at its offset from the first.
local function pair(model: Model, size0: Vector3, size1: Vector3, relative: CFrame): (CFrame, number)
	local scale = SPAN / math.max(side(size0), side(size1), relative.Position.Magnitude, 1e-3)
	local second = scaled(relative, scale)
	Gizmo.Box(model, CFrame.new(), size0 * scale, Gizmo.COOL, 0.55)
	Gizmo.Box(model, second, size1 * scale, Gizmo.ACCENT, 0.55)
	return second, scale
end
local SAMPLE = Vector3.new(2, 2, 2)
local function joint(source: Instance): Sketch.Plan
	local item = source :: JointInstance
	local part0, part1 = item.Part0, item.Part1
	return {
		scene = function(): Model
			local model = Instance.new("Model")
			local second, scale = pair(
				model,
				if part0 then part0.Size else SAMPLE,
				if part1 then part1.Size else SAMPLE,
				item.C0 * item.C1:Inverse()
			)
			-- The joint frame, where C0 on the first part meets C1 on the second.
			local pivot = scaled(item.C0, scale)
			Gizmo.Line(model, Vector3.zero, pivot.Position, 0.06, Gizmo.COOL)
			Gizmo.Line(model, second.Position, pivot.Position, 0.06, Gizmo.ACCENT)
			Gizmo.Ball(model, pivot.Position, 0.36, WHITE)
			Gizmo.Axes(model, pivot, 1.4, 0.08)
			return model
		end,
		caption = { item.Name, `{item.ClassName} · {named(part0)} ↔ {named(part1)}` },
	}
end
local function partLink(source: Instance, part0: BasePart?, part1: BasePart?, blocked: boolean): Sketch.Plan
	return {
		scene = function(): Model
			local model = Instance.new("Model")
			local relative = if part0 and part1 then part0.CFrame:ToObjectSpace(part1.CFrame) else CFrame.new(3, 0, 0)
			local second =
				pair(model, if part0 then part0.Size else SAMPLE, if part1 then part1.Size else SAMPLE, relative)
			if blocked then
				Gizmo.Dashed(model, Vector3.zero, second.Position, 0.09, Draw.BAD)
			else
				Gizmo.Line(model, Vector3.zero, second.Position, 0.12, WHITE)
			end
			return model
		end,
		caption = { source.Name, `{source.ClassName} · {named(part0)} ↔ {named(part1)}` },
	}
end

-- Attachment1 as seen from Attachment0. Sample endpoints stand in for missing ones.
local function ends(item: Constraint): (CFrame, boolean)
	local first, second = item.Attachment0, item.Attachment1
	if first and second then
		local ok, relative = pcall(function(): CFrame
			return first.WorldCFrame:ToObjectSpace(second.WorldCFrame)
		end)
		if ok then
			return relative, true
		end
	end
	return CFrame.new(SPAN, 0, 0), false
end
local function limits(enabled: boolean, lower: number, upper: number, unit: string): string
	return if enabled then `{Draw.Number(lower)}{unit} to {Draw.Number(upper)}{unit}` else "no limits"
end
-- A circle around the X axis at the given distance along it.
local function hoop(model: Model, x: number, radius: number, thickness: number, color: Color3)
	Gizmo.Arc(model, CFrame.new(x, 0, 0) * CFrame.Angles(0, 0, -math.pi / 2), radius, thickness, color)
end
type Span = { model: Model, from: Vector3, to: Vector3, scale: number, color: Color3, relative: CFrame }
-- Builds a constraint that spans two attachments, drawn across the scene's X axis.
local function spanning(source: Instance, detail: string, build: (Span) -> ()): Sketch.Plan
	local item = source :: Constraint
	return {
		scene = function(): Model
			local model = Instance.new("Model")
			local relative = ends(item)
			local distance = relative.Position.Magnitude
			local direction = if distance > 1e-3 then relative.Position.Unit else Vector3.new(1, 0, 0)
			local from, to = -direction * SPAN / 2, direction * SPAN / 2
			Gizmo.Ball(model, from, 0.45, Gizmo.COOL)
			Gizmo.Ball(model, to, 0.45, Gizmo.ACCENT)
			build({
				model = model,
				from = from,
				to = to,
				scale = if distance > 1e-3 then SPAN / distance else 1,
				color = Gizmo.Visible(item.Color.Color),
				relative = relative,
			})
			return model
		end,
		caption = {
			item.Name,
			`{detail} · {named(item.Attachment0)} ↔ {named(item.Attachment1)}{if item.Enabled then "" else " · off"}`,
		},
	}
end
-- Builds a constraint whose attachments coincide, drawn at the origin along the X axis.
local function pivoting(source: Instance, detail: string, build: (Model, Color3) -> ()): Sketch.Plan
	local item = source :: Constraint
	return {
		scene = function(): Model
			local model = Instance.new("Model")
			build(model, Gizmo.Visible(item.Color.Color))
			return model
		end,
		caption = {
			item.Name,
			`{detail} · {named(item.Attachment0)} ↔ {named(item.Attachment1)}{if item.Enabled then "" else " · off"}`,
		},
	}
end
local function rope(source: Instance): Sketch.Plan
	local item = source :: RopeConstraint
	return spanning(source, `Rope length {Draw.Number(item.Length)}`, function(span: Span)
		-- Slack beyond the straight distance hangs as sag.
		local length = math.max(item.Length * span.scale, SPAN)
		local sag = math.clamp(math.sqrt(length * length - SPAN * SPAN) * 0.4, 0.15, 4)
		local points: { Vector3 } = {}
		for index = 0, 16 do
			local t = index / 16
			table.insert(points, span.from:Lerp(span.to, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0))
		end
		Gizmo.Path(span.model, points, math.clamp(item.Thickness * span.scale, 0.08, 0.3), span.color)
	end)
end
local function rod(source: Instance): Sketch.Plan
	local item = source :: RodConstraint
	return spanning(source, `Rod length {Draw.Number(item.Length)}`, function(span: Span)
		Gizmo.Line(span.model, span.from, span.to, math.clamp(item.Thickness * span.scale, 0.1, 0.4), span.color)
	end)
end
local function spring(source: Instance): Sketch.Plan
	local item = source :: SpringConstraint
	return spanning(source, `Spring free length {Draw.Number(item.FreeLength)}`, function(span: Span)
		local coils = math.clamp(math.floor(item.Coils + 0.5), 2, 8)
		local radius = math.clamp(item.Radius * span.scale, 0.3, 1)
		local axis = (span.to - span.from).Unit
		local u = axis:Cross(if math.abs(axis.Y) > 0.9 then Vector3.new(1, 0, 0) else Vector3.new(0, 1, 0)).Unit
		local v = axis:Cross(u)
		local points: { Vector3 } = {}
		local steps = coils * 12
		for index = 0, steps do
			local angle = index / 12 * math.pi * 2
			table.insert(
				points,
				span.from:Lerp(span.to, index / steps) + (u * math.cos(angle) + v * math.sin(angle)) * radius
			)
		end
		Gizmo.Path(span.model, points, math.clamp(item.Thickness * span.scale, 0.07, 0.2), span.color)
	end)
end
local function hinge(source: Instance): Sketch.Plan
	local item = source :: HingeConstraint
	return pivoting(
		source,
		`Hinge {item.ActuatorType.Name} · {limits(item.LimitsEnabled, item.LowerAngle, item.UpperAngle, "°")}`,
		function(model: Model, color: Color3)
			Gizmo.Line(model, Vector3.new(-1.7, 0, 0), Vector3.new(1.7, 0, 0), 0.36, color)
			-- A leaf at an angle around the pin; zero points along +Z and turns toward +Y.
			local function leaf(angle: number, tint: Color3, transparency: number)
				Gizmo.Box(
					model,
					CFrame.Angles(-angle, 0, 0) * CFrame.new(0, 0, 1.7),
					Vector3.new(2.8, 0.14, 3),
					tint,
					transparency
				)
			end
			local lower = if item.LimitsEnabled then math.rad(item.LowerAngle) else 0
			local upper = if item.LimitsEnabled then math.rad(item.UpperAngle) else math.pi * 2
			leaf(0, Gizmo.COOL, 0.25)
			leaf(if item.LimitsEnabled then upper else math.rad(110), Gizmo.ACCENT, 0.25)
			if item.LimitsEnabled then
				leaf(lower, Gizmo.ACCENT, 0.75)
			end
			local points: { Vector3 } = {}
			local segments = math.clamp(math.ceil(math.abs(upper - lower) / (math.pi / 16)), 1, 48)
			for index = 0, segments do
				local angle = lower + (upper - lower) * index / segments
				table.insert(points, Vector3.new(1.9, math.sin(angle) * 3.3, math.cos(angle) * 3.3))
			end
			Gizmo.Path(model, points, 0.07, if item.LimitsEnabled then Draw.BAD else Gizmo.NEUTRAL)
		end
	)
end
local function slider(source: Instance): Sketch.Plan
	local item = source :: SlidingBallConstraint
	return pivoting(
		source,
		`{if item:IsA("CylindricalConstraint") then "Cylindrical" else "Prismatic"} {item.ActuatorType.Name} · {limits(
			item.LimitsEnabled,
			item.LowerLimit,
			item.UpperLimit,
			""
		)}`,
		function(model: Model, color: Color3)
			Gizmo.Line(model, Vector3.new(-3.2, 0, 0), Vector3.new(3.2, 0, 0), 0.14, Gizmo.NEUTRAL)
			Gizmo.Box(model, CFrame.new(), Vector3.new(1.3, 0.9, 0.9), color, 0.15)
			if item.LimitsEnabled then
				-- End stops at the travel limits, in proportion to each other.
				local reach = math.max(math.abs(item.LowerLimit), math.abs(item.UpperLimit), 1e-3)
				for _, limit in { item.LowerLimit, item.UpperLimit } do
					Gizmo.Box(model, CFrame.new(limit / reach * 2.9, 0, 0), Vector3.new(0.12, 1.4, 1.4), Draw.BAD, 0.1)
				end
			else
				Gizmo.Arrow(model, Vector3.new(1, 0.9, 0), Vector3.new(3.2, 0.9, 0), 0.08, Gizmo.ACCENT)
				Gizmo.Arrow(model, Vector3.new(-1, 0.9, 0), Vector3.new(-3.2, 0.9, 0), 0.08, Gizmo.ACCENT)
			end
			if item:IsA("CylindricalConstraint") then
				hoop(model, 0, 1.1, 0.07, Gizmo.ACCENT)
			end
		end
	)
end
local function ballSocket(source: Instance): Sketch.Plan
	local item = source :: BallSocketConstraint
	return pivoting(
		source,
		`Ball socket · {if item.LimitsEnabled then `cone {Draw.Number(item.UpperAngle)}°` else "no limits"}`,
		function(model: Model, color: Color3)
			Gizmo.Ball(model, Vector3.zero, 1.3, color)
			Gizmo.Line(model, Vector3.zero, Vector3.new(3.2, 0, 0), 0.2, Gizmo.COOL)
			if item.LimitsEnabled then
				-- The cone the stem may swing inside.
				local angle = math.rad(math.clamp(item.UpperAngle, 0, 179))
				local x, radius = math.cos(angle) * 3.2, math.sin(angle) * 3.2
				hoop(model, x, radius, 0.07, Draw.BAD)
				for index = 0, 3 do
					local turn = index / 4 * math.pi * 2
					Gizmo.Line(
						model,
						Vector3.zero,
						Vector3.new(x, math.cos(turn) * radius, math.sin(turn) * radius),
						0.05,
						Draw.BAD
					)
				end
			end
		end
	)
end
local function generic(source: Instance, detail: string?): Sketch.Plan
	return spanning(source, detail or source.ClassName, function(span: Span)
		Gizmo.Dashed(span.model, span.from, span.to, 0.08, span.color)
		Gizmo.Axes(span.model, CFrame.new(span.from), 1.2, 0.06)
		Gizmo.Axes(span.model, (span.relative - span.relative.Position) + span.to, 1.2, 0.06)
	end)
end
-- A force, velocity or target as an arrow on a value graph.
local function arrow(source: Instance, label: string, value: Vector3): Sketch.Plan
	return {
		scene = function(): Model
			return (Gizmo.Vector(value))
		end,
		caption = {
			source.Name,
			`{label} ({Draw.Vector(value)}) · magnitude {Draw.Number(value.Magnitude)}`,
		},
	}
end
local plans: { [string]: (Instance) -> Sketch.Plan } = {
	WeldConstraint = function(source: Instance): Sketch.Plan
		local item = source :: WeldConstraint
		return partLink(source, item.Part0 :: BasePart?, item.Part1 :: BasePart?, false)
	end,
	NoCollisionConstraint = function(source: Instance): Sketch.Plan
		local item = source :: NoCollisionConstraint
		return partLink(source, item.Part0 :: BasePart?, item.Part1 :: BasePart?, true)
	end,
	RopeConstraint = rope,
	RodConstraint = rod,
	SpringConstraint = spring,
	HingeConstraint = hinge,
	PrismaticConstraint = slider,
	CylindricalConstraint = slider,
	BallSocketConstraint = ballSocket,
	VectorForce = function(source: Instance): Sketch.Plan
		return arrow(source, "Force", (source :: VectorForce).Force)
	end,
	LinearVelocity = function(source: Instance): Sketch.Plan
		local item = source :: LinearVelocity
		if item.VelocityConstraintMode == Enum.VelocityConstraintMode.Line then
			local direction = item.LineDirection
			return arrow(
				source,
				"Line velocity",
				if direction.Magnitude > 0 then direction.Unit * item.LineVelocity else Vector3.zero
			)
		elseif item.VelocityConstraintMode == Enum.VelocityConstraintMode.Plane then
			return arrow(source, "Plane velocity", Vector3.new(item.PlaneVelocity.X, 0, item.PlaneVelocity.Y))
		end
		return arrow(source, "Velocity", item.VectorVelocity)
	end,
	AngularVelocity = function(source: Instance): Sketch.Plan
		return arrow(source, "Angular velocity", (source :: AngularVelocity).AngularVelocity)
	end,
	Torque = function(source: Instance): Sketch.Plan
		return arrow(source, "Torque", (source :: Torque).Torque)
	end,
	LineForce = function(source: Instance): Sketch.Plan
		return generic(source, `Line force {Draw.Number((source :: LineForce).Magnitude)}`)
	end,
	AlignPosition = function(source: Instance): Sketch.Plan
		local item = source :: AlignPosition
		if item.Mode == Enum.PositionAlignmentMode.OneAttachment then
			return arrow(source, "Target position", item.Position)
		end
		return generic(source)
	end,
	BodyForce = function(source: Instance): Sketch.Plan
		return arrow(source, "Force", (source :: BodyForce).Force)
	end,
	BodyThrust = function(source: Instance): Sketch.Plan
		return arrow(source, "Thrust", (source :: BodyThrust).Force)
	end,
	BodyVelocity = function(source: Instance): Sketch.Plan
		return arrow(source, "Velocity", (source :: BodyVelocity).Velocity)
	end,
	BodyAngularVelocity = function(source: Instance): Sketch.Plan
		return arrow(source, "Angular velocity", (source :: BodyAngularVelocity).AngularVelocity)
	end,
	BodyPosition = function(source: Instance): Sketch.Plan
		return arrow(source, "Target position", (source :: BodyPosition).Position)
	end,
}
function Mechanics.Supports(instance: Instance): boolean
	return plans[instance.ClassName] ~= nil
		or instance:IsA("Attachment")
		or instance:IsA("JointInstance")
		or instance:IsA("Constraint")
end
function Mechanics.Plan(instance: Instance): Sketch.Plan
	local plan = plans[instance.ClassName]
	if plan then
		return plan(instance)
	elseif instance:IsA("Attachment") then
		return attachment(instance)
	elseif instance:IsA("JointInstance") then
		return joint(instance)
	end
	return generic(instance)
end
return Mechanics
