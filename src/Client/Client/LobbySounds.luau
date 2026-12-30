--!strict
-- Every sound in the lobby. Sounds come from places in the room, so players
-- hear roughly where they are. Volumes and timings are in LobbyConfig.Sound.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig")).Sound

local LobbySounds = {}

local random = Random.new()
-- Scales the hum and the room tone. Drops to 0 during a hush.
local presence = Instance.new("NumberValue")
presence.Value = 1
-- The same for the music, which only some hushes stop.
local musicPresence = Instance.new("NumberValue")
musicPresence.Value = 1
local hushUntil = 0
local musicHushUntil = 0
-- The lift has taken them, and the music stays behind.
local isMusicLeft = false
local music: Sound? = nil
local lastNote: Sound? = nil
local isActive = true
-- The music has begun ahead of the lobby, at the very end.
local isReturning = false
-- 0 to 1 as it creeps in, rather than starting with the room.
local came = Instance.new("NumberValue")

local group = Instance.new("SoundGroup")
group.Name = "Lobby"
group.Volume = Config.Master
group.Parent = SoundService

local function create(id: string, volume: number, parent: Instance): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Volume = volume
	sound.SoundGroup = group
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 24
	sound.RollOffMaxDistance = 160
	sound.Parent = parent
	return sound
end

-- An unseen point for a sound to come from.
local function createSource(position: Vector3): Attachment
	local attachment = Instance.new("Attachment")
	attachment.Name = "SoundSource"
	attachment.WorldPosition = position
	attachment.Parent = Workspace.Terrain
	return attachment
end

local function pick(range: NumberRange): number
	return range.Min + (range.Max - range.Min) * random:NextNumber()
end

local function fade(sound: Sound, volume: number, seconds: number)
	TweenService:Create(sound, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Volume = volume }):Play()
end

-- Muffles a sound and gives it an echo, as if from somewhere else.
local function makeDistant(sound: Sound)
	local muffle = Instance.new("EqualizerSoundEffect")
	muffle.HighGain = -16
	muffle.MidGain = -3
	muffle.LowGain = 1
	muffle.Parent = sound
	local echo = Instance.new("ReverbSoundEffect")
	echo.DecayTime = 3.2
	echo.WetLevel = -4
	echo.DryLevel = -3
	echo.Parent = sound
end

-- Loads the short sounds in advance, so the first of each is not silent.
function LobbySounds.Preload()
	local sounds = { create(Config.Ids.Static, 0, group), create(Config.Ids.Music, 0, group) }
	for _, creak in Config.Ids.Creaks do
		table.insert(sounds, create(creak.Id, 0, group))
	end
	for _, recording in Config.Ids.Ride do
		table.insert(sounds, create(recording.Id, 0, group))
	end
	for _, spark in Config.Ids.Sparks do
		table.insert(sounds, create(spark.Id, 0, group))
	end
	for _, id in Config.Ids.Lift do
		table.insert(sounds, create(id, 0, group))
	end
	-- Outside the group, because it rings on after the lobby has gone.
	local note = Instance.new("Sound")
	note.Name = "LastNote"
	note.SoundId = Config.Ids.LastNote
	note.Volume = Config.LastNoteVolume
	note.Parent = SoundService
	lastNote = note
	table.insert(sounds, note)
	ContentProvider:PreloadAsync(sounds)
end

-- Starts the hum and the room tone. Call `update` every frame with the light
-- level, from 0 to 1.
function LobbySounds.StartLoops(tube: BasePart): (lightLevel: number) -> ()
	local hum = create(Config.Ids.Hum, 0, tube)
	hum.Looped = true
	hum:Play()
	local room = create(Config.Ids.Room, 0, SoundService)
	room.Looped = true
	room:Play()
	local waltz = create(Config.Ids.Music, 0, SoundService)
	waltz.Name = "LobbyMusic"
	waltz.Looped = true
	music = waltz

	return function(lightLevel: number)
		-- A struggling tube buzzes lower as it dims, and stops when it dies.
		hum.Volume = Config.HumVolume * presence.Value * math.clamp(lightLevel * 1.15 - 0.08, 0, 1)
		hum.PlaybackSpeed = 0.88 + 0.12 * lightLevel
		room.Volume = Config.RoomVolume * presence.Value
		waltz.Volume = Config.MusicVolume * musicPresence.Value * came.Value
	end
end

-- Silences the hum and the room tone for a while, and the music too if asked.
-- Without that the triangle is left alone in an empty room.
function LobbySounds.Hush(seconds: number, fadeSeconds: number, stopsMusic: boolean?)
	if stopsMusic then
		musicHushUntil = math.max(musicHushUntil, os.clock() + seconds)
		TweenService:Create(musicPresence, TweenInfo.new(fadeSeconds), { Value = 0 }):Play()
		task.delay(seconds, function()
			if os.clock() >= musicHushUntil - 0.05 and not isMusicLeft then
				TweenService:Create(musicPresence, TweenInfo.new(1.5), { Value = 1 }):Play()
			end
		end)
	end
	hushUntil = math.max(hushUntil, os.clock() + seconds)
	TweenService:Create(presence, TweenInfo.new(fadeSeconds), { Value = 0 }):Play()
	task.delay(seconds, function()
		-- A longer hush may have started since.
		if os.clock() >= hushUntil - 0.05 then
			TweenService:Create(presence, TweenInfo.new(1.5), { Value = 1 }):Play()
		end
	end)
end

-- The room comes back sooner than it was going to.
function LobbySounds.EndHush(seconds: number)
	hushUntil = 0
	TweenService:Create(presence, TweenInfo.new(seconds), { Value = 1 }):Play()
end

-- Only once this is known to be a lobby. A server for a run starts out looking
-- like one, behind the dark.
function LobbySounds.StartMusic()
	if music and isActive and not music.IsPlaying then
		music:Play()
		TweenService:Create(came, TweenInfo.new(Config.MusicFadeIn), { Value = 1 }):Play()
	end
end

-- Fades the music away as the lift doors close, until the lobby is back.
function LobbySounds.LeaveMusic(seconds: number)
	isMusicLeft = true
	TweenService:Create(musicPresence, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Value = 0 }):Play()
end

-- One last triangle, for the moment the doors shut.
function LobbySounds.PlayLastNote()
	if lastNote then
		lastNote.TimePosition = 0
		lastNote:Play()
	end
end

function LobbySounds.BringMusicBack()
	if isMusicLeft then
		isMusicLeft = false
		TweenService:Create(musicPresence, TweenInfo.new(2.5), { Value = 1 }):Play()
	end
end

-- At the very end the waltz creeps back over the guest book, before the lobby
-- itself does. Only the music: the room follows with the picture.
function LobbySounds.BeginReturn(seconds: number)
	if isActive or not music then
		return
	end
	isReturning = true
	isMusicLeft = false
	presence.Value = 0
	musicPresence.Value = 1
	came.Value = 0
	music.TimePosition = 0
	music:Play()
	TweenService:Create(group, TweenInfo.new(0.3), { Volume = Config.Master }):Play()
	TweenService:Create(came, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Value = 1 }):Play()
end

-- They are not going back after all.
function LobbySounds.CancelReturn()
	if isReturning then
		isReturning = false
		presence.Value = 1
		LobbySounds.SetActive(false)
	end
end

-- Fades every lobby sound out while the player is in the hotel.
function LobbySounds.SetActive(active: boolean)
	isActive = active
	TweenService:Create(group, TweenInfo.new(0.6), { Volume = if active then Config.Master else 0 }):Play()
	local waltz = music
	if not waltz then
		return
	end
	if active and isReturning then
		isReturning = false
		TweenService:Create(presence, TweenInfo.new(6), { Value = 1 }):Play()
	elseif active then
		LobbySounds.BringMusicBack()
		-- From the top, each time somebody comes back.
		LobbySounds.StartMusic()
	else
		task.delay(0.7, function()
			if not isActive then
				waltz:Stop()
			end
		end)
	end
end

function LobbySounds.PlayStatic(monitor: BasePart, seconds: number)
	local sound = create(Config.Ids.Static, Config.StaticVolume, monitor)
	sound.PlaybackSpeed = random:NextNumber(0.85, 1.15)
	sound:Play()
	task.delay(seconds, function()
		fade(sound, 0, 0.08)
		task.wait(0.1)
		sound:Destroy()
	end)
end

function LobbySounds.PlaySpark(tube: BasePart)
	local spark = Config.Ids.Sparks[random:NextInteger(1, #Config.Ids.Sparks)]
	local sound = create(spark.Id, Config.SparkVolume, tube)
	sound.TimePosition = spark.Start
	sound:Play()
	task.delay(random:NextNumber(0.25, 0.7), function()
		fade(sound, 0, 0.15)
		task.wait(0.2)
		sound:Destroy()
	end)
end

-- A creak from somewhere around or above the room.
function LobbySounds.PlayCreak()
	local angle = random:NextNumber() * 2 * math.pi
	local source = createSource(Vector3.new(math.cos(angle) * 22, random:NextNumber(2, 16), 2 + math.sin(angle) * 22))
	local creak = Config.Ids.Creaks[random:NextInteger(1, #Config.Ids.Creaks)]
	local sound = create(creak.Id, pick(Config.CreakVolume) * creak.Gain, source)
	sound.PlaybackSpeed = random:NextNumber(0.62, 0.95)
	makeDistant(sound)
	sound.Ended:Once(function()
		-- Leave time for the echo.
		task.wait(3.5)
		source:Destroy()
	end)
	sound:Play()
end

-- The lift runs for a while at the end of the corridor, then stops.
function LobbySounds.PlayLift(position: Vector3)
	local source = createSource(position)
	local sound = create(Config.Ids.Lift[random:NextInteger(1, #Config.Ids.Lift)], 0, source)
	sound.PlaybackSpeed = 0.85
	makeDistant(sound)
	sound:Play()
	fade(sound, Config.LiftVolume, 2.5)
	task.wait(pick(Config.LiftSeconds))
	fade(sound, 0, 2)
	task.wait(5)
	source:Destroy()
end

-- One sound of the lift ride. Returns it, so the caller can fade it out.
function LobbySounds.PlayRide(name: "Motor" | "Doors" | "Clunk" | "Rush", parent: Instance): Sound
	local recording = Config.Ids.Ride[name]
	local sound = create(recording.Id, recording.Volume, parent)
	sound.TimePosition = recording.Start
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
	return sound
end

function LobbySounds.FadeOut(sound: Sound, seconds: number)
	fade(sound, 0, seconds)
	task.delay(seconds + 0.1, function()
		sound:Destroy()
	end)
end

return LobbySounds
