--!strict
local Types = require(script.Parent.Parent.Shared.Types)
local World = require(script.Parent.World)
local Image = require(script.Parent.Image)
local Particles = require(script.Parent.Particles)
local Ribbons = require(script.Parent.Ribbons)
local Gui = require(script.Parent.Gui)
local Animation = require(script.Parent.Animation)
local Audio = require(script.Parent.Audio)
local Clothing = require(script.Parent.Clothing)
local Surface = require(script.Parent.Surface)
local Sketch = require(script.Parent.Sketch)
local Values = require(script.Parent.Values)
local Environment = require(script.Parent.Environment)
local Adornments = require(script.Parent.Adornments)
local Mechanics = require(script.Parent.Mechanics)
local Interface = require(script.Parent.Interface)
local AudioFx = require(script.Parent.AudioFx)
local Characters = require(script.Parent.Characters)
local Data = require(script.Parent.Data)
local Details = require(script.Parent.Details)
local Registry = {}
local renderers: { Types.Renderer } = {}
function Registry.Register(renderer: Types.Renderer, priority: number?)
	for _, existing in renderers do
		assert(existing.id ~= renderer.id, `Duplicate renderer: {renderer.id}`)
	end
	local position = priority or (#renderers + 1)
	if not priority then
		for index, existing in renderers do
			if existing.id == "fallback" then
				position = index
				break
			end
		end
	end
	table.insert(renderers, position, renderer)
end
function Registry.Resolve(source: Instance): Types.Renderer
	for _, renderer in renderers do
		if renderer.supports(source) then
			return renderer
		end
	end
	error("Missing fallback renderer")
end
-- Whether an instance earns a tile when its container is expanded. Details-only tiles and
-- direct-only classes such as scripts would bury the assets around them.
function Registry.Expands(source: Instance): boolean
	local renderer = Registry.Resolve(source)
	return renderer.id ~= "fallback" and not renderer.direct
end
Registry.Register({
	id = "animation",
	label = "Animation / pose",
	supports = function(i)
		return i:IsA("Animation") or i:IsA("AnimationClip") or i:IsA("Keyframe") or i:IsA("Pose")
	end,
	mount = Animation.Mount,
})
Registry.Register({
	id = "clothing",
	label = "Classic clothing",
	supports = function(i)
		return i:IsA("Shirt") or i:IsA("Pants") or i:IsA("ShirtGraphic")
	end,
	mount = Clothing.Mount,
})
Registry.Register({
	id = "particles",
	label = "Particle FX",
	supports = function(i)
		return i:IsA("ParticleEmitter")
	end,
	mount = Particles.Mount,
})
Registry.Register({
	id = "beam",
	label = "Beam FX",
	supports = function(i)
		return i:IsA("Beam")
	end,
	mount = Ribbons.Mount,
})
Registry.Register({
	id = "trail",
	label = "Trail FX",
	supports = function(i)
		return i:IsA("Trail")
	end,
	mount = Ribbons.Mount,
})
Registry.Register({
	id = "surface",
	label = "Material / surface",
	supports = function(i)
		return i:IsA("MaterialVariant") or i:IsA("SurfaceAppearance") or i:IsA("Decal")
	end,
	mount = Surface.Mount,
})
Registry.Register({
	id = "image",
	label = "Image / flipbook",
	supports = function(i)
		return (i:IsA("ImageLabel") or i:IsA("ImageButton")) and i:GetAttribute("Preview_FlipbookColumns") ~= nil
	end,
	mount = Image.Mount,
})
Registry.Register({
	id = "geometry",
	label = "3D viewport",
	supports = function(i)
		return i:IsA("BasePart")
			or i:IsA("Model")
			or i:IsA("Accessory")
			or i:IsA("Tool")
			or i:IsA("DataModelMesh")
			or (i:IsA("Folder") and i:FindFirstChildWhichIsA("BasePart", true) ~= nil)
	end,
	mount = World.Geometry,
})
Registry.Register({
	id = "gui",
	label = "User interface",
	supports = function(i)
		return i:IsA("GuiObject") or i:IsA("LayerCollector")
	end,
	mount = Gui.Mount,
})
Registry.Register({
	id = "sound",
	label = "Audio",
	supports = function(i)
		return i:IsA("Sound")
	end,
	mount = Audio.Mount,
})
Registry.Register(Sketch.Renderer("value", "Value", Values))
Registry.Register({
	id = "link",
	label = "Object reference",
	supports = function(i)
		return i:IsA("ObjectValue")
	end,
	mount = function(context)
		Values.Link(context, Registry.Resolve)
	end,
})
Registry.Register({
	id = "sky",
	label = "Skybox",
	supports = function(i)
		return i:IsA("Sky")
	end,
	mount = Environment.MountSky,
})
Registry.Register(Sketch.Renderer("environment", "Lighting / post-processing", Environment))
Registry.Register(Sketch.Renderer("adornment", "Highlight / adornment", Adornments))
Registry.Register({
	id = "legacyfx",
	label = "Legacy FX",
	supports = Adornments.IsLegacy,
	mount = Adornments.MountLegacy,
})
Registry.Register(Sketch.Renderer("mechanics", "Attachment / constraint", Mechanics))
Registry.Register(Sketch.Renderer("uimodifier", "UI modifier", Interface))
Registry.Register(Sketch.Renderer("audiofx", "Audio effect", AudioFx))
Registry.Register(Sketch.Renderer("character", "Character data", Characters))
Registry.Register({
	id = "avatar",
	label = "Avatar description",
	supports = function(i)
		return i:IsA("HumanoidDescription")
	end,
	mount = Characters.MountDescription,
})
Registry.Register(Sketch.Renderer("data", "Data", Data))
Registry.Register(Sketch.Renderer("code", "Code / signal", Data.Direct, true))
Registry.Register({
	id = "fallback",
	label = "Instance details",
	supports = function(_)
		return true
	end,
	mount = function(context)
		Sketch.Mount(context, Details.Plan(context.source))
	end,
})
return Registry
