--!strict
-- Example instances for the diagram preview stories, grouped by renderer family.
local Diagrams = {}
type Properties = { [string]: any }

local function make(parent: Instance, className: string, name: string, properties: Properties?): Instance
	local instance = Instance.new(className)
	instance.Name = name
	if properties then
		for key, value in properties do
			(instance :: any)[key] = value
		end
	end
	instance.Parent = parent
	return instance
end

function Diagrams.Values(root: Instance): { Instance }
	local target =
		make(root, "Part", "Link target", { Size = Vector3.new(4, 1, 2), Color = Color3.fromRGB(255, 170, 60) })
	return {
		make(root, "BoolValue", "IsEnabled", { Value = true }),
		make(root, "BoolValue", "IsLocked", { Value = false }),
		make(root, "IntValue", "Coins", { Value = 1250 }),
		make(root, "NumberValue", "Multiplier", { Value = 1.75 }),
		make(root, "StringValue", "Greeting", { Value = "Welcome back. The shop restocks at noon." }),
		make(root, "StringValue", "Icon", { Value = "rbxasset://textures/ui/LegacyRbxGui/brickSide.png" }),
		make(root, "Color3Value", "Accent", { Value = Color3.fromRGB(255, 128, 0) }),
		make(root, "BrickColorValue", "TeamPaint", { Value = BrickColor.new("Bright blue") }),
		make(root, "Vector3Value", "LaunchDirection", { Value = Vector3.new(3, 4, -2) }),
		make(root, "CFrameValue", "SpawnPoint", { Value = CFrame.new(-6, 8, 4) * CFrame.Angles(0.5, 1, 0) }),
		make(root, "RayValue", "Aim", { Value = Ray.new(Vector3.new(1, 1, 1), Vector3.new(2, 3, -4)) }),
		make(root, "ObjectValue", "Linked part", { Value = target }),
		make(root, "ObjectValue", "Empty link"),
	}
end

function Diagrams.Environment(root: Instance): { Instance }
	return {
		make(root, "Sky", "Default sky"),
		make(root, "Atmosphere", "Dusty haze", {
			Density = 0.4,
			Haze = 2,
			Glare = 1,
			Color = Color3.fromRGB(199, 170, 107),
			Decay = Color3.fromRGB(92, 60, 13),
		}),
		make(root, "Clouds", "Overcast", { Cover = 0.7, Density = 0.6 }),
		make(root, "ColorCorrectionEffect", "Faded warm", {
			Saturation = -0.6,
			Contrast = 0.3,
			Brightness = 0.05,
			TintColor = Color3.fromRGB(255, 220, 190),
		}),
		make(root, "ColorGradingEffect", "Tonemapper"),
		make(root, "BloomEffect", "Strong bloom", { Intensity = 1, Size = 40, Threshold = 1.5 }),
		make(root, "BlurEffect", "Menu blur", { Size = 24 }),
		make(root, "DepthOfFieldEffect", "Portrait focus", {
			FocusDistance = 30,
			InFocusRadius = 10,
			NearIntensity = 0.6,
			FarIntensity = 0.9,
		}),
		make(root, "SunRaysEffect", "God rays", { Intensity = 0.5, Spread = 0.7 }),
		make(root, "PointLight", "Lantern", { Range = 24, Brightness = 2, Color = Color3.fromRGB(255, 200, 120) }),
		make(root, "SpotLight", "Stage spot", {
			Range = 30,
			Brightness = 2,
			Angle = 70,
			Color = Color3.fromRGB(140, 200, 255),
		}),
		make(root, "SurfaceLight", "Panel light", {
			Range = 20,
			Brightness = 2,
			Angle = 100,
			Color = Color3.fromRGB(190, 255, 170),
		}),
	}
end

function Diagrams.Adornments(root: Instance): { Instance }
	return {
		make(root, "Highlight", "Always on top", {
			FillColor = Color3.fromRGB(255, 80, 80),
			FillTransparency = 0.5,
			OutlineColor = Color3.new(1, 1, 1),
		}),
		make(root, "Highlight", "Occluded", {
			DepthMode = Enum.HighlightDepthMode.Occluded,
			FillColor = Color3.fromRGB(80, 200, 255),
		}),
		make(root, "SelectionBox", "Selection box", {
			Color3 = Color3.fromRGB(13, 105, 172),
			LineThickness = 0.15,
			SurfaceColor3 = Color3.fromRGB(13, 105, 172),
			SurfaceTransparency = 0.8,
		}),
		make(root, "SelectionSphere", "Selection sphere"),
		make(root, "BoxHandleAdornment", "Box handle", {
			Size = Vector3.new(4, 1, 2),
			Color3 = Color3.fromRGB(255, 90, 90),
			Transparency = 0.3,
		}),
		make(root, "SphereHandleAdornment", "Sphere handle", { Radius = 1.5 }),
		make(
			root,
			"ConeHandleAdornment",
			"Cone handle",
			{ Height = 3, Radius = 1, Color3 = Color3.fromRGB(90, 220, 120) }
		),
		make(root, "CylinderHandleAdornment", "Cylinder handle", {
			Height = 1,
			Radius = 2,
			Color3 = Color3.fromRGB(240, 200, 60),
		}),
		make(root, "LineHandleAdornment", "Line handle", { Length = 5, Thickness = 4 }),
		make(root, "Explosion", "Blast", { BlastRadius = 40, DestroyJointRadiusPercent = 0.5 }),
		make(root, "ForceField", "Shield"),
		make(root, "Fire", "Campfire", { Heat = 12, Size = 6 }),
		make(root, "Smoke", "Chimney smoke", { RiseVelocity = 4, Opacity = 0.4 }),
		make(root, "Sparkles", "Pickup sparkles", { SparkleColor = Color3.fromRGB(255, 220, 120) }),
	}
end

function Diagrams.Mechanics(root: Instance): { Instance }
	local base = make(root, "Part", "Base", { Size = Vector3.new(6, 2, 3), Anchored = true })
	local arm =
		make(root, "Part", "Arm", { Size = Vector3.new(1, 4, 1), CFrame = CFrame.new(5, 3, 0), Anchored = true })
	local a = make(base, "Attachment", "Mount", { CFrame = CFrame.new(2, 1, 0) * CFrame.Angles(0, 0, 0.6) })
	local b = make(arm, "Attachment", "Grip", { CFrame = CFrame.new(0, -2, 0) })
	local ends = { Attachment0 = a, Attachment1 = b }
	local function linked(className: string, name: string, properties: Properties?): Instance
		local all = table.clone(ends) :: Properties
		if properties then
			for key, value in properties do
				all[key] = value
			end
		end
		return make(base, className, name, all)
	end
	return {
		a,
		make(
			base,
			"Motor6D",
			"Shoulder",
			{ Part0 = base, Part1 = arm, C0 = CFrame.new(1, 0.5, 0), C1 = CFrame.new(-0.5, 0.5, 0) }
		),
		make(base, "WeldConstraint", "Weld", { Part0 = base, Part1 = arm }),
		linked("RopeConstraint", "Rope", { Length = 9 }),
		linked("RodConstraint", "Rod"),
		linked("SpringConstraint", "Spring", { Coils = 6, Radius = 0.6 }),
		linked("HingeConstraint", "Door hinge", { LimitsEnabled = true, LowerAngle = -30, UpperAngle = 80 }),
		linked("PrismaticConstraint", "Slider", { LimitsEnabled = true, LowerLimit = -2, UpperLimit = 5 }),
		linked("BallSocketConstraint", "Shoulder socket", { LimitsEnabled = true, UpperAngle = 40 }),
		linked("AlignPosition", "Follow"),
		make(base, "VectorForce", "Lift", { Attachment0 = a, Force = Vector3.new(0, 500, 200) }),
		make(base, "LinearVelocity", "Conveyor", { Attachment0 = a, VectorVelocity = Vector3.new(12, 0, 4) }),
		make(base, "AngularVelocity", "Spin", { Attachment0 = a, AngularVelocity = Vector3.new(0, 6, 0) }),
	}
end

function Diagrams.Interface(root: Instance): { Instance }
	return {
		make(root, "UIGradient", "Sunset gradient", {
			Color = ColorSequence.new(Color3.fromRGB(255, 80, 120), Color3.fromRGB(80, 120, 255)),
			Rotation = 45,
		}),
		make(root, "UIStroke", "Outline", { Thickness = 3, Color = Color3.fromRGB(255, 200, 60) }),
		make(root, "UICorner", "Rounded", { CornerRadius = UDim.new(0, 16) }),
		make(root, "UIListLayout", "Row list", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 6),
		}),
		make(
			root,
			"UIGridLayout",
			"Grid",
			{ CellSize = UDim2.fromOffset(36, 36), CellPadding = UDim2.fromOffset(6, 6) }
		),
		make(root, "UITableLayout", "Table"),
		make(root, "UIPageLayout", "Pages"),
		make(root, "UIPadding", "Padding", {
			PaddingLeft = UDim.new(0, 16),
			PaddingTop = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 16),
			PaddingBottom = UDim.new(0, 24),
		}),
		make(root, "UIFlexItem", "Grow", { FlexMode = Enum.UIFlexMode.Grow }),
		make(root, "UIAspectRatioConstraint", "Widescreen", { AspectRatio = 16 / 9 }),
		make(root, "UISizeConstraint", "Size limits", { MaxSize = Vector2.new(120, 60) }),
		make(root, "UITextSizeConstraint", "Text limits", { MinTextSize = 10, MaxTextSize = 24 }),
		make(root, "UIScale", "Shrink", { Scale = 0.6 }),
	}
end

function Diagrams.Audio(root: Instance): { Instance }
	return {
		make(root, "SoundGroup", "Music group", { Volume = 0.7 }),
		make(root, "EqualizerSoundEffect", "Radio EQ", { LowGain = 6, MidGain = -10, HighGain = 3 }),
		make(root, "ReverbSoundEffect", "Cave reverb", { DecayTime = 2.5 }),
		make(root, "EchoSoundEffect", "Canyon echo", { Delay = 0.4, Feedback = 0.6 }),
		make(root, "CompressorSoundEffect", "Compressor", { Threshold = -30, Ratio = 6 }),
		make(root, "DistortionSoundEffect", "Overdrive", { Level = 0.6 }),
		make(root, "ChorusSoundEffect", "Chorus", { Rate = 3, Depth = 0.8 }),
		make(root, "FlangeSoundEffect", "Flanger"),
		make(root, "TremoloSoundEffect", "Tremolo"),
		make(root, "PitchShiftSoundEffect", "Chipmunk", { Octave = 1.5 }),
		make(root, "AudioFilter", "Peak filter", { Frequency = 1200, Q = 2, Gain = 6 }),
		make(root, "AudioFader", "Fader", { Volume = 0.5 }),
		make(root, "AudioPlayer", "Player"),
	}
end

function Diagrams.Data(root: Instance): { Instance }
	local dialog = make(root, "Dialog", "Shopkeeper", { InitialPrompt = "Welcome, traveller. What brings you here?" })
	local choice = make(dialog, "DialogChoice", "Ask about town", {
		UserDialog = "Tell me about the town",
		ResponseDialog = "It was founded long ago by miners from the north.",
	})
	make(dialog, "DialogChoice", "Leave", { UserDialog = "Goodbye" })
	local details = make(root, "PathfindingModifier", "Lava (details card)")
	details:AddTag("Hazard")
	details:SetAttribute("Damage", 12)
	details:SetAttribute("Lethal", false)
	details:SetAttribute("Label", "lava")
	return {
		make(root, "BodyColors", "Body colours", {
			HeadColor3 = Color3.fromRGB(245, 205, 48),
			TorsoColor3 = Color3.fromRGB(13, 105, 172),
			LeftArmColor3 = Color3.fromRGB(245, 205, 48),
			RightArmColor3 = Color3.fromRGB(196, 40, 28),
			LeftLegColor3 = Color3.fromRGB(75, 151, 75),
			RightLegColor3 = Color3.fromRGB(40, 127, 71),
		}),
		make(root, "Humanoid", "Humanoid", { MaxHealth = 100, Health = 60 }),
		make(root, "HumanoidDescription", "Outfit"),
		make(root, "Team", "Red team", { TeamColor = BrickColor.new("Bright red") }),
		make(
			root,
			"ProximityPrompt",
			"Open chest",
			{ ActionText = "Open", ObjectText = "Treasure chest", HoldDuration = 0.5 }
		),
		make(root, "ClickDetector", "Button"),
		make(root, "DragDetector", "Lever"),
		dialog,
		choice,
		make(root, "LocalizationTable", "Translations"),
		make(root, "ModuleScript", "Math module"),
		make(root, "RemoteEvent", "DamageDealt"),
		make(root, "RemoteFunction", "GetInventory"),
		make(root, "BindableEvent", "RoundStarted"),
		make(root, "Camera", "Cutscene camera", { FieldOfView = 50 }),
		details,
	}
end

Diagrams.Families = {
	Values = Diagrams.Values,
	Environment = Diagrams.Environment,
	Adornments = Diagrams.Adornments,
	Mechanics = Diagrams.Mechanics,
	Interface = Diagrams.Interface,
	Audio = Diagrams.Audio,
	Data = Diagrams.Data,
} :: { [string]: (Instance) -> { Instance } }
return Diagrams
