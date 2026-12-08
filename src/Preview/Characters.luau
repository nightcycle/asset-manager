--!strict
-- Character data: body colours, humanoid stats, character meshes and avatar descriptions.
local Types = require(script.Parent.Parent.Shared.Types)
local Draw = require(script.Parent.Draw)
local Sketch = require(script.Parent.Sketch)
local World = require(script.Parent.World)
local Characters = {}
export type Colors = { head: Color3, torso: Color3, leftArm: Color3, rightArm: Color3, leftLeg: Color3, rightLeg: Color3 }

-- A paper doll facing the viewer, so its right limbs are on the viewer's left.
function Characters.Doll(board: Draw.Board, colors: Colors)
	local function limb(x: number, y: number, width: number, height: number, color: Color3, radius: number)
		local part = Draw.Box(board.canvas, x, y, width, height, color)
		Draw.Round(part, radius)
		Draw.Stroke(part, board.text, 1, 0.5)
	end
	limb(84, 10, 32, 32, colors.head, 9)
	limb(72, 46, 56, 54, colors.torso, 4)
	limb(46, 46, 24, 54, colors.rightArm, 4)
	limb(130, 46, 24, 54, colors.leftArm, 4)
	limb(72, 102, 27, 44, colors.rightLeg, 4)
	limb(101, 102, 27, 44, colors.leftLeg, 4)
end
local function bodyColors(source: Instance): Sketch.Plan
	local item = source :: BodyColors
	return {
		draw = function(board: Draw.Board)
			Characters.Doll(board, {
				head = item.HeadColor3,
				torso = item.TorsoColor3,
				leftArm = item.LeftArmColor3,
				rightArm = item.RightArmColor3,
				leftLeg = item.LeftLegColor3,
				rightLeg = item.RightLegColor3,
			})
			Draw.Caption(board, item.Name, "Body colours")
		end,
	}
end
local function humanoid(source: Instance): Sketch.Plan
	local item = source :: Humanoid
	return {
		draw = function(board: Draw.Board)
			Draw.Icon(board.canvas, "person", 78, 2, 44, board.text, 0.3)
			local health, limit = item.Health, item.MaxHealth
			local share = if limit > 0 then health / limit else 0
			Draw.Text(
				board.canvas,
				`{Draw.Number(health)} / {Draw.Number(limit)}`,
				12,
				46,
				176,
				26,
				board.text,
				{ size = 22, bold = true, fit = true }
			)
			Draw.Meter(board.canvas, 24, 76, 152, 12, share, if share < 0.25 then Draw.BAD else Draw.GOOD, board.text)
			Draw.Rows(board, {
				{ "Walk speed", Draw.Number(item.WalkSpeed) },
				if item.UseJumpPower
					then { "Jump power", Draw.Number(item.JumpPower) }
					else { "Jump height", Draw.Number(item.JumpHeight) },
			}, 98)
			Draw.Caption(board, item.Name, `{item.RigType.Name} · health`)
		end,
	}
end
local function characterMesh(source: Instance): Sketch.Plan
	local item = source :: CharacterMesh
	return {
		draw = function(board: Draw.Board)
			Draw.Icon(board.canvas, "person", 78, 6, 44, board.text, 0.3)
			Draw.Rows(board, {
				{ "Body part", item.BodyPart.Name },
				{ "Mesh", tostring(item.MeshId) },
				{ "Base texture", tostring(item.BaseTextureId) },
				{ "Overlay", tostring(item.OverlayTextureId) },
			}, 58)
			Draw.Caption(board, item.Name, "CharacterMesh")
		end,
	}
end
-- The description's colours alone, for when the avatar service cannot build the rig.
function Characters.Description(item: HumanoidDescription): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			Characters.Doll(board, {
				head = item.HeadColor,
				torso = item.TorsoColor,
				leftArm = item.LeftArmColor,
				rightArm = item.RightArmColor,
				leftLeg = item.LeftLegColor,
				rightLeg = item.RightLegColor,
			})
			Draw.Caption(board, item.Name, "Avatar description · colours only")
		end,
	}
end
function Characters.MountDescription(context: Types.PreviewContext)
	local source = context.source
	assert(source:IsA("HumanoidDescription"), "Expected HumanoidDescription")
	context.report("Building avatar…", "loading")
	local description = source:Clone()
	assert(description, "HumanoidDescription is not Archivable")
	context.onCleanup(function()
		description:Destroy()
	end)
	local ok, rig = pcall(function(): Model
		return game:GetService("Players"):CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	end)
	if ok then
		context.onCleanup(function()
			rig:Destroy()
		end)
	end
	if not context.isAlive() then
		return
	end
	if not ok then
		Sketch.Mount(context, Characters.Description(source))
		context.report("Avatar service unavailable · colours shown")
		return
	end
	World.Sanitize(rig)
	World.Mount(context, rig)
	context.report("Avatar description · R15 rig · drag to orbit")
end
local plans: { [string]: (Instance) -> Sketch.Plan } = {
	BodyColors = bodyColors,
	Humanoid = humanoid,
	CharacterMesh = characterMesh,
}
function Characters.Supports(instance: Instance): boolean
	return plans[instance.ClassName] ~= nil
end
function Characters.Plan(instance: Instance): Sketch.Plan
	return plans[instance.ClassName](instance)
end
return Characters
