--!strict
-- What everyone sees and hears of each guard: footsteps that match the floor,
-- and a crouched body. Runs for every player in the hotel, including this one.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig"))

local HotelSounds = require(script.Parent.Parent:WaitForChild("HotelSounds"))

local SoundConfig, View = Config.Sound, Config.View

local SURFACES: { [Enum.Material]: string } = {
	[Enum.Material.Carpet] = "Carpet",
	[Enum.Material.Fabric] = "Carpet",
	[Enum.Material.Wood] = "Wood",
	[Enum.Material.WoodPlanks] = "Wood",
	[Enum.Material.Metal] = "Metal",
	[Enum.Material.DiamondPlate] = "Metal",
	[Enum.Material.CorrodedMetal] = "Metal",
}
-- How each joint turns when fully crouched, in degrees.
local CROUCH: { [string]: number } = {
	LeftHip = 62,
	RightHip = 74,
	LeftKnee = -112,
	RightKnee = -124,
	LeftAnkle = 44,
	RightAnkle = 44,
	Waist = -20,
	Neck = 14,
}

type Joint = {
	joint: any,
	offset: number,
	applied: CFrame?,
}

type Guard = {
	character: Model,
	root: BasePart,
	animator: Animator?,
	joints: { Joint },
	travelled: number,
	lastPosition: Vector3,
	crouch: number,
	lastStep: number,
}

local GuardBodyController = {}

local random = Random.new()
local guards: { [Player]: Guard } = {}

local function addGuard(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 20)
	local humanoid = character:WaitForChild("Humanoid", 20)
	if not root or not humanoid or not root:IsA("BasePart") then
		return
	end
	local running = root:WaitForChild("Running", 5)
	if running and running:IsA("Sound") then
		-- Roblox's own footsteps.
		running.Volume = 0
	end
	character:WaitForChild("LeftFoot", 10)
	character:WaitForChild("RightFoot", 10)

	local joints = {}
	for name, degrees in CROUCH do
		local joint = character:FindFirstChild(name, true)
		if joint and (joint:IsA("AnimationConstraint") or joint:IsA("Motor6D")) then
			table.insert(joints, { joint = joint, offset = math.rad(degrees), applied = nil })
		end
	end
	guards[player] = {
		character = character,
		root = root,
		animator = humanoid:FindFirstChildOfClass("Animator"),
		joints = joints,
		travelled = 0,
		lastPosition = root.Position,
		crouch = 0,
		lastStep = 0,
	}
end

local function surfaceUnder(guard: Guard): string?
	local params = RaycastParams.new()
	local ignored: { Instance } = {}
	for _, other in guards do
		table.insert(ignored, other.character)
	end
	params.FilterDescendantsInstances = ignored
	local result = Workspace:Raycast(guard.root.Position, Vector3.new(0, -6, 0), params)
	return if result then SURFACES[result.Material] or "Hard" else nil
end

local function playStep(guard: Guard, stance: string, isOwn: boolean)
	local surface = surfaceUnder(guard)
	if not surface then
		return
	end
	local steps = SoundConfig.Steps[surface]
	-- Never the same recording twice in a row.
	local choice = random:NextInteger(1, #steps.Ids)
	if choice == guard.lastStep then
		choice = choice % #steps.Ids + 1
	end
	guard.lastStep = choice

	local sound = Instance.new("Sound")
	sound.Name = "Step"
	sound.SoundId = `rbxassetid://{steps.Ids[choice]}`
	sound.Volume = steps.Volume
		* (if isOwn then SoundConfig.OwnScale else 1)
		* (if stance == "Sprint" then SoundConfig.SprintScale elseif stance == "Crouch" then SoundConfig.CrouchScale else 1)
		* random:NextNumber(0.85, 1.1)
	sound.PlaybackSpeed = random:NextNumber(0.9, 1.08)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = SoundConfig.HearingDistance
	sound.Parent = guard.root
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
end

local function updateSteps(player: Player, guard: Guard, stance: string)
	local position = guard.root.Position
	local moved = position - guard.lastPosition
	guard.lastPosition = position
	local distance = Vector3.new(moved.X, 0, moved.Z).Magnitude
	if distance > 6 then
		-- Placed somewhere else, not walked.
		return
	end
	guard.travelled += distance
	local stride = if stance == "Sprint"
		then View.SprintStride
		elseif stance == "Crouch" then View.CrouchStride
		else View.WalkStride
	if guard.travelled >= stride then
		guard.travelled %= stride
		playStep(guard, stance, player == Players.LocalPlayer)
	end
end

-- Bends the body on top of whatever animation is playing.
local function updateCrouch(guard: Guard, stance: string, deltaTime: number)
	local goal = if stance == "Crouch" then 1 else 0
	guard.crouch += (goal - guard.crouch) * (1 - math.exp(-12 * deltaTime))
	if guard.crouch < 0.01 then
		return
	end
	if guard.animator and guard.animator.EvaluationThrottled then
		return
	end
	for _, item in guard.joints do
		-- If the animation has not moved the joint since, our own bend is still
		-- in it and must not be added again.
		if item.applied == nil or item.joint.Transform ~= item.applied then
			item.joint.Transform = CFrame.Angles(item.offset * guard.crouch, 0, 0) * item.joint.Transform
			item.applied = item.joint.Transform
		end
	end
end

-- So the first step on each floor is not silent.
local function preload()
	local ids: { string } = {}
	for _, steps in SoundConfig.Steps do
		for _, id in steps.Ids do
			table.insert(ids, `rbxassetid://{id}`)
		end
	end
	for _, id in HotelSounds.getIds() do
		table.insert(ids, `rbxassetid://{id}`)
	end
	for _, id in SoundConfig.Breaths do
		table.insert(ids, `rbxassetid://{id}`)
	end
	local sounds: { Instance } = {}
	for _, id in ids do
		local sound = Instance.new("Sound")
		sound.SoundId = id
		table.insert(sounds, sound)
	end
	pcall(function()
		ContentProvider:PreloadAsync(sounds)
	end)
end

function GuardBodyController.Start()
	task.spawn(preload)
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(character)
			addGuard(player, character)
		end)
		if player.Character then
			task.spawn(addGuard, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		guards[player] = nil
	end)

	RunService.PreSimulation:Connect(function(deltaTime)
		for player, guard in guards do
			if not guard.character:IsDescendantOf(Workspace) then
				if player.Character ~= guard.character then
					guards[player] = nil
				end
				continue
			end
			local stance = guard.character:GetAttribute("Stance")
			local current = if type(stance) == "string" then stance else "Stand"
			updateSteps(player, guard, current)
			updateCrouch(guard, current, deltaTime)
		end
	end)
end

return GuardBodyController
