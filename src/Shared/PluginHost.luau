--!strict
local RunService = game:GetService("RunService")
local Packages = script.Parent.Parent.Parent.Packages
local React = require(Packages.React)
local ReactRoblox = require(Packages.ReactRoblox)
local Studio = require(Packages.StudioComponents)
local Cleanup = require(script.Parent.Cleanup)
local PluginToolbar = require(script.Parent.PluginToolbar)
local WidgetStartup = require(script.Parent.WidgetStartup)
local PluginHost = {}

function PluginHost.Start(
	pluginInstance: Plugin,
	id: string,
	title: string,
	icon: string,
	render: () -> React.ReactNode
)
	local cleanup = Cleanup.new()
	local widget: DockWidgetPluginGui? = nil
	local creating, unloaded = false, false
	-- Toolbar clicks made before the widget exists; nil keeps the state Studio restores.
	local requested: boolean? = nil
	local editing = RunService:IsEdit()
	local demo = game:GetService("Workspace"):GetAttribute("AssetToolsDemo") == true
	local openKey = id .. ".Open"
	local button: PluginToolbar.Handle
	local saveRevision = 0
	local function remember(open: boolean)
		if not editing then
			return
		end
		saveRevision += 1
		local revision = saveRevision
		-- Studio can hide widgets while it closes a place. The delay keeps that hide from
		-- being recorded as the user's choice: unloading cancels the write.
		task.delay(1, function()
			if unloaded or revision ~= saveRevision then
				return
			end
			local stored, message = pcall(function(): string?
				pluginInstance:SetSetting(openKey, open)
				return nil
			end)
			if not stored then
				warn("Unable to save widget state: " .. tostring(message))
			end
		end)
	end
	local function ensure()
		if widget or creating or unloaded then
			return
		end
		creating = true
		-- Stable IDs and overridePreviousState=false let Studio restore docking, size, and visibility.
		local info = DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Right, demo, false, 480, 640, 320, 300)
		local created = pluginInstance:CreateDockWidgetPluginGuiAsync(id, info)
		creating = false
		created.Title = title
		created.Name = id
		created.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		if unloaded then
			created:Destroy()
			return
		end
		widget = created
		if requested ~= nil then
			created.Enabled = requested
		end
		local root = ReactRoblox.createRoot(created)
		local function sync()
			button.SetActive(created.Enabled)
			root:render(
				if created.Enabled
					then React.createElement(Studio.PluginProvider, { Plugin = pluginInstance }, { App = render() })
					else nil
			)
			remember(created.Enabled)
		end
		local enabled = created:GetPropertyChangedSignal("Enabled"):Connect(sync)
		cleanup:Add(function()
			root:unmount()
			created:Destroy()
		end)
		cleanup:Add(function()
			enabled:Disconnect()
		end)
		sync()
	end
	-- Register native controls before the yielding widget creation call.
	button = PluginToolbar.Register(pluginInstance, id, title, icon, function()
		local current = widget
		if current then
			current.Enabled = not current.Enabled
		else
			requested = requested ~= true
			ensure()
		end
	end)
	cleanup:Add(function()
		button.Destroy()
	end)
	local unloading = pluginInstance.Unloading:Connect(function()
		unloaded = true
		cleanup:Destroy()
	end)
	cleanup:Add(function()
		unloading:Disconnect()
	end)
	local saved, remembered = pcall(function(): unknown
		return pluginInstance:GetSetting(openKey)
	end)
	if WidgetStartup.Create(if saved then remembered else nil, editing, demo) then
		ensure()
	end
end
return PluginHost
