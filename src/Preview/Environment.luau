--!strict
-- Lighting-service objects: skyboxes, atmosphere, clouds, post-processing and lights.
-- ViewportFrames render none of these, so each is drawn as a labelled diagram.
local Types = require(script.Parent.Parent.Shared.Types)
local Draw = require(script.Parent.Draw)
local Gizmo = require(script.Parent.Gizmo)
local Sketch = require(script.Parent.Sketch)
local World = require(script.Parent.World)
local Environment = {}
local NIGHT = Color3.fromRGB(16, 18, 24)

local function off(enabled: boolean): string
	return if enabled then "" else " · off"
end

type Face = { name: string, texture: string, direction: Vector3, up: Vector3 }
-- Six inward-facing walls, placed as the engine places the sky faces. Seen from inside and
-- not mirrored, turning right from Ft shows Lf, then Bk, then Rt. The top of the Up texture
-- is toward Lf and the top of the Dn texture is toward Rt; the right of both is toward Ft.
-- These joins were measured on the engine's default sky textures.
function Environment.SkyBox(sky: Sky): Model
	local model = Instance.new("Model")
	model.Name = "SkyBox"
	local reach, thickness, overlap = 50, 0.2, 0.02
	local faces: { Face } = {
		{ name = "Ft", texture = sky.SkyboxFt, direction = Vector3.new(0, 0, 1), up = Vector3.new(0, 1, 0) },
		{ name = "Bk", texture = sky.SkyboxBk, direction = Vector3.new(0, 0, -1), up = Vector3.new(0, 1, 0) },
		{ name = "Lf", texture = sky.SkyboxLf, direction = Vector3.new(-1, 0, 0), up = Vector3.new(0, 1, 0) },
		{ name = "Rt", texture = sky.SkyboxRt, direction = Vector3.new(1, 0, 0), up = Vector3.new(0, 1, 0) },
		{ name = "Up", texture = sky.SkyboxUp, direction = Vector3.new(0, 1, 0), up = Vector3.new(-1, 0, 0) },
		{ name = "Dn", texture = sky.SkyboxDn, direction = Vector3.new(0, -1, 0), up = Vector3.new(1, 0, 0) },
	}
	for _, face in faces do
		-- The wall looks at the centre, so its Front face is the one seen from inside: a
		-- decal there is upright along the wall's up axis and is not mirrored.
		-- The inner surface is at the reach, so adjacent textures meet at the corners. Each
		-- wall is a hair wider than the box, so rounding cannot open a gap between two walls.
		local wall = Gizmo.Box(
			model,
			Gizmo.Facing(face.direction * (reach + thickness / 2), -face.direction, face.up),
			Vector3.new(reach * 2 + overlap, reach * 2 + overlap, thickness),
			Color3.new(1, 1, 1)
		)
		wall.Name = face.name
		local decal = Instance.new("Decal")
		decal.Face = Enum.NormalId.Front
		decal.Texture = face.texture
		decal.Parent = wall
	end
	return model
end
function Environment.MountSky(context: Types.PreviewContext)
	local sky = context.source
	assert(sky:IsA("Sky"), "Expected Sky")
	local model = Environment.SkyBox(sky)
	local viewport = Instance.new("ViewportFrame")
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.BackgroundTransparency = 1
	-- Full ambient and no key light show the textures as authored.
	viewport.Ambient = Color3.new(1, 1, 1)
	viewport.LightColor = Color3.new(0, 0, 0)
	viewport.Active = not context.options.thumbnail
	viewport.Parent = context.host
	context.onCleanup(function()
		viewport:Destroy()
	end)
	model.Parent = viewport
	local camera = Instance.new("Camera")
	camera.FieldOfView = 70
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	local yaw, pitch = math.rad(25), math.rad(8)
	local function aim()
		camera.CFrame = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	end
	aim()
	if not context.options.thumbnail then
		context.onCleanup(World.Drag(viewport, function(delta: Vector2)
			yaw += delta.X * 0.006
			pitch = math.clamp(pitch + delta.Y * 0.006, -1.5, 1.5)
			aim()
		end))
		local wheel = viewport.InputChanged:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseWheel then
				camera.FieldOfView = math.clamp(camera.FieldOfView - input.Position.Z * 5, 30, 100)
			end
		end)
		context.onCleanup(function()
			wheel:Disconnect()
		end)
	end
	Sketch.Caption(context, {
		sky.Name,
		`{sky.StarCount} stars · sun {Draw.Number(sky.SunAngularSize)}° · moon {Draw.Number(sky.MoonAngularSize)}°`,
	})
	context.report("Skybox interior · drag to look around · scroll to zoom")
end

local function atmosphere(source: Instance): Sketch.Plan
	local item = source :: Atmosphere
	return {
		draw = function(board: Draw.Board)
			local panel = Draw.Panel(board, Color3.new(1, 1, 1))
			local haze = math.clamp(item.Haze / 10, 0, 1)
			local zenith = Color3.fromRGB(64, 118, 214):Lerp(item.Color, haze * 0.8)
			Draw.Gradient(panel, ColorSequence.new(zenith, item.Color), 90)
			local sun = Vector2.new(138, 32)
			for ring = 3, 1, -1 do
				Draw.Disc(
					panel,
					sun,
					9 + ring * (3 + item.Glare * 2.2),
					Color3.fromRGB(255, 244, 214),
					0.72 + ring * 0.07
				)
			end
			Draw.Disc(panel, sun, 9, Color3.fromRGB(255, 244, 214))
			-- Hills from far to near: distance fades each one into the atmosphere colours.
			local ground = Color3.fromRGB(46, 74, 58)
			for layer = 1, 5 do
				local distance = (6 - layer) / 5
				local fog = math.clamp(1 - math.exp(-item.Density * 5 * distance), 0, 1)
				local tint = item.Color:Lerp(item.Decay, math.clamp(distance * haze, 0, 1))
				local hill = Draw.Box(panel, -50 + (layer * 53) % 70, 44 + layer * 13, 220, 130, ground:Lerp(tint, fog))
				Draw.Round(hill)
			end
			Draw.Caption(board, item.Name, `Density {Draw.Number(item.Density)} · Haze {Draw.Number(item.Haze)}`)
		end,
	}
end
local PUFFS: { { number } } = {
	{ 78, 42, 30 },
	{ 108, 52, 26 },
	{ 50, 50, 24 },
	{ 98, 96, 28 },
	{ 132, 46, 20 },
	{ 66, 92, 24 },
	{ 130, 90, 22 },
	{ 36, 86, 18 },
	{ 154, 70, 18 },
}
local function clouds(source: Instance): Sketch.Plan
	local item = source :: Clouds
	return {
		draw = function(board: Draw.Board)
			local panel = Draw.Panel(board, Color3.fromRGB(96, 160, 232))
			local count = math.clamp(math.floor(item.Cover * #PUFFS + 0.5), 0, #PUFFS)
			local transparency = 1 - math.clamp(0.2 + item.Density * 0.8, 0, 1)
			for index = 1, count do
				local puff = PUFFS[index]
				Draw.Disc(panel, Vector2.new(puff[1], puff[2]), puff[3], item.Color, transparency)
			end
			Draw.Caption(
				board,
				item.Name,
				`Cover {Draw.Number(item.Cover)} · Density {Draw.Number(item.Density)}{off(item.Enabled)}`
			)
		end,
	}
end

-- Approximates ColorCorrectionEffect on one colour: tint, contrast, brightness, saturation.
function Environment.Correct(color: Color3, effect: ColorCorrectionEffect): Color3
	local function grade(value: number, tint: number): number
		return (value * tint - 0.5) * (1 + effect.Contrast) + 0.5 + effect.Brightness
	end
	local r = grade(color.R, effect.TintColor.R)
	local g = grade(color.G, effect.TintColor.G)
	local b = grade(color.B, effect.TintColor.B)
	local luma = 0.299 * r + 0.587 * g + 0.114 * b
	local keep = 1 + effect.Saturation
	return Color3.new(
		math.clamp(luma + (r - luma) * keep, 0, 1),
		math.clamp(luma + (g - luma) * keep, 0, 1),
		math.clamp(luma + (b - luma) * keep, 0, 1)
	)
end
local SKIN: { Color3 } = {
	Color3.fromRGB(255, 224, 196),
	Color3.fromRGB(240, 194, 160),
	Color3.fromRGB(224, 172, 125),
	Color3.fromRGB(198, 134, 88),
	Color3.fromRGB(141, 85, 54),
	Color3.fromRGB(92, 56, 36),
}
-- A reference palette: a hue ramp, a grey ramp and skin tones.
local function palette(parent: Instance, y: number, grade: (Color3) -> Color3)
	for index = 0, 11 do
		Draw.Box(parent, 16 + index * 14, y, 14, 18, grade(Color3.fromHSV(index / 12, 0.8, 0.95)))
	end
	for index = 0, 7 do
		Draw.Box(parent, 16 + index * 21, y + 18, 21, 18, grade(Color3.new(index / 7, index / 7, index / 7)))
	end
	for index, tone in SKIN do
		Draw.Box(parent, 16 + (index - 1) * 28, y + 36, 28, 18, grade(tone))
	end
end
local function colorCorrection(source: Instance): Sketch.Plan
	local item = source :: ColorCorrectionEffect
	return {
		draw = function(board: Draw.Board)
			local label: Draw.TextOptions = { size = 12, align = "Left", transparency = 0.35 }
			Draw.Text(board.canvas, "original", 16, 4, 168, 14, board.text, label)
			palette(board.canvas, 18, function(color: Color3): Color3
				return color
			end)
			Draw.Text(board.canvas, "with effect", 16, 74, 168, 14, board.text, label)
			palette(board.canvas, 88, function(color: Color3): Color3
				return if item.Enabled then Environment.Correct(color, item) else color
			end)
			Draw.Caption(
				board,
				item.Name,
				`B {Draw.Number(item.Brightness)} · C {Draw.Number(item.Contrast)} · S {Draw.Number(item.Saturation)}{off(
					item.Enabled
				)}`
			)
		end,
	}
end
local function colorGrading(source: Instance): Sketch.Plan
	local item = source :: ColorGradingEffect
	return {
		draw = function(board: Draw.Board)
			Draw.Icon(board.canvas, "palette", 62, 14, 76, board.text, 0.2)
			Draw.Text(board.canvas, item.TonemapperPreset.Name, 12, 98, 176, 34, board.text, { size = 26, bold = true })
			Draw.Caption(board, item.Name, "Tonemapper preset" .. off(item.Enabled))
		end,
	}
end
local function bloom(source: Instance): Sketch.Plan
	local item = source :: BloomEffect
	return {
		draw = function(board: Draw.Board)
			local panel = Draw.Panel(board, NIGHT)
			local white = Color3.new(1, 1, 1)
			-- Three lights of rising brightness; only those above Threshold bloom.
			for index, level in { 1, 2, 4 } do
				local center = Vector2.new(34 + (index - 1) * 56, 60)
				if item.Enabled and level > item.Threshold then
					local halo = 1 - math.clamp(item.Intensity * 0.22, 0.03, 0.4)
					for ring = 4, 1, -1 do
						Draw.Disc(panel, center, 10 + math.clamp(item.Size, 0, 56) / 56 * 26 * ring / 4, white, halo)
					end
				end
				Draw.Disc(panel, center, 10, NIGHT:Lerp(white, 0.55 + index * 0.15))
				Draw.Text(panel, `{level}×`, center.X - 24, 102, 48, 16, Draw.PAPER, { size = 13, transparency = 0.3 })
			end
			Draw.Caption(
				board,
				item.Name,
				`Intensity {Draw.Number(item.Intensity)} · Size {Draw.Number(item.Size)} · Threshold {Draw.Number(
					item.Threshold
				)}{off(item.Enabled)}`
			)
		end,
	}
end
local function blur(source: Instance): Sketch.Plan
	local item = source :: BlurEffect
	return {
		draw = function(board: Draw.Board)
			local panel = Draw.Panel(board)
			local radius = if item.Enabled then math.clamp(item.Size, 0, 56) / 56 * 16 else 0
			local function sample(offset: Vector2, transparency: number)
				Draw.Text(panel, "Aa", offset.X, 17 + offset.Y, 180, 100, board.text, {
					size = 84,
					bold = true,
					transparency = transparency,
				})
			end
			if radius < 0.5 then
				sample(Vector2.zero, 0)
			else
				-- Offset copies stand in for a blur kernel the GUI cannot render.
				sample(Vector2.zero, 0.86)
				for index = 0, 11 do
					local angle = index / 12 * math.pi * 2
					sample(Vector2.new(math.cos(angle), math.sin(angle)) * radius, 0.86)
				end
				for index = 0, 5 do
					local angle = index / 6 * math.pi * 2
					sample(Vector2.new(math.cos(angle), math.sin(angle)) * radius / 2, 0.86)
				end
			end
			Draw.Caption(board, item.Name, `Size {Draw.Number(item.Size)}{off(item.Enabled)}`)
		end,
	}
end
local function depthOfField(source: Instance): Sketch.Plan
	local item = source :: DepthOfFieldEffect
	return {
		draw = function(board: Draw.Board)
			local focus, radius = item.FocusDistance, item.InFocusRadius
			local reach = Gizmo.Nice(math.max((focus + radius) * 1.5, 20))
			local width, height = 168, 92
			local plot = Draw.Plot(board, 16, 22, width, height)
			local near = math.clamp((focus - radius) / reach, 0, 1)
			local far = math.clamp((focus + radius) / reach, 0, 1)
			Draw.Box(plot, near * width, 0, math.max((far - near) * width, 2), height, Draw.GOOD, 0.65)
			-- Blur strength against distance: zero inside the focus band.
			Draw.Curve(plot, width, height, {
				Vector2.new(0, item.NearIntensity * 0.9),
				Vector2.new(near, 0),
				Vector2.new(far, 0),
				Vector2.new(1, item.FarIntensity * 0.9),
			}, Draw.ACCENT, 3)
			local small: Draw.TextOptions = { size = 12, transparency = 0.35 }
			Draw.Text(board.canvas, "blur by distance", 16, 6, 168, 14, board.text, small)
			Draw.Text(board.canvas, "0", 10, 116, 20, 14, board.text, small)
			Draw.Text(board.canvas, Draw.Number(reach), 150, 116, 40, 14, board.text, small)
			Draw.Text(
				board.canvas,
				Draw.Number(focus),
				math.clamp(16 + (near + far) / 2 * width - 20, 26, 126),
				116,
				40,
				14,
				Draw.GOOD,
				{ size = 12, bold = true }
			)
			Draw.Caption(
				board,
				item.Name,
				`Focus {Draw.Number(focus)} ± {Draw.Number(radius)} studs{off(item.Enabled)}`
			)
		end,
	}
end
local function sunRays(source: Instance): Sketch.Plan
	local item = source :: SunRaysEffect
	return {
		draw = function(board: Draw.Board)
			local panel = Draw.Panel(board, Color3.fromRGB(24, 34, 64))
			local center = Vector2.new(90, 67)
			local warm = Color3.fromRGB(255, 226, 150)
			if item.Enabled then
				local strength = math.clamp(item.Intensity, 0.05, 1) * 0.9
				for index = 0, 17 do
					local angle = index / 18 * math.pi * 2
					local direction = Vector2.new(math.cos(angle), math.sin(angle))
					local reach = 28 + math.clamp(item.Spread, 0, 1) * 60
					Draw.Fade(
						Draw.Line(panel, center + direction * 16, center + direction * reach, warm, 4),
						1 - strength,
						1
					)
				end
			end
			Draw.Disc(panel, center, 13, warm)
			Draw.Caption(
				board,
				item.Name,
				`Intensity {Draw.Number(item.Intensity)} · Spread {Draw.Number(item.Spread)}{off(item.Enabled)}`
			)
		end,
	}
end

local function reach(range: number, base: number, span: number): number
	return base + span * math.clamp(range / 60, 0, 1)
end
local function pointLight(source: Instance): Sketch.Plan
	local item = source :: PointLight
	return {
		draw = function(board: Draw.Board)
			local panel = Draw.Panel(board, NIGHT)
			local center = Vector2.new(90, 67)
			local radius = reach(item.Range, 18, 46)
			if item.Enabled then
				local strength = math.clamp(0.05 + item.Brightness * 0.06, 0.03, 0.3)
				for ring = 8, 1, -1 do
					Draw.Disc(panel, center, radius * ring / 8, item.Color, 1 - strength)
				end
			end
			Draw.Ring(panel, center, radius, item.Color, 1, 0.45)
			Draw.Disc(panel, center, 7, item.Color:Lerp(Color3.new(1, 1, 1), if item.Enabled then 0.6 else 0))
			Draw.Caption(
				board,
				item.Name,
				`Range {Draw.Number(item.Range)} · Brightness {Draw.Number(item.Brightness)}{off(item.Enabled)}`
			)
		end,
	}
end
-- A fan of fading rays from one point, spread over the light's angle.
local function fan(
	panel: Frame,
	origin: Vector2,
	angle: number,
	length: number,
	color: Color3,
	start: number,
	step: number
)
	local half = math.clamp(angle, 0, 180) / 2
	local count = math.max(1, math.ceil(half * 2 / step))
	for index = 0, count do
		local radians = math.rad(-half + half * 2 * index / count)
		local tip = origin + Vector2.new(math.cos(radians), math.sin(radians)) * length
		Draw.Fade(Draw.Line(panel, origin, tip, color, 5), start, 1)
	end
end
local function beamLight(source: Instance, surface: boolean): Sketch.Plan
	local item = source :: SpotLight | SurfaceLight
	return {
		draw = function(board: Draw.Board)
			local panel = Draw.Panel(board, NIGHT)
			local length = reach(item.Range, 40, 106)
			local origin = Vector2.new(24, 67)
			if item.Enabled then
				if surface then
					local start = math.clamp(1 - (0.1 + item.Brightness * 0.08), 0.5, 0.92)
					for offset = -30, 30, 15 do
						fan(panel, origin + Vector2.new(0, offset), item.Angle, length, item.Color, start, 12)
					end
				else
					fan(
						panel,
						origin,
						item.Angle,
						length,
						item.Color,
						math.clamp(1 - (0.25 + item.Brightness * 0.2), 0.15, 0.8),
						3
					)
				end
			end
			local housing = Color3.fromRGB(190, 196, 208)
			if surface then
				Draw.Box(panel, origin.X - 6, origin.Y - 36, 6, 72, housing)
			else
				Draw.Box(panel, origin.X - 14, origin.Y - 9, 14, 18, housing)
			end
			Draw.Caption(
				board,
				item.Name,
				`{Draw.Number(item.Angle)}° · Range {Draw.Number(item.Range)} · {item.Face.Name}{off(item.Enabled)}`
			)
		end,
	}
end
local plans: { [string]: (Instance) -> Sketch.Plan } = {
	Atmosphere = atmosphere,
	Clouds = clouds,
	ColorCorrectionEffect = colorCorrection,
	ColorGradingEffect = colorGrading,
	BloomEffect = bloom,
	BlurEffect = blur,
	DepthOfFieldEffect = depthOfField,
	SunRaysEffect = sunRays,
	PointLight = pointLight,
	SpotLight = function(source: Instance): Sketch.Plan
		return beamLight(source, false)
	end,
	SurfaceLight = function(source: Instance): Sketch.Plan
		return beamLight(source, true)
	end,
}
function Environment.Supports(instance: Instance): boolean
	return plans[instance.ClassName] ~= nil
end
function Environment.Plan(instance: Instance): Sketch.Plan
	return plans[instance.ClassName](instance)
end
return Environment
