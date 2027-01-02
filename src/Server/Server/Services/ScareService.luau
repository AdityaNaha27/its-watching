--!strict
-- Decides when something wrong happens, and to whom. A shift uses only a few
-- scares, each only as often as its limit, with long quiet stretches between.
-- What only one player sees is shown by ScareController on their own screen.
-- What everyone sees or hears happens here. Every number is in ScareConfig.
--
-- Each scare has a `try`. It looks for a good moment, starts the scare and
-- returns true, or returns false and changes nothing. The test menu passes the
-- player who asked, and then the rules about the right moment are relaxed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig"))
local CameraDeskService = require(script.Parent:WaitForChild("CameraDeskService"))
local DoorService = require(script.Parent:WaitForChild("DoorService"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))

type Scare = {
	-- Shown in the test menu, with where to stand for it.
	label: string,
	hint: string,
	try: (tester: Player?) -> boolean,
}

local ScareService = {}

local random = Random.new()
local event: RemoteEvent
local testEvent: RemoteEvent
local hotel: Instance
local scares: { [string]: Scare } = {}
-- The order they were added in, for the test menu.
local names: { string } = {}

-- How often each has happened this shift, and how often to each player.
local uses: { [string]: number } = {}
local usesByPlayer: { [string]: { [number]: number } } = {}
local usedCount = 0
local limit = 0
local nextAt = math.huge
local isPaused = false
-- One at a time. Cleared when the scare is over.
local activeName: string? = nil
local activeSince = 0
-- The one happening now counts toward the limits. Test menu ones do not.
local isCounted = false
-- Who has been sent a scare of their own, and must report back.
local waitingFor: Player? = nil
-- He has already laughed for the others during this scare.
local hasLaughed = false
-- The jumpscare on the cameras, and who watches it over their shoulder.
local BEHIND = "OfficeFromBehind"
local audience: { [Player]: boolean } = {}
-- Goes up at every reset, so an old scare knows to stop.
local run = 0
-- Somebody across the street has his own turn, beside the random ones.
local quietUntil = 0
local streetAt = math.huge
local secondsInReception = 0
local hasVisitedFloor7 = false
local hasSeenPram = false
local pram: { parts: { [BasePart]: CFrame }, solid: { [BasePart]: boolean }, middle: Vector3 }
local isPramMoved = false

-- Looking around -------------------------------------------------------------

type Person = { player: Player, head: Vector3, root: BasePart }

local function getPeople(): { Person }
	local people = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local head = character and character:FindFirstChild("Head")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if
			HotelService.isInside(player)
			and character
			and character:GetAttribute("Placed")
			and head
			and head:IsA("BasePart")
			and root
			and root:IsA("BasePart")
		then
			table.insert(people, { player = player, head = head.Position, root = root })
		end
	end
	return people
end

local function shuffle<T>(list: { T }): { T }
	random:Shuffle(list)
	return list
end

-- Everyone in a good place for it. With a tester, only them.
local function pickPeople(tester: Player?, isGood: (Person) -> boolean): { Person }
	local good = {}
	for _, person in getPeople() do
		if (not tester or person.player == tester) and isGood(person) then
			table.insert(good, person)
		end
	end
	return shuffle(good)
end

local function isOnFloor7(person: Person): boolean
	return person.head.Y > 55 and person.head.Y < 80
end

local function isAtMonitors(person: Person): boolean
	local desk = (hotel :: any).Office.Monitors.Monitor2 :: BasePart
	return (person.head - desk.Position).Magnitude < Config.WatchDistance and person.head.Z > desk.Position.Z
end

local function nearest(point: Vector3): number
	local distance = math.huge
	for _, person in getPeople() do
		distance = math.min(distance, (person.head - point).Magnitude)
	end
	return distance
end

-- Could anyone see this spot, whichever way they are facing?
local function isInSight(point: Vector3): boolean
	local params = RaycastParams.new()
	local ignored: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignored, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignored
	for _, person in getPeople() do
		local away = point - person.head
		if away.Magnitude < 110 then
			local hit = Workspace:Raycast(person.head, away, params)
			if not hit or (hit.Position - point).Magnitude < 1.5 then
				return true
			end
		end
	end
	return false
end

-- Where the glass doors to the street can be seen from.
local function isInReception(person: Person): boolean
	local at = person.head
	return at.X > -28 and at.X < 14 and at.Y > 0 and at.Y < 12 and at.Z > 963 and at.Z < 1010
end

local function getClosedRooms(): { Model }
	local rooms = {}
	for _, door in (hotel :: any).Floor7.Doors:GetChildren() do
		if door:IsA("Model") and door:GetAttribute("Kind") == "Sealed" then
			table.insert(rooms, door)
		end
	end
	return shuffle(rooms)
end

local function getLeaf(door: Model): BasePart
	return door:FindFirstChild("Leaf") :: BasePart
end

-- Limits ---------------------------------------------------------------------

local function getUsesBy(name: string, player: Player): number
	local list = usesByPlayer[name]
	return list and list[player.UserId] or 0
end

-- `amount` is 1, or -1 to take back one that nobody saw.
local function countUse(name: string, player: Player?, amount: number)
	usedCount += amount
	uses[name] = (uses[name] or 0) + amount
	if player then
		local list = usesByPlayer[name] or {}
		usesByPlayer[name] = list
		list[player.UserId] = (list[player.UserId] or 0) + amount
	end
end

-- Those counted by player are checked by the scare itself, when it picks one.
local function isUsedUp(name: string): boolean
	if Config.MostPerPlayer[name] then
		return false
	end
	return (uses[name] or 0) >= (Config.MostPerShift[name] or 1)
end

-- Starting and ending --------------------------------------------------------

local function begin(name: string)
	activeName = name
	activeSince = os.clock()
	isCounted = false
end

local function finish(name: string)
	if activeName == name then
		activeName = nil
		waitingFor = nil
		nextAt = os.clock() + random:NextNumber(Config.Director.QuietBetween.Min, Config.Director.QuietBetween.Max)
	end
end

-- Sends a scare to the one player who will see it.
local function sendTo(name: string, player: Player, ...: any)
	begin(name)
	waitingFor = player
	hasLaughed = false
	event:FireClient(player, name, ...)
end

local function add(name: string, scare: Scare)
	scares[name] = scare
	table.insert(names, name)
end

-- On the monitors ------------------------------------------------------------

local function getWorkingCamera(): string
	local cameraB = (hotel :: any).Floor7.Cameras.CameraB :: Instance
	return if cameraB:GetAttribute("CameraLive") then "CameraB" else "CameraA"
end

add("FigureOnCamera", {
	label = "1. Figure on camera",
	hint = "Stand at the office monitors",
	try = function(tester)
		for _, person in pickPeople(tester, isAtMonitors) do
			sendTo("FigureOnCamera", person.player, getWorkingCamera())
			return true
		end
		return false
	end,
})

add("ExtraPerson", {
	label = "2. Extra person on camera",
	hint = "Stand at the office monitors. Alone, it shows you yourself",
	try = function(tester)
		for _, person in pickPeople(tester, isAtMonitors) do
			for _, other in shuffle(getPeople()) do
				local z = other.root.Position.Z
				-- In the corridor, where a camera can see them.
				if other.player ~= person.player and isOnFloor7(other) and math.abs(other.root.Position.X) < 3.5 and z > 952 and z < 1004 then
					sendTo("ExtraPerson", person.player, getWorkingCamera(), other.player)
					return true
				end
			end
			if tester then
				sendTo("ExtraPerson", person.player, getWorkingCamera(), nil)
				return true
			end
		end
		return false
	end,
})

-- Shows him behind whoever checks the cameras after the fuse. They are held
-- there until it is over. Teammates at the desk see it too, but may walk away.
-- `onDone` hears whether it came as far as the scream. Nothing random may get
-- in the way of it.
local function showBehind(watcher: Player, onDone: (wasScreamed: boolean) -> ()): boolean
	if activeName == BEHIND then
		return false
	end
	if activeName then
		event:FireAllClients("Clear")
		finish(activeName)
	end
	table.clear(audience)
	for _, person in pickPeople(nil, isAtMonitors) do
		if person.player ~= watcher then
			audience[person.player] = true
		end
	end
	CameraDeskService.open(watcher, true)
	sendTo(BEHIND, watcher, true)
	-- The office's music breaks off, until the screens are back.
	;(hotel :: any).Office:SetAttribute("MusicOver", true)
	for player in audience do
		event:FireClient(player, BEHIND, false)
	end
	uses[BEHIND] = (uses[BEHIND] or 0) + 1
	local this = run
	task.spawn(function()
		local function isGoing(): boolean
			local character = watcher.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			return run == this
				and activeName == BEHIND
				and humanoid ~= nil
				and humanoid.Health > 0
				and os.clock() - activeSince < 25
		end
		while isGoing() do
			task.wait(0.2)
		end
		if run ~= this then
			return
		end
		finish(BEHIND)
		;(hotel :: any).Office:SetAttribute("MusicOver", nil)
		onDone(hasLaughed)
	end)
	return true
end

function ScareService.showBehind(watcher: Player, onDone: (wasScreamed: boolean) -> ()): boolean
	return showBehind(watcher, onDone)
end

-- Only for the test menu. In a shift it is part of the first job.
add(BEHIND, {
	label = "11. Jumpscare on the cameras",
	hint = "Stand at the office monitors",
	try = function(tester)
		if not tester or #pickPeople(tester, isAtMonitors) == 0 then
			return false
		end
		return showBehind(tester, function() end)
	end,
})

-- On floor 7 -----------------------------------------------------------------

add("KnockBack", {
	label = "4. Knock from inside",
	hint = "Walk past a closed room on floor 7",
	try = function(tester)
		local range = Config.KnockBack.Distance
		for _, person in pickPeople(tester, isOnFloor7) do
			for _, door in getClosedRooms() do
				local leaf = getLeaf(door)
				local away = leaf.Position - person.root.Position
				local isBehind = away.Unit:Dot(person.root.CFrame.LookVector) < -0.25
				if away.Magnitude > range.Min and away.Magnitude < range.Max and (isBehind or tester) then
					begin("KnockBack")
					InteractionService.playSound("KnockBack", leaf)
					task.delay(3, finish, "KnockBack")
					return true
				end
			end
		end
		return false
	end,
})

add("OpenDoor", {
	label = "5. Room 704 is open",
	hint = "Leave floor 7, then come back",
	try = function(tester)
		local door = (hotel :: any).Floor7.Doors.Room704 :: Model
		if (hasVisitedFloor7 or tester) and #pickPeople(nil, isOnFloor7) == 0 and DoorService.openQuietly(door) then
			begin("OpenDoor")
			task.delay(1, finish, "OpenDoor")
			return true
		end
		return false
	end,
})

-- A strip of light at the foot of a door, broken by two shadows.
local function buildFeet(door: Model): (Folder, { BasePart }, { BasePart }, Light)
	local leaf = getLeaf(door)
	local side = -math.sign(leaf.Position.X)
	local folder = Instance.new("Folder")
	folder.Name = "Feet"
	local function strip(z: number, length: number, out: number, color: Color3, material: Enum.Material): BasePart
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Size = Vector3.new(0.04, 0.13, length)
		part.Position = Vector3.new(leaf.Position.X + side * (0.13 + out), leaf.Position.Y - leaf.Size.Y / 2 + 0.075, z)
		part.Color = color
		part.Material = material
		part.Parent = folder
		return part
	end
	local z = leaf.Position.Z
	local glow = strip(z, leaf.Size.X - 0.3, 0, Color3.fromRGB(206, 128, 62), Enum.Material.Neon)
	glow.Transparency = 1
	local light = Instance.new("SurfaceLight")
	light.Face = if side > 0 then Enum.NormalId.Right else Enum.NormalId.Left
	light.Color = Color3.fromRGB(255, 186, 110)
	light.Range = 7
	light.Angle = 150
	light.Brightness = 0
	light.Parent = glow
	local feet = {
		strip(z - 0.5, 0.62, 0.01, Color3.new(0, 0, 0), Enum.Material.SmoothPlastic),
		strip(z + 0.5, 0.62, 0.01, Color3.new(0, 0, 0), Enum.Material.SmoothPlastic),
	}
	for _, foot in feet do
		foot.Transparency = 1
	end
	folder.Parent = Workspace
	return folder, { glow }, feet, light
end

local function fadeParts(parts: { BasePart }, transparency: number, seconds: number)
	for _, part in parts do
		TweenService:Create(part, TweenInfo.new(seconds), { Transparency = transparency }):Play()
	end
end

add("FeetUnderDoor", {
	label = "12. Feet under a door",
	hint = "Stand in the floor 7 corridor, then walk to the lit door",
	try = function(tester)
		local settings = Config.FeetUnderDoor
		for _, person in pickPeople(tester, isOnFloor7) do
			for _, door in getClosedRooms() do
				local leaf = getLeaf(door)
				local away = leaf.Position - person.root.Position
				local isAhead = away.Unit:Dot(person.root.CFrame.LookVector) > 0.55
				if away.Magnitude > settings.Distance.Min and away.Magnitude < settings.Distance.Max and (isAhead or tester) and nearest(leaf.Position) > 11 then
					begin("FeetUnderDoor")
					local this = run
					task.spawn(function()
						local folder, glow, feet, light = buildFeet(door)
						fadeParts(glow, 0, 1.4)
						fadeParts(feet, 0, 1.4)
						TweenService:Create(light, TweenInfo.new(1.4), { Brightness = settings.Brightness }):Play()
						local latest = os.clock() + settings.LongestSeconds
						while run == this and os.clock() < latest and nearest(leaf.Position) > settings.LeaveDistance do
							task.wait(0.1)
						end
						if run == this then
							-- One foot, then the other, then the light goes out.
							for _, foot in feet do
								TweenService:Create(foot, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Position = foot.Position + Vector3.new(0, 0, 1.3) }):Play()
								task.wait(0.3)
								fadeParts({ foot }, 1, 0.25)
								task.wait(0.35)
							end
							task.wait(1.1)
							fadeParts(glow, 1, 0.12)
							TweenService:Create(light, TweenInfo.new(0.12), { Brightness = 0 }):Play()
							task.wait(0.3)
						end
						folder:Destroy()
						if run == this then
							finish("FeetUnderDoor")
						end
					end)
					return true
				end
			end
		end
		return false
	end,
})

add("Crying", {
	label = "15. Baby crying",
	hint = "Stand on floor 7, then follow the sound",
	try = function(tester)
		local settings = Config.Crying
		for _, person in pickPeople(tester, isOnFloor7) do
			for _, door in getClosedRooms() do
				local leaf = getLeaf(door)
				local away = (leaf.Position - person.root.Position).Magnitude
				if away > settings.Distance.Min and away < settings.Distance.Max and nearest(leaf.Position) > settings.StopDistance + 4 then
					begin("Crying")
					local this = run
					for _, other in getPeople() do
						event:FireClient(other.player, "Crying", leaf)
					end
					task.spawn(function()
						local latest = os.clock() + settings.LongestSeconds
						while run == this and os.clock() < latest and nearest(leaf.Position) > settings.StopDistance do
							task.wait(0.1)
						end
						if run == this then
							-- Cut off if they reached it. Left alone, it dies away.
							event:FireAllClients("CryingStop", os.clock() >= latest)
							finish("Crying")
						end
					end)
					return true
				end
			end
		end
		return false
	end,
})

-- On the ground floor --------------------------------------------------------

local function movePram(to: CFrame?)
	isPramMoved = to ~= nil
	-- Its hood points this way in the storeroom.
	local forward = Vector3.new(-0.79, 0, 0.61)
	local home = CFrame.lookAt(pram.middle, pram.middle + forward)
	for part, frame in pram.parts do
		part.CFrame = if to then to * home:ToObjectSpace(frame) else frame
		-- Nobody may be shut in by it.
		part.CanCollide = to == nil and pram.solid[part] == true
	end
end

add("Pram", {
	label = "13. The pram has moved",
	hint = "See the pram in the storeroom, then walk back along the corridor",
	try = function(tester)
		if isPramMoved or not (hasSeenPram or tester) then
			return false
		end
		if not tester and (isInSight(pram.middle) or nearest(pram.middle) < Config.Pram.ClearDistance) then
			return false
		end
		-- Around either corner on the way back from the storeroom.
		local spots = {
			CFrame.lookAt(Vector3.new(21, pram.middle.Y, 953.4), Vector3.new(40, pram.middle.Y, 953.4)),
			CFrame.lookAt(Vector3.new(20, pram.middle.Y, 1014.6), Vector3.new(40, pram.middle.Y, 1014.6)),
		}
		-- The nearer one, because that is where somebody is heading.
		table.sort(spots, function(a, b)
			return nearest(a.Position) < nearest(b.Position)
		end)
		for _, spot in spots do
			if tester or (nearest(spot.Position) > Config.Pram.ClearDistance and not isInSight(spot.Position)) then
				begin("Pram")
				movePram(spot)
				task.delay(1, finish, "Pram")
				return true
			end
		end
		return false
	end,
})

add("AcrossStreet", {
	label = "14. Somebody across the street",
	hint = "Stand in reception, look away from the glass doors, then look out",
	try = function(tester)
		for _, person in pickPeople(tester, isInReception) do
			sendTo("AcrossStreet", person.player)
			return true
		end
		return false
	end,
})

-- Anywhere -------------------------------------------------------------------

add("Silence", {
	label = "16. Silence, then a breath",
	hint = "Stand anywhere quiet",
	try = function(tester)
		for _, person in pickPeople(tester, function(someone)
			return tester ~= nil or getUsesBy("Silence", someone.player) < Config.MostPerPlayer.Silence
		end) do
			local isAlone = true
			for _, other in getPeople() do
				if other.player ~= person.player and (other.head - person.head).Magnitude < Config.Silence.AloneDistance then
					isAlone = false
				end
			end
			if isAlone or tester then
				sendTo("Silence", person.player)
				return true
			end
		end
		return false
	end,
})

-- The director ---------------------------------------------------------------

local function noticeThings()
	for _, person in getPeople() do
		if isOnFloor7(person) then
			hasVisitedFloor7 = true
		end
		if not hasSeenPram and (person.head - pram.middle).Magnitude < Config.Pram.SeenDistance and isInSight(pram.middle) then
			hasSeenPram = true
		end
	end
end

local function attempt(name: string): boolean
	if not scares[name].try(nil) then
		return false
	end
	countUse(name, waitingFor, 1)
	isCounted = true
	return true
end

-- Holds back the random ones for a while, when the story needs the moment.
function ScareService.keepQuiet(seconds: number)
	nextAt = math.max(nextAt, os.clock() + seconds)
	quietUntil = math.max(quietUntil, os.clock() + seconds)
end

-- Something in the story makes a good moment for one of them. It still keeps
-- to its limit, but not to the quiet gaps or the total.
function ScareService.offer(name: string): boolean
	if isPaused or activeName or isUsedUp(name) then
		return false
	end
	return attempt(name)
end

-- He does not have to be drawn from the random ones, or he would hardly ever
-- be there. Somebody only has to spend a moment in reception.
local function lookAcrossStreet()
	if #pickPeople(nil, isInReception) == 0 then
		secondsInReception = 0
		return
	end
	secondsInReception += Config.Director.LookEvery
	if isPaused or activeName or isUsedUp("AcrossStreet") or os.clock() < math.max(streetAt, quietUntil) or secondsInReception < Config.AcrossStreet.InReception then
		return
	end
	attempt("AcrossStreet")
end

local function lookForMoment()
	if isPaused or activeName or usedCount >= limit or os.clock() < nextAt then
		return
	end
	local fresh, repeats = {}, {}
	for _, name in shuffle(table.clone(names)) do
		if not isUsedUp(name) then
			table.insert(if (uses[name] or 0) == 0 then fresh else repeats, name)
		end
	end
	-- Something new comes before anything they have already met.
	for _, list in { fresh, repeats } do
		for _, name in list do
			if attempt(name) then
				return
			end
		end
	end
end

local function direct()
	local this = run
	limit = random:NextInteger(Config.Director.PerShift.Min, Config.Director.PerShift.Max)
	nextAt = os.clock() + random:NextNumber(Config.Director.FirstAfter.Min, Config.Director.FirstAfter.Max)
	streetAt = os.clock() + Config.AcrossStreet.FirstAfter
	secondsInReception = 0
	while run == this do
		task.wait(Config.Director.LookEvery)
		if run ~= this then
			return
		end
		noticeThings()
		-- A player who left cannot report back.
		if activeName and waitingFor and os.clock() - activeSince > 120 then
			finish(activeName)
		end
		lookAcrossStreet()
		lookForMoment()
	end
end

local function reset()
	run += 1
	table.clear(uses)
	table.clear(usesByPlayer)
	usedCount = 0
	nextAt = math.huge
	quietUntil = 0
	streetAt = math.huge
	activeName = nil
	waitingFor = nil
	isPaused = false
	hasVisitedFloor7 = false
	hasSeenPram = false
	;(hotel :: any).Office:SetAttribute("MusicOver", nil)
	movePram(nil)
	event:FireAllClients("Clear")
end

-- A player's own scare is over. If they never looked, it can come back later.
-- The one at the screens is being screamed at. Everyone else hears him laugh.
local function laughForOthers(watcher: Player)
	if activeName ~= BEHIND or watcher ~= waitingFor or hasLaughed then
		return
	end
	hasLaughed = true
	for _, person in getPeople() do
		if person.player ~= watcher and not audience[person.player] then
			event:FireClient(person.player, "FarLaugh")
		end
	end
end

local function onReport(player: Player, name: unknown, wasSeen: unknown)
	if name == "Scream" then
		laughForOthers(player)
		return
	end
	if type(name) ~= "string" or name ~= activeName or player ~= waitingFor then
		return
	end
	if name == "AcrossStreet" then
		local settings = Config.AcrossStreet
		streetAt = os.clock() + (if wasSeen == true then settings.AgainAfter else settings.RetryAfter)
	end
	if wasSeen ~= true and isCounted then
		countUse(name, player, -1)
	end
	finish(name)
end

-- The test menu --------------------------------------------------------------

type Shortcut = { name: string, label: string, act: (player: Player) -> () }
local shortcuts: { Shortcut } = {}

-- A button in the test menu that jumps to a later part of the night.
function ScareService.addShortcut(name: string, label: string, act: (player: Player) -> ())
	table.insert(shortcuts, { name = name, label = label, act = act })
end

function ScareService.isDeveloper(player: Player): boolean
	return RunService:IsStudio() or table.find(Config.Developers, player.UserId) ~= nil
end

local function onTest(player: Player, action: unknown, name: unknown)
	if not ScareService.isDeveloper(player) then
		return
	end
	if action == "Trigger" and HotelService.isInside(player) then
		for _, shortcut in shortcuts do
			if shortcut.name == name then
				shortcut.act(player)
				return
			end
		end
	end
	if action == "Ask" then
		testEvent:FireClient(player, "Allowed")
	elseif action == "Open" then
		local list = {}
		for _, scareName in names do
			table.insert(list, { name = scareName, label = scares[scareName].label })
		end
		for _, shortcut in shortcuts do
			table.insert(list, { name = shortcut.name, label = shortcut.label })
		end
		testEvent:FireClient(player, "List", list, isPaused)
	elseif action == "Pause" then
		ScareService.setPaused(not isPaused)
		InteractionService.say(player, if isPaused then "Random scares are off until the shift ends" else "Random scares are on")
	elseif action == "Trigger" and type(name) == "string" and scares[name] and HotelService.isInside(player) then
		if activeName then
			InteractionService.say(player, `{scares[activeName].label} is still going`)
		elseif not scares[name].try(player) then
			InteractionService.say(player, scares[name].hint)
		end
	end
end

-- True while the random scares are switched off, or one is happening.
function ScareService.isBusy(): boolean
	return isPaused or activeName ~= nil
end

-- Keeps every other scare away for so long. Returns false if one is going on.
function ScareService.reserve(name: string, label: string, seconds: number, quietAfter: number): boolean
	if activeName then
		return false
	end
	if not scares[name] then
		-- Only known by name, and never picked.
		scares[name] = { label = label, hint = "", try = function() return false end }
	end
	begin(name)
	ScareService.keepQuiet(seconds + quietAfter)
	local this = run
	task.delay(seconds, function()
		if run == this and activeName == name then
			activeName = nil
		end
	end)
	return true
end

-- The one that reserved it is over sooner than that.
function ScareService.release(name: string)
	if activeName == name then
		activeName = nil
	end
end

-- The team has had the jumpscare on the office cameras, so they know him.
function ScareService.hasMetHim(): boolean
	return (uses[BEHIND] or 0) > 0 and activeName ~= BEHIND
end

function ScareService.getActive(): string?
	return activeName
end

-- For the automatic tests: how often each has happened, and to whom.
function ScareService.getUses(): ({ [string]: number }, { [string]: { [number]: number } })
	return uses, usesByPlayer
end

-- Holds back the random ones until the shift ends.
function ScareService.setPaused(paused: boolean)
	isPaused = paused
end

function ScareService.trigger(name: string, tester: Player?): boolean
	return activeName == nil and scares[name].try(tester)
end

function ScareService.Init()
	hotel = Workspace:WaitForChild("Hotel")
	event = Instance.new("RemoteEvent")
	event.Name = "ScareEvent"
	event.Parent = ReplicatedStorage
	event.OnServerEvent:Connect(onReport)
	testEvent = Instance.new("RemoteEvent")
	testEvent.Name = "ScareTestEvent"
	testEvent.Parent = ReplicatedStorage
	testEvent.OnServerEvent:Connect(onTest)

	local parts, solid = {}, {}
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, part in (hotel :: any).GroundFloor.Furniture.Store:GetChildren() do
		if part:IsA("BasePart") then
			parts[part] = part.CFrame
			solid[part] = part.CanCollide
			low = low:Min(part.Position)
			high = high:Max(part.Position)
		end
	end
	pram = { parts = parts, solid = solid, middle = (low + high) / 2 }

	HotelService.onReset(reset)
	HotelService.onTeamReady(direct)
end

return ScareService
