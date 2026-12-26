--!strict
-- What was left on a page when its writer was interrupted: the pen dragged off
-- the last word, and a bloody hand pulled down the paper. Drawn from many
-- small shapes, so there are no images to upload.

local Theme = require(script.Parent:WaitForChild("Theme"))

local PaperStain = {}

local WET = Color3.fromRGB(104, 14, 11)
local DRIED = Color3.fromRGB(56, 9, 8)

-- Sizes are in letters, so the stain grows with the text.
local HEIGHT = 12
local HAND = Vector2.new(15, 15)

-- Where the pen went after the last word, as two bends.
local PEN = {
	{ Vector2.new(0.2, 0), Vector2.new(1.9, -0.3), Vector2.new(2.9, 1.2), Vector2.new(1.6, 3.4) },
	{ Vector2.new(1.6, 3.4), Vector2.new(0.4, 5.4), Vector2.new(-3.2, 6.2), Vector2.new(-7.8, 8.8) },
}

local function addShape(parent: Instance, unit: number, x: number, y: number, width: number, height: number, turn: number, color: Color3): Frame
	local shape = Instance.new("Frame")
	shape.AnchorPoint = Vector2.new(0.5, 0.5)
	shape.Position = UDim2.fromOffset(x * unit, y * unit)
	shape.Size = UDim2.fromOffset(width * unit, height * unit)
	shape.Rotation = turn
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
		local last = points[1]
		for step = 1, 14 do
			local t = step / 14
			local a = points[1]:Lerp(points[2], t):Lerp(points[2]:Lerp(points[3], t), t)
			local b = points[2]:Lerp(points[3], t):Lerp(points[3]:Lerp(points[4], t), t)
			local at = a:Lerp(b, t)
			local along = at - last
			local middle = last + along / 2
			-- Pressed hard at first, then lifting off the paper.
			local weight = if bend == 1 then 0.15 else 0.15 - 0.1 * t
			addShape(pen, unit, middle.X, middle.Y, along.Magnitude + 0.12, weight, math.deg(math.atan2(along.Y, along.X)), Theme.Ink)
			last = at
		end
	end
	local function place()
		pen.Position = UDim2.fromOffset(lastLine.TextBounds.X, -unit * 1.2)
	end
	place()
	lastLine:GetPropertyChangedSignal("TextBounds"):Connect(place)
end

local function addHand(holder: Frame, unit: number, random: Random)
	-- One sheet, so shapes on top of each other do not darken the edges.
	local hand = Instance.new("CanvasGroup")
	hand.Name = "Hand"
	hand.BackgroundTransparency = 1
	hand.GroupTransparency = 0.1
	hand.Rotation = 9
	hand.Position = UDim2.fromOffset(unit * 4.5, -unit * 0.9)
	hand.Size = UDim2.fromOffset(HAND.X * unit, HAND.Y * unit)
	hand.Parent = holder

	-- A patch of skin: a rough edge, with bare spots where it never touched.
	local function press(x: number, y: number, width: number, height: number, count: number)
		for _ = 1, count do
			local turn = random:NextNumber(0, math.pi * 2)
			local out = math.sqrt(random:NextNumber()) * 0.42
			local size = random:NextNumber(0.35, 0.85)
			addShape(
				hand,
				unit,
				x + math.cos(turn) * out * width,
				y + math.sin(turn) * out * height,
				size * random:NextNumber(0.7, 1.2),
				size * random:NextNumber(0.7, 1.4),
				random:NextNumber(-40, 40),
				WET:Lerp(DRIED, random:NextNumber(0, 1))
			)
		end
	end
	-- The drag: thin dry lines that give out one by one.
	local function drag(x: number, y: number, width: number, length: number, lean: number, count: number)
		for _ = 1, count do
			local side = random:NextNumber(-0.5, 0.5)
			-- Longest in the middle of the finger.
			local reach = length * (1 - math.abs(side) * 0.7) * random:NextNumber(0.45, 1)
			local top = y + random:NextNumber(-0.2, 0.3)
			local slide = math.tan(math.rad(lean)) * reach / 2
			local line = addShape(
				hand,
				unit,
				x + side * width - slide,
				top + reach / 2,
				random:NextNumber(0.05, 0.2),
				reach,
				lean + random:NextNumber(-1, 1),
				WET:Lerp(DRIED, random:NextNumber(0, 0.7))
			)
			fade(line, random:NextNumber(0.75, 1))
		end
	end

	for _, finger in {
		{ x = 4.1, y = 2.9, length = 7.4 },
		{ x = 5.7, y = 1.6, length = 9.8 },
		{ x = 7.4, y = 1.3, length = 10.6 },
		{ x = 9, y = 2.4, length = 8.2 },
	} do
		-- Fingertip, then the next joint, with a gap between them.
		press(finger.x, finger.y, 1, 1.5, 13)
		press(finger.x + 0.05, finger.y + 1.9, 0.95, 1.2, 9)
		drag(finger.x, finger.y, 1, finger.length, 2, 17)
	end
	press(6.7, 7.1, 5.2, 3.2, 46)
	drag(6.7, 7, 4.8, 6.4, 2, 44)
	press(2.4, 7.2, 1.1, 1.3, 9)
	drag(2.4, 7.2, 1, 3.6, -14, 11)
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
		local drop = addShape(holder, unit, 15.5 + far * 11, 0.4 + random:NextNumber(0, 6.5) * (0.5 + far), size * 1.25, size, random:NextNumber(-25, 25), DRIED)
		drop.BackgroundTransparency = 0.08
	end
	return holder
end

return PaperStain
