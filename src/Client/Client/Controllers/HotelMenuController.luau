--!strict
-- The small menu in the hotel: turn the head movement or the flashing off, end
-- the shift, and send the team a jumpscare or refuse to get any.
-- Also shows the controls for a few seconds on arrival.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

local Arrival = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Arrival
local ShopConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopConfig"))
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
local BUTTON = Vector2.new(364, 62)
-- On each player who does not want jumpscares from teammates.
local NO_SCARES = "NoSentScares"

local HotelMenuController = {}

local screen: ScreenGui
local openButton: Interface.PaperButton
local window: Frame
local bobButton: Interface.PaperButton
local flashButton: Interface.PaperButton
local scaresButton: Interface.PaperButton
local sendButton: Interface.PaperButton
local endButton: Interface.PaperButton
local closeButton: Interface.PaperButton
local hint: TextLabel
local isOpen = false
local isHost = false
local confirmUntil = 0
local hasSeenHint = false
local scareEvent: RemoteEvent
local price: number = ShopConfig.Jumpscare.Price
local hasPrice = false

-- How many teammates a jumpscare would reach.
local function countTargets(): number
	local count = 0
	local snapshot = LobbyController.getSnapshot()
	for _, member in if snapshot then snapshot.members else {} do
		local player = Players:GetPlayerByUserId(member.userId)
		if player and player ~= Players.LocalPlayer and not player:GetAttribute(NO_SCARES) and not player:GetAttribute("Out") then
			count += 1
		end
	end
	return count
end

local function isAlone(): boolean
	local snapshot = LobbyController.getSnapshot()
	return not snapshot or #snapshot.members < 2
end

local function drawSend()
	local isForSale = scareEvent:GetAttribute("Open") == true and not isAlone()
	sendButton.setVisible(isForSale)
	if not isForSale then
		return
	end
	local count = countTargets()
	local wait = math.ceil(((scareEvent:GetAttribute("ReadyAt") :: number?) or 0) - Workspace:GetServerTimeNow())
	local hasSaved = ((Players.LocalPlayer:GetAttribute("SavedJumpscare") :: number?) or 0) > 0
	local isReady = count > 0 and wait <= 0 and not scareEvent:GetAttribute("OnItsWay")
	sendButton.setEnabled(isReady)
	sendButton.setText("Jumpscare everyone")
	sendButton.setNote(
		if count == 0
			then "Nobody here wants one"
			elseif wait > 0 then `Again in {wait} seconds`
			elseif not isReady then "Not right now"
			else `{if hasSaved then "Already paid for" else `{price} Robux`}, scares {if count == 1 then "1 person" else `{count} people`}`
	)
end

-- In two columns, so that it fits on a phone.
local function layout()
	local shown = {}
	for _, item in { bobButton, flashButton, scaresButton, sendButton, endButton, closeButton } do
		if item.button.Visible then
			table.insert(shown, item)
		end
	end
	local columns = if #shown > 4 then 2 else 1
	for index, item in shown do
		local column, row = (index - 1) % columns, (index - 1) // columns
		item.button.Position = UDim2.fromOffset(28 + column * (BUTTON.X + 20), 74 + row * 74)
	end
	window.Size = UDim2.fromOffset(56 + columns * BUTTON.X + (columns - 1) * 20, 90 + math.ceil(#shown / columns) * 74)
end

-- The real price, which can differ from one place to another.
local function findPrice()
	if hasPrice or ShopConfig.Jumpscare.Id == 0 then
		return
	end
	local worked, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(ShopConfig.Jumpscare.Id, Enum.InfoType.Product)
	end)
	if worked and type(info) == "table" and type(info.PriceInRobux) == "number" then
		price, hasPrice = info.PriceInRobux, true
	end
end

local function draw()
	bobButton.setText(if MovementController.isHeadMovementOn() then "Head movement: ON" else "Head movement: OFF")
	flashButton.setText(Flashing.describe())
	scaresButton.setText(if Players.LocalPlayer:GetAttribute(NO_SCARES) then "Scares from team: OFF" else "Scares from team: ON")
	scaresButton.setVisible(scareEvent:GetAttribute("Open") == true and not isAlone())
	drawSend()
	endButton.setVisible(isHost)
	endButton.setText(if os.clock() < confirmUntil then "Sure? Ends it for all" else "End the shift")
	layout()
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
		Interface.focusForGamepad({ bobButton, flashButton, scaresButton, sendButton, endButton, closeButton }, WINDOW)
		task.spawn(findPrice)
		task.spawn(function()
			while isOpen do
				draw()
				task.wait(0.5)
			end
		end)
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

	local size = UDim2.fromOffset(BUTTON.X, BUTTON.Y)
	bobButton = Interface.createButton("BobButton", size, 24, window, function()
		MovementController.setHeadMovement(not MovementController.isHeadMovementOn())
		draw()
	end)
	-- Lets the mouse go while the window is open, even in first person.
	bobButton.button.Modal = true
	flashButton = Interface.createButton("FlashButton", size, 24, window, function()
		Flashing.set(not Flashing.isReduced())
	end)
	scaresButton = Interface.createButton("ScaresButton", size, 24, window, function()
		scareEvent:FireServer("Off", not Players.LocalPlayer:GetAttribute(NO_SCARES))
	end)
	sendButton = Interface.createButton("SendButton", size, 24, window, function()
		setOpen(false)
		scareEvent:FireServer("Send")
	end)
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
	closeButton = Interface.createButton("CloseButton", size, 24, window, function()
		setOpen(false)
	end)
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
	scareEvent = ReplicatedStorage:WaitForChild("SentScareEvent") :: RemoteEvent
	create()
	Players.LocalPlayer:GetAttributeChangedSignal(NO_SCARES):Connect(draw)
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
