--!strict
-- On floor 12 an open door sometimes slams by itself while somebody is in the
-- room behind it. It never locks and never hits anyone. It keeps away from the
-- Observer at the window and from what happens in room 1207.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).DoorSlam
local DoorService = require(script.Parent:WaitForChild("DoorService"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))
local TowelRoomService = require(script.Parent:WaitForChild("TowelRoomService"))
local WindowScareService = require(script.Parent:WaitForChild("WindowScareService"))

type Room = { door: Model, doorway: Vector3, min: Vector3, max: Vector3, slamAt: number?, aloneUntil: number }

local DoorSlamService = {}

local FLAT = Vector3.new(1, 0, 1)

local random = Random.new()
local rooms: { Room } = {}
-- Goes up at every reset, so an old watch knows to stop.
local run = 0
local count = 0
local nextAt = 0

local function pick(range: NumberRange): number
	return random:NextNumber(range.Min, range.Max)
end

-- Where everyone on floor 12 is.
local function getPlaces(): { [Player]: Vector3 }
	local places = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if HotelService.isInside(player) and character and character:GetAttribute("Placed") then
			local at = character:GetPivot().Position
			if at.Y > 118 and at.Y < 131 then
				places[player] = at
			end
		end
	end
	return places
end

local function isIn(room: Room, at: Vector3): boolean
	return at.X > room.min.X and at.X < room.max.X and at.Z > room.min.Z and at.Z < room.max.Z
end

-- Somebody inside, and nobody near the doorway.
local function isReady(room: Room, places: { [Player]: Vector3 }): boolean
	if not DoorService.isOpen(room.door) then
		return false
	end
	local isSomebodyIn = false
	for _, at in places do
		if ((at - room.doorway) * FLAT).Magnitude < Config.ClearDistance then
			return false
		end
		isSomebodyIn = isSomebodyIn or isIn(room, at)
	end
	return isSomebodyIn
end

-- The story needs the moment for itself.
local function isStoryBusy(): boolean
	local stage = TowelRoomService.getStage()
	return WindowScareService.isThere() or not (stage == "Closed" or stage == "Waiting" or stage == "Report")
end

local function slam(room: Room)
	room.slamAt = nil
	ScareService.keepQuiet(Config.QuietAfter)
	DoorService.slam(room.door, false)
end

local function look()
	if isStoryBusy() then
		nextAt = math.max(nextAt, os.clock() + Config.AfterStory)
	end
	if count >= Config.MostPerShift or os.clock() < nextAt or ScareService.isBusy() then
		for _, room in rooms do
			room.slamAt = nil
		end
		return
	end
	local places = getPlaces()
	for _, room in rooms do
		if os.clock() < room.aloneUntil or not isReady(room, places) then
			room.slamAt = nil
		elseif not room.slamAt then
			room.slamAt = os.clock() + pick(Config.After)
		elseif os.clock() >= room.slamAt then
			room.aloneUntil = os.clock() + Config.LeftAlone
			if random:NextNumber() < Config.Chance then
				count += 1
				nextAt = os.clock() + pick(Config.Between)
				slam(room)
				return
			end
		end
	end
end

local function watch()
	local this = run
	while run == this do
		task.wait(0.3)
		if run == this then
			look()
		end
	end
end

local function reset()
	run += 1
	count = 0
	nextAt = 0
	for _, room in rooms do
		room.slamAt = nil
		room.aloneUntil = 0
	end
end

-- For the automatic tests.
function DoorSlamService.getCount(): number
	return count
end

function DoorSlamService.Init()
	local doors = (Workspace:WaitForChild("Hotel") :: any).Floor12.Doors
	for _, entry in Config.Rooms do
		local door = doors[entry.Door] :: Model
		-- Where it is when shut, because the leaf itself swings away.
		local doorway = ((door :: any).Leaf :: BasePart).Position
		table.insert(rooms, { door = door, doorway = doorway, min = entry.Min, max = entry.Max, slamAt = nil, aloneUntil = 0 })
	end
	HotelService.onReset(reset)
	HotelService.onTeamReady(watch)
	ScareService.addShortcut("SlamDoor", "17. A door slams (floor 12)", function(player)
		local at = getPlaces()[player]
		for _, room in rooms do
			if at and isIn(room, at) and DoorService.isOpen(room.door) then
				task.wait(2)
				slam(room)
				return
			end
		end
		InteractionService.say(player, "Stand inside a room on floor 12 with its door left open")
	end)
end

return DoorSlamService
