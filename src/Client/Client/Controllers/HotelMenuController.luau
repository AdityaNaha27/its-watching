--!strict
-- The small menu in the hotel: turn the head movement or the flashing off, and
-- end the shift.
-- Also shows the controls for a few seconds on arrival.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Arrival = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Arrival
local SessionTypes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SessionTypes"))
local Flashing = require(script.Parent.Parent:WaitForChild("Flashing"))
local Interface = require(script.Parent.Parent:WaitForChild("Interface"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))

local WINDOW = "HotelMenu"
local HINT_SECONDS = 9
local CONFIRM_SECONDS = 4

local HotelMenuController = {}

local screen: ScreenGui
local openButton: Interface.PaperButton
local window: Frame
local bobButton: Interface.PaperButton
local flashButton: Interface.PaperButton
local endButton: Interface.PaperButton
local closeButton: Interface.PaperButton
local hint: TextLabel
local isOpen = false
local isHost = false
local confirmUntil = 0
local hasSeenHint = false

local function draw()
	bobButton.setText(if MovementController.isHeadMovementOn() then "Head movement: ON" else "Head movement: OFF")
	flashButton.setText(Flashing.describe())
	endButton.setVisible(isHost)
	endButton.setText(if os.clock() < confirmUntil then "Sure? Ends it for all" else "End the shift")
end

local function setOpen(open: boolean)
	-- One window at a time.
	if isOpen == open or (open and Interface.hasActiveWindow()) then
		return
	end
	isOpen = open
	confirmUntil = 0
	window.Visible = open
	draw()
	MovementController.setControls(not open)
	Interface.setActiveWindow(if open then WINDOW else nil)
	if open then
		Interface.focusForGamepad({ bobButton, flashButton, endButton, closeButton }, WINDOW)
	end
end

-- In first person the mouse is held, so the button is only of use to a finger.
local function refreshOpenButton()
	openButton.setVisible(UserInputService.PreferredInput == Enum.PreferredInput.Touch)
end

local function describeControls(): string
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Touch then
		return "RUN and CROUCH to move, LIGHT for your flashlight"
	elseif input == Enum.PreferredInput.Gamepad then
		return "LT to run. B to crouch. Y for your flashlight. D-pad down for the journal, up for the menu"
	end
	return "Shift to run. C to crouch. F for your flashlight. J for the journal. P for the menu"
end

local function showHint()
	if hasSeenHint then
		return
	end
	hasSeenHint = true
	-- Once the lift can be seen.
	task.wait(Arrival.DarkSeconds)
	hint.Text = describeControls()
	-- Clear of the buttons under a phone player's thumbs.
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		hint.Position = UDim2.fromScale(0.5, 0.3)
	end
	hint.Visible = true
	TweenService:Create(hint, TweenInfo.new(1.5), { TextTransparency = 0 }):Play()
	task.wait(HINT_SECONDS)
	local fade = TweenService:Create(hint, TweenInfo.new(2), { TextTransparency = 1 })
	fade:Play()
	fade.Completed:Wait()
	hint.Visible = false
end

local function create()
	screen = Interface.createScreen("HotelMenu", 3)
	screen.Enabled = false

	local corner = Instance.new("Frame")
	corner.Name = "Corner"
	corner.BackgroundTransparency = 1
	corner.AnchorPoint = Vector2.new(1, 0)
	corner.Position = UDim2.new(1, -18, 0, 14)
	corner.Size = UDim2.fromOffset(110, 48)
	Interface.scaleWithScreen(corner, Theme.WindowMinScale)
	corner.Parent = screen
	openButton = Interface.createButton("OpenButton", UDim2.fromScale(1, 1), 20, corner, function()
		setOpen(not isOpen)
	end)
	openButton.button.Selectable = false
	openButton.setText("MENU")

	hint = Interface.createText("Hint", 24, Theme.Bone, screen)
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 0.86, 0)
	-- Two lines rather than running off a narrow screen.
	hint.Size = UDim2.fromOffset(720, 72)
	hint.TextWrapped = true
	hint.TextXAlignment = Enum.TextXAlignment.Center
	hint.TextTransparency = 1
	hint.TextStrokeTransparency = 1
	hint.Visible = false
	Interface.scaleWithScreen(hint, Theme.WindowMinScale)

	window = Instance.new("Frame")
	window.Name = "Window"
	window.AnchorPoint = Vector2.new(0.5, 0.5)
	window.Position = UDim2.fromScale(0.5, 0.5)
	window.Size = UDim2.fromOffset(420, 386)
	window.Visible = false
	Interface.applyPaper(window, 70)
	Interface.scaleWithScreen(window, Theme.WindowMinScale)
	window.Parent = screen
	local title = Interface.createText("Title", 30, Theme.Ink, window)
	title.Position = UDim2.fromOffset(28, 22)
	title.Size = UDim2.new(1, -56, 0, 36)
	title.Text = "Night shift"

	local size = UDim2.fromOffset(364, 62)
	bobButton = Interface.createButton("BobButton", size, 24, window, function()
		MovementController.setHeadMovement(not MovementController.isHeadMovementOn())
		draw()
	end)
	bobButton.button.Position = UDim2.fromOffset(28, 74)
	-- Lets the mouse go while the window is open, even in first person.
	bobButton.button.Modal = true
	flashButton = Interface.createButton("FlashButton", size, 24, window, function()
		Flashing.set(not Flashing.isReduced())
	end)
	flashButton.button.Position = UDim2.fromOffset(28, 148)
	endButton = Interface.createButton("EndButton", size, 24, window, function()
		if os.clock() < confirmUntil then
			setOpen(false)
			LobbyController.cancelRun()
			return
		end
		confirmUntil = os.clock() + CONFIRM_SECONDS
		draw()
		task.delay(CONFIRM_SECONDS + 0.1, draw)
	end)
	endButton.button.Position = UDim2.fromOffset(28, 222)
	closeButton = Interface.createButton("CloseButton", size, 24, window, function()
		setOpen(false)
	end)
	closeButton.button.Position = UDim2.fromOffset(28, 296)
	closeButton.setText("Back to work")
end

local function bindKeys()
	local context = Instance.new("InputContext")
	context.Name = "HotelMenu"
	context.Priority = 2100
	local action = Instance.new("InputAction")
	action.Name = "Menu"
	action.Type = Enum.InputActionType.Bool
	for _, key in { Enum.KeyCode.P, Enum.KeyCode.DPadUp } do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
	end
	action.Parent = context
	action.Pressed:Connect(function()
		if screen.Enabled then
			setOpen(not isOpen)
		end
	end)
	context.Parent = ReplicatedStorage
end

-- For something that needs the whole screen.
function HotelMenuController.close()
	setOpen(false)
end

function HotelMenuController.Start()
	create()
	bindKeys()
	Flashing.onChanged(draw)
	refreshOpenButton()
	Interface.onPreferredInputChanged(refreshOpenButton)
	HotelController.onEntered(function()
		screen.Enabled = true
		draw()
		showHint()
	end)
	LobbyController.onChanged(function(snapshot: SessionTypes.Snapshot)
		local host = snapshot.members[1]
		isHost = host ~= nil and host.userId == Players.LocalPlayer.UserId
		if snapshot.phase ~= "InRun" then
			setOpen(false)
			screen.Enabled = false
		end
		draw()
	end)
end

return HotelMenuController
