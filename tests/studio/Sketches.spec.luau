--!strict
-- Diagram previews are planned and built by pure functions, so every card and scene
-- can be built here without a widget. Runs in Lune and in Studio.
local Source = script.Parent.Parent.Source
local Registry = require(Source.Preview.Registry)
local Selection = require(Source.Preview.Selection)
local Playback = require(Source.Preview.Playback)
local Draw = require(Source.Preview.Draw)
local Gizmo = require(Source.Preview.Gizmo)
local Sketch = require(Source.Preview.Sketch)
local Values = require(Source.Preview.Values)
local Environment = require(Source.Preview.Environment)
local Adornments = require(Source.Preview.Adornments)
local Mechanics = require(Source.Preview.Mechanics)
local Interface = require(Source.Preview.Interface)
local AudioFx = require(Source.Preview.AudioFx)
local Characters = require(Source.Preview.Characters)
local Data = require(Source.Preview.Data)
local Details = require(Source.Preview.Details)

local Fixtures = require(script.Parent.SketchFixtures)
local classes, defaults = Fixtures.classes, Fixtures.defaults
local families: { [string]: Sketch.Family } = {
	value = Values,
	environment = Environment,
	adornment = Adornments,
	mechanics = Mechanics,
	uimodifier = Interface,
	audiofx = AudioFx,
	character = Characters,
	data = Data,
	code = Data.Direct,
}

return function(): number
	local count = 0
	local function check(condition: boolean, message: string)
		assert(condition, message)
		count += 1
	end
	-- Builds a plan the way the mount does, as a full tile and as a thumbnail.
	local function build(plan: Sketch.Plan, label: string)
		check(plan.draw ~= nil or plan.scene ~= nil, `{label} has nothing to show`)
		if plan.draw then
			for _, thumbnail in { false, true } do
				local host = Instance.new("Frame")
				local board = Draw.Board(host, nil, thumbnail)
				plan.draw(board)
				check(#board.canvas:GetChildren() > 0, `{label} drew an empty card`)
				host:Destroy()
			end
		end
		if plan.scene then
			local model = plan.scene()
			check(model:FindFirstChildWhichIsA("BasePart", true) ~= nil, `{label} built an empty scene`)
			check(plan.caption ~= nil and #plan.caption > 0, `{label} scene has no caption`)
			model:Destroy()
		end
	end
	local function plan(instance: Instance): Sketch.Plan
		local renderer = Registry.Resolve(instance)
		local family = families[renderer.id]
		assert(family, `No diagram family for {instance.ClassName}`)
		return family.Plan(instance)
	end

	for class, id in classes do
		local instance = Instance.new(class)
		instance.Name = class
		if defaults[class] then
			defaults[class](instance)
		end
		local renderer = Registry.Resolve(instance)
		check(renderer.id == id, `{class} resolved to {renderer.id}, expected {id}`)
		local family = families[id]
		if family then
			check(family.Supports(instance), `{class} is not supported by its own family`)
			build(family.Plan(instance), class)
		end
		instance:Destroy()
	end
	build(Details.Plan(Instance.new("PathfindingModifier")), "Details")

	-- Values that are set, extreme or malformed.
	local flag = Instance.new("BoolValue")
	flag.Value = true
	build(plan(flag), "True BoolValue")
	for _, text in { "rbxassetid://430920848", string.rep("Long text ", 60), "naïve ☃" } do
		local value = Instance.new("StringValue")
		value.Value = text
		build(plan(value), "StringValue")
	end
	check(Values.Asset(" rbxassetid://12345 ") == "rbxassetid://12345", "Asset ID string was not recognised")
	check(Values.Asset("rbxasset://textures/face.png") ~= nil, "Content path was not recognised")
	check(Values.Asset("12345") == nil and Values.Asset("hello rbxassetid://1") == nil, "Plain text became an image")
	for _, vector in { Vector3.new(1, 2, 3), Vector3.new(-4e9, 0, 2e-6), Vector3.new(0 / 0, 1, 1), Vector3.zero } do
		local value = Instance.new("Vector3Value")
		value.Value = vector
		build(plan(value), "Vector3Value")
	end
	local placed = Instance.new("CFrameValue")
	placed.Value = CFrame.new(3, -40, 9) * CFrame.Angles(0.4, 1.2, -2)
	build(plan(placed), "CFrameValue")
	local pointer = Instance.new("ObjectValue")
	build(Values.Unlinked(pointer), "Empty ObjectValue")
	pointer.Value = flag
	build(Values.Unlinked(pointer), "Deep ObjectValue")

	check(Draw.Number(3) == "3" and Draw.Number(0.5) == "0.5" and Draw.Number(-0.0001) == "-1.00e-04", "Number format")
	check(Draw.Number(1234.5678) == "1234.568" and Draw.Number(0 / 0) == "NaN", "Number rounding or NaN")
	check(Draw.Number(2e9) == "2.00e+09" and Draw.Number(math.huge) == "inf", "Large number format")
	check(Draw.Hex(Color3.fromRGB(255, 128, 0)) == "#FF8000", "Hex colour")
	check(Draw.Contrast(Color3.new(1, 1, 1)) == Draw.INK and Draw.Contrast(Color3.new()) == Draw.PAPER, "Contrast")
	check(Gizmo.Nice(0.3) == 0.5 and Gizmo.Nice(7) == 10 and Gizmo.Nice(100) == 100, "Graph range is not a round step")
	check(Gizmo.Nice(0) == 1 and Gizmo.Nice(0 / 0) == 1 and Gizmo.Nice(math.huge) == 1, "Degenerate graph range")
	check(Gizmo.Extent({ Vector3.new(1, -12, 3) }) == 20, "Graph range ignored the largest coordinate")
	check(Gizmo.Fit(Vector3.new(2, 12, 3), 6) == 0.5 and Gizmo.Fit(Vector3.zero, 6) == 1, "Scene scale")
	local graph, extent = Gizmo.Vector(Vector3.new(0, 40, 0))
	check(extent == 50, "Vector graph range")
	local tallest = 0
	for _, part in graph:GetDescendants() do
		if part:IsA("BasePart") then
			tallest = math.max(tallest, part.CFrame.Position.Y + part.Size.X / 2)
		end
	end
	check(tallest > 3.9 and tallest < 6.5, "Vector arrow was not scaled into the graph")
	-- A line is a cylinder, whose length runs along its X axis.
	for _, direction in
		{ Vector3.new(1, 0, 0), Vector3.new(0, 1, 0), Vector3.new(0, -1, 0), Vector3.new(2, -3, 5).Unit }
	do
		local line = Gizmo.Line(graph, Vector3.new(1, 2, 3), Vector3.new(1, 2, 3) + direction * 4, 0.1, Draw.X)
		assert(line, "Line was not drawn")
		check(line.CFrame.RightVector:Dot(direction) > 0.999, "Line does not run between its endpoints")
		check((line.CFrame.Position - (Vector3.new(1, 2, 3) + direction * 2)).Magnitude < 1e-3, "Line is off centre")
		check(math.abs(line.Size.X - 4) < 1e-4 and line.Shape == Enum.PartType.Cylinder, "Line length or shape")
	end
	check(Gizmo.Line(graph, Vector3.zero, Vector3.zero, 0.1, Draw.X) == nil, "Zero-length line was drawn")
	local lifted = Gizmo.Visible(Color3.new(0, 0, 0))
	check(
		lifted.R > 0.4 and lifted.G > 0.4 and lifted.B > 0.4,
		"A black constraint stays invisible on a dark background"
	)
	check(Gizmo.Visible(Color3.new(1, 0.5, 0)) == Color3.new(1, 0.5, 0), "A readable colour was changed")

	-- Lighting.
	local sky = Instance.new("Sky")
	sky.SkyboxBk, sky.SkyboxDn, sky.SkyboxFt = "rbxassetid://1", "rbxassetid://2", "rbxassetid://3"
	sky.SkyboxLf, sky.SkyboxRt, sky.SkyboxUp = "rbxassetid://4", "rbxassetid://5", "rbxassetid://6"
	local box = Environment.SkyBox(sky)
	local textures = { Bk = 1, Dn = 2, Ft = 3, Lf = 4, Rt = 5, Up = 6 }
	local walls: { [string]: BasePart } = {}
	for _, wall in box:GetChildren() do
		local decal = wall:FindFirstChildOfClass("Decal")
		if wall:IsA("BasePart") and decal then
			walls[wall.Name] = wall
			check(
				decal.Texture == `rbxassetid://{textures[wall.Name]}`,
				`Sky wall {wall.Name} has another face's texture`
			)
			check(decal.Face == Enum.NormalId.Front, "Sky face is not on the inward side")
			check(wall.CFrame.LookVector:Dot(-wall.CFrame.Position.Unit) > 0.99, "Sky wall does not face the centre")
			-- The inner surface is the one that carries the texture; adjacent ones share an edge.
			local inner = wall.CFrame.Position + wall.CFrame.LookVector * wall.Size.Z / 2
			local spare = wall.Size.X / 2 - inner.Magnitude
			check(spare >= 0 and spare < 0.05, "Sky walls leave a gap or stretch past their edges")
		end
	end
	-- How the faces join, measured by matching the edges of the engine's default sky textures
	-- (sky512_*): the face past each texture's top edge and past its right edge, seen from inside.
	local joins: { [string]: { top: string, right: string } } = {
		Ft = { top = "Up", right = "Lf" },
		Lf = { top = "Up", right = "Bk" },
		Bk = { top = "Up", right = "Rt" },
		Rt = { top = "Up", right = "Ft" },
		Up = { top = "Lf", right = "Ft" },
		Dn = { top = "Rt", right = "Ft" },
	}
	for name, join in joins do
		local wall = walls[name]
		assert(wall, `Sky wall {name} is missing`)
		-- A viewer at the centre looks along the wall's direction. A Front-face decal is upright
		-- along the wall's up axis and is not mirrored, so its right is the viewer's right.
		local outward = wall.CFrame.Position.Unit
		local top = wall.CFrame.UpVector
		local right = outward:Cross(top)
		check(top:Dot(walls[join.top].CFrame.Position.Unit) > 0.99, `Top of sky face {name} does not meet {join.top}`)
		check(
			right:Dot(walls[join.right].CFrame.Position.Unit) > 0.99,
			`Right of sky face {name} does not meet {join.right}`
		)
	end
	check(walls.Up.CFrame.Position.Y > 0 and walls.Dn.CFrame.Position.Y < 0, "Up/down swapped")
	check(walls.Rt.CFrame.Position.X > 0 and walls.Lf.CFrame.Position.X < 0, "Left/right are not on the X axis")
	local correction = Instance.new("ColorCorrectionEffect")
	local orange = Color3.fromRGB(230, 120, 40)
	local same = Environment.Correct(orange, correction)
	check(
		math.abs(same.R - orange.R) < 1e-4 and math.abs(same.B - orange.B) < 1e-4,
		"Neutral correction changed a colour"
	)
	correction.Saturation = -1
	local grey = Environment.Correct(orange, correction)
	check(math.abs(grey.R - grey.G) < 1e-4 and math.abs(grey.G - grey.B) < 1e-4, "Full desaturation left colour")
	correction.Saturation, correction.Brightness = 0, 1
	check(Environment.Correct(orange, correction) == Color3.new(1, 1, 1), "Brightness did not clip to white")
	correction.Brightness, correction.TintColor = 0, Color3.new(1, 0, 0)
	check(Environment.Correct(orange, correction).G < 0.01, "Tint did not remove a channel")
	for _, mode in Enum.HighlightDepthMode:GetEnumItems() do
		local highlight = Instance.new("Highlight")
		highlight.DepthMode = mode
		build(plan(highlight), "Highlight " .. mode.Name)
	end
	local spot = Instance.new("SpotLight")
	spot.Angle, spot.Range, spot.Enabled = 180, 60, true
	build(plan(spot), "Widest SpotLight")

	-- Legacy effects reuse the particle preview through a stand-in emitter.
	local fire = Instance.new("Fire")
	fire.Color, fire.SecondaryColor, fire.Heat = Color3.new(1, 0, 0), Color3.new(0, 0, 1), -10
	local flames = Adornments.Emitter(fire)
	check(
		flames.Color.Keypoints[1].Value == fire.Color and flames.Color.Keypoints[2].Value == fire.SecondaryColor,
		"Fire colours were not carried to the preview"
	)
	check(flames.EmissionDirection == Enum.NormalId.Bottom, "Negative heat did not burn downward")
	check(flames.Texture ~= "" and flames.Speed.Max > 0 and flames.Lifetime.Max > 0, "Fire stand-in cannot emit")
	for _, class in { "Smoke", "Sparkles" } do
		local emitter = Adornments.Emitter(Instance.new(class))
		check(emitter.Texture ~= "" and emitter.Rate > 0, class .. " stand-in cannot emit")
	end
	check(not pcall(Adornments.Emitter, Instance.new("Folder")), "A non-effect produced an emitter")
	check(Playback.HasControls(fire) and not Playback.HasControls(flag), "Legacy FX lost play/pause controls")

	-- Mechanics with real parts and endpoints.
	local first, second = Instance.new("Part"), Instance.new("Part")
	first.Size, second.Size = Vector3.new(4, 1, 2), Vector3.new(1, 6, 1)
	second.CFrame = CFrame.new(0, 5, 0)
	local motor = Instance.new("Motor6D")
	motor.Part0, motor.Part1, motor.C0 = first, second, CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 1, 0)
	build(plan(motor), "Motor6D with parts")
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = first, second
	build(plan(weld), "WeldConstraint with parts")
	local socket = Instance.new("Attachment")
	socket.CFrame, socket.Parent = CFrame.new(1, 0.5, 0), first
	build(plan(socket), "Attachment on a part")
	local other = Instance.new("Attachment")
	other.Parent = second
	for _, class in
		{ "RopeConstraint", "SpringConstraint", "HingeConstraint", "PrismaticConstraint", "BallSocketConstraint" }
	do
		local constraint = Instance.new(class) :: Constraint
		constraint.Attachment0, constraint.Attachment1 = socket, other
		if constraint:IsA("HingeConstraint") then
			constraint.LimitsEnabled = true
			constraint.LowerAngle, constraint.UpperAngle = -30, 60
		elseif constraint:IsA("BallSocketConstraint") then
			constraint.LimitsEnabled = true
			constraint.UpperAngle = 60
		elseif constraint:IsA("SlidingBallConstraint") then
			constraint.LimitsEnabled = true
			constraint.LowerLimit, constraint.UpperLimit = -2, 6
		end
		build(plan(constraint), class .. " with limits")
	end
	local velocity = Instance.new("LinearVelocity")
	for _, mode in Enum.VelocityConstraintMode:GetEnumItems() do
		velocity.VelocityConstraintMode = mode
		build(plan(velocity), "LinearVelocity " .. mode.Name)
	end

	-- Interface and audio maths.
	local curve, anchors = Interface.Spline({
		{ Position = UDim2.fromOffset(0, 0), LeftTangent = UDim2.new(), RightTangent = UDim2.new() },
		{ Position = UDim2.new(0.5, 0, 0, 20), LeftTangent = UDim2.new(), RightTangent = UDim2.new() },
	}, Vector2.new(200, 100), false)
	check(#anchors == 2 and #curve == 13, "Open path sampled the wrong number of points")
	check(curve[1] == Vector2.zero and (curve[13] - Vector2.new(100, 20)).Magnitude < 1e-3, "Path endpoints moved")
	check((curve[7] - Vector2.new(50, 10)).Magnitude < 1e-3, "Zero tangents did not give a straight segment")
	check(AudioFx.Response("Lowpass12dB", 0.1, 0.707, 0) > -1, "Lowpass cut its passband")
	check(AudioFx.Response("Lowpass12dB", 8, 0.707, 0) < -30, "Lowpass kept its stopband")
	check(
		AudioFx.Response("Lowpass48dB", 8, 0.707, 0) < AudioFx.Response("Lowpass12dB", 8, 0.707, 0) * 3,
		"Steeper lowpass did not fall faster"
	)
	check(AudioFx.Response("Highpass12dB", 0.1, 0.707, 0) < -30, "Highpass kept its stopband")
	check(AudioFx.Response("Notch", 1, 1, 0) < -60, "Notch did not cut its centre")
	check(math.abs(AudioFx.Response("Peak", 1, 1, 6) - 6) < 1e-6, "Peak missed its gain at the centre")
	check(AudioFx.Response("HighShelf", 100, 1, -12) < -11.9, "High shelf did not reach its gain")
	local group = Instance.new("SoundGroup")
	Instance.new("EchoSoundEffect").Parent = group
	group.Volume = 2.5
	build(plan(group), "Amplified SoundGroup")

	-- Data.
	local lines, total = Data.Lines("local a = 1\r\n\tprint(a)\n\nreturn a", 2)
	check(total == 4 and #lines == 2, "Line count or limit")
	check(lines[1] == "local a = 1" and lines[2] == "  print(a)", "Line endings or tabs")
	lines, total = Data.Lines("", 5)
	check(total == 0 and #lines == 0, "Empty source has lines")
	lines, total = Data.Lines("one line", 5)
	check(total == 1 and lines[1] == "one line", "Single line source")
	local module = Instance.new("ModuleScript")
	module.Source = "local M = {}\n\tM.value = 1\nreturn M"
	build(plan(module), "ModuleScript with source")
	local series, floor, ceiling = Data.Normalise({
		{ color = Draw.X, points = { Vector2.new(1, -10), Vector2.new(3, 30) } },
		{ color = Draw.Y, points = { Vector2.new(2, 10) } },
	})
	check(floor == Vector2.new(1, -10) and ceiling == Vector2.new(3, 30), "Chart range")
	check(series[1].points[1].X == 0 and series[1].points[2].X == 1, "Chart time axis")
	check(math.abs(series[2].points[1].Y - 0.5) < 1e-6, "Chart value axis")
	local flat = Data.Normalise({ { color = Draw.X, points = { Vector2.new(4, 4) } } })
	check(flat[1].points[1] == Vector2.new(0.5, 0.5), "A single key was not centred")
	local dialog = Instance.new("Dialog")
	dialog.InitialPrompt = "Hello there"
	local choice = Instance.new("DialogChoice")
	choice.UserDialog, choice.Parent = "Who are you?", dialog
	build(plan(dialog), "Dialog with a choice")
	local text, color = Details.Describe(true)
	check(text == "true" and color == Draw.GOOD, "Boolean attribute chip")
	text = Details.Describe("a string that is far too long for a chip")
	check(#text < 24 and text:sub(1, 1) == '"', "Long string attribute was not shortened")
	check(Details.Describe(Vector3.zero) == "Vector3" and Details.Describe(12.5) == "12.5", "Typed attribute chips")
	local tagged = Instance.new("PathfindingModifier")
	tagged:AddTag("Hazard")
	tagged:SetAttribute("Damage", 12)
	tagged:SetAttribute("Lethal", false)
	tagged:SetAttribute("Label", "lava")
	build(Details.Plan(tagged), "Details with tags and attributes")

	-- Expansion: diagram classes earn tiles; code, signals and detail cards only when selected.
	local folder = Instance.new("Folder")
	local shown: { Instance } = { flag, Instance.new("Highlight"), Instance.new("UIGradient"), Instance.new("Team") }
	local hidden: { Instance } = {
		module,
		Instance.new("RemoteEvent"),
		Instance.new("Camera"),
		Instance.new("PathfindingModifier"),
	}
	for _, item in shown do
		item.Parent = folder
		check(Registry.Expands(item), `{item.ClassName} is hidden when its folder expands`)
	end
	for _, item in hidden do
		item.Parent = folder
		check(not Registry.Expands(item), `{item.ClassName} floods an expanded folder`)
	end
	local expanded = Selection.Expand({ folder })
	check(#expanded == #shown, "Expanded folder shows the wrong tiles")
	expanded = Selection.Expand({ folder, module, hidden[4] })
	check(#expanded == #shown + 2, "Directly selected code or details were dropped")
	return count
end
