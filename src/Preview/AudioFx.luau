--!strict
-- Sound groups and audio effects as response sketches: EQ bars, decay curves, echo taps.
-- These are drawn from the properties alone; no audio is processed.
local Draw = require(script.Parent.Draw)
local Gizmo = require(script.Parent.Gizmo)
local Sketch = require(script.Parent.Sketch)
local AudioFx = {}
local WIDTH, HEIGHT = 168, 104

local function plot(board: Draw.Board, title: string): Frame
	Draw.Text(board.canvas, title, 16, 5, 168, 14, board.text, { size = 12, transparency = 0.35 })
	return Draw.Plot(board, 16, 22, WIDTH, HEIGHT)
end
local function curve(frame: Frame, points: { Vector2 }, color: Color3, thickness: number?, transparency: number?)
	Draw.Curve(frame, WIDTH, HEIGHT, points, color, thickness, transparency)
end
local function level(board: Draw.Board, frame: Frame, height: number)
	Draw.Line(
		frame,
		Vector2.new(0, (1 - height) * HEIGHT),
		Vector2.new(WIDTH, (1 - height) * HEIGHT),
		board.text,
		1,
		0.6
	)
end
local function state(active: boolean, word: string): string
	return if active then "" else " · " .. word
end
local function finite(value: number, fallback: number): number
	return if value == value and math.abs(value) < math.huge then value else fallback
end

local function equalizer(source: Instance, low: number, mid: number, high: number, note: string): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			local frame = plot(board, "gain by band")
			-- The plot spans -30 dB to +12 dB.
			local function height(gain: number): number
				return math.clamp((finite(gain, 0) + 30) / 42, 0, 1)
			end
			local zero = height(0)
			level(board, frame, zero)
			for index, band in { { "Low", low }, { "Mid", mid }, { "High", high } } :: { { any } } do
				local gain: number = band[2]
				local top = (1 - math.max(height(gain), zero)) * HEIGHT
				local size = math.max(math.abs(height(gain) - zero) * HEIGHT, 2)
				Draw.Box(frame, 18 + (index - 1) * 48, top, 36, size, if gain >= 0 then Draw.ACCENT else Draw.COOL)
				Draw.Text(frame, band[1], 18 + (index - 1) * 48, HEIGHT - 16, 36, 14, board.text, {
					size = 12,
					transparency = 0.3,
				})
			end
			Draw.Caption(board, source.Name, `{Draw.Number(low)} / {Draw.Number(mid)} / {Draw.Number(high)} dB{note}`)
		end,
	}
end
local function reverb(source: Instance, decay: number, wet: number, note: string): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			local frame = plot(board, "reverb tail")
			local time = math.max(finite(decay, 1), 0.05)
			local window = Gizmo.Nice(math.max(time, 0.5))
			local points: { Vector2 } = {}
			for index = 0, 32 do
				local t = index / 32
				-- The tail falls 60 dB over the decay time.
				table.insert(points, Vector2.new(t, math.exp(-6.9 * t * window / time) * 0.95))
			end
			curve(frame, points, Draw.ACCENT, 3)
			Draw.Text(board.canvas, `{Draw.Number(window)} s`, 144, 128, 40, 14, board.text, {
				size = 12,
				align = "Right",
				transparency = 0.35,
			})
			Draw.Caption(board, source.Name, `Decay {Draw.Number(decay)} s · wet {Draw.Number(wet)} dB{note}`)
		end,
	}
end
local function echo(source: Instance, delay: number, feedback: number, note: string): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			local frame = plot(board, "echo taps")
			local repeats = math.clamp(finite(feedback, 0), 0, 0.98)
			for tap = 0, 7 do
				local strength = if tap == 0 then 1 else repeats ^ tap
				local size = math.max(strength * HEIGHT * 0.92, 1)
				Draw.Box(frame, 10 + tap * 20, HEIGHT - size, 8, size, if tap == 0 then board.text else Draw.ACCENT)
			end
			Draw.Caption(board, source.Name, `Delay {Draw.Number(delay)} s · feedback {Draw.Number(feedback)}{note}`)
		end,
	}
end
-- Output level against input level, both from -60 dB to 0 dB.
local function transfer(
	source: Instance,
	title: string,
	detail: string,
	threshold: number?,
	output: (number) -> number
): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			local frame = plot(board, title)
			curve(frame, { Vector2.new(0, 0), Vector2.new(1, 1) }, board.text, 1, 0.6)
			local points: { Vector2 } = {}
			for index = 0, 30 do
				local input = -60 + index * 2
				table.insert(points, Vector2.new(index / 30, (finite(output(input), -60) + 60) / 60))
			end
			curve(frame, points, Draw.ACCENT, 3)
			if threshold then
				local x = math.clamp((threshold + 60) / 60, 0, 1) * WIDTH
				Draw.Line(frame, Vector2.new(x, 0), Vector2.new(x, HEIGHT), Draw.BAD, 1, 0.3)
			end
			Draw.Caption(board, source.Name, detail)
		end,
	}
end
local function compressor(source: Instance, threshold: number, ratio: number, note: string): Sketch.Plan
	local slope = math.max(finite(ratio, 1), 1)
	return transfer(
		source,
		"output by input level",
		`Threshold {Draw.Number(threshold)} dB · {Draw.Number(ratio)}:1{note}`,
		threshold,
		function(input: number): number
			return if input < threshold then input else threshold + (input - threshold) / slope
		end
	)
end
local function distortion(source: Instance, amount: number, note: string): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			local frame = plot(board, "waveform")
			local drive = 1 + math.clamp(finite(amount, 0), 0, 1) * 9
			local clean: { Vector2 } = {}
			local driven: { Vector2 } = {}
			for index = 0, 64 do
				local t = index / 64
				local wave = math.sin(t * math.pi * 4)
				table.insert(clean, Vector2.new(t, 0.5 + wave * 0.4))
				-- Gain into a hard ceiling: the more drive, the squarer the wave.
				table.insert(driven, Vector2.new(t, 0.5 + math.clamp(wave * drive, -1, 1) * 0.4))
			end
			curve(frame, clean, board.text, 1, 0.6)
			curve(frame, driven, Draw.ACCENT, 3)
			Draw.Caption(board, source.Name, `Level {Draw.Number(amount)}{note}`)
		end,
	}
end
local function modulation(source: Instance, rate: number, depth: number, detail: string): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			local frame = plot(board, "modulation over 1 s")
			level(board, frame, 0.5)
			local cycles = math.clamp(finite(rate, 0), 0, 20)
			local swing = math.clamp(finite(depth, 0), 0, 1) * 0.45
			local points: { Vector2 } = {}
			for index = 0, 120 do
				local t = index / 120
				table.insert(points, Vector2.new(t, 0.5 + math.sin(t * cycles * math.pi * 2) * swing))
			end
			curve(frame, points, Draw.ACCENT, 3)
			Draw.Caption(board, source.Name, detail)
		end,
	}
end
local function pitch(source: Instance, ratio: number, note: string): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			local frame = plot(board, "pitch")
			local factor = math.clamp(finite(ratio, 1), 0.1, 8)
			local original: { Vector2 } = {}
			local shifted: { Vector2 } = {}
			for index = 0, 120 do
				local t = index / 120
				table.insert(original, Vector2.new(t, 0.72 + math.sin(t * math.pi * 6) * 0.2))
				table.insert(shifted, Vector2.new(t, 0.28 + math.sin(t * math.pi * 6 * factor) * 0.2))
			end
			curve(frame, original, board.text, 2, 0.5)
			curve(frame, shifted, Draw.ACCENT, 3)
			Draw.Caption(board, source.Name, `×{Draw.Number(ratio)}{note}`)
		end,
	}
end
-- Gain in dB of an audio filter at a frequency ratio to its centre.
function AudioFx.Response(kind: string, ratio: number, q: number, gain: number): number
	local width = math.max(q, 0.1)
	local resonance = math.sqrt((1 - ratio * ratio) ^ 2 + (ratio / width) ^ 2)
	local function decibels(magnitude: number): number
		return 20 * math.log10(math.max(magnitude, 1e-4))
	end
	local stages = (tonumber(kind:match("(%d+)dB")) or 12) / 12
	if kind:find("Lowpass") then
		return stages * decibels(1 / resonance)
	elseif kind:find("Highpass") then
		return stages * decibels(ratio * ratio / resonance)
	elseif kind:find("Bandpass") then
		return decibels(ratio / width / resonance)
	elseif kind:find("Notch") then
		return decibels(math.abs(1 - ratio * ratio) / resonance)
	elseif kind:find("LowShelf") then
		return gain / (1 + ratio * ratio)
	elseif kind:find("HighShelf") then
		return gain * ratio * ratio / (1 + ratio * ratio)
	end
	return gain * math.exp(-(math.log(ratio, 2) * width) ^ 2)
end
local function filter(source: Instance): Sketch.Plan
	local item = source :: AudioFilter
	return {
		draw = function(board: Draw.Board)
			local frame = plot(board, "gain by frequency, 20 Hz to 20 kHz")
			-- The plot spans -36 dB to +18 dB.
			level(board, frame, 36 / 54)
			local centre = math.clamp(finite(item.Frequency, 1000), 20, 20000)
			local points: { Vector2 } = {}
			for index = 0, 48 do
				local frequency = 20 * 1000 ^ (index / 48)
				local gain = AudioFx.Response(item.FilterType.Name, frequency / centre, item.Q, item.Gain)
				table.insert(points, Vector2.new(index / 48, (finite(gain, 0) + 36) / 54))
			end
			curve(frame, points, Draw.ACCENT, 3)
			Draw.Caption(
				board,
				item.Name,
				`{item.FilterType.Name} · {Draw.Number(item.Frequency)} Hz{state(not item.Bypass, "bypassed")}`
			)
		end,
	}
end
local function volume(source: Instance, amount: number, detail: string): Sketch.Plan
	return {
		draw = function(board: Draw.Board)
			Draw.Icon(board.canvas, "graphic_eq", 72, 8, 56, board.text, 0.3)
			Draw.Text(
				board.canvas,
				Draw.Number(amount),
				12,
				62,
				176,
				44,
				board.text,
				{ size = 40, bold = true, fit = true }
			)
			-- Above 1 the source is amplified, so the bar changes colour once full.
			Draw.Meter(
				board.canvas,
				24,
				114,
				152,
				14,
				amount,
				if amount > 1 then Draw.ACCENT else Draw.GOOD,
				board.text
			)
			Draw.Caption(board, source.Name, detail)
		end,
	}
end
local function effects(group: Instance): number
	local count = 0
	for _, child in group:GetChildren() do
		if child:IsA("SoundEffect") then
			count += 1
		end
	end
	return count
end
local plans: { [string]: (Instance) -> Sketch.Plan } = {
	SoundGroup = function(source: Instance): Sketch.Plan
		local count = effects(source)
		return volume(source, (source :: SoundGroup).Volume, `Volume · {count} effect{if count == 1 then "" else "s"}`)
	end,
	AudioFader = function(source: Instance): Sketch.Plan
		local item = source :: AudioFader
		return volume(source, item.Volume, "Volume" .. state(not item.Bypass, "bypassed"))
	end,
	EqualizerSoundEffect = function(source: Instance): Sketch.Plan
		local item = source :: EqualizerSoundEffect
		return equalizer(source, item.LowGain, item.MidGain, item.HighGain, state(item.Enabled, "off"))
	end,
	AudioEqualizer = function(source: Instance): Sketch.Plan
		local item = source :: AudioEqualizer
		return equalizer(source, item.LowGain, item.MidGain, item.HighGain, state(not item.Bypass, "bypassed"))
	end,
	ReverbSoundEffect = function(source: Instance): Sketch.Plan
		local item = source :: ReverbSoundEffect
		return reverb(source, item.DecayTime, item.WetLevel, state(item.Enabled, "off"))
	end,
	AudioReverb = function(source: Instance): Sketch.Plan
		local item = source :: AudioReverb
		return reverb(source, item.DecayTime, item.WetLevel, state(not item.Bypass, "bypassed"))
	end,
	EchoSoundEffect = function(source: Instance): Sketch.Plan
		local item = source :: EchoSoundEffect
		return echo(source, item.Delay, item.Feedback, state(item.Enabled, "off"))
	end,
	AudioEcho = function(source: Instance): Sketch.Plan
		local item = source :: AudioEcho
		return echo(source, item.DelayTime, item.Feedback, state(not item.Bypass, "bypassed"))
	end,
	CompressorSoundEffect = function(source: Instance): Sketch.Plan
		local item = source :: CompressorSoundEffect
		return compressor(source, item.Threshold, item.Ratio, state(item.Enabled, "off"))
	end,
	AudioCompressor = function(source: Instance): Sketch.Plan
		local item = source :: AudioCompressor
		return compressor(source, item.Threshold, item.Ratio, state(not item.Bypass, "bypassed"))
	end,
	AudioLimiter = function(source: Instance): Sketch.Plan
		local item = source :: AudioLimiter
		return transfer(
			source,
			"output by input level",
			`Ceiling {Draw.Number(item.MaxLevel)} dB{state(not item.Bypass, "bypassed")}`,
			item.MaxLevel,
			function(input: number): number
				return math.min(input, item.MaxLevel)
			end
		)
	end,
	DistortionSoundEffect = function(source: Instance): Sketch.Plan
		local item = source :: DistortionSoundEffect
		return distortion(source, item.Level, state(item.Enabled, "off"))
	end,
	AudioDistortion = function(source: Instance): Sketch.Plan
		local item = source :: AudioDistortion
		return distortion(source, item.Level, state(not item.Bypass, "bypassed"))
	end,
	ChorusSoundEffect = function(source: Instance): Sketch.Plan
		local item = source :: ChorusSoundEffect
		return modulation(
			source,
			item.Rate,
			item.Depth,
			`Chorus {Draw.Number(item.Rate)} Hz · depth {Draw.Number(item.Depth)}{state(item.Enabled, "off")}`
		)
	end,
	AudioChorus = function(source: Instance): Sketch.Plan
		local item = source :: AudioChorus
		return modulation(
			source,
			item.Rate,
			item.Depth,
			`Chorus {Draw.Number(item.Rate)} Hz · depth {Draw.Number(item.Depth)}{state(not item.Bypass, "bypassed")}`
		)
	end,
	FlangeSoundEffect = function(source: Instance): Sketch.Plan
		local item = source :: FlangeSoundEffect
		return modulation(
			source,
			item.Rate,
			item.Depth,
			`Flange {Draw.Number(item.Rate)} Hz · depth {Draw.Number(item.Depth)}{state(item.Enabled, "off")}`
		)
	end,
	AudioFlanger = function(source: Instance): Sketch.Plan
		local item = source :: AudioFlanger
		return modulation(
			source,
			item.Rate,
			item.Depth,
			`Flange {Draw.Number(item.Rate)} Hz · depth {Draw.Number(item.Depth)}{state(not item.Bypass, "bypassed")}`
		)
	end,
	TremoloSoundEffect = function(source: Instance): Sketch.Plan
		local item = source :: TremoloSoundEffect
		return modulation(
			source,
			item.Frequency,
			item.Depth,
			`Tremolo {Draw.Number(item.Frequency)} Hz · depth {Draw.Number(item.Depth)}{state(item.Enabled, "off")}`
		)
	end,
	AudioTremolo = function(source: Instance): Sketch.Plan
		local item = source :: AudioTremolo
		return modulation(
			source,
			item.Frequency,
			item.Depth,
			`Tremolo {Draw.Number(item.Frequency)} Hz · depth {Draw.Number(item.Depth)}{state(
				not item.Bypass,
				"bypassed"
			)}`
		)
	end,
	PitchShiftSoundEffect = function(source: Instance): Sketch.Plan
		local item = source :: PitchShiftSoundEffect
		return pitch(source, item.Octave, state(item.Enabled, "off"))
	end,
	AudioPitchShifter = function(source: Instance): Sketch.Plan
		local item = source :: AudioPitchShifter
		return pitch(source, item.Pitch, state(not item.Bypass, "bypassed"))
	end,
	AudioFilter = filter,
	AudioPlayer = function(source: Instance): Sketch.Plan
		local item = source :: AudioPlayer
		return {
			draw = function(board: Draw.Board)
				Draw.Icon(board.canvas, "graphic_eq", 76, 6, 48, board.text, 0.3)
				Draw.Rows(board, {
					{ "Asset", if item.Asset == "" then "none" else (item.Asset:match("%d+$") or item.Asset) },
					{ "Volume", Draw.Number(item.Volume) },
					{ "Speed", `×{Draw.Number(item.PlaybackSpeed)}` },
					{ "Looping", tostring(item.Looping) },
				}, 60)
				Draw.Caption(board, item.Name, "AudioPlayer")
			end,
		}
	end,
}
function AudioFx.Supports(instance: Instance): boolean
	return plans[instance.ClassName] ~= nil
end
function AudioFx.Plan(instance: Instance): Sketch.Plan
	return plans[instance.ClassName](instance)
end
return AudioFx
