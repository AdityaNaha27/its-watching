--!strict
-- What each floor sounds like: one long loop for a whole floor, from
-- `HotelConfig.FloorSounds`. It has no place, and fades as you leave the floor.
-- It cuts out with everything else when the building goes quiet for a scare.
-- The server can change floor 12's mood, with the `Mood` attribute on the floor:
-- "Silent" while the Observer is at the window, and "Chase" from when he bursts
-- out in room 1207 until its door slams.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local HotelConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig"))
local Config = HotelConfig.FloorSounds
local MusicDuck = require(script.Parent.Parent:WaitForChild("MusicDuck"))
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local LiftCabController = require(script.Parent:WaitForChild("LiftCabController"))

local FloorSoundController = {}

local function makeLoop(name: string, id: number): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{id}`
	sound.Looped = true
	sound.Volume = 0
	sound.Parent = SoundService
	return sound
end

local function isIn(point: Vector3, box: { Min: Vector3, Max: Vector3 }): boolean
	return point:Max(box.Min) == point and point:Min(box.Max) == point
end

-- `shown` moves toward 0 or 1, and the sound plays while it is above 0. `at` is
-- where in the loop everybody else is.
local function follow(sound: Sound, volume: number, shown: number, isWanted: boolean, seconds: number, passed: number, at: number): number
	shown = if isWanted then math.min(shown + passed / seconds, 1) else math.max(shown - passed / seconds, 0)
	sound.Volume = volume * shown
	if shown > 0 and not sound.IsPlaying and sound.TimeLength > 0 then
		sound:Play()
		sound.TimePosition = at % sound.TimeLength
	elseif shown <= 0 and sound.IsPlaying then
		sound:Stop()
	end
	return shown
end

function FloorSoundController.Start()
	local hotel = Workspace:WaitForChild("Hotel")
	local loops = {}
	for name, floor in Config.Floors do
		table.insert(loops, { sound = makeLoop(name, floor.Id), floor = floor, name = name, shown = 0, isReturning = false })
	end
	local chaseConfig = Config.Chase
	local chase = makeLoop("Chase1207", chaseConfig.Id)
	local chaseShown = 0

	RunService.Heartbeat:Connect(function(passed)
		local eyes = Workspace.CurrentCamera.CFrame.Position
		-- A floor is not heard until the lift has stopped there.
		local isInside = HotelController.isInside() and not LiftCabController.isMoving()
		local isQuiet = HotelAmbienceController.isQuiet()
		local now = Workspace:GetServerTimeNow()
		for _, loop in loops do
			local heights = loop.floor.Heights
			local isHere = isInside and eyes.Y > heights.Min and eyes.Y < heights.Max
			local place = hotel:FindFirstChild(loop.name)
			local mood = place and place:GetAttribute("Mood")
			local isWanted = isHere and not isQuiet and mood == nil
			local seconds = if isQuiet or mood == "Silent" then Config.HushSeconds else Config.OutSeconds
			if isWanted and loop.name == "Floor12" and isIn(eyes, HotelConfig.TowelRoom.Box) then
				-- The fire is the only sound in there.
				isWanted = false
				seconds = Config.TowelRoomSeconds
			elseif isWanted then
				seconds = if loop.isReturning then Config.BackSeconds else Config.InSeconds
			end
			loop.isReturning = mood ~= nil or (loop.isReturning and loop.shown < 1)
			-- After a scare it begins again from the same place for everybody.
			local since = place and place:GetAttribute("MoodSince") :: number?
			local at = if since then now - since + Config.BackAt else now
			loop.shown = follow(loop.sound, loop.floor.Volume * MusicDuck.getLevel(), loop.shown, isWanted, seconds, passed, at)

			if loop.name == "Floor12" then
				local chasedFor = if since then now - since else 0
				local isChased = isHere and mood == "Chase" and chasedFor > chaseConfig.After
				chaseShown = follow(chase, chaseConfig.Volume, chaseShown, isChased, if isChased then chaseConfig.InSeconds else chaseConfig.OutSeconds, passed, chasedFor - chaseConfig.After)
			end
		end
	end)
end

return FloorSoundController
