--!strict
-- Plays the short sounds named in HotelConfig.Sound.Effects.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Sound

type Effect = { Id: number, Start: number, Stop: number, Volume: number, Speed: number?, Boost: number? }

local effects: { [string]: Effect } = Config.Effects

local HotelSounds = {}

function HotelSounds.getIds(): { number }
	local ids = {}
	for _, effect in effects do
		table.insert(ids, effect.Id)
	end
	return ids
end

-- With SoundService as the parent, the sound has no place and no distance.
function HotelSounds.play(name: string, parent: Instance)
	local effect = effects[name]
	if not effect then
		warn(`[HotelSounds] No sound called {name}`)
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{effect.Id}`
	sound.Volume = effect.Volume
	sound.PlaybackSpeed = (effect.Speed or 1) * (0.97 + math.random() * 0.06)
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
	sound.Parent = parent
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
end

return HotelSounds
