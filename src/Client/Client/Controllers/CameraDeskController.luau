--!strict
-- Looking through the office cameras: this player's view moves in until all
-- six screens fill it, and back out when they leave. During the scene with the
-- Observer they are not offered a way out. Settings are under Monitors in
-- HotelConfig.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Monitors
local Interface = require(Client:WaitForChild("Interface"))
local Theme = require(Client:WaitForChild("Theme"))
local TouchControls = require(Client:WaitForChild("TouchControls"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))

local WINDOW = "Cameras"
-- The key that leaves also opens it, so it is let go first.
local RELEASE_SECONDS = 0.15
-- After everything else that moves the view, before the flashlight.
local AFTER_HEAD = Enum.RenderPriority.Camera.Value + 1

local CameraDeskController = {}

local localPlayer = Players.LocalPlayer
local event: RemoteEvent
local isOpen = false
-- They cannot leave before this moment, unless the scene lets them go.
local lockedUntil = 0
-- 0 is their own eyes, 1 is right in front of the screens.
local amount = 0
local middle: Vector3? = nil
local half = Vector2.zero

local screen: ScreenGui
local hint: TextLabel
local leaveButton: Interface.PaperButton

local function isLocked(): boolean
	return os.clock() < lockedUntil
end

local function measure()
	if middle then
		return
	end
	local monitors = Workspace:WaitForChild("Hotel"):WaitForChild("Office"):WaitForChild("Monitors")
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for index = 1, 6 do
		local part = monitors:WaitForChild(`Monitor{index}`) :: BasePart
		low = low:Min(part.Position - part.Size / 2)
		high = high:Max(part.Position + part.Size / 2)
	end
	-- The glass is on the side towards the room.
	middle = Vector3.new((low.X + high.X) / 2, (low.Y + high.Y) / 2, high.Z)
	half = Vector2.new((high.X - low.X) / 2, (high.Y - low.Y) / 2)
end

-- As close as it can be with all six still whole, on any shape of screen.
local function getView(camera: Camera, at: Vector3): CFrame
	local slope = math.tan(math.rad(camera.FieldOfView / 2))
	local shape = camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)
	local distance = math.max(half.Y / slope, half.X / (slope * shape)) * Config.ViewMargin
	return CFrame.lookAt(at + Vector3.new(0, 0, distance), at)
end

local function drawHint()
	local input = UserInputService.PreferredInput
	local canLeave = isOpen and not isLocked()
	local isTouch = input == Enum.PreferredInput.Touch
	screen.Enabled = canLeave
	hint.Visible = not isTouch
	hint.Text = if input == Enum.PreferredInput.Gamepad then "[B]  Leave the cameras" else "[E]  Leave the cameras"
	leaveButton.setVisible(isTouch)
end

function CameraDeskController.close()
	if not isOpen then
		return
	end
	isOpen = false
	lockedUntil = 0
	localPlayer:SetAttribute("InScene", nil)
	drawHint()
	event:FireServer("Leave")
	TouchControls.setVisible(HotelController.isInside() and UserInputService.PreferredInput == Enum.PreferredInput.Touch)
	task.delay(RELEASE_SECONDS, function()
		if not isOpen then
			MovementController.setControls(true)
			Interface.setActiveWindow(nil)
		end
	end)
end

local function leave()
	if not isLocked() then
		CameraDeskController.close()
	end
end

local function open(locked: boolean)
	if not isOpen then
		if not HotelController.isInside() or Interface.hasActiveWindow() then
			-- Something else is open, so they are not at the screens after all.
			event:FireServer("Leave")
			return
		end
		measure()
		isOpen = true
		MovementController.setControls(false)
		Interface.setActiveWindow(WINDOW)
		TouchControls.setVisible(false)
	end
	-- Never for good, even if something goes wrong.
	lockedUntil = if locked then os.clock() + Config.LongestLock else 0
	-- No news over the screens during the scene.
	localPlayer:SetAttribute("InScene", locked or nil)
	drawHint()
end

local function update(deltaTime: number)
	local at = middle
	if not at or (not isOpen and amount == 0) then
		return
	end
	local step = deltaTime / Config.ViewSeconds
	amount = math.clamp(amount + (if isOpen then step else -step), 0, 1)
	local camera = Workspace.CurrentCamera
	local own = camera.CFrame
	if isOpen and (own.Position - at).Magnitude > Config.ViewReach then
		-- They have been moved somewhere else.
		amount = 0
		CameraDeskController.close()
		return
	elseif not HotelController.isInside() then
		amount = 0
		return
	end
	local eased = amount * amount * (3 - 2 * amount)
	local view = getView(camera, at)
	local turned = if isOpen then own.Rotation:Lerp(view.Rotation, eased) else own.Rotation
	camera.CFrame = CFrame.new(own.Position:Lerp(view.Position, eased)) * turned
	if isOpen and screen.Enabled == isLocked() then
		drawHint()
	end
end

local function create()
	screen = Interface.createScreen("Cameras", 5)
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Enabled = false
	hint = Interface.createText("Hint", 24, Theme.Bone, screen)
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 1, -8)
	hint.Size = UDim2.fromOffset(600, 30)
	hint.TextXAlignment = Enum.TextXAlignment.Center
	local edge = Instance.new("UIStroke")
	edge.Color = Theme.Black
	edge.Thickness = 2
	edge.Parent = hint
	Interface.scaleWithScreen(hint, Theme.WindowMinScale)
	-- In the corner, beside the screens instead of over them.
	leaveButton = Interface.createButton("LeaveButton", UDim2.fromOffset(120, 64), 22, screen, leave)
	leaveButton.button.AnchorPoint = Vector2.new(1, 1)
	leaveButton.button.Position = UDim2.new(1, -28, 1, -36)
	leaveButton.button.Selectable = false
	leaveButton.setText("LEAVE")
end

local function bindKeys()
	local context = Instance.new("InputContext")
	context.Name = "Cameras"
	context.Priority = 2200
	local action = Instance.new("InputAction")
	action.Name = "Leave"
	action.Type = Enum.InputActionType.Bool
	for _, key in { Enum.KeyCode.E, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX } do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
	end
	action.Parent = context
	action.Pressed:Connect(leave)
	context.Parent = ReplicatedStorage
end

function CameraDeskController.Start()
	event = ReplicatedStorage:WaitForChild("CameraDeskEvent") :: RemoteEvent
	create()
	bindKeys()
	Interface.onPreferredInputChanged(drawHint)
	RunService:BindToRenderStep("CameraDesk", AFTER_HEAD, update)
	event.OnClientEvent:Connect(function(action: string, locked: boolean)
		if action == "Open" then
			open(locked)
		end
	end)
	localPlayer.CharacterRemoving:Connect(CameraDeskController.close)
	LobbyController.onChanged(function(snapshot)
		if snapshot.phase ~= "InRun" then
			CameraDeskController.close()
		end
	end)
end

-- For the automatic tests.
function CameraDeskController.getState(): { isOpen: boolean, isLocked: boolean, amount: number, leave: () -> () }
	return { isOpen = isOpen, isLocked = isLocked(), amount = amount, leave = leave }
end

return CameraDeskController
