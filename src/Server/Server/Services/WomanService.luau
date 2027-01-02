--!strict
-- The Woman in White on floor 13. The server decides where she is and what she
-- is doing, and WomanController draws her. She wanders, rocks her empty arms,
-- goes to look when she hears something, and runs after whoever she sees. She
-- never sees or catches anyone who is by the lift, or who is hiding, unless they
-- have hidden in one place too long (StragglerService).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Woman
local See = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("See"))
local WalkMap = require(script.Parent.Parent:WaitForChild("WalkMap"))
local DoorService = require(script.Parent:WaitForChild("DoorService"))
local HidingService = require(script.Parent:WaitForChild("HidingService"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))
local TowelRoomService = require(script.Parent:WaitForChild("TowelRoomService"))

-- Door is waiting for one to open. Spot is the moment she sees someone, Wait is
-- standing outside a hiding place. Meet and Tilt are only for FirstSightService.
-- Halt is stopping dead beside someone who hid too long, Crane is her head
-- turning to them, and Tear is taking the door off.
export type Mode = "Walk" | "Stand" | "Rock" | "Listen" | "Look" | "Door" | "Spot" | "Chase" | "Wait" | "Catch" | "Meet" | "Tilt" | "Halt" | "Crane" | "Tear"
export type Straggler = { player: Player, spot: Model, isDue: boolean }
type Noise = { at: Vector3, loudness: number }
type Person = { player: Player, character: Model, at: Vector3, stance: string, isLit: boolean, isHidden: boolean, isSafe: boolean }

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
-- Someone she is sure she has seen, and how sure she is of each of the others.
local spotted: Player? = nil
local sureness: { [Player]: number } = {}
local isChasing = false
-- Until when she leaves somebody alone.
local safeUntil: { [Player]: number } = {}
-- How many batteries are in the generator. Each makes her worse.
local alert = 0
-- How many people still have lives. She is easier on one or two.
local teamSize = 5
-- The test menu can send her away until this time.
local restUntil = 0
-- She may not come back by herself, because something else needs her.
local isAway = false
-- The lift has power: she goes after everyone, whether she saw them or not.
local isHunting = false
local huntsAt = 0
-- Whoever has hidden in one place too long, and whether she is taking them now.
local straggler: Straggler? = nil
local isTaking = false
-- She stands still until then, and sees and hears nothing.
local frozenUntil = 0
local caughtListeners: { (player: Player) -> () } = {}

-- Calls the listener when she has caught someone, once their screen is black.
function WomanService.onCaught(listener: (player: Player) -> ())
	table.insert(caughtListeners, listener)
end

-- A setting, as it is for so many players.
local function get(name: string): any
	local few = (Config.ForFew :: any)[teamSize]
	if few and few[name] ~= nil then
		return few[name]
	end
	return (Config :: any)[name]
end

-- What the batteries in the generator add to something.
local function getGain(name: string): number
	return alert * (Config.PerBattery :: any)[name] * (get("BatteryGain") or 1)
end

local function pick(name: string): number
	local range: NumberRange = get(name)
	return random:NextNumber(range.Min, range.Max)
end

local function getPeople(): { Person }
	local people = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if HotelService.isInside(player) and character and character:GetAttribute("Placed") then
			local position = character:GetPivot().Position
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if position.Y > FLOOR_ABOVE and humanoid and humanoid.Health > 0 then
				table.insert(people, {
					player = player,
					character = character,
					at = position,
					stance = character:GetAttribute("Stance") or "Stand",
					isLit = character:GetAttribute("Flashlight") == true,
					isHidden = HidingService.isHidden(player),
					isSafe = position.Z < Config.MapFrom.Y or os.clock() < (safeUntil[player] or 0),
				})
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

-- Spends one frame standing still, if she has to. Returns whether she did.
local function holdStill(): boolean
	if os.clock() >= frozenUntil then
		return false
	end
	speed = 0
	setMode("Stand")
	tell()
	RunService.Heartbeat:Wait()
	return true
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
	if not isHere or isChasing or os.clock() < frozenUntil or from.Z < Config.MapFrom.Y then
		return
	end
	reach *= 1 + getGain("Senses")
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

-- Seeing ---------------------------------------------------------------------

-- Nothing solid between her eyes and them. She sees through glass.
local function isInView(person: Person, everyone: { Instance }): boolean
	local eyes = at + Vector3.yAxis * 6.3
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = everyone
	local low = if person.stance == "Crouch" then -0.6 else 0
	for _, height in { 1.3 + low * 1.5, low } do
		local step = person.at + Vector3.yAxis * height - eyes
		for _ = 1, 4 do
			local hit = Workspace:Raycast(eyes, step, params)
			if not hit then
				return true
			elseif See.isSolid(hit.Instance :: BasePart) then
				break
			end
			params:AddToFilter(hit.Instance)
		end
	end
	return false
end

local function getCharacters(people: { Person }): { Instance }
	local characters: { Instance } = {}
	for _, person in people do
		table.insert(characters, person.character)
	end
	return characters
end

-- 0 if she cannot see them, or up to 1 for someone right in front of her.
local function getSight(person: Person, characters: { Instance }): number
	if person.isHidden or person.isSafe then
		return 0
	end
	local isCrouched = person.stance == "Crouch"
	local away = (person.at - at) * FLAT
	local distance = away.Magnitude
	local reach = if isChasing
		then Config.ChaseSees
		elseif person.isLit then Config.SeesLit
		elseif isCrouched then Config.SeesCrouched
		else Config.SeesDark
	reach *= 1 + getGain("Senses")
	if distance > reach then
		return 0
	end
	local isNear = distance < Config.SeesNear * (if isCrouched then 0.5 else 1)
	if not isNear then
		local sideways = if isChasing then Config.ChaseSideways elseif mode == "Look" then Config.SeesLooking else Config.SeesSideways
		if facing:Dot(away.Unit) < math.cos(math.rad(sideways)) then
			return 0
		end
	end
	return if isInView(person, characters) then 1 - 0.95 * distance / reach else 0
end

local function look()
	local people = getPeople()
	local characters = getCharacters(people)
	local surest, most = nil :: Player?, 1
	for _, person in people do
		local sight = getSight(person, characters)
		local sure = sureness[person.player] or 0
		if sight > 0 then
			sure += Config.SeesEvery / (Config.SureFar + (Config.SureNear - Config.SureFar) * sight)
		else
			sure = math.max(sure - Config.SeesEvery * 0.5, 0)
		end
		sureness[person.player] = math.min(sure, 1.5)
		if sight > 0 and sure >= most then
			surest, most = person.player, sure
		end
	end
	if surest and not spotted and not isChasing then
		spotted = surest
	end
end

-- Walking --------------------------------------------------------------------

-- One step toward a point at up to some speed. Returns whether she is there.
local function step(target: Vector3, top: number, passed: number): boolean
	local away = (target - at) * FLAT
	turnToward(away, passed)
	-- Slower round sharp corners.
	local ahead = if away.Magnitude > 0.05 then math.clamp(facing:Dot(away.Unit), 0.15, 1) else 1
	local change = math.max(top, get("SearchSpeed")) / Config.SpeedUpSeconds * passed
	speed += math.clamp(top * ahead - speed, -change * 2, change)
	local distance = speed * passed
	if distance >= away.Magnitude then
		at = Vector3.new(target.X, Config.FloorHeight, target.Z)
		return true
	end
	at += away.Unit * distance
	return false
end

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

-- It is time to take somebody out.
local function isWanted(): boolean
	return straggler ~= nil and straggler.isDue
end

-- Stands still doing something, unless she hears something. Returns whether she
-- was left in peace.
local function stay(this: number, doing: Mode, seconds: number, isDeaf: boolean?): boolean
	setMode(doing)
	local ends = os.clock() + seconds
	while run == this and os.clock() < ends do
		if spotted or (not isDeaf and (heard or isWanted())) then
			return false
		end
		speed = 0
		tell()
		RunService.Heartbeat:Wait()
	end
	return run == this
end

-- Waits in front of a door while it swings open.
local function passDoor(this: number, door: Model, seconds: number)
	local closed = door:GetAttribute("ClosedAt") :: CFrame
	local begun = os.clock()
	local isOpen = false
	speed = 0
	task.spawn(function()
		DoorService.pushOpen(door, at, seconds)
		isOpen = true
	end)
	while run == this and not isOpen and os.clock() - begun < seconds + 2 do
		turnToward((closed * Vector3.new(2, 0, 0) - at) * FLAT, RunService.Heartbeat:Wait())
		tell()
	end
end

-- Walks there. Returns false if she heard or saw something on the way.
-- If she is only passing she does not slow down at the end.
local function walkTo(this: number, goal: Vector3, isDeaf: boolean?, isPassing: boolean?): boolean
	local ways = map and map.findPath(at, goal)
	if not ways then
		return true
	end
	local index = 1
	while run == this and index <= #ways do
		if holdStill() then
			continue
		end
		local passed = RunService.Heartbeat:Wait()
		if spotted or (not isDeaf and (heard or isWanted())) then
			return false
		end
		local target = ways[index]
		local door = getDoorAhead(target)
		if door then
			setMode("Door")
			passDoor(this, door, Config.DoorSeconds)
			continue
		end
		setMode("Walk")
		local top = get("SearchSpeed") + getGain("Search")
		if index == #ways and not isPassing then
			-- Gently to a stop at the end.
			top = math.min(top, math.max(((target - at) * FLAT).Magnitude * 3, 1.5))
		end
		if step(target, top, passed) then
			index += 1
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

-- Somewhere near one of the people, or anywhere if nobody is out there. At
-- least so far from a place, if one is given.
local function pickPlace(awayFrom: Vector3?, least: number?): Vector3
	local people = getPeople()
	local near = if #people > 0 then people[random:NextInteger(1, #people)].at else at
	local within = Config.DriftWithin
	-- Someone has hidden for long. She comes closer, as if by chance.
	if straggler and not awayFrom then
		near, within = straggler.spot:GetPivot().Position, Config.Straggler.WanderWithin
	end
	local best, highest = places[1], -math.huge
	for _ = 1, 24 do
		local place = places[random:NextInteger(1, #places)]
		local toPerson = ((place - near) * FLAT).Magnitude
		local score = random:NextNumber(0, 30) - math.max(toPerson - within, 0) - math.max(25 - ((place - at) * FLAT).Magnitude, 0) * 2
		if awayFrom and least then
			score -= math.max(least - ((place - awayFrom) * FLAT).Magnitude, 0) * 3
		end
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
	if roll < get("RockChance") then
		stay(this, "Rock", pick("RockSeconds"))
	elseif roll < get("RockChance") + Config.StandChance then
		stay(this, "Stand", random:NextNumber(Config.StandSeconds.Min, Config.StandSeconds.Max))
	end
end

-- Looks about, and then in a few places close by.
local function lookAround(this: number, goal: Vector3)
	remember(goal)
	local function lookAbout(): boolean
		return stay(this, "Look", random:NextNumber(Config.LookSeconds.Min, Config.LookSeconds.Max))
	end
	if not lookAbout() then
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
		if not walkTo(this, close[index]) or not lookAbout() then
			return
		end
	end
end

-- Goes to see what a noise was. Another noise starts it again.
local function search(this: number)
	local noise = heard :: Noise
	heard = nil
	setMode("Listen")
	local ends = os.clock() + Config.ListenSeconds
	speed = 0
	while run == this and os.clock() < ends and not spotted do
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
	lookAround(this, goal)
end

-- Chasing --------------------------------------------------------------------

local function getPerson(player: Player): Person?
	for _, person in getPeople() do
		if person.player == player then
			return person
		end
	end
	return nil
end

-- Leaves, and does not come back at once.
local function goAway(this: number, from: Vector3)
	heard = nil
	local place = pickPlace(from, 60)
	remember(from)
	remember(place)
	walkTo(this, place, true)
end

-- She saw them climb in. She cannot reach them there, so she stands outside.
local function waitOutside(this: number, spot: Model)
	local outside = spot:GetAttribute("Outside")
	local place = if typeof(outside) == "CFrame" then outside.Position else spot:GetPivot().Position
	local goal = (map :: WalkMap.WalkMap).getNearest(place, 8)
	if goal and not walkTo(this, goal, true) then
		return
	end
	setMode("Wait")
	local ends = os.clock() + random:NextNumber(Config.WaitSeconds.Min, Config.WaitSeconds.Max)
	while run == this and os.clock() < ends and not spotted do
		speed = 0
		turnToward((spot:GetPivot().Position - at) * FLAT, RunService.Heartbeat:Wait())
		tell()
	end
	if not spotted then
		goAway(this, place)
	end
end

-- Her face, the dark, and then they wake up in front of the lift.
local function catch(this: number, person: Person)
	local player, character = person.player, person.character
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	safeUntil[player] = os.clock() + 60
	sureness[player] = 0
	speed = 0
	root.Anchored = true
	character:SetAttribute("Caught", true)
	local away = (person.at - at) * FLAT
	if away.Magnitude > 0.2 then
		facing = away.Unit
	end
	setMode("Catch")
	tell(true)
	event:FireAllClients("Catch", player, CFrame.lookAt(at, at + facing))
	task.spawn(function()
		task.wait(Config.ScreamSeconds)
		if player.Parent then
			TowelRoomService.blackOut(player)
		end
		task.wait(0.45)
		if root.Parent then
			character:SetAttribute("Caught", nil)
			character:SetAttribute("Held", nil)
			root.Anchored = false
			if run == this then
				local spot = Config.WakeAt + Vector3.new((player.UserId % 3 - 1) * 1.6, 0, 0)
				character:PivotTo(CFrame.lookAt(spot, spot + Vector3.zAxis))
			end
		end
		safeUntil[player] = os.clock() + Config.LeftAloneSeconds
		if run ~= this or not player.Parent then
			return
		end
		for _, listener in caughtListeners do
			task.spawn(listener, player)
		end
		task.wait(2.5)
		-- Not if that was their last life.
		if run == this and player.Parent and player.Character == character then
			InteractionService.say(player, "You wake up by the lift")
		end
	end)
	local ends = os.clock() + Config.ScreamSeconds + 0.5
	while run == this and os.clock() < ends do
		tell()
		RunService.Heartbeat:Wait()
	end
end

-- Where she walks past a hiding place: from one point to another, and which way
-- that is. In a narrow place she walks closer by, or starts nearer.
local function getPass(spot: Model): (Vector3?, Vector3?)
	local known = map :: WalkMap.WalkMap
	local Numbers = Config.Straggler
	local outside = spot:GetAttribute("Outside") :: CFrame
	local ahead = (outside.LookVector * FLAT).Unit
	local across = Vector3.new(-ahead.Z, 0, ahead.X)
	local front = outside.Position * FLAT + Vector3.yAxis * Config.FloorHeight
	for _, before in { Numbers.PassFrom, 6, 4, 2 } do
		for _, out in { Numbers.PassOut, 0.5, -0.3 } do
			local best, stop, nearest = nil :: Vector3?, nil :: Vector3?, math.huge
			for side = -1, 1, 2 do
				local from = front + ahead * out - across * side * before
				local to = front + ahead * out + across * side * Numbers.PassBeyond
				local distance = ((from - at) * FLAT).Magnitude
				if distance < nearest and known.isClear(from, to) then
					best, stop, nearest = from, to, distance
				end
			end
			if best then
				return best, stop
			end
		end
	end
	return nil, nil
end

-- Walks past whoever has hidden too long, stops dead, turns her head to them,
-- tears the door off and pulls them out. They can still get away until she stops.
local function takeOut(this: number, who: Straggler)
	local player, spot = who.player, who.spot
	local Numbers = Config.Straggler
	local function isThere(): boolean
		return run == this and not spotted and HidingService.getSpot(player) == spot
	end
	heard = nil
	local from, stop = getPass(spot)
	local outside = spot:GetAttribute("Outside") :: CFrame
	local front = outside.Position * FLAT + Vector3.yAxis * Config.FloorHeight
	if not from or not stop then
		-- No room to walk past. She comes straight to it.
		from = (map :: WalkMap.WalkMap).getNearest(front, 8)
		stop = from
	end
	if not from or not stop then
		-- She cannot get there at all, so she must not try for ever.
		straggler = nil
		stay(this, "Stand", 1, true)
		return
	end
	if not walkTo(this, from, true, true) or not isThere() then
		return
	end
	while isThere() do
		if holdStill() then
			continue
		end
		setMode("Walk")
		if step(stop, get("SearchSpeed") + getGain("Search"), RunService.Heartbeat:Wait()) then
			break
		end
		tell()
	end
	-- From here on there is no way out.
	if not isThere() or not HidingService.trap(player, spot) then
		return
	end
	isTaking = true
	speed = 0
	event:SetAttribute("Straggler", player.UserId)
	event:SetAttribute("StragglerSpot", spot.Name)
	setMode("Halt")
	local function wait(seconds: number): boolean
		local ends = os.clock() + seconds
		while os.clock() < ends and run == this and HidingService.getSpot(player) == spot do
			tell()
			RunService.Heartbeat:Wait()
		end
		return run == this and HidingService.getSpot(player) == spot
	end
	local isHers = wait(Numbers.StillSeconds)
	if isHers then
		setMode("Crane")
		if spot:GetAttribute("Stance") == "Crouch" then
			-- From inside a crate only her feet can be seen, so all of her turns.
			local along = facing
			local toward = -(outside.LookVector * FLAT).Unit
			for index, jerk in Numbers.Jerks do
				local next = Numbers.Jerks[index + 1]
				isHers = isHers and wait(0.05)
				facing = along:Lerp(toward, jerk.To).Unit
				isHers = isHers and wait((if next then next.At else Numbers.TurnSeconds + Numbers.PauseSeconds) - jerk.At - 0.05)
			end
		else
			isHers = wait(Numbers.TurnSeconds + Numbers.PauseSeconds)
		end
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if isHers and character and root and root:IsA("BasePart") then
		local ahead = (outside.LookVector * FLAT).Unit
		local beside = (stop - front) * FLAT
		beside = if beside.Magnitude > 0.5 then (beside - ahead * beside:Dot(ahead)).Unit else Vector3.new(-ahead.Z, 0, ahead.X)
		-- Her hands land on the door.
		local isLow = spot:GetAttribute("Stance") == "Crouch"
		local gripOut = if isLow then Numbers.GripOutLow else Numbers.GripOut
		at = front + ahead * gripOut
		facing = -ahead
		safeUntil[player] = os.clock() + 60
		-- Their view goes with her now, and not with the hiding place.
		character:SetAttribute("Caught", true)
		root.Anchored = true
		setMode("Tear")
		tell(true)
		event:FireAllClients("Tear", player, spot)
		-- The door lands on the side she did not come from.
		local Times = Numbers.Tear
		task.spawn(HidingService.tearOpen, player, beside * 5.5 + ahead * 0.6, Times.Rip)
		-- Back with the door, in for them, and back again as she pulls.
		local furthest = Numbers.PullBack
		while furthest > 0.5 and not (map :: WalkMap.WalkMap).isClear(front, front + ahead * furthest) do
			furthest -= 0.3
		end
		local inside = character:GetPivot()
		-- At arm's length, by the neck, even with a wall close behind her.
		local head = character:FindFirstChild("Head")
		local neck = if head and head:IsA("BasePart") then head.Position.Y - head.Size.Y / 2 - root.Position.Y else 0.95
		local held = front + ahead * math.min(furthest - Numbers.ArmsLength, 0) + Vector3.yAxis * (Numbers.NeckAt.Out - neck)
		local pulled = CFrame.lookAt(held, held + ahead)
		local up = Numbers.NeckAt.Lifted - Numbers.NeckAt.Out
		local function glide(from: number, to: number, begins: number, ends: number, now: number): number
			local part = math.clamp((now - begins) / (ends - begins), 0, 1)
			return from + (to - from) * part * part * (3 - 2 * part)
		end
		local begun = os.clock()
		while run == this and os.clock() - begun < Times.Scream do
			local now = os.clock() - begun
			local out = glide(gripOut, math.min(Numbers.RipOut, furthest), Times.Rip, Times.Rip + 0.2, now)
			out = glide(out, if isLow then Numbers.ReachOutLow else Numbers.ReachOut, Times.Reach, Times.Reach + 0.13, now)
			out = glide(out, furthest, Times.Drag, Times.Out, now)
			at = front + ahead * out
			if now > Times.Drag and character.Parent then
				local part = glide(0, 1, Times.Drag, Times.Out, now)
				local lifted = glide(0, up, Times.Out - 0.1, Times.Lifted, now)
				character:PivotTo(inside:Lerp(pulled, part) + Vector3.yAxis * lifted)
				if not character:GetAttribute("Held") then
					-- HidingBodyController has them hang from her hand.
					character:SetAttribute("Held", true)
				end
			end
			tell()
			RunService.Heartbeat:Wait()
		end
		local person = getPerson(player)
		if person and run == this then
			catch(this, person)
			if run == this then
				stay(this, "Rock", pick("CalmSeconds"), true)
			end
		elseif character.Parent then
			character:SetAttribute("Caught", nil)
			character:SetAttribute("Held", nil)
			root.Anchored = false
		end
	else
		HidingService.untrap(player)
	end
	if run == this then
		isTaking = false
		heard = nil
	end
end

-- Runs after someone until she has them, or has lost them. Returns whether she
-- caught them.
local function chase(this: number, player: Player): boolean
	local known = map :: WalkMap.WalkMap
	local person = getPerson(player)
	if not person or person.isSafe then
		return false
	end
	heard = nil
	speed = 0
	local isNear = ((person.at - at) * FLAT).Magnitude < Config.SpotNear
	local seconds = if isNear then get("SpotSecondsNear") else get("SpotSeconds") - getGain("Spot")
	event:SetAttribute("Spotted", player.UserId)
	event:SetAttribute("SpotSeconds", seconds)
	setMode("Spot")
	local ends = os.clock() + seconds
	while run == this and os.clock() < ends do
		local now = getPerson(player)
		if now and not now.isHidden then
			turnToward((now.at - at) * FLAT, 1 / 60)
		end
		tell()
		RunService.Heartbeat:Wait()
	end

	isChasing = true
	setMode("Chase")
	local lastSeen, seenAt = person.at, os.clock()
	local ways: { Vector3 } = {}
	local index, pathAt, pathTo = 1, 0, Vector3.zero
	local checkedAt, isSeen = 0, true
	local stuckSince: number? = nil
	while run == this do
		local passed = RunService.Heartbeat:Wait()
		local people = getPeople()
		person = nil
		for _, other in people do
			if other.player == player then
				person = other
			end
		end
		if not person then
			break
		end
		local now = os.clock()
		if person.isHidden then
			local spot = HidingService.getSpot(player)
			isChasing = false
			if spot and now - seenAt < Config.SawHide then
				waitOutside(this, spot)
				return false
			end
			break
		elseif person.isSafe then
			-- By the lift. She turns away.
			isChasing = false
			stay(this, "Stand", 0.8, true)
			goAway(this, Config.StartAt)
			return false
		end
		if now - checkedAt > Config.SeesEvery then
			checkedAt = now
			isSeen = getSight(person, getCharacters(people)) > 0
		end
		if isSeen then
			seenAt = now
		end
		if isSeen or now - seenAt < Config.ChaseKnows then
			lastSeen = person.at
		end
		local distance = ((person.at - at) * FLAT).Magnitude
		-- Across a table she can still reach them.
		if isSeen and distance < (if stuckSince then Config.ReachDistance else Config.CatchDistance) then
			isChasing = false
			catch(this, person)
			if run == this then
				stay(this, "Rock", pick("CalmSeconds"), true)
			end
			return true
		end

		local goal = lastSeen * FLAT + Vector3.yAxis * Config.FloorHeight
		local target = goal
		if known.isClear(at, goal) then
			ways, index = {}, 1
			stuckSince = nil
		else
			if now - pathAt > Config.ChasePathEvery and (index > #ways or (goal - pathTo).Magnitude > 2) then
				pathAt, pathTo = now, goal
				-- As near as she can get, if they are where she cannot go.
				local reachable = known.getNearest(goal, 12)
				ways = if reachable then known.findPath(at, reachable) or {} else {}
				index = 1
			end
			target = ways[index] or at
			if index > #ways then
				stuckSince = stuckSince or now
			elseif ((target - at) * FLAT).Magnitude > 1.5 then
				stuckSince = nil
			end
		end
		if stuckSince and now - (stuckSince :: number) > Config.ChaseStuckSeconds then
			isChasing = false
			goAway(this, at)
			return false
		end
		if not isSeen and now - seenAt > Config.ChaseKnows and ((goal - at) * FLAT).Magnitude < 2 then
			break
		end
		local door = getDoorAhead(target)
		if door then
			passDoor(this, door, Config.ChaseDoorSeconds)
			continue
		end
		if index > #ways and (target - at).Magnitude < 0.1 then
			speed = 0
			turnToward((person.at - at) * FLAT, passed)
		elseif step(target, get("ChaseSpeed") + getGain("Chase"), passed) then
			index += 1
		end
		tell()
	end
	isChasing = false
	if run == this then
		lookAround(this, at)
	end
	return false
end

-- The nearest one she can still get to.
local function findPrey(): Player?
	local prey, nearest = nil :: Player?, math.huge
	for _, person in getPeople() do
		local distance = ((person.at - at) * FLAT).Magnitude
		if not person.isSafe and not person.isHidden and distance < nearest then
			prey, nearest = person.player, distance
		end
	end
	return prey
end

local function live(this: number, isStanding: boolean)
	local listenedAt, lookedAt = 0, 0
	local senses = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if isChasing or isTaking or mode == "Spot" or mode == "Catch" or now < frozenUntil then
			return
		end
		if now - listenedAt > Config.HearsEvery then
			listenedAt = now
			listen()
		end
		if now - lookedAt > Config.SeesEvery then
			lookedAt = now
			look()
		end
	end)
	if isStanding then
		stay(this, "Stand", 4)
	end
	while run == this do
		if holdStill() then
			continue
		end
		if isHunting and not spotted and os.clock() > huntsAt then
			spotted = findPrey()
		end
		local seen = spotted
		if seen then
			spotted = nil
			table.clear(sureness)
			local hasCaught = chase(this, seen)
			-- Nothing she saw or heard while she ran still matters.
			heard = nil
			spotted = nil
			if not hasCaught and get("RestsWhenLost") and not isHunting and run == this then
				stay(this, "Rock", pick("CalmSeconds"), true)
			end
			huntsAt = os.clock() + Config.HuntEvery
		elseif straggler and straggler.isDue then
			takeOut(this, straggler)
		elseif heard then
			search(this)
		else
			wander(this)
		end
		task.wait()
	end
	senses:Disconnect()
end

-- Coming and going ------------------------------------------------------------

local function vanish()
	run += 1
	isHere = false
	heard = nil
	spotted = nil
	isChasing, isTaking = false, false
	speed = 0
	table.clear(sureness)
	table.clear(visited)
	event:SetAttribute("At", nil)
	event:SetAttribute("Mode", nil)
	mode = "Stand"
end

-- With a direction, she stands facing that way for a while first.
local function appear(where: Vector3, direction: Vector3?)
	vanish()
	at = Vector3.new(where.X, Config.FloorHeight, where.Z)
	isHere = true
	event:SetAttribute("Mode", mode)
	if direction then
		facing = (direction * FLAT).Unit
	end
	tell(true)
	task.spawn(live, run, direction ~= nil)
end

-- Yields the first time.
local function getMap(): WalkMap.WalkMap
	while isMapping do
		task.wait()
	end
	if not map then
		isMapping = true
		local ignore: { Instance } = table.clone(doors) :: any
		-- Shut now, but open by the time she is there.
		table.insert(ignore, (Workspace :: any).Hotel.Floor13.Gate.Blocker)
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
		for _, place in built.getPlaces(9) do
			if ((place - Config.StartAt) * FLAT).Magnitude > Config.KeepsOutOf then
				table.insert(places, place)
			end
		end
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
		elseif not isHere and not isAway and os.clock() > restUntil then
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

-- She has somebody, or is after them.
function WomanService.isBusy(): boolean
	return isChasing or isTaking or spotted ~= nil or mode == "Spot" or mode == "Catch"
end

-- She stops where she is, and notices nobody until it is over.
function WomanService.freeze(seconds: number)
	frozenUntil = math.max(frozenUntil, os.clock() + seconds)
	heard = nil
	table.clear(sureness)
end

-- It was over sooner. She goes on after so many seconds.
function WomanService.thaw(seconds: number)
	frozenUntil = math.min(frozenUntil, os.clock() + seconds)
end

-- For the automatic tests, and for what will follow.
function WomanService.getState(): { isHere: boolean, at: Vector3, facing: Vector3, speed: number, mode: Mode }
	return { isHere = isHere, at = at, facing = facing, speed = speed, mode = mode }
end

function WomanService.getMap(): WalkMap.WalkMap
	return getMap()
end

function WomanService.appearAt(where: Vector3, direction: Vector3?)
	local nearest = getMap().getNearest(where, 20)
	appear(nearest or places[1], direction)
end

-- Only stands there to be looked at. She does nothing by herself until she has
-- been hidden again.
function WomanService.pose(where: Vector3, direction: Vector3, doing: Mode)
	vanish()
	at = Vector3.new(where.X, Config.FloorHeight, where.Z)
	facing = (direction * FLAT).Unit
	setMode(doing)
	tell(true)
end

function WomanService.hide()
	vanish()
end

-- Gone, and she stays gone until this is called with false.
function WomanService.setAway(away: boolean)
	isAway = away
	if away then
		vanish()
	end
end

-- She goes after everyone who is not by the lift or hiding.
function WomanService.setHunting(on: boolean)
	isHunting = on
	huntsAt = 0
end

-- For the automatic tests: where she would walk past a hiding place.
function WomanService.getPass(spot: Model): (Vector3?, Vector3?)
	getMap()
	return getPass(spot)
end

-- Whoever has hidden in one place too long, or nil.
function WomanService.setStraggler(who: Straggler?)
	straggler = who
end

-- How many batteries are in the generator.
function WomanService.setAlert(batteries: number)
	alert = batteries
end

-- How many people still have lives.
function WomanService.setTeamSize(size: number)
	teamSize = size
end

function WomanService.getTeamSize(): number
	return teamSize
end

-- For the automatic tests: a setting as it is right now.
function WomanService.getSetting(name: string): any
	return get(name)
end

-- She is sure of someone, wherever they are.
function WomanService.notice(player: Player)
	spotted = player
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
	HidingService.onMoved(function(player, spot, isIn)
		WomanService.makeNoise(spot:GetPivot().Position, if isIn then Config.HearsHideIn else Config.HearsHideOut)
	end)
	Players.PlayerRemoving:Connect(function(player)
		safeUntil[player] = nil
		sureness[player] = nil
		if spotted == player then
			spotted = nil
		end
	end)
	HotelService.onReset(function()
		isAway, isHunting = false, false
		vanish()
	end)
	ScareService.addShortcut("WomanRest", "Woman in White: stay away for two minutes", function()
		restUntil = os.clock() + 120
		vanish()
	end)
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
