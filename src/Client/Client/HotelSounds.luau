--!strict
-- Plays the short sounds named in HotelConfig.Sound.Effects.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Sound

type Effect = { Id: number, Start: number, Stop: number, Volume: number, Speed: number? }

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
	sound.Parent = parent
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
end

return HotelSounds
