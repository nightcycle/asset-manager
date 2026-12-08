--!strict
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Types = require(script.Parent.Parent.Shared.Types)
local Framing = require(script.Parent.Framing)
local World = {}

function World.Sanitize(root: Instance)
	local descendants = root:GetDescendants()
	table.insert(descendants, root)
	for _, instance in descendants do
		if instance:IsA("LuaSourceContainer") then
			instance:Destroy()
		elseif instance:IsA("BasePart") then
			instance.Anchored = true
			instance.CanCollide = false
			instance.CanTouch = false
			instance.CanQuery = false
		elseif instance:IsA("Sound") then
			instance:Destroy()
		end
	end
end

-- Left-button drag for a preview surface. Returns its disconnect function.
-- A dock widget reports pointer movement and the button release only to the object under
-- the pointer, so a drag that leaves the tile would stall or never end. While the button
-- is down, the widget's own pointer position is polled and a window-sized capture
-- surface receives the release.
function World.Drag(target: GuiObject, moved: (Vector2) -> ()): () -> ()
	local connections: { RBXScriptConnection } = {}
	local session: { RBXScriptConnection } = {}
	local capture: Frame? = nil
	local pointer: InputObject? = nil
	local window: PluginGui? = nil
	local active, outside = false, false
	local last = Vector2.zero
	local function position(): Vector2?
		local gui = window
		if gui then
			local ok, relative = pcall(function(): Vector2
				return gui:GetRelativeMousePosition()
			end)
			if ok then
				return relative
			end
		end
		local input = pointer
		return if input then Vector2.new(input.Position.X, input.Position.Y) else nil
	end
	local function stop()
		active = false
		for _, connection in session do
			connection:Disconnect()
		end
		table.clear(session)
		if capture then
			capture:Destroy()
			capture = nil
		end
	end
	local function step()
		local current = position()
		if not current then
			return
		end
		local gui = window
		if gui then
			local size = gui.AbsoluteSize
			local beyond = current.X < 0 or current.Y < 0 or current.X > size.X or current.Y > size.Y
			-- A release outside the window is never reported. Ending the drag when the
			-- pointer returns keeps the camera from following a pointer with no button down.
			if outside and not beyond then
				stop()
				return
			end
			outside = beyond
		end
		local delta = current - last
		last = current
		if delta.X ~= 0 or delta.Y ~= 0 then
			moved(delta)
		end
	end
	local function track(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			pointer = input
		end
	end
	local function start(input: InputObject)
		stop()
		window = target:FindFirstAncestorWhichIsA("PluginGui")
		active, outside = true, false
		last = position() or Vector2.new(input.Position.X, input.Position.Y)
		local layer = target:FindFirstAncestorWhichIsA("LayerCollector")
		if layer then
			local surface = Instance.new("Frame")
			surface.Name = "_AssetToolsDragCapture"
			surface.Size = UDim2.fromScale(1, 1)
			surface.BackgroundTransparency = 1
			surface.Active = true
			surface.ZIndex = 10000
			surface.Parent = layer
			capture = surface
			table.insert(session, surface.InputChanged:Connect(track))
			table.insert(
				session,
				surface.InputBegan:Connect(function(began: InputObject)
					track(began)
					-- A new press while a drag is active means its release was missed.
					if began.UserInputType == Enum.UserInputType.MouseButton1 then
						stop()
					end
				end)
			)
			table.insert(
				session,
				surface.InputEnded:Connect(function(ended: InputObject)
					if ended.UserInputType == Enum.UserInputType.MouseButton1 then
						stop()
					end
				end)
			)
		end
		table.insert(session, RunService.Heartbeat:Connect(step))
	end
	table.insert(
		connections,
		target.InputBegan:Connect(function(input: InputObject)
			track(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				start(input)
			end
		end)
	)
	table.insert(connections, target.InputChanged:Connect(track))
	table.insert(
		connections,
		target.InputEnded:Connect(function(input: InputObject)
			if active and input.UserInputType == Enum.UserInputType.MouseButton1 then
				stop()
			end
		end)
	)
	return function()
		stop()
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end
end

function World.Mount(context: Types.PreviewContext, model: Model, framePoints: { Vector3 }?): ViewportFrame
	local viewport = Instance.new("ViewportFrame")
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.BackgroundTransparency = 1
	viewport.Active = not context.options.thumbnail
	viewport.Parent = context.host
	context.onCleanup(function()
		viewport:Destroy()
	end)
	local world = Instance.new("WorldModel")
	world.Parent = viewport
	model.Parent = world
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.FieldOfViewMode = Enum.FieldOfViewMode.Vertical
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	local points = framePoints or Framing.Points(model)
	local yaw, pitch, zoom = math.rad(35), math.rad(18), 1
	local function fit()
		local pixels = viewport.AbsoluteSize
		if pixels.X <= 0 or pixels.Y <= 0 then
			return
		end
		local aspect = pixels.X / pixels.Y
		local direction = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch))
		local center, distance = Framing.Solve(points, direction, aspect, camera.FieldOfView, context.options.scaleMode)
		camera.CFrame = CFrame.lookAt(center + direction * distance * zoom, center)
		camera.Focus = CFrame.new(center)
	end
	local function connect(signal: RBXScriptSignal, callback: (...any) -> ())
		local connection = signal:Connect(callback)
		context.onCleanup(function()
			connection:Disconnect()
		end)
	end
	connect(viewport:GetPropertyChangedSignal("AbsoluteSize"), fit)
	local mode = context.options.scaleMode
	connect(RunService.Heartbeat, function()
		if mode ~= context.options.scaleMode then
			mode = context.options.scaleMode
			fit()
		end
	end)
	if not context.options.thumbnail then
		local drag = World.Drag(viewport, function(delta: Vector2)
			yaw -= delta.X * 0.01
			pitch = math.clamp(pitch + delta.Y * 0.01, -1.4, 1.4)
			fit()
		end)
		context.onCleanup(drag)
		connect(viewport.InputChanged, function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseWheel then
				zoom = math.clamp(zoom * (0.9 ^ input.Position.Z), 0.25, 5)
				fit()
			end
		end)
	end
	local skyClone: Sky? = nil
	local function lighting()
		if context.options.mirrorLighting then
			viewport.Ambient = Lighting.Ambient:Lerp(Lighting.OutdoorAmbient, 0.5)
			local brightness = math.clamp(Lighting.Brightness / 2, 0, 1)
			local shift = Lighting.ColorShift_Top
			viewport.LightColor = Color3.new(
				math.clamp(brightness + shift.R, 0, 1),
				math.clamp(brightness + shift.G, 0, 1),
				math.clamp(brightness + shift.B, 0, 1)
			)
			viewport.LightDirection = -Lighting:GetSunDirection()
		else
			viewport.Ambient = Color3.fromRGB(150, 150, 150)
			viewport.LightColor = Color3.fromRGB(255, 255, 255)
			viewport.LightDirection = Vector3.new(-1, -1, -1)
		end
	end
	local skyConnection: RBXScriptConnection? = nil
	local function syncSky()
		if skyClone then
			skyClone:Destroy()
			skyClone = nil
		end
		if skyConnection then
			skyConnection:Disconnect()
			skyConnection = nil
		end
		local sky = Lighting:FindFirstChildOfClass("Sky")
		if sky and context.options.mirrorLighting then
			skyClone = sky:Clone()
			if skyClone then
				skyClone.Parent = viewport
			end
			skyConnection = sky.Changed:Connect(function()
				if skyClone then
					skyClone:Destroy()
				end
				skyClone = sky:Clone()
				if skyClone then
					skyClone.Parent = viewport
				end
			end)
		else
			-- PBR maps need a cubemap even when the place has no explicit Sky.
			local defaultSky = Instance.new("Sky")
			defaultSky.Parent = viewport
			skyClone = defaultSky
		end
	end
	context.onCleanup(function()
		if skyConnection then
			skyConnection:Disconnect()
		end
	end)
	connect(Lighting.Changed, lighting)
	connect(Lighting.ChildAdded, syncSky)
	connect(Lighting.ChildRemoved, syncSky)
	lighting()
	syncSky()
	fit()
	return viewport
end

function World.Geometry(context: Types.PreviewContext)
	local source = context.source
	local clone: Instance? = nil
	local parent = source.Parent
	if source:IsA("DataModelMesh") and not (parent and parent:IsA("BasePart")) then
		-- A mesh modifier with no part of its own is shown on a sample block.
		local mesh = source:Clone()
		if mesh then
			local block = Instance.new("Part")
			block.Size = Vector3.new(4, 4, 4)
			mesh.Parent = block
			clone = block
		end
	else
		clone = (if source:IsA("DataModelMesh") and parent then parent else source):Clone()
	end
	if not clone then
		error("This instance is not Archivable; enable Archivable to preview it")
	end
	context.onCleanup(function()
		clone:Destroy()
	end)
	World.Sanitize(clone)
	local model = Instance.new("Model")
	context.onCleanup(function()
		model:Destroy()
	end)
	clone.Parent = model
	if not model:FindFirstChildWhichIsA("BasePart", true) then
		error("No 3D parts inside this selection")
	end
	World.Mount(context, model)
	if
		model:FindFirstChildWhichIsA("ParticleEmitter", true)
		or model:FindFirstChildWhichIsA("Beam", true)
		or model:FindFirstChildWhichIsA("Trail", true)
	then
		context.report(
			"Drag to orbit · scroll to zoom. Select an emitter, Beam, or Trail for its animated FX preview."
		)
	else
		context.report("Drag to orbit · scroll to zoom")
	end
end

return World
