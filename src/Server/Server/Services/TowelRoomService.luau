--!strict
-- What happens in room 1207. Once it is unlocked, everyone is told to inspect
-- the opening at the end of the path, and sees how many are in it. When the
-- team is there, the Observer bursts through the towels and follows them out at
-- a walk. He never kills: anyone he reaches blacks out and wakes in the
-- corridor. When the room is empty the door slams, and that is the end for now.
-- The server decides everything here. TowelRoomScareController draws it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("ScareConfig")).Room1207
local Room = require(Shared:WaitForChild("HotelConfig")).TowelRoom
local DoorService = require(script.Parent:WaitForChild("DoorService"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))
local JournalService = require(script.Parent:WaitForChild("JournalService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))
local WindowScareService = require(script.Parent:WaitForChild("WindowScareService"))

type Person = { player: Player, character: Model, at: Vector3, isInRoom: boolean, isInOpening: boolean }

local TowelRoomService = {}

local FLAT = Vector3.new(1, 0, 1)
local INSPECT = "Inspect the opening in the room"
local ESCAPE = "Get out of room 1207"

local event: RemoteEvent
local door: Instance
-- Goes up at every reset, so anything still waiting knows to stop.
local run = 0
local stage = "Closed"
-- What each player's screen says now, so it is only sent when it changes.
local shown: { [Player]: string } = {}
-- Already caught, and on their way to the corridor.
local caught: { [Player]: boolean } = {}

-- From the door to the opening, on the floor.
local path: { Vector3 } = {}

local function getPeople(): { Person }
	local people = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if HotelService.isInside(player) and character and character:GetAttribute("Placed") and root and root:IsA("BasePart") then
			local at, box = root.Position, Room.Box
			local isInRoom = at.X > box.Min.X and at.X < box.Max.X and at.Y > box.Min.Y and at.Y < box.Max.Y and at.Z > box.Min.Z and at.Z < box.Max.Z
			table.insert(people, {
				player = player,
				character = character,
				at = at,
				isInRoom = isInRoom,
				isInOpening = isInRoom and ((at - Config.Middle) * FLAT).Magnitude < Config.OpeningRadius,
			})
		end
	end
	return people
end

-- Floor 12's music. FloorSoundController plays it.
local function setMood(mood: string?)
	local floor = (Workspace :: any).Hotel.Floor12
	floor:SetAttribute("MoodSince", Workspace:GetServerTimeNow())
	floor:SetAttribute("Mood", mood)
end

local function countWhere(people: { Person }, isCounted: (Person) -> boolean): number
	local count = 0
	for _, person in people do
		if isCounted(person) then
			count += 1
		end
	end
	return count
end

-- The line at the bottom of one player's screen. An empty text takes it away.
local function show(player: Player, text: string, count: string)
	local all = `{text}|{count}`
	if (shown[player] or "|") ~= all then
		shown[player] = all
		event:FireClient(player, "Line", text, count)
	end
end

local function clearLines()
	for _, player in Players:GetPlayers() do
		show(player, "", "")
	end
end

-- Waiting for the team -------------------------------------------------------

-- Returns once everyone is in the opening, or once it has waited long enough
-- for those who are not. Returns false if the shift ended.
local function waitForTeam(this: number): boolean
	local since: number? = nil
	local nextNudge = 0
	while run == this do
		local people = getPeople()
		local total = #people
		local inOpening = countWhere(people, function(person)
			return person.isInOpening
		end)
		for _, person in people do
			show(person.player, INSPECT, `{inOpening}/{total} players`)
		end
		if inOpening == 0 then
			since = nil
		else
			local begun = since or os.clock()
			if not since then
				since = begun
				nextNudge = begun + Config.NudgeAfter
			end
			local isSomebodyElsewhere = countWhere(people, function(person)
				return person.isInRoom
			end) < total
			local limit = if isSomebodyElsewhere then Config.ElsewhereSeconds else Config.StragglerSeconds
			-- He cannot be in two places at once.
			if (inOpening == total or os.clock() - begun > limit) and not WindowScareService.isThere() then
				return true
			end
			if os.clock() > nextNudge then
				nextNudge = os.clock() + Config.NudgeEvery
				for _, person in people do
					if person.isInRoom and not person.isInOpening then
						event:FireClient(person.player, "Nudge")
					end
				end
			end
		end
		task.wait(0.1)
	end
	return false
end

-- The first place with nobody near it, or the one furthest from everybody.
local function pickHole(): number
	local best, furthest = 1, -1
	for index, hole in Config.Holes do
		local nearest = math.huge
		for _, person in getPeople() do
			if person.isInRoom then
				nearest = math.min(nearest, ((person.at - hole) * FLAT).Magnitude)
			end
		end
		if nearest > Config.HoleClear then
			return index
		elseif nearest > furthest then
			best, furthest = index, nearest
		end
	end
	return best
end

-- The chase ------------------------------------------------------------------

-- Around the fire and never through it.
local function steer(from: Vector3, to: Vector3): Vector3
	local middle = Config.Middle * FLAT
	local away = to - from
	if away.Magnitude < 0.05 then
		return Vector3.zero
	end
	local direction = away.Unit
	local along = math.clamp((middle - from):Dot(direction), 0, away.Magnitude)
	local closest = from + direction * along
	if along <= 0 or (closest - middle).Magnitude >= Config.FireRadius then
		return direction
	end
	-- Along the circle, whichever way is shorter.
	local out = from - middle
	local side = if out:Cross(to - middle).Y >= 0 then 1 else -1
	local tangent = Vector3.yAxis:Cross(out).Unit * side
	-- Pushed outward if he is already too close to it.
	return (tangent + out.Unit * math.clamp(Config.FireRadius - out.Magnitude, -0.4, 1)).Unit
end

-- How far along the path a place is, in studs from the door.
local function getPathDistance(at: Vector3): number
	local total, best, nearest = 0, 0, math.huge
	for index = 1, #path - 1 do
		local from, to = path[index], path[index + 1]
		local line = to - from
		local part = math.clamp((at - from):Dot(line) / line:Dot(line), 0, 1)
		local away = (at - from - line * part).Magnitude
		if away < nearest then
			nearest = away
			best = total + line.Magnitude * part
		end
		total += line.Magnitude
	end
	return best
end

local function getPathPoint(distance: number): Vector3
	for index = 1, #path - 1 do
		local line = path[index + 1] - path[index]
		if distance <= line.Magnitude then
			return path[index] + line.Unit * math.max(distance, 0)
		end
		distance -= line.Magnitude
	end
	return path[#path]
end

local function getGrabSeconds(): number
	return Config.Grab.LiftSeconds + Config.Grab.HoldSeconds + Config.Grab.ShriekSeconds
end

-- Lifts them off the floor and holds them there, for everyone to see. `him` is
-- where he stands, facing them.
local function hold(this: number, person: Person, him: CFrame)
	local root = person.character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	event:FireAllClients("Grab", person.player, him)
	root.Anchored = true
	local from = person.character:GetPivot()
	local held = him * CFrame.new(0, Config.Grab.Height + (from.Position.Y - him.Position.Y), -3.4) * CFrame.Angles(0, math.pi, 0)
	local begun = os.clock()
	while run == this and person.character.Parent and os.clock() - begun < getGrabSeconds() do
		local part = math.min((os.clock() - begun) / Config.Grab.LiftSeconds, 1)
		person.character:PivotTo(from:Lerp(held, 1 - (1 - part) ^ 3))
		RunService.Heartbeat:Wait()
	end
end

-- With `him`, he lifts them to his face first. Then a black screen, and the
-- corridor. Nobody is hurt.
local function catch(this: number, person: Person, him: CFrame?)
	if caught[person.player] then
		return
	end
	caught[person.player] = true
	show(person.player, "", "")
	if him then
		hold(this, person, him)
		if run ~= this then
			return
		end
	end
	event:FireClient(person.player, "Caught")
	task.wait(0.4)
	if run == this and person.character.Parent then
		local root = person.character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			root.Anchored = false
		end
		local offset = Vector3.new((person.player.UserId % 3 - 1) * 1.6, 0, 0)
		local spot = Config.WakeSpot + offset
		person.character:PivotTo(CFrame.lookAt(spot, spot + Vector3.zAxis))
	end
	task.wait(Config.BlackoutSeconds)
	if run == this then
		InteractionService.say(person.player, "You wake up in the corridor")
	end
end

-- He goes for whoever is furthest behind, until the room is empty.
-- He holds one at a time, and the others may use that to run. Returns how long
-- until whoever he caught last is awake, or 0.
local function chase(this: number, start: Vector3): number
	local at = start * FLAT
	local onPath: number? = nil
	local facing = (Config.Middle * FLAT - at).Unit
	local begun = os.clock()
	local awakeAt = 0
	local isHoldingUntil = 0
	while run == this do
		local passed = RunService.Heartbeat:Wait()
		local seconds = os.clock() - begun
		local target: Vector3? = nil
		local furthest = -1
		local isAnyoneInside = false
		local isHolding = os.clock() < isHoldingUntil
		for _, person in getPeople() do
			if person.isInRoom and not caught[person.player] then
				isAnyoneInside = true
				show(person.player, ESCAPE, "")
				local away = (person.at * FLAT) - at
				if isHolding then
					continue
				elseif away.Magnitude < Config.CatchDistance then
					isHolding = true
					isHoldingUntil = os.clock() + getGrabSeconds() + 0.4
					awakeAt = isHoldingUntil + Config.BlackoutSeconds + Config.WakeSeconds
					facing = if away.Magnitude > 0.3 then away.Unit else facing
					local floor = Vector3.new(at.X, Config.Middle.Y, at.Z)
					local him = CFrame.lookAt(floor, floor + facing)
					event:SetAttribute("At", him)
					task.spawn(catch, this, person, him)
				elseif seconds > Config.LongestSeconds then
					awakeAt = os.clock() + Config.BlackoutSeconds + Config.WakeSeconds
					task.spawn(catch, this, person)
				else
					-- In the opening counts as further behind than the path.
					local behind = if person.isInOpening then 1000 - ((person.at * FLAT) - at).Magnitude else getPathDistance(person.at * FLAT)
					if behind > furthest then
						furthest, target = behind, person.at * FLAT
					end
				end
			else
				show(person.player, "", "")
			end
		end
		if not isAnyoneInside then
			return math.max(awakeAt - os.clock(), 0)
		end
		if isHolding then
			continue
		end

		local speed = if seconds > Config.ImpatientAfter then math.min(Config.WalkSpeed + (seconds - Config.ImpatientAfter), Config.ImpatientSpeed) else Config.WalkSpeed
		local step = speed * passed
		local before = at
		if target then
			local entrance = path[#path]
			local isTargetInOpening = furthest > 500
			if onPath then
				local goal = if isTargetInOpening then math.huge else getPathDistance(target)
				onPath += math.clamp(goal - onPath, -step, step)
				-- Never out into the corridor.
				onPath = math.max(onPath, 3)
				at = getPathPoint(onPath)
				if isTargetInOpening and (at - entrance).Magnitude < 0.1 then
					onPath = nil
				end
			else
				local goal = if isTargetInOpening then target else entrance
				at += steer(at, goal) * math.min(step, (goal - at).Magnitude)
				if not isTargetInOpening and (at - entrance).Magnitude < 0.2 then
					onPath = getPathDistance(entrance)
				end
			end
		end
		local moved = at - before
		if moved.Magnitude > 0.001 then
			facing = facing:Lerp(moved.Unit, 1 - math.exp(-6 * passed))
			facing = if facing.Magnitude > 0.05 then facing.Unit else moved.Unit
		end
		local floor = Vector3.new(at.X, Config.Middle.Y, at.Z)
		event:SetAttribute("At", CFrame.lookAt(floor, floor + facing))
	end
	return 0
end

-- The whole thing ------------------------------------------------------------

local function isAnyoneIn(): boolean
	return countWhere(getPeople(), function(person)
		return person.isInRoom
	end) > 0
end

local function isDoorwayClear(): boolean
	return countWhere(getPeople(), function(person)
		return math.abs(person.at.X) < 4 and math.abs(person.at.Z - 993) < 2.2 and person.at.Y > 119
	end) == 0
end

local function finish(this: number, asleepFor: number)
	stage = "Over"
	clearLines()
	-- Whoever was caught last is awake to see it.
	task.wait(Config.SlamAfter + asleepFor)
	local latest = os.clock() + 4
	-- Nobody is hit by it, but nobody can hold it up by standing there either.
	while run == this and os.clock() < latest and not isDoorwayClear() do
		task.wait(0.05)
	end
	if run ~= this then
		return
	end
	DoorService.slam(door, true)
	if run ~= this then
		return
	end
	event:FireAllClients("Gone")
	setMood(nil)
	ScareService.keepQuiet(Config.QuietAfter)
	-- Someone who slipped back in at the last moment is not left in there.
	for _, person in getPeople() do
		if person.isInRoom then
			caught[person.player] = nil
			task.spawn(catch, this, person)
		end
	end
	task.wait(Config.ReportAfter)
	if run == this then
		JournalService.setJob("Something is living in room 1207. Go down to reception and report to the receptionist.")
		InteractionService.announce("Report to the receptionist")
		stage = "Report"
	end
end

local function play()
	local this = run
	stage = "Waiting"
	-- Nothing here hints that something is waiting for them.
	JournalService.setJob("Room 1207 is open. Inspect the opening in the room.")
	local hole = 1
	while true do
		if not waitForTeam(this) then
			return
		end
		stage = "Quiet"
		ScareService.keepQuiet(Config.LongestSeconds + Config.QuietAfter)
		-- Nobody may shut the others in.
		task.spawn(DoorService.holdOpen, door)
		-- Long enough to see that everyone is there.
		task.wait(1)
		if run ~= this then
			return
		end
		clearLines()
		task.wait(Config.LookSeconds - 1)
		if run ~= this then
			return
		end
		hole = pickHole()
		event:FireAllClients("Hush", hole)
		task.wait(Config.HushSeconds)
		if run ~= this then
			return
		end
		-- He does not come for an empty room.
		if countWhere(getPeople(), function(person)
			return person.isInOpening
		end) > 0 then
			break
		end
		stage = "Waiting"
		event:FireAllClients("Calm")
		DoorService.release(door)
	end

	stage = "Burst"
	hole = pickHole()
	local place = Config.Holes[hole]
	local inward = ((Config.Middle - place) * FLAT).Unit
	local start = place + inward * Config.LungeDistance
	event:SetAttribute("At", CFrame.lookAt(start, start + inward))
	event:FireAllClients("Burst", hole)
	setMood("Chase")
	task.wait(Config.LungeSeconds + Config.ScreamSeconds + Config.StareSeconds)
	if run ~= this then
		return
	end
	stage = "Chase"
	event:FireAllClients("Walk")
	local asleepFor = chase(this, start)
	if run == this then
		finish(this, asleepFor)
	end
end

local function reset()
	run += 1
	stage = "Closed"
	table.clear(shown)
	table.clear(caught)
	event:FireAllClients("Clear")
	setMood(nil)
end

-- The line at the bottom of one player's screen, for what comes after.
function TowelRoomService.showLine(player: Player, text: string, count: string)
	show(player, text, count)
end

-- A black screen for a moment. The caller moves them meanwhile.
function TowelRoomService.blackOut(player: Player)
	event:FireClient(player, "Caught")
end

function TowelRoomService.getStage(): string
	return stage
end

function TowelRoomService.isAnyoneIn(): boolean
	return isAnyoneIn()
end

function TowelRoomService.Init()
	for index = 1, #Room.Path - 1 do
		table.insert(path, Room.Path[index])
	end
	table.insert(path, Vector3.new(Config.Middle.X, 0, Config.Middle.Z - Config.OpeningRadius + 0.5))

	door = (Workspace:WaitForChild("Hotel") :: any).Floor12.Doors.Room1207
	event = Instance.new("RemoteEvent")
	event.Name = "TowelRoomEvent"
	event.Parent = ReplicatedStorage
	Players.PlayerRemoving:Connect(function(player)
		shown[player] = nil
		caught[player] = nil
	end)
	DoorService.onUnlocked(function(object)
		if object == door and stage == "Closed" then
			play()
		end
	end)
	HotelService.onReset(reset)
	-- A shortcut in the test menu, so the key need not be found each time.
	ScareService.addShortcut("GoToRoom1207", "Go to room 1207, unlocked", function(player)
		if player.Character then
			player.Character:PivotTo(CFrame.lookAt(Vector3.new(0, 123, 984), Vector3.new(0, 123, 992)))
		end
		DoorService.holdOpen(door)
		DoorService.release(door)
	end)
end

return TowelRoomService
