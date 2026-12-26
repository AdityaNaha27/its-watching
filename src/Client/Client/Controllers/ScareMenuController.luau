--!strict
-- The hidden test menu, for the developer only. The server decides who that
-- is, and ignores everyone else. Opens with K, or the TEST button on a phone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Interface = require(Client:WaitForChild("Interface"))
local Theme = require(Client:WaitForChild("Theme"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))

local WINDOW = "ScareMenu"

local ScareMenuController = {}

local event: RemoteEvent
local screen: ScreenGui
local cornerScreen: ScreenGui
local page: Frame
local title: TextLabel
local buttons: { Interface.PaperButton } = {}
local pauseButton: Interface.PaperButton
local closeButton: Interface.PaperButton
local isOpen = false
local isAllowed = false

local function layout()
	local view = Workspace.CurrentCamera.ViewportSize
	local unit = math.clamp(math.round(26 * math.min(view.X / Theme.DesignSize.X, view.Y / Theme.DesignSize.Y)), 13, 40)
	local row, gap = math.max(30, unit * 2.2), unit * 0.6
	local rows = math.ceil(#buttons / 2)
	local width = math.min(view.X * 0.94, unit * 42)
	page.Size = UDim2.fromOffset(width, unit * 3.4 + (rows + 1) * (row + gap) + unit)
	title.TextSize = math.round(unit * 1.3)
	title.Position = UDim2.fromOffset(unit * 1.4, unit * 0.8)
	title.Size = UDim2.new(1, -unit * 2.8, 0, unit * 1.8)
	local each = (width - unit * 2.8 - gap) / 2
	local all = table.clone(buttons)
	-- The last row, always side by side.
	if #all % 2 == 1 then
		table.insert(all, false :: any)
	end
	table.insert(all, pauseButton)
	table.insert(all, closeButton)
	for index, item in all do
		if item then
			local column, line = (index - 1) % 2, (index - 1) // 2
			item.button.Position = UDim2.fromOffset(unit * 1.4 + column * (each + gap), unit * 3.2 + line * (row + gap))
			item.button.Size = UDim2.fromOffset(each, row);
			(item.button:FindFirstChild("Label") :: TextLabel).TextSize = unit
		end
	end
end

local function setOpen(open: boolean)
	if isOpen == open or (open and (not HotelController.isInside() or Interface.hasActiveWindow())) then
		return
	end
	isOpen = open
	page.Visible = open
	MovementController.setControls(not open)
	Interface.setActiveWindow(if open then WINDOW else nil)
	if open then
		layout()
	end
end

local function fill(list: { { name: string, label: string } }, isPaused: boolean)
	if #buttons == 0 then
		for _, scare in list do
			local button = Interface.createButton(scare.name, UDim2.new(), 20, page, function()
				-- Closed first, so the scare is seen as a player would see it.
				setOpen(false)
				event:FireServer("Trigger", scare.name)
			end)
			button.setText(scare.label)
			table.insert(buttons, button)
		end
	end
	pauseButton.setText(if isPaused then "Random scares: OFF" else "Random scares: ON")
	setOpen(true)
end

local function ask()
	if isOpen then
		setOpen(false)
	elseif HotelController.isInside() and not Interface.hasActiveWindow() then
		event:FireServer("Open")
	end
end

local function create()
	screen = Interface.createScreen("ScareMenu", 6)
	screen.ScreenInsets = Enum.ScreenInsets.None
	page = Instance.new("Frame")
	page.Name = "Page"
	page.AnchorPoint = Vector2.new(0.5, 0.5)
	page.Position = UDim2.fromScale(0.5, 0.5)
	page.Visible = false
	page.Active = true
	Interface.applyPaper(page, 65)
	page.Parent = screen
	title = Interface.createText("Title", 30, Theme.Ink, page)
	title.Text = "Test a scare"
	pauseButton = Interface.createButton("PauseButton", UDim2.new(), 20, page, function()
		setOpen(false)
		event:FireServer("Pause")
	end)
	closeButton = Interface.createButton("CloseButton", UDim2.new(), 20, page, function()
		setOpen(false)
	end)
	closeButton.setText("Close")
	closeButton.button.Modal = true

	cornerScreen = Interface.createScreen("ScareMenuButton", 3)
	cornerScreen.Enabled = false
	local corner = Instance.new("Frame")
	corner.BackgroundTransparency = 1
	corner.AnchorPoint = Vector2.new(1, 0)
	-- To the left of the menu button.
	corner.Position = UDim2.new(1, -18, 0, 14)
	corner.Size = UDim2.fromOffset(220, 48)
	Interface.scaleWithScreen(corner, Theme.WindowMinScale)
	corner.Parent = cornerScreen
	local openButton = Interface.createButton("OpenButton", UDim2.fromOffset(90, 48), 20, corner, ask)
	openButton.button.Selectable = false
	openButton.setText("TEST")
end

function ScareMenuController.Start()
	event = ReplicatedStorage:WaitForChild("ScareTestEvent") :: RemoteEvent
	create()
	event.OnClientEvent:Connect(function(action: string, list: any, isPaused: boolean)
		if action == "List" then
			fill(list, isPaused)
		elseif action == "Allowed" then
			isAllowed = true
		end
	end)

	local context = Instance.new("InputContext")
	context.Name = "ScareMenu"
	context.Priority = 2300
	local action = Instance.new("InputAction")
	action.Name = "Toggle"
	action.Type = Enum.InputActionType.Bool
	local binding = Instance.new("InputBinding")
	binding.KeyCode = Enum.KeyCode.K
	binding.Parent = action
	action.Parent = context
	action.Pressed:Connect(ask)
	context.Parent = ReplicatedStorage

	local function refreshCorner()
		cornerScreen.Enabled = isAllowed
			and HotelController.isInside()
			and UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end
	Interface.onPreferredInputChanged(refreshCorner)
	HotelController.onEntered(function()
		event:FireServer("Ask")
		task.wait(1)
		refreshCorner()
	end)
	LobbyController.onChanged(function(snapshot)
		if snapshot.phase ~= "InRun" then
			setOpen(false)
			cornerScreen.Enabled = false
		end
	end)
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		if isOpen then
			layout()
		end
	end)
end

return ScareMenuController
