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

local WomanTaking = {}

-- Where her head is. WomanController keeps this up to date.
WomanTaking.head = nil :: Vector3?

local SPLINTERS = 26
local random = Random.new()
local event: Instance

local joints: Sound, torn: Sound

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

-- Where whoever was inside looks from, until she screams: thrown back by the
-- blow, and then dragged out toward her face.
function WomanTaking.getView(view: CFrame, face: Vector3, seconds: number): CFrame
	local part = math.clamp(seconds / Numbers.TearSeconds, 0, 1)
	local away = face - view.Position
	local back = -0.28 * math.sin(math.clamp(part / 0.3, 0, 1) * math.pi)
	local drag = math.clamp((part - 0.35) / 0.65, 0, 1)
	local at = view.Position + away.Unit * (back + math.max(away.Magnitude - Config.FaceFrom, 0) * drag ^ 2)
	local shake = 0.16 * (1 - part) + 0.05
	local shaken = Vector3.new(math.noise(seconds * 23, 2), math.noise(seconds * 23, 8), math.noise(seconds * 23, 14)) * shake * 2
	local wanted = CFrame.lookAt(at + shaken, face)
	return CFrame.new(wanted.Position) * view.Rotation:Lerp(wanted.Rotation, math.clamp(part / 0.25, 0, 1)) * CFrame.Angles(0, 0, 0.16 * math.sin(seconds * 21) * (1 - part))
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
end

return WomanTaking
