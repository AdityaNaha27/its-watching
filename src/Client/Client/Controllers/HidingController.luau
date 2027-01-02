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
local WomanTaking = require(script.Parent.Parent:WaitForChild("WomanTaking"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))

local Config = HotelConfig.Hiding
local AFTER_CAMERA = Enum.RenderPriority.Camera.Value + 1

local HidingController = {}

local random = Random.new()
-- How faint scratched words are to eyes that are used to the dark.
local WORDS_FAINT = 0.3
-- How well they see once she has her hands on the door.
local TORN_BRIGHTNESS = 1.5
-- A scare has put out the little that they see, and holds their breath.
local isTaken = false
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

function HidingController.take(taken: boolean)
	isTaken = taken
end

-- Where inside a hiding place the most of her head can be seen from, close up to
-- the gaps between the boards, as a step from the eyes.
local function findGap(spot: Model, eye: CFrame, head: Vector3): CFrame
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local boards: { Instance } = {}
	for _, part in spot:GetDescendants() do
		if part:IsA("BasePart") and (part.Transparency < 1 or part:GetAttribute("Solid")) then
			table.insert(boards, part)
		end
	end
	params.FilterDescendantsInstances = boards
	local best, most = CFrame.identity, -1
	local right = ((head - eye.Position) * Vector3.new(1, 0, 1)).Unit:Cross(Vector3.yAxis)
	for forth = 0.55, 0.05, -0.1 do
		for side = -1.2, 1.2, 0.06 do
			local step = CFrame.new(side, 0, -forth)
			local from = (eye * step).Position
			local seen = 0
			for across = -0.44, 0.44, 0.22 do
				for up = -0.45, 0.45, 0.3 do
					if not Workspace:Raycast(from, head + right * across + Vector3.yAxis * up - from, params) then
						seen += 1
					end
				end
			end
			-- Rather close to the gap, where it is widest, and not far to one side.
			local score = seen - math.abs(side) * 1.5 + forth * 14
			if seen > 0 and score > most then
				best, most = step, score
			end
		end
	end
	return best
end

-- Words scratched inside the door. Whoever hides there can just make them out
-- without any light. `seen` goes from 0 to 1.
local function showWords(spot: Model, seen: number)
	for _, gui in spot:GetDescendants() do
		if gui:IsA("SurfaceGui") and gui.Name == "ScratchedWord" then
			local word = gui:FindFirstChild("Word") :: ImageLabel
			gui.LightInfluence = if seen > 0 then 0 else 1
			word.ImageTransparency = if seen > 0 then 1 - (1 - WORDS_FAINT) * seen else 0.15
		end
	end
end

function HidingController.Start()
	local event = ReplicatedStorage:WaitForChild("WomanEvent")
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
	-- How long she has stood outside for them, and how far their eyes are drawn to her.
	local dread = 0
	local gap: CFrame? = nil
	local wordsIn: Model?, wordsSeen = nil :: Model?, 0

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
		local character = Players.LocalPlayer.Character
		if since and character and character:GetAttribute("Caught") then
			-- She has torn it open. Their eyes are used to the dark, but
			-- WomanController holds their view.
			heart:Stop()
			local face = WomanTaking.head
			if face then
				-- From their own eyes, so that the boards, her fingers and the
				-- way out can be seen too.
				local from = Workspace.CurrentCamera.CFrame
				eyes.CFrame = CFrame.lookAt(from * Vector3.new(0, 0.25, 0.1), face)
				sight.Brightness = TORN_BRIGHTNESS
			end
			return
		end
		local spot = HidingPlace.get()
		if not spot then
			if since then
				since = nil
				if wordsIn then
					showWords(wordsIn, 0)
					wordsIn, wordsSeen = nil, 0
				end
				MovementController.setHeld(nil)
				sight.Enabled = false
				heart:Stop()
			end
			return
		end
		if not since then
			since, dread, gap = 0, 0, nil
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
		local upwards = math.rad(80 + ((if dread > 0 then 50 else Config.LookUpDown) - 80) * settled)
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
		-- She has stopped outside. They hold their breath, and cannot look away.
		local isOutside = WomanTaking.isOutside()
		dread = if isOutside then dread + deltaTime else 0
		if not isOutside then
			gap = nil
		end
		local her = event:GetAttribute("At")
		if isOutside and typeof(her) == "CFrame" then
			local head = WomanTaking.head or her.Position + Vector3.yAxis * 7.4
			if isCrate then
				-- Under the lid there is only her dress and her feet.
				head = Vector3.new(head.X, eye.Position.Y - 0.2, head.Z)
			end
			-- Once she really stands still.
			if not gap and dread > 0.5 then
				gap = if isCrate then CFrame.new(0, 0, -0.3) else findGap(spot, eye, head)
			end
			local drawn = math.clamp((dread - 0.5) / 1, 0, 1)
			drawn = drawn * drawn * (3 - 2 * drawn)
			camera.CFrame = CFrame.new(camera.CFrame.Position:Lerp((eye * (gap or CFrame.identity)).Position, drawn)) * camera.CFrame.Rotation
			local goal = CFrame.lookAt(camera.CFrame.Position, head)
			camera.CFrame = camera.CFrame:Lerp(goal, 1 - math.exp(-5 * drawn * deltaTime))
		end

		local dark = math.clamp((passed - turnSeconds) / Config.EyesSeconds, 0, 1)
		if dark ~= wordsSeen then
			wordsIn, wordsSeen = spot, dark
			showWords(spot, dark)
		end
		-- From just outside whichever side they look through.
		local box = spot.PrimaryPart :: BasePart
		local from = box.CFrame:PointToObjectSpace(leaning.Position)
		local ahead = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
		local toSide = if math.abs(ahead.X) > 0.01 then (box.Size.X / 2 - from.X * math.sign(ahead.X)) / math.abs(ahead.X) else math.huge
		local toFront = if math.abs(ahead.Z) > 0.01 then (box.Size.Z / 2 - from.Z * math.sign(ahead.Z)) / math.abs(ahead.Z) else math.huge
		eyes.CFrame = leaning * CFrame.Angles(0, yaw, 0) * CFrame.new(0, 0, -math.min(toSide, toFront) - 0.35)
		sight.Enabled = true
		sight.Brightness = (Config.SightBrightness + (Config.SightBrightnessSideways - Config.SightBrightness) * turned ^ 4) * dark
		local watched = WomanTaking.head
		if isOutside and watched and dread > 0.5 then
			-- Enough to see her face by.
			eyes.CFrame = CFrame.lookAt(eyes.Position, watched - Vector3.yAxis * (if isCrate then 4 else 0.5))
			sight.Brightness = math.max(sight.Brightness, Config.SightBrightness * (1 + 1.2 * math.clamp((dread - 0.5) / 1.5, 0, 1)))
		end
		heart.Volume = Config.HeartVolume * math.clamp(passed / 1.5, 0, 1) * math.clamp(1 - dread / 0.25, 0, 1)
		if isTaken then
			sight.Brightness = 0
			heart.Volume = 0
		end
		if isOutside or isTaken then
			nextBreathAt = os.clock() + 1
		elseif os.clock() > nextBreathAt then
			local breath = breaths[random:NextInteger(1, #breaths)]
			breath.Volume = Config.BreathVolume * random:NextNumber(0.8, 1.1)
			breath.PlaybackSpeed = random:NextNumber(0.9, 1)
			breath:Play()
			nextBreathAt = os.clock() + random:NextNumber(Config.BreathEvery * 0.85, Config.BreathEvery * 1.2)
		end
	end)
end

return HidingController
