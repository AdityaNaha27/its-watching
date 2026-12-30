--!strict
-- Draws what TowelRoomService decides in room 1207: the fire sinking, the wall
-- of towels bursting, the Observer screaming, and his slow walk after everyone.
-- The one time the game moves a player's view is here: while he holds them up to
-- his face, for about two seconds.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AllScares = require(Shared:WaitForChild("ScareConfig"))
local Config = AllScares.Room1207
local Room = require(Shared:WaitForChild("HotelConfig")).TowelRoom
local HotelSounds = require(Client:WaitForChild("HotelSounds"))
local Observer = require(Client:WaitForChild("Observer"))
local ObserverPoses = require(Client:WaitForChild("ObserverPoses"))
local ObserverScream = require(Client:WaitForChild("ObserverScream"))
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local TowelRoomController = require(script.Parent:WaitForChild("TowelRoomController"))

local TowelRoomScareController = {}

local FLAT = Vector3.new(1, 0, 1)
local GRAVITY = 34

local random = Random.new()
local event: RemoteEvent
-- Goes up when everything must stop, such as at the end of a shift.
local current = 0
local isWalking = false
local scream: ObserverScream.Scream? = nil
local observer: Observer.Observer? = nil
-- The next shriek into somebody's face, loaded and waiting.
local grabScream: ObserverScream.Scream? = nil
type Grab = { player: Player, him: CFrame, begun: number, view: CFrame, hasShrieked: boolean }
local grab: Grab? = nil
-- This player's view is being held.
local isHeld = false
-- How low he is bent, from 0 to 1. The towels over the path are lower than he is.
local stoop = 0
-- Undoes everything done to the room, in this player's copy of it.
local undo: { () -> () } = {}

local function getRoom(): Instance?
	local hotel = Workspace:FindFirstChild("Hotel")
	local floor = hotel and hotel:FindFirstChild("Floor12")
	local rooms = floor and floor:FindFirstChild("Rooms")
	return rooms and rooms:FindFirstChild("Room1207Inside")
end

-- 0 up close and 1 far away.
local function getFar(point: Vector3): number
	local distance = (Workspace.CurrentCamera.CFrame.Position - point).Magnitude
	return math.clamp((distance - Config.ScreamFull) / (Config.ScreamFar - Config.ScreamFull), 0, 1)
end

-- Plain sounds, because placed ones can be silent while the camera is still.
local function playPlain(id: number, from: number, to: number, volume: number, speed: number)
	local sound = Instance.new("Sound")
	sound.SoundId = `rbxassetid://{id}`
	sound.Volume = volume
	sound.PlaybackSpeed = speed
	sound.PlaybackRegionsEnabled = true
	sound.PlaybackRegion = NumberRange.new(from, to)
	sound.Parent = SoundService
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
end

-- Slow steps on the wet boards, behind someone who will not go on.
local function nudge()
	local this = current
	for step = 1, 4 do
		if this ~= current then
			return
		end
		local creak = Room.Creaks[random:NextInteger(1, #Room.Creaks)]
		playPlain(creak.Id, creak.Start, creak.Stop, 0.5 + 0.35 * step, 0.62)
		local settings = AllScares.Window
		playPlain(settings.StepId, 0.05, 0.4, 0.2 + 0.18 * step, 0.7)
		task.wait(0.85)
	end
end

-- Towels ---------------------------------------------------------------------

local function throwTowel(template: BasePart, from: Vector3, velocity: Vector3)
	local this = current
	local towel = template:Clone()
	towel.Name = "Thrown"
	towel:ClearAllChildren()
	towel.Anchored = true
	towel.CanCollide = false
	towel.CanQuery = false
	towel.CanTouch = false
	towel.Transparency = 0
	towel.Size *= random:NextNumber(0.9, 1.5)
	towel.Parent = Workspace
	table.insert(undo, function()
		towel:Destroy()
	end)
	local turn = CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), random:NextNumber(0, 6))
	local spin = Vector3.new(random:NextNumber(-7, 7), random:NextNumber(-5, 5), random:NextNumber(-7, 7))
	local lies = CFrame.Angles(0, random:NextNumber(0, 6), 0)
	local floor = Config.Middle.Y + towel.Size.Y / 2
	local begun = os.clock()
	while this == current do
		local seconds = os.clock() - begun
		local at = from + velocity * seconds - Vector3.yAxis * GRAVITY / 2 * seconds * seconds
		-- The walls hold it in.
		local out = (at - Config.Middle) * FLAT
		if out.Magnitude > Config.OpeningRadius + 0.5 then
			out = out.Unit * (Config.OpeningRadius + 0.5)
			at = Vector3.new(Config.Middle.X + out.X, at.Y, Config.Middle.Z + out.Z)
		end
		if at.Y <= floor and seconds > 0.1 then
			towel.CFrame = CFrame.new(at.X, floor, at.Z) * lies
			return
		end
		-- It straightens out as it comes down.
		local near = math.clamp((at.Y - floor) / 1.5, 0, 1)
		local tumbling = turn * CFrame.Angles(spin.X * seconds, spin.Y * seconds, spin.Z * seconds)
		towel.CFrame = CFrame.new(at) * lies:Lerp(tumbling, near)
		RunService.PreRender:Wait()
	end
end

local function getLooseTowel(room: Instance): BasePart?
	local loose = room:FindFirstChild("Loose")
	for _, towel in if loose then loose:GetChildren() else {} do
		-- A grey one. Black ones are made of two layers.
		if towel.Name == "Scattered" and towel:IsA("BasePart") and not towel:FindFirstChild("Cloth") then
			return towel
		end
	end
	return nil
end

-- A ragged hole with nothing but black behind it. The unseen solid blocks stay
-- where they are, so nobody can walk out of the room through it.
local function tearHole(room: Instance, hole: Vector3)
	local walls = room:FindFirstChild("Walls")
	for _, part in if walls then walls:GetChildren() else {} do
		if not part:IsA("BasePart") or part.Name == "Solid" then
			continue
		end
		local isMiddle = math.abs(part.Position.Y - 124.5) < 1
		local away = ((part.Position - hole) * FLAT).Magnitude
		if part.Name == "Towels" then
			if away < Config.HoleRadius + (if isMiddle then Config.HoleRagged else 0) then
				part.Transparency = 1
				-- The see-through layer of cloth on black and maroon ones.
				local cloth = part:FindFirstChild("Cloth")
				local usual = if cloth and cloth:IsA("BasePart") then cloth.Transparency else 0
				if cloth and cloth:IsA("BasePart") then
					cloth.Transparency = 1
				end
				table.insert(undo, function()
					part.Transparency = 0
					if cloth and cloth:IsA("BasePart") then
						cloth.Transparency = usual
					end
				end)
			end
		elseif away < Config.HoleRadius + Config.HoleRagged then
			-- The thin dark boards behind the towels.
			part.Transparency = 1
			table.insert(undo, function()
				part.Transparency = 0
			end)
		end
	end
	-- One black sheet right behind the towels, so no wall shows through. Black
	-- Neon is the only finish that stays black in a flashlight's beam.
	local outward = ((hole - Config.Middle) * FLAT).Unit
	local at = Vector3.new(hole.X, 124.5, hole.Z) + outward * 0.75
	local sheet = Instance.new("Part")
	sheet.Name = "HoleBlack"
	sheet.Anchored = true
	sheet.CanCollide, sheet.CanQuery, sheet.CanTouch = false, false, false
	sheet.CastShadow = false
	sheet.Color = Color3.new(0, 0, 0)
	sheet.Material = Enum.Material.Neon
	sheet.Size = Vector3.new((Config.HoleRadius + Config.HoleRagged) * 2 + 2, 9, 0.1)
	sheet.CFrame = CFrame.lookAt(at, at + outward)
	sheet.Parent = Workspace
	table.insert(undo, function()
		sheet:Destroy()
	end)
end

local function burstTowels(room: Instance, hole: Vector3, inward: Vector3)
	tearHole(room, hole)
	local loose = getLooseTowel(room)
	local across = Vector3.yAxis:Cross(inward)
	local function getPush(): Vector3
		return inward * random:NextNumber(6, 19) + across * random:NextNumber(-8, 8) + Vector3.yAxis * random:NextNumber(-1, 8)
	end
	if loose then
		for _ = 1, Config.TowelsThrown do
			local from = hole + Vector3.yAxis * random:NextNumber(1.5, 8) + across * random:NextNumber(-2, 2) + inward * 0.6
			task.spawn(throwTowel, loose, from, getPush())
		end
	end
end

-- Him ------------------------------------------------------------------------

-- `reach` is 1 with both arms thrown out toward them, and 0 with them hanging.
local function placeHands(body: Observer.Observer, at: CFrame, strides: number, reach: number)
	for side = -1, 1, 2 do
		local swing = -math.sin(strides * math.pi + (if side > 0 then 0 else math.pi)) * 0.55
		local hanging = Vector3.new(side * 1.75, 3.15 + 0.1 * math.abs(swing), -1.5 - swing)
		local thrown = Vector3.new(side * 2.5, 7.1, -3.9)
		local wrist = at * hanging:Lerp(thrown, reach)
		local elbow = at * Vector3.new(side * 3.4, 4.6 + 0.6 * reach, 0.8)
		local fingers = at:VectorToWorldSpace(Vector3.new(0, -1, -0.25):Lerp(Vector3.new(0, 0.75, -0.6), reach))
		local palm = at:VectorToWorldSpace(Vector3.new(-side, 0, 0.1):Lerp(Vector3.new(0, -0.5, -1), reach))
		body.reach(if side > 0 then "R" else "L", wrist, elbow, fingers.Unit, palm.Unit)
	end
end

local function getGrabSeconds(): number
	return Config.Grab.LiftSeconds + Config.Grab.HoldSeconds + Config.Grab.ShriekSeconds
end

local function ease(part: number): number
	return 1 - (1 - math.clamp(part, 0, 1)) ^ 3
end

-- Ducks a little before he reaches the path, because his head goes first.
local function updateStoop(at: Vector3, passed: number)
	local isUnderTowels = at.Z < Config.Middle.Z - Config.OpeningRadius + 2.6
	stoop += ((if isUnderTowels then 1 else 0.05) - stoop) * (1 - math.exp(-7 * passed))
end

-- Both hands around whoever he holds.
local function holdBody(body: Observer.Observer, at: CFrame, point: Vector3, part: number)
	for side = -1, 1, 2 do
		local hanging = at * Vector3.new(side * 1.75, 3.15, -1.5)
		local around = point + at:VectorToWorldSpace(Vector3.new(side * 0.95, -1, 0.15))
		local wrist = hanging:Lerp(around, part)
		local elbow = at * Vector3.new(side * 3.6, 5, 0.4)
		local fingers = at:VectorToWorldSpace(Vector3.new(-side * 0.15, 0.35, -1))
		local palm = at:VectorToWorldSpace(Vector3.new(-side, 0, -0.1))
		body.reach(if side > 0 then "R" else "L", wrist, elbow, fingers.Unit, palm.Unit)
	end
end

-- He lifts them, looks at them in silence, and then shrieks into their face.
-- The one he holds sees nothing else. Everyone else sees them hanging there.
local function drawGrab(body: Observer.Observer, now: Grab, at: CFrame)
	local settings = Config.Grab
	local seconds = os.clock() - now.begun
	local lifted = ease(seconds / settings.LiftSeconds)
	local sinceShriek = seconds - settings.LiftSeconds - settings.HoldSeconds
	local open = 0.3 + 0.7 * math.clamp(sinceShriek / 0.09, 0, 1)
	local shaking = if sinceShriek > 0 then 1 else 0
	-- His head rolls over slowly while he looks at them.
	local tilt = 0.5 * math.clamp((seconds - settings.LiftSeconds * 0.6) / settings.HoldSeconds, 0, 1) * (1 - 0.6 * math.clamp(sinceShriek / 0.09, 0, 1))
	local pose = ObserverPoses.walking(0, tilt, stoop, math.sin(seconds * 47) * 3.5 * shaking)
	body.setPose(ObserverPoses.scream(pose, open * (1 - 0.06 * shaking * (1 + math.sin(seconds * 61)))))
	body.moveTo(at)

	-- Lower as the mouth opens, to keep all of his face in view.
	local face = body.getHead() * Vector3.new(0, 0.02 - 0.12 * open, -0.3)
	local drawn = math.clamp((seconds - settings.LiftSeconds * 0.8) / settings.HoldSeconds, 0, 1)
	local distance = settings.HeldAt - (settings.HeldAt - settings.DrawnTo) * drawn * drawn * (3 - 2 * drawn)
	distance -= (settings.DrawnTo - settings.ShriekAt) * ease(sinceShriek / 0.1)
	-- He keeps pushing closer until it is over.
	distance -= 0.1 * math.clamp(sinceShriek / settings.ShriekSeconds, 0, 1)
	local eyes = face + at.LookVector * distance - Vector3.yAxis * 0.1
	if now.player == Players.LocalPlayer then
		isHeld = true
		local jolt = Vector3.new(math.noise(seconds * 17, 1), math.noise(seconds * 17, 9), 0) * 0.07 * shaking
		local camera = Workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = now.view:Lerp(CFrame.lookAt(eyes + jolt, face), lifted)
		eyes = camera.CFrame.Position
	else
		local character = now.player.Character
		local head = character and character:FindFirstChild("Head")
		eyes = if head and head:IsA("BasePart") then head.Position else eyes
	end
	holdBody(body, at, eyes, ease(seconds / 0.16))

	if sinceShriek > -0.05 and not now.hasShrieked then
		now.hasShrieked = true
		local far = if now.player == Players.LocalPlayer then 0 else getFar(at.Position)
		local shout = grabScream or ObserverScream.prepare(settings.ShriekSeconds)
		grabScream = nil
		shout.play(settings.Loudness * (1 - far) ^ 2 + Config.ScreamFarLoudness * far, far)
		shout.destroy()
	end
end

-- Gives this player their view back, in the dark, facing the door of the room.
local function letGo()
	if not isHeld then
		return
	end
	isHeld = false
	local character = Players.LocalPlayer.Character
	if HotelController.isInside() and character then
		local camera = Workspace.CurrentCamera
		camera.CFrame = CFrame.lookAt(character:GetPivot().Position + Vector3.yAxis * 1.5, character:GetPivot().Position + Vector3.new(0, 1.5, 10))
		camera.CameraType = Enum.CameraType.Custom
	end
end

-- Bursts out, screams, and then follows wherever the server puts him.
local function appear(this: number, body: Observer.Observer, hole: Vector3, inward: Vector3)
	local begun = os.clock()
	local lunge, shout = Config.LungeSeconds, Config.LungeSeconds + Config.ScreamSeconds
	local first = CFrame.lookAt(hole, hole + inward)
	local at = first
	local strides, lastStep = 0, 0
	stoop = 0.05
	local lamp = Instance.new("Attachment")
	lamp.Parent = Workspace.Terrain
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(178, 190, 214)
	light.Range = 7
	light.Brightness = Config.FaceLight
	light.Parent = lamp
	while this == current and observer == body do
		local passed = RunService.PreRender:Wait()
		local seconds = os.clock() - begun
		local before = at.Position
		local now = grab
		if now then
			at = at:Lerp(now.him, 1 - math.exp(-16 * passed))
			updateStoop(at.Position, passed)
			drawGrab(body, now, at)
			-- Cold light on his face, from just beside their eyes.
			lamp.WorldPosition = body.getHead().Position + at:VectorToWorldSpace(Vector3.new(0.7, 1, -2.4))
			if os.clock() - now.begun > getGrabSeconds() + 0.35 then
				grab = nil
			end
			continue
		end
		if isWalking then
			local wanted = event:GetAttribute("At")
			if typeof(wanted) == "CFrame" then
				at = at:Lerp(wanted, 1 - math.exp(-9 * passed))
			end
		else
			-- From behind the wall, fast, and slower as he stops.
			local part = math.min(seconds / lunge, 1)
			at = first + inward * (-1.4 + (Config.LungeDistance + 1.4) * (1 - (1 - part) ^ 2))
		end
		local moved = ((at.Position - before) * FLAT).Magnitude
		if isWalking then
			strides += moved / Config.StepLength
		end
		if math.floor(strides) > lastStep then
			lastStep = math.floor(strides)
			local loudness = (1 - getFar(at.Position)) ^ 3
			if loudness > 0.02 then
				playPlain(AllScares.Window.StepId, 0.05, 0.4, 2.2 * loudness, random:NextNumber(0.6, 0.7))
				local creak = Room.Creaks[random:NextInteger(1, #Room.Creaks)]
				playPlain(creak.Id, creak.Start, creak.Stop, 0.9 * loudness, random:NextNumber(0.6, 0.75))
			end
		end

		-- Always at this player, as far as his neck will turn.
		local eyes = at:PointToObjectSpace(Workspace.CurrentCamera.CFrame.Position)
		local look = math.clamp(math.deg(math.atan2(-eyes.X, -eyes.Z)), -55, 55)
		local open = math.clamp(seconds / 0.12, 0, 1)
		if seconds > shout then
			-- His mouth never quite closes again.
			open = 1 - 0.65 * math.clamp((seconds - shout) / 0.7, 0, 1)
		end
		local shaking = if seconds < shout then 0.07 else 0
		local tilt = 0.32 * math.clamp((seconds - 0.3) / 0.8, 0, 1)
		updateStoop(at.Position, passed)
		local pose = ObserverPoses.walking(strides, tilt, stoop, look + math.sin(seconds * 47) * shaking * 60)
		body.setPose(ObserverPoses.scream(pose, open * (1 - shaking + shaking * math.sin(seconds * 60))))
		body.moveTo(at)
		local reach = math.clamp(seconds / 0.12, 0, 1)
		if seconds > shout - 0.2 then
			local part = math.clamp((seconds - shout + 0.2) / 0.9, 0, 1)
			reach = 1 - part * part * (3 - 2 * part)
		end
		placeHands(body, at, strides, reach)
		lamp.WorldPosition = body.getHead().Position + at:VectorToWorldSpace(Vector3.new(0, 0.6, -2.6))
	end
	lamp:Destroy()
end

-- What the server says -------------------------------------------------------

local function clear()
	current += 1
	isWalking = false
	grab = nil
	letGo()
	if grabScream then
		grabScream.destroy()
		grabScream = nil
	end
	if observer then
		observer.destroy()
		observer = nil
	end
	if scream then
		scream.destroy()
		scream = nil
	end
	for _, act in undo do
		act()
	end
	table.clear(undo)
	TowelRoomController.setFire(1, 0.1)
	TowelRoomController.setSmoke(true)
end

local function hush(hole: Vector3)
	local this = current
	TowelRoomController.setFire(Config.HushedFire, 0.7)
	-- Everything ready now, so nothing holds it up.
	if not scream then
		scream = ObserverScream.prepare(Config.LungeSeconds + Config.ScreamSeconds)
	end
	if not observer then
		observer = Observer.build(CFrame.new(hole), false)
	end
	local room = getRoom()
	local towel = room and getLooseTowel(room)
	local far = getFar(hole)
	if far < 0.3 then
		HotelAmbienceController.hush(Config.HushSeconds + 0.3, 0.6)
	end
	task.wait(Config.HushSeconds * 0.42)
	if this ~= current or not towel then
		return
	end
	local inward = ((Config.Middle - hole) * FLAT).Unit
	task.spawn(throwTowel, towel, hole + Vector3.yAxis * 6.4 + inward * 1.1, inward * 1.6)
	task.wait(0.55)
	if this == current and far < 0.3 then
		HotelSounds.play("TowelDrop", SoundService)
	end
end

local function burst(hole: Vector3)
	local inward = ((Config.Middle - hole) * FLAT).Unit
	local far = getFar(hole)
	local shout = scream or ObserverScream.prepare(Config.LungeSeconds + Config.ScreamSeconds)
	scream = shout
	shout.play((1 - far) ^ 2 + Config.ScreamFarLoudness * far, far)
	local near = (1 - far) ^ 2 * Config.BurstLoudness
	for _, layer in Config.Burst do
		playPlain(layer.Id, layer.Start, layer.Stop, layer.Volume * near, layer.Speed)
	end
	TowelRoomController.setFire(Config.FlareFire, 0.35, Config.LowFlames)
	TowelRoomController.setSmoke(false)
	task.delay(Config.ScreamSeconds + Config.StareSeconds, function()
		if observer then
			TowelRoomController.setFire(Config.SettledFire, 2.5, Config.LowFlames)
		end
	end)
	local room = getRoom()
	if room then
		burstTowels(room, hole, inward)
	end
	local body = observer or Observer.build(CFrame.new(hole), false)
	observer = body
	body.model.Parent = Workspace
	appear(current, body, hole, inward)
end

function TowelRoomScareController.Start()
	task.spawn(function()
		-- Kept, not thrown away, or each one would load again when it is needed.
		local kept = Instance.new("Folder")
		kept.Name = "TowelRoomSounds"
		kept.Parent = SoundService
		local sounds = {}
		local ids = { AllScares.Window.StepId }
		for _, layer in Config.Burst do
			table.insert(ids, layer.Id)
		end
		for _, creak in Room.Creaks do
			table.insert(ids, creak.Id)
		end
		for _, id in ids do
			local sound = Instance.new("Sound")
			sound.SoundId = `rbxassetid://{id}`
			sound.Parent = kept
			table.insert(sounds, sound)
		end
		ContentProvider:PreloadAsync(sounds)
	end)

	event = ReplicatedStorage:WaitForChild("TowelRoomEvent") :: RemoteEvent
	event.OnClientEvent:Connect(function(action: string, value: any, him: CFrame?)
		local hole: number? = if type(value) == "number" then value else nil
		if action == "Clear" then
			clear()
		elseif not HotelController.isInside() then
			return
		elseif action == "Nudge" then
			nudge()
		elseif action == "Hush" and hole then
			hush(Config.Holes[hole])
		elseif action == "Calm" then
			TowelRoomController.setFire(1, 1.5)
		elseif action == "Burst" and hole then
			burst(Config.Holes[hole])
		elseif action == "Walk" then
			isWalking = true
			grabScream = ObserverScream.prepare(Config.Grab.ShriekSeconds)
		elseif action == "Grab" and him and observer then
			grab = { player = value, him = him, begun = os.clock(), view = Workspace.CurrentCamera.CFrame, hasShrieked = false }
			HotelSounds.play("WallGrab", SoundService)
			-- Held up in front of the fire, they see nothing but him and flames.
			TowelRoomController.setFire(Config.SettledFire, 0.3, Config.Grab.Flames, Config.Grab.FlameSpeed)
			-- Ready for the next one, if there is one.
			task.delay(getGrabSeconds() + 0.2, function()
				if observer then
					TowelRoomController.setFire(Config.SettledFire, 1.5, Config.LowFlames)
				end
				if isWalking and not grabScream then
					grabScream = ObserverScream.prepare(Config.Grab.ShriekSeconds)
				end
			end)
		elseif action == "Caught" then
			-- Once the screen is black and they are out of the room.
			task.wait(0.55)
			letGo()
		elseif action == "Gone" and observer then
			-- Behind a shut door. The hole and the towels stay as they are.
			observer.destroy()
			observer = nil
			isWalking = false
			grab = nil
		end
	end)
end

return TowelRoomScareController
