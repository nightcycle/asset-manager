--!strict
-- Highlights, selection and handle adornments, and legacy effects.
local Types = require(script.Parent.Parent.Shared.Types)
local Draw = require(script.Parent.Draw)
local Gizmo = require(script.Parent.Gizmo)
local Sketch = require(script.Parent.Sketch)
local Particles = require(script.Parent.Particles)
local Adornments = {}
local NIGHT = Color3.fromRGB(16, 18, 24)
local SPAN = 6

local function alpha(value: number): number
	return if value == value then math.clamp(value, 0, 1) else 0
end
-- A 2D outlined box, half of it behind a wall, shows fill, outline and depth mode.
local function highlight(source: Instance): Sketch.Plan
	local item = source :: Highlight
	return {
		draw = function(board: Draw.Board)
			local panel = Draw.Panel(board, Color3.fromRGB(92, 98, 110))
			local onTop = item.DepthMode == Enum.HighlightDepthMode.AlwaysOnTop
			local object = Draw.Box(panel, 30, 24, 112, 86, Color3.fromRGB(168, 172, 180))
			Draw.Round(object, 12)
			local wall = Draw.Box(panel, 94, 0, 86, 134, Color3.fromRGB(58, 62, 72))
			wall.ZIndex = if onTop then 2 else 3
			Draw.Text(wall, "wall", 0, 114, 86, 16, Draw.PAPER, { size = 12, transparency = 0.4 })
			if item.Enabled then
				local glow = Draw.Box(panel, 30, 24, 112, 86, item.FillColor, alpha(item.FillTransparency))
				glow.ZIndex = if onTop then 3 else 2
				Draw.Round(glow, 12)
				Draw.Stroke(glow, item.OutlineColor, 4, alpha(item.OutlineTransparency))
			end
			Draw.Caption(board, item.Name, item.DepthMode.Name .. (if item.Enabled then "" else " · off"))
		end,
	}
end

local function stage(): Model
	local model = Instance.new("Model")
	model.Name = "Adornment"
	Gizmo.Grid(model, 4, 1, Gizmo.NEUTRAL, 0.75, -SPAN / 2 - 0.2)
	return model
end
local function adorneeSize(adornee: Instance?): Vector3
	if adornee and adornee:IsA("BasePart") then
		return adornee.Size
	elseif adornee and adornee:IsA("Model") then
		local ok, size = pcall(function(): Vector3
			return adornee:GetExtentsSize()
		end)
		if ok and size.Magnitude > 0 then
			return size
		end
	end
	return Vector3.new(4, 4, 4)
end
local function adorneeName(adornee: Instance?): string
	return if adornee then adornee.Name else "no adornee"
end
local function selectionBox(source: Instance): Sketch.Plan
	local item = source :: SelectionBox
	return {
		scene = function(): Model
			local model = stage()
			local size = adorneeSize(item.Adornee)
			size *= Gizmo.Fit(size, SPAN)
			Gizmo.Box(model, CFrame.new(), size * 0.98, Gizmo.NEUTRAL, 0.5)
			if item.SurfaceTransparency < 1 then
				Gizmo.Part(
					model,
					Enum.PartType.Block,
					CFrame.new(),
					size * 1.01,
					item.SurfaceColor3,
					alpha(item.SurfaceTransparency)
				)
			end
			Gizmo.Wire(model, CFrame.new(), size * 1.02, math.clamp(item.LineThickness * 3, 0.05, 0.5), item.Color3)
			return model
		end,
		caption = { item.Name, `Line {Draw.Number(item.LineThickness)} · {adorneeName(item.Adornee)}` },
	}
end
local function selectionSphere(source: Instance): Sketch.Plan
	local item = source :: SelectionSphere
	return {
		scene = function(): Model
			local model = stage()
			Gizmo.Part(
				model,
				Enum.PartType.Ball,
				CFrame.new(),
				Vector3.new(SPAN, SPAN, SPAN) * 0.97,
				Gizmo.NEUTRAL,
				0.5,
				true
			)
			if item.SurfaceTransparency < 1 then
				Gizmo.Ball(model, Vector3.zero, SPAN, item.SurfaceColor3, alpha(item.SurfaceTransparency))
			end
			local radius = SPAN / 2 + 0.05
			Gizmo.Arc(model, CFrame.new(), radius, 0.07, item.Color3)
			Gizmo.Arc(model, CFrame.Angles(0, 0, math.pi / 2), radius, 0.07, item.Color3)
			Gizmo.Arc(model, CFrame.Angles(math.pi / 2, 0, 0), radius, 0.07, item.Color3)
			return model
		end,
		caption = { item.Name, adorneeName(item.Adornee) },
	}
end
local function handle(source: Instance, detail: string, build: (Model, Color3, number) -> ()): Sketch.Plan
	local item = source :: HandleAdornment
	return {
		scene = function(): Model
			local model = stage()
			build(model, item.Color3, alpha(item.Transparency))
			return model
		end,
		caption = { item.Name, detail .. (if item.AlwaysOnTop then " · always on top" else "") },
	}
end
local plans: { [string]: (Instance) -> Sketch.Plan } = {
	Highlight = highlight,
	SelectionBox = selectionBox,
	SelectionSphere = selectionSphere,
	BoxHandleAdornment = function(source: Instance): Sketch.Plan
		local item = source :: BoxHandleAdornment
		return handle(
			source,
			`Box {Draw.Vector(item.Size)}`,
			function(model: Model, color: Color3, transparency: number)
				Gizmo.Part(
					model,
					Enum.PartType.Block,
					CFrame.new(),
					item.Size * Gizmo.Fit(item.Size, SPAN),
					color,
					transparency
				)
			end
		)
	end,
	SphereHandleAdornment = function(source: Instance): Sketch.Plan
		local item = source :: SphereHandleAdornment
		return handle(
			source,
			`Sphere radius {Draw.Number(item.Radius)}`,
			function(model: Model, color: Color3, transparency: number)
				Gizmo.Ball(model, Vector3.zero, SPAN, color, transparency)
			end
		)
	end,
	ConeHandleAdornment = function(source: Instance): Sketch.Plan
		local item = source :: ConeHandleAdornment
		return handle(
			source,
			`Cone {Draw.Number(item.Radius)} × {Draw.Number(item.Height)}`,
			function(model: Model, color: Color3, transparency: number)
				local scale = Gizmo.Fit(Vector3.new(item.Radius * 2, item.Height, 0), SPAN)
				local half = item.Height * scale / 2
				Gizmo.Cone(
					model,
					Vector3.new(0, -half, 0),
					Vector3.new(0, half, 0),
					item.Radius * scale,
					color,
					transparency
				)
			end
		)
	end,
	CylinderHandleAdornment = function(source: Instance): Sketch.Plan
		local item = source :: CylinderHandleAdornment
		return handle(
			source,
			`Cylinder {Draw.Number(item.Radius)} × {Draw.Number(item.Height)}`,
			function(model: Model, color: Color3, transparency: number)
				local scale = Gizmo.Fit(Vector3.new(item.Radius * 2, item.Height, 0), SPAN)
				local half = item.Height * scale / 2
				Gizmo.Line(
					model,
					Vector3.new(0, -half, 0),
					Vector3.new(0, half, 0),
					math.max(item.Radius * scale * 2, 0.05),
					color,
					transparency
				)
			end
		)
	end,
	LineHandleAdornment = function(source: Instance): Sketch.Plan
		local item = source :: LineHandleAdornment
		return handle(
			source,
			`Line length {Draw.Number(item.Length)} · {Draw.Number(item.Thickness)} px`,
			function(model: Model, color: Color3, transparency: number)
				Gizmo.Line(
					model,
					Vector3.new(0, 0, SPAN / 2),
					Vector3.new(0, 0, -SPAN / 2),
					math.clamp(item.Thickness * 0.03, 0.05, 0.5),
					color,
					transparency
				)
			end
		)
	end,
	ImageHandleAdornment = function(source: Instance): Sketch.Plan
		local item = source :: ImageHandleAdornment
		return handle(
			source,
			`Image {Draw.Number(item.Size.X)} × {Draw.Number(item.Size.Y)}`,
			function(model: Model, color: Color3, transparency: number)
				local size = Vector3.new(item.Size.X, item.Size.Y, 0)
				size *= Gizmo.Fit(size, SPAN)
				local card = Gizmo.Box(model, CFrame.new(), Vector3.new(size.X, size.Y, 0.05), Color3.new(1, 1, 1), 1)
				for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
					local decal = Instance.new("Decal")
					decal.Face = face
					decal.Texture = item.Image
					decal.Color3 = color
					decal.Transparency = transparency
					decal.Parent = card
				end
				Gizmo.Wire(model, CFrame.new(), Vector3.new(size.X, size.Y, 0.05), 0.04, Gizmo.NEUTRAL)
			end
		)
	end,
	Explosion = function(source: Instance): Sketch.Plan
		local item = source :: Explosion
		return {
			draw = function(board: Draw.Board)
				local panel = Draw.Panel(board, NIGHT)
				local center = Vector2.new(90, 67)
				local radius = 16 + 44 * math.clamp(item.BlastRadius / 100, 0, 1)
				local fire = Color3.fromRGB(255, 150, 50)
				for ring = 5, 1, -1 do
					Draw.Disc(panel, center, radius * ring / 5, fire, 0.8)
				end
				Draw.Ring(panel, center, radius, Draw.ACCENT, 2)
				-- Joints break inside this fraction of the blast radius.
				Draw.Ring(panel, center, math.max(radius * alpha(item.DestroyJointRadiusPercent), 2), Draw.BAD, 2)
				for index = 0, 7 do
					local angle = index / 8 * math.pi * 2
					local direction = Vector2.new(math.cos(angle), math.sin(angle))
					Draw.Line(
						panel,
						center + direction * (radius + 3),
						center + direction * (radius + 11),
						Draw.ACCENT,
						2
					)
				end
				Draw.Caption(
					board,
					item.Name,
					`Radius {Draw.Number(item.BlastRadius)} · Pressure {Draw.Number(item.BlastPressure)}`
				)
			end,
		}
	end,
	ForceField = function(source: Instance): Sketch.Plan
		local item = source :: ForceField
		return {
			draw = function(board: Draw.Board)
				local center = Vector2.new(100, 77)
				Draw.Disc(board.canvas, center, 62, Draw.COOL, 0.82)
				Draw.Ring(board.canvas, center, 62, Draw.COOL, 4, if item.Visible then 0 else 0.6)
				Draw.Ring(board.canvas, center, 50, Draw.COOL, 1, 0.5)
				Draw.Icon(board.canvas, "person", 66, 43, 68, board.text, 0.2)
				Draw.Caption(board, item.Name, if item.Visible then "Visible shield" else "Hidden shield")
			end,
		}
	end,
}
function Adornments.Supports(instance: Instance): boolean
	return plans[instance.ClassName] ~= nil
end
function Adornments.Plan(instance: Instance): Sketch.Plan
	return plans[instance.ClassName](instance)
end

function Adornments.IsLegacy(instance: Instance): boolean
	return instance:IsA("Fire") or instance:IsA("Smoke") or instance:IsA("Sparkles")
end
-- A ParticleEmitter that stands in for Fire, Smoke or Sparkles in the 2D particle preview.
function Adornments.Emitter(source: Instance): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	if source:IsA("Fire") then
		local size = math.clamp(source.Size, 2, 30)
		local rise = math.abs(source.Heat) * 0.6 + 2
		emitter.Texture = "rbxasset://textures/particles/fire_main.dds"
		emitter.Color = ColorSequence.new(source.Color, source.SecondaryColor)
		emitter.Size = NumberSequence.new(size * 0.6, size * 0.15)
		emitter.Transparency = NumberSequence.new(0.2, 1)
		emitter.Lifetime = NumberRange.new(0.8, 1.6)
		emitter.Speed = NumberRange.new(rise * 0.7, rise)
		emitter.EmissionDirection = if source.Heat < 0 then Enum.NormalId.Bottom else Enum.NormalId.Top
		emitter.SpreadAngle = Vector2.new(12, 12)
		emitter.Rate = 40
		emitter.TimeScale = source.TimeScale
	elseif source:IsA("Smoke") then
		local size = math.clamp(source.Size, 0.1, 100)
		local rise = math.max(1, math.abs(source.RiseVelocity))
		emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
		emitter.Color = ColorSequence.new(source.Color)
		emitter.Size = NumberSequence.new(math.min(size * 0.5 + 1, 5), math.min(size * 1.5 + 2, 9))
		emitter.Transparency = NumberSequence.new(1 - alpha(source.Opacity), 1)
		emitter.Lifetime = NumberRange.new(3, 5)
		emitter.Speed = NumberRange.new(rise * 0.7, rise)
		emitter.EmissionDirection = if source.RiseVelocity < 0 then Enum.NormalId.Bottom else Enum.NormalId.Top
		emitter.SpreadAngle = Vector2.new(20, 20)
		emitter.RotSpeed = NumberRange.new(-30, 30)
		emitter.Rate = 10
		emitter.TimeScale = source.TimeScale
	elseif source:IsA("Sparkles") then
		emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		emitter.Color = ColorSequence.new(source.SparkleColor)
		emitter.Size = NumberSequence.new(0.9, 0)
		emitter.Transparency = NumberSequence.new(0, 0.6)
		emitter.Lifetime = NumberRange.new(0.5, 1.2)
		emitter.Speed = NumberRange.new(3, 7)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.RotSpeed = NumberRange.new(-90, 90)
		emitter.Rate = 30
		emitter.TimeScale = source.TimeScale
	else
		emitter:Destroy()
		error("Expected Fire, Smoke or Sparkles")
	end
	return emitter
end
function Adornments.MountLegacy(context: Types.PreviewContext)
	local emitter = Adornments.Emitter(context.source)
	context.onCleanup(function()
		emitter:Destroy()
	end)
	Particles.Mount({
		host = context.host,
		source = emitter,
		options = context.options,
		palette = context.palette,
		report = context.report,
		onCleanup = context.onCleanup,
		isAlive = context.isAlive,
		depth = context.depth,
	})
	context.report(`{context.source.ClassName} · animated 2D approximation`)
end
return Adornments
