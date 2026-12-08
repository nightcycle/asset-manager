--!strict
-- Engine-only: mounts every diagram preview on a detached host, as a tile and as a thumbnail,
-- then checks that it drew something and that cleanup removed all of it.
-- Detached GUI fixtures do not modify the open place.
local Source = script.Parent.Parent.Source
local Registry = require(Source.Preview.Registry)
local Types = require(Source.Shared.Types)
local Fixtures = require(script.Parent.SketchFixtures)

return function(): number
	local count = 0
	local function check(condition: boolean, message: string)
		assert(condition, message)
		count += 1
	end
	local function mount(source: Instance, label: string)
		for _, thumbnail in { false, true } do
			local host = Instance.new("Frame")
			host.Size = UDim2.fromOffset(300, 300)
			local cleanups: { () -> () } = {}
			local failure: string? = nil
			local options: Types.PreviewOptions = {
				background = "Dark",
				playing = true,
				mirrorLighting = false,
				scaleMode = "Fit",
				thumbnail = thumbnail,
			}
			local ok, message = pcall(function(): string?
				Registry.Resolve(source).mount({
					host = host,
					source = source,
					options = options,
					report = function(text: string, kind: Types.PreviewStatusKind?)
						if kind == "error" then
							failure = text
						end
					end,
					onCleanup = function(callback: () -> ())
						table.insert(cleanups, callback)
					end,
					isAlive = function(): boolean
						return true
					end,
				})
				return nil
			end)
			check(ok, `{label} failed to mount: {tostring(message)}`)
			check(failure == nil, `{label} reported an error: {tostring(failure)}`)
			check(#host:GetChildren() > 0, `{label} mounted nothing`)
			task.wait()
			for index = #cleanups, 1, -1 do
				cleanups[index]()
			end
			check(#host:GetChildren() == 0, `{label} left instances behind`)
			host:Destroy()
		end
	end
	for class, id in Fixtures.classes do
		-- The avatar preview needs Roblox's avatar service; geometry has its own tests.
		if id ~= "avatar" and id ~= "geometry" then
			local instance = Instance.new(class)
			instance.Name = class
			mount(instance, class)
			instance:Destroy()
		end
	end
	-- A reference draws its target's preview, and a chain of references ends.
	local target = Instance.new("BoolValue")
	local link = Instance.new("ObjectValue")
	link.Value = target
	mount(link, "ObjectValue to a value")
	local loop = Instance.new("ObjectValue")
	link.Value, loop.Value = loop, link
	mount(link, "ObjectValue loop")
	return count
end
