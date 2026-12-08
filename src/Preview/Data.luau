--!strict
-- Data and code: script sources, curves, localization tables, teams, prompts, detectors,
-- dialogs, cameras and remotes.
local Draw = require(script.Parent.Draw)
local Gizmo = require(script.Parent.Gizmo)
local Sketch = require(script.Parent.Sketch)
local Data = {}
local SLATE = Color3.fromRGB(24, 26, 32)
local LINES = 10

-- The first lines of a source and its total line count.
function Data.Lines(source: string, limit: number): ({ string }, number)
	local lines: { string } = {}
	if source == "" then
		return lines, 0
	end
	local total = 1
	for _ in source:gmatch("\n") do
		total += 1
	end
	for line in (source .. "\n"):gmatch("(.-)\r?\n") do
		if #lines >= limit then
			break
		end
		table.insert(lines, (line:gsub("\t", "  ")))
	end
	return lines, total
end
local function code(source: Instance): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			local ok, text = pcall(function(): string
				return (source :: any).Source
			end)
			local panel = Draw.Panel(board, SLATE)
			local lines, total = Data.Lines(if ok and type(text) == "string" then text else "", LINES)
			if not ok then
				Draw.Text(panel, "Source unavailable", 0, 50, 180, 34, Draw.PAPER, { size = 16, transparency = 0.4 })
			elseif total == 0 then
				Draw.Text(panel, "(empty)", 0, 50, 180, 34, Draw.PAPER, { size = 20, transparency = 0.4 })
			end
			for index, line in lines do
				local y = 6 + (index - 1) * 12.2
				Draw.Text(panel, tostring(index), 0, y, 20, 12, Draw.PAPER, {
					size = 10,
					mono = true,
					align = "Right",
					transparency = 0.6,
				})
				Draw.Text(panel, line, 26, y, 150, 12, Draw.PAPER, { size = 10, mono = true, align = "Left" })
			end
			Draw.Caption(board, source.Name, `{source.ClassName} · {total} line{if total == 1 then "" else "s"}`)
		end,
	}
end

export type Series = { color: Color3, points: { Vector2 } }
-- Time and value pairs along a FloatCurve: sampled between its keys, or the keys alone.
local function sample(curve: FloatCurve): { Vector2 }
	local ok, points = pcall(function(): { Vector2 }
		local keys = curve:GetKeys()
		local result: { Vector2 } = {}
		if #keys == 0 then
			return result
		end
		local first: number, last: number = keys[1].Time, keys[#keys].Time
		if last - first < 1e-6 then
			for _, key in keys do
				table.insert(result, Vector2.new(key.Time, key.Value))
			end
			return result
		end
		for index = 0, 47 do
			local time = first + (last - first) * index / 47
			local value = curve:GetValueAtTime(time)
			if value then
				table.insert(result, Vector2.new(time, value))
			end
		end
		return result
	end)
	return if ok then points else {}
end
local function rotation(curve: RotationCurve): { Series }
	local ok, series = pcall(function(): { Series }
		local keys = curve:GetKeys()
		local x: Series = { color = Draw.X, points = {} }
		local y: Series = { color = Draw.Y, points = {} }
		local z: Series = { color = Draw.Z, points = {} }
		if #keys == 0 then
			return { x, y, z }
		end
		local first: number, last: number = keys[1].Time, keys[#keys].Time
		for index = 0, 47 do
			local time = first + (last - first) * index / 47
			local value = curve:GetValueAtTime(time)
			if value then
				local rx, ry, rz = value:ToEulerAnglesXYZ()
				table.insert(x.points, Vector2.new(time, math.deg(rx)))
				table.insert(y.points, Vector2.new(time, math.deg(ry)))
				table.insert(z.points, Vector2.new(time, math.deg(rz)))
			end
		end
		return { x, y, z }
	end)
	return if ok then series else {}
end
-- Normalises several series into one plot. Returns each as 0..1 points, and the ranges used.
function Data.Normalise(series: { Series }): ({ Series }, Vector2, Vector2)
	local low: Vector2? = nil
	local high: Vector2? = nil
	for _, entry in series do
		for _, point in entry.points do
			low = if low then low:Min(point) else point
			high = if high then high:Max(point) else point
		end
	end
	local floor, ceiling = low or Vector2.zero, high or Vector2.one
	local span = ceiling - floor
	local result: { Series } = {}
	for _, entry in series do
		local points: { Vector2 } = {}
		for _, point in entry.points do
			table.insert(
				points,
				Vector2.new(
					if span.X > 1e-9 then (point.X - floor.X) / span.X else 0.5,
					if span.Y > 1e-9 then 0.08 + (point.Y - floor.Y) / span.Y * 0.84 else 0.5
				)
			)
		end
		table.insert(result, { color = entry.color, points = points })
	end
	return result, floor, ceiling
end
local function chart(source: Instance, read: () -> { Series }): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			local series, floor, ceiling = Data.Normalise(read())
			local count = 0
			for _, entry in series do
				count += #entry.points
			end
			local width, height = 168, 104
			local plot = Draw.Plot(board, 16, 22, width, height)
			if count == 0 then
				Draw.Text(plot, "No keys", 0, 36, width, 30, board.text, { size = 20, transparency = 0.5 })
				Draw.Caption(board, source.Name, source.ClassName)
				return
			end
			for _, entry in series do
				if #entry.points == 1 then
					local point = entry.points[1]
					Draw.Disc(plot, Vector2.new(point.X * width, (1 - point.Y) * height), 4, entry.color)
				else
					Draw.Curve(plot, width, height, entry.points, entry.color, 2)
				end
			end
			local small: Draw.TextOptions = { size = 12, align = "Left", transparency = 0.35 }
			Draw.Text(board.canvas, Draw.Number(ceiling.Y), 16, 6, 168, 14, board.text, small)
			Draw.Text(board.canvas, Draw.Number(floor.Y), 16, 128, 80, 14, board.text, small)
			Draw.Caption(board, source.Name, `{Draw.Number(floor.X)} s to {Draw.Number(ceiling.X)} s`)
		end,
	}
end
local function axes(source: Instance): { Series }
	local series: { Series } = {}
	for _, axis in { { "X", Draw.X }, { "Y", Draw.Y }, { "Z", Draw.Z } } :: { { any } } do
		local child = source:FindFirstChild(axis[1])
		if child and child:IsA("FloatCurve") then
			table.insert(series, { color = axis[2], points = sample(child) })
		end
	end
	return series
end

local function localization(source: Instance): Sketch.Plan
	local item = source :: LocalizationTable
	return {
		draw = function(board: Draw.Board)
			local ok, entries = pcall(function(): { any }
				return item:GetEntries()
			end)
			local count = if ok then #entries else 0
			if count == 0 and not Draw.Icon(board.canvas, "translate", 64, 26, 72, board.text, 0.4) then
				Draw.Text(board.canvas, "No entries", 12, 50, 176, 50, board.text, { size = 24, transparency = 0.5 })
			end
			for index = 1, math.min(count, 6) do
				local entry = entries[index]
				local y = 12 + (index - 1) * 22
				if index % 2 == 1 then
					Draw.Box(board.canvas, 10, y, 180, 22, board.text, 0.93)
				end
				local original = if type(entry.Source) == "string" and entry.Source ~= ""
					then entry.Source
					else entry.Key
				local translated = ""
				if type(entry.Values) == "table" then
					local locales: { string } = {}
					for locale in entry.Values do
						table.insert(locales, tostring(locale))
					end
					table.sort(locales)
					if locales[1] then
						translated = `{locales[1]}: {tostring(entry.Values[locales[1]])}`
					end
				end
				Draw.Text(board.canvas, tostring(original), 14, y, 84, 22, board.text, { size = 13, align = "Left" })
				Draw.Text(board.canvas, translated, 102, y, 84, 22, board.text, {
					size = 13,
					align = "Left",
					transparency = 0.3,
				})
			end
			Draw.Caption(
				board,
				item.Name,
				`{count} entr{if count == 1 then "y" else "ies"} · source {item.SourceLocaleId}`
			)
		end,
	}
end
local function team(source: Instance): Sketch.Plan
	local item = source :: Team
	return {
		draw = function(board: Draw.Board)
			local color = item.TeamColor.Color
			Draw.Stroke(Draw.Disc(board.canvas, Vector2.new(100, 76), 58, color), board.text, 1, 0.6)
			Draw.Icon(board.canvas, "flag", 68, 44, 64, Draw.Contrast(color))
			Draw.Caption(
				board,
				item.Name,
				item.TeamColor.Name .. (if item.AutoAssignable then " · auto-assign" else "")
			)
		end,
	}
end
local function prompt(source: Instance): Sketch.Plan
	local item = source :: ProximityPrompt
	return {
		draw = function(board: Draw.Board)
			local panel = Draw.Box(board.canvas, 14, 42, 172, 66, Draw.INK, 0.15)
			Draw.Round(panel, 14)
			local key = Draw.Box(panel, 13, 13, 40, 40, Color3.fromRGB(46, 50, 60))
			Draw.Round(key, 8)
			Draw.Stroke(key, Draw.PAPER, 1, 0.4)
			Draw.Text(key, item.KeyboardKeyCode.Name, 3, 3, 34, 34, Draw.PAPER, { size = 22, bold = true, fit = true })
			if item.HoldDuration > 0 then
				-- A hold prompt fills a ring around its key.
				Draw.Ring(panel, Vector2.new(33, 33), 26, Draw.ACCENT, 3)
			end
			Draw.Text(
				panel,
				item.ObjectText,
				66,
				9,
				98,
				18,
				Draw.PAPER,
				{ size = 13, align = "Left", transparency = 0.3 }
			)
			Draw.Text(panel, item.ActionText, 66, 27, 98, 28, Draw.PAPER, {
				size = 21,
				bold = true,
				align = "Left",
				fit = true,
			})
			Draw.Caption(
				board,
				item.Name,
				`{if item.HoldDuration > 0 then `Hold {Draw.Number(item.HoldDuration)} s` else "Tap"} · {Draw.Number(
					item.MaxActivationDistance
				)} studs{if item.Enabled then "" else " · off"}`
			)
		end,
	}
end
local function detector(source: Instance): Sketch.Plan
	local item = source :: ClickDetector
	return {
		draw = function(board: Draw.Board)
			local center = Vector2.new(100, 76)
			Draw.Ring(board.canvas, center, 60, board.text, 1, 0.5)
			local detail = `Click within {Draw.Number(item.MaxActivationDistance)} studs`
			if item:IsA("DragDetector") then
				local turning = item.DragStyle.Name:find("Rotate") ~= nil
				Draw.Icon(board.canvas, if turning then "sync_alt" else "open_with", 64, 28, 72, board.text)
				-- Narrow enough to stay inside the ring at this height.
				Draw.Text(board.canvas, item.DragStyle.Name, 60, 100, 80, 18, board.text, { size = 14, fit = true })
				detail = `Drag within {Draw.Number(item.MaxActivationDistance)} studs{if item.Enabled
					then ""
					else " · off"}`
			elseif item.CursorIcon ~= "" then
				Draw.Image(board.canvas, item.CursorIcon, 68, 44, 64, 64)
			else
				Draw.Icon(board.canvas, "mouse", 64, 40, 72, board.text)
			end
			Draw.Caption(board, item.Name, detail)
		end,
	}
end
local function bubble(
	board: Draw.Board,
	x: number,
	y: number,
	width: number,
	height: number,
	text: string,
	mine: boolean
)
	local fill = if mine then Draw.COOL else board.text
	local frame = Draw.Box(board.canvas, x, y, width, height, fill, if mine then 0.1 else 0.88)
	Draw.Round(frame, 10)
	Draw.Text(
		frame,
		if text == "" then "…" else text,
		8,
		4,
		width - 16,
		height - 8,
		if mine then Draw.INK else board.text,
		{
			size = 14,
			wrap = true,
			align = "Left",
		}
	)
end
local function dialog(source: Instance): Sketch.Plan
	local item = source :: Dialog
	return {
		draw = function(board: Draw.Board)
			bubble(board, 10, 10, 150, 52, item.InitialPrompt, false)
			local shown = 0
			for _, child in item:GetChildren() do
				if child:IsA("DialogChoice") and shown < 3 then
					bubble(board, 46, 68 + shown * 26, 144, 22, child.UserDialog, true)
					shown += 1
				end
			end
			if shown == 0 then
				bubble(board, 46, 72, 144, 44, item.GoodbyeDialog, true)
			end
			Draw.Caption(board, item.Name, `{item.Purpose.Name} · {item.Tone.Name}`)
		end,
	}
end
local function dialogChoice(source: Instance): Sketch.Plan
	local item = source :: DialogChoice
	return {
		draw = function(board: Draw.Board)
			bubble(board, 40, 10, 150, 50, item.UserDialog, true)
			bubble(board, 10, 68, 150, 62, item.ResponseDialog, false)
			Draw.Caption(board, item.Name, "Dialog choice and response")
		end,
	}
end
local plans: { [string]: (Instance) -> Sketch.Plan } = {
	FloatCurve = function(source: Instance): Sketch.Plan
		return chart(source, function(): { Series }
			return { { color = Draw.ACCENT, points = sample(source :: FloatCurve) } }
		end)
	end,
	Vector3Curve = function(source: Instance): Sketch.Plan
		return chart(source, function(): { Series }
			return axes(source)
		end)
	end,
	EulerRotationCurve = function(source: Instance): Sketch.Plan
		return chart(source, function(): { Series }
			return axes(source)
		end)
	end,
	RotationCurve = function(source: Instance): Sketch.Plan
		return chart(source, function(): { Series }
			return rotation(source :: RotationCurve)
		end)
	end,
	LocalizationTable = localization,
	Team = team,
	ProximityPrompt = prompt,
	ClickDetector = detector,
	DragDetector = detector,
	Dialog = dialog,
	DialogChoice = dialogChoice,
}
function Data.Supports(instance: Instance): boolean
	return plans[instance.ClassName] ~= nil
end
function Data.Plan(instance: Instance): Sketch.Plan
	return plans[instance.ClassName](instance)
end

local function camera(source: Instance): Sketch.Plan
	local item = source :: Camera
	local fov = math.clamp(item.FieldOfView, 1, 120)
	return {
		scene = function(): Model
			local model = Instance.new("Model")
			Gizmo.Box(model, CFrame.new(), Vector3.new(1.2, 0.9, 1.6), Color3.fromRGB(70, 76, 90))
			local lens = Vector3.new(0, 0, -1.3)
			Gizmo.Line(model, Vector3.new(0, 0, -0.8), lens, 0.7, Gizmo.NEUTRAL)
			-- The view volume out to six studs, at a 16:9 aspect.
			local reach = 6
			local half = math.tan(math.rad(fov / 2)) * reach
			local corners: { Vector3 } = {}
			for _, corner in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
				local point = Vector3.new(corner[1] * half * 16 / 9, corner[2] * half, -reach)
				table.insert(corners, point)
				Gizmo.Line(model, lens, point, 0.05, Gizmo.ACCENT)
			end
			table.insert(corners, corners[1])
			Gizmo.Path(model, corners, 0.07, Gizmo.ACCENT)
			return model
		end,
		caption = { item.Name, `Field of view {Draw.Number(item.FieldOfView)}° · {item.CameraType.Name}` },
	}
end
local SIGNALS: { [string]: { string } } = {
	RemoteEvent = { "Client", "Server", "Remote event · both directions" },
	UnreliableRemoteEvent = { "Client", "Server", "Unreliable remote event" },
	RemoteFunction = { "Client", "Server", "Remote function · call and return" },
	BindableEvent = { "Script", "Script", "Bindable event · same side" },
	BindableFunction = { "Script", "Script", "Bindable function · same side" },
}
local function signal(source: Instance): Sketch.Plan
	local labels = SIGNALS[source.ClassName]
	local remote = labels[1] == "Client"
	return {
		draw = function(board: Draw.Board)
			for index, x in { 16, 128 } do
				local node = Draw.Box(board.canvas, x, 36, 56, 56, board.text, 0.9)
				Draw.Round(node, 12)
				Draw.Stroke(node, board.text, 1, 0.6)
				Draw.Icon(
					node,
					if not remote then "code" elseif index == 1 then "person" else "storage",
					8,
					8,
					40,
					board.text,
					0.15
				)
				Draw.Text(
					board.canvas,
					labels[index],
					x - 8,
					96,
					72,
					18,
					board.text,
					{ size = 14, transparency = 0.25 }
				)
			end
			Draw.Arrow(board.canvas, Vector2.new(78, 54), Vector2.new(122, 54), Draw.ACCENT, 3)
			Draw.Arrow(board.canvas, Vector2.new(122, 74), Vector2.new(78, 74), Draw.COOL, 3)
			Draw.Caption(board, source.Name, labels[3])
		end,
	}
end
-- Code, remotes and cameras: previewed when selected, never when a container expands.
Data.Direct = {}
function Data.Direct.Supports(instance: Instance): boolean
	return instance:IsA("LuaSourceContainer") or SIGNALS[instance.ClassName] ~= nil or instance:IsA("Camera")
end
function Data.Direct.Plan(instance: Instance): Sketch.Plan
	if instance:IsA("Camera") then
		return camera(instance)
	elseif SIGNALS[instance.ClassName] then
		return signal(instance)
	end
	return code(instance)
end
return Data
