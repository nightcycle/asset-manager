--!strict
local Types = require(script.Parent.Parent.Shared.Types)
local World = require(script.Parent.World)
local Image = require(script.Parent.Image)
local Surface = {}
-- The sample mesh is a teapot: curved and flat regions, a concave handle, and a thin spout
-- show tiling, normals, and reflections better than a primitive.
local TEAPOT = "rbxassetid://430920848"
local SAMPLE_SIZE = Vector3.new(5.038, 2.488, 3.081)
-- Built-in Studio meshes stand in when the teapot cannot be downloaded.
local meshUris = {
	TEAPOT,
	"rbxasset://models/AssetImporter/previewMesh.mesh",
	"rbxasset://models/MaterialManager/smooth_sphere.mesh",
}
-- A material sample spans this many texture tiles along its longest side.
local MATERIAL_TILES = 2
local MAX_MATERIAL_SCALE = 16
local RETRY_SECONDS = 30
local faceRotations: { [string]: CFrame } = {
	Front = CFrame.Angles(0, math.pi, 0),
	Back = CFrame.identity,
	Right = CFrame.Angles(0, -math.pi / 2, 0),
	Left = CFrame.Angles(0, math.pi / 2, 0),
	Top = CFrame.Angles(math.pi / 2, 0, 0),
	Bottom = CFrame.Angles(-math.pi / 2, 0, 0),
}
function Surface.Apply(source: Instance, mesh: MeshPart): Instance
	assert(source:IsA("SurfaceAppearance") or source:IsA("Decal"), "Expected a surface appearance, decal, or texture")
	local clone = (source :: Instance):Clone()
	assert(clone, "Surface is not Archivable")
	World.Sanitize(clone)
	clone.Parent = mesh
	if source:IsA("Decal") then
		-- Face is preserved; rotate the sample so the selected face faces the camera.
		mesh.CFrame = faceRotations[source.Face.Name]
	end
	return clone
end
-- Size multiplier that fits MATERIAL_TILES tiles of a material across the sample.
function Surface.MaterialScale(studsPerTile: number): number
	if studsPerTile ~= studsPerTile or studsPerTile <= 0 then
		return 1
	end
	return math.clamp(studsPerTile * MATERIAL_TILES / SAMPLE_SIZE.X, 1, MAX_MATERIAL_SCALE)
end
-- Registers a private copy of the variant and returns the part that shows it. Without a
-- sample mesh the part is a sphere for Organic patterns and a cube for Regular ones.
function Surface.Variant(source: MaterialVariant, name: string, parent: Instance, sample: BasePart?): BasePart
	local variant = source:Clone()
	assert(variant, "MaterialVariant is not Archivable")
	variant.Name, variant.Archivable, variant.Parent = name, false, parent
	local part: BasePart
	if sample then
		part = sample
		part.Size *= Surface.MaterialScale(source.StudsPerTile)
	else
		local primitive = Instance.new("Part")
		primitive.Shape = if source.MaterialPattern == Enum.MaterialPattern.Organic
			then Enum.PartType.Ball
			else Enum.PartType.Block
		primitive.Size = Vector3.new(4, 4, 4)
		part = primitive
	end
	part.Name = "MaterialSample"
	part.Color = Color3.new(1, 1, 1)
	part.Material, part.MaterialVariant = source.BaseMaterial, name
	World.Sanitize(part)
	return part
end
local template: MeshPart? = nil
local templateUri = ""
local templateTime = 0
local loading = false
local function loadTemplate(): (MeshPart?, string, string)
	local message = "Preview mesh unavailable"
	for _, uri in meshUris do
		local ok, result = pcall(function(): MeshPart
			return game:GetService("AssetService"):CreateMeshPartAsync(Content.fromUri(uri), {
				CollisionFidelity = Enum.CollisionFidelity.Box,
				RenderFidelity = Enum.RenderFidelity.Precise,
			})
		end)
		if ok then
			result.Name = "SurfaceSample"
			result.TextureID = ""
			result.Color, result.Material = Color3.new(1, 1, 1), Enum.Material.SmoothPlastic
			if uri == TEAPOT then
				result.Size = SAMPLE_SIZE
			else
				local size = result.Size
				result.Size = size * (SAMPLE_SIZE.X / math.max(size.X, size.Y, size.Z, 0.001))
			end
			World.Sanitize(result)
			return result, uri, message
		end
		message = tostring(result)
	end
	return nil, "", message
end
-- Yields. Returns a new copy of the sample mesh; every tile shares one download.
function Surface.Sample(): MeshPart
	while loading do
		task.wait()
	end
	local cached = template
	-- A stand-in mesh is kept only for a short time, so a failed download is tried again.
	if cached and (templateUri == TEAPOT or os.clock() - templateTime < RETRY_SECONDS) then
		return cached:Clone()
	end
	loading = true
	local loaded, uri, message = loadTemplate()
	loading = false
	if loaded then
		template, templateUri, templateTime = loaded, uri, os.clock()
		return loaded:Clone()
	end
	if cached then
		templateTime = os.clock()
		return cached:Clone()
	end
	error(message)
end
function Surface.Mount(context: Types.PreviewContext)
	local model = Instance.new("Model")
	context.onCleanup(function()
		model:Destroy()
	end)
	local source = context.source
	context.report("Loading surface sample…", "loading")
	local ok, mesh = pcall(Surface.Sample)
	if ok then
		context.onCleanup(function()
			mesh:Destroy()
		end)
	end
	if not context.isAlive() then
		return
	end
	if source:IsA("MaterialVariant") then
		-- Native variants must be registered under MaterialService. This isolated,
		-- non-archivable clone never overrides a place material and is cleaned up.
		local temporary = Instance.new("Folder")
		temporary.Name, temporary.Archivable = "_AssetToolsPreview", false
		temporary:SetAttribute("_AssetToolsPreview", true)
		context.onCleanup(function()
			temporary:Destroy()
		end)
		temporary.Parent = game:GetService("MaterialService")
		local name = "AssetTools_" .. game:GetService("HttpService"):GenerateGUID(false)
		local part = Surface.Variant(source, name, temporary, if ok then mesh else nil)
		part.Parent = model
		World.Mount(context, model)
		local pattern = if source.MaterialPattern == Enum.MaterialPattern.Organic then "Organic" else "Regular"
		context.report(
			if ok
				then `{pattern} material · drag to orbit · scroll to zoom`
				else `{pattern} material · sample mesh unavailable`
		)
		return
	end
	if not ok then
		assert(Image.Asset(source) ~= "", tostring(mesh))
		Image.Mount(context)
		context.report("Mesh unavailable · texture image")
		return
	end
	Surface.Apply(source, mesh)
	mesh.Parent = model
	World.Mount(context, model)
	context.report("Surface sample · drag to orbit · scroll to zoom")
end
return Surface
