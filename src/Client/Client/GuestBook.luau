--!strict
-- The last picture of a shift: a page of the hotel's guest book, with everyone
-- who never left, and this team's names being written underneath.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Ending.Scene
local Theme = require(script.Parent:WaitForChild("Theme"))

export type GuestBook = {
	-- `hidden` is 0 for clearly there, 1 for gone. `seconds` is counted from
	-- the first stroke of the pen.
	draw: (seconds: number, hidden: number) -> (),
	setNames: ({ string }) -> (),
}

local GuestBook = {}

-- Every place below is on a page of this many units.
local PAGE = Vector2.new(1024, 768)
local INK, FADED = Color3.fromRGB(26, 28, 44), Color3.fromRGB(96, 78, 56)
local HAND = Enum.Font.IndieFlower
-- Already in the picture. Drawn here only until it has been uploaded.
local OLD = {
	{ "Mr. & Mrs. A. Harrow", "2 March" },
	{ "Edwin Pryce", "19 June" },
	{ "Miss C. Vane", "30 August" },
	{ "T. Oakley, night guard", "11 October" },
	{ "L. Marsh, night guard", "4 November" },
}
local FIRST_LINE, LINE_EVERY = 181, 52
local NAME_AT, ARRIVED_AT = 84, 526
local ROWS = 5

type Fade = { object: any, property: string, shown: number, isPlain: boolean }

function GuestBook.create(parent: Instance): GuestBook
	local page = Instance.new("ImageLabel")
	page.Name = "GuestBook"
	page.AnchorPoint = Vector2.new(0.5, 0.5)
	page.Position = UDim2.fromScale(0.5, 0.5)
	page.BackgroundTransparency = 1
	page.ZIndex = 30
	page.Visible = false
	page.Parent = parent
	local shape = Instance.new("UIAspectRatioConstraint")
	shape.AspectRatio = PAGE.X / PAGE.Y
	shape.Parent = page
	page.Size = UDim2.fromScale(0.94, 0.94)

	local fades: { Fade } = {}
	-- True while making what is only there if the picture is not.
	local isPlain = false
	local function place(object: GuiObject, x: number, y: number, width: number, height: number)
		object.Position = UDim2.fromScale(x / PAGE.X, y / PAGE.Y)
		object.Size = UDim2.fromScale(width / PAGE.X, height / PAGE.Y)
		object.BorderSizePixel = 0
		object.ZIndex = 32
		object.Parent = page
	end
	local function addText(text: string, font: Enum.Font, color: Color3, shown: number, x: number, y: number, width: number, height: number): TextLabel
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Font = font
		label.Text = text
		label.TextColor3 = color
		label.TextScaled = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		place(label, x, y, width, height)
		table.insert(fades, { object = label, property = "TextTransparency", shown = shown, isPlain = isPlain })
		return label
	end
	local function addLine(color: Color3, shown: number, x: number, y: number, width: number, height: number)
		local line = Instance.new("Frame")
		line.BackgroundColor3 = color
		place(line, x, y, width, height)
		table.insert(fades, { object = line, property = "BackgroundTransparency", shown = shown, isPlain = isPlain })
	end

	if Config.Picture ~= 0 then
		page.Image = `rbxassetid://{Config.Picture}`
		table.insert(fades, { object = page, property = "ImageTransparency", shown = 1, isPlain = false })
		task.spawn(function()
			ContentProvider:PreloadAsync({ page })
		end)
	end
	do
		-- A plainer page, for when the picture has not arrived.
		isPlain = true
		local paper = Instance.new("Frame")
		paper.BackgroundColor3 = Color3.new(1, 1, 1)
		place(paper, 0, 0, PAGE.X, PAGE.Y)
		paper.ZIndex = 31
		table.insert(fades, { object = paper, property = "BackgroundTransparency", shown = 1, isPlain = true })
		local shade = Instance.new("UIGradient")
		shade.Rotation = 12
		shade.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Theme.PaperWorn),
			ColorSequenceKeypoint.new(0.2, Theme.Paper),
			ColorSequenceKeypoint.new(0.75, Theme.Paper),
			ColorSequenceKeypoint.new(1, Theme.PaperWorn),
		})
		shade.Parent = paper
		addText("THE MERIDIAN HOTEL", Enum.Font.Garamond, Theme.Ink, 0.85, 372, 40, 280, 26).TextXAlignment = Enum.TextXAlignment.Center
		addText("Long stay guests", Enum.Font.Garamond, Theme.Ink, 0.9, 262, 68, 500, 60).TextXAlignment = Enum.TextXAlignment.Center
		addLine(Theme.Ink, 0.8, 64, 136, 896, 3)
		for index, title in { "NAME", "ARRIVED", "LEFT" } do
			addText(title, Enum.Font.Garamond, Theme.Ink, 0.8, ({ 210, 576, 814 })[index], 149, 130, 22)
		end
		for row = 0, 10 do
			addLine(Color3.fromRGB(83, 102, 110), 0.45, 64, FIRST_LINE + row * LINE_EVERY, 896, 1)
		end
		for _, x in { 505, 735 } do
			addLine(Color3.fromRGB(140, 59, 50), 0.5, x, 148, 1, 553)
		end
		for row, entry in OLD do
			local y = FIRST_LINE + row * LINE_EVERY - 42
			addText(entry[1], HAND, FADED, 0.45 + row * 0.07, NAME_AT, y, 410, 40)
			addText(entry[2], HAND, FADED, 0.45 + row * 0.07, ARRIVED_AT, y, 200, 40)
		end
		isPlain = false
	end

	-- Written while they watch, from left to right.
	local written: { { name: TextLabel, wipes: { UIGradient } } } = {}
	for row = 1, ROWS do
		local y = FIRST_LINE + (row + 5) * LINE_EVERY - 50
		local wipes = {}
		local labels = {}
		for index, x in { NAME_AT, ARRIVED_AT } do
			local label = addText("", HAND, INK, 1, x, y, if index == 1 then 412 else 200, 54)
			local wipe = Instance.new("UIGradient")
			wipe.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.48, 0),
				NumberSequenceKeypoint.new(0.52, 1),
				NumberSequenceKeypoint.new(1, 1),
			})
			wipe.Parent = label
			wipes[index], labels[index] = wipe, label
		end
		labels[2].Text = Config.Arrived
		written[row] = { name = labels[1], wipes = wipes }
	end

	local book = {} :: GuestBook
	local count = 0
	function book.setNames(names: { string })
		count = math.min(#names, ROWS)
		for row, line in written do
			line.name.Text = names[row] or ""
		end
	end
	-- Which page it is, settled as it comes into view.
	local usesPicture: boolean? = nil
	function book.draw(seconds: number, hidden: number)
		if hidden < 1 then
			if usesPicture == nil then
				usesPicture = Config.Picture ~= 0 and page.IsLoaded
			end
		else
			usesPicture = nil
		end
		-- A picture only arrives once something draws it, so it is there, all but
		-- invisible, while the screen is black.
		local isWaiting = hidden >= 1 and seconds > -2 and seconds < 0
		page.Visible = hidden < 1 or isWaiting
		for _, fade in fades do
			local isUsed = not fade.isPlain or usesPicture == false
			fade.object[fade.property] = if isUsed then 1 - fade.shown * (1 - hidden) else 1
		end
		if isWaiting then
			page.ImageTransparency = 0.99
		end
		for row, line in written do
			for index, wipe in line.wipes do
				local since = seconds - (row - 1) * Config.NameEvery - (index - 1) * Config.NameSeconds * 0.7
				local part = if row <= count then math.clamp(since / Config.NameSeconds, 0, 1) else 0
				wipe.Offset = Vector2.new(part * 1.06 - 0.53, 0)
			end
		end
	end
	return book
end

return GuestBook
