-- Multiplayer test for the Woman in White wandering and searching floor 13. Start with "WomanTest" and 3 players.
-- Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "WomanTest" then
	return
end
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
require(ReplicatedStorage.Shared.LobbyConfig).Travel.RideSeconds = 0.5
local Config = require(ReplicatedStorage.Shared.ScareConfig).Woman
-- Only her hearing and her walking. WomanChaseTest looks at what she sees.
for _, name in { "SeesLit", "SeesDark", "SeesCrouched" } do
	(Config :: any)[name] = 0
end
Config.FirstAfter = 4
local Real = require(script.Parent.Services.SessionService)
local Session = require(script.Parent.TestTeam)
local remote = Instance.new("RemoteEvent")
remote.Name = "SessionTestRemote"
remote.Parent = ReplicatedStorage

local seen, results, fails, helloed = {}, {}, 0, 0
remote.OnServerEvent:Connect(function(p, kind, a)
	if kind == "hello" then helloed += 1 elseif kind == "window" then seen[p] = a end
end)
local function waitFor(f, t) local e = os.clock() + (t or 15) while not f() and os.clock() < e do task.wait(0.05) end return f() end
local function check(name, ok, detail)
	if not ok then fails += 1 end
	table.insert(results, `{if ok then "PASS" else "FAIL"} {name}{if ok then "" else " -> " .. tostring(detail)}`)
end
local function placed(p) return p.Character ~= nil and p.Character:GetAttribute("Placed") == true end
local function put(p, x, z) p.Character:PivotTo(CFrame.new(x, 183.1, z)) end
local function look(p) seen[p] = nil remote:FireClient(p, "woman") waitFor(function() return seen[p] end, 5) return seen[p] or {} end
local FLAT = Vector3.new(1, 0, 1)

local ok, err = pcall(function()
	Session.gather(3)
	assert(waitFor(function() return #Session.getPlayers() == 3 and helloed == 3 end, 60), "players did not join")
	local list = Session.getPlayers()
	local a, b, c = list[1], list[2], list[3]
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(a) == nil end, 20)
	remote:FireClient(a, "send", "StartRun")
	assert(waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 40), "no bodies")
	task.wait(8)
	local Woman = require(script.Parent.Services.WomanService)
	local Doors = require(script.Parent.Services.DoorService)
	local state = Woman.getState
	check("nobody on floor 13: she is not there", not state().isHere)

	-- The map she walks by.
	local begun = os.clock()
	local map = Woman.getMap()
	check(`the map takes a moment ({string.format("%.1f", os.clock() - begun)} s, {map.size} squares)`, map.size > 25000 and os.clock() - begun < 4, os.clock() - begun)
	local hub = Vector3.new(0, 180, 1040)
	-- Where she must be able to go, and the rooms behind fallen ceilings.
	for name, at in { office = { 70, 1046 }, ["drying room"] = { -125, 1050 }, ["boiler room"] = { -125, 1085 }, laundry = { -62, 1050 }, ["generator room"] = { -60, 1115 }, playroom = { 60, 1120 }, ["flat G"] = { -62, 1192 }, ["flat H"] = { -112, 1192 }, ["east corridor"] = { -154, 1150 }, ["west corridor"] = { 154, 1064 } } do
		check(`can walk to the {name}`, map.findPath(hub, Vector3.new(at[1], 180, at[2])) ~= nil)
	end
	check("cannot stand in flat F, behind a gap to crawl through", map.getNearest(Vector3.new(100, 180, 1150), 5) == nil, map.getNearest(Vector3.new(100, 180, 1150), 5))
	check("cannot go near the lift", map.getNearest(Vector3.new(0, 180, 1018), 5) == nil, map.getNearest(Vector3.new(0, 180, 1018), 5))
	local places, slowest, lost = map.getPlaces(9), 0, 0
	local random = Random.new(4)
	for i = 1, 60 do
		local from, to = places[random:NextInteger(1, #places)], places[random:NextInteger(1, #places)]
		local t = os.clock()
		local way = map.findPath(from, to)
		slowest = math.max(slowest, os.clock() - t)
		if not way then lost += 1 end
		if i % 4 == 0 then task.wait() end
	end
	check(`60 random walks all have a way (slowest {math.round(slowest * 1000)} ms)`, lost == 0 and slowest < 0.15, `{lost} {slowest}`)

	-- Coming.
	for i, p in list do put(p, i * 1.5 - 3, 1010) end
	task.wait(8)
	check("everyone still by the lift: she does not come", not state().isHere)
	put(a, 0, 1040)
	check("she comes after someone goes further", waitFor(function() return state().isHere end, 12))
	local away = ((state().at - a.Character:GetPivot().Position) * FLAT).Magnitude
	check("and appears far away", away > 60, away)

	-- She stays on the map, never too fast, never near the lift.
	local worst, off, nearLift, modes, last, lastAt, travelled = 0, 0, 0, {}, state().at, os.clock(), 0
	local watch = RunService.Heartbeat:Connect(function()
		local s = state()
		if not s.isHere then return end
		local now = os.clock()
		local moved = ((s.at - last) * FLAT).Magnitude
		if moved < 10 then worst = math.max(worst, s.speed) travelled += moved end
		last, lastAt = s.at, now
		if not map.getNearest(s.at, 1.6) then off += 1 end
		if s.at.Z < 1024 then nearLift += 1 end
		modes[s.mode] = true
	end)
	task.wait(45)
	check("walks about by herself", travelled > 120, travelled)
	for _, p in list do
		local view = look(p)
		check(`{p.Name} sees her where she is`, view.at and ((view.at - state().at) * FLAT).Magnitude < 4 and view.glow, `{view.at} {state().at}`)
	end

	-- Hearing. Everyone still, so nothing else is heard.
	local function noise(x, z, reach) Woman.makeNoise(Vector3.new(x, 183, z), reach) end
	put(a, 0, 1010)
	Woman.appearAt(Vector3.new(20, 180, 1099))
	task.wait(0.3)
	noise(-60, 1099, 60)
	check("too far to hear", not waitFor(function() return state().mode == "Listen" end, 0.6))
	Woman.appearAt(Vector3.new(120, 180, 1100))
	task.wait(0.2)
	noise(110, 1100, 60)
	check("stops and listens", waitFor(function() return state().mode == "Listen" end, 1), state().mode)
	check("goes to look, and looks about", waitFor(function() return state().mode == "Look" and ((state().at - Vector3.new(110, 180, 1100)) * FLAT).Magnitude < 10 end, 15), state().at)

	-- Through a shut door.
	local shut
	for _, d in workspace.Hotel.Floor13.Homes:GetChildren() do
		local at = d:GetPivot().Position
		if d:GetAttribute("Kind") == "Door" and math.abs(at.X + 70) < 3 and math.abs(at.Z - 1034) < 1 then shut = d end
	end
	assert(shut, "no laundry door")
	Woman.appearAt(Vector3.new(-70, 180, 1030))
	task.wait(0.2)
	local wasShut = not Doors.isOpen(shut)
	noise(-68, 1040, 60)
	local movedAt, openAt
	local before = shut:GetPivot()
	check("comes to a shut door and waits", waitFor(function() return state().mode == "Door" end, 8), state().mode)
	movedAt = os.clock()
	waitFor(function() return Doors.isOpen(shut) end, 8)
	openAt = os.clock()
	check("it swings open slowly", wasShut and openAt - movedAt > 1.8 and before ~= shut:GetPivot(), openAt - movedAt)
	check("she goes in", waitFor(function() return state().at.Z > 1036 end, 8), state().at)
	check("and ducks under the doorway", (function()
		-- Stand her in it.
		Woman.appearAt(Vector3.new(-70, 180, 1030))
		task.wait(0.2)
		noise(-68, 1042, 60)
		local lowest = 99
		waitFor(function()
			local view = look(a)
			if view.at and math.abs(view.at.Z - 1034.5) < 1.6 then lowest = math.min(lowest, view.head) end
			return state().at.Z > 1039
		end, 10)
		results.lowest = lowest
		return lowest < 186.6
	end)(), results.lowest)
	results.lowest = nil

	-- Behind a gap to crawl through.
	Woman.appearAt(Vector3.new(60, 180, 1150))
	task.wait(0.2)
	noise(96, 1150, 80)
	local got = false
	waitFor(function() if state().at.X > 84 and state().at.X < 114 and state().at.Z > 1140 and state().at.Z < 1170 then got = true end return state().mode == "Look" end, 25)
	check("cannot follow into flat F", not got, state().at)

	-- Real people making real noise.
	put(b, 60, 1030)
	task.wait(0.5)
	Woman.appearAt(Vector3.new(71, 180, 1030))
	remote:FireClient(b, "crawl", false, Vector3.new(1, 0, 0), 2)
	check("hears someone walking close by", waitFor(function() return state().mode == "Listen" end, 4), state().mode)
	put(b, 0, 1012)
	Woman.appearAt(Vector3.new(-60, 180, 1030))
	task.wait(0.3)
	check("deaf to people by the lift", not waitFor(function() return state().mode == "Listen" end, 3))

	watch:Disconnect()
	check("never faster than she should be", worst < Config.SearchSpeed + 0.1, worst)
	check("never off the map", off == 0, off)
	check("never by the lift", nearLift == 0, nearLift)
	remote:FireClient(a, "send", "CancelRun")
	check("gone when the shift ends", waitFor(function() return not state().isHere end, 25))
	task.wait(2)
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 12), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
