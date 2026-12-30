--!strict
-- What each floor sounds like: one long loop for a whole floor, from
-- `HotelConfig.FloorSounds`. It has no place, and fades as you leave the floor.
-- It cuts out with everything else when the building goes quiet for a scare.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).FloorSounds
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local FloorSoundController = {}

function FloorSoundController.Start()
	local loops = {}
	for name, floor in Config.Floors do
		local sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = `rbxassetid://{floor.Id}`
		sound.Looped = true
		sound.Volume = 0
		sound.Parent = SoundService
		table.insert(loops, { sound = sound, floor = floor, shown = 0 })
	end

	RunService.Heartbeat:Connect(function(passed)
		local height = Workspace.CurrentCamera.CFrame.Position.Y
		local isInside = HotelController.isInside()
		local isQuiet = HotelAmbienceController.isQuiet()
		for _, loop in loops do
			local heights = loop.floor.Heights
			local isHere = isInside and height > heights.Min and height < heights.Max
			local sound = loop.sound
			if isHere and not isQuiet then
				loop.shown = math.min(loop.shown + passed / Config.InSeconds, 1)
			else
				loop.shown = math.max(loop.shown - passed / (if isQuiet then Config.HushSeconds else Config.OutSeconds), 0)
			end
			sound.Volume = loop.floor.Volume * loop.shown
			if loop.shown > 0 and not sound.IsPlaying and sound.TimeLength > 0 then
				sound:Play()
				-- Everyone hears the same bells at the same moment.
				sound.TimePosition = Workspace:GetServerTimeNow() % sound.TimeLength
			elseif loop.shown <= 0 and sound.IsPlaying then
				sound:Stop()
			end
		end
	end)
end

return FloorSoundController
