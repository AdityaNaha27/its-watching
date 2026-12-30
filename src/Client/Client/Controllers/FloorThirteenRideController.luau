--!strict
-- The sounds, the shaking and the glitching number of the lift ride to floor
-- 13. The server says when each part begins, and changes the number, the bulb
-- and the doors itself. Every number is under LiftRide in ScareConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).LiftRide
local NumberGlitch = require(Client:WaitForChild("NumberGlitch"))
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))

-- After LiftCabController.
local AFTER_CAB = Enum.RenderPriority.Camera.Value + 1
-- Long enough to cover the rest of the ride.
local HUSH_SECONDS = 58

type Settings = { Id: number, Start: number, Stop: number?, Volume: number, Speed: number }

local FloorThirteenRideController = {}

local sounds: { [string]: Sound } = {}
local climbing: { Sound } = {}
local climbGroup: SoundGroup
local rising: { Sound } = {}
local riseGroup: SoundGroup
local tremble: TremoloSoundEffect
local notes: { Sound } = {}
local noteGroup: SoundGroup
local finalNote: Sound
-- Goes up when a ride ends, so anything still to come knows to stop.
local current = 0
-- The same for the tune.
local tune = 0
local stopGlitches: { () -> () } = {}

-- What moves the view: a knock that swings back, and a steady shaking.
local knockAt = -math.huge
local knockStuds = 0
local shakeGoal = 0
local shake = 0

local function make(settings: Settings, name: string, parent: Instance): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{settings.Id}`
	sound.Volume = settings.Volume
	sound.PlaybackSpeed = settings.Speed
	if settings.Stop then
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(settings.Start, settings.Stop)
		sound.LoopRegion = sound.PlaybackRegion
	end
	sound.Parent = parent
	return sound
end

local function makeGroup(name: string): SoundGroup
	local group = Instance.new("SoundGroup")
	group.Name = name
	group.Parent = SoundService
	return group
end

local function play(name: string, loudness: number?, speed: number?)
	local sound = sounds[name]
	local settings = (Config.Sounds :: any)[name]
	sound.Volume = settings.Volume * (loudness or 1)
	sound.PlaybackSpeed = settings.Speed * (speed or 1)
	sound:Play()
end

local function fade(name: string, seconds: number)
	local sound = sounds[name]
	local tween = TweenService:Create(sound, TweenInfo.new(seconds), { Volume = 0 })
	tween.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			sound:Stop()
		end
	end)
	tween:Play()
end

local function fadeGroup(group: SoundGroup, list: { Sound }, seconds: number)
	local tween = TweenService:Create(group, TweenInfo.new(seconds), { Volume = 0 })
	tween.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			for _, sound in list do
				sound:Stop()
			end
		end
	end)
	tween:Play()
end

local function knock(studs: number)
	knockAt = os.clock()
	knockStuds = studs
end

local function stopGlitching()
	for _, stop in stopGlitches do
		stop()
	end
	table.clear(stopGlitches)
end

-- The rising scream of metal. It gets louder, higher, and trembles faster.
local function rise(seconds: number)
	local this = current
	riseGroup.Volume = 1
	for _, sound in rising do
		sound.Volume = 0
		sound:Play()
	end
	local begun = os.clock()
	while this == current and riseGroup.Volume > 0 and rising[1].IsPlaying do
		local part = math.min((os.clock() - begun) / seconds, 1)
		for index, voice in Config.Rise.Voices :: any do
			local after = voice.After or 0
			local own = math.clamp((part - after) / (1 - after), 0, 1)
			-- Steepest at the end.
			rising[index].PlaybackSpeed = voice.From * (voice.To / voice.From) ^ (part ^ 1.5)
			rising[index].Volume = Config.Rise.Volume * voice.Loudness * (0.07 * math.min(own * 8, 1) + 0.93 * own ^ 2)
		end
		tremble.Frequency = Config.Rise.TrembleFrom + (Config.Rise.TrembleTo - Config.Rise.TrembleFrom) * part
		shakeGoal = Config.ShakeClimbing + (Config.ShakeAtThirteen - Config.ShakeClimbing) * part ^ 2
		-- The gears sink under it.
		climbGroup.Volume = 1 - (1 - Config.Rise.GearsLeft) * part ^ 0.8
		RunService.Heartbeat:Wait()
	end
end

-- Her tune, over and over. It winds down each time.
function FloorThirteenRideController.playNotes(times: number)
	tune += 1
	local this = tune
	noteGroup.Volume = 1
	local last = Config.Notes[#Config.Notes][1]
	for turn = 0, times - 1 do
		for index, note in Config.Notes do
			task.delay(turn * (last + Config.NotesRest) + note[1], function()
				if this == tune then
					notes[index]:Play()
					notes[index].TimePosition = Config.Note.Start
				end
			end)
		end
	end
end

-- The same, without end, while they run for the lift.
function FloorThirteenRideController.playTune(loudness: number)
	tune += 1
	local this = tune
	noteGroup.Volume = loudness
	local wait = Config.Notes[#Config.Notes][1] + Config.NotesRest
	while this == tune do
		for index, note in Config.Notes do
			task.delay(note[1], function()
				if this == tune then
					notes[index]:Play()
					notes[index].TimePosition = Config.Note.Start
				end
			end)
		end
		task.wait(wait)
	end
end

function FloorThirteenRideController.setTuneLoudness(loudness: number, seconds: number)
	TweenService:Create(noteGroup, TweenInfo.new(seconds), { Volume = loudness }):Play()
end

-- Broken off by one great note that rings on.
function FloorThirteenRideController.endTune()
	tune += 1
	finalNote.TimePosition = 0
	finalNote:Play()
end

-- Cut off, with nothing left ringing.
function FloorThirteenRideController.stopNotes()
	tune += 1
	noteGroup.Volume = 0
	for _, sound in notes do
		sound:Stop()
	end
end

local function clear()
	current += 1
	FloorThirteenRideController.stopNotes()
	shakeGoal = 0
	knockStuds = 0
	stopGlitching()
	for _, list in { climbing, rising } do
		for _, sound in list do
			sound:Stop()
		end
	end
	for _, sound in sounds do
		sound:Stop()
	end
end

local actions: { [string]: (any) -> () } = {
	Down = function()
		play("Motor")
	end,
	-- The power goes, buzzing.
	Stop = function()
		HotelAmbienceController.hush(HUSH_SECONDS, 0.6)
		fade("Motor", 0.25)
		play("Halt")
		play("Buzz")
		play("Hum")
		play("Zap")
		knock(Config.DipStuds * 0.25)
	end,
	Quiet = function()
		fade("Buzz", Config.BuzzFades)
		fade("Hum", Config.BuzzFades)
		-- Running down.
		TweenService:Create(sounds.Hum, TweenInfo.new(Config.BuzzFades), { PlaybackSpeed = 0.5 }):Play()
	end,
	Bang = function()
		play("Bang")
		play("BangMetal")
		play("BangLow")
		knock(Config.DipStuds)
	end,
	Step = function(step)
		-- Each one a little different, and the last one heavier.
		local isLast = step == Config.Steps
		play("Step", if isLast then 1.25 else 0.8 + 0.1 * (step % 2), if isLast then 0.9 else 1 + 0.05 * (step % 2))
		knock(Config.StepStuds)
	end,
	Climb = function()
		play("Halt", 1, 1.15)
		climbGroup.Volume = 1
		for _, sound in climbing do
			sound:Play()
		end
		knock(-Config.DipStuds * 0.4)
		shakeGoal = Config.ShakeClimbing
	end,
	Ding = function()
		play("Ding")
		knock(Config.StepStuds * 1.5)
	end,
	Glitch = function(cab)
		stopGlitching()
		for _, label in (cab :: Instance):GetDescendants() do
			if label.Name == "FloorText" and label:IsA("TextLabel") then
				table.insert(stopGlitches, NumberGlitch.start(label, "12", "13", Config.GlitchSeconds))
			end
		end
		play("Zap", 0.5, 0.8)
		rise(Config.GlitchSeconds)
	end,
	-- It lets go all at once, and the last bell rings.
	Thirteen = function()
		stopGlitching()
		fadeGroup(riseGroup, rising, 0.18)
		fadeGroup(climbGroup, climbing, 0.35)
		play("Halt", 0.8, 1)
		play("Ding", 1.15)
		knock(Config.DipStuds * 0.4)
		shakeGoal = 0
	end,
	Open = function()
		play("Doors")
	end,
	Dead = function()
		play("Dead")
	end,
	Clear = clear,
}

function FloorThirteenRideController.Start()
	for name, settings in Config.Sounds :: any do
		sounds[name] = make(settings, `Lift{name}`, SoundService)
	end

	-- Arcs are all spikes. Pressed together they become a buzz.
	local power = makeGroup("LiftPower")
	local press = Instance.new("CompressorSoundEffect")
	press.Threshold = -22
	press.Ratio = 8
	press.Attack = 0.001
	press.Release = 0.12
	press.GainMakeup = 11
	press.Parent = power
	for _, name in { "Buzz", "Zap" } do
		sounds[name].SoundGroup = power
	end

	-- A quiet recording, so it needs more than Volume.
	local louder = Instance.new("EqualizerSoundEffect")
	louder.LowGain = 4
	louder.MidGain = 10
	louder.HighGain = 10
	louder.Parent = sounds.Hum

	climbGroup = makeGroup("LiftClimbing")
	for index, settings in Config.Climbing do
		local sound = make(settings, `Climb{index}`, climbGroup)
		sound.SoundGroup = climbGroup
		sound.Looped = true
		climbing[index] = sound
	end

	riseGroup = makeGroup("LiftRise")
	tremble = Instance.new("TremoloSoundEffect")
	tremble.Depth = 0.45
	tremble.Duty = 0.5
	tremble.Priority = 3
	tremble.Parent = riseGroup
	local tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain = -10
	tone.MidGain = 0
	tone.HighGain = Config.Rise.HighCut
	tone.Priority = 2
	tone.Parent = riseGroup
	-- Shrill, but never louder than this.
	local limit = Instance.new("CompressorSoundEffect")
	limit.Threshold = -7
	limit.Ratio = 20
	limit.Attack = 0.005
	limit.Release = 0.2
	limit.GainMakeup = 0
	limit.Priority = 1
	limit.Parent = riseGroup
	for index, voice in Config.Rise.Voices :: any do
		local settings = { Id = Config.Rise.Id, Start = Config.Rise.Start, Stop = Config.Rise.Stop, Volume = 0, Speed = voice.From }
		local sound = make(settings, `Rise{index}`, riseGroup)
		sound.SoundGroup = riseGroup
		sound.Looped = true
		rising[index] = sound
	end

	noteGroup = makeGroup("LiftNotes")
	local far = Instance.new("EqualizerSoundEffect")
	far.LowGain = Config.NoteBoost
	far.MidGain = Config.NoteBoost
	far.HighGain = Config.NoteHigh
	far.Parent = noteGroup
	local hall = Instance.new("ReverbSoundEffect")
	hall.DecayTime = 4.5
	hall.WetLevel = -1
	hall.DryLevel = -5
	hall.Parent = noteGroup
	for index, note in Config.Notes do
		local sound = make(Config.Note :: any, `Note{index}`, noteGroup)
		sound.SoundGroup = noteGroup
		sound.PlaybackSpeed = Config.Note.Speed * 2 ^ (note[2] / 12)
		notes[index] = sound
	end

	finalNote = Instance.new("Sound")
	finalNote.Name = "FinalNote"
	finalNote.SoundId = `rbxassetid://{Config.FinalNoteId}`
	finalNote.Volume = Config.FinalNoteVolume
	finalNote.Parent = SoundService

	local event = ReplicatedStorage:WaitForChild("FloorThirteenEvent") :: RemoteEvent
	event.OnClientEvent:Connect(function(action: string, value: any)
		local act = actions[action]
		if act and (HotelController.isInside() or action == "Clear") then
			act(value)
		end
	end)

	RunService:BindToRenderStep("FloorThirteenRide", AFTER_CAB, function(deltaTime: number)
		shake += (shakeGoal - shake) * (1 - math.exp(-6 * deltaTime))
		local since = os.clock() - knockAt
		local camera = Workspace.CurrentCamera
		if not HotelController.isInside() or not MovementController.isHeadMovementOn() or camera.CameraType ~= Enum.CameraType.Custom then
			return
		end
		-- Down at once, then swinging back.
		local drop = 0
		if since < 1.5 then
			local swing = math.sin(math.min(since * 26, math.pi / 2) + math.max(since * 11 - 0.67, 0))
			drop = -knockStuds * math.exp(-4.5 * since) * swing
		end
		if shake < 0.005 and math.abs(drop) < 0.001 then
			return
		end
		local now = os.clock()
		local side = math.noise(now * 11, 3.1) * Config.ShakeStuds * shake
		local up = math.noise(7.7, now * 14) * Config.ShakeStuds * shake
		local roll = math.noise(now * 8, 0, 5.3) * math.rad(Config.ShakeDegrees) * shake
		camera.CFrame = camera.CFrame * CFrame.new(side, up, 0) * CFrame.Angles(0, 0, roll) + Vector3.yAxis * drop
	end)
end

return FloorThirteenRideController
