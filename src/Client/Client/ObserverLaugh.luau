--!strict
-- The Observer's laugh, and the echo he is heard in. One man's breathless
-- laugh at three speeds at once, repeating and ringing on as if in a huge empty
-- place. Every number is under Laugh in ScareConfig.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Laugh
local Echo = require(ReplicatedStorage.Shared.ScareConfig).Echo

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

-- Puts everything in a group into the same huge, empty place.
function ObserverLaugh.addEcho(group: SoundGroup): ReverbSoundEffect
	local echo = Instance.new("EchoSoundEffect")
	echo.Delay = Echo.Seconds
	echo.Feedback = Echo.Feedback
	echo.WetLevel = Echo.Level
	echo.DryLevel = 0
	echo.Priority = 2
	echo.Parent = group
	local hall = Instance.new("ReverbSoundEffect")
	hall.DecayTime = Echo.ReverbSeconds
	hall.WetLevel = Echo.ReverbLevel
	hall.DryLevel = 0
	hall.Priority = 1
	hall.Parent = group
	return hall
end

-- `loudness` is 1 for full. It has no place in the world, because placed sounds
-- can be silent while the camera is still.
function ObserverLaugh.play(name: string, loudness: number)
	-- The echo belongs to the group, so it rings on after the voice has stopped.
	local group = Instance.new("SoundGroup")
	group.Name = name
	group.Volume = Config.Volume * loudness * 0.04
	TweenService:Create(group, TweenInfo.new(Config.RiseSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Volume = Config.Volume * loudness,
	}):Play()
	local tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain = Config.Low
	tone.MidGain = Config.Mid
	tone.HighGain = Config.High
	tone.Priority = 3
	tone.Parent = group
	-- At first only the echo is heard, and then him.
	local hall = ObserverLaugh.addEcho(group)
	hall.DryLevel = -40
	TweenService:Create(hall, TweenInfo.new(Config.ClearSeconds), { DryLevel = 0 }):Play()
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
		sound.Volume = if layer.Fade then 0 else layer.Volume
		sound.PlaybackSpeed = layer.Speed
		sound.SoundGroup = group
		sound.Parent = group
		sound:Play()
		if layer.Fade then
			TweenService:Create(sound, TweenInfo.new(layer.Fade), { Volume = layer.Volume }):Play()
		end
	end
	-- Long enough for the last echo.
	task.delay(18, function()
		group:Destroy()
	end)
end

return ObserverLaugh
