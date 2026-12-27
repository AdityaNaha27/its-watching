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
local TweenService = game:GetService("TweenService")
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

local function canSee(point: Vector3, glass: BasePart, degrees: number): boolean
	local from = Workspace.CurrentCamera.CFrame.Position
	if (point - from).Magnitude > Config.SightDistance or degreesTo(point) > degrees then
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

-- Tells the server whenever the window comes into view or leaves it, until he
-- arrives.
local function watchWindow(this: number, glass: BasePart)
	local wasLooking = false
	while this == current and HotelController.isInside() do
		local isLooking = canSee(glass.Position, glass, Config.WatchedDegrees)
		if isLooking ~= wasLooking then
			wasLooking = isLooking
			event:FireServer("Looking", isLooking)
		end
		task.wait()
	end
end

type Place = { attachment: Attachment, play: (id: number, volume: number, speed: number, from: number, to: number?) -> Sound }

-- Somewhere in the world that sounds can come from.
local function placeAt(position: Vector3, group: SoundGroup, nearest: number, furthest: number): Place
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = position
	attachment.Parent = Workspace.Terrain
	local place = { attachment = attachment }
	-- Without `to` it plays to the end of the recording.
	function place.play(id: number, volume: number, speed: number, from: number, to: number?): Sound
		local sound = Instance.new("Sound")
		sound.SoundId = `rbxassetid://{id}`
		sound.Volume = volume
		sound.PlaybackSpeed = speed
		if to then
			sound.PlaybackRegionsEnabled = true
			sound.PlaybackRegion = NumberRange.new(from, to)
		end
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = nearest
		sound.RollOffMaxDistance = furthest
		sound.SoundGroup = group
		sound.Parent = attachment
		sound:Play()
		if not to then
			sound.TimePosition = from
		end
		return sound
	end
	return place
end

local function makeGroup(name: string): SoundGroup
	local group = Instance.new("SoundGroup")
	group.Name = name
	group.Parent = SoundService
	return group
end

local function addEqualizer(group: SoundGroup, low: number, mid: number, high: number)
	local equalizer = Instance.new("EqualizerSoundEffect")
	equalizer.LowGain = low
	equalizer.MidGain = mid
	equalizer.HighGain = high
	equalizer.Priority = 3
	equalizer.Parent = group
end

-- Keeps loud sounds together under one ceiling, so they shock without hurting.
local function addLimit(group: SoundGroup, threshold: number)
	local limit = Instance.new("CompressorSoundEffect")
	limit.Threshold = threshold
	limit.Ratio = 20
	limit.Attack = 0.002
	limit.Release = 0.2
	limit.GainMakeup = 0
	limit.Parent = group
end

-- Claws on the glass, a few quick and one late.
local function tap(this: number, glass: BasePart)
	local group = makeGroup("GlassTap")
	addEqualizer(group, Config.TapLowCut, 0, 4)
	addLimit(group, -3)
	local place = placeAt(glass.Position, group, 9, Config.TapHeard)
	local distance = (Workspace.CurrentCamera.CFrame.Position - glass.Position).Magnitude
	local near = math.clamp(1 - (distance - 8) / (Config.TapHeard - 8), 0, 1)
	for index, at in Config.TapTimes do
		task.delay(at, function()
			if this == current and not isFleeing then
				local clink = Config.TapClinks[(index - 1) % #Config.TapClinks + 1]
				local speed = Config.TapSpeed.Min + math.random() * (Config.TapSpeed.Max - Config.TapSpeed.Min)
				local weight = 0.8 + math.random() * 0.4
				local sound = place.play(clink.Id, Config.TapVolume * weight, speed, clink.Start, clink.Stop)
				if near > 0 then
					local plain = sound:Clone()
					plain.Volume = Config.TapPlainVolume * weight * near ^ 2
					plain.Parent = group
					plain:Play()
				end
			end
		end)
	end
	task.delay(3, function()
		place.attachment:Destroy()
		group:Destroy()
	end)
end

type Shriek = { play: () -> (), destroy: () -> () }

-- Loaded and waiting from the moment he arrives, so nothing holds it up when he
-- is seen. It has no place in the world, because placed sounds come out far
-- quieter. How loud and how dull it is depends on how far away this player is.
local function prepareShriek(at: Vector3): Shriek
	local group = makeGroup("Shriek")
	addLimit(group, -7)
	local sounds: { Sound } = {}
	for index, layer in Config.Shriek do
		local sound = Instance.new("Sound")
		sound.SoundId = `rbxassetid://{layer.Id}`
		sound.Volume = layer.Volume
		sound.PlaybackSpeed = layer.Speed
		sound.SoundGroup = group
		sound.Parent = group
		sounds[index] = sound
	end
	local shriek = {}
	function shriek.play()
		local distance = (Workspace.CurrentCamera.CFrame.Position - at).Magnitude
		local far = math.clamp((distance - Config.ShriekFull) / (Config.ShriekFar - Config.ShriekFull), 0, 1)
		group.Volume = Config.ShriekLoudness * (1 - far) ^ 2 + Config.ShriekFarLoudness * far
		addEqualizer(group, -9, -6 * far, 3 - 29 * far)
		for index, sound in sounds do
			sound:Play()
			sound.TimePosition = Config.Shriek[index].Start
			task.delay(Config.ShriekSeconds, function()
				TweenService:Create(sound, TweenInfo.new(0.4), { Volume = 0 }):Play()
			end)
		end
	end
	function shriek.destroy()
		group:Destroy()
	end
	return shriek
end

-- Plaster dust shaken out of the ceiling under his foot.
local function dropDust(at: Vector3, amount: number)
	local source = Instance.new("Part")
	source.Name = "Dust"
	source.Anchored = true
	source.CanCollide = false
	source.CanQuery = false
	source.CanTouch = false
	source.CastShadow = false
	source.Transparency = 1
	source.Size = Vector3.new(2.4, 0.05, 2.4)
	source.Position = Vector3.new(at.X, Config.Ceiling - 0.1, at.Z)
	local grains = Instance.new("ParticleEmitter")
	grains.Texture = "rbxasset://textures/particles/smoke_main.dds"
	grains.Color = ColorSequence.new(Color3.fromRGB(205, 198, 182))
	grains.LightInfluence = 1
	grains.Size = NumberSequence.new(0.035, 0.06)
	grains.Transparency = NumberSequence.new(0, 0.6)
	grains.Lifetime = NumberRange.new(0.6, 1.3)
	grains.Speed = NumberRange.new(0, 1.2)
	grains.EmissionDirection = Enum.NormalId.Bottom
	grains.Shape = Enum.ParticleEmitterShape.Box
	grains.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	grains.Acceleration = Vector3.new(0, -9, 0)
	grains.Enabled = false
	grains.Parent = source
	local haze = grains:Clone()
	haze.Size = NumberSequence.new(0.5, 1.4)
	haze.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.86),
		NumberSequenceKeypoint.new(1, 1),
	})
	haze.Lifetime = NumberRange.new(1.2, 2.2)
	haze.Acceleration = Vector3.new(0, -1.2, 0)
	haze.Rotation = NumberRange.new(0, 360)
	haze.Parent = source
	source.Parent = Workspace
	grains:Emit(amount)
	haze:Emit(math.ceil(amount / 6))
	task.delay(2.5, function()
		source:Destroy()
	end)
end

-- He lands above the window, runs over this player's head, and away. Then he
-- laughs. Only the low part of each step comes through the ceiling, it is
-- loudest right overhead, and dust falls under his feet.
local function crossRoof(this: number)
	local steps = makeGroup("Roof")
	addEqualizer(steps, Config.RoofLow, Config.RoofMid, Config.RoofHigh)
	addLimit(steps, -9)
	local boards = makeGroup("RoofBoards")
	addEqualizer(boards, 2, -4, -22)
	local voice = makeGroup("RoofVoice")
	addEqualizer(voice, Config.LaughBoost - 12, Config.LaughBoost, Config.LaughBoost + Config.LaughShrill - 5)
	addLimit(voice, -12)
	local hall = Instance.new("ReverbSoundEffect")
	hall.DecayTime = Config.ReverbSeconds
	hall.WetLevel = Config.ReverbLevel
	hall.DryLevel = 0
	hall.Priority = 1
	hall.Parent = voice
	local echo = Instance.new("EchoSoundEffect")
	echo.Delay = Config.EchoSeconds
	echo.Feedback = Config.EchoFeedback
	echo.WetLevel = Config.EchoLevel
	echo.DryLevel = 0
	echo.Priority = 2
	echo.Parent = voice

	-- These have no place in the world. Placed ones can be silent while the
	-- camera is still, and straight above has no left or right anyway. Each is
	-- as loud as its distance makes it: full up to `nearest`, then fading.
	local function playAt(position: Vector3, group: SoundGroup, nearest: number, id: number, volume: number, speed: number, to: number?): Sound
		local distance = (Workspace.CurrentCamera.CFrame.Position - position).Magnitude
		local loudness = nearest / math.max(distance, nearest) * math.clamp((Config.HeardUpTo - distance) / Config.HeardUpTo, 0, 1)
		local sound = Instance.new("Sound")
		sound.SoundId = `rbxassetid://{id}`
		sound.Volume = volume * loudness
		sound.PlaybackSpeed = speed
		if to then
			sound.PlaybackRegionsEnabled = true
			sound.PlaybackRegion = NumberRange.new(0.05, to)
		end
		sound.SoundGroup = group
		sound.Parent = group
		sound:Play()
		return sound
	end

	-- Which floor this player is on decides where he goes.
	local here = Workspace.CurrentCamera.CFrame.Position
	local isBelow = here.Y > Config.Ceiling - 12 and here.Y < Config.Ceiling
	local from, over, to = Config.RoofStart, Vector3.new(here.X, Config.RoofStart.Y, here.Z), Config.RoofEnd
	local scale = 1
	if not isBelow then
		over = here + Vector3.new(0, Config.OtherFloorsAbove, 0)
		from, to = over + Vector3.new(34, 0, 20), over + Vector3.new(-40, 0, -30)
		scale = Config.OtherFloorsVolume
	end

	local gap = Config.StepSeconds.Max
	for step = 0, Config.Steps do
		if this ~= current then
			break
		end
		local along = step / Config.Steps
		local spot = if along < 0.45 then from:Lerp(over, along / 0.45) else over:Lerp(to, (along - 0.45) / 0.55)
		local weight = if step == 0 then 1.6 else 0.85 + math.random() * 0.3
		playAt(spot, steps, Config.HeardFully, Config.StepId, Config.StepVolume * weight * scale, (if step == 0 then 0.5 else 0.66) + math.random() * 0.06, 0.6)
		if step % 3 == 0 then
			local creak = Config.RoofCreaks[math.random(#Config.RoofCreaks)]
			playAt(spot, boards, Config.HeardFully, creak.Id, Config.RoofCreakVolume * creak.Gain * scale, 0.9 + math.random() * 0.3, 1.4)
		end
		if isBelow then
			dropDust(spot, if step == 0 then 70 else 36)
		end
		if step == math.floor(Config.Steps * Config.LaughAt) then
			for _, layer in Config.Laugh do
				local sound = playAt(spot, voice, 45, layer.Id, layer.Volume * scale, layer.Speed)
				local pitch = Instance.new("PitchShiftSoundEffect")
				pitch.Octave = layer.Pitch
				pitch.Parent = sound
			end
		end
		task.wait(if step == 0 then 0.6 else gap)
		-- Faster and faster.
		gap = math.max(gap * 0.93, Config.StepSeconds.Min)
	end
	task.delay(16, function()
		for _, group in { steps, boards, voice } do
			group:Destroy()
		end
	end)
end

-- Where he is while climbing, `since` seconds after the stare ends. Every pull
-- starts fast and dies away, so he goes up in jerks and does not float.
-- Returns his height, the pull he is on, and how far through it he is.
local function getClimb(since: number): (number, number, number)
	if since < Config.CoilSeconds then
		return -Config.CoilDepth * math.sin(since / Config.CoilSeconds * math.pi / 2), 0, since / Config.CoilSeconds
	end
	local before = -Config.CoilDepth
	for index, pull in Config.Pulls do
		local nextPull = Config.Pulls[index + 1]
		local ends = if nextPull then nextPull.At else Config.FleeSeconds
		if since < ends or not nextPull then
			local part = math.clamp((since - pull.At) / (ends - pull.At), 0, 1)
			return before + (pull.Height - before) * (1 - (1 - part) ^ 2.4), index, part
		end
		before = pull.Height
	end
	return before, #Config.Pulls, 1
end

-- Where one of his hands is holding on, above where his face began, and how far
-- it is off the wall. The right hand takes the odd pulls and the left the even.
local function getHold(since: number, isRight: boolean): (number, number)
	local held = -0.5
	for index, pull in Config.Pulls do
		if (index % 2 == 1) == isRight then
			local target = pull.Height + 0.8
			-- It lets go and snatches at the next hold just before pulling.
			local part = math.clamp((since - pull.At + 0.1) / 0.1, 0, 1)
			if part < 1 then
				return held + (target - held) * part, math.sin(part * math.pi)
			end
			held = target
		end
	end
	return held, 0
end

-- `isDrop` when somebody would not look away: he comes down in one go.
local function visit(this: number, glass: BasePart, isDrop: boolean)
	isFleeing = false
	local arrive = if isDrop then Config.DropSeconds else Config.ArriveSeconds
	if isDrop then
		HotelSounds.play("GlassBang", glass)
	end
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
	local shriek = prepareShriek(face)
	-- Where his head was turned when he was caught.
	local caughtLook, caughtTilt = 0, 0
	local lastPull = 0

	while this == current and HotelController.isInside() do
		local passed = RunService.PreRender:Wait()
		local seconds = os.clock() - begun
		if isFleeing and not fledAt then
			fledAt = os.clock()
			shriek.play()
		end

		-- Searching the room, first one way and then the other.
		local look = math.sin(seconds * 1.15) * 17 + math.sin(seconds * 0.47) * 6
		local tilt = math.sin(seconds * 0.8 + 1) * 0.45
		local height, back, across, roll = 0, 0, 0, 0
		local pose: ObserverPoses.Pose
		local climbing = -1
		-- Down into view.
		if seconds < arrive then
			height = (1 - math.sin(seconds / arrive * math.pi / 2)) * 6
		end
		if fledAt then
			local since = os.clock() - fledAt
			-- Straight at whoever this player is.
			local eyes = Workspace.CurrentCamera.CFrame.Position - face
			local toPlayer = math.clamp(math.deg(math.atan2(eyes.Z, -eyes.X)), -50, 50)
			local part = math.min(since / 0.08, 1)
			look = caughtLook + (toPlayer - caughtLook) * part
			tilt = caughtTilt * (1 - part)
			climbing = since - Config.StareSeconds
			if climbing > Config.FleeSeconds then
				break
			end
			if climbing > 0 then
				local pull, along
				height, pull, along = getClimb(climbing)
				local side = if pull % 2 == 1 then -1 else 1
				local ready = math.min(climbing / Config.CoilSeconds, 1)
				back = 0.75 * ready
				if pull > 0 then
					across = side * 0.45 * math.sin(along * math.pi / 2)
					roll = side * 10 * math.sin(along * math.pi)
				end
				-- One leg drives him up while the other is drawn in.
				local drive, draw = 1 - along, along
				if pull == 0 then
					drive, draw = along, along
				end
				local down = math.clamp(height * 9, 0, 70)
				pose = ObserverPoses.climbing(
					if side < 0 then drive else draw,
					if side < 0 then draw else drive,
					if pull > 0 then side * math.sin(along * math.pi) else 0,
					look,
					down
				)
				if pull ~= lastPull then
					lastPull = pull
					HotelSounds.play("WallGrab", glass)
					if pull == 1 then
						HotelSounds.play("GlassDrag", glass)
					end
				end
			else
				pose = ObserverPoses.pressing(seconds, tilt, look)
			end
			pose = ObserverPoses.scream(pose, math.clamp((since - 0.05) / 0.1, 0, 1) * (0.9 + 0.1 * math.sin(since * 60)))
		else
			caughtLook, caughtTilt = look, tilt
			pose = ObserverPoses.pressing(seconds, tilt, look)
		end

		local at = CFrame.lookAt(Vector3.new(face.X, 0, face.Z), Vector3.new(face.X, 0, face.Z) + inward) * CFrame.Angles(0, 0, math.rad(roll))
		observer.moveTo(at)
		observer.setPose(pose, 0)
		local offset = face + Vector3.new(back, height, across) - observer.getHead().Position
		observer.moveTo(at + offset)
		for name, side in { R = -1, L = 1 } do
			local hold, off = height - 0.5, 0
			if climbing > 0 then
				hold, off = getHold(climbing, name == "R")
			end
			local hand = Vector3.new(glass.Position.X + 0.17 + off * 0.9, face.Y + hold, face.Z + side * 1.35)
			local elbow = Vector3.new(face.X + 1.2, hand.Y - 2.5, face.Z + side * 3.4)
			observer.reach(name, hand, elbow, Vector3.new(0, 1, side * 0.12), inward)
		end
		light.Brightness = Config.MoonOnHim * math.clamp(1 - height / 14, 0, 1)

		if not hasReported and seconds > arrive then
			seen = if canSee(face, glass, Config.SeenDegrees) then seen + passed else 0
			if seen >= Config.SeenSeconds then
				hasReported = true
				event:FireServer("Seen")
			end
		end
	end
	observer.destroy()
	lamp:Destroy()
	task.delay(if this == current then 1 else 0, shriek.destroy)
end

function WindowScareController.Start()
	task.spawn(function()
		-- Kept, not thrown away, or each one would load again when it is needed.
		local sounds = {}
		local kept = Instance.new("Folder")
		kept.Name = "WindowSounds"
		kept.Parent = SoundService
		local ids = { Config.StepId }
		for _, list in { Config.TapClinks, Config.Shriek, Config.Laugh, Config.RoofCreaks } :: { any } do
			for _, layer in list do
				table.insert(ids, layer.Id)
			end
		end
		for _, id in ids do
			local sound = Instance.new("Sound")
			sound.SoundId = `rbxassetid://{id}`
			sound.Parent = kept
			table.insert(sounds, sound)
		end
		ContentProvider:PreloadAsync(sounds)
	end)
	event = ReplicatedStorage:WaitForChild("WindowEvent") :: RemoteEvent
	event.OnClientEvent:Connect(function(action: string, glass: BasePart?, isDrop: boolean?)
		if action == "Clear" then
			current += 1
		elseif action == "Watch" and glass then
			current += 1
			watchWindow(current, glass)
		elseif action == "Arrive" and glass then
			current += 1
			visit(current, glass, isDrop == true)
		elseif action == "Tap" and glass then
			tap(current, glass)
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
