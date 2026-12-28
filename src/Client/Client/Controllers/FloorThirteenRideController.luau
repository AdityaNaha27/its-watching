--!strict
-- The sounds and the shaking of the lift ride to floor 13. The server says when
-- each part begins, and changes the number, the bulb and the doors itself.
-- Every number is under LiftRide in ScareConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).LiftRide
local ObserverScream = require(Client:WaitForChild("ObserverScream"))
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))

-- After LiftCabController.
local AFTER_CAB = Enum.RenderPriority.Camera.Value + 1
-- Long enough to cover the rest of the ride and the first look at floor 13.
local HUSH_SECONDS = 45

local FloorThirteenRideController = {}

local sounds: { [string]: Sound } = {}
local notes: { Sound } = {}
local noteGroup: SoundGroup
local scream: ObserverScream.Scream? = nil
-- Goes up when a ride ends, so notes still to come know to stop.
local current = 0

-- What moves the view: a knock that swings back, and a steady shaking.
local knockAt = -math.huge
local knockStuds = 0
local shakeGoal = 0
local shake = 0

local function make(settings: { Id: number, Start: number, Stop: number?, Volume: number, Speed: number }, name: string, parent: Instance): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{settings.Id}`
	sound.Volume = settings.Volume
	sound.PlaybackSpeed = settings.Speed
	if settings.Stop then
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(settings.Start, settings.Stop)
	end
	sound.Parent = parent
	return sound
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

local function knock(studs: number)
	knockAt = os.clock()
	knockStuds = studs
end

local function playNotes()
	local this = current
	noteGroup.Volume = 1
	for index, note in Config.Notes do
		task.delay(note[1], function()
			if this == current then
				notes[index]:Play()
				notes[index].TimePosition = Config.Note.Start
			end
		end)
	end
end

local function clear()
	current += 1
	shakeGoal = 0
	knockStuds = 0
	for _, sound in sounds do
		sound:Stop()
	end
	for _, sound in notes do
		sound:Stop()
	end
	if scream then
		scream.cut()
		scream = nil
	end
end

local actions: { [string]: (number) -> () } = {
	Down = function()
		play("Motor")
	end,
	Stop = function()
		HotelAmbienceController.hush(HUSH_SECONDS, 0.6)
		fade("Motor", 0.25)
		play("Halt")
		knock(Config.DipStuds * 0.35)
		-- Loaded well before it is needed.
		scream = ObserverScream.prepare(10)
	end,
	Thud = function()
		play("Thud")
		play("ThudLow")
		knock(Config.DipStuds)
	end,
	Step = function(step)
		-- Each one a little different, and the last one heavier.
		local isLast = step == Config.Steps
		play("Step", if isLast then 1.25 else 0.8 + 0.1 * (step % 2), if isLast then 0.9 else 1 + 0.05 * (step % 2))
		knock(Config.StepStuds)
	end,
	Climb = function()
		play("Halt", 0.8, 1.15)
		play("Strain")
		play("Groan")
		knock(-Config.DipStuds * 0.6)
		shakeGoal = 0.18
	end,
	Shake = function()
		play("Rattle")
		play("Bang")
		shakeGoal = 1
	end,
	Shriek = function()
		-- Nothing else may get in its way.
		fade("Strain", 0.15)
		fade("Groan", 0.15)
		if scream then
			scream.play(Config.ShriekLoudness, 0)
		end
	end,
	-- Everything at once, as if something put a stop to it.
	Cut = function()
		clear()
		shake = 0
	end,
	Notes = playNotes,
	Ding = function()
		play("Ding")
	end,
	Open = function()
		play("Doors")
		TweenService:Create(noteGroup, TweenInfo.new(1), { Volume = 0 }):Play()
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
	noteGroup = Instance.new("SoundGroup")
	noteGroup.Name = "LiftNotes"
	noteGroup.Parent = SoundService
	local doors = Instance.new("EqualizerSoundEffect")
	doors.LowGain = Config.NoteBoost
	doors.MidGain = Config.NoteBoost
	doors.HighGain = Config.NoteHigh
	doors.Parent = noteGroup
	local hall = Instance.new("ReverbSoundEffect")
	hall.DecayTime = 3.5
	hall.WetLevel = -4
	hall.DryLevel = -2
	hall.Parent = noteGroup
	for index, note in Config.Notes do
		local sound = make(Config.Note :: any, `Note{index}`, noteGroup)
		sound.SoundGroup = noteGroup
		sound.PlaybackSpeed = Config.Note.Speed * 2 ^ (note[2] / 12)
		notes[index] = sound
	end

	local event = ReplicatedStorage:WaitForChild("FloorThirteenEvent") :: RemoteEvent
	event.OnClientEvent:Connect(function(action: string, value: number)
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
		local drop = if since < 1.5 then -knockStuds * math.exp(-4.5 * since) * math.sin(math.min(since * 26, math.pi / 2) + math.max(since * 11 - 0.67, 0)) else 0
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
