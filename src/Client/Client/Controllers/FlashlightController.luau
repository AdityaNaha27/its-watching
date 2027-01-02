--!strict
-- Draws every guard's flashlight, including this player's. Teammates hold
-- theirs in a raised hand, and their beams follow where they look.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Flashlight
local Eyes = require(script.Parent.Parent:WaitForChild("Eyes"))
local Flashing = require(script.Parent.Parent:WaitForChild("Flashing"))
local HotelSounds = require(script.Parent.Parent:WaitForChild("HotelSounds"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))

local AFTER_VIEW = Enum.RenderPriority.Camera.Value + 2
-- Where this player holds it, compared with their eyes.
local OWN_HAND = Vector3.new(0.35, -0.4, -0.2)
-- Where a teammate's fist closes round it, and where its glass is.
local IN_HAND = CFrame.new(0, -0.12, -0.42)
local GLASS = CFrame.new(0, 0, -0.655) * CFrame.Angles(0, math.rad(90), 0)
-- The beam meets the middle of the view this far ahead, in studs.
local MEETS_AT = 9

type Torch = {
	character: Model,
	-- What teammates see: the flashlight itself, and its glass.
	body: BasePart,
	glass: Part,
	-- Unseen. The light comes from here.
	lens: Part,
	lights: { { light: SpotLight, brightness: number, isOwnOnly: boolean } },
	isOn: boolean,
	wasTaken: boolean,
	-- 0 for out, 1 for as bright as it gets.
	glow: number,
	-- How bright it may be, with what it points at so close or so far.
	level: number,
	-- When the contact slips next.
	slipsAt: number,
	strides: number,
	pitch: number,
	aim: CFrame,
	-- 0 with the arm down, 1 with it raised.
	raised: number,
	arm: { any },
}

local FlashlightController = {}

-- During a scare it does what the scare wants, and teammates' are not seen.
local taken: boolean? = nil

-- `on` is whether this player's own is lit, or nil to give it back.
function FlashlightController.take(on: boolean?)
	taken = on
end

-- What a scare has made of it, or nil.
function FlashlightController.getTaken(): boolean?
	return taken
end

local random = Random.new()

local torches: { [Player]: Torch } = {}
local folder: Folder
local master: BasePart
-- How its model has to be turned to point ahead.
local home: CFrame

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

local function createLight(settings: any, parent: Instance)
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Color = settings.Color
	light.Angle = settings.Angle
	light.Range = settings.Range
	light.Brightness = 0
	light.Shadows = settings.Shadows == true
	light.Enabled = false
	light.Parent = parent
	return { light = light, brightness = settings.Brightness, isOwnOnly = settings.OwnOnly == true }
end

local function remove(player: Player)
	local torch = torches[player]
	if torch then
		torches[player] = nil
		torch.body:Destroy()
		torch.glass:Destroy()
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
	local body = master:Clone()
	body.Name = "Torch"
	body.Transparency = 1
	body.Parent = folder
	local glass = createPart("Glass", Vector3.new(0.02, 0.33, 0.33), Config.Color, Enum.Material.Neon)
	glass.Shape = Enum.PartType.Cylinder
	local lens = createPart("Lens", Vector3.one * 0.1, Config.Color, Enum.Material.SmoothPlastic)
	local arm = {}
	for _, name in { "RightShoulder", "RightElbow", "RightWrist" } do
		local joint = character:FindFirstChild(name, true)
		if joint and (joint:IsA("AnimationConstraint") or joint:IsA("Motor6D")) then
			table.insert(arm, joint)
		end
	end
	local lights = {}
	for _, settings in Config.Lights do
		table.insert(lights, createLight(settings, lens))
	end
	torches[player] = {
		character = character,
		body = body,
		glass = glass,
		lens = lens,
		lights = lights,
		isOn = false,
		wasTaken = false,
		glow = 0,
		level = 1,
		slipsAt = 0,
		strides = 0,
		pitch = 0,
		aim = root.CFrame,
		raised = 0,
		arm = arm,
	}
end

local function setOn(torch: Torch, on: boolean, isSilent: boolean)
	torch.isOn = on
	torch.slipsAt = os.clock() + random:NextNumber(Config.SlipEvery.Min, Config.SlipEvery.Max)
	if not isSilent then
		HotelSounds.play(if on then "FlashlightOn" else "FlashlightOff", torch.body)
	end
end

local function place(torch: Torch, at: CFrame, isOwn: boolean)
	torch.body.CFrame = at * home
	torch.glass.CFrame = at * GLASS
	torch.lens.CFrame = at * CFrame.new(0, 0, if isOwn then -0.5 else -0.7)
end

-- How bright the bulb is at this moment.
local function burn(torch: Torch, isOwn: boolean, deltaTime: number)
	local seconds = if torch.isOn then Config.WarmSeconds else Config.CoolSeconds
	torch.glow = math.clamp(torch.glow + (if torch.isOn then 1 else -1) * deltaTime / seconds, 0, 1)
	if torch.glow == 0 then
		for _, entry in torch.lights do
			entry.light.Enabled = false
		end
		return
	end
	local now = os.clock()
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { torch.character, folder }
	local hit = Workspace:Raycast(torch.lens.Position, torch.lens.CFrame.LookVector * Config.FullFrom, params)
	local near = if hit then hit.Distance / Config.FullFrom else 1
	local wanted = Config.NearLevel + (1 - Config.NearLevel) * near
	torch.level += (wanted - torch.level) * (1 - math.exp(-9 * deltaTime))

	local steady = 1 + Config.Waver * (math.noise(now * 3.1, torch.slipsAt) + 0.6 * math.noise(now * 11, torch.slipsAt, 4))
	if Flashing.isReduced() then
		steady = 1
	elseif now > torch.slipsAt then
		steady *= Config.SlipLevel
		if now > torch.slipsAt + Config.SlipSeconds then
			torch.slipsAt = now + random:NextNumber(Config.SlipEvery.Min, Config.SlipEvery.Max)
		end
	end
	local brightness = torch.glow ^ 2 * torch.level * steady
	for _, entry in torch.lights do
		entry.light.Enabled = isOwn or not entry.isOwnOnly
		entry.light.Brightness = entry.brightness * brightness
	end
end

-- The small movements of the hand that holds it.
local function getSway(torch: Torch, deltaTime: number): CFrame
	if not MovementController.isHeadMovementOn() then
		return CFrame.identity
	end
	local now = os.clock()
	local root = torch.character:FindFirstChild("HumanoidRootPart")
	local speed = if root and root:IsA("BasePart") then (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude else 0
	torch.strides += speed * deltaTime * 0.62
	local swing = math.min(speed / 8.5, 1.7) * Config.Swing
	local side = Config.Unsteady * math.noise(now * 0.6, 1.5) * 2 + swing * math.sin(torch.strides)
	local up = Config.Unsteady * math.noise(now * 0.7, 8.5) * 2 + swing * 0.6 * math.sin(torch.strides * 2 + 0.6)
	return CFrame.Angles(math.rad(up), math.rad(side), 0)
end

local function update(deltaTime: number)
	for player, torch in torches do
		local character = torch.character
		if not character:IsDescendantOf(Workspace) then
			remove(player)
			continue
		end
		local on = character:GetAttribute("Flashlight") == true
		if taken ~= nil then
			on = taken and player == Eyes.get()
		end
		if on ~= torch.isOn then
			setOn(torch, on, taken ~= nil or torch.wasTaken)
		end
		torch.wasTaken = taken ~= nil
		-- Never seen by whoever looks along it.
		local isOwn = player == Eyes.get()
		local shown = if on and not isOwn then 0 else 1
		if torch.body.Transparency ~= shown then
			torch.body.Transparency, torch.glass.Transparency = shown, shown
		end
		if isOwn then
			if HotelController.isInside() then
				-- Trails slightly behind the eyes, like a real hand.
				local eyes = Workspace.CurrentCamera.CFrame
				local hand = eyes * OWN_HAND
				local aim = CFrame.lookAt(hand, eyes * Vector3.new(0, 0, -MEETS_AT), eyes.UpVector)
				torch.aim = torch.aim.Rotation:Lerp(aim.Rotation, 1 - math.exp(-Config.Follow * deltaTime))
				place(torch, CFrame.new(hand) * torch.aim * getSway(torch, deltaTime), true)
			end
			burn(torch, isOwn, deltaTime)
			continue
		end

		local pitch = character:GetAttribute("LookPitch")
		local goal = if type(pitch) == "number" then pitch else 0
		torch.pitch += (goal - torch.pitch) * (1 - math.exp(-12 * deltaTime))
		local hand, root = character:FindFirstChild("RightHand"), character:FindFirstChild("HumanoidRootPart")
		if hand and root and hand:IsA("BasePart") and root:IsA("BasePart") then
			local _, yaw = root.CFrame:ToOrientation()
			local aim = CFrame.fromOrientation(math.rad(torch.pitch), yaw, 0)
			place(torch, CFrame.new(hand.Position) * aim * IN_HAND, false)
		end
		burn(torch, isOwn, deltaTime)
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
	master = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Flashlight") :: BasePart
	home = master:GetAttribute("Home") :: CFrame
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
