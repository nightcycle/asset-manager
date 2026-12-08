--!strict
local WidgetStartup = {}
-- A closed widget is created on its first toolbar click, not at startup: Studio shows a
-- restored floating widget for a moment while it is created, even when it is closed.
-- Returns true when the widget must exist at startup so Studio can restore it open.
function WidgetStartup.Create(remembered: unknown, editing: boolean, demo: boolean): boolean
	if demo then
		return true
	end
	-- Play-test DataModels have no saved widget state: their widgets always start closed.
	if not editing then
		return false
	end
	-- An unknown state (first run after an update) keeps the eager behaviour one time.
	return remembered ~= false
end
return WidgetStartup
