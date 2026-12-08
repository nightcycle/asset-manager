--!strict
-- Instance-only 2D drawing for diagram previews. Building a card reads no layout and
-- connects no events, so every card can be built and tested without a live widget.
-- Coordinates are logical pixels on a 200 x 200 card that the mount scales to its tile.
local Draw = {}
export type Board = { canvas: Frame, text: Color3, thumbnail: boolean, height: number }
export type TextOptions = {
	size: number?,
	transparency: number?,
	bold: boolean?,
	mono: boolean?,
	align: ("Left" | "Center" | "Right")?,
	top: boolean?,
	wrap: boolean?,
	fit: boolean?,
}
export type IconName =
	"link"
	| "link_off"
	| "mouse"
	| "open_with"
	| "sync_alt"
	| "person"
	| "storage"
	| "code"
	| "flag"
	| "palette"
	| "graphic_eq"
	| "translate"
	| "insert_drive_file"
type Glyph = { Image: string, ImageRectOffset: Vector2, ImageRectSize: Vector2 }

Draw.WIDTH = 200
Draw.HEIGHT = 200
-- Thumbnails omit the caption rows and fit the picture area alone.
Draw.PICTURE = 154
Draw.GOOD = Color3.fromRGB(72, 190, 110)
Draw.BAD = Color3.fromRGB(232, 84, 84)
Draw.ACCENT = Color3.fromRGB(255, 176, 46)
Draw.COOL = Color3.fromRGB(86, 156, 255)
Draw.X = Color3.fromRGB(226, 82, 82)
Draw.Y = Color3.fromRGB(96, 196, 92)
Draw.Z = Color3.fromRGB(78, 132, 255)
Draw.INK = Color3.fromRGB(22, 24, 30)
Draw.PAPER = Color3.fromRGB(240, 242, 246)
-- Every glyph the previews use, so a test can check each against the icon package.
Draw.Icons = {
	"link",
	"link_off",
	"mouse",
	"open_with",
	"sync_alt",
	"person",
	"storage",
	"code",
	"flag",
	"palette",
	"graphic_eq",
	"translate",
	"insert_drive_file",
} :: { IconName }

function Draw.Number(value: number): string
	if value ~= value then
		return "NaN"
	elseif value == math.huge then
		return "inf"
	elseif value == -math.huge then
		return "-inf"
	end
	local magnitude = math.abs(value)
	if magnitude >= 1e9 or (magnitude > 0 and magnitude < 1e-3) then
		return string.format("%.2e", value)
	end
	local text = string.format("%.3f", value)
	if text:find(".", 1, true) then
		text = (text:gsub("0+$", ""))
		text = (text:gsub("%.$", ""))
	end
	return if text == "-0" then "0" else text
end
function Draw.Vector(value: Vector3): string
	return `{Draw.Number(value.X)}, {Draw.Number(value.Y)}, {Draw.Number(value.Z)}`
end
function Draw.Hex(color: Color3): string
	local function channel(value: number): number
		return math.clamp(math.floor(value * 255 + 0.5), 0, 255)
	end
	return string.format("#%02X%02X%02X", channel(color.R), channel(color.G), channel(color.B))
end
function Draw.Channels(color: Color3): string
	local function channel(value: number): number
		return math.clamp(math.floor(value * 255 + 0.5), 0, 255)
	end
	return `{channel(color.R)}, {channel(color.G)}, {channel(color.B)}`
end
-- Black or white, whichever reads on the given fill.
function Draw.Contrast(color: Color3): Color3
	local luma = 0.299 * color.R + 0.587 * color.G + 0.114 * color.B
	return if luma > 0.6 then Draw.INK else Draw.PAPER
end

function Draw.Board(parent: Instance, text: Color3?, thumbnail: boolean?): Board
	local canvas = Instance.new("Frame")
	canvas.Name = "Card"
	canvas.Size = UDim2.fromOffset(Draw.WIDTH, Draw.HEIGHT)
	canvas.BackgroundTransparency = 1
	canvas.BorderSizePixel = 0
	canvas.Parent = parent
	return {
		canvas = canvas,
		text = text or Draw.PAPER,
		thumbnail = thumbnail == true,
		height = if thumbnail then Draw.PICTURE else Draw.HEIGHT,
	}
end
function Draw.Box(
	parent: Instance,
	x: number,
	y: number,
	width: number,
	height: number,
	color: Color3?,
	transparency: number?
): Frame
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.Position = UDim2.fromOffset(x, y)
	frame.Size = UDim2.fromOffset(width, height)
	if color then
		frame.BackgroundColor3 = color
		frame.BackgroundTransparency = transparency or 0
	else
		frame.BackgroundTransparency = 1
	end
	frame.Parent = parent
	return frame
end
-- No radius makes a circle or pill.
function Draw.Round(target: Instance, radius: number?): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = if radius then UDim.new(0, radius) else UDim.new(0.5, 0)
	corner.Parent = target
	return corner
end
function Draw.Stroke(target: Instance, color: Color3, thickness: number, transparency: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency or 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = target
	return stroke
end
function Draw.Text(
	parent: Instance,
	text: string,
	x: number,
	y: number,
	width: number,
	height: number,
	color: Color3,
	options: TextOptions?
): TextLabel
	local settings: TextOptions = options or {}
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(width, height)
	label.Font = if settings.mono
		then Enum.Font.Code
		elseif settings.bold then Enum.Font.SourceSansSemibold
		else Enum.Font.SourceSans
	label.Text = text
	label.TextColor3 = color
	label.TextTransparency = settings.transparency or 0
	label.TextSize = settings.size or 14
	label.TextWrapped = settings.wrap == true
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.TextXAlignment = if settings.align == "Left"
		then Enum.TextXAlignment.Left
		elseif settings.align == "Right" then Enum.TextXAlignment.Right
		else Enum.TextXAlignment.Center
	label.TextYAlignment = if settings.top then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center
	if settings.fit then
		label.TextScaled = true
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = settings.size or 14
		limit.MinTextSize = 6
		limit.Parent = label
	end
	label.Parent = parent
	return label
end
function Draw.Line(
	parent: Instance,
	from: Vector2,
	to: Vector2,
	color: Color3,
	thickness: number?,
	transparency: number?
): Frame
	local delta = to - from
	local line = Instance.new("Frame")
	line.BorderSizePixel = 0
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2)
	line.Size = UDim2.fromOffset(math.max(delta.Magnitude, 1), thickness or 2)
	line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
	line.BackgroundColor3 = color
	line.BackgroundTransparency = transparency or 0
	line.Parent = parent
	return line
end
function Draw.Path(
	parent: Instance,
	points: { Vector2 },
	color: Color3,
	thickness: number?,
	transparency: number?,
	closed: boolean?
)
	for index = 2, #points do
		Draw.Line(parent, points[index - 1], points[index], color, thickness, transparency)
	end
	if closed and #points > 2 then
		Draw.Line(parent, points[#points], points[1], color, thickness, transparency)
	end
end
function Draw.Arrow(parent: Instance, from: Vector2, to: Vector2, color: Color3, thickness: number?)
	local delta = to - from
	if delta.Magnitude < 1 then
		return
	end
	local width = thickness or 2
	local unit = delta.Unit
	local side = Vector2.new(-unit.Y, unit.X)
	local head = math.min(delta.Magnitude * 0.5, width * 4 + 2)
	Draw.Line(parent, from, to, color, width)
	Draw.Line(parent, to, to - unit * head + side * head * 0.6, color, width)
	Draw.Line(parent, to, to - unit * head - side * head * 0.6, color, width)
end
function Draw.Disc(parent: Instance, center: Vector2, radius: number, color: Color3, transparency: number?): Frame
	local disc = Draw.Box(parent, center.X - radius, center.Y - radius, radius * 2, radius * 2, color, transparency)
	Draw.Round(disc)
	return disc
end
function Draw.Ring(
	parent: Instance,
	center: Vector2,
	radius: number,
	color: Color3,
	thickness: number,
	transparency: number?
): Frame
	local ring = Draw.Box(parent, center.X - radius, center.Y - radius, radius * 2, radius * 2)
	Draw.Round(ring)
	Draw.Stroke(ring, color, thickness, transparency)
	return ring
end
-- A two-tone grid that makes transparency visible.
function Draw.Checker(parent: Instance, x: number, y: number, width: number, height: number, cell: number?): Frame
	local size = cell or 10
	local board = Draw.Box(parent, x, y, width, height, Color3.fromRGB(205, 205, 205))
	board.ClipsDescendants = true
	for row = 0, math.ceil(height / size) - 1 do
		for column = row % 2, math.ceil(width / size) - 1, 2 do
			Draw.Box(board, column * size, row * size, size, size, Color3.fromRGB(150, 150, 150))
		end
	end
	return board
end
function Draw.Gradient(
	target: Instance,
	color: ColorSequence,
	rotation: number?,
	transparency: NumberSequence?
): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Color = color
	gradient.Rotation = rotation or 0
	if transparency then
		gradient.Transparency = transparency
	end
	gradient.Parent = target
	return gradient
end
-- Fades a frame along its own X axis: a line fades from its start to its end.
function Draw.Fade(target: Instance, from: number, to: number, rotation: number?): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new(from, to)
	gradient.Rotation = rotation or 0
	gradient.Parent = target
	return gradient
end
function Draw.Image(parent: Instance, image: string, x: number, y: number, width: number, height: number): ImageLabel
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(width, height)
	label.ScaleType = Enum.ScaleType.Fit
	label.Image = image
	label.Parent = parent
	return label
end

local glyphs: { [string]: Glyph }? = nil
local glyphsLoaded = false
local function sheet(): { [string]: Glyph }?
	if not glyphsLoaded then
		glyphsLoaded = true
		-- Required on first use: the icon package needs a live DataModel to load.
		local ok, result = pcall(function(): { [string]: Glyph }
			local MaterialIcons = require(script.Parent.Parent.Parent.Packages.MaterialIcons)
			return (MaterialIcons.default.dp_48.scale_2 :: unknown) :: { [string]: Glyph }
		end)
		glyphs = if ok then result else nil
	end
	return glyphs
end
function Draw.Icon(
	parent: Instance,
	name: IconName,
	x: number,
	y: number,
	size: number,
	color: Color3,
	transparency: number?
): ImageLabel?
	local icons = sheet()
	local glyph = if icons then icons[name] else nil
	if not glyph then
		return nil
	end
	local label = Draw.Image(parent, glyph.Image, x, y, size, size)
	label.ImageRectOffset = glyph.ImageRectOffset
	label.ImageRectSize = glyph.ImageRectSize
	label.ImageColor3 = color
	label.ImageTransparency = transparency or 0
	return label
end
-- Studio's own Explorer icon for a class.
function Draw.ClassIcon(parent: Instance, className: string, x: number, y: number, size: number): ImageLabel?
	local ok, icon = pcall(function(): { [string]: any }
		return game:GetService("StudioService"):GetClassIcon(className)
	end)
	if not ok or type(icon) ~= "table" or type(icon.Image) ~= "string" then
		return nil
	end
	local label = Draw.Image(parent, icon.Image, x, y, size, size)
	if typeof(icon.ImageRectOffset) == "Vector2" and typeof(icon.ImageRectSize) == "Vector2" then
		label.ImageRectOffset = icon.ImageRectOffset
		label.ImageRectSize = icon.ImageRectSize
	end
	return label
end

-- The picture area above the caption rows: a clipped, rounded panel.
function Draw.Panel(board: Board, color: Color3?, transparency: number?): Frame
	local panel =
		Draw.Box(board.canvas, 10, 10, 180, 134, color or board.text, transparency or (if color then 0 else 0.92))
	panel.ClipsDescendants = true
	Draw.Round(panel, 8)
	return panel
end
-- Name and one detail line under the picture. Thumbnails are too small for either.
function Draw.Caption(board: Board, title: string, detail: string?)
	if board.thumbnail then
		return
	end
	Draw.Text(board.canvas, title, 8, 147, 184, 24, board.text, { size = 19, bold = true, fit = true })
	if detail and detail ~= "" then
		Draw.Text(board.canvas, detail, 8, 171, 184, 20, board.text, { size = 15, transparency = 0.3, fit = true })
	end
end
function Draw.Meter(
	parent: Instance,
	x: number,
	y: number,
	width: number,
	height: number,
	alpha: number,
	color: Color3,
	track: Color3
): Frame
	local back = Draw.Box(parent, x, y, width, height, track, 0.8)
	Draw.Round(back)
	local amount = if alpha == alpha then math.clamp(alpha, 0, 1) else 0
	if amount > 0 then
		local fill = Draw.Box(back, 0, 0, math.max(height, width * amount), height, color)
		Draw.Round(fill)
	end
	return back
end
-- Key and value rows for a small list of facts.
function Draw.Rows(board: Board, rows: { { string } }, y: number, lineHeight: number?)
	local step = lineHeight or 20
	for index, row in rows do
		local top = y + (index - 1) * step
		Draw.Text(
			board.canvas,
			row[1],
			14,
			top,
			82,
			step,
			board.text,
			{ size = 15, align = "Left", transparency = 0.35 }
		)
		Draw.Text(
			board.canvas,
			row[2] or "",
			98,
			top,
			88,
			step,
			board.text,
			{ size = 15, align = "Right", bold = true }
		)
	end
end
-- A bordered plot area. Curves are given in 0..1 coordinates with Y pointing up.
function Draw.Plot(board: Board, x: number, y: number, width: number, height: number): Frame
	local plot = Draw.Box(board.canvas, x, y, width, height, board.text, 0.94)
	Draw.Stroke(plot, board.text, 1, 0.7)
	return plot
end
function Draw.Curve(
	plot: Frame,
	width: number,
	height: number,
	points: { Vector2 },
	color: Color3,
	thickness: number?,
	transparency: number?
)
	local pixels: { Vector2 } = table.create(#points)
	for _, point in points do
		table.insert(pixels, Vector2.new(math.clamp(point.X, 0, 1) * width, (1 - math.clamp(point.Y, 0, 1)) * height))
	end
	Draw.Path(plot, pixels, color, thickness or 2, transparency)
end
return Draw
