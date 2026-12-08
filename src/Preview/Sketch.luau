--!strict
-- Mounts a diagram preview. A plan is either a 2D card or a 3D scene; both are built by
-- pure functions, and this module supplies the live parts: scaling, the viewport and cleanup.
local RunService = game:GetService("RunService")
local Types = require(script.Parent.Parent.Shared.Types)
local Draw = require(script.Parent.Draw)
local Framing = require(script.Parent.Framing)
local World = require(script.Parent.World)
local Sketch = {}
export type Plan = {
	draw: ((Draw.Board) -> ())?,
	scene: (() -> Model)?,
	-- Text lines shown over a 3D scene.
	caption: { string }?,
	status: string?,
}
export type Family = { Supports: (Instance) -> boolean, Plan: (Instance) -> Plan }

function Sketch.Text(context: Types.PreviewContext): Color3
	local palette = context.palette
	if palette then
		return palette.text
	end
	return if context.options.background == "Light" then Draw.INK else Draw.PAPER
end
-- Scales a card to its tile and redraws it when the tile's text colour changes.
function Sketch.Card(context: Types.PreviewContext, draw: (Draw.Board) -> ())
	local board: Draw.Board? = nil
	local scale: UIScale? = nil
	local function fit()
		local current, zoom = board, scale
		if not current or not zoom then
			return
		end
		local pixels = context.host.AbsoluteSize
		local size = Vector2.new(Draw.WIDTH, current.height)
		zoom.Scale = Framing.Scale(size, pixels, "Fit")
		current.canvas.Position =
			UDim2.fromOffset((pixels.X - size.X * zoom.Scale) / 2, (pixels.Y - size.Y * zoom.Scale) / 2)
	end
	local function build()
		if board then
			board.canvas:Destroy()
		end
		local created = Draw.Board(context.host, Sketch.Text(context), context.options.thumbnail)
		board = created
		draw(created)
		local zoom = Instance.new("UIScale")
		zoom.Parent = created.canvas
		scale = zoom
		fit()
	end
	context.onCleanup(function()
		if board then
			board.canvas:Destroy()
		end
	end)
	build()
	local resized = context.host:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	local recolored = RunService.Heartbeat:Connect(function()
		local current = board
		if current and current.text ~= Sketch.Text(context) then
			build()
		end
	end)
	context.onCleanup(function()
		resized:Disconnect()
		recolored:Disconnect()
	end)
end
function Sketch.Caption(context: Types.PreviewContext, lines: { string })
	if context.options.thumbnail or #lines == 0 then
		return
	end
	local label = Instance.new("TextLabel")
	label.Name = "Caption"
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0, 1)
	label.Position = UDim2.new(0, 6, 1, -4)
	label.Size = UDim2.new(1, -12, 0, 15 * #lines)
	label.Font = Enum.Font.SourceSans
	label.TextSize = 14
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.TextYAlignment = Enum.TextYAlignment.Bottom
	label.Text = table.concat(lines, "\n")
	label.TextColor3 = Sketch.Text(context)
	label.ZIndex = 2
	label.Parent = context.host
	local recolored = RunService.Heartbeat:Connect(function()
		label.TextColor3 = Sketch.Text(context)
	end)
	context.onCleanup(function()
		recolored:Disconnect()
		label:Destroy()
	end)
end
function Sketch.Scene(context: Types.PreviewContext, model: Model, caption: { string }?)
	context.onCleanup(function()
		model:Destroy()
	end)
	World.Mount(context, model)
	if caption then
		Sketch.Caption(context, caption)
	end
end
function Sketch.Mount(context: Types.PreviewContext, plan: Plan)
	if plan.scene then
		Sketch.Scene(context, plan.scene(), plan.caption)
	elseif plan.draw then
		Sketch.Card(context, plan.draw)
	end
	context.report(plan.status or "")
end
function Sketch.Renderer(id: string, label: string, family: Family, direct: boolean?): Types.Renderer
	return {
		id = id,
		label = label,
		direct = direct,
		supports = family.Supports,
		mount = function(context: Types.PreviewContext)
			Sketch.Mount(context, family.Plan(context.source))
		end,
	}
end
return Sketch
