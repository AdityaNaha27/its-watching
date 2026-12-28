--!strict
-- Turns the 12 on a lift display into a 13, strip by strip. The picture of the
-- last digit is cut into strips that slip sideways, drop out, and swap from the
-- old number to the new one until only the new one is left. Only shapes change,
-- never the brightness of the screen, so it does not flash.

local NumberGlitch = {}

local STRIPS = 9

type Strip = { holder: Frame, old: TextLabel, new: TextLabel }

local function copy(label: TextLabel, text: string, parent: Instance): TextLabel
	local result = label:Clone()
	result.Text = text
	result.TextTransparency = 0
	result.Parent = parent
	return result
end

-- A window onto the display: a part of it, from 0 to 1.
local function cut(gui: SurfaceGui, x: number, y: number, width: number, height: number): Frame
	local window = Instance.new("Frame")
	window.Name = "Glitch"
	window.BackgroundTransparency = 1
	window.ClipsDescendants = true
	window.Position = UDim2.fromScale(x, y)
	window.Size = UDim2.fromScale(width, height)
	window.ZIndex = 5
	window.Parent = gui
	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.Position = UDim2.fromScale(-x / width, -y / height)
	holder.Size = UDim2.fromScale(1 / width, 1 / height)
	holder.Parent = window
	return holder
end

-- Returns a function that puts the display back to normal.
function NumberGlitch.start(label: TextLabel, from: string, to: string, seconds: number): () -> ()
	local gui = label.Parent :: SurfaceGui
	local random = Random.new()
	local windows: { Instance } = {}
	-- The first digit stays as it is.
	local still = cut(gui, 0, 0, 0.5, 1)
	copy(label, from, still)
	table.insert(windows, still.Parent :: Instance)
	local strips: { Strip } = {}
	for index = 1, STRIPS do
		local holder = cut(gui, 0.5, (index - 1) / STRIPS, 0.5, 1 / STRIPS)
		table.insert(windows, holder.Parent :: Instance)
		table.insert(strips, { holder = holder, old = copy(label, from, holder), new = copy(label, to, holder) })
	end
	label.TextTransparency = 1

	local isStopped = false
	local function stop()
		if isStopped then
			return
		end
		isStopped = true
		for _, window in windows do
			window:Destroy()
		end
		label.TextTransparency = 0
	end

	task.spawn(function()
		local begun = os.clock()
		while not isStopped do
			local part = math.min((os.clock() - begun) / seconds, 1)
			-- Hardly anything at first, wild near the end.
			local wild = 0.12 + 0.88 * part ^ 1.4
			for index, strip in strips do
				local isNew = random:NextNumber() < part ^ 1.7
				local isGone = random:NextNumber() < 0.16 * wild
				strip.old.Visible = not isNew and not isGone
				strip.new.Visible = isNew and not isGone
				local slip = if random:NextNumber() < 0.75 * wild then random:NextNumber(-0.13, 0.13) * wild else 0
				-- The window is half as wide as the display.
				strip.holder.Position = UDim2.fromScale(-1 + slip * 2, -(index - 1))
			end
			-- Between bursts it holds still for a moment.
			task.wait(if random:NextNumber() < 0.3 * (1 - part) then random:NextNumber(0.3, 0.6) else random:NextNumber(0.05, 0.13))
		end
	end)
	return stop
end

return NumberGlitch
