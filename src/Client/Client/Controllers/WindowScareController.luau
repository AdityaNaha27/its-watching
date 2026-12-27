--!strict
-- Draws the Observer at the bathroom window in room 1204: hands flat on the
-- glass, trying to see in. When somebody sees him he stares back, shoots
-- upwards, and is heard crossing the roof, laughing. Every number is in
-- ScareConfig. Nothing here moves the player's view.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Window
local HotelSounds = require(Client:WaitForChild("HotelSounds"))
local Observer = require(Client:WaitForChild("Observer"))
local ObserverPoses = require(Client:WaitForChild("ObserverPoses"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local WindowScareController = {}

local event: RemoteEvent
-- Goes up when he must go at once, such as at the end of a shift.
local current = 0
local isFleeing = false

-- How far off the middle of the view a point is.
local function degreesTo(point: Vector3): number
	local camera = Workspace.CurrentCamera.CFrame
	return math.deg(math.acos(math.clamp(camera.LookVector:Dot((point - camera.Position).Unit), -1, 1)))
end

local function canSee(point: Vector3, glass: BasePart): boolean
	local from = Workspace.CurrentCamera.CFrame.Position
	if (point - from).Magnitude > Config.SightDistance or degreesTo(point) > Config.SeenDegrees then
		return false
	end
	local params = RaycastParams.new()
	local ignored: { Instance } = { glass }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignored, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignored
	-- Up to just inside the glass, so he cannot block it himself.
	local inside = Vector3.new(glass.Position.X - 0.7, point.Y, point.Z)
	return Workspace:Raycast(from, inside - from, params) == nil
end

-- Heavy steps from the window across the roof, then his laugh. Dulled by the
-- ceiling, and loud enough to be heard on every floor.
local function crossRoof(this: number)
	local group = Instance.new("SoundGroup")
	group.Name = "Roof"
	local muffle = Instance.new("EqualizerSoundEffect")
	muffle.HighGain = Config.RoofMuffle
	muffle.MidGain = Config.RoofMuffle / 4
	muffle.LowGain = 4
	muffle.Priority = 3
	muffle.Parent = group
	local hall = Instance.new("ReverbSoundEffect")
	hall.DecayTime = 4
	hall.WetLevel = -9
	hall.DryLevel = -1
	hall.Priority = 1
	hall.Parent = group
	group.Parent = SoundService

	local places: { Attachment } = {}
	local function sound(id: number, volume: number, speed: number, at: Vector3, from: number, to: number)
		local place = Instance.new("Attachment")
		place.WorldPosition = at
		place.Parent = Workspace.Terrain
		table.insert(places, place)
		local new = Instance.new("Sound")
		new.SoundId = `rbxassetid://{id}`
		new.Volume = volume
		new.PlaybackSpeed = speed
		new.PlaybackRegionsEnabled = true
		new.PlaybackRegion = NumberRange.new(from, to)
		new.RollOffMode = Enum.RollOffMode.InverseTapered
		new.RollOffMinDistance = Config.HeardFully
		new.RollOffMaxDistance = Config.HeardFully * 6
		new.SoundGroup = group
		new.Parent = place
		new:Play()
	end

	-- The first one is him landing.
	local route = Config.RoofRoute
	local gap = Config.StepSeconds.Max
	local steps = Config.Steps
	for step = 0, steps do
		if this ~= current then
			break
		end
		local along = step / steps * (#route - 1)
		local index = math.min(math.floor(along) + 1, #route - 1)
		local at = route[index]:Lerp(route[index + 1], along - index + 1)
		local weight = if step == 0 then 1.35 else 1
		sound(Config.StepId, Config.StepVolume * weight, 0.5 + math.random() * 0.06, at, 0.05, 0.6)
		task.wait(if step == 0 then 0.55 else gap)
		-- Faster and faster.
		gap = math.max(gap * 0.9, Config.StepSeconds.Min)
		if step == math.floor(steps * Config.LaughAt) then
			local place = at
			for _, voice in Config.Laugh do
				task.delay(voice.After, function()
					if this == current then
						sound(voice.Id, voice.Volume, voice.Speed, place, 0, 60)
					end
				end)
			end
		end
	end
	task.delay(12, function()
		for _, place in places do
			place:Destroy()
		end
		group:Destroy()
	end)
end

local function visit(this: number, glass: BasePart)
	isFleeing = false
	-- He is outside, so he faces the way the glass faces into the room.
	local inward = -Vector3.xAxis
	local observer = Observer.build(CFrame.lookAt(glass.Position + Vector3.new(2, -10, 0), glass.Position + Vector3.new(0, -10, 0)), false)
	observer.model.Parent = Workspace

	-- A little moonlight on him, so he is seen without a flashlight too.
	local lamp = Instance.new("Attachment")
	lamp.WorldPosition = glass.Position + Vector3.new(-1.7, 0.7, 0)
	lamp.Parent = Workspace.Terrain
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(150, 170, 205)
	light.Range = 7
	light.Brightness = 0
	light.Parent = lamp

	local face = glass.Position + Vector3.new(0.62, Config.FaceHeight, 0)
	local begun = os.clock()
	local seen = 0
	local hasReported = false
	local fledAt: number? = nil
	-- Where his head was turned when he was caught.
	local caughtLook, caughtTilt = 0, 0

	while this == current and HotelController.isInside() do
		local passed = RunService.PreRender:Wait()
		local seconds = os.clock() - begun
		if isFleeing and not fledAt then
			fledAt = os.clock()
		end

		-- Searching the room, first one way and then the other.
		local look = math.sin(seconds * 1.15) * 17 + math.sin(seconds * 0.47) * 6
		local tilt = math.sin(seconds * 0.8 + 1) * 0.45
		local height = 0
		-- He lowers himself into view.
		if seconds < Config.ArriveSeconds then
			height = (1 - math.sin(seconds / Config.ArriveSeconds * math.pi / 2)) * 6
		end
		local flown = 0
		if fledAt then
			local since = os.clock() - fledAt
			-- Straight at whoever this player is, and very still.
			local eyes = Workspace.CurrentCamera.CFrame.Position - face
			local toPlayer = math.clamp(math.deg(math.atan2(eyes.Z, -eyes.X)), -50, 50)
			local part = math.min(since / 0.08, 1)
			look = caughtLook + (toPlayer - caughtLook) * part
			tilt = caughtTilt * (1 - part)
			flown = math.clamp((since - Config.StareSeconds) / Config.FleeSeconds, 0, 1)
			height = flown ^ 1.8 * 22
			if since > Config.StareSeconds + Config.FleeSeconds then
				break
			end
		else
			caughtLook, caughtTilt = look, tilt
		end

		local at = CFrame.lookAt(Vector3.new(face.X, 0, face.Z), Vector3.new(face.X, 0, face.Z) + inward)
		observer.moveTo(at)
		observer.setPose(ObserverPoses.pressing(seconds, tilt, look), 0)
		local offset = face + Vector3.new(0, height, 0) - observer.getHead().Position
		observer.moveTo(at + offset)
		for name, side in { R = -1, L = 1 } do
			-- His hands stay on the glass as he goes, and drag behind him.
			local lag = if flown > 0 then height * 0.12 else 0
			local hand = Vector3.new(glass.Position.X + 0.17, face.Y - 0.5 + height - lag, face.Z + side * 1.35)
			local elbow = Vector3.new(face.X + 1.2, hand.Y - 2.5, face.Z + side * 3)
			observer.reach(name, hand, elbow, Vector3.new(0, 1, side * 0.12), inward)
		end
		light.Brightness = Config.MoonOnHim * math.clamp(1 - height / 5, 0, 1)

		if not hasReported and seconds > Config.ArriveSeconds then
			seen = if canSee(face, glass) then seen + passed else 0
			if seen >= Config.SeenSeconds then
				hasReported = true
				event:FireServer()
			end
		end
		if fledAt and flown > 0 and not observer.model:GetAttribute("Gone") then
			observer.model:SetAttribute("Gone", true)
			HotelSounds.play("GlassDrag", glass)
		end
	end
	observer.destroy()
	lamp:Destroy()
end

function WindowScareController.Start()
	task.spawn(function()
		local sounds = {}
		for _, id in { Config.StepId } do
			local sound = Instance.new("Sound")
			sound.SoundId = `rbxassetid://{id}`
			table.insert(sounds, sound)
		end
		ContentProvider:PreloadAsync(sounds)
	end)
	event = ReplicatedStorage:WaitForChild("WindowEvent") :: RemoteEvent
	event.OnClientEvent:Connect(function(action: string, glass: BasePart?)
		if action == "Clear" then
			current += 1
		elseif action == "Arrive" and glass then
			current += 1
			visit(current, glass)
		elseif action == "Flee" then
			isFleeing = true
			local this = current
			task.wait(Config.StareSeconds + Config.FleeSeconds + 0.1)
			if this == current and HotelController.isInside() then
				crossRoof(this)
			end
		end
	end)
end

return WindowScareController
