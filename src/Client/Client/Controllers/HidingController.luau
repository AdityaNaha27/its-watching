--!strict
-- What hiding is like for this player: eyes against the gaps, able to look
-- around a little, slowly getting used to the dark, with their own heart and
-- breath in their ears. Settings are under Hiding in HotelConfig.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local HotelConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig"))
local HidingPlace = require(script.Parent.Parent:WaitForChild("HidingPlace"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))

local Config = HotelConfig.Hiding
local AFTER_CAMERA = Enum.RenderPriority.Camera.Value + 1

local HidingController = {}

local random = Random.new()
local hatless: { [BasePart]: Model } = {}

local function createSound(name: string, id: number, isLooped: boolean): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{id}`
	sound.Looped = isLooped
	sound.Volume = 0
	sound.Parent = SoundService
	return sound
end

function HidingController.Start()
	-- Just outside the door, so that the door itself stays dark.
	local eyes = Instance.new("Part")
	eyes.Name = "HidingEyes"
	eyes.Anchored = true
	eyes.CanCollide, eyes.CanQuery, eyes.CanTouch = false, false, false
	eyes.Transparency = 1
	eyes.Size = Vector3.new(0.2, 0.2, 0.2)
	eyes.Parent = Workspace
	local sight = Instance.new("SpotLight")
	sight.Face = Enum.NormalId.Front
	sight.Color = Config.SightColor
	sight.Angle = 130
	sight.Range = Config.SightRange
	sight.Brightness = 0
	sight.Shadows = false
	sight.Enabled = false
	sight.Parent = eyes

	local heart = createSound("Heart", Config.HeartId, true)
	heart.PlaybackSpeed = Config.HeartSpeed
	local breaths = {}
	for _, id in HotelConfig.Sound.Breaths do
		table.insert(breaths, createSound("Breath", id, false))
	end
	local nextBreathAt = 0

	-- Seconds since they climbed in, or nil.
	local since: number? = nil

	-- Hats would stick out through the lid of a crate.
	RunService.PreRender:Connect(function()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character and character:GetAttribute("Hiding") and character:GetAttribute("Stance") == "Crouch" then
				for _, item in character:GetChildren() do
					local handle = if item:IsA("Accessory") then item:FindFirstChild("Handle") else nil
					if handle and handle:IsA("BasePart") then
						handle.LocalTransparencyModifier = 1
						hatless[handle] = character
					end
				end
			end
		end
		for handle, character in hatless do
			if not character:GetAttribute("Hiding") then
				hatless[handle] = nil
				handle.LocalTransparencyModifier = 0
			end
		end
	end)

	RunService:BindToRenderStep("Hiding", AFTER_CAMERA, function(deltaTime: number)
		local spot = HidingPlace.get()
		if not spot then
			if since then
				since = nil
				MovementController.setHeld(nil)
				sight.Enabled = false
				heart:Stop()
			end
			return
		end
		if not since then
			since = 0
			MovementController.setHeld(if spot:GetAttribute("Stance") == "Crouch" then "Crouch" else "Stand")
			heart.Volume = 0
			heart:Play()
			nextBreathAt = os.clock() + 1.6
		end
		since = (since :: number) + deltaTime
		local passed = since :: number

		-- They turn round to face the gaps, and may then look about a little.
		local eye = spot:GetAttribute("Eye") :: CFrame
		local isCrate = spot:GetAttribute("Stance") == "Crouch"
		local turnSeconds = Config.TurnSeconds + (if isCrate then Config.ClimbSeconds - Config.StepSeconds else 0)
		local settled = math.clamp(passed / turnSeconds, 0, 1)
		settled = settled * settled * (3 - 2 * settled)
		local camera = Workspace.CurrentCamera
		local pitch, yaw = eye.Rotation:ToObjectSpace(camera.CFrame.Rotation):ToOrientation()
		local sideways = math.rad(180 + (Config.LookSideways - 180) * settled)
		local upwards = math.rad(80 + (Config.LookUpDown - 80) * settled)
		yaw = math.clamp(yaw, -sideways, sideways)
		local look = CFrame.fromOrientation(math.clamp(pitch, -upwards, upwards), yaw, 0)
		-- Looking sideways, they lean over to the gaps on that side.
		local lean = spot:GetAttribute("Lean") :: Vector3
		local turned = math.sin(math.clamp(yaw, -math.pi / 2, math.pi / 2))
		local leaning = eye * CFrame.new(-turned * lean.X, 0, math.abs(turned) * lean.Z)
		-- Their eyes go where the body goes, and only then to the gap.
		local arrived = math.clamp((passed - turnSeconds + 0.5) / 0.5, 0, 1)
		local at = camera.CFrame.Position:Lerp(leaning.Position, arrived * arrived * (3 - 2 * arrived))
		camera.CFrame = CFrame.new(at) * eye.Rotation * look

		local dark = math.clamp((passed - turnSeconds) / Config.EyesSeconds, 0, 1)
		-- From just outside whichever side they look through.
		local box = spot.PrimaryPart :: BasePart
		local from = box.CFrame:PointToObjectSpace(leaning.Position)
		local ahead = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
		local toSide = if math.abs(ahead.X) > 0.01 then (box.Size.X / 2 - from.X * math.sign(ahead.X)) / math.abs(ahead.X) else math.huge
		local toFront = if math.abs(ahead.Z) > 0.01 then (box.Size.Z / 2 - from.Z * math.sign(ahead.Z)) / math.abs(ahead.Z) else math.huge
		eyes.CFrame = leaning * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0, -math.min(toSide, toFront) - 0.35)
		sight.Enabled = true
		sight.Brightness = (Config.SightBrightness + (Config.SightBrightnessSideways - Config.SightBrightness) * turned ^ 4) * dark
		heart.Volume = Config.HeartVolume * math.clamp(passed / 1.5, 0, 1)
		if os.clock() > nextBreathAt then
			local breath = breaths[random:NextInteger(1, #breaths)]
			breath.Volume = Config.BreathVolume * random:NextNumber(0.8, 1.1)
			breath.PlaybackSpeed = random:NextNumber(0.9, 1)
			breath:Play()
			nextBreathAt = os.clock() + random:NextNumber(Config.BreathEvery * 0.85, Config.BreathEvery * 1.2)
		end
	end)
end

return HidingController
