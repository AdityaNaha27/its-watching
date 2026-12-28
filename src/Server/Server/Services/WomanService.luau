--!strict
-- The Woman in White on floor 13. The server decides where she is and what she
-- is doing, and WomanController draws her. For now she wanders, rocks her empty
-- arms, and goes to look when she hears something. She cannot see anyone yet,
-- and hurts nobody.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Woman
local WalkMap = require(script.Parent.Parent:WaitForChild("WalkMap"))
local DoorService = require(script.Parent:WaitForChild("DoorService"))
local HidingService = require(script.Parent:WaitForChild("HidingService"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))

-- Walk, Stand, Rock, Listen, Look, or Door while she waits for one to open.
export type Mode = "Walk" | "Stand" | "Rock" | "Listen" | "Look" | "Door"
type Noise = { at: Vector3, loudness: number }

local WomanService = {}

local FLAT = Vector3.new(1, 0, 1)
-- Anyone above this is on floor 13.
local FLOOR_ABOVE = 172
-- How often everyone is told where she is.
local TELL_EVERY = 1 / 20

local random = Random.new()
local event: RemoteEvent
local map: WalkMap.WalkMap? = nil
local isMapping = false
local places: { Vector3 } = {}
local doors: { Model } = {}
-- Goes up when she has to vanish, so whatever she was doing stops.
local run = 0
local isHere = false

local at = Vector3.zero
local facing = Vector3.zAxis
local speed = 0
local mode: Mode = "Stand"
local heard: Noise? = nil
-- Places she went to lately, so that she does not walk in circles.
local visited: { Vector3 } = {}
local toldAt = 0

local function getPeople(): { { player: Player, at: Vector3, stance: string } }
	local people = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if HotelService.isInside(player) and character and character:GetAttribute("Placed") then
			local position = character:GetPivot().Position
			if position.Y > FLOOR_ABOVE then
				table.insert(people, { player = player, at = position, stance = character:GetAttribute("Stance") or "Stand" })
			end
		end
	end
	return people
end

local function tell(force: boolean?)
	if force or os.clock() - toldAt > TELL_EVERY then
		toldAt = os.clock()
		event:SetAttribute("At", CFrame.lookAt(at, at + facing))
	end
end

local function setMode(new: Mode)
	if mode ~= new then
		mode = new
		event:SetAttribute("Mode", new)
	end
end

local function turnToward(direction: Vector3, passed: number)
	if direction.Magnitude < 0.01 then
		return
	end
	local want = math.atan2(-direction.X, -direction.Z)
	local now = math.atan2(-facing.X, -facing.Z)
	local change = (want - now + math.pi) % (2 * math.pi) - math.pi
	local most = math.rad(Config.TurnSpeed) * passed
	now += math.clamp(change, -most, most)
	facing = Vector3.new(-math.sin(now), 0, -math.cos(now))
end

-- Hearing --------------------------------------------------------------------

-- Something made a noise that carries this many studs. The loudest wins.
function WomanService.makeNoise(from: Vector3, reach: number)
	if not isHere or from.Z < Config.MapFrom.Y then
		return
	end
	local distance = ((from - at) * FLAT).Magnitude
	local loudness = 1 - distance / reach
	if loudness <= 0 or (heard and heard.loudness >= loudness) then
		return
	end
	local off = Config.HearsWithin * (1 - loudness)
	heard = { at = from + Vector3.new(random:NextNumber(-off, off), 0, random:NextNumber(-off, off)), loudness = loudness }
end

local function listen()
	for _, person in getPeople() do
		local character = person.player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local isMoving = root and root:IsA("BasePart") and (root.AssemblyLinearVelocity * FLAT).Magnitude > 2
		if isMoving and not HidingService.isHidden(person.player) then
			if person.stance == "Sprint" then
				WomanService.makeNoise(person.at, Config.HearsRunning)
			elseif person.stance == "Stand" then
				WomanService.makeNoise(person.at, Config.HearsWalking)
			end
		end
	end
end

-- Walking --------------------------------------------------------------------

-- The first shut door she would walk into on the way to a point.
local function getDoorAhead(to: Vector3): Model?
	local way = (to - at) * FLAT
	local length = math.min(way.Magnitude, Config.DoorDistance)
	if length < 0.05 then
		return nil
	end
	for _, door in doors do
		if DoorService.isShut(door) then
			-- Its hinge is the pivot. The middle of the opening is beside it.
			local closed = door:GetAttribute("ClosedAt") :: CFrame
			local here, there = closed:PointToObjectSpace(at), closed:PointToObjectSpace(at + way.Unit * length)
			if here.Z * there.Z < 0 then
				local across = here.X + (there.X - here.X) * here.Z / (here.Z - there.Z)
				if across > -0.6 and across < 4.6 then
					return door
				end
			end
		end
	end
	return nil
end

-- Stands still doing something, unless she hears something. Returns whether she
-- was left in peace.
local function stay(this: number, doing: Mode, seconds: number, isDeaf: boolean?): boolean
	setMode(doing)
	local ends = os.clock() + seconds
	while run == this and os.clock() < ends do
		if heard and not isDeaf then
			return false
		end
		speed = 0
		tell()
		RunService.Heartbeat:Wait()
	end
	return run == this
end

-- Walks there. Returns false if she heard something on the way, or cannot.
local function walkTo(this: number, goal: Vector3): boolean
	local ways = map and map.findPath(at, goal)
	if not ways then
		return true
	end
	local index = 1
	while run == this and index <= #ways do
		local passed = RunService.Heartbeat:Wait()
		if heard then
			return false
		end
		local target = ways[index]
		local door = getDoorAhead(target)
		if door then
			setMode("Door")
			speed = 0
			local closed = door:GetAttribute("ClosedAt") :: CFrame
			local begun = os.clock()
			local isOpen = false
			task.spawn(function()
				DoorService.pushOpen(door, at, Config.DoorSeconds)
				isOpen = true
			end)
			while run == this and not isOpen and os.clock() - begun < Config.DoorSeconds + 2 do
				turnToward((closed * Vector3.new(2, 0, 0) - at) * FLAT, RunService.Heartbeat:Wait())
				tell()
			end
			continue
		end
		setMode("Walk")
		local away = (target - at) * FLAT
		turnToward(away, passed)
		-- Slower round sharp corners, and gently to a stop at the end.
		local ahead = if away.Magnitude > 0.05 then math.clamp(facing:Dot(away.Unit), 0.15, 1) else 1
		local top = Config.SearchSpeed * ahead
		if index == #ways then
			top = math.min(top, math.max(away.Magnitude * 3, 1.5))
		end
		local change = Config.SearchSpeed / Config.SpeedUpSeconds * passed
		speed += math.clamp(top - speed, -change * 2, change)
		local step = speed * passed
		if step >= away.Magnitude then
			at = Vector3.new(target.X, Config.FloorHeight, target.Z)
			index += 1
		else
			at += away.Unit * step
		end
		tell()
	end
	return run == this
end

-- What she does ---------------------------------------------------------------

local function remember(place: Vector3)
	table.insert(visited, place)
	if #visited > 5 then
		table.remove(visited, 1)
	end
end

-- Somewhere near one of the people, or anywhere if nobody is out there.
local function pickPlace(): Vector3
	local people = getPeople()
	local near = if #people > 0 then people[random:NextInteger(1, #people)].at else at
	local best, highest = places[1], -math.huge
	for _ = 1, 24 do
		local place = places[random:NextInteger(1, #places)]
		local toPerson = ((place - near) * FLAT).Magnitude
		local score = random:NextNumber(0, 30) - math.max(toPerson - Config.DriftWithin, 0) - math.max(25 - ((place - at) * FLAT).Magnitude, 0) * 2
		for _, old in visited do
			score -= math.max(35 - ((place - old) * FLAT).Magnitude, 0)
		end
		if score > highest then
			best, highest = place, score
		end
	end
	return best
end

local function wander(this: number)
	local place = pickPlace()
	remember(place)
	if not walkTo(this, place) then
		return
	end
	local roll = random:NextNumber()
	if roll < Config.RockChance then
		stay(this, "Rock", random:NextNumber(Config.RockSeconds.Min, Config.RockSeconds.Max))
	elseif roll < Config.RockChance + Config.StandChance then
		stay(this, "Stand", random:NextNumber(Config.StandSeconds.Min, Config.StandSeconds.Max))
	end
end

-- Goes to see what a noise was. Another noise starts it again.
local function search(this: number)
	local noise = heard :: Noise
	heard = nil
	setMode("Listen")
	local ends = os.clock() + Config.ListenSeconds
	speed = 0
	while run == this and os.clock() < ends do
		turnToward((noise.at - at) * FLAT, RunService.Heartbeat:Wait())
		tell()
	end
	-- Whatever she heard while she turned was the same thing.
	if heard then
		noise = heard
		heard = nil
	end
	local known = map :: WalkMap.WalkMap
	local goal = known.getNearest(noise.at, 14)
	if not goal or not walkTo(this, goal) then
		return
	end
	remember(goal)
	local function look(): boolean
		return stay(this, "Look", random:NextNumber(Config.LookSeconds.Min, Config.LookSeconds.Max))
	end
	if not look() then
		return
	end
	local close = {}
	for _, place in places do
		local distance = ((place - goal) * FLAT).Magnitude
		if distance > 9 and distance < Config.TriesWithin then
			table.insert(close, place)
		end
	end
	random:Shuffle(close)
	for index = 1, math.min(Config.PlacesToTry, #close) do
		if not walkTo(this, close[index]) or not look() then
			return
		end
	end
end

local function live(this: number)
	local listenedAt = 0
	local ears = RunService.Heartbeat:Connect(function()
		if os.clock() - listenedAt > Config.HearsEvery then
			listenedAt = os.clock()
			listen()
		end
	end)
	while run == this do
		if heard then
			search(this)
		else
			wander(this)
		end
		task.wait()
	end
	ears:Disconnect()
end

-- Coming and going ------------------------------------------------------------

local function vanish()
	run += 1
	isHere = false
	heard = nil
	speed = 0
	table.clear(visited)
	event:SetAttribute("At", nil)
	event:SetAttribute("Mode", nil)
	mode = "Stand"
end

local function appear(where: Vector3)
	vanish()
	at = Vector3.new(where.X, Config.FloorHeight, where.Z)
	isHere = true
	event:SetAttribute("Mode", mode)
	tell(true)
	task.spawn(live, run)
end

-- Yields the first time.
local function getMap(): WalkMap.WalkMap
	while isMapping do
		task.wait()
	end
	if not map then
		isMapping = true
		local ignore: { Instance } = table.clone(doors) :: any
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end
		local built = WalkMap.build({
			From = Config.MapFrom,
			To = Config.MapTo,
			FloorHeight = Config.FloorHeight,
			Radius = 1,
			Low = 0.7,
			High = 6.4,
			Ignore = ignore,
		}, Config.StartAt)
		places = built.getPlaces(9)
		map = built
		isMapping = false
	end
	return map :: WalkMap.WalkMap
end

-- Out of sight, and far from everyone.
local function pickStart(): Vector3
	local people = getPeople()
	local best, furthest = places[1], -1
	for _ = 1, 40 do
		local place = places[random:NextInteger(1, #places)]
		local nearest = math.huge
		for _, person in people do
			nearest = math.min(nearest, ((place - person.at) * FLAT).Magnitude)
		end
		-- Far enough is enough, so that it is not always the same corner.
		nearest = math.min(nearest, Config.AppearAway) + random:NextNumber(0, 5)
		if nearest > furthest then
			best, furthest = place, nearest
		end
	end
	return best
end

local function watch()
	local outSince: number? = nil
	while true do
		task.wait(0.5)
		local people = getPeople()
		if #people == 0 then
			outSince = nil
			if isHere then
				vanish()
			end
		elseif not isHere then
			getMap()
			for _, person in people do
				if person.at.Z > Config.MapFrom.Y and not outSince then
					outSince = os.clock()
				end
			end
			if outSince and os.clock() - outSince > Config.FirstAfter then
				appear(pickStart())
			end
		end
	end
end

-- For the automatic tests, and for what will follow.
function WomanService.getState(): { isHere: boolean, at: Vector3, facing: Vector3, speed: number, mode: Mode }
	return { isHere = isHere, at = at, facing = facing, speed = speed, mode = mode }
end

function WomanService.getMap(): WalkMap.WalkMap
	return getMap()
end

function WomanService.appearAt(where: Vector3)
	local nearest = getMap().getNearest(where, 20)
	appear(nearest or places[1])
end

function WomanService.Init()
	event = Instance.new("RemoteEvent")
	event.Name = "WomanEvent"
	event.Parent = ReplicatedStorage
	for _, door in (Workspace:WaitForChild("Hotel") :: any).Floor13.Homes:GetChildren() do
		if door:IsA("Model") and door:GetAttribute("Kind") == "Door" then
			door:SetAttribute("ClosedAt", door:GetPivot())
			table.insert(doors, door)
		end
	end
	DoorService.onUsed(function(player, object)
		if object:IsA("Model") and table.find(doors, object) then
			WomanService.makeNoise(object:GetPivot().Position, Config.HearsDoor)
		end
	end)
	HotelService.onReset(vanish)
	ScareService.addShortcut("WomanNear", "Woman in White: she comes to where you are", function(player)
		local character = player.Character
		if not character or character:GetPivot().Position.Y < FLOOR_ABOVE then
			return
		end
		-- About forty studs away, and then she hears them.
		local here = character:GetPivot().Position
		getMap()
		local best, nearest = places[1], math.huge
		for _, place in places do
			local off = math.abs(((place - here) * FLAT).Magnitude - 42)
			if off < nearest then
				best, nearest = place, off
			end
		end
		appear(best)
		heard = { at = here, loudness = 1 }
	end)
end

function WomanService.Start()
	task.spawn(watch)
end

return WomanService
