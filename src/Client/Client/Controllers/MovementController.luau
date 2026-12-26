--!strict
-- How this player moves: walking, running until out of breath, crouching, and
-- the gentle movement of the head.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig"))
local Interface = require(script.Parent.Parent:WaitForChild("Interface"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local Move, View, SoundConfig = Config.Movement, Config.View, Config.Sound
-- Kept by Roblox on this device while the player moves between servers.
local BOB_SETTING = "HeadMovement"
-- Seconds a tapped run survives standing still.
local TOUCH_RUN_GRACE = 1
local TOUCH_BUTTON_TRANSPARENCY = 0.35
local AFTER_CAMERA = Enum.RenderPriority.Camera.Value + 1

export type Stance = "Stand" | "Sprint" | "Crouch"

local MovementController = {}

local random = Random.new()
local stanceEvent: RemoteEvent
local context: InputContext
local sprintAction: InputAction
local touchScreen: ScreenGui

local character: Model? = nil
local humanoid: Humanoid? = nil
local root: BasePart? = nil
local standingHip = 2

local wantsCrouch = false
-- On a phone, one tap runs until the player stops or is out of breath, so the
-- thumb stays free for looking around.
local isTouchRunning = false
local touchRunEndsAt = 0
local isCrouched = false
-- 0 standing, 1 fully down.
local crouchAmount = 0
local stance: Stance = "Stand"
local breath = 1
local isWinded = false
local restedAt = 0
local bobAllowed = true
local bobPhase = 0
local bobStrength = 0
local nextBreathAt = 0

local function isHeadMovementOn(): boolean
	return bobAllowed and not GuiService.ReducedMotionEnabled
end

-- How much running is left, from 0 to 1, and whether the player is too out of
-- breath to run.
function MovementController.getEnergy(): (number, boolean)
	return breath, isWinded
end

function MovementController.isHeadMovementOn(): boolean
	return bobAllowed
end

function MovementController.setHeadMovement(on: boolean)
	bobAllowed = on
	TeleportService:SetTeleportSetting(BOB_SETTING, on)
end

-- Freezes this player's sprint and crouch keys, for example behind a window.
function MovementController.setControls(on: boolean)
	context.Enabled = on and HotelController.isInside()
end

function MovementController.toggleCrouch()
	wantsCrouch = not wantsCrouch
end

local function setStance(new: Stance)
	if stance ~= new then
		stance = new
		stanceEvent:FireServer(new)
	end
end

-- Whether there is room to stand up.
local function canStand(body: Model, rootPart: BasePart): boolean
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { body }
	params.RespectCanCollide = true
	local size = Vector3.new(1.4, 0.2, 1.2)
	local reach = Vector3.new(0, 2.4 + Move.CrouchDrop * crouchAmount, 0)
	return Workspace:Blockcast(CFrame.new(rootPart.Position), size, reach, params) == nil
end

local function updateBreath(isSprinting: boolean, deltaTime: number)
	if isSprinting then
		breath = math.max(breath - deltaTime / Move.SprintSeconds, 0)
		restedAt = os.clock() + Move.RestDelay
		if breath == 0 then
			isWinded = true
		end
	elseif os.clock() > restedAt then
		breath = math.min(breath + deltaTime / Move.RestSeconds, 1)
		if breath >= Move.CanRunAgainAt then
			isWinded = false
		end
	end

	-- Harder and faster the less there is.
	if root and breath < SoundConfig.BreathBelow and os.clock() > nextBreathAt then
		local strain = 1 - breath / SoundConfig.BreathBelow
		local sound = Instance.new("Sound")
		sound.SoundId = `rbxassetid://{SoundConfig.Breaths[random:NextInteger(1, #SoundConfig.Breaths)]}`
		sound.Volume = SoundConfig.BreathVolume * (0.35 + 0.65 * strain)
		sound.PlaybackSpeed = random:NextNumber(1.05, 1.2) + 0.25 * strain
		sound.Parent = root
		sound.Ended:Once(function()
			sound:Destroy()
		end)
		sound:Play()
		nextBreathAt = os.clock() + 1.9 - 0.95 * strain
	end
end

local function updateMovement(deltaTime: number)
	local body, human, rootPart = character, humanoid, root
	if not body or not human or not rootPart or human.Health <= 0 then
		return
	end

	if wantsCrouch then
		isCrouched = true
	elseif isCrouched and canStand(body, rootPart) then
		isCrouched = false
	end
	local step = deltaTime / Move.CrouchSeconds
	crouchAmount = math.clamp(crouchAmount + (if isCrouched then step else -step), 0, 1)
	local eased = crouchAmount * crouchAmount * (3 - 2 * crouchAmount)
	human.HipHeight = standingHip - Move.CrouchDrop * eased

	-- Only forwards, so backing away from something is never fast.
	local isMoving = human.MoveDirection.Magnitude > 0.1
	local isForwards = human.MoveDirection:Dot(rootPart.CFrame.LookVector) > 0.3
	if isMoving then
		touchRunEndsAt = os.clock() + TOUCH_RUN_GRACE
	end
	if isTouchRunning and (os.clock() > touchRunEndsAt or isCrouched or isWinded) then
		isTouchRunning = false
	end
	local wantsSprint = context.Enabled and (isTouchRunning or sprintAction:GetState() == true)
	local isSprinting = wantsSprint and isMoving and isForwards and not isCrouched and not isWinded
	updateBreath(isSprinting, deltaTime)
	setStance(if isCrouched then "Crouch" elseif isSprinting then "Sprint" else "Stand")

	local target = if isCrouched then Move.CrouchSpeed elseif isSprinting then Move.SprintSpeed else Move.WalkSpeed
	local rate = if target > human.WalkSpeed then Move.SpeedUp else Move.SlowDown
	human.WalkSpeed += (target - human.WalkSpeed) * (1 - math.exp(-rate * deltaTime))
end

local function updateView(deltaTime: number)
	local human, rootPart, camera = humanoid, root, Workspace.CurrentCamera
	if not human or not rootPart or not HotelController.isInside() then
		return
	end

	local goalFieldOfView = if stance == "Sprint" then View.SprintFieldOfView else View.FieldOfView
	camera.FieldOfView += (goalFieldOfView - camera.FieldOfView) * (1 - math.exp(-6 * deltaTime))

	local velocity = rootPart.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local stride = if stance == "Sprint"
		then View.SprintStride
		elseif stance == "Crouch" then View.CrouchStride
		else View.WalkStride
	bobPhase += speed / stride * math.pi * deltaTime
	local scale = if stance == "Sprint"
		then View.SprintBobScale
		elseif stance == "Crouch" then View.CrouchBobScale
		else 1
	local goal = if speed > 1 and isHeadMovementOn() then scale else 0
	bobStrength += (goal - bobStrength) * (1 - math.exp(-7 * deltaTime))
	-- Only on top of Roblox's own camera, which sets a fresh position each frame.
	if bobStrength > 0.01 and camera.CameraType == Enum.CameraType.Custom then
		-- Down on each step, and over to that side.
		local down = -math.abs(math.cos(bobPhase)) * View.BobHeight
		local across = math.sin(bobPhase) * View.BobWidth
		camera.CFrame *= CFrame.new(across * bobStrength, down * bobStrength, 0)
	end
end

local function onCharacter(body: Model)
	local human = body:FindFirstChildOfClass("Humanoid") :: Humanoid
	-- The body is still settling to its standard size.
	task.wait(0.3)
	character, humanoid = body, human
	root = body:FindFirstChild("HumanoidRootPart") :: BasePart
	standingHip = human.HipHeight
	wantsCrouch, isCrouched, crouchAmount = false, false, 0
	breath, isWinded, stance = 1, false, "Stand"
	MovementController.setControls(true)
end

local function bind(action: InputAction, keys: { Enum.KeyCode })
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
	end
end

local function createTouchButton(
	name: string,
	text: string,
	position: UDim2,
	onPressed: () -> ()
)
	local button = Interface.createButton(name, UDim2.fromOffset(120, 64), 22, touchScreen, function()
		if context.Enabled then
			onPressed()
		end
	end)
	-- Never steps into the controller highlight.
	button.button.Selectable = false
	button.button.AnchorPoint = Vector2.new(1, 1)
	button.button.Position = position
	-- Stays see-through; a tap would otherwise leave it solid.
	button.button.BackgroundTransparency = TOUCH_BUTTON_TRANSPARENCY
	button.button:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
		button.button.BackgroundTransparency = TOUCH_BUTTON_TRANSPARENCY
	end)
	button.setText(text)
end

local function refreshTouch()
	touchScreen.Enabled = HotelController.isInside() and UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

function MovementController.Start()
	stanceEvent = ReplicatedStorage:WaitForChild("StanceEvent") :: RemoteEvent
	bobAllowed = TeleportService:GetTeleportSetting(BOB_SETTING) ~= false

	touchScreen = Interface.createScreen("TouchControls", 2)
	touchScreen.Enabled = false
	createTouchButton("Sprint", "RUN", UDim2.new(1, -28, 1, -36), function()
		isTouchRunning = not isTouchRunning
		touchRunEndsAt = os.clock() + TOUCH_RUN_GRACE
	end)
	createTouchButton("Crouch", "CROUCH", UDim2.new(1, -164, 1, -36), MovementController.toggleCrouch)

	context = Instance.new("InputContext")
	context.Name = "Movement"
	context.Enabled = false
	context.Priority = 2000
	sprintAction = Instance.new("InputAction")
	sprintAction.Name = "Sprint"
	sprintAction.Type = Enum.InputActionType.Bool
	sprintAction.Parent = context
	bind(sprintAction, { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL2 })
	local crouchAction = Instance.new("InputAction")
	crouchAction.Name = "Crouch"
	crouchAction.Type = Enum.InputActionType.Bool
	crouchAction.Parent = context
	bind(crouchAction, { Enum.KeyCode.C, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonB })
	crouchAction.Pressed:Connect(MovementController.toggleCrouch)
	context.Parent = ReplicatedStorage

	HotelController.onCharacter(onCharacter)
	HotelController.onEntered(refreshTouch)
	Interface.onPreferredInputChanged(refreshTouch)
	RunService.PreSimulation:Connect(updateMovement)
	RunService:BindToRenderStep("HotelView", AFTER_CAMERA, updateView)
	RunService.Heartbeat:Connect(function()
		if not HotelController.isInside() and context.Enabled then
			context.Enabled = false
			character, humanoid, root = nil, nil, nil
			refreshTouch()
		end
	end)
end

return MovementController
