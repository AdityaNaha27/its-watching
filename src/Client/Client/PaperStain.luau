--!strict
-- What was left on a page when its writer was interrupted: the pen dragged off
-- the last word, and a bloody hand pulled down the paper. Drawn from many
-- small shapes, so there are no images to upload.
--
-- Nothing here may be rotated. Roblox does not cut turned shapes off at the
-- edge of a scrolling page, so they would hang over whatever is behind it.

local Theme = require(script.Parent:WaitForChild("Theme"))

local PaperStain = {}

local WET = Color3.fromRGB(104, 14, 11)
local DRIED = Color3.fromRGB(56, 9, 8)

-- Sizes are in letters, so the stain grows with the text.
local HEIGHT = 12

-- Where the pen went after the last word, as two bends.
local PEN = {
	{ Vector2.new(0.2, 0), Vector2.new(1.9, -0.3), Vector2.new(2.9, 1.2), Vector2.new(1.6, 3.4) },
	{ Vector2.new(1.6, 3.4), Vector2.new(0.4, 5.4), Vector2.new(-3.2, 6.2), Vector2.new(-7.8, 8.8) },
}
-- Dots along each bend. Close enough together to read as a line.
local PEN_DOTS = { 90, 190 }

local function addShape(parent: Instance, unit: number, x: number, y: number, width: number, height: number, color: Color3): Frame
	local shape = Instance.new("Frame")
	shape.AnchorPoint = Vector2.new(0.5, 0.5)
	shape.Position = UDim2.fromOffset(x * unit, y * unit)
	shape.Size = UDim2.fromOffset(width * unit, height * unit)
	shape.BackgroundColor3 = color
	shape.BorderSizePixel = 0
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = shape
	shape.Parent = parent
	return shape
end

local function fade(shape: Frame, to: number)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.35, to * 0.2),
		NumberSequenceKeypoint.new(1, to),
	})
	gradient.Parent = shape
end

local function addPen(holder: Frame, lastLine: TextLabel, unit: number)
	local pen = Instance.new("Frame")
	pen.Name = "Pen"
	pen.BackgroundTransparency = 1
	pen.Size = UDim2.fromOffset(0, 0)
	pen.Parent = holder
	for bend, points in PEN do
		local dots = PEN_DOTS[bend]
		for step = 0, dots do
			local t = step / dots
			local a = points[1]:Lerp(points[2], t):Lerp(points[2]:Lerp(points[3], t), t)
			local b = points[2]:Lerp(points[3], t):Lerp(points[3]:Lerp(points[4], t), t)
			local at = a:Lerp(b, t)
			-- Pressed hard at first, then lifting off the paper.
			local weight = if bend == 1 then 0.15 else 0.15 - 0.08 * t
			addShape(pen, unit, at.X, at.Y, weight, weight, Theme.Ink)
		end
	end
	local function place()
		pen.Position = UDim2.fromOffset(lastLine.TextBounds.X, -unit * 1.2)
	end
	place()
	lastLine:GetPropertyChangedSignal("TextBounds"):Connect(place)
end

local function addHand(holder: Frame, unit: number, random: Random)
	local hand = Instance.new("Frame")
	hand.Name = "Hand"
	hand.BackgroundTransparency = 1
	hand.Position = UDim2.fromOffset(unit * 4.5, -unit * 0.9)
	hand.Size = UDim2.fromOffset(0, 0)
	hand.Parent = holder

	-- The drag: thin dry lines that give out one by one.
	local function drag(x: number, y: number, width: number, length: number, count: number)
		for _ = 1, count do
			local side = random:NextNumber(-0.5, 0.5)
			-- Longest in the middle of the finger.
			local reach = length * (1 - math.abs(side) * 0.7) * random:NextNumber(0.45, 1)
			local top = y + random:NextNumber(-0.2, 0.3)
			local line = addShape(
				hand,
				unit,
				x + side * width,
				top + reach / 2,
				random:NextNumber(0.05, 0.2),
				reach,
				WET:Lerp(DRIED, random:NextNumber(0, 0.7))
			)
			fade(line, random:NextNumber(0.75, 1))
		end
	end
	-- A patch of skin: a rough edge, with bare spots where it never touched.
	local function press(x: number, y: number, width: number, height: number, count: number)
		for _ = 1, count do
			local turn = random:NextNumber(0, math.pi * 2)
			local out = math.sqrt(random:NextNumber()) * 0.42
			local size = random:NextNumber(0.3, 0.75)
			addShape(
				hand,
				unit,
				x + math.cos(turn) * out * width,
				y + math.sin(turn) * out * height,
				size * random:NextNumber(0.7, 1.2),
				size * random:NextNumber(0.8, 1.5),
				WET:Lerp(DRIED, random:NextNumber(0, 1))
			)
		end
	end

	for _, finger in {
		{ x = 4.3, y = 2.9, length = 7.2 },
		{ x = 6, y = 1.6, length = 9.4 },
		{ x = 7.7, y = 1.4, length = 10 },
		{ x = 9.3, y = 2.7, length = 7.6 },
	} do
		-- Fingertip, then the next joint, with a gap between them.
		drag(finger.x, finger.y, 1, finger.length, 18)
		press(finger.x, finger.y, 1, 1.5, 18)
		press(finger.x, finger.y + 1.9, 0.95, 1.2, 12)
	end
	drag(6.8, 7, 4.9, 4.8, 46)
	press(6.8, 7, 5.3, 3.2, 70)
	drag(2.5, 6.4, 1, 3.6, 12)
	press(2.5, 6.3, 1.1, 1.4, 13)
end

-- `lastLine` is the line the writer never finished. Goes straight below it.
function PaperStain.add(parent: Instance, lastLine: TextLabel, unit: number): Frame
	-- Always the same stain, however often the page is opened.
	local random = Random.new(113)
	local holder = Instance.new("Frame")
	holder.Name = "Stain"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(1, -14, 0, HEIGHT * unit)
	holder.LayoutOrder = lastLine.LayoutOrder + 1
	holder.ZIndex = 3
	holder.Parent = parent

	addPen(holder, lastLine, unit)
	addHand(holder, unit, random)

	-- Drops thrown to the right, smaller the further they flew.
	for _ = 1, 26 do
		local far = random:NextNumber() ^ 1.6
		local size = random:NextNumber(0.08, 0.5) * (1.1 - far * 0.8)
		addShape(holder, unit, 15.5 + far * 11, 0.4 + random:NextNumber(0, 6.5) * (0.5 + far), size * 1.25, size, DRIED)
	end
	return holder
end

return PaperStain
