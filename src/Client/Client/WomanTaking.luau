--!strict
-- What it is like when the Woman in White takes someone out of a hiding place:
-- her joints, how her head comes round, the door bursting, and the view of
-- whoever is inside. WomanController draws her and asks this for the rest.
-- Settings are under Straggler in ScareConfig.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Woman
local Numbers = Config.Straggler
local Times = Numbers.Tear

local WomanTaking = {}

-- Where her head is. WomanController keeps this up to date.
WomanTaking.head = nil :: Vector3?

local SPLINTERS = 26
local random = Random.new()
local event: Instance

local joints: Sound, torn: Sound, grip: Sound, seized: Sound

-- Whether the one she is after is this player.
function WomanTaking.isMine(): boolean
	return event ~= nil and event:GetAttribute("Straggler") == Players.LocalPlayer.UserId
end

-- Whether she has stopped for this player, and has not opened it yet.
function WomanTaking.isOutside(): boolean
	if not event then
		return false
	end
	local mode = event:GetAttribute("Mode")
	return (mode == "Halt" or mode == "Crane") and WomanTaking.isMine()
end

-- How far round her head has come, from 0 to 1. Each joint gives way unevenly.
function WomanTaking.getTurn(seconds: number): number
	local turned = 0
	for _, jerk in Numbers.Jerks do
		local part = math.clamp((seconds - jerk.At) / jerk.Seconds, 0, 1)
		if part > 0 then
			local steps = part * 7
			local whole = math.floor(steps)
			local slipped = (whole + math.clamp((steps - whole) * 2.2, 0, 1)) / 7
			turned += (jerk.To - turned) * math.min(slipped, 1)
		end
	end
	return turned
end

-- In their ears for whoever is inside, and from her for the others.
local function place(sound: Sound, parent: Instance, far: number)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 10
	sound.RollOffMaxDistance = far
	sound.Parent = if WomanTaking.isMine() then SoundService else parent
end

function WomanTaking.playJoints(mouth: Instance)
	place(joints, mouth, 50)
	joints.TimePosition = 0
	joints:Play()
end

-- The sounds outlive her body.
function WomanTaking.letGo()
	if joints then
		joints.Parent = SoundService
	end
end

-- The door goes: the sound, splinters and old dust.
function WomanTaking.burst(spot: Model)
	local outside = spot:GetAttribute("Outside") :: CFrame
	local box = spot.PrimaryPart :: BasePart
	local front = CFrame.new(box.Position + outside.LookVector * (box.Size.Z / 2)) * outside.Rotation
	local where = Instance.new("Attachment")
	where.Parent = Workspace.Terrain
	where.WorldCFrame = front
	Debris:AddItem(where, 4)
	place(torn, where, Numbers.TornFar)
	torn.TimePosition = 0
	torn:Play()
	task.delay(3.5, function()
		torn.Parent = SoundService
	end)

	local sample = spot:FindFirstChild("Board", true)
	for _ = 1, SPLINTERS do
		local chip = Instance.new("WedgePart")
		chip.Size = Vector3.new(random:NextNumber(0.04, 0.12), random:NextNumber(0.25, 1.1), random:NextNumber(0.04, 0.1))
		if sample and sample:IsA("BasePart") then
			chip.Color, chip.Material, chip.MaterialVariant = sample.Color, sample.Material, sample.MaterialVariant
		end
		chip.CanCollide, chip.CanQuery, chip.CanTouch = false, false, false
		chip.CastShadow = false
		chip.CFrame = front * CFrame.new(random:NextNumber(-1.5, 1.5), random:NextNumber(-box.Size.Y, box.Size.Y) * 0.4, 0) * CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), random:NextNumber(0, 6))
		chip.Parent = Workspace
		chip.AssemblyLinearVelocity = front:VectorToWorldSpace(Vector3.new(random:NextNumber(-14, 14), random:NextNumber(4, 18), random:NextNumber(-20, 9)))
		chip.AssemblyAngularVelocity = Vector3.new(random:NextNumber(-25, 25), random:NextNumber(-25, 25), random:NextNumber(-25, 25))
		Debris:AddItem(chip, 0.9)
	end
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(74, 66, 56))
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	dust.Size = NumberSequence.new(1.2, 4)
	dust.Lifetime = NumberRange.new(0.7, 1.5)
	dust.Speed = NumberRange.new(3, 9)
	dust.SpreadAngle = Vector2.new(70, 70)
	dust.LightInfluence = 1
	dust.Enabled = false
	dust.Parent = where
	dust:Emit(22)
end

-- From 0 to 1 between two moments, gently at both ends.
local function glide(begins: number, ends: number, now: number): number
	local part = math.clamp((now - begins) / (ends - begins), 0, 1)
	return part * part * (3 - 2 * part)
end

-- What her body does as she opens it. Her face stays still until her hand comes.
export type Tearing = { grip: number, gripLow: number, open: number, grab: number, lift: number, duck: number, scream: number, tilt: number }
function WomanTaking.getTearing(spot: Model, now: number): Tearing
	local isCrate = spot:GetAttribute("Stance") == "Crouch"
	local holds = glide(0, 0.09, now) * (1 - glide(Times.Rip, Times.Rip + 0.14, now))
	local reaches = glide(Times.Reach, Times.Reach + 0.1, now)
	local lifts = glide(Times.Drag, Times.Lifted, now)
	return {
		grip = if isCrate then 0 else holds,
		gripLow = if isCrate then holds else 0,
		-- Flung apart with the door, and hanging open.
		open = (glide(Times.Rip, Times.Rip + 0.14, now) - 0.6 * glide(Times.Rip + 0.16, Times.Reach, now)) * (1 - reaches),
		grab = reaches,
		lift = lifts,
		duck = (if isCrate then 1.7 else 0.1) * holds + (if isCrate then 1.5 else 0.5) * reaches * (1 - glide(Times.Drag, Times.Out, now)),
		-- Her face goes still again while she lifts them.
		scream = glide(Times.Reach, Times.Reach + 0.16, now) * (1 - glide(Times.Drag + 0.1, Times.Out + 0.1, now)),
		-- Looking them over, for a moment, and once more with their face at hers.
		tilt = 17 * glide(Times.Rip + 0.2, Times.Reach, now) * (1 - reaches) + 15 * glide(Times.Lifted - 0.25, Times.Scream - 0.1, now),
	}
end

-- Where whoever was inside looks from, from when her hands land until she
-- screams. They shrink back and face the door, see it go, and see her standing
-- there. Then they are dragged out and lifted to her face, which is still. `her` is where her feet are.
function WomanTaking.getView(spot: Model, view: CFrame, her: Vector3, face: Vector3, now: number): CFrame
	local isCrate = spot:GetAttribute("Stance") == "Crouch"
	local eye = spot:GetAttribute("Eye") :: CFrame
	local home = eye * (if isCrate then CFrame.new(0, -0.15, 0.8) else CFrame.new(0, 0.1, 0.5))
	local hands = her + Vector3.yAxis * (if isCrate then 3.2 else 5)
	local chest = her + Vector3.yAxis * (if isCrate then 5.9 else 6.2)

	local out = math.clamp((now - Times.Drag) / (Times.Lifted - Times.Drag), 0, 1) ^ 1.7
	local away = ((home.Position - face) * Vector3.new(1, 0, 1)).Unit
	local at = view.Position:Lerp(home.Position, glide(0, 0.16, now))
	-- Her hand comes right at their face.
	at -= eye.RightVector * 0.3 * glide(Times.Reach - 0.1, Times.Reach + 0.1, now)
	at = at:Lerp(face + away * Config.FaceFrom - Vector3.yAxis * 0.3, out)
	local target = hands:Lerp(chest, glide(Times.Rip, Times.Rip + 0.28, now)):Lerp(face, glide(Times.Drag - 0.1, Times.Lifted - 0.1, now))
	-- A knock when her hands land, a big one when it goes, and one when she has them.
	local function knock(when: number, size: number, seconds: number): number
		return if now < when then 0 else size * math.max(1 - (now - when) / seconds, 0) ^ 2
	end
	local size = knock(0, 0.1, 0.2) + knock(Times.Rip, 0.2, 0.35) + knock(Times.Reach + 0.1, 0.16, 0.4)
	local shaken = Vector3.new(math.noise(now * 21, 2), math.noise(now * 21, 8), math.noise(now * 21, 14)) * size * 2
	local wanted = CFrame.lookAt(at + shaken, target + shaken * 0.5)
	local roll = 0.1 * math.sin(math.pi * out) + size * 0.35 * math.sin(now * 24)
	return CFrame.new(wanted.Position) * view.Rotation:Lerp(wanted.Rotation, glide(0, 0.16, now)) * CFrame.Angles(0, 0, roll)
end

-- Her hands land on it, it goes, and she takes hold of them, each with its sound.
function WomanTaking.play(spot: Model)
	local outside = spot:GetAttribute("Outside") :: CFrame
	local where = Instance.new("Attachment")
	where.Parent = Workspace.Terrain
	where.WorldPosition = outside.Position
	Debris:AddItem(where, 6)
	local function start(sound: Sound)
		place(sound, where, 60)
		sound.TimePosition = 0
		sound:Play()
	end
	start(grip)
	task.delay(Times.Rip, function()
		if event:GetAttribute("Mode") == "Tear" then
			WomanTaking.burst(spot)
		end
	end)
	task.delay(Times.Reach, function()
		if event:GetAttribute("Mode") == "Tear" then
			start(seized)
		end
	end)
	task.delay(5, function()
		grip.Parent, seized.Parent = SoundService, SoundService
	end)
end

function WomanTaking.prepare(from: Instance)
	event = from
	local function make(name: string, id: number, volume: number): Sound
		local sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = `rbxassetid://{id}`
		sound.Volume = volume
		sound.Parent = SoundService
		return sound
	end
	joints, torn = make("WomanJoints", Numbers.JointsId, Numbers.JointsVolume), make("TornOpen", Numbers.TornId, Numbers.TornVolume)
	grip, seized = make("DoorGrip", Numbers.GripId, Numbers.GripVolume), make("Seized", Numbers.SeizedId, Numbers.SeizedVolume)
end

return WomanTaking
