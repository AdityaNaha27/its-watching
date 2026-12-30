--!strict
-- Swings every pendulum with the "Pendulum" tag from its pivot, the point it
-- hangs from, and ticks at each end of the swing. Made on each player's own
-- device. The ticks have no place in the world, because sounds with one come
-- out unevenly. They get their loudness from the distance.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Clock
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local TAG = "Pendulum"
-- There and back. The disc must not touch the sides of the case.
local SECONDS = 2
local DEGREES = 3.1
local SEEN_WITHIN = 90

local PendulumController = {}

local hanging: { [PVInstance]: CFrame } = {}

local function add(object: Instance)
	if object:IsA("PVInstance") and object:IsDescendantOf(Workspace) then
		hanging[object] = object:GetPivot()
	end
end

-- One recording holds both: the tick first, and the tock a second later.
local function makeTick(name: string, from: number): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{Config.Id}`
	sound.PlaybackRegionsEnabled = true
	sound.PlaybackRegion = NumberRange.new(from, from + 0.9)
	sound.Parent = SoundService
	return sound
end

local function getLoudness(eyes: Vector3): number
	local loudest = 0
	for _, rest in hanging do
		local away = rest.Position - eyes
		if math.abs(away.Y) < Config.SameFloor then
			local far = math.clamp((away.Magnitude - Config.FullWithin) / (Config.Reach - Config.FullWithin), 0, 1)
			loudest = math.max(loudest, (1 - far) ^ 2)
		end
	end
	return loudest
end

function PendulumController.Start()
	for _, object in CollectionService:GetTagged(TAG) do
		add(object)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(object)
		hanging[object :: PVInstance] = nil
	end)

	local ticks = { [0] = makeTick("ClockTick", 0), [1] = makeTick("ClockTock", 1) }
	local lastEnd = 0
	RunService.PreRender:Connect(function()
		local eyes = Workspace.CurrentCamera.CFrame.Position
		local swings = os.clock() / SECONDS
		local angle = math.rad(DEGREES) * math.sin(swings * 2 * math.pi)
		for object, rest in hanging do
			if (rest.Position - eyes).Magnitude < SEEN_WITHIN then
				object:PivotTo(rest * CFrame.Angles(0, 0, angle))
			end
		end
		-- It is furthest out a quarter and three quarters of the way through.
		local thisEnd = math.floor(swings * 2 + 0.5)
		if thisEnd ~= lastEnd then
			lastEnd = thisEnd
			local loudness = if HotelController.isInside() and not HotelAmbienceController.isQuiet() then getLoudness(eyes) else 0
			if loudness > 0.01 then
				local sound = ticks[thisEnd % 2]
				sound.Volume = Config.Volume * loudness * (0.92 + math.random() * 0.16)
				sound:Play()
			end
		end
	end)
end

return PendulumController
