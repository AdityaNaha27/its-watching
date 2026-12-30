--!strict
-- What this player sees and hears of the end of a shift: her humming from the
-- gate that stops dead, the Observer under the light with his words, and the
-- scene at the front door. EndingService says when. The scene holds the view,
-- as agreed with the overseer. Settings are under Ending in ScareConfig.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local ScareConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig"))
local Config = ScareConfig.Ending
local Scene = Config.Scene
local GuestBook = require(Client:WaitForChild("GuestBook"))
local HotelSounds = require(Client:WaitForChild("HotelSounds"))
local LobbySounds = require(Client:WaitForChild("LobbySounds"))
local Interface = require(Client:WaitForChild("Interface"))
local Observer = require(Client:WaitForChild("Observer"))
local ObserverPoses = require(Client:WaitForChild("ObserverPoses"))
local DustyAirController = require(script.Parent:WaitForChild("DustyAirController"))
local FloorThirteenRideController = require(script.Parent:WaitForChild("FloorThirteenRideController"))
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local HotelMenuController = require(script.Parent:WaitForChild("HotelMenuController"))
local JournalController = require(script.Parent:WaitForChild("JournalController"))
local SubtitleController = require(script.Parent:WaitForChild("SubtitleController"))

local EndingController = {}

local AFTER_EVERYTHING = Enum.RenderPriority.Last.Value
local FIELD_OF_VIEW = 70
-- Where the view stands: walking up to the front door, and what it turns to.
local WALK_FROM, WALK_TO = Vector3.new(-18.5, 5.1, 986.2), Vector3.new(-23.6, 5.1, 986.2)
local DOOR = Vector3.new(-28.5, 4.7, 986.2)
local DESK = Vector3.new(24.6, 4.4, 989)
-- Everything of the door on this side of it belongs to the right hand leaf,
-- which hangs from here.
local LEAF_FROM_Z = 985.95
local HINGE = Vector3.new(-28.5, 0, 989.78)
-- What stays of the receptionist when she has his face.
local HER_CLOTHES = { ClothesTop = true, ClothesBottom = true, HairMesh = true }
-- She leans in, in degrees, so her folded hands stay out of the picture.
local LEANS = -34

local screen: ScreenGui
local dark: Frame
local book: GuestBook.GuestBook
local hum: Sound

local him: Observer.Observer? = nil
local himSteps: RBXScriptConnection? = nil

local isPlaying = false
local begun = 0
local hiddenScreens: { ScreenGui } = {}
local hiddenParts: { [any]: boolean } = {}
local leaf: { { part: BasePart, at: CFrame } } = {}
local receptionist: Instance? = nil
local receptionistParent: Instance? = nil
local her: Model? = nil
local face: Observer.Observer? = nil
local herSteps: RBXScriptConnection? = nil
local exposure = 0
local cues: { { at: number, act: () -> () } } = {}
local nextCue = 1

local function smooth(from: number, to: number, value: number): number
	local part = math.clamp((value - from) / (to - from), 0, 1)
	return part * part * (3 - 2 * part)
end

-- Under the light on floor 13 ---------------------------------------------------

local function removeHim()
	if himSteps then
		himSteps:Disconnect()
		himSteps = nil
	end
	if him then
		him.destroy()
		him = nil
	end
end

local function showHim(at: CFrame)
	removeHim()
	local observer = Observer.build(at, false)
	him = observer
	-- He is darker than the dark. A little light on his face alone.
	local spot = Instance.new("Attachment")
	spot.Parent = observer.model:FindFirstChild("RootPart") or observer.model.PrimaryPart
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(196, 190, 176)
	light.Range = 7
	light.Brightness = Config.FaceLight
	light.Shadows = false
	light.Parent = spot
	local since = os.clock()
	local function draw()
		local seconds = os.clock() - since
		local tilt = 0.12 + (Config.Tilt - 0.12) * smooth(0.6, Config.TiltSeconds, seconds)
		observer.setPose(ObserverPoses.standing(seconds, tilt, 0, 0))
		spot.WorldPosition = observer.getHead().Position + at.LookVector * 2.6
	end
	draw()
	observer.model.Parent = Workspace
	himSteps = RunService.PreRender:Connect(draw)
end

-- The scene at the front door ------------------------------------------------------

local function hideScreens()
	for _, gui in Players.LocalPlayer:WaitForChild("PlayerGui"):GetChildren() do
		if gui:IsA("ScreenGui") and gui ~= screen and gui.Name ~= "Subtitles" and gui.Enabled and gui.DisplayOrder < screen.DisplayOrder and gui.DisplayOrder >= 0 then
			gui.Enabled = false
			table.insert(hiddenScreens, gui)
		end
	end
end

-- Wherever they were standing, nobody is in the picture.
local function hidePeople()
	for _, player in Players:GetPlayers() do
		if player.Character then
			for _, thing in player.Character:GetDescendants() do
				if thing:IsA("BasePart") or thing:IsA("Decal") then
					(thing :: any).LocalTransparencyModifier = 1
					hiddenParts[thing] = true
				end
			end
		end
	end
end

-- Someone in her clothes and her hair, with his face, in front of the camera.
local function showHer()
	local template = receptionist
	local eyes = Workspace.CurrentCamera.CFrame.Position
	local toward = ((DESK - eyes) * Vector3.new(1, 0, 1)).Unit
	local observer = Observer.build(CFrame.identity, false, Scene.HeadScale)
	for _, name in { "TorsoSkin", "ArmsSkin", "LegsSkin" } do
		local skin = observer.model:FindFirstChild(name)
		if skin and skin:IsA("BasePart") then
			skin.Transparency = 1
		end
	end
	face = observer
	-- Behind the holes of his eyes, or her neck would show through them.
	local nothing = Instance.new("Part")
	nothing.Name = "Nothing"
	nothing.Shape = Enum.PartType.Ball
	nothing.Size = Vector3.one * 0.42 * Scene.HeadScale
	nothing.Color = Color3.new()
	nothing.Material = Enum.Material.SmoothPlastic
	nothing.Reflectance = 0
	nothing.Anchored = true
	nothing.CanCollide, nothing.CanQuery, nothing.CanTouch, nothing.CastShadow = false, false, false, false
	nothing.Parent = observer.model
	local body: Model? = nil
	local head: BasePart? = nil
	if template and template:IsA("Model") then
		local clone = template:Clone()
		for _, tag in CollectionService:GetTags(clone) do
			CollectionService:RemoveTag(clone, tag)
		end
		for _, thing in clone:GetDescendants() do
			if thing:IsA("BasePart") then
				thing.CanCollide, thing.CanQuery, thing.CanTouch = false, false, false
				if not HER_CLOTHES[thing.Name] then
					thing.Transparency = 1
				end
			elseif thing:IsA("Decal") then
				thing.Transparency = 1
			end
		end
		local headPart = clone:FindFirstChild("Head") :: BasePart
		clone:PivotTo(CFrame.lookAlong(eyes + toward * (Scene.Distance + 1) - Vector3.yAxis * 1.4, -toward))
		clone.Parent = Workspace
		body, head = clone, headPart
		her = clone
	end
	local since = os.clock()
	herSteps = RunService.PreSimulation:Connect(function()
		if not body or not head then
			return
		end
		local waist = body:FindFirstChild("Waist", true) :: any
		if waist then
			waist.Transform = CFrame.Angles(math.rad(LEANS), 0, 0)
		end
		-- However she bends, her head stays where it is wanted.
		local neck = body:FindFirstChild("Neck", true) :: any
		if neck then
			neck.Transform = CFrame.Angles(math.rad(-LEANS), 0, 0)
		end
		local off = eyes + toward * Scene.Distance + Vector3.yAxis * Scene.Higher - head.Position
		if off.Magnitude > 0.02 then
			body:PivotTo(body:GetPivot() + off)
		end
	end)
	RunService:BindToRenderStep("EndingFace", AFTER_EVERYTHING - 1, function()
		local seconds = os.clock() - since
		local at = if head then head.Position else eyes + toward * Scene.Distance
		-- Only her head moves, very slowly.
		local tilt = 14 * smooth(0.5, 4.5, seconds)
		observer.setPose(ObserverPoses.standing(seconds, 0, 0), 0)
		observer.moveTo(CFrame.identity)
		local want = CFrame.lookAlong(at, -toward) * CFrame.Angles(0, 0, math.rad(tilt)) * CFrame.new(0, -0.38, -0.3)
		observer.moveTo(want * observer.getHead():Inverse())
		nothing.CFrame = want * CFrame.new(0, 0.1 * Scene.HeadScale, 0.04 * Scene.HeadScale)
		observer.model.Parent = Workspace
	end)
end

local function removeHer()
	RunService:UnbindFromRenderStep("EndingFace")
	if herSteps then
		herSteps:Disconnect()
		herSteps = nil
	end
	if her then
		her:Destroy()
		her = nil
	end
	if face then
		face.destroy()
		face = nil
	end
end

local function getView(now: number): CFrame
	local walked = smooth(0, Scene.WalksUntil, now)
	local at = WALK_FROM:Lerp(WALK_TO, walked)
	local out, back = CFrame.lookAt(at, DOOR), CFrame.lookAt(at, DESK)
	local _, from = out:ToOrientation()
	local _, to = back:ToOrientation()
	-- Over one shoulder, all the way round.
	local turn = (to - from) % (2 * math.pi)
	local part = smooth(Scene.TurnsAt, Scene.TurnsAt + Scene.TurnSeconds, now)
	return CFrame.new(at) * CFrame.fromOrientation(math.rad(-3) * math.sin(part * math.pi), from + turn * part, 0)
end

local function draw(now: number)
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = getView(now)
	-- Drawn towards the empty place behind the desk.
	local looks = smooth(Scene.TurnsAt + Scene.TurnSeconds * 0.6, Scene.DarkAt, now)
	camera.FieldOfView = if now >= Scene.DarkAt then Scene.FieldOfView else FIELD_OF_VIEW - 34 * looks
	hidePeople()

	local opened = math.rad(Scene.DoorDegrees) * smooth(Scene.DoorFrom, Scene.DoorUntil, now)
	for _, item in leaf do
		item.part.CFrame = CFrame.new(HINGE) * CFrame.Angles(0, opened, 0) * CFrame.new(-HINGE) * item.at
	end

	local cover = 1
	if now < 0.5 then
		cover = smooth(0.15, 0.5, now)
	elseif now >= Scene.DarkAt and now < Scene.LightAt then
		cover = 0
	elseif now >= Scene.BlackAt then
		cover = 0
	end
	dark.BackgroundTransparency = cover
	local shown = smooth(Scene.BookAt, Scene.NamesAt, now) * (1 - smooth(Scene.BookGoesAt, Scene.Seconds - 0.3, now))
	book.draw(now - Scene.NamesAt, 1 - shown)
end

-- `isStillHere` when the way back to the lobby failed.
local function finish(isStillHere: boolean?)
	if not isPlaying then
		return
	end
	if isStillHere then
		LobbySounds.CancelReturn()
	end
	isPlaying = false
	Players.LocalPlayer:SetAttribute("InScene", nil)
	RunService:UnbindFromRenderStep("Ending")
	removeHer()
	Lighting.ExposureCompensation = exposure
	for _, item in leaf do
		item.part.CFrame = item.at
	end
	table.clear(leaf)
	if receptionist and receptionistParent then
		receptionist.Parent = receptionistParent
	end
	receptionist, receptionistParent = nil, nil
	for thing in hiddenParts do
		thing.LocalTransparencyModifier = 0
	end
	table.clear(hiddenParts)
	for _, gui in hiddenScreens do
		gui.Enabled = true
	end
	table.clear(hiddenScreens)
	-- Seen to the end, the lobby comes back as slowly as its music.
	local isAtEnd = not isStillHere and os.clock() - begun > Scene.BookAt
	local camera = Workspace.CurrentCamera
	camera.FieldOfView = FIELD_OF_VIEW
	book.draw(0, 1)
	if HotelController.isInside() then
		camera.CameraType = Enum.CameraType.Custom
	end
	-- The dark lifts, on the lobby or on where they were.
	dark.BackgroundTransparency = 0
	dark.Active = false
	local fade = TweenService:Create(dark, TweenInfo.new(if isAtEnd then Scene.LobbySeconds else 1.2, Enum.EasingStyle.Sine), { BackgroundTransparency = 1 })
	fade.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and not isPlaying then
			screen.Enabled = false
		end
	end)
	fade:Play()
end

local function start(names: { string })
	if isPlaying or not HotelController.isInside() then
		return
	end
	isPlaying = true
	nextCue = 1
	JournalController.close()
	HotelMenuController.close()
	hideScreens()
	Players.LocalPlayer:SetAttribute("InScene", true)
	book.setNames(names)
	exposure = Lighting.ExposureCompensation
	local ground = Workspace:WaitForChild("Hotel"):WaitForChild("GroundFloor")
	receptionist = ground:FindFirstChild("Receptionist")
	if receptionist then
		-- Not there any more, for whoever looks round.
		receptionistParent = receptionist.Parent
		receptionist.Parent = nil
	end
	local entrance = ground:FindFirstChild("Entrance")
	local doors = entrance and entrance:FindFirstChild("Doors")
	for _, part in if doors then doors:GetChildren() else {} do
		if part:IsA("BasePart") and part.Position.Z > LEAF_FROM_Z then
			table.insert(leaf, { part = part, at = part.CFrame })
		end
	end
	local question = Scene.Question:gsub("{([^|}]*)|([^}]*)}", if #names <= 1 then "%1" else "%2")
	cues = {
		{ at = Scene.DoorFrom, act = function()
			HotelSounds.play("Unlock", SoundService)
		end },
		{ at = Scene.DoorFrom + 0.35, act = function()
			HotelSounds.play("DoorCreak", SoundService)
		end },
		{ at = Scene.AsksAt, act = function()
			SubtitleController.whisper(question, Scene.AskSecondsPerLetter, Config.PauseSeconds, Scene.AskHolds)
		end },
		{ at = Scene.TurnsAt, act = function()
			HotelAmbienceController.hush(Scene.Seconds, Scene.TurnSeconds)
		end },
		{ at = Scene.DarkAt + 0.1, act = function()
			Lighting.ExposureCompensation = exposure - Scene.Darker
			showHer()
		end },
		{ at = Scene.AnswersAt, act = function()
			SubtitleController.whisper(Scene.Answer, Scene.AnswerSecondsPerLetter, Scene.AnswerPause, 0)
		end },
		{ at = Scene.BlackAt + 0.1, act = removeHer },
		{ at = Scene.LockAt, act = function()
			-- The front door, from outside of everything.
			HotelSounds.play("Unlock", SoundService)
		end },
		{ at = Scene.BookAt, act = function()
			-- The lobby is on its way back.
			LobbySounds.BeginReturn(Scene.MusicSeconds)
			HotelSounds.play("Paper", SoundService)
		end },
	}
	dark.BackgroundTransparency = 0
	dark.Active = true
	screen.Enabled = true
	begun = os.clock()
	RunService:BindToRenderStep("Ending", AFTER_EVERYTHING, function()
		local now = os.clock() - begun
		while cues[nextCue] and now >= cues[nextCue].at do
			nextCue += 1
			cues[nextCue - 1].act()
		end
		draw(now)
	end)
end

-- Everything else ---------------------------------------------------------------

local function createHum()
	hum = Instance.new("Sound")
	hum.Name = "GateHum"
	hum.SoundId = `rbxassetid://{ScareConfig.Woman.HumId}`
	hum.Looped = true
	hum.Volume = 0
	hum.Parent = SoundService
	-- Down the corridor, and not close enough to see.
	local muffled = Instance.new("EqualizerSoundEffect")
	muffled.LowGain, muffled.MidGain, muffled.HighGain = 0, -3, -12
	muffled.Parent = hum
	local echo = Instance.new("ReverbSoundEffect")
	echo.DecayTime, echo.DryLevel, echo.WetLevel = 3, -4, 0
	echo.Parent = hum
end

function EndingController.Start()
	screen = Interface.createScreen("Ending", 60)
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Enabled = false
	dark = Instance.new("Frame")
	dark.Name = "Dark"
	dark.BackgroundColor3 = Color3.new()
	dark.BorderSizePixel = 0
	dark.Size = UDim2.fromScale(1, 1)
	dark.ZIndex = 20
	-- Taps must not reach what is behind.
	dark.Active = true
	dark.Parent = screen
	book = GuestBook.create(screen)
	createHum()

	local actions: { [string]: (any) -> () } = {
		Hum = function()
			hum.Volume = 0
			hum:Play()
			TweenService:Create(hum, TweenInfo.new(Config.HumFadeSeconds), { Volume = Config.HumVolume }):Play()
		end,
		Silence = function()
			hum:Stop()
		end,
		-- Her toy piano, over and over, until the lift doors have shut.
		Tune = function()
			FloorThirteenRideController.playTune(Config.TuneRunning)
		end,
		TuneNear = function()
			FloorThirteenRideController.setTuneLoudness(1, Config.TuneSwells)
		end,
		Appear = function(at)
			HotelAmbienceController.hush(Config.HushSeconds, 0.5)
			DustyAirController.setThin(true)
			showHim(at)
		end,
		Speak = function(index)
			SubtitleController.whisper(Config.Lines[index], Config.SecondsPerLetter, Config.PauseSeconds, Config.LineHolds)
		end,
		Gone = function()
			FloorThirteenRideController.endTune()
			removeHim()
			DustyAirController.setThin(false)
		end,
		Scene = start,
		SceneOver = function()
			finish(true)
		end,
		Clear = function()
			hum:Stop()
			FloorThirteenRideController.stopNotes()
			removeHim()
			DustyAirController.setThin(false)
			finish()
		end,
	}
	local event = ReplicatedStorage:WaitForChild("EndingEvent") :: RemoteEvent
	event.OnClientEvent:Connect(function(action: string, value: any)
		local act = actions[action]
		if act and (HotelController.isInside() or action == "Clear" or action == "SceneOver") then
			act(value)
		end
	end)
end

return EndingController
