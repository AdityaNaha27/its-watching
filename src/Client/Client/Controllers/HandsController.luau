--!strict
-- What this player does with their hands: finds the thing they are looking at,
-- shows its prompt, uses it, and switches the flashlight.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig"))
local WomanTaking = require(script.Parent.Parent:WaitForChild("WomanTaking"))
local HidingPlace = require(script.Parent.Parent:WaitForChild("HidingPlace"))
local HotelSounds = require(script.Parent.Parent:WaitForChild("HotelSounds"))
local Interface = require(script.Parent.Parent:WaitForChild("Interface"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local TouchControls = require(script.Parent.Parent:WaitForChild("TouchControls"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))

local TAG = "Interactable"
-- Small things are hard to point at exactly.
local AIM_HELP = 0.35

local HandsController = {}

local localPlayer = Players.LocalPlayer
local interactionEvent: RemoteEvent
local flashlightEvent: RemoteEvent
local lookEvent: UnreliableRemoteEvent
local context: InputContext

local screen: ScreenGui
local dot: Frame
local prompt: TextLabel
local tapButton: Interface.PaperButton
local message: TextLabel
local messageCount = 0
local announcement: TextLabel
local waiting: { string } = {}
local isAnnouncing = false

local target: Instance? = nil
local shownText = ""
local flashlightAt = 0
local sentPitch = 0
local sentAt = 0

local function canAct(): boolean
	return HotelController.isInside() and not Interface.hasActiveWindow()
end

local function findOwner(part: Instance): Instance?
	local current: Instance? = part
	while current and current ~= Workspace do
		if current:HasTag(TAG) then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function findTarget(): Instance?
	local character = localPlayer.Character
	-- In her hands there is nothing to use, and no words over her face.
	if not character or not canAct() or character:GetAttribute("Caught") then
		return nil
	end
	-- From in there, the only thing within reach is the door.
	local hiding = HidingPlace.get()
	if hiding then
		return hiding
	end
	local params = RaycastParams.new()
	local ignored: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignored, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignored
	local from = Workspace.CurrentCamera.CFrame
	local reach = from.LookVector * Config.Interaction.Distance
	local hit = Workspace:Raycast(from.Position, reach, params)
	local owner = if hit then findOwner(hit.Instance) else nil
	if owner then
		return owner
	end
	local near = Workspace:Spherecast(from.Position, AIM_HELP, reach, params)
	return if near then findOwner(near.Instance) else nil
end

local function use()
	if target and canAct() then
		interactionEvent:FireServer(target)
	end
end

local function toggleFlashlight()
	local character = localPlayer.Character
	if not character or not canAct() or os.clock() - flashlightAt < Config.Flashlight.SwitchSeconds then
		return
	end
	flashlightAt = os.clock()
	flashlightEvent:FireServer(character:GetAttribute("Flashlight") ~= true)
end

local messageFade: Tween? = nil
local function say(text: string)
	messageCount += 1
	-- Or the last line, still fading, would take this one with it.
	if messageFade then
		messageFade:Cancel()
		messageFade = nil
	end
	local this = messageCount
	message.Text = text
	message.TextTransparency = 0
	task.delay(Config.Interaction.MessageSeconds, function()
		if messageCount == this then
			local fade = TweenService:Create(message, TweenInfo.new(0.8), { TextTransparency = 1 })
			messageFade = fade
			fade:Play()
		end
	end)
end

-- One after another, so two finds at once are both read.
local function announce(text: string)
	table.insert(waiting, text)
	if isAnnouncing then
		return
	end
	isAnnouncing = true
	while #waiting > 0 do
		-- Someone still arriving, or in a scene, sees it once that is over.
		while #waiting > 0 and (not HotelController.isInside() or localPlayer:GetAttribute("InScene")) do
			task.wait(0.2)
		end
		local nextText = table.remove(waiting, 1)
		if not nextText then
			break
		end
		announcement.Text = nextText
		HotelSounds.play("Found", SoundService)
		TweenService:Create(announcement, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
		task.wait(Config.Interaction.AnnounceSeconds)
		local fade = TweenService:Create(announcement, TweenInfo.new(0.8), { TextTransparency = 1 })
		fade:Play()
		fade.Completed:Wait()
	end
	isAnnouncing = false
end

local function drawPrompt()
	local isHiding = target ~= nil and target == HidingPlace.get()
	local character = localPlayer.Character
	-- Some things read differently with a battery in hand.
	local loaded = if target and character and character:GetAttribute("Carrying") then target:GetAttribute("CarryPrompt") else nil
	local word = if isHiding then (if WomanTaking.isOutside() then nil else "Get out") elseif target then loaded or target:GetAttribute("Prompt") else nil
	local input = UserInputService.PreferredInput
	local isTouch = input == Enum.PreferredInput.Touch
	local text = ""
	if type(word) == "string" then
		text = if isTouch then word elseif input == Enum.PreferredInput.Gamepad then `[X]  {word}` else `[E]  {word}`
	end
	if text == shownText then
		return
	end
	shownText = text
	-- The office monitors ask for their words lower down, off the screens.
	local isLow = isHiding or target ~= nil and target:GetAttribute("PromptLow") == true
	prompt.Position = UDim2.fromScale(0.5, if isLow then 0.9 else 0.56)
	tapButton.button.Position = UDim2.fromScale(0.5, if isLow then 0.82 else 0.55)
	dot.Visible = text ~= "" and not isHiding
	prompt.Text = if isTouch then "" else text
	tapButton.setVisible(isTouch and text ~= "")
	tapButton.setText(string.upper(text))
	-- Longer words need a wider button.
	tapButton.button.Size = UDim2.fromOffset(math.max(150, 12 * #text + 30), 56)
	-- Clear of the buttons under a phone player's thumb.
	message.Position = UDim2.fromScale(0.5, if isTouch then 0.38 else 0.7)
end

-- Tells the others where the beam points.
local function shareLook()
	local now = os.clock()
	if now - sentAt < Config.Flashlight.LookSendSeconds then
		return
	end
	local pitch = math.deg(math.asin(math.clamp(Workspace.CurrentCamera.CFrame.LookVector.Y, -1, 1)))
	if math.abs(pitch - sentPitch) > 1.5 then
		sentAt, sentPitch = now, pitch
		lookEvent:FireServer(pitch)
	end
end

local function create()
	screen = Interface.createScreen("Hands", 2)
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Enabled = false

	dot = Instance.new("Frame")
	dot.Name = "Dot"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(5, 5)
	dot.BackgroundColor3 = Theme.Bone
	dot.BorderSizePixel = 0
	dot.Visible = false
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = dot
	dot.Parent = screen

	local function createLine(name: string, height: number): TextLabel
		local label = Interface.createText(name, 26, Theme.Bone, screen)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, height)
		label.Size = UDim2.fromOffset(900, 36)
		label.TextXAlignment = Enum.TextXAlignment.Center
		-- Readable against a bright wall.
		local edge = Instance.new("UIStroke")
		edge.Color = Theme.Black
		edge.Thickness = 2
		edge.Transparency = 0.1
		edge.Parent = label
		Interface.scaleWithScreen(label, Theme.WindowMinScale)
		return label
	end
	prompt = createLine("Prompt", 0.56)
	message = createLine("Message", 0.7)
	announcement = createLine("Announcement", 0.17)
	announcement.TextSize = 32
	-- Long news takes two lines instead of running off the screen.
	announcement.TextWrapped = true
	announcement.Size = UDim2.fromOffset(900, 80)
	for _, label in { message, announcement } do
		local edge = label:FindFirstChildOfClass("UIStroke") :: UIStroke
		label:GetPropertyChangedSignal("TextTransparency"):Connect(function()
			edge.Transparency = 0.1 + 0.9 * label.TextTransparency
		end)
		label.TextTransparency = 1
	end

	tapButton = Interface.createButton("UseButton", UDim2.fromOffset(150, 56), 22, screen, use, true)
	tapButton.button.AnchorPoint = Vector2.new(0.5, 0)
	tapButton.button.Position = UDim2.fromScale(0.5, 0.55)
	tapButton.button.Selectable = false
	tapButton.setVisible(false)

	TouchControls.addButton("Flashlight", "LIGHT", 0, 1, toggleFlashlight)
end

local function bind(name: string, keys: { Enum.KeyCode }, onPressed: () -> ())
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
	end
	action.Parent = context
	action.Pressed:Connect(onPressed)
end

function HandsController.Start()
	interactionEvent = ReplicatedStorage:WaitForChild("InteractionEvent") :: RemoteEvent
	flashlightEvent = ReplicatedStorage:WaitForChild("FlashlightEvent") :: RemoteEvent
	lookEvent = ReplicatedStorage:WaitForChild("LookEvent") :: UnreliableRemoteEvent

	create()
	context = Instance.new("InputContext")
	context.Name = "Hands"
	context.Priority = 2000
	bind("Use", { Enum.KeyCode.E, Enum.KeyCode.ButtonX }, use)
	bind("Flashlight", { Enum.KeyCode.F, Enum.KeyCode.ButtonY }, toggleFlashlight)
	context.Parent = ReplicatedStorage

	interactionEvent.OnClientEvent:Connect(function(action: string, value: string, at: BasePart?)
		if action == "Say" then
			say(value)
		elseif action == "Announce" then
			announce(value)
		elseif action == "Sound" and at then
			HotelSounds.play(value, at)
		end
	end)

	-- A run that has ended takes its news with it.
	LobbyController.onChanged(function(snapshot)
		if snapshot.phase == "Lobby" then
			table.clear(waiting)
			announcement.TextTransparency = 1
		end
	end)

	RunService.RenderStepped:Connect(function()
		local isInside = HotelController.isInside()
		-- Nothing can be used while a scene holds the view.
		screen.Enabled = isInside and not Players.LocalPlayer:GetAttribute("InScene")
		if not isInside then
			target = nil
			message.TextTransparency = 1
			return
		end
		target = findTarget()
		drawPrompt()
		shareLook()
	end)
end

return HandsController
