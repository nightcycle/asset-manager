--!strict
local Selection = {}
local Hierarchy = require(script.Parent.Parent.Shared.Hierarchy)
local Registry = require(script.Parent.Registry)

-- Only organizational containers expand; a Model/Tool/Accessory remains one asset.
-- Return the visited containers so the UI can watch their immediate child lists.
function Selection.Expand(selected: { Instance }): ({ Instance }, { Instance })
	local sources: { Instance } = {}
	local containers: { Instance } = {}
	local visited: { [Instance]: boolean } = {}
	local direct: { [Instance]: boolean } = {}
	local stack: { Instance } = {}
	for index = #selected, 1, -1 do
		direct[selected[index]] = true
		table.insert(stack, selected[index])
	end
	while #stack > 0 do
		local instance = table.remove(stack) :: Instance
		if visited[instance] then
			continue
		end
		visited[instance] = true
		-- CoreGui selections are previewable, but Roblox-locked instances there reject
		-- every read. One of them must not blank the rest of the selection.
		pcall(function(): string?
			if Hierarchy.IsInternal(instance) then
				return nil
			end
			if Hierarchy.IsFolder(instance) then
				table.insert(containers, instance)
				local children = instance:GetChildren()
				for index = #children, 1, -1 do
					table.insert(stack, children[index])
				end
			elseif direct[instance] or Registry.Expands(instance) then
				-- Preserve explicit selections even when their container was visited first.
				-- Expanded children need a visual renderer; details-only tiles and code add noise.
				table.insert(sources, instance)
			end
			return nil
		end)
	end
	return sources, containers
end

return Selection
