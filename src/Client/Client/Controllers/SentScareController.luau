--!strict
-- The jumpscare that a teammate has paid for, on this player's own screen.
--
-- Where there is a long clear way, he is really there: the lights die towards
-- them, he stands at the far end, and in the dark he comes running. They can look
-- and walk about until he jumps.
--
-- In a hiding place he comes to the gap and looks in, and then the door flies open.
-- It only does so on this screen.
--
-- Anywhere else everything goes dark and silent, a flashlight stutters on, and he
-- is right there. For that he stands in a black box far above the hotel, and
-- their view is borrowed. The others turn into this if something gets in
-- his way.
--
-- It ends with his face, his scream, and who sent him. Nothing happens to them in
-- the hotel. SentScareService says when. Settings are under SentScare in
-- ScareConfig.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("ScareConfig")).SentScare
local Torch = require(Shared:WaitForChild("HotelConfig")).Flashlight
local Blackout = require(Client:WaitForChild("Blackout"))
local Flashing = require(Client:WaitForChild("Flashing"))
local HotelSounds = require(Client:WaitForChild("HotelSounds"))
local HidingPlace = require(Client:WaitForChild("HidingPlace"))
local Interface = require(Client:WaitForChild("Interface"))
local MusicDuck = require(Client:WaitForChild("MusicDuck"))
local Observer = require(Client:WaitForChild("Observer"))
local ObserverPoses = require(Client:WaitForChild("ObserverPoses"))
local ObserverScream = require(Client:WaitForChild("ObserverScream"))
local SentScareSpace = require(Client:WaitForChild("SentScareSpace"))
local Theme = require(Client:WaitForChild("Theme"))
local FlashlightController = require(script.Parent:WaitForChild("FlashlightController"))
local HidingController = require(script.Parent:WaitForChild("HidingController"))
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local SentScareController = {}

local Corridor = Config.Corridor
local Peek = Config.Hiding
local Breath = require(Shared:WaitForChild("ScareConfig")).Silence
local STEP_ID = require(Shared:WaitForChild("ScareConfig")).Window.StepId
local CLUNK_ID = 9114544104
local FLAT = Vector3.new(1, 0, 1)
local STAGE = CFrame.new(0, 2400, 0)
local BOX = 70
local FIRST, LAST = Enum.RenderPriority.First.Value, Enum.RenderPriority.Last.Value
local BLACK_AT = Config.LungeAt + Config.ScreamSeconds

local event: RemoteEvent
local screen: ScreenGui
local cover: Frame
local line: TextLabel

local stage: Folder? = nil
local him: Observer.Observer? = nil
local scream: ObserverScream.Scream? = nil
local lights: { { light: SpotLight, brightness: number } } = {}
local lamp: BasePart? = nil
local hidden: { ScreenGui } = {}
local isInScene = false
-- Where they were really looking, while the view is borrowed.
local ownView: CFrame? = nil
local ownFieldOfView = 70
local ownFocus = CFrame.identity
-- The door or lid he has opened, and how it was.
local door: { model: Model, closed: CFrame, turn: Vector3 }? = nil
-- People who are not seen while he runs.
local unseen: { BasePart } = {}
-- Goes up with every scare and when one is cut short.
local current = 0

local function smooth(from: number, to: number, value: number): number
	local part = math.clamp((value - from) / (to - from), 0, 1)
	return part * part * (3 - 2 * part)
end

local function makePart(name: string, size: Vector3, at: CFrame, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Color = Color3.new()
	-- Black whatever shines on it.
	part.Material = Enum.Material.Neon
	part.Size = size
	part.CFrame = at
	part.Parent = parent
	return part
end

local function removeStage()
	if him then
		him.destroy()
		him = nil
	end
	if stage then
		stage:Destroy()
		stage = nil
	end
	lamp = nil
	table.clear(lights)
end

-- `isHere` is for the hotel itself, without the black box.
local function build(isHere: boolean)
	removeStage()
	local folder = Instance.new("Folder")
	folder.Name = "SentScare"
	for _, side in if isHere then {} else { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
		for way = -1, 1, 2 do
			makePart("Dark", Vector3.one * BOX - side * (BOX - 1), STAGE * CFrame.new(side * way * BOX / 2), folder)
		end
	end
	local held = makePart("Lamp", Vector3.one * 0.1, STAGE, folder)
	held.Transparency = 1
	lamp = held
	table.clear(lights)
	for _, settings in Torch.Lights do
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Front
		light.Color = settings.Color
		light.Angle = settings.Angle
		light.Range = settings.Range
		light.Shadows = (settings :: any).Shadows == true
		light.Brightness = 0
		light.Parent = held
		table.insert(lights, { light = light, brightness = settings.Brightness })
	end
	local observer = Observer.build(STAGE, false)
	-- Nothing of him is ever in his own way.
	for _, part in observer.model:QueryDescendants("BasePart") do
		(part :: BasePart).CanCollide, (part :: BasePart).CanQuery, (part :: BasePart).CanTouch = false, false, false
	end
	observer.model.Parent = folder
	him = observer
	folder.Parent = Workspace
	stage = folder
end

local function giveBackView()
	local camera = Workspace.CurrentCamera
	if ownView then
		camera.CFrame = ownView
		camera.FieldOfView = ownFieldOfView
		camera.Focus = ownFocus
		ownView = nil
	end
end

local function showPeople()
	for _, part in unseen do
		part.LocalTransparencyModifier = 0
	end
	table.clear(unseen)
end

-- Nobody is there but him. They would be in his way, too.
local function hidePeople()
	showPeople()
	for _, player in Players:GetPlayers() do
		local character = player ~= Players.LocalPlayer and player.Character
		for _, part in if character then character:QueryDescendants("BasePart") else {} do
			if (part :: BasePart).LocalTransparencyModifier == 0 then
				(part :: BasePart).LocalTransparencyModifier = 1
				table.insert(unseen, part :: BasePart)
			end
		end
	end
end

local function showScreens()
	for _, gui in hidden do
		gui.Enabled = true
	end
	table.clear(hidden)
end

-- No words over him, such as what they could use.
local function setInScene(on: boolean)
	local player = Players.LocalPlayer
	if on and not player:GetAttribute("InScene") then
		isInScene = true
		player:SetAttribute("InScene", true)
	elseif not on and isInScene then
		isInScene = false
		player:SetAttribute("InScene", nil)
	end
end

local function hideScreens()
	showScreens()
	setInScene(true)
	for _, gui in Players.LocalPlayer:WaitForChild("PlayerGui"):GetChildren() do
		if gui:IsA("ScreenGui") and gui ~= screen and gui.Enabled and gui.DisplayOrder >= 0 and gui.DisplayOrder < screen.DisplayOrder then
			gui.Enabled = false
			table.insert(hidden, gui)
		end
	end
end

-- The hotel as it was, apart from the black screen.
local function putBack()
	RunService:UnbindFromRenderStep("SentScareReturn")
	RunService:UnbindFromRenderStep("SentScare")
	giveBackView()
	removeStage()
	Blackout.restore()
	FlashlightController.take(nil)
	HidingController.take(false)
	if door then
		door.model:PivotTo(door.closed)
		door = nil
	end
	showPeople()
	showScreens()
	setInScene(false)
	cover.Active = false
end

local function clear()
	current += 1
	putBack()
	if scream then
		scream.destroy()
		scream = nil
	end
	screen.Enabled = false
end

local function isLit(seconds: number): boolean
	local since = seconds - Config.LightAt
	if Flashing.isReduced() then
		return since >= 0
	end
	for _, flicker in Config.Flickers do
		if since >= flicker.From and since < flicker.To then
			return true
		end
	end
	return false
end

-- One picture of him, so many seconds in. On the stage he stays where he is and
-- the view is put in front of him. With `eyesAt`, that is where the view is, and
-- he is put in front of it. `first` is how far away and how high his face was
-- before he jumped.
local function draw(observer: Observer.Observer, seconds: number, eyesAt: CFrame?, first: Vector2?)
	local lunge = math.clamp((seconds - Config.LungeAt) / Config.LungeSeconds, 0, 1) ^ 1.6
	local screamed = seconds - Config.LungeAt - Config.LungeSeconds * 0.5
	local open = math.clamp(screamed / 0.12, 0, 1)
	-- His head tips over while he looks, and rolls the other way as he screams.
	local tilt = 0.25 + 0.5 * smooth(Config.LightAt, Config.LungeAt, seconds)
	tilt += (-0.45 - tilt) * smooth(0.08, 0.6, screamed)
	local shake = if open > 0 then math.noise(seconds * 19, 3.3) * 0.07 else 0
	observer.setPose(ObserverPoses.scream(ObserverPoses.standing(seconds, tilt, 0.55), math.max(open + shake * 2, 0)))
	observer.moveTo(STAGE)
	-- The middle of his face, which gets longer as his mouth opens. The view stays
	-- where it is, and he comes to it.
	local face = observer.getHead() * Vector3.new(0, 0.05 - 0.12 * open, -0.3)
	local stands, rise = Config.StandsAt, 0.3
	if first then
		stands, rise = first.X, first.Y
	end
	local away = stands + (Config.FaceAt - stands) * lunge
	away -= 0.2 * smooth(0, Config.ScreamSeconds, screamed)
	-- He faces -Z. From a little below, because he is taller, until he bends down.
	local eyes = face + Vector3.new(shake, -rise * (1 - lunge) + shake * 0.7, -away)
	local camera = Workspace.CurrentCamera
	-- In the hotel their view is level, and he comes down to it.
	local view = if eyesAt then CFrame.lookAlong(eyes, Vector3.zAxis) else CFrame.lookAt(eyes, face + Vector3.new(0, -0.25 * (1 - lunge), 0))
	if eyesAt then
		local move = eyesAt * view:Inverse()
		observer.moveTo(move * STAGE)
		face, view = move * face, eyesAt
	end
	camera.CFrame = view
	camera.FieldOfView = Config.FieldOfView
	if lamp then
		-- In a crate it would be behind the boards any lower.
		lamp.CFrame = view * CFrame.new(0.5, if door then 0.3 else -0.55, 0.4)
		lamp.CFrame = CFrame.lookAt(lamp.Position, face)
	end
	-- Up close it would bleach him.
	local glow = if isLit(seconds) then Config.Brightness * (1 + (0.5 - 1) * lunge) else 0
	if Flashing.isReduced() then
		glow *= smooth(Config.LightAt, Config.LightAt + 0.3, seconds)
	end
	for _, entry in lights do
		entry.light.Brightness = entry.brightness * glow
	end
end

-- How he jumps at them in the hotel itself: the way he comes from, and how far
-- away and how high his face was. `from` is the view at that moment and `eyes`
-- where it starts back to, if it is not where they are.
type Here = { toward: Vector3, first: Vector2, from: CFrame?, eyes: Vector3? }

-- From the jump, or from the dark before it, to the end.
local function finish(this: number, from: string, startsAt: number, here: Here?)
	hideScreens()
	line.Text = Config.Line:format(from)
	line.TextTransparency = 1
	cover.BackgroundTransparency = if here then 1 else 0
	cover.Active = true
	screen.Enabled = true
	if not here then
		-- Far away from everything.
		build(false)
	end
	FlashlightController.take(false)
	local voice = scream or ObserverScream.prepare(Config.ScreamLead + Config.ScreamSeconds)
	scream = voice
	HotelAmbienceController.hush(BLACK_AT - startsAt + 1, 0.05)
	MusicDuck.dip("SentScare", 0, BLACK_AT - startsAt + 0.5)

	local begun = os.clock() - startsAt
	local hasClicked, hasScreamed, isBlack = startsAt >= Config.LightAt, false, false
	local firstView = here and here.from or Workspace.CurrentCamera.CFrame
	-- Everything else goes on looking from where they really are. Another view is
	-- only put there to be drawn, and on the stage to hear nothing of the hotel.
	RunService:BindToRenderStep("SentScareReturn", FIRST, giveBackView)
	RunService:BindToRenderStep("SentScare", LAST, function()
		local seconds = os.clock() - begun
		local camera = Workspace.CurrentCamera
		ownView, ownFieldOfView, ownFocus = camera.CFrame, camera.FieldOfView, camera.Focus
		if seconds >= BLACK_AT and not isBlack then
			isBlack = true
			TweenService:Create(line, TweenInfo.new(0.35), { TextTransparency = 0 }):Play()
		end
		if him and not isBlack then
			if here then
				-- Their head is turned to him, wherever they were looking.
				local eyes = here.eyes or firstView.Position
				local part = math.clamp((seconds - startsAt) / 0.14, 0, 1)
				if door then
					local turned = door.turn * math.rad(1 - (1 - math.clamp((seconds - startsAt) / 0.12, 0, 1)) ^ 2)
					door.model:PivotTo(door.closed * CFrame.Angles(turned.X, turned.Y, turned.Z))
				end
				draw(him, seconds, firstView:Lerp(CFrame.lookAlong(eyes, here.toward), 1 - (1 - part) ^ 2), here.first)
			else
				draw(him, seconds)
				-- Lights are only drawn around this.
				camera.Focus = STAGE
			end
		end
		cover.BackgroundTransparency = if seconds >= Config.LightAt - 0.02 and not isBlack then 1 else 0
		if not hasClicked and seconds >= Config.LightAt - 0.05 then
			hasClicked = true
			HotelSounds.play("FlashlightOn", SoundService)
		end
		if not hasScreamed and seconds >= Config.LungeAt + Config.LungeSeconds * 0.5 - Config.ScreamLead then
			hasScreamed = true
			voice.play(1, 0)
		end
	end)

	task.wait(BLACK_AT - startsAt + 0.2)
	if this ~= current then
		return
	end
	-- Behind the black.
	putBack()
	cover.BackgroundTransparency = 0
	cover.Active = true
	task.wait(Config.BlackSeconds - 0.2)
	if this ~= current then
		return
	end
	cover.Active = false
	TweenService:Create(cover, TweenInfo.new(Config.FadeSeconds, Enum.EasingStyle.Sine), { BackgroundTransparency = 1 }):Play()
	task.wait(Config.LineHolds)
	if this ~= current then
		return
	end
	event:FireServer("Done")
	TweenService:Create(line, TweenInfo.new(0.7), { TextTransparency = 1 }):Play()
	task.wait(0.8)
	if this == current then
		clear()
	end
end

-- In the hotel -------------------------------------------------------------------

-- Without a place, because sounds with one come out unevenly.
local function playPlain(id: number, from: number, to: number, volume: number, speed: number)
	local sound = Instance.new("Sound")
	sound.SoundId = `rbxassetid://{id}`
	sound.Volume = volume
	sound.PlaybackSpeed = speed * (0.95 + math.random() * 0.1)
	sound.PlaybackRegionsEnabled = true
	sound.PlaybackRegion = NumberRange.new(from, to)
	sound.Parent = SoundService
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
end

local function getRoot(): BasePart?
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function getPeople(): { Instance }
	local people: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(people, player.Character)
		end
	end
	return people
end

-- A way for him to come, if they are free to see it.
local function findWay(): SentScareSpace.Way?
	local root, character = getRoot(), Players.LocalPlayer.Character
	if not root or not character or character:GetAttribute("Hiding") or Interface.hasActiveWindow() or root.Anchored then
		return nil
	end
	local womanEvent = ReplicatedStorage:FindFirstChild("WomanEvent")
	local her = womanEvent and womanEvent:GetAttribute("At")
	return SentScareSpace.find(root.Position, Workspace.CurrentCamera.CFrame.LookVector, getPeople(), if typeof(her) == "CFrame" then her.Position else nil)
end

-- The lights die towards them, he stands at the far end, and he comes running.
-- Returns false if it was cut short.
local function comeRunning(this: number, from: string, way: SentScareSpace.Way)
	local middle, direction = way.middle, way.direction
	local function wait(seconds: number): boolean
		task.wait(seconds)
		return this == current and HotelController.isInside()
	end
	local function isLooking(): boolean
		local look = Workspace.CurrentCamera.CFrame.LookVector * FLAT
		return look.Magnitude > 0.05 and look.Unit:Dot(direction) > math.cos(math.rad(Corridor.SeenDegrees))
	end
	HotelAmbienceController.hush(7, 0.6)
	MusicDuck.dip("SentScare", 0, 9)
	scream = ObserverScream.prepare(Config.ScreamLead + Config.ScreamSeconds)
	build(true)
	local observer = him :: Observer.Observer
	local body = stage :: Folder
	body.Parent = nil
	local facing = CFrame.lookAlong(Vector3.zero, -direction)

	-- From the far end.
	local lamps = Blackout.find(middle + Vector3.yAxis * 6, 90, 9)
	table.sort(lamps, function(a, b)
		return (a.at - middle):Dot(direction) > (b.at - middle):Dot(direction)
	end)
	local far, near = {}, {}
	for _, item in lamps do
		table.insert(if (item.at - middle):Dot(direction) > Corridor.LastWithin then far else near, item)
	end
	local function clunk(at: Vector3)
		local distance = (at - Workspace.CurrentCamera.CFrame.Position).Magnitude
		playPlain(CLUNK_ID, 0.08, 1, Corridor.LampVolume * (0.35 + 0.65 * (1 - math.clamp(distance / 60, 0, 1))), 0.72)
	end
	-- Their own one goes first.
	local character = Players.LocalPlayer.Character
	if character and character:GetAttribute("Flashlight") == true then
		for _ = 1, if #far == 0 then Corridor.TorchFailsAlone else Corridor.TorchFails do
			if Flashing.isReduced() then
				break
			end
			FlashlightController.take(false)
			if not wait(0.06 + math.random() * 0.12) then
				return
			end
			FlashlightController.take(true)
			if not wait(0.12 + math.random() * (if #far == 0 then 0.6 else 0.25)) then
				return
			end
		end
		HotelSounds.play("FlashlightOff", SoundService)
		FlashlightController.take(false)
		if not wait(Corridor.TorchSeconds) then
			return
		end
	end
	local index = 1
	while index <= #far do
		local at = far[index].at
		clunk(at)
		-- Those side by side go together.
		while index <= #far and math.abs((far[index].at - at):Dot(direction)) < 5 do
			Blackout.put(far[index])
			index += 1
		end
		local part = math.min(index / math.max(#far, 1), 1)
		if not wait(Corridor.FirstGap + (Corridor.LastGap - Corridor.FirstGap) * part) then
			return
		end
	end

	-- He waits for them to look.
	local latest = os.clock() + Corridor.TurnSeconds
	while not isLooking() and os.clock() < latest do
		if not wait(0.05) then
			return
		end
	end
	local standsAt = math.min(way.length - 0.5, if middle.Y > SentScareSpace.DustAbove then Corridor.StandsAtInDust else Corridor.StandsAt)
	local stands = middle + direction * standsAt
	if isLooking() then
		-- One light above him tries once more.
		local bulb = Instance.new("Attachment")
		bulb.Position = stands - direction * 3.2 + Vector3.yAxis * 8.6
		bulb.Parent = Workspace.Terrain
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 222, 170)
		light.Range = 17
		light.Brightness = 0
		light.Shadows = true
		light.Parent = bulb
		-- A little on the rest of him, from lower down.
		local low = Instance.new("Attachment")
		low.Position = stands - direction * 3.6 + Vector3.yAxis * 3.8
		low.Parent = Workspace.Terrain
		local fill = light:Clone()
		fill.Range = 9
		fill.Shadows = false
		fill.Parent = low
		body.Parent = Workspace
		local wasLit = false
		local begun = os.clock()
		while os.clock() - begun < Corridor.StandSeconds do
			local seconds = os.clock() - begun
			observer.setPose(ObserverPoses.standing(seconds, 0.1 + 0.6 * smooth(0.5, Corridor.StandSeconds, seconds), 0.1))
			observer.moveTo(CFrame.new(stands) * facing)
			local isNowLit = false
			for _, flicker in Corridor.StandFlickers do
				isNowLit = isNowLit or (seconds >= flicker.From and seconds < flicker.To)
			end
			if Flashing.isReduced() then
				light.Brightness = Corridor.StandLight * smooth(0, 0.4, seconds)
			else
				light.Brightness = if isNowLit then Corridor.StandLight else 0
				if isNowLit and not wasLit then
					playPlain(CLUNK_ID, 0.08, 0.5, Corridor.LampVolume * 0.4, 1.5)
				end
			end
			wasLit = isNowLit
			fill.Brightness = light.Brightness * 0.16
			RunService.PreRender:Wait()
			if this ~= current then
				bulb:Destroy()
				low:Destroy()
				return
			end
		end
		bulb:Destroy()
		low:Destroy()
		body.Parent = nil
		clunk(stands)
	end
	-- The last ones, all at once.
	FlashlightController.take(false)
	if #near > 0 then
		clunk(near[1].at)
	end
	for _, item in near do
		Blackout.put(item)
	end
	hidePeople()
	if not wait(Corridor.StepsAfter) then
		return
	end
	local heardUntil = os.clock() + Corridor.DarkSeconds - Corridor.StepsAfter
	local loudness = 0.3
	while os.clock() < heardUntil do
		playPlain(STEP_ID, 0.05, 0.4, Corridor.StepVolume * loudness, 0.72)
		loudness += 0.07
		if not wait(0.17) then
			return
		end
	end

	-- The flashlight catches him on his way.
	local root = getRoot()
	if not root then
		return
	end
	local people = getPeople()
	local starts = math.max(standsAt * Corridor.CaughtAt, math.min(way.length - 0.5, Corridor.RunsFrom))
	local along = starts
	local speed = math.clamp((along - Corridor.JumpFrom) / Corridor.RunSeconds, Corridor.SlowestSpeed, Corridor.FastestSpeed)
	local drop = -math.huge
	for step = 0, 1, 0.05 do
		drop = math.max(drop, observer.getDrop(ObserverPoses.sprinting(step)))
	end
	body.Parent = Workspace
	HotelSounds.play("FlashlightOn", SoundService)
	local begun = os.clock()
	local strides, lastStep = 0, 0
	local isBlocked = false
	local away = along
	local at = middle + direction * along
	-- Lower and lower, so that his face stays in front of theirs.
	local function pose(where: Vector3, steps: number, distance: number)
		local lean = Corridor.Lean * smooth(starts, Corridor.JumpFrom, distance)
		local bones = ObserverPoses.sprinting(steps)
		bones.Head *= CFrame.Angles(math.rad(lean * 0.8), 0, 0)
		ObserverPoses.scream(bones, 0.35 * smooth(18, 8, distance))
		observer.setPose(bones, drop)
		local sunk = Vector3.yAxis * -Corridor.Sink * smooth(15, Corridor.JumpFrom, distance)
		observer.moveTo(CFrame.new(where + sunk) * facing * CFrame.Angles(math.rad(-lean), 0, 0))
	end
	while true do
		local seconds = os.clock() - begun
		FlashlightController.take(Flashing.isReduced() or seconds < 0.07 or seconds > 0.19)
		-- To where they are now, and not where they were.
		local feet = Vector3.new(root.Position.X, middle.Y, root.Position.Z)
		away = along - (feet - middle):Dot(direction)
		local beside = (feet - middle) - direction * (feet - middle):Dot(direction)
		at = middle + direction * along + beside * smooth(12, 3, away)
		if beside.Magnitude > 6 or not SentScareSpace.isClear(at + Vector3.yAxis * 4.5, root.Position + Vector3.yAxis, people) then
			isBlocked = true
			break
		elseif away <= Corridor.JumpFrom then
			break
		end
		pose(at, strides, away)
		if math.floor(strides) > lastStep then
			lastStep = math.floor(strides)
			playPlain(STEP_ID, 0.05, 0.4, Corridor.StepVolume * (0.3 + 0.7 * (1 - math.clamp(away / starts, 0, 1))), 0.72)
		end
		local passed = RunService.PreRender:Wait()
		if this ~= current or not root.Parent then
			return
		end
		along -= speed * passed
		strides += speed * passed / Corridor.StrideLength
		if seconds > 4 then
			-- They are faster than he is.
			isBlocked = true
			break
		end
	end
	local eyes = Workspace.CurrentCamera.CFrame.Position
	local toward = (at - eyes) * FLAT
	if isBlocked or toward.Magnitude < 0.3 then
		-- Black at once, and then his face comes out of the dark.
		finish(this, from, Config.LightAt - 0.35)
	else
		local face = observer.getHead().Position - eyes
		finish(this, from, Config.LungeAt, { toward = toward.Unit, first = Vector2.new(math.max(face:Dot(toward.Unit), 1.5), face.Y) })
	end
end

-- Whether he can come to where they are hiding.
local function findSpot(): Model?
	local spot = HidingPlace.get()
	local character = Players.LocalPlayer.Character
	if not spot or not character or character:GetAttribute("Caught") or not spot:FindFirstChild("Door") then
		return nil
	end
	local womanEvent = ReplicatedStorage:FindFirstChild("WomanEvent")
	local her = womanEvent and womanEvent:GetAttribute("At")
	if typeof(her) == "CFrame" and (her.Position - spot:GetPivot().Position).Magnitude < Peek.ClearOfHer then
		return nil
	end
	return spot
end

-- They cannot see or hear anything. Then he is at the gap, looking in.
local function lookIn(this: number, from: string, spot: Model)
	local eye = spot:GetAttribute("Eye") :: CFrame
	local isCrate = spot:GetAttribute("Stance") == "Crouch"
	local places = if isCrate then Peek.Crate else Peek.Wardrobe
	local function at(step: Vector3): CFrame
		return eye * CFrame.new(step.X, step.Y, -step.Z)
	end
	HotelAmbienceController.hush(7, 0.1)
	MusicDuck.dip("SentScare", 0, 9)
	HidingController.take(true)
	setInScene(true)
	scream = ObserverScream.prepare(Config.ScreamLead + Config.ScreamSeconds)
	build(true)
	local observer = him :: Observer.Observer
	local body = stage :: Folder
	body.Parent = nil
	for _, item in Blackout.find(eye.Position, 70, 12) do
		Blackout.put(item)
	end
	hidePeople()
	local function isIn(): boolean
		return this == current and HidingPlace.get() == spot
	end
	-- They got out before he came, so he comes out of the dark instead.
	local function giveUp()
		if this == current then
			RunService:UnbindFromRenderStep("SentScareReturn")
			RunService:UnbindFromRenderStep("SentScare")
			giveBackView()
			finish(this, from, Config.LightAt - 0.35)
		end
	end

	local begun = os.clock()
	local steps = 0
	while os.clock() - begun < Peek.DarkSeconds do
		if steps < #Peek.StepsAt and os.clock() - begun >= Peek.StepsAt[steps + 1] then
			steps += 1
			playPlain(STEP_ID, 0.05, 0.4, Peek.StepVolume, 0.6)
		end
		task.wait()
		if not isIn() then
			giveUp()
			return
		end
	end

	local light = Instance.new("SpotLight")
	light.Color = Peek.LightColor
	light.Angle = 120
	light.Range = 12
	light.Shadows = true
	light.Brightness = 0
	local held = makePart("Sight", Vector3.one * 0.1, at(places.Eyes) * CFrame.new(0, 0.2, 0.1), body)
	held.Transparency = 1
	light.Parent = held
	body.Parent = Workspace
	local breath = Instance.new("Sound")
	breath.SoundId = `rbxassetid://{Breath.BreathId}`
	breath.Volume = Breath.BreathVolume * Peek.BreathVolume
	breath.PlaybackSpeed = Breath.BreathSpeed
	breath.Parent = SoundService
	breath:Play()

	local view = eye
	local firstView = Workspace.CurrentCamera.CFrame
	begun = os.clock()
	RunService:BindToRenderStep("SentScareReturn", FIRST, giveBackView)
	RunService:BindToRenderStep("SentScare", LAST, function()
		local seconds = os.clock() - begun
		local camera = Workspace.CurrentCamera
		ownView, ownFieldOfView, ownFocus = camera.CFrame, camera.FieldOfView, camera.Focus
		local moved = smooth(0, Peek.MoveSeconds, seconds)
		observer.setPose(ObserverPoses.scream(ObserverPoses.standing(seconds, 0.2 + 0.35 * moved, 0.55), 0.15))
		observer.moveTo(STAGE)
		local face = observer.getHead() * Vector3.new(0, 0.05, -0.3)
		local wanted = at(places.From:Lerp(places.To, moved)) * CFrame.new(0, 0.008 * math.sin(seconds * 2.3), 0)
		observer.moveTo(wanted * CFrame.lookAlong(face, Vector3.zAxis):Inverse() * STAGE)
		light.Brightness = Peek.Brightness * smooth(0, Peek.LightSeconds, seconds)
		-- Their eyes are drawn to the gap while it is still dark.
		local goal = CFrame.lookAt(at(places.Eyes).Position, at(places.To).Position - Vector3.yAxis * 0.05)
		view = firstView:Lerp(goal, smooth(0, 0.2, seconds))
		camera.CFrame = view
	end)
	while os.clock() - begun < Peek.StareSeconds do
		task.wait()
		if not isIn() then
			breath:Destroy()
			giveUp()
			return
		end
	end
	breath:Destroy()
	RunService:UnbindFromRenderStep("SentScareReturn")
	RunService:UnbindFromRenderStep("SentScare")
	held:Destroy()

	local model = spot:FindFirstChild("Door") :: Model
	door = { model = model, closed = model:GetPivot(), turn = spot:GetAttribute("Swing") :: Vector3 }
	HotelSounds.play("DoorSlam", SoundService)
	local jumpsFrom = at(places.To).Position
	giveBackView()
	finish(this, from, Config.LungeAt, {
		toward = (eye.LookVector * FLAT).Unit,
		first = Vector2.new((jumpsFrom - eye.Position).Magnitude, 0),
		from = view,
		eyes = eye.Position,
	})
end

local function play(from: string)
	clear()
	if not HotelController.isInside() then
		return
	end
	local this = current
	local spot = findSpot()
	if spot then
		lookIn(this, from, spot)
		return
	end
	local way = findWay()
	if way then
		comeRunning(this, from, way)
		return
	end
	HotelSounds.play("FlashlightOff", SoundService)
	finish(this, from, 0)
end

-- For the automatic tests: whether it is on screen, and what it says.
function SentScareController.getState(): { isOn: boolean, text: string }
	return { isOn = screen.Enabled or him ~= nil, text = if screen.Enabled and line.TextTransparency < 0.5 then line.Text else "" }
end

function SentScareController.Start()
	screen = Interface.createScreen("SentScare", 90)
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Enabled = false
	cover = Instance.new("Frame")
	cover.Name = "Cover"
	cover.BackgroundColor3 = Color3.new()
	cover.BorderSizePixel = 0
	cover.Size = UDim2.fromScale(1, 1)
	cover.Parent = screen
	line = Interface.createText("Line", 46, Theme.Bone, screen)
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.fromScale(0.5, 0.5)
	line.Size = UDim2.fromOffset(1500, 60)
	line.TextXAlignment = Enum.TextXAlignment.Center
	Interface.scaleWithScreen(line)
	event = ReplicatedStorage:WaitForChild("SentScareEvent") :: RemoteEvent
	event.OnClientEvent:Connect(function(from: string?)
		if from then
			play(from)
		else
			clear()
		end
	end)
end

return SentScareController
