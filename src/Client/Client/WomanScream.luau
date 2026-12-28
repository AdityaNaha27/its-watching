--!strict
-- The Woman in White's scream, when she catches somebody. One long
-- one of our own, with real women from Pro Sound Effects under it. Its sounds are under Woman in ScareConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Woman

export type Scream = {
	-- `loudness` is 1 for full. `dullness` is 0 up close and 1 far away.
	play: (loudness: number, dullness: number) -> (),
	destroy: () -> (),
}

local WomanScream = {}

-- Loaded and waiting. It has no place in the world, because placed sounds can
-- be silent while the camera is still.
function WomanScream.prepare(): Scream
	local group = Instance.new("SoundGroup")
	group.Name = "WomanScream"
	group.Volume = Config.ScreamLoudness
	local tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain = Config.ScreamLow
	tone.MidGain = 0
	tone.HighGain = Config.ScreamHigh
	tone.Priority = 3
	tone.Parent = group
	local hall = Instance.new("ReverbSoundEffect")
	hall.DecayTime = 3.2
	hall.WetLevel = -9
	hall.DryLevel = 0
	hall.Priority = 2
	hall.Parent = group
	-- Keeps them together under one ceiling, so it shocks without hurting.
	local limit = Instance.new("CompressorSoundEffect")
	limit.Threshold = -7
	limit.Ratio = 20
	limit.Attack = 0.002
	limit.Release = 0.2
	limit.GainMakeup = 0
	limit.Priority = 1
	limit.Parent = group
	group.Parent = SoundService
	local sounds: { Sound } = {}
	for index, layer in Config.ScreamSounds do
		local sound = Instance.new("Sound")
		sound.SoundId = `rbxassetid://{layer.Id}`
		sound.Volume = layer.Volume
		sound.PlaybackSpeed = layer.Speed
		sound.SoundGroup = group
		sound.Parent = group
		sounds[index] = sound
	end
	local wasPlayed = false
	local scream = {}
	function scream.play(loudness: number, dullness: number)
		wasPlayed = true
		group.Volume = Config.ScreamLoudness * loudness
		tone.MidGain = -6 * dullness
		tone.HighGain = Config.ScreamHigh - 24 * dullness
		for index, sound in sounds do
			sound:Play()
			sound.TimePosition = Config.ScreamSounds[index].Start
			task.delay(Config.ScreamSeconds, function()
				TweenService:Create(sound, TweenInfo.new(0.3), { Volume = 0 }):Play()
			end)
		end
	end
	function scream.destroy()
		task.delay(if wasPlayed then 5 else 0, function()
			group:Destroy()
		end)
	end
	return scream
end

return WomanScream
