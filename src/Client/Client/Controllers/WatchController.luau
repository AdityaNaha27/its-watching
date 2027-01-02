--!strict
-- Someone out of lives watches through a teammate's eyes, and can change whose.
-- LivesController starts and stops it. The server is told who is watched, so
-- that what surrounds them is sent here too.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Eyes = require(script.Parent.Parent:WaitForChild("Eyes"))
local Interface = require(script.Parent.Parent:WaitForChild("Interface"))
local LivesOffer = require(script.Parent.Parent:WaitForChild("LivesOffer"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local TouchControls = require(script.Parent.Parent:WaitForChild("TouchControls"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))

local WatchController = {}

local AFTER_CAMERA = Enum.RenderPriority.Camera.Value + 1
local EYE_ABOVE_HEAD = 0.15
-- Further than anybody walks in a frame, so they were moved.
local MOVED_AWAY = 9

local localPlayer = Players.LocalPlayer
local event: RemoteEvent
local screen: ScreenGui
local cover: Frame
local bar: Frame
local nameLabel: TextLabel
local noteLabel: TextLabel
local previousButton: Interface.PaperButton
local nextButton: Interface.PaperButton
local context: InputContext

local isOn = false
local target: Player? = nil
local eye: Vector3? = nil
local pitch, yaw = 0, 0
local hidden: { [Instance]: boolean } = {}

local function getRoot(player: Player): BasePart?
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Everyone in the team who still has lives, in the order they joined.
local function getLiving(): { Player }
	local living = {}
	local snapshot = LobbyController.getSnapshot()
	for _, member in if snapshot then snapshot.members else {} do
		local player = Players:GetPlayerByUserId(member.userId)
		if player and player ~= localPlayer and not player:GetAttribute("Out") then
			table.insert(living, player)
		end
	end
	return living
end

-- From behind their eyes, their own head would be in the way.
local function hideBody(player: Player?)
	local body = player and player.Character
	for thing in hidden do
		if not body or not thing:IsDescendantOf(body) then
			(thing :: any).LocalTransparencyModifier = 0
			hidden[thing] = nil
		end
	end
	if body then
		for _, thing in body:GetDescendants() do
			if thing:IsA("BasePart") or thing:IsA("Decal") then
				(thing :: any).LocalTransparencyModifier = 1
				hidden[thing] = true
			end
		end
	end
end

local function flashBlack()
	cover.BackgroundTransparency = 0
	TweenService:Create(cover, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
end

local function setTarget(player: Player?)
	if player == target then
		return
	end
	target = player
	Eyes.set(player)
	eye = nil
	flashBlack()
	if player then
		nameLabel.Text = `Watching {player.DisplayName}`
		event:FireServer("Watch", player)
	end
end

local function step(by: number)
	local living = getLiving()
	if #living > 0 then
		local index = if target then table.find(living, target) or 1 else 1
		setTarget(living[(index - 1 + by) % #living + 1])
	end
end

-- Where they look from. Inside a wardrobe that is the gap in its door.
local function getEyes(character: Model, root: BasePart): (Vector3, CFrame)
	local place = character:GetAttribute("Hiding")
	if type(place) == "string" then
		for _, model in CollectionService:GetTagged("HidingSpot") do
			local gap = model:GetAttribute("Eye")
			if model.Name == place and typeof(gap) == "CFrame" and model:IsDescendantOf(Workspace) then
				return gap.Position, gap.Rotation
			end
		end
	end
	local head = character:FindFirstChild("Head")
	local from = if head and head:IsA("BasePart") then head.Position else root.Position + Vector3.yAxis * 1.5
	return from + Vector3.yAxis * EYE_ABOVE_HEAD, root.CFrame.Rotation
end

local function turnTo(now: number, goal: number, part: number): number
	return now + ((goal - now + math.pi) % (2 * math.pi) - math.pi) * part
end

local function update(deltaTime: number)
	if not target or target:GetAttribute("Out") or target.Parent ~= Players then
		setTarget(getLiving()[1])
	end
	local living = #getLiving()
	previousButton.setVisible(living > 1)
	nextButton.setVisible(living > 1)
	hideBody(target)
	local watched = target
	local character = watched and watched.Character
	local root = if watched then getRoot(watched) else nil
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	if not character or not root then
		return
	end
	local at, facing = getEyes(character, root)
	local _, wantYaw = facing:ToOrientation()
	local wantPitch = math.rad((character:GetAttribute("LookPitch") :: number?) or 0)
	local before = eye
	if not before or (at - before).Magnitude > MOVED_AWAY then
		if before then
			flashBlack()
		end
		eye, yaw, pitch = at, wantYaw, wantPitch
	else
		eye = before:Lerp(at, 1 - math.exp(-14 * deltaTime))
		yaw = turnTo(yaw, wantYaw, 1 - math.exp(-11 * deltaTime))
		pitch += (wantPitch - pitch) * (1 - math.exp(-9 * deltaTime))
	end
	camera.CFrame = CFrame.new(eye :: Vector3) * CFrame.fromOrientation(pitch, yaw, 0)
end

local function describeKeys(): string
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Touch then
		return "If your team escapes, so do you."
	elseif input == Enum.PreferredInput.Gamepad then
		return "LB and RB to watch someone else. If your team escapes, so do you."
	end
	return "Q and E to watch someone else. If your team escapes, so do you."
end

function WatchController.start()
	if isOn then
		return
	end
	isOn = true
	target, eye = nil, nil
	-- The mouse is free again for the buttons.
	localPlayer.CameraMode = Enum.CameraMode.Classic
	TouchControls.setVisible(false)
	noteLabel.Text = describeKeys()
	screen.Enabled = true
	context.Enabled = true
	RunService:BindToRenderStep("Watch", AFTER_CAMERA, update)
end

function WatchController.stop()
	if not isOn then
		return
	end
	isOn = false
	RunService:UnbindFromRenderStep("Watch")
	hideBody(nil)
	target = nil
	Eyes.set(nil)
	screen.Enabled = false
	context.Enabled = false
end

function WatchController.isWatching(): boolean
	return isOn
end

function WatchController.getTarget(): Player?
	return target
end

function WatchController.hasSomeoneToWatch(): boolean
	return #getLiving() > 0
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
	action.Pressed:Connect(function()
		if not Interface.hasActiveWindow() then
			onPressed()
		end
	end)
end

function WatchController.Start()
	event = ReplicatedStorage:WaitForChild("LivesEvent") :: RemoteEvent
	screen = Interface.createScreen("Watch", 2)
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Enabled = false
	cover = Instance.new("Frame")
	cover.Name = "Cover"
	cover.BackgroundColor3 = Color3.new(0, 0, 0)
	cover.BackgroundTransparency = 1
	cover.BorderSizePixel = 0
	cover.Size = UDim2.fromScale(1, 1)
	cover.Parent = screen

	bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.BackgroundTransparency = 1
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -30)
	bar.Size = UDim2.fromOffset(860, 92)
	Interface.scaleWithScreen(bar, 0.6)
	bar.Parent = screen
	local function addText(name: string, size: number, y: number, color: Color3): TextLabel
		local label = Interface.createText(name, size, color, bar)
		label.Position = UDim2.new(0, 170, 0, y)
		label.Size = UDim2.new(1, -340, 0, size + 8)
		label.TextXAlignment = Enum.TextXAlignment.Center
		local edge = Instance.new("UIStroke")
		edge.Color = Theme.Black
		edge.Thickness = 2
		edge.Transparency = 0.1
		edge.Parent = label
		return label
	end
	nameLabel = addText("Who", 30, 4, Theme.Bone)
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	noteLabel = addText("Note", 20, 44, Theme.PaperWorn)
	noteLabel.TextWrapped = true
	noteLabel.Size = UDim2.new(1, -340, 0, 48)
	noteLabel.TextYAlignment = Enum.TextYAlignment.Top
	previousButton = Interface.createButton("Previous", UDim2.fromOffset(150, 60), 22, bar, function()
		step(-1)
	end)
	previousButton.setText("Previous")
	previousButton.button.Position = UDim2.fromOffset(0, 8)
	nextButton = Interface.createButton("Next", UDim2.fromOffset(150, 60), 22, bar, function()
		step(1)
	end)
	nextButton.setText("Next")
	nextButton.button.AnchorPoint = Vector2.new(1, 0)
	nextButton.button.Position = UDim2.new(1, 0, 0, 8)
	-- A controller uses its shoulder buttons.
	previousButton.button.Selectable, nextButton.button.Selectable = false, false
	local offer = LivesOffer.createButton(bar, function()
		return if Interface.isUsingGamepad() then "Y" else nil
	end)
	offer.button.AnchorPoint = Vector2.new(0.5, 1)
	offer.button.Position = UDim2.new(0.5, 0, 0, -12)
	offer.button.Selectable = false

	context = Instance.new("InputContext")
	context.Name = "Watch"
	context.Priority = 1900
	context.Enabled = false
	bind("Previous", { Enum.KeyCode.Q, Enum.KeyCode.Left, Enum.KeyCode.ButtonL1 }, function()
		step(-1)
	end)
	bind("Next", { Enum.KeyCode.E, Enum.KeyCode.Right, Enum.KeyCode.ButtonR1 }, function()
		step(1)
	end)
	bind("MoreLives", { Enum.KeyCode.ButtonY }, LivesOffer.press)
	context.Parent = ReplicatedStorage
end

return WatchController
