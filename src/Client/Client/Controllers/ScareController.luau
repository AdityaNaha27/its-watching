--!strict
-- Shows the scares that only this player sees or hears. The server decides
-- when. Nothing here moves the camera or takes control away.
-- Every number is in ScareConfig.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig"))
local Figure = require(Client:WaitForChild("Figure"))
local LiveFeed = require(Client:WaitForChild("LiveFeed"))
local Observer = require(Client:WaitForChild("Observer"))
local ObserverLaugh = require(Client:WaitForChild("ObserverLaugh"))
local ObserverPoses = require(Client:WaitForChild("ObserverPoses"))
local SecurityFeed = require(Client:WaitForChild("SecurityFeed"))
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local OfficeMonitorController = require(script.Parent:WaitForChild("OfficeMonitorController"))

local ScareController = {}

local localPlayer = Players.LocalPlayer
local event: RemoteEvent
-- Goes up when everything must stop, such as at the end of a shift.
local current = 0
local crying: { sound: Sound, muffle: EqualizerSoundEffect, leaf: BasePart }? = nil

local function degreesTo(point: Vector3): number
	local camera = Workspace.CurrentCamera.CFrame
	return math.deg(math.acos(math.clamp(camera.LookVector:Dot((point - camera.Position).Unit), -1, 1)))
end

local function isStopped(this: number): boolean
	return this ~= current or not HotelController.isInside()
end

-- Waits until this player is not looking at a point, for a while at most.
local function waitUntilUnwatched(this: number, point: Vector3, seconds: number)
	local latest = os.clock() + seconds
	while not isStopped(this) and os.clock() < latest and degreesTo(point) < Config.Look.AwayDegrees do
		task.wait(0.1)
	end
end

-- Waits until the player has had a proper look and then looked away. Returns
-- false if they never saw it.
local function waitUntilSeen(this: number, point: Vector3, waitSeconds: number, longestSeconds: number, isVisible: (() -> boolean)?): boolean
	local begun, seen, away = os.clock(), 0, 0
	local firstSeen = 0
	while not isStopped(this) do
		local passed = task.wait(0.05)
		local angle = degreesTo(point)
		if angle < Config.Look.SeenDegrees and (not isVisible or isVisible()) then
			seen += passed
			away = 0
			if seen >= Config.Look.SeenSeconds and firstSeen == 0 then
				firstSeen = os.clock()
			end
		elseif angle > Config.Look.AwayDegrees then
			away += passed
		end
		if firstSeen > 0 and (away > Config.Look.AwaySeconds or os.clock() - firstSeen > longestSeconds) then
			return true
		elseif firstSeen == 0 and os.clock() - begun > waitSeconds then
			return false
		end
	end
	return firstSeen > 0
end

-- Still standing at the monitors?
local function isNear(point: Vector3): () -> boolean
	return function()
		return (Workspace.CurrentCamera.CFrame.Position - point).Magnitude < Config.WatchDistance + 6
	end
end

local handlers: { [string]: (this: number, ...any) -> boolean } = {}

-- Down the corridor from a camera, on the floor.
local function getSpotOnFloor7(cameraName: string, distance: number, aside: number): CFrame
	local eye = (Workspace :: any).Hotel.Floor7.Cameras[cameraName]:GetAttribute("View") :: CFrame
	local along = if eye.LookVector.Z > 0 then 1 else -1
	local at = Vector3.new(along * aside, 60.05, eye.Position.Z + along * distance)
	-- Facing away from the camera.
	return CFrame.lookAt(at, at + Vector3.new(0, 0, along))
end

function handlers.FigureOnCamera(this, cameraName)
	local settings = Config.FigureOnCamera
	local live, monitor = OfficeMonitorController.getLive(cameraName), OfficeMonitorController.getMonitor(cameraName)
	if not live or not monitor then
		return false
	end
	waitUntilUnwatched(this, monitor.Position, 6)
	OfficeMonitorController.disturb(cameraName, settings.StaticSeconds)
	task.wait(settings.StaticSeconds * 0.4)
	local remove = live.addObserver(getSpotOnFloor7(cameraName, settings.Distance[cameraName], settings.Aside), { stoop = 0, look = 0, isPale = false })
	local wasSeen = waitUntilSeen(this, monitor.Position, settings.WaitSeconds, settings.LongestSeconds, isNear(monitor.Position))
	-- If they are still staring, static covers it. If not, it is simply gone.
	if degreesTo(monitor.Position) < Config.Look.AwayDegrees then
		OfficeMonitorController.disturb(cameraName, settings.StaticSeconds)
		task.wait(settings.StaticSeconds * 0.4)
	end
	remove()
	return wasSeen
end

function handlers.ExtraPerson(this, cameraName, other: Player?)
	local settings = Config.ExtraPerson
	local live, monitor = OfficeMonitorController.getLive(cameraName), OfficeMonitorController.getMonitor(cameraName)
	if not live or not monitor then
		return false
	end
	OfficeMonitorController.disturb(cameraName, settings.StaticSeconds)
	task.wait(settings.StaticSeconds * 0.4)
	local remove: (() -> ())? = nil
	local root = other and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
	if other and root and root:IsA("BasePart") then
		-- Further from the camera than they are, unless there is no room.
		local eye = (Workspace :: any).Hotel.Floor7.Cameras[cameraName]:GetAttribute("View") :: CFrame
		local along = if eye.LookVector.Z > 0 then settings.Behind else -settings.Behind
		local z = root.Position.Z + along
		if z < 947 or z > 1009 then
			along = -along
		end
		remove = live.addTwin(other, Vector3.new(0, 0, along))
	else
		remove = live.addTwin(localPlayer, nil, getSpotOnFloor7(cameraName, 20, -0.7) * CFrame.new(0, 3, 0) * CFrame.Angles(0, math.pi, 0))
	end
	if not remove then
		return false
	end
	local wasSeen = waitUntilSeen(this, monitor.Position, settings.WaitSeconds, settings.LongestSeconds, isNear(monitor.Position))
	if degreesTo(monitor.Position) < Config.Look.AwayDegrees then
		OfficeMonitorController.disturb(cameraName, settings.StaticSeconds)
		task.wait(settings.StaticSeconds * 0.4)
	end
	remove()
	return wasSeen
end

-- Waits until they have watched the screen for long enough ("caught"), have
-- seen it and looked away ("gone"), or never looked at all ("missed").
local function waitForStare(this: number, point: Vector3, waitSeconds: number, stareSeconds: number, isVisible: () -> boolean): string
	local begun, seen, away = os.clock(), 0, 0
	while not isStopped(this) do
		local passed = task.wait(0.05)
		local angle = degreesTo(point)
		if angle < Config.Look.SeenDegrees and isVisible() then
			seen += passed
			away = 0
			if seen >= stareSeconds then
				return "caught"
			end
		elseif angle > Config.Look.AwayDegrees then
			away += passed
		end
		if seen >= Config.Look.SeenSeconds and away > Config.Look.AwaySeconds then
			return "gone"
		elseif seen < Config.Look.SeenSeconds and os.clock() - begun > waitSeconds then
			return "missed"
		end
	end
	return "missed"
end

type Scream = { play: () -> (), destroy: () -> () }

-- The scream, loaded and waiting, so nothing holds it up when it is needed.
local function prepareScream(): Scream
	local settings = Config.OfficeFromBehind
	local group = Instance.new("SoundGroup")
	group.Name = "Scream"
	group.Volume = settings.ScreamLoudness
	local tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain = settings.ScreamLow
	tone.MidGain = 0
	tone.HighGain = settings.ScreamHigh
	tone.Priority = 3
	tone.Parent = group
	ObserverLaugh.addEcho(group)
	-- Keeps them together under one ceiling, so it shocks without hurting.
	local limit = Instance.new("CompressorSoundEffect")
	limit.Threshold = -7
	limit.Ratio = 20
	limit.Attack = 0.002
	limit.Release = 0.2
	limit.GainMakeup = 0
	limit.Parent = group
	group.Parent = SoundService
	local sounds: { Sound } = {}
	for index, layer in settings.ScreamSounds do
		local sound = Instance.new("Sound")
		sound.SoundId = `rbxassetid://{layer.Id}`
		sound.Volume = layer.Volume
		sound.PlaybackSpeed = layer.Speed
		sound.SoundGroup = group
		sound.Parent = group
		sounds[index] = sound
	end
	local wasPlayed = false
	local scream = {}
	function scream.play()
		wasPlayed = true
		for index, sound in sounds do
			sound:Play()
			sound.TimePosition = settings.ScreamSounds[index].Start
			-- Cut off with the picture. Only its echo is left to ring.
			task.delay(settings.ScreamLead + settings.ScreamSeconds, function()
				TweenService:Create(sound, TweenInfo.new(0.35), { Volume = 0 }):Play()
			end)
		end
	end
	function scream.destroy()
		task.delay(if wasPlayed then settings.EchoRings else 0, function()
			group:Destroy()
		end)
	end
	return scream
end

type Face = { feed: SecurityFeed.Feed, observer: Observer.Observer }

-- His face, ready but hidden, in front of all six screens.
local function prepareFaces(monitors: Instance): { Face }
	local faces: { Face } = {}
	for index = 1, 6 do
		local feed = SecurityFeed.new((monitors :: any)[`Monitor{index}`], localPlayer:WaitForChild("PlayerGui"), "ScreamFeed")
		feed.gui.Enabled = false
		feed.setLabel("")
		feed.view.Ambient = Color3.fromRGB(150, 150, 150)
		feed.view.LightColor = Color3.fromRGB(120, 120, 120)
		feed.camera.FieldOfView = 54
		local world = Instance.new("WorldModel")
		world.Parent = feed.view
		local observer = Observer.build(CFrame.identity, true)
		observer.model.Parent = world
		table.insert(faces, { feed = feed, observer = observer })
	end
	return faces
end

local function drawFaces(faces: { Face }, seconds: number)
	local settings = Config.OfficeFromBehind
	-- The mouth tears open first, then the head rolls over.
	local open = math.clamp(seconds / 0.14, 0, 1)
	local tilt = math.clamp((seconds - 0.1) / 0.45, 0, 1)
	tilt = 1 - (1 - tilt) ^ 3
	for index, face in faces do
		local shake = (math.noise(seconds * 19, index) * 2) * 0.035
		local pose = ObserverPoses.scream(ObserverPoses.standing(0, tilt * 0.55, 0.2), open + shake * 2)
		face.observer.setPose(pose)
		-- The middle of his face, which gets longer as the mouth opens. He keeps
		-- pushing closer until it is over.
		local middle = face.observer.getHead() * Vector3.new(0, 0.05 - 0.1 * open, -0.3)
		local distance = settings.FaceDistance - 0.16 * math.min(seconds / settings.ScreamSeconds, 1)
		face.feed.camera.CFrame = CFrame.lookAt(middle + Vector3.new(shake, shake, -distance), middle)
		face.feed.stepGrain()
	end
end

-- The security camera's own zoom, not the player's view. 0 is the whole room
-- and 1 is his face.
local function zoomOnFace(feed: SecurityFeed.Feed, eye: CFrame, face: Vector3, amount: number)
	local settings = Config.OfficeFromBehind
	local smooth = amount * amount * (3 - 2 * amount)
	feed.camera.FieldOfView = settings.FieldOfView + (settings.ZoomFieldOfView - settings.FieldOfView) * smooth
	feed.camera.CFrame = eye:Lerp(CFrame.lookAt(eye.Position, face), smooth)
end

-- The camera closes in on him, his head whips round from the person at the
-- desk, and he stares. Returns where his face was.
local function snapToCamera(this: number, live: LiveFeed.LiveFeed, feed: SecurityFeed.Feed, observer: Observer.Observer, eye: CFrame): Vector3
	local settings = Config.OfficeFromBehind
	local begun = os.clock()
	-- A little below his head, to show his shoulders too.
	local face = observer.getHead().Position - Vector3.new(0, 0.7, 0)
	while not isStopped(this) do
		local seconds = os.clock() - begun
		local part = math.clamp((seconds - settings.ZoomSeconds) / settings.SnapSeconds, 0, 1)
		local function between(from: number, to: number): number
			return from + (to - from) * part
		end
		observer.setPose(
			ObserverPoses.standing(
				begun,
				between(0, settings.LookTilt),
				between(settings.Stoop, settings.LookStoop),
				between(settings.WatchDegrees, settings.LookDegrees)
			)
		)
		zoomOnFace(feed, eye, face, math.min(seconds / settings.ZoomSeconds, 1))
		live.step()
		feed.stepGrain()
		if seconds >= settings.ZoomSeconds + settings.SnapSeconds + settings.HoldSeconds then
			break
		end
		RunService.PreRender:Wait()
	end
	return face
end

-- He runs from the doorway straight into the camera. `onNear` is called just
-- before he gets there.
local function runAtCamera(this: number, live: LiveFeed.LiveFeed, feed: SecurityFeed.Feed, observer: Observer.Observer, from: Vector3, eye: CFrame, face: Vector3, onNear: () -> ())
	local settings = Config.OfficeFromBehind
	local toward = Vector3.new(eye.Position.X - from.X, 0, eye.Position.Z - from.Z).Unit
	local facing = CFrame.lookAt(Vector3.zero, toward)
	-- His hips stay level, or every step looks like a hop.
	local drop = -math.huge
	for step = 0, 1, 0.05 do
		drop = math.max(drop, observer.getDrop(ObserverPoses.sprinting(step)))
	end
	observer.setPose(ObserverPoses.sprinting(0), drop)
	observer.moveTo(CFrame.new(from) * facing)
	-- Where his feet must be for his face to end up against the glass.
	local reach = observer.getHead().Position - from
	local last = eye.Position + eye.LookVector * 1.5 - reach
	local begun = os.clock()
	local isNearNow = false
	while not isStopped(this) do
		local seconds = os.clock() - begun
		local part = math.min(seconds / settings.RunSeconds, 1)
		if not isNearNow and seconds >= settings.RunSeconds - settings.ScreamLead then
			isNearNow = true
			onNear()
		end
		-- The camera pulls back as he starts.
		zoomOnFace(feed, eye, face, 1 - math.min(part / 0.5, 1))
		-- He bursts forward. His steps keep pace with the floor.
		local along = part ^ 1.3
		observer.setPose(ObserverPoses.sprinting(along * settings.Strides), drop)
		observer.moveTo(CFrame.new(from:Lerp(last, along)) * facing)
		live.step()
		feed.stepGrain()
		if part >= 1 then
			break
		end
		RunService.PreRender:Wait()
	end
end

-- Every screen: him, then nothing, then the hotel again.
local function screamOnScreens(this: number, faces: { Face })
	local settings = Config.OfficeFromBehind
	for index, face in faces do
		OfficeMonitorController.setCovered(index, true)
		face.feed.gui.Enabled = true
	end
	event:FireServer("Scream")
	local begun = os.clock()
	while not isStopped(this) and os.clock() - begun < settings.ScreamSeconds do
		drawFaces(faces, os.clock() - begun)
		RunService.PreRender:Wait()
	end
	for _, face in faces do
		face.observer.destroy()
		face.feed.view.Visible = false
		face.feed.setLabel("")
		face.feed.setNotice("NO SIGNAL")
		face.feed.setStatic(0.1)
	end
	local deadUntil = os.clock() + settings.DeadSeconds
	while not isStopped(this) and os.clock() < deadUntil do
		for _, face in faces do
			face.feed.stepGrain()
		end
		task.wait(0.12)
	end
end

function handlers.OfficeFromBehind(this)
	local settings = Config.OfficeFromBehind
	local office = (Workspace :: any).Hotel.Office :: Model
	local monitor = (office :: any).Monitors.Monitor5 :: BasePart
	-- High in the far corner, looking back at the desk and the doorway.
	local eye = Instance.new("Model")
	eye:SetAttribute("View", CFrame.lookAt(Vector3.new(3, -12.6, 1010), Vector3.new(-3.4, -15.8, 988)))

	waitUntilUnwatched(this, monitor.Position, 6)
	local feed = SecurityFeed.new(monitor, localPlayer:WaitForChild("PlayerGui"), "OfficeBehind")
	feed.setLabel("OFFICE")
	feed.setStatic(1)
	OfficeMonitorController.setCovered(5, true)
	feed.setNotice("")
	local live = LiveFeed.new(feed, office, eye, settings.Darkest, {
		from = settings.Backlight.From,
		to = settings.Backlight.To,
		light = settings.Backlight.Light,
		ending = settings.Backlight.Ending,
	})
	feed.camera.FieldOfView = settings.FieldOfView
	live.rebuild()
	-- Stooping in the doorway, watching whoever is at the desk.
	local doorway = Vector3.new(0.6, -19.95, 987)
	local stance: LiveFeed.Stance = { stoop = settings.Stoop, look = settings.WatchDegrees, isPale = true, shade = settings.BodyShade }
	local remove, observer = live.addObserver(CFrame.lookAt(doorway, Vector3.new(-5, doorway.Y, 995)), stance)
	local faces = prepareFaces((office :: any).Monitors)
	local scream = prepareScream()
	live.step()
	task.wait(settings.StaticSeconds)
	feed.setStatic(0)

	local isShowing = true
	task.spawn(function()
		while isShowing do
			-- While he runs, runAtCamera draws every frame itself.
			if stance.isHeld then
				task.wait(0.1)
				continue
			end
			live.step()
			feed.stepGrain()
			task.wait(1 / settings.FramesPerSecond)
		end
	end)
	local result = waitForStare(this, monitor.Position, settings.WaitSeconds, settings.StareSeconds, isNear(monitor.Position))
	if result == "caught" then
		stance.isHeld = true
		local view = eye:GetAttribute("View") :: CFrame
		local face = snapToCamera(this, live, feed, observer, view)
		runAtCamera(this, live, feed, observer, doorway, view, face, scream.play)
		feed.gui.Enabled = false
		screamOnScreens(this, faces)
	else
		feed.setStatic(1)
		task.wait(0.25)
	end
	isShowing = false
	scream.destroy()
	remove()
	for index, face in faces do
		face.observer.destroy()
		face.feed.gui:Destroy()
		OfficeMonitorController.setCovered(index, false)
	end
	feed.gui:Destroy()
	eye:Destroy()
	return result ~= "missed"
end

function handlers.AcrossStreet(this)
	local settings = Config.AcrossStreet
	-- On the far pavement, straight across from the doors.
	local at = Vector3.new(-73, -1.05, 989.5)
	local chest = at + Vector3.new(0, 4, 0)
	waitUntilUnwatched(this, chest, 30)
	if isStopped(this) or degreesTo(chest) < Config.Look.AwayDegrees then
		return false
	end
	local figure = Figure.build(CFrame.lookAt(at, Vector3.new(-20, at.Y, 987)), 1)
	figure.Parent = Workspace

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { localPlayer.Character :: Instance }
	local function canSee(): boolean
		-- Through the glass, but not through a wall.
		local from = Workspace.CurrentCamera.CFrame.Position
		for _ = 1, 6 do
			local hit = Workspace:Raycast(from, chest - from, params)
			if not hit then
				return true
			elseif hit.Instance.Transparency < 0.3 then
				return false
			end
			from = hit.Position + (chest - from).Unit * 0.1
		end
		return false
	end
	local wasSeen = waitUntilSeen(this, chest, settings.WaitSeconds, settings.LongestSeconds, canSee)
	-- Never vanishes while they are watching.
	waitUntilUnwatched(this, chest, 60)
	figure:Destroy()
	return wasSeen
end

function handlers.Silence(this)
	local settings = Config.Silence
	HotelAmbienceController.hush(settings.Seconds + 1.5, settings.FadeSeconds)
	task.wait(settings.Seconds)
	if isStopped(this) then
		return true
	end
	local point = Instance.new("Attachment")
	point.WorldCFrame = Workspace.CurrentCamera.CFrame * CFrame.new(0.5, 0, 1.6)
	point.Parent = Workspace.Terrain
	local breath = Instance.new("Sound")
	breath.SoundId = `rbxassetid://{settings.BreathId}`
	breath.Volume = settings.BreathVolume
	breath.PlaybackSpeed = settings.BreathSpeed
	breath.RollOffMinDistance = 5
	breath.RollOffMaxDistance = 20
	breath.Parent = point
	breath:Play()
	-- Stays behind them however they turn, until it is over.
	local following = RunService.PreRender:Connect(function()
		point.WorldCFrame = Workspace.CurrentCamera.CFrame * CFrame.new(0.5, 0, 1.6)
	end)
	task.wait(6)
	following:Disconnect()
	point:Destroy()
	return true
end

-- The crying is heard by everyone, so it does not report back.
local function stopCrying(fadeSeconds: number)
	local old = crying
	crying = nil
	if old then
		if fadeSeconds > 0 then
			TweenService:Create(old.sound, TweenInfo.new(fadeSeconds), { Volume = 0 }):Play()
			task.wait(fadeSeconds)
		end
		old.sound:Destroy()
	end
end

-- Somebody else has just been screamed at. A slow laugh, from far off.
local function playFarLaugh()
	local settings = Config.FarLaugh
	local ear = Workspace.CurrentCamera.CFrame.Position
	local office = Vector3.new(-8, -14, 990) - ear
	local point = Instance.new("Attachment")
	point.WorldPosition = ear + (if office.Magnitude > 1 then office.Unit else Vector3.zAxis) * settings.Distance
	point.Parent = Workspace.Terrain
	-- The echo belongs to the group, so it rings on after the voice has stopped.
	local group = Instance.new("SoundGroup")
	group.Name = "FarLaugh"
	local muffle = Instance.new("EqualizerSoundEffect")
	muffle.HighGain = settings.Muffle
	muffle.MidGain = settings.Muffle / 4
	muffle.LowGain = 2
	muffle.Priority = 3
	muffle.Parent = group
	local echo = Instance.new("EchoSoundEffect")
	echo.Delay = 0.42
	echo.Feedback = 0.48
	echo.WetLevel = -4
	echo.DryLevel = 0
	echo.Priority = 2
	echo.Parent = group
	local hall = Instance.new("ReverbSoundEffect")
	hall.DecayTime = 6
	hall.Density = 1
	hall.Diffusion = 1
	hall.WetLevel = -4
	hall.DryLevel = -4
	hall.Priority = 1
	hall.Parent = group
	group.Parent = SoundService
	for _, voice in settings.Sounds do
		local sound = Instance.new("Sound")
		sound.SoundId = `rbxassetid://{voice.Id}`
		sound.Volume = voice.Volume
		sound.PlaybackSpeed = voice.Speed
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = settings.Distance
		sound.RollOffMaxDistance = settings.Distance * 4
		sound.SoundGroup = group
		sound.Parent = point
		task.delay(voice.After, function()
			sound:Play()
		end)
	end
	-- Long enough for the last echo.
	task.delay(18, function()
		point:Destroy()
		group:Destroy()
	end)
end

local function startCrying(leaf: BasePart)
	stopCrying(0)
	local settings = Config.Crying
	local sound = Instance.new("Sound")
	sound.Name = "Crying"
	sound.SoundId = `rbxassetid://{settings.SoundId}`
	sound.Volume = 0
	sound.PlaybackSpeed = settings.Speed
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = settings.FullDistance
	sound.RollOffMaxDistance = settings.HeardDistance
	local muffle = Instance.new("EqualizerSoundEffect")
	muffle.HighGain = settings.MuffleFar
	muffle.MidGain = settings.MuffleFar / 3
	muffle.LowGain = 0
	muffle.Parent = sound
	sound.Parent = leaf
	sound:Play()
	sound.TimePosition = settings.StartAt
	TweenService:Create(sound, TweenInfo.new(3), { Volume = settings.Volume }):Play()
	crying = { sound = sound, muffle = muffle, leaf = leaf }
	while crying and crying.sound == sound do
		local away = (Workspace.CurrentCamera.CFrame.Position - leaf.Position).Magnitude
		local near = 1 - math.clamp((away - settings.StopDistance) / (settings.Distance.Max - settings.StopDistance), 0, 1)
		local high = settings.MuffleFar + (settings.MuffleNear - settings.MuffleFar) * near
		muffle.HighGain = high
		muffle.MidGain = high / 3
		task.wait(0.1)
	end
end

function ScareController.Start()
	-- So he is never seen half loaded.
	task.spawn(function()
		local sounds = {}
		local ids = {}
		for _, voice in Config.FarLaugh.Sounds do
			table.insert(ids, voice.Id)
		end
		for _, layer in Config.OfficeFromBehind.ScreamSounds do
			table.insert(ids, layer.Id)
		end
		for _, id in ids do
			local sound = Instance.new("Sound")
			sound.SoundId = `rbxassetid://{id}`
			table.insert(sounds, sound)
		end
		ContentProvider:PreloadAsync(sounds)
	end)
	task.spawn(Observer.preload, localPlayer:WaitForChild("PlayerGui"))
	event = ReplicatedStorage:WaitForChild("ScareEvent") :: RemoteEvent
	event.OnClientEvent:Connect(function(name: string, ...)
		if name == "Clear" then
			current += 1
			stopCrying(0)
		elseif name == "Crying" then
			startCrying(...)
		elseif name == "FarLaugh" then
			playFarLaugh()
		elseif name == "CryingStop" then
			local fades: boolean = ...
			stopCrying(if fades then 3 else 0.04)
		elseif handlers[name] then
			local wasSeen = handlers[name](current, ...)
			event:FireServer(name, wasSeen)
		end
	end)
end

return ScareController
