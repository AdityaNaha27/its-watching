--!strict
-- The Observer's laugh, the same wherever he is heard. One man's breathless
-- laugh at three speeds at once, repeating and ringing on as if in a huge empty
-- place. Every number is under Laugh in ScareConfig.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Laugh

local ObserverLaugh = {}

local isLoaded = false

-- Kept, not thrown away, or it would load again when it is needed.
function ObserverLaugh.preload()
	if isLoaded then
		return
	end
	isLoaded = true
	local kept = Instance.new("Folder")
	kept.Name = "LaughSounds"
	kept.Parent = SoundService
	local sounds = {}
	for _, layer in Config.Layers do
		local sound = Instance.new("Sound")
		sound.SoundId = `rbxassetid://{layer.Id}`
		sound.Parent = kept
		table.insert(sounds, sound)
	end
	ContentProvider:PreloadAsync(sounds)
end

-- `loudness` is 1 for full. It has no place in the world, because placed sounds
-- can be silent while the camera is still.
function ObserverLaugh.play(name: string, loudness: number)
	-- The echo belongs to the group, so it rings on after the voice has stopped.
	local group = Instance.new("SoundGroup")
	group.Name = name
	group.Volume = Config.Volume * loudness
	local tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain = Config.Low
	tone.MidGain = Config.Mid
	tone.HighGain = Config.High
	tone.Priority = 3
	tone.Parent = group
	local echo = Instance.new("EchoSoundEffect")
	echo.Delay = Config.EchoSeconds
	echo.Feedback = Config.EchoFeedback
	echo.WetLevel = Config.EchoLevel
	echo.DryLevel = 0
	echo.Priority = 2
	echo.Parent = group
	local hall = Instance.new("ReverbSoundEffect")
	hall.DecayTime = Config.ReverbSeconds
	hall.WetLevel = Config.ReverbLevel
	hall.DryLevel = 0
	hall.Priority = 1
	hall.Parent = group
	-- Never louder than this, whatever adds up.
	local limit = Instance.new("CompressorSoundEffect")
	limit.Threshold = Config.Limit
	limit.Ratio = 20
	limit.Attack = 0.002
	limit.Release = 0.2
	limit.GainMakeup = 0
	limit.Parent = group
	group.Parent = SoundService
	for _, layer in Config.Layers do
		local sound = Instance.new("Sound")
		sound.SoundId = `rbxassetid://{layer.Id}`
		sound.Volume = layer.Volume
		sound.PlaybackSpeed = layer.Speed
		sound.SoundGroup = group
		sound.Parent = group
		task.delay(layer.After, function()
			sound:Play()
		end)
	end
	-- Long enough for the last echo.
	task.delay(18, function()
		group:Destroy()
	end)
end

return ObserverLaugh
