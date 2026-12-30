--!strict
-- The hotel's own failing lights and quiet sounds. Any part with the
-- "FailingLight" tag flickers, along with every light inside it. Runs
-- separately for each player, so two people may not agree on what they saw.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("HotelConfig")).Ambience
local LobbySound = require(Shared:WaitForChild("LobbyConfig")).Sound
local FailingLight = require(script.Parent.Parent:WaitForChild("FailingLight"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local DEAD_GLASS = Color3.fromRGB(52, 46, 38)

type Failing = {
	part: BasePart,
	color: Color3,
	lights: { { light: Light, brightness: number } },
	-- Cloth shades glow through their SurfaceAppearance.
	glows: { { look: SurfaceAppearance, strength: number } },
	getLevel: () -> number,
	offset: number,
}

local HotelAmbienceController = {}

local random = Random.new()
local failing: { Failing } = {}
local room: Sound
local lights: EqualizerSoundEffect
local rain: Sound
local rainTone: EqualizerSoundEffect
-- Where the rain is heard from: the front doors.
local rainAt: BasePart? = nil
local quietUntil = 0

local function add(part: Instance)
	if not part:IsA("BasePart") or not part:IsDescendantOf(Workspace) then
		return
	end
	local entry: Failing = {
		part = part,
		color = part.Color,
		lights = {},
		glows = {},
		getLevel = FailingLight.start(),
		offset = random:NextNumber(10, 500),
	}
	for _, light in part:GetDescendants() do
		if light:IsA("Light") then
			table.insert(entry.lights, { light = light, brightness = light.Brightness })
		elseif light:IsA("SurfaceAppearance") then
			table.insert(entry.glows, { look = light, strength = light.EmissiveStrength })
		end
	end
	table.insert(failing, entry)
end

local function createLoop(id: number, parent: Instance): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = `rbxassetid://{id}`
	sound.Looped = true
	sound.Volume = 0
	sound.Parent = parent
	return sound
end

local function setPlaying(sound: Sound, volume: number)
	if volume > 0 and not sound.IsPlaying then
		sound:Play()
	end
	local tween = TweenService:Create(sound, TweenInfo.new(2), { Volume = volume })
	tween.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and volume == 0 then
			sound:Stop()
		end
	end)
	tween:Play()
end

-- The building settling, somewhere out of sight.
local function creak()
	local point = Instance.new("Part")
	point.Anchored = true
	point.CanCollide = false
	point.CanQuery = false
	point.CanTouch = false
	point.Transparency = 1
	point.Size = Vector3.one
	local angle = random:NextNumber(0, 2 * math.pi)
	local away = random:NextNumber(Config.CreakDistance.Min, Config.CreakDistance.Max)
	point.Position = Workspace.CurrentCamera.CFrame.Position
		+ Vector3.new(math.cos(angle) * away, random:NextNumber(3, 10), math.sin(angle) * away)
	point.Parent = Workspace

	local recording = LobbySound.Ids.Creaks[random:NextInteger(1, #LobbySound.Ids.Creaks)]
	local sound = Instance.new("Sound")
	sound.SoundId = recording.Id
	sound.Volume = recording.Gain * random:NextNumber(Config.CreakVolume.Min, Config.CreakVolume.Max)
	sound.PlaybackSpeed = random:NextNumber(0.8, 1.05)
	sound.RollOffMaxDistance = 120
	sound.Parent = point
	sound:Play()
	task.delay(12, function()
		point:Destroy()
	end)
end

-- The rain has no place in the world, because sounds with one come out far too
-- quiet. It gets its loudness and dullness from the distance to the doors.
local rainShown = 0
local function updateRain(passed: number)
	local at = rainAt
	local far, sameFloor = 1, 0
	if at and HotelController.isInside() then
		local away = at.Position - Workspace.CurrentCamera.CFrame.Position
		far = math.clamp((away.Magnitude - Config.RainFullWithin) / (Config.RainReach - Config.RainFullWithin), 0, 1)
		sameFloor = 1 - math.clamp((math.abs(away.Y) - Config.RainSameFloor.Min) / (Config.RainSameFloor.Max - Config.RainSameFloor.Min), 0, 1)
	end
	local isQuiet = os.clock() < quietUntil
	local goal = if isQuiet then 0 else (Config.RainLeast + (1 - Config.RainLeast) * (1 - far) ^ 2) * sameFloor
	rainShown += (goal - rainShown) * (1 - math.exp(-passed * (if isQuiet then 8 else 1.5)))
	rainTone.HighGain = Config.RainFarHighs * far
	rainTone.MidGain = Config.RainFarHighs * 0.35 * far
	rain.Volume = Config.RainVolume * rainShown
	if rainShown > 0.002 then
		if not rain.IsPlaying and rain.TimeLength > 0 then
			rain:Play()
			-- Everyone hears the same thunder.
			rain.TimePosition = Workspace:GetServerTimeNow() % rain.TimeLength
		end
	elseif rain.IsPlaying then
		rain:Stop()
	end
end

-- Everything goes quiet: the hum, the rain and the building itself.
function HotelAmbienceController.hush(seconds: number, fadeSeconds: number)
	quietUntil = os.clock() + seconds
	TweenService:Create(room, TweenInfo.new(fadeSeconds), { Volume = 0 }):Play()
	task.delay(seconds, function()
		if HotelController.isInside() then
			TweenService:Create(room, TweenInfo.new(2.5), { Volume = Config.RoomVolume }):Play()
		end
	end)
end

function HotelAmbienceController.isQuiet(): boolean
	return os.clock() < quietUntil
end

function HotelAmbienceController.Start()
	for _, part in CollectionService:GetTagged("FailingLight") do
		add(part)
	end
	-- Parts can arrive later, because distant ones are streamed in.
	CollectionService:GetInstanceAddedSignal("FailingLight"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("FailingLight"):Connect(function(part)
		for index, entry in failing do
			if entry.part == part then
				table.remove(failing, index)
				break
			end
		end
	end)

	room = createLoop(Config.RoomId, SoundService)
	lights = Instance.new("EqualizerSoundEffect")
	lights.LowGain, lights.MidGain, lights.HighGain = 0, 0, 0
	lights.Parent = room
	rain = createLoop(Config.RainId, SoundService)
	rainTone = Instance.new("EqualizerSoundEffect")
	rainTone.LowGain = 0
	rainTone.Parent = rain
	-- The entrance is streamed in later, and may come and go.
	local function hearRain(part: Instance)
		if part:IsA("BasePart") and part:IsDescendantOf(Workspace) then
			rainAt = part
		end
	end
	for _, part in CollectionService:GetTagged("RainHeard") do
		hearRain(part)
	end
	CollectionService:GetInstanceAddedSignal("RainHeard"):Connect(hearRain)

	CollectionService:GetInstanceRemovedSignal("RainHeard"):Connect(function(part)
		if part == rainAt then
			rainAt = nil
		end
	end)

	local wasInside = false
	RunService.PreRender:Connect(function(passed)
		local isInside = HotelController.isInside()
		updateRain(passed)
		-- The lights are dead on floor 13, so nothing buzzes there.
		local isBuzzing = Workspace.CurrentCamera.CFrame.Position.Y < Config.NoLightsAbove
		lights.MidGain = if isBuzzing then 0 else -20
		lights.HighGain = if isBuzzing then 0 else -60
		if isInside ~= wasInside then
			wasInside = isInside
			setPlaying(room, if isInside then Config.RoomVolume else 0)
		end
		if not isInside then
			return
		end
		for _, entry in failing do
			local shown = entry.getLevel() * FailingLight.tremble(entry.offset)
			entry.part.Color = DEAD_GLASS:Lerp(entry.color, shown)
			for _, item in entry.lights do
				item.light.Brightness = item.brightness * shown
			end
			for _, item in entry.glows do
				item.look.EmissiveStrength = item.strength * shown
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(math.clamp(-math.log(1 - random:NextNumber()) * Config.CreakAverage, 9, 140))
			if HotelController.isInside() and os.clock() > quietUntil then
				creak()
			end
		end
	end)
end

return HotelAmbienceController
