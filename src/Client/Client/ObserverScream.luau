--!strict
-- The Observer's scream, high and echoing. The monitors and room 1207 use the
-- same one. Its sounds are under OfficeFromBehind in ScareConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).OfficeFromBehind
local ObserverLaugh = require(script.Parent:WaitForChild("ObserverLaugh"))

export type Scream = {
	-- `loudness` is 1 for full. `dullness` is 0 up close and 1 far away.
	play: (loudness: number, dullness: number) -> (),
	destroy: () -> (),
	-- Silence at once, without even an echo.
	cut: () -> (),
}

local ObserverScream = {}

-- Loaded and waiting, so nothing holds it up when it is needed. It has no place
-- in the world, because placed sounds can be silent while the camera is still.
function ObserverScream.prepare(seconds: number): Scream
	local group = Instance.new("SoundGroup")
	group.Name = "Scream"
	group.Volume = Config.ScreamLoudness
	local tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain = Config.ScreamLow
	tone.MidGain = 0
	tone.HighGain = Config.ScreamHigh
	tone.Priority = 3
	tone.Parent = group
	ObserverLaugh.addEcho(group)
	-- Keeps them together under one ceiling, so it shocks without hurting.
	local limit = Instance.new("CompressorSoundEffect")
	limit.Threshold = -7
	limit.Ratio = 20
	limit.Attack = 0.002
	limit.Release = 0.2
	limit.GainMakeup = 0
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
		tone.HighGain = Config.ScreamHigh - 26 * dullness
		for index, sound in sounds do
			sound:Play()
			sound.TimePosition = Config.ScreamSounds[index].Start
			-- Only its echo is left to ring.
			task.delay(seconds, function()
				TweenService:Create(sound, TweenInfo.new(0.35), { Volume = 0 }):Play()
			end)
		end
	end
	function scream.destroy()
		task.delay(if wasPlayed then Config.EchoRings else 0, function()
			group:Destroy()
		end)
	end
	function scream.cut()
		group:Destroy()
	end
	return scream
end

return ObserverScream
