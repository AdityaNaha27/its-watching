--!strict
-- The pipe puzzle in the hydro room for this player: the panel on the wall, and
-- the same panel close up while they work on it. The game carries on behind.
-- PipeService decides everything.

local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("HotelConfig")).Pipes
local PipeRules = require(Shared:WaitForChild("PipeRules"))
local HotelSounds = require(Client:WaitForChild("HotelSounds"))
local Interface = require(Client:WaitForChild("Interface"))
local PipeBoard = require(Client:WaitForChild("PipeBoard"))
local Theme = require(Client:WaitForChild("Theme"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))

local WINDOW = "Pipes"
local TAG = "PipeScreen"
-- The key that closes it also opens it, so it is let go first.
local RELEASE_SECONDS = 0.15
local PIXELS_PER_STUD = 130

local PipePuzzleController = {}

local event: RemoteEvent
local cells: { PipeRules.Cell } = {}
local isSolved = false
local isOpen = false

local screen: ScreenGui
local window: Frame
local hint: TextLabel
local leaveButton: Interface.PaperButton
local close: PipeBoard.Board
local walls: { [Instance]: { gui: SurfaceGui, board: PipeBoard.Board } } = {}

local function showHint()
	local input = UserInputService.PreferredInput
	local how = if input == Enum.PreferredInput.Touch then "Tap" elseif input == Enum.PreferredInput.Gamepad then "Turn" else "Click"
	hint.Text = `{how} the pipes to bring water to the wheel`
end

local function focus()
	if not isOpen then
		return
	end
	local choices: { Interface.PaperButton } = {}
	for _, button in close.buttons do
		table.insert(choices, { button = button } :: any)
	end
	table.insert(choices, leaveButton)
	Interface.focusForGamepad(choices, WINDOW)
end

-- Sized by the screen, with room above for the hint and below for the button.
local function layOut()
	local view = Workspace.CurrentCamera.ViewportSize
	local unit = math.clamp(28 * math.min(view.X / Theme.DesignSize.X, view.Y / Theme.DesignSize.Y), 15, 44)
	local row = math.max(38, unit * 1.9)
	local height = math.min(view.Y * 0.95 - row - unit * 3.4, view.X * 0.9 / PipeBoard.Shape)
	window.Size = UDim2.fromOffset(height * PipeBoard.Shape, height)
	hint.TextSize = math.round(unit * 1.1)
	hint.Size = UDim2.new(1, 0, 0, unit * 1.6)
	hint.Position = UDim2.fromOffset(0, -unit * 1.9)
	leaveButton.button.Size = UDim2.fromOffset(unit * 9, row)
	leaveButton.button.Position = UDim2.new(0.5, 0, 1, unit * 0.7);
	(leaveButton.button:FindFirstChild("Label") :: TextLabel).TextSize = math.round(unit)
end

local function setOpen(open: boolean)
	if isOpen == open or (open and (not HotelController.isInside() or Interface.hasActiveWindow())) then
		return
	end
	isOpen = open
	screen.Enabled = open
	if open then
		MovementController.setControls(false)
		Interface.setActiveWindow(WINDOW)
		layOut()
		showHint()
		focus()
	else
		task.delay(RELEASE_SECONDS, function()
			if not isOpen then
				MovementController.setControls(true)
				Interface.setActiveWindow(nil)
			end
		end)
	end
end

local function leave()
	if isOpen then
		setOpen(false)
		event:FireServer("Leave")
	end
end

local function turnAll(index: number, turn: number)
	cells[index].turn = turn
	close.turn(index, turn)
	for _, wall in walls do
		wall.board.turn(index, turn)
	end
end

local function press(index: number)
	local cell = cells[index]
	if isSolved or not cell then
		return
	end
	if cell.isStuck then
		close.knock(index)
		HotelSounds.play("PipeStuck", SoundService)
		return
	end
	-- At once here. The server tells everybody else.
	HotelSounds.play("PipeTurn", SoundService)
	turnAll(index, (cell.turn + 1) % 4)
	event:FireServer("Turn", index)
	local _, isThrough = PipeRules.trace(cells)
	isSolved = isThrough
end

local function addWall(part: Instance)
	if not part:IsA("BasePart") or not part:IsDescendantOf(Workspace) or walls[part] then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Pipes"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	-- Mostly lit by itself, so teammates can follow it in this dark room.
	gui.LightInfluence = 0.3
	gui.MaxDistance = 60
	gui.Parent = part
	local board = PipeBoard.build(gui)
	walls[part] = { gui = gui, board = board }
	if #cells > 0 then
		board.set(cells)
	end
end

local function removeWall(part: Instance)
	local wall = walls[part]
	if wall then
		walls[part] = nil
		wall.board.destroy()
		wall.gui:Destroy()
	end
end

local function create()
	screen = Interface.createScreen("Pipes", 5)
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Enabled = false
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BackgroundColor3 = Theme.Black
	shade.BackgroundTransparency = 0.35
	shade.BorderSizePixel = 0
	-- Stops taps from reaching what is behind.
	shade.Active = true
	shade.Parent = screen
	window = Instance.new("Frame")
	window.Name = "Window"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.49)
	window.BackgroundTransparency = 1
	window.Parent = screen
	close = PipeBoard.build(window, press)
	hint = Interface.createText("Hint", 28, Theme.Bone, window)
	hint.TextXAlignment = Enum.TextXAlignment.Center
	leaveButton = Interface.createButton("LeaveButton", UDim2.new(), 24, window, leave)
	leaveButton.button.AnchorPoint = Vector2.new(0.5, 0)
	-- Lets the mouse go while it is open, even in first person.
	leaveButton.button.Modal = true
	leaveButton.setText("Step back")
end

local function bindKeys()
	local context = Instance.new("InputContext")
	context.Name = "Pipes"
	context.Priority = 2200
	local action = Instance.new("InputAction")
	action.Name = "Close"
	action.Type = Enum.InputActionType.Bool
	for _, key in { Enum.KeyCode.E, Enum.KeyCode.ButtonB } do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
	end
	action.Parent = context
	action.Pressed:Connect(leave)
	context.Parent = ReplicatedStorage
end

function PipePuzzleController.Start()
	event = ReplicatedStorage:WaitForChild("PipeEvent") :: RemoteEvent
	create()
	bindKeys()
	for _, part in CollectionService:GetTagged(TAG) do
		addWall(part)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(addWall)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(removeWall)
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layOut)
	Interface.onPreferredInputChanged(function()
		showHint()
		focus()
	end)

	event.OnClientEvent:Connect(function(action: string, value: any, turn: any)
		if action == "State" then
			cells, isSolved = value.cells, value.isSolved
			close.set(cells)
			for _, wall in walls do
				wall.board.set(cells)
			end
			focus()
		elseif action == "Turned" and cells[value] then
			if cells[value].turn ~= turn then
				-- Somebody else is working on it.
				if not isOpen then
					for wall in walls do
						HotelSounds.play("PipeTurn", wall)
					end
				end
				turnAll(value, turn)
				local _, isThrough = PipeRules.trace(cells)
				isSolved = isThrough
			end
		elseif action == "Rattle" and cells[value] then
			close.rattle(value)
			for part, wall in walls do
				wall.board.rattle(value)
				HotelSounds.play("PipeRattle", if isOpen then SoundService else part)
			end
		elseif action == "Open" then
			setOpen(true)
			-- Something else was open, so nobody is at the panel after all.
			if not isOpen then
				event:FireServer("Leave")
			end
		elseif action == "Close" then
			setOpen(false)
		end
	end)
	event:FireServer("Ready")
	-- Long before anyone gets there, or the panel is black at first.
	task.spawn(function()
		while not HotelController.isInside() do
			task.wait(1)
		end
		local pictures = {}
		for _, id in Config.Pictures do
			table.insert(pictures, `rbxassetid://{id}`)
		end
		ContentProvider:PreloadAsync(pictures)
	end)
	LobbyController.onChanged(function(snapshot)
		if snapshot.phase ~= "InRun" then
			setOpen(false)
		end
	end)
end

-- For the automatic tests.
function PipePuzzleController.getState(): { isOpen: boolean, cells: { PipeRules.Cell }, press: (index: number) -> () }
	return { isOpen = isOpen, cells = cells, press = press }
end

return PipePuzzleController
