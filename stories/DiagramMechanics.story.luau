--!strict
local React = require(script.Parent.Parent.Packages.React)
local App = require(script.Parent.Parent.Source.Preview.App)
local Diagrams = require(script.Parent.Diagrams)
local Story = require(script.Parent.Story)
return Story.Create("Attachments, joints, constraints, and forces", { LightTheme = false }, function(fixture)
	local selection = React.useMemo(function(): { Instance }
		return Diagrams.Mechanics(fixture.root)
	end, {})
	return React.createElement(App, { selection = selection })
end)
