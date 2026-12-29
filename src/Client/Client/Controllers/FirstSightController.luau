--!strict
-- What this player sees and hears the first time the Woman in White appears:
-- the tune from the lift that stops dead when she speaks, her words, one quiet
-- breath, and dust that stays thin until she has gone. FirstSightService says
-- when. Settings are under FirstSight in ScareConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local ScareConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig"))
local Config = ScareConfig.FirstSight
local DustyAirController = require(script.Parent:WaitForChild("DustyAirController"))
local FloorThirteenRideController = require(script.Parent:WaitForChild("FloorThirteenRideController"))
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local SubtitleController = require(script.Parent:WaitForChild("SubtitleController"))

local FirstSightController = {}

function FirstSightController.Start()
	local breath = Instance.new("Sound")
	breath.Name = "FirstSightBreath"
	breath.SoundId = `rbxassetid://{ScareConfig.Woman.BreathId}`
	breath.Volume = Config.BreathVolume
	breath.Parent = SoundService

	local actions: { [string]: (any) -> () } = {
		Begin = function()
			HotelAmbienceController.hush(Config.HushSeconds, 0.5)
			DustyAirController.setThin(true)
			FloorThirteenRideController.playNotes(Config.TunePlays)
		end,
		Speak = function(index)
			FloorThirteenRideController.stopNotes()
			SubtitleController.whisper(Config.Lines[index], Config.SecondsPerLetter, Config.PauseSeconds, Config.LineHolds)
		end,
		Breath = function()
			breath:Play()
		end,
		End = function()
			DustyAirController.setThin(false)
		end,
		Clear = function()
			FloorThirteenRideController.stopNotes()
			breath:Stop()
			DustyAirController.setThin(false)
		end,
	}
	local event = ReplicatedStorage:WaitForChild("FirstSightEvent") :: RemoteEvent
	event.OnClientEvent:Connect(function(action: string, value: any)
		local act = actions[action]
		if act and (HotelController.isInside() or action == "Clear") then
			act(value)
		end
	end)
end

return FirstSightController
