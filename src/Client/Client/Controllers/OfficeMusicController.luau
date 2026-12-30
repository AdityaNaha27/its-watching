--!strict
-- The lobby's waltz, quietly, in the office. When the Observer shows himself on
-- the cameras it fades, and one sour note rings as he appears. The server marks
-- that with `MusicOver` on the office. Once the screens are back, the waltz creeps
-- in again as if nothing had happened. It has no place in the room, like
-- background music.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("HotelConfig")).OfficeMusic
local LobbyConfig = require(Shared:WaitForChild("LobbyConfig")).Sound
local MusicDuck = require(script.Parent.Parent:WaitForChild("MusicDuck"))
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local LiftCabController = require(script.Parent:WaitForChild("LiftCabController"))

local OfficeMusicController = {}

-- 1 on the office's own level, and 0 further up the stairs.
local function getHere(): number
	-- Not until the lift has stopped there.
	if not HotelController.isInside() or LiftCabController.isMoving() then
		return 0
	end
	local height = Workspace.CurrentCamera.CFrame.Position.Y
	local level = Config.Level
	if height < level.Bottom then
		return 0
	end
	return 1 - math.clamp((height - level.Full) / (level.Gone - level.Full), 0, 1)
end

function OfficeMusicController.Start()
	local music = Instance.new("Sound")
	music.Name = "OfficeMusic"
	music.SoundId = LobbyConfig.Ids.Music
	music.Looped = true
	music.Volume = 0
	-- Behind everything else in the room.
	local softer = Instance.new("EqualizerSoundEffect")
	softer.LowGain, softer.MidGain, softer.HighGain = 0, 0, Config.Highs
	softer.Parent = music
	music.Parent = SoundService
	local note = Instance.new("Sound")
	note.Name = "OfficeNote"
	note.SoundId = `rbxassetid://{Config.NoteId}`
	note.Volume = Config.NoteVolume
	note.Parent = SoundService

	local office = Workspace:WaitForChild("Hotel"):WaitForChild("Office")
	local endings = 0
	office:GetAttributeChangedSignal("MusicOver"):Connect(function()
		endings += 1
		local this = endings
		if not office:GetAttribute("MusicOver") or music.Volume <= 0.01 then
			return
		end
		task.delay(Config.NoteAt, function()
			if this == endings and getHere() > 0.5 then
				note.TimePosition = 0
				note:Play()
			end
		end)
	end)

	local shown = 0
	-- True until the music is fully back after a scare.
	local isReturning = false
	RunService.Heartbeat:Connect(function(passed)
		local isOver = office:GetAttribute("MusicOver") == true
		local goal = if isOver or HotelAmbienceController.isQuiet() then 0 else getHere()
		local seconds = if isOver then Config.EndSeconds elseif goal < shown then Config.OutSeconds elseif isReturning then Config.BackSeconds else Config.InSeconds
		isReturning = isOver or (isReturning and shown < goal)
		shown = if shown < goal then math.min(shown + passed / seconds, goal) else math.max(shown - passed / seconds, goal)
		music.Volume = Config.Volume * shown * MusicDuck.getLevel()
		if shown > 0 and not music.IsPlaying and music.TimeLength > 0 then
			music:Play()
			-- Everyone hears the same moment of it.
			music.TimePosition = Workspace:GetServerTimeNow() % music.TimeLength
		elseif shown <= 0 and music.IsPlaying then
			music:Stop()
		end
	end)
end

return OfficeMusicController
