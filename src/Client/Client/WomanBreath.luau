--!strict
-- The moment the Woman in White sees somebody: one joint slowly giving way, and
-- a breath drawn in. The one she has seen hears it as if she were beside them.
-- The others hear it from where she stands. The creak is a recording from Pro
-- Sound Effects played at under half speed. The breath is our own
-- (art/woman-in-white/spot_breath.py). Settings are under Woman in ScareConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Woman

export type Breath = {
	-- `seconds` is how long she stands before she runs.
	play: (seconds: number) -> (),
	stop: () -> (),
	destroy: () -> (),
}

local WomanBreath = {}

-- Loaded and waiting. Under an attachment it has a place in the world, and
-- under SoundService it has none.
function WomanBreath.prepare(parent: Instance): Breath
	local function make(id: number, speed: number): Sound
		local sound = Instance.new("Sound")
		sound.SoundId = `rbxassetid://{id}`
		sound.PlaybackSpeed = speed
		sound.Volume = 0
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = 8
		sound.RollOffMaxDistance = 50
		sound.Parent = parent
		return sound
	end
	local creak = make(Config.JointId, Config.JointSpeed)
	creak.PlaybackRegionsEnabled = true
	creak.PlaybackRegion = NumberRange.new(0, Config.JointStops)
	-- Slowed down it is dull and heavy, not a crackle.
	local tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain = 0
	tone.MidGain = -4
	tone.HighGain = -30
	tone.Parent = creak
	local breath = make(Config.BreathId, 1)

	-- Goes up with every start and stop, so an old one never sounds late.
	local turn = 0
	local self = {}
	function self.play(seconds: number)
		turn += 1
		local this = turn
		-- Too short a moment for the creak when she is close already.
		if seconds > 1 then
			task.delay(0.3, function()
				if turn == this then
					creak.Volume = Config.JointVolume * 0.2
					creak:Play()
					TweenService:Create(creak, TweenInfo.new(0.65, Enum.EasingStyle.Sine), { Volume = Config.JointVolume }):Play()
				end
			end)
		end
		-- The breath ends just before she runs.
		local wait = seconds - 0.1 - Config.BreathSeconds
		task.delay(math.max(wait, 0), function()
			if turn == this then
				breath.Volume = Config.BreathVolume
				breath:Play()
				breath.TimePosition = math.max(-wait, 0)
			end
		end)
	end
	function self.stop()
		turn += 1
		for _, sound in { creak, breath } do
			TweenService:Create(sound, TweenInfo.new(0.12), { Volume = 0 }):Play()
		end
	end
	function self.destroy()
		turn += 1
		creak:Destroy()
		breath:Destroy()
	end
	return self
end

return WomanBreath
