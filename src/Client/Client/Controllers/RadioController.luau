--!strict
-- The old radio on reception's counter. The server says what is on through the
-- `Song` attribute: "Band" or "Alone". Everyone hears the same moment of it.
-- Sounds with a place in the world come out too quiet and unevenly, so these
-- have none, and get their loudness and dullness from the distance.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Radio
local MusicDuck = require(script.Parent.Parent:WaitForChild("MusicDuck"))
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local TAG = "Radio"

local RadioController = {}

type Song = { sound: Sound, volume: number, amount: number }

local radio: BasePart? = nil
local songs: { [string]: Song } = {}
local tone: EqualizerSoundEffect
-- Falls to 0 when the whole building goes quiet.
local presence = 0

local function approach(value: number, goal: number, step: number): number
	return if value < goal then math.min(value + step, goal) else math.max(value - step, goal)
end

-- 0 beside it and 1 at the far ends of the floor, where it is only just heard.
local function getFar(from: Vector3): number
	local distance = (from - (radio :: BasePart).Position).Magnitude
	return math.clamp((distance - Config.FullWithin) / (Config.Reach - Config.FullWithin), 0, 1)
end

-- 1 on its own floor. It dies away on the stairs and as the lift leaves, and
-- other floors never hear it.
local function getSameFloor(from: Vector3): number
	local height = math.abs(from.Y - (radio :: BasePart).Position.Y)
	return 1 - math.clamp((height - Config.SameFloor.Min) / (Config.SameFloor.Max - Config.SameFloor.Min), 0, 1)
end

local function update(passed: number)
	local isOn = radio ~= nil and HotelController.isInside()
	local eyes = Workspace.CurrentCamera.CFrame.Position
	local far = if isOn then getFar(eyes) else 1
	local sameFloor = if isOn then getSameFloor(eyes) else 0
	local isQuiet = HotelAmbienceController.isQuiet()
	presence = approach(presence, if isQuiet or not isOn then 0 else 1, passed / (if isQuiet then Config.HushSeconds else Config.BackSeconds))
	local name = if radio then radio:GetAttribute("Song") or "Band" else "Band"
	local loudness = (Config.Least + (1 - Config.Least) * (1 - far) ^ 1.6) * sameFloor * presence * MusicDuck.getLevel()
	tone.HighGain = Config.FarHighs * far
	tone.MidGain = Config.FarHighs * 0.3 * far
	for key, song in songs do
		song.amount = approach(song.amount, if key == name then 1 else 0, passed / Config.ChangeSeconds)
		local volume = song.volume * song.amount * loudness
		song.sound.Volume = volume
		if volume > 0.001 then
			if not song.sound.IsPlaying and song.sound.TimeLength > 0 then
				song.sound:Play()
				song.sound.TimePosition = Workspace:GetServerTimeNow() % song.sound.TimeLength
			end
		elseif song.sound.IsPlaying then
			song.sound:Stop()
		end
	end
end

function RadioController.Start()
	local group = Instance.new("SoundGroup")
	group.Name = "Radio"
	tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain = 0
	tone.Parent = group
	group.Parent = SoundService
	for name, song in Config.Songs do
		local sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = `rbxassetid://{song.Id}`
		sound.Looped = true
		sound.Volume = 0
		sound.SoundGroup = group
		sound.Parent = group
		songs[name] = { sound = sound, volume = song.Volume, amount = 0 }
	end

	-- It is streamed in later, and may come and go.
	local function add(part: Instance)
		if part:IsA("BasePart") and part:IsDescendantOf(Workspace) then
			radio = part
		end
	end
	for _, part in CollectionService:GetTagged(TAG) do
		add(part)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(part)
		if part == radio then
			radio = nil
		end
	end)
	RunService.Heartbeat:Connect(update)
end

return RadioController
