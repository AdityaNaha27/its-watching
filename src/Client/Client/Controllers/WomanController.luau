--!strict
-- Draws the Woman in White where WomanService says she is: her walk, her bare
-- steps, her humming, and ducking under doorways. WomanGlowController adds the
-- light around her. When she catches this player, it holds their view for about
-- a second while she screams (agreed with the overseer).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Woman
local FirstSight = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).FirstSight
local Woman = require(Client:WaitForChild("Woman"))
local WomanBreath = require(Client:WaitForChild("WomanBreath"))
local WomanScream = require(Client:WaitForChild("WomanScream"))
local WomanTaking = require(Client:WaitForChild("WomanTaking"))
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local WomanController = {}

local FLAT = Vector3.new(1, 0, 1)
-- Further than this nobody can see her through the dust, so she only moves.
local DRAWN_WITHIN = 75
-- Moving further than this at once is being placed.
local JUMP = 12
local HUMS = { Walk = true, Rock = true, Stand = true, Door = true }
-- Where to look for something low over her head: studs ahead of her.
local OVERHEAD = { 2.6, 1.3, 0, -0.9 }

local random = Random.new()
local event: RemoteEvent
local woman: Woman.Woman? = nil
local hum: Sound? = nil
local steps: Sound? = nil

local at = CFrame.identity
local strides, lastStep = 0, 0
local walk, rock, duck, turn, tilt = 0, 0, 0, 0, 0
local run, open, rage, grab, lift = 0, 0, 0, 0, 0
-- What this player hears when she sees them, and when she sees somebody else.
local nearBreath: WomanBreath.Breath? = nil
local farBreath: WomanBreath.Breath? = nil
local tremble: TremoloSoundEffect? = nil
-- Loaded and waiting for the next time.
local nextScream: WomanScream.Scream? = nil
type Catch = { player: Player, her: CFrame, begun: number, view: CFrame, hasScreamed: boolean }
local catching: Catch? = nil
local isHeld = false
-- This player is being pulled out of a hiding place.
type Tear = { begun: number, view: CFrame, spot: Model }
local tearing: Tear? = nil
-- The place she is opening, for everyone who can see it.
local opening: Model? = nil
-- When she began what she is doing now.
local mode = ""
local since = 0

local function ease(now: number, goal: number, rate: number, passed: number): number
	return now + (goal - now) * (1 - math.exp(-rate * passed))
end

local function makeSound(id: number, near: number, far: number, parent: Instance): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = `rbxassetid://{id}`
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = near
	sound.RollOffMaxDistance = far
	sound.Volume = 0
	sound.Parent = parent
	return sound
end

local function remove()
	if woman then
		WomanTaking.letGo()
		woman.destroy()
		woman, hum, steps, farBreath, tremble = nil, nil, nil, nil, nil
		if nearBreath then
			nearBreath.stop()
		end
	end
end

-- This player's own body would be in the way of what they see.
local unseen: { [BasePart]: number } = {}
local function hideBody()
	local character = Players.LocalPlayer.Character
	for _, part in if character then character:GetDescendants() else {} do
		if part:IsA("BasePart") then
			if not unseen[part] then
				unseen[part] = part.LocalTransparencyModifier
			end
			part.LocalTransparencyModifier = 1
		end
	end
end

-- Gives this player their view back, looking away from the lift.
local function letGo()
	catching, tearing = nil, nil
	for part, before in unseen do
		part.LocalTransparencyModifier = before
	end
	table.clear(unseen)
	if not isHeld then
		return
	end
	isHeld = false
	local character = Players.LocalPlayer.Character
	local camera = Workspace.CurrentCamera
	if HotelController.isInside() and character then
		local eyes = character:GetPivot().Position + Vector3.yAxis * 1.5
		camera.CFrame = CFrame.lookAt(eyes, eyes + character:GetPivot().LookVector)
		camera.CameraType = Enum.CameraType.Custom
	end
end

-- 0 up close and 1 far away.
local function getFar(point: Vector3): number
	local distance = (Workspace.CurrentCamera.CFrame.Position - point).Magnitude
	return math.clamp((distance - Config.ScreamFull) / (Config.ScreamFar - Config.ScreamFull), 0, 1)
end

-- Her face comes at whoever she caught, and screams. The others see her hold
-- out her arms and scream at them.
local function drawCatch(body: Woman.Woman, now: Catch)
	local seconds = os.clock() - now.begun
	local isMe = now.player == Players.LocalPlayer
	if not now.hasScreamed then
		now.hasScreamed = true
		local far = if isMe then 0 else getFar(now.her.Position)
		local scream = nextScream or WomanScream.prepare()
		nextScream = nil
		scream.play((1 - far) ^ 1.5, far)
		scream.destroy()
	end
	if not isMe then
		return
	end
	isHeld = true
	if next(unseen) then
		hideBody()
	end
	local face = body.getHead() * Vector3.new(0, 0.12, -0.45)
	local closer = math.clamp(seconds / Config.ScreamSeconds, 0, 1)
	local distance = Config.FaceFrom + (Config.FaceTo - Config.FaceFrom) * closer ^ 0.45
	-- Slightly from below. She is taller.
	local out = (now.her.LookVector * 1 - Vector3.yAxis * 0.16).Unit
	local shaken = Vector3.new(math.noise(seconds * 19, 1), math.noise(seconds * 19, 7), math.noise(seconds * 19, 13)) * 0.09
	local wanted = CFrame.lookAt(face + out * distance + shaken, face + shaken * 0.4)
	local part = math.clamp(seconds / 0.13, 0, 1)
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = now.view:Lerp(wanted, 1 - (1 - part) ^ 3)
end

-- Where the one she has stopped for is hiding.
local function getHidden(): Vector3?
	local name = event:GetAttribute("StragglerSpot")
	for _, spot in CollectionService:GetTagged("HidingSpot") do
		if spot.Name == name then
			return (spot:GetAttribute("Eye") :: CFrame).Position
		end
	end
	return nil
end

local function create(where: CFrame): Woman.Woman
	local body = Woman.build()
	at = where
	walk, rock, duck, turn, tilt = 0, 0, 0, 0, 0
	run, open, rage, grab, lift = 0, 0, 0, 0, 0
	body.moveTo(at)
	body.model.Parent = Workspace
	local mouth = Instance.new("Attachment")
	mouth.Name = "Mouth"
	mouth.Parent = body.model.PrimaryPart
	mouth.WorldPosition = at.Position + Vector3.yAxis * 7.2
	local feet = Instance.new("Attachment")
	feet.Name = "Feet"
	feet.Parent = body.model.PrimaryPart
	local voice = makeSound(Config.HumId, Config.HumNear, Config.HumFar, mouth)
	voice.Looped = true
	voice:Play()
	hum = voice
	local shaking = Instance.new("TremoloSoundEffect")
	shaking.Frequency = 9
	shaking.Depth = 0.75
	shaking.Duty = 0.5
	shaking.Enabled = false
	shaking.Parent = voice
	tremble = shaking
	farBreath = WomanBreath.prepare(mouth)
	steps = makeSound(Config.StepId, 8, Config.StepFar, feet)
	woman = body
	return body
end

-- Whether something over her head is lower than she is tall.
local function isLowAhead(params: RaycastParams): boolean
	for _, ahead in OVERHEAD do
		local from = at * Vector3.new(0, 5, -ahead)
		if Workspace:Raycast(from, Vector3.yAxis * (Woman.Height + 0.25 - 5), params) then
			return true
		end
	end
	return false
end

local function update(passed: number, params: RaycastParams)
	local wanted = event:GetAttribute("At")
	if typeof(wanted) ~= "CFrame" or not HotelController.isInside() then
		remove()
		if catching or tearing then
			letGo()
		end
		return
	end
	local body = woman or create(wanted)
	local before = at.Position
	at = if (wanted.Position - before).Magnitude > JUMP then wanted else at:Lerp(wanted, 1 - math.exp((if mode == "Tear" then -30 else -11) * passed))
	local moved = ((at.Position - before) * FLAT).Magnitude
	if moved > JUMP then
		moved = 0
	end

	local now = event:GetAttribute("Mode") or "Stand"
	if now ~= mode then
		local isMe = event:GetAttribute("Spotted") == Players.LocalPlayer.UserId
		local breath = if isMe then nearBreath else farBreath
		if now == "Spot" and breath then
			local seconds = event:GetAttribute("SpotSeconds") or Config.SpotSeconds
			breath.play(seconds)
			if isMe then
				HotelAmbienceController.hush(seconds, 0.15)
			end
		elseif mode == "Spot" and breath then
			breath.stop()
		end
		if now == "Halt" and WomanTaking.isMine() then
			HotelAmbienceController.hush(Config.Straggler.StillSeconds + Config.Straggler.TurnSeconds + 1, 0.1)
		elseif now == "Crane" then
			WomanTaking.playJoints(body.model.PrimaryPart :: BasePart)
		end
		mode, since = now, os.clock()
	end
	local doing = os.clock() - since
	local pace = moved / math.max(passed, 1e-3)
	walk = ease(walk, math.clamp(pace / (Config.SearchSpeed * 0.8), 0, 1), 7, passed)
	run = ease(run, if mode == "Chase" then 1 else 0, 5, passed)
	open = ease(open, if mode == "Spot" or mode == "Chase" or (mode == "Catch" and lift < 0.01) then 1 else 0, if mode == "Spot" then 2.6 else 5, passed)
	local pose = if mode == "Tear" and opening then WomanTaking.getTearing(opening, doing) else nil
	grab = if pose then pose.grab else ease(grab, 0, 6, passed)
	open = if pose then pose.open else open
	-- She screams with them still in her hands.
	lift = if pose then pose.lift elseif mode == "Catch" then lift else ease(lift, 0, 6, passed)
	tilt = if pose then pose.tilt else tilt
	rage = if pose then pose.scream elseif mode == "Catch" then math.min(rage + passed / 0.09, 1) else ease(rage, 0, 5, passed)
	body.setFace(rage > 0.3)
	strides += moved / (Woman.StepLength + (Woman.RunLength - Woman.StepLength) * run)

	-- Listening, her head tips over. Looking, it goes slowly from side to side.
	local wantTurn, wantTilt = 0, 0
	if mode == "Look" then
		wantTurn = 62 * math.sin(doing * 1.9)
		wantTilt = 6 * math.sin(doing * 1.2)
	elseif mode == "Listen" then
		wantTilt = 19
	elseif mode == "Stand" then
		wantTurn = 14 * math.sin(doing * 0.7)
	end
	if mode == "Crane" then
		-- Only her head, all the way round to whoever is in there.
		local hidden = getHidden()
		if hidden then
			local way = at:VectorToObjectSpace((hidden - at.Position) * FLAT)
			turn = math.deg(math.atan2(-way.X, -way.Z)) * WomanTaking.getTurn(doing)
			wantTilt = 16 * WomanTaking.getTurn(doing)
		end
	else
		turn = ease(turn, wantTurn, if mode == "Tear" or mode == "Halt" then 30 else 5, passed)
	end
	if mode == "Tilt" then
		-- Already so when the light comes on.
		tilt = FirstSight.Tilt + FirstSight.TiltMore * doing
	else
		tilt = ease(tilt, wantTilt, 5, passed)
	end
	rock = ease(rock, if mode == "Rock" then 1 else 0, 2.4, passed)

	local voice = hum
	if voice then
		-- She falls silent when she is listening. That is the thing to notice.
		local isFrantic = mode == "Chase"
		local goal = if isFrantic then Config.FranticVolume elseif HUMS[mode] then Config.HumVolume else 0
		voice.PlaybackSpeed = 1 + (Config.FranticSpeed - 1) * run
		if tremble then
			tremble.Enabled = isFrantic
		end
		local change = Config.HumVolume / Config.HumFadeSeconds * passed * (if isFrantic then 5 else 1)
		-- Cut off the moment she sees someone, and nothing under her scream.
		voice.Volume = if mode == "Catch" or mode == "Spot" or mode == "Halt" or mode == "Crane" or mode == "Tear" then 0 else voice.Volume + math.clamp(goal - voice.Volume, -change, change)
	end
	local foot = steps
	if math.floor(strides) > lastStep then
		lastStep = math.floor(strides)
		if foot and walk > 0.2 then
			foot.Volume = Config.StepVolume * (1 + 2.2 * run) * random:NextNumber(0.8, 1.1)
			foot.PlaybackSpeed = Config.StepSpeed * random:NextNumber(0.92, 1.08)
			foot:Play()
		end
	end

	body.moveTo(at)
	if mode == "Meet" or (at.Position - Workspace.CurrentCamera.CFrame.Position).Magnitude < DRAWN_WITHIN then
		duck = if pose then pose.duck else ease(duck, if isLowAhead(params) then 1 else 0, 8, passed)
		body.setMotion({
			steps = strides,
			walk = walk,
			rock = rock,
			duck = duck,
			run = run,
			open = open,
			grab = grab,
			grip = if pose then pose.grip else 0,
			gripLow = if pose then pose.gripLow else 0,
			lift = lift,
			scream = rage * (0.94 + 0.06 * math.sin(os.clock() * 60)),
			turn = turn,
			tilt = tilt,
			seconds = os.clock() % 1000,
		})
		WomanTaking.head = body.getHead() * Vector3.new(0, 0.1, 0)
	end
	local caught, torn = catching, tearing
	if caught then
		drawCatch(body, caught)
	elseif torn then
		isHeld = true
		hideBody()
		local camera = Workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = WomanTaking.getView(torn.spot, torn.view, at.Position, body.getHead() * Vector3.new(0, 0.12, -0.45), os.clock() - torn.begun)
	end
end

function WomanController.Start()
	event = ReplicatedStorage:WaitForChild("WomanEvent") :: RemoteEvent
	WomanTaking.prepare(event)
	-- Until her pictures arrive she is plain white, so they are fetched long
	-- before anyone can meet her.
	task.spawn(function()
		while not HotelController.isInside() do
			task.wait(1)
		end
		Woman.preload(Players.LocalPlayer:WaitForChild("PlayerGui"))
		nextScream = nextScream or WomanScream.prepare()
		nearBreath = WomanBreath.prepare(SoundService)
	end)
	event.OnClientEvent:Connect(function(action: string, player: Player, where: any)
		if action == "Tear" and HotelController.isInside() then
			opening = where
			WomanTaking.play(where)
			if player == Players.LocalPlayer then
				tearing = { begun = os.clock(), view = Workspace.CurrentCamera.CFrame, spot = where }
			end
			return
		elseif action ~= "Catch" or not HotelController.isInside() then
			return
		end
		local her = where :: CFrame
		local now = { player = player, her = her, begun = os.clock(), view = Workspace.CurrentCamera.CFrame, hasScreamed = false }
		catching, tearing = now, nil
		-- The screen is black by then, and they are in front of the lift.
		task.wait(Config.ScreamSeconds + 0.75)
		if catching == now then
			letGo()
		end
		nextScream = nextScream or WomanScream.prepare()
	end)
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterType = Enum.RaycastFilterType.Include
	local floor = Workspace:WaitForChild("Hotel"):WaitForChild("Floor13")
	params.FilterDescendantsInstances = { floor:WaitForChild("Walls"), floor:WaitForChild("Wreckage") }
	RunService.PreRender:Connect(function(passed: number)
		update(math.min(passed, 0.1), params)
	end)
end

return WomanController
