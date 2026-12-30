--!strict
-- Room 1207 on floor 12: the towels, the dark path and what is burning at the
-- end of it. Moves the firelight, makes the fire louder and clearer the further
-- in this player walks, and makes the wet floor creak and the towels drip.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).TowelRoom
local Flashing = require(script.Parent.Parent:WaitForChild("Flashing"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local TowelRoomController = {}

-- How fast the flames move by themselves. At full speed they were just over the
-- limit for red flashes when seen from right beside them.
local CALM_PACE = 0.65

local random = Random.new()
local group: SoundGroup
local tone: EqualizerSoundEffect
local fires: { Sound } = {}
local level = 0
-- How high the fire is burning. 1 is as usual.
local mood, wantedMood, moodRate = 1, 1, 1
-- How tall the flames may get, whatever the light does.
local tallest = 1
-- How fast they move. Seen from close by, fast flames flash red too often to be
-- safe for people with photosensitive epilepsy.
local pace = CALM_PACE

-- Blows the smoke away, so it does not hang between him and them, or lets it
-- gather again.
function TowelRoomController.setSmoke(isThere: boolean)
	local hotel = Workspace:FindFirstChild("Hotel")
	local haze = hotel and hotel:FindFirstChild("Haze", true)
	if haze and haze:IsA("ParticleEmitter") then
		haze.Enabled = isThere
		if not isThere then
			haze:Clear()
		end
	end
end

-- Makes the fire sink or leap up, over about this many seconds.
-- `flames` keeps the flames themselves lower than the light, and `speed` slows
-- them down.
function TowelRoomController.setFire(height: number, seconds: number, flames: number?, speed: number?)
	tallest = flames or 1
	pace = speed or CALM_PACE
	wantedMood = height
	moodRate = 3 / math.max(seconds, 0.05)
end

local function pick(range: NumberRange): number
	return random:NextNumber(range.Min, range.Max)
end

local function isInRoom(position: Vector3): boolean
	local box = Config.Box
	return position.X > box.Min.X and position.X < box.Max.X
		and position.Y > box.Min.Y and position.Y < box.Max.Y
		and position.Z > box.Min.Z and position.Z < box.Max.Z
end

-- How much of the path is behind this position, from 0 at the door to 1 at the
-- fire. The towels swallow sound, so it follows the path and not a straight line.
local function getProgress(position: Vector3): number
	local flat = Vector3.new(position.X, 0, position.Z)
	local total, best, nearest = 0, 0, math.huge
	for index = 1, #Config.Path - 1 do
		local from, to = Config.Path[index], Config.Path[index + 1]
		local along = math.clamp((flat - from):Dot(to - from) / (to - from):Dot(to - from), 0, 1)
		local away = (flat - from:Lerp(to, along)).Magnitude
		if away < nearest then
			nearest = away
			best = total + (to - from).Magnitude * along
		end
		total += (to - from).Magnitude
	end
	return best / total
end

-- Plain sounds, because placed ones can be silent while the camera is still.
local function play(recording: { Id: number, Start: number, Stop: number, Volume: number }, speed: number)
	local sound = Instance.new("Sound")
	sound.SoundId = `rbxassetid://{recording.Id}`
	sound.Volume = recording.Volume * random:NextNumber(0.7, 1)
	sound.PlaybackSpeed = speed
	sound.PlaybackRegionsEnabled = true
	sound.PlaybackRegion = NumberRange.new(recording.Start, recording.Stop)
	sound.Parent = SoundService
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
end

local function setFire(target: number)
	level += (target - level) * 0.12
	if level < 0.004 then
		for _, fire in fires do
			if fire.IsPlaying then
				fire:Stop()
			end
		end
		return
	end
	for _, fire in fires do
		if not fire.IsPlaying then
			fire:Play()
		end
	end
	group.Volume = Config.FireVolume * level * math.min(mood, 1.6)
	tone.HighGain = Config.FireDullest * (1 - level) + Config.FireSharpest * level
	tone.MidGain = Config.FireDullest / 3 * (1 - level)
end

-- Slow, uneven swaying, never a flash.
local function sway(clock: number, seed: number): number
	if Flashing.isReduced() then
		return 1
	end
	return 1 + 0.16 * math.noise(clock * 1.9, seed) + 0.1 * math.noise(clock * 4.3, seed + 20)
end

local function moveFlames(room: Instance)
	local clearing = room:FindFirstChild("Clearing")
	if not clearing then
		return
	end
	local clock = os.clock()
	local glow = clearing:FindFirstChild("Glow", true)
	if glow and glow:IsA("PointLight") then
		glow.Brightness = Config.Glow * mood * sway(clock, 1)
	end
	for _, name in { "Flames", "Licks", "Sparks" } do
		local flames = clearing:FindFirstChild(name, true)
		if flames and flames:IsA("ParticleEmitter") then
			local usual = flames:GetAttribute("Usual")
			if type(usual) ~= "number" then
				usual = flames.Rate
				flames:SetAttribute("Usual", usual)
			end
			flames.Rate = (usual :: number) * math.min(mood, tallest) * (if Flashing.isReduced() then Flashing.FlamesLeft else 1)
			-- Flames that are going out may hurry, even with less flashing.
			flames.TimeScale = if tallest == 0 then pace elseif Flashing.isReduced() then Flashing.FlameSpeed else pace
		end
	end
	local index = 0
	for _, candle in clearing:GetChildren() do
		local flame = candle:FindFirstChild("Flame")
		if flame and flame:IsA("BasePart") then
			index += 1
			local base = flame:GetAttribute("Base")
			if typeof(base) ~= "CFrame" then
				base = flame.CFrame
				flame:SetAttribute("Base", base)
			end
			local lean = math.noise(clock * 1.4, index * 3.7) * 0.35
			local other = math.noise(clock * 1.1, index * 5.1 + 40) * 0.35
			flame.CFrame = (base :: CFrame) * CFrame.new(0, -0.15, 0) * CFrame.Angles(lean, 0, other) * CFrame.new(0, 0.15, 0)
		end
	end
end

function TowelRoomController.Start()
	group = Instance.new("SoundGroup")
	group.Name = "TowelRoomFire"
	group.Volume = 0
	tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain = 0
	tone.Parent = group
	group.Parent = SoundService
	for _, recording in Config.Fires do
		local fire = Instance.new("Sound")
		fire.SoundId = `rbxassetid://{recording.Id}`
		fire.Volume = recording.Volume
		fire.Looped = true
		fire.SoundGroup = group
		fire.Parent = group
		table.insert(fires, fire)
	end

	local lastSpot: Vector3? = nil
	local walked, nextCreak = 0, pick(Config.CreakEvery)
	local nextDrip = 0
	RunService.Heartbeat:Connect(function(passed)
		mood += (wantedMood - mood) * (1 - math.exp(-moodRate * passed))
		local here = Workspace.CurrentCamera.CFrame.Position
		if not HotelController.isInside() or not isInRoom(here) then
			lastSpot = nil
			setFire(0)
			return
		end
		local hotel = Workspace:FindFirstChild("Hotel")
		local floor = hotel and hotel:FindFirstChild("Floor12")
		local rooms = floor and floor:FindFirstChild("Rooms")
		local room = rooms and rooms:FindFirstChild("Room1207Inside")
		if room then
			moveFlames(room)
		end
		setFire(Config.FireAtDoor + (1 - Config.FireAtDoor) * getProgress(here) ^ Config.FireCurve)

		if lastSpot then
			local step = (here - lastSpot) * Vector3.new(1, 0, 1)
			if step.Magnitude < 3 then
				walked += step.Magnitude
			end
		end
		lastSpot = here
		if walked > nextCreak then
			walked = 0
			nextCreak = pick(Config.CreakEvery)
			play(Config.Creaks[random:NextInteger(1, #Config.Creaks)], random:NextNumber(0.82, 1.08))
		end
		-- Nothing drips where it is burning.
		if os.clock() > nextDrip then
			nextDrip = os.clock() + pick(Config.DripEvery)
			if getProgress(here) < 0.75 then
				play(Config.Drips[random:NextInteger(1, #Config.Drips)], random:NextNumber(0.75, 1.1))
			end
		end
	end)
end

return TowelRoomController
