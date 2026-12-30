--!strict
-- Plays the short sounds named in HotelConfig.Sound.Effects.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local MusicDuck = require(script.Parent:WaitForChild("MusicDuck"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Sound

type Effect = { Id: number, Start: number, Stop: number, Volume: number, Speed: number?, Boost: number?, Reach: number?, Dip: number? }

local effects: { [string]: Effect } = Config.Effects

local HotelSounds = {}

-- Full loudness within this many studs of a sound that has a Reach.
local FULL_WITHIN = 14

-- Sounds with a place come out far quieter than they should, and not evenly.
-- One with a Reach is played without a place, as loud as its distance allows.
local function getLoudness(parent: Instance, reach: number): number
	if not parent:IsA("BasePart") then
		return 1
	end
	local distance = (Workspace.CurrentCamera.CFrame.Position - parent.Position).Magnitude
	return (1 - math.clamp((distance - FULL_WITHIN) / (reach - FULL_WITHIN), 0, 1)) ^ 2
end

function HotelSounds.getIds(): { number }
	local ids = {}
	for _, effect in effects do
		table.insert(ids, effect.Id)
	end
	return ids
end

local function make(name: string, effect: Effect): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{effect.Id}`
	-- The recordings hold several takes, so only one part is played.
	sound.PlaybackRegionsEnabled = true
	sound.PlaybackRegion = NumberRange.new(effect.Start, effect.Stop)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = Config.HearingDistance
	-- For recordings too quiet for Volume alone. One equalizer adds at most
	-- 10 decibels, so it can take several.
	local boost = effect.Boost or 0
	while boost > 0 do
		local gain = math.min(boost, 10)
		local louder = Instance.new("EqualizerSoundEffect")
		louder.LowGain = gain
		louder.MidGain = gain
		louder.HighGain = gain
		louder.Parent = sound
		boost -= gain
	end
	return sound
end

-- A new sound takes almost half a second to load, even one played before. The
-- ones with a Reach must match what is seen, so they are kept ready.
local ready: { [string]: Sound } = {}
for name, effect in effects do
	if effect.Reach then
		local sound = make(name, effect)
		sound.Parent = SoundService
		ready[name] = sound
	end
end

-- With SoundService as the parent, the sound has no place and no distance.
function HotelSounds.play(name: string, parent: Instance)
	local effect = effects[name]
	if not effect then
		warn(`[HotelSounds] No sound called {name}`)
		return
	end
	local sound = ready[name] or make(name, effect)
	sound.Volume = effect.Volume
	sound.PlaybackSpeed = (effect.Speed or 1) * (0.97 + math.random() * 0.06)
	if effect.Reach then
		sound.Volume *= getLoudness(parent, effect.Reach)
	else
		sound.Parent = parent
		sound.Ended:Once(function()
			sound:Destroy()
		end)
	end
	sound:Play()
	-- A scare. The music gives way to it, for whoever is near enough to hear.
	if effect.Dip and getLoudness(parent, effect.Reach or Config.HearingDistance) > 0.05 then
		MusicDuck.dip(name, 0.3, effect.Dip)
	end
end

return HotelSounds
