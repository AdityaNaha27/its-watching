--!strict
-- Draws every guard's flashlight, including this player's. Teammates hold
-- theirs in a raised hand, and their beams follow where they look.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Flashlight
local Eyes = require(script.Parent.Parent:WaitForChild("Eyes"))
local HotelSounds = require(script.Parent.Parent:WaitForChild("HotelSounds"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local AFTER_VIEW = Enum.RenderPriority.Camera.Value + 2
-- Where this player holds it, compared with their eyes.
local OWN_HAND = Vector3.new(0.35, -0.4, -0.2)
-- The beam meets the middle of the view this far ahead, in studs.
local MEETS_AT = 9

type Torch = {
	character: Model,
	body: Part,
	lens: Part,
	lights: { SpotLight },
	isOn: boolean,
	pitch: number,
	aim: CFrame,
	-- 0 with the arm down, 1 with it raised.
	raised: number,
	arm: { any },
}

local FlashlightController = {}

local torches: { [Player]: Torch } = {}
local folder: Folder

local function createPart(name: string, size: Vector3, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.Color = color
	part.Material = material
	part.Transparency = 1
	part.Parent = folder
	return part
end

local function createLight(settings: { Angle: number, Range: number, Brightness: number }, shadows: boolean, parent: Instance)
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Color = Config.Color
	light.Angle = settings.Angle
	light.Range = settings.Range
	light.Brightness = settings.Brightness
	light.Shadows = shadows
	light.Enabled = false
	light.Parent = parent
	return light
end

local function remove(player: Player)
	local torch = torches[player]
	if torch then
		torches[player] = nil
		torch.body:Destroy()
		torch.lens:Destroy()
	end
end

local function add(player: Player, character: Model)
	remove(player)
	local root = character:WaitForChild("HumanoidRootPart", 20)
	character:WaitForChild("RightHand", 10)
	if not root or not root:IsA("BasePart") or player.Character ~= character then
		return
	end
	local body = createPart("Torch", Vector3.new(0.24, 0.24, 0.9), Color3.fromRGB(38, 38, 40), Enum.Material.Metal)
	local lens = createPart("Lens", Vector3.new(0.3, 0.3, 0.12), Config.Color, Enum.Material.Neon)
	local arm = {}
	for _, name in { "RightShoulder", "RightElbow", "RightWrist" } do
		local joint = character:FindFirstChild(name, true)
		if joint and (joint:IsA("AnimationConstraint") or joint:IsA("Motor6D")) then
			table.insert(arm, joint)
		end
	end
	torches[player] = {
		character = character,
		body = body,
		lens = lens,
		lights = { createLight(Config.Spill, false, lens), createLight(Config.Beam, true, lens) },
		isOn = false,
		pitch = 0,
		aim = root.CFrame,
		raised = 0,
		arm = arm,
	}
end

local function setOn(torch: Torch, on: boolean)
	torch.isOn = on
	for _, light in torch.lights do
		light.Enabled = on
	end
	HotelSounds.play(if on then "FlashlightOn" else "FlashlightOff", torch.body)
end

local function place(torch: Torch, at: CFrame)
	torch.body.CFrame = at
	torch.lens.CFrame = at * CFrame.new(0, 0, -0.5)
end

local function update(deltaTime: number)
	for player, torch in torches do
		local character = torch.character
		if not character:IsDescendantOf(Workspace) then
			remove(player)
			continue
		end
		local on = character:GetAttribute("Flashlight") == true
		if on ~= torch.isOn then
			setOn(torch, on)
		end
		-- Never seen by whoever looks along it.
		local isOwn = player == Eyes.get()
		local shown = if on and not isOwn then 0 else 1
		if torch.body.Transparency ~= shown then
			torch.body.Transparency, torch.lens.Transparency = shown, shown
		end
		if isOwn then
			if HotelController.isInside() then
				-- Trails slightly behind the eyes, like a real hand.
				local eyes = Workspace.CurrentCamera.CFrame
				local hand = eyes * OWN_HAND
				local aim = CFrame.lookAt(hand, eyes * Vector3.new(0, 0, -MEETS_AT), eyes.UpVector)
				torch.aim = torch.aim.Rotation:Lerp(aim.Rotation, 1 - math.exp(-Config.Follow * deltaTime))
				place(torch, CFrame.new(hand) * torch.aim)
			end
			continue
		end

		local pitch = character:GetAttribute("LookPitch")
		local goal = if type(pitch) == "number" then pitch else 0
		torch.pitch += (goal - torch.pitch) * (1 - math.exp(-12 * deltaTime))
		local hand, root = character:FindFirstChild("RightHand"), character:FindFirstChild("HumanoidRootPart")
		if hand and root and hand:IsA("BasePart") and root:IsA("BasePart") then
			local _, yaw = root.CFrame:ToOrientation()
			local aim = CFrame.fromOrientation(math.rad(torch.pitch), yaw, 0)
			place(torch, CFrame.new(hand.Position) * aim * CFrame.new(0, 0, -0.35))
		end
	end
end

-- Lifts a teammate's arm to point the flashlight, on top of their animation.
local function updateArms(deltaTime: number)
	for player, torch in torches do
		if player == Players.LocalPlayer then
			continue
		end
		torch.raised += ((if torch.isOn then 1 else 0) - torch.raised) * (1 - math.exp(-10 * deltaTime))
		if torch.raised < 0.01 then
			continue
		end
		local humanoid = torch.character:FindFirstChildOfClass("Humanoid")
		local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
		if animator and animator.EvaluationThrottled then
			continue
		end
		for index, joint in torch.arm do
			local pose = if index == 1 then CFrame.Angles(math.rad(80 + torch.pitch), 0, 0) else CFrame.identity
			joint.Transform = joint.Transform:Lerp(pose, torch.raised)
		end
	end
end

function FlashlightController.Start()
	folder = Instance.new("Folder")
	folder.Name = "Flashlights"
	folder.Parent = Workspace

	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			add(player, character)
		end)
		if player.Character then
			task.spawn(add, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(remove)

	RunService.PreSimulation:Connect(updateArms)
	RunService:BindToRenderStep("Flashlights", AFTER_VIEW, update)
end

return FlashlightController
