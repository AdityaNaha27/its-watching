--!strict
-- Draws the pipe puzzle: the pieces, turning, and the water that runs through
-- them. The same drawing is used close up on screen and on the wall. The
-- pictures are made by art/floor12/pipes.py.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("HotelConfig")).Pipes
local PipeRules = require(Shared:WaitForChild("PipeRules"))
local Theme = require(script.Parent:WaitForChild("Theme"))

export type Board = {
	set: (cells: { PipeRules.Cell }) -> (),
	-- Turns a piece on until it stands that way.
	turn: (index: number, turn: number) -> (),
	-- A stuck piece that will not give, and a piece that wants to be turned.
	knock: (index: number) -> (),
	rattle: (index: number) -> (),
	buttons: { TextButton },
	destroy: () -> (),
}

local PipeBoard = {}

local SIZE = PipeRules.Size
-- Measured in pieces: the box round them, with room for the pipe that comes in
-- and the one that goes out.
local SIDE, TOP = 1.1, 0.4
local WIDTH, HEIGHT = SIZE + SIDE * 2, SIZE + TOP * 2
PipeBoard.Shape = WIDTH / HEIGHT

local PICTURES = Config.Pictures
local WATER = Config.WaterColor
local TURN = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

type Piece = {
	cell: PipeRules.Cell,
	holder: Frame,
	spinner: Frame,
	water: ImageLabel?,
	flow: UIGradient?,
	-- How full it is, from 0 to 1, and the side the water came in from.
	level: number,
	from: number,
	-- Turned on and on, so it never spins back.
	angle: number,
	turnedAt: number,
}

local function picture(id: number, parent: Instance, order: number): ImageLabel
	local image = Instance.new("ImageLabel")
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.Image = `rbxassetid://{id}`
	image.ZIndex = order
	image.Parent = parent
	return image
end

local function place(name: string, x: number, y: number, parent: Instance): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale((SIDE + x + 0.5) / WIDTH, (TOP + y + 0.5) / HEIGHT)
	frame.Size = UDim2.fromScale(1 / WIDTH, 1 / HEIGHT)
	frame.Parent = parent
	return frame
end

-- Shows the water up to some part of the way through a piece.
local function showLevel(piece: Piece)
	local water, flow = piece.water, piece.flow
	if not water or not flow then
		return
	end
	water.Visible = piece.level > 0
	if piece.level <= 0 then
		return
	end
	-- The side it came in from, as the piece itself sees it.
	local side = (piece.from - piece.cell.turn) % 4
	local isElbow = piece.cell.kind == "Elbow"
	flow.Rotation = if isElbow then (if side == 0 then 45 else 225) else (if side == 3 then 0 else 180)
	-- The corners of a bend are outside the pipe.
	local part = if isElbow then 0.22 + 0.56 * piece.level else piece.level
	if piece.level >= 1 then
		flow.Transparency = NumberSequence.new(0)
	else
		part = math.clamp(part, 0.02, 0.97)
		flow.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(part, 0),
			NumberSequenceKeypoint.new(part + 0.02, 1),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
end

local function addPipe(kind: string, spinner: Frame): (ImageLabel, UIGradient)
	local isElbow = kind == "Elbow"
	picture(if isElbow then PICTURES.Elbow else PICTURES.Straight, spinner, 2)
	local water = picture(if isElbow then PICTURES.ElbowWater else PICTURES.StraightWater, spinner, 3)
	water.ImageColor3 = WATER
	water.Visible = false
	local flow = Instance.new("UIGradient")
	flow.Parent = water
	picture(if isElbow then PICTURES.ElbowGlass else PICTURES.StraightGlass, spinner, 4)
	return water, flow
end

-- With `onPressed`, the pieces can be pressed.
function PipeBoard.build(parent: Instance, onPressed: ((index: number) -> ())?): Board
	local box = picture(PICTURES.Box, parent, 1)
	box.Name = "PipeBoard"
	box.ClipsDescendants = true
	local pieces: { Piece } = {}
	local buttons: { TextButton } = {}
	local wet: { PipeRules.Wet } = {}
	local isThrough = false
	local dripAt = 0

	-- The pipe the water comes from, always full, and the one to the wheel.
	local inlet = place("Inlet", SIZE, PipeRules.InletRow - 1, box)
	local inletWater = addPipe("Straight", inlet)
	inletWater.Visible = true
	local outlet = place("Outlet", -1, PipeRules.OutletRow - 1, box)
	local outletWater, outletFlow = addPipe("Straight", outlet)
	local outletLevel = 0
	local wheel = place("Wheel", -1.02, PipeRules.OutletRow - 2.05, box)
	wheel.Size = UDim2.fromScale(0.72 / WIDTH, 0.72 / HEIGHT)
	local stamp = picture(PICTURES.Wheel, wheel, 2)
	stamp.ImageColor3 = Theme.Bone
	stamp.ImageTransparency = 0.25

	local function getEdge(): (number, number)
		-- Where the water runs out, in pieces from the top left one.
		local last = wet[#wet]
		if not last then
			return SIZE - 0.5, PipeRules.InletRow - 1
		end
		local x, y = (last.index - 1) % SIZE, (last.index - 1) // SIZE
		if last.to == 0 then
			y -= 0.5
		elseif last.to == 1 then
			x += 0.5
		elseif last.to == 2 then
			y += 0.5
		else
			x -= 0.5
		end
		return x, y
	end

	local function drip()
		local x, y = getEdge()
		local drop = place("Drop", x + math.random() * 0.1 - 0.05, y + 0.05, box)
		drop.Size = UDim2.fromScale(0.07 / WIDTH, 0.11 / HEIGHT)
		drop.BackgroundTransparency = 0.1
		drop.BackgroundColor3 = WATER
		drop.ZIndex = 8
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = drop
		local fall = TweenService:Create(drop, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = drop.Position + UDim2.fromScale(0, 0.95 / HEIGHT),
			BackgroundTransparency = 1,
		})
		fall.Completed:Once(function()
			drop:Destroy()
		end)
		fall:Play()
	end

	local function retrace()
		local cells = {}
		for index, piece in pieces do
			cells[index] = piece.cell
		end
		wet, isThrough = PipeRules.trace(cells)
		local isWet: { [number]: PipeRules.Wet } = {}
		for _, piece in wet do
			isWet[piece.index] = piece
		end
		for index, piece in pieces do
			local now = isWet[index]
			if not now or now.from ~= piece.from then
				piece.level = 0
				showLevel(piece)
			end
			if now then
				piece.from = now.from
			end
		end
	end

	local connection = RunService.PreRender:Connect(function(passed: number)
		local rise = passed / Config.FillSeconds
		local now = os.clock()
		local isFull = true
		for _, item in wet do
			local piece = pieces[item.index]
			-- A piece fills once it has stopped turning.
			if now - piece.turnedAt < TURN.Time then
				isFull = false
				break
			end
			if piece.level < 1 then
				piece.level = math.min(piece.level + rise, 1)
				showLevel(piece)
				isFull = false
				break
			end
		end
		local shine = 0.94 + 0.06 * math.sin(now * 2.6)
		local color = Color3.new(WATER.R * shine, WATER.G * shine, WATER.B * shine)
		inletWater.ImageColor3 = color
		for _, item in wet do
			local water = pieces[item.index].water
			if water then
				water.ImageColor3 = color
			end
		end
		if isThrough and isFull then
			outletLevel = math.min(outletLevel + rise, 1)
		elseif not isThrough then
			outletLevel = 0
		end
		outletWater.Visible = outletLevel > 0
		stamp.ImageColor3 = Theme.Bone:Lerp(WATER, outletLevel)
		stamp.ImageTransparency = 0.25 * (1 - outletLevel)
		if outletLevel > 0 then
			outletFlow.Rotation = 180
			local part = math.clamp(outletLevel, 0.02, 0.97)
			outletFlow.Transparency = if outletLevel >= 1
				then NumberSequence.new(0)
				else NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(part, 0),
					NumberSequenceKeypoint.new(part + 0.02, 1),
					NumberSequenceKeypoint.new(1, 1),
				})
		end
		if isFull and not isThrough and #pieces > 0 and now > dripAt then
			dripAt = now + 0.35 + math.random() * 0.5
			drip()
		end
	end)

	local self = {} :: Board
	self.buttons = buttons

	function self.set(cells: { PipeRules.Cell })
		for _, piece in pieces do
			piece.holder:Destroy()
		end
		table.clear(pieces)
		table.clear(buttons)
		for index, cell in cells do
			local holder = place(`Piece{index}`, (index - 1) % SIZE, (index - 1) // SIZE, box)
			picture(if cell.isStuck then PICTURES.PlateStuck else PICTURES.Plate, holder, 1)
			local spinner = Instance.new("Frame")
			spinner.Name = "Spinner"
			spinner.BackgroundTransparency = 1
			spinner.Size = UDim2.fromScale(1, 1)
			spinner.Rotation = cell.turn * 90
			spinner.ZIndex = 2
			spinner.Parent = holder
			local water, flow
			if cell.kind ~= "Blank" then
				water, flow = addPipe(cell.kind, spinner)
			end
			pieces[index] = {
				cell = table.clone(cell),
				holder = holder,
				spinner = spinner,
				water = water,
				flow = flow,
				level = 0,
				from = -1,
				angle = cell.turn * 90,
				turnedAt = 0,
			}
			if onPressed and cell.kind ~= "Blank" then
				local button = Instance.new("TextButton")
				button.Name = "Press"
				button.BackgroundTransparency = 1
				button.Size = UDim2.fromScale(1, 1)
				button.Text = ""
				button.ZIndex = 9
				local outline = Instance.new("Frame")
				outline.BackgroundTransparency = 1
				outline.Size = UDim2.fromScale(1, 1)
				local stroke = Instance.new("UIStroke")
				stroke.Color = Theme.Bone
				stroke.Thickness = 4
				stroke.Parent = outline
				button.SelectionImageObject = outline
				button.Activated:Connect(function()
					onPressed(index)
				end)
				button.Parent = holder
				table.insert(buttons, button)
			end
		end
		retrace()
	end

	function self.turn(index: number, turn: number)
		local piece = pieces[index]
		if not piece or piece.cell.turn == turn then
			return
		end
		piece.angle += ((turn - piece.cell.turn) % 4) * 90
		piece.cell.turn = turn
		piece.turnedAt = os.clock()
		piece.level = 0
		showLevel(piece)
		TweenService:Create(piece.spinner, TURN, { Rotation = piece.angle }):Play()
		retrace()
	end

	local function shake(index: number, degrees: number, seconds: number, speed: number)
		local piece = pieces[index]
		if not piece then
			return
		end
		task.spawn(function()
			local begun = os.clock()
			while os.clock() - begun < seconds and piece.spinner.Parent do
				local part = (os.clock() - begun) / seconds
				piece.holder.Rotation = degrees * math.sin(part * seconds * speed) * (1 - part)
				RunService.PreRender:Wait()
			end
			piece.holder.Rotation = 0
		end)
	end
	function self.knock(index: number)
		shake(index, 2.2, 0.22, 70)
	end
	function self.rattle(index: number)
		shake(index, 5, 0.9, 38)
	end

	function self.destroy()
		connection:Disconnect()
		box:Destroy()
	end

	return self
end

return PipeBoard
