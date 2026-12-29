-- Multiplayer test for the session rules. Temporary: runs only while this file
-- is in the synced folder and the test was started with "SessionTest".
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "SessionTest" then
	return
end

local Players = game:GetService("Players")
-- The full lift ride would only slow the test down.
require(game:GetService("ReplicatedStorage").Shared.LobbyConfig).Travel.RideSeconds = 0.5
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Session = require(script.Parent.TestTeam)

local remote = Instance.new("RemoteEvent")
remote.Name = "SessionTestRemote"
remote.Parent = ReplicatedStorage

local function canon(s)
	local t = { s.phase, tostring(s.friendsOnly) }
	for _, m in s.members do table.insert(t, `{m.userId}/{m.displayName}/{m.isHost}/{m.ready}`) end
	return table.concat(t, "|")
end
local results, fails, order, seen, refusals = {}, 0, {}, {}, {}
local helloed = 0
local function track(p) if not table.find(order, p) then table.insert(order, p) end end
Players.PlayerAdded:Connect(track)
for _, p in Players:GetPlayers() do track(p) end
Players.PlayerRemoving:Connect(function(p) local i = table.find(order, p) if i then table.remove(order, i) end end)

remote.OnServerEvent:Connect(function(p, kind, a, b)
	if kind == "hello" then helloed += 1
	elseif kind == "snapshot" then seen[p] = a
	elseif kind == "refused" then refusals[p] = refusals[p] or {} table.insert(refusals[p], `{a}:{b}`) end
end)

local function check(name, ok, detail)
	if not ok then fails += 1 end
	table.insert(results, `{if ok then "PASS" else "FAIL"} {name}{if ok then "" else " -> " .. tostring(detail)}`)
end
local function waitFor(f, t) local e = os.clock() + (t or 10) while not f() and os.clock() < e do task.wait(0.05) end return f() end
local function send(p, ...) remote:FireClient(p, "send", ...) end
local function refused(p, text) return waitFor(function() return refusals[p] and table.find(refusals[p], text) ~= nil end, 4) end
local function clientsAgree()
	return waitFor(function()
		local want = canon(Session.getSnapshot())
		for _, p in Session.getPlayers() do if seen[p] ~= want then return false end end
		return true
	end, 20) -- Five windows on one computer start slowly.
end
local function orderMatches()
	local s = Session.getPlayers()
	if #s ~= #order then return false end
	for i, p in s do if order[i] ~= p then return false end end
	return true
end
local function dump() local t = { "server " .. canon(Session.getSnapshot()) } for p, v in seen do table.insert(t, p.Name .. " " .. tostring(v)) end return table.concat(t, "\n    ") end

local ok, err = pcall(function()
	Session.gather(4)
	check("4 players join", waitFor(function() return #Session.getPlayers() == 4 and helloed == 4 end, 60), dump())
	check("arrival order kept, first is host", orderMatches() and Session.isHost(order[1]), dump())
	check("all 4 clients see the same state", clientsAgree(), dump())
	check("friends-only by default", Session.getSnapshot().friendsOnly)

	local host, a, b, c = order[1], order[2], order[3], order[4]
	send(a, "StartRun") check("member cannot start", refused(a, "StartRun:NotHost") and Session.getSnapshot().phase == "Lobby")
	send(a, "SetFriendsOnly", false) check("member cannot change settings", refused(a, "SetFriendsOnly:NotHost") and Session.getSnapshot().friendsOnly)
	send(a, "CancelRun") check("member cannot cancel", refused(a, "CancelRun:NotHost"))
	send(b, "Explode") check("unknown action refused", refused(b, ":BadRequest"))
	send(c, 123, {}) check("non-text action refused", refused(c, ":BadRequest"))
	send(b, "SetReady", "yes") check("wrong value type refused", refused(b, "SetReady:BadRequest"))
	send(host, "StartRun") check("cannot start until all ready", refused(host, "StartRun:NotEveryoneReady") and Session.getSnapshot().phase == "Lobby")
	send(host, "SetFriendsOnly", false) check("host opens lobby", waitFor(function() return not Session.getSnapshot().friendsOnly end))
	for _, p in {a, b, c} do send(p, "SetReady", true) end
	check("ready states reach everyone", waitFor(function() for _, m in Session.getSnapshot().members do if not m.ready then return false end end return true end) and clientsAgree(), dump())

	StudioTestService:AddPlayers(1)
	check("5th player joins last", waitFor(function() return #Session.getPlayers() == 5 and helloed == 5 end, 60) and orderMatches(), dump())
	check("5 clients see the same state", clientsAgree(), dump())
	local d = order[5]
	refusals[host] = {}
	send(host, "StartRun") check("newcomer blocks start until ready", refused(host, "StartRun:NotEveryoneReady"))
	send(d, "SetReady", true)
	waitFor(function() return Session.getSnapshot().members[5].ready end)
	send(host, "StartRun") check("host starts with 5 ready", waitFor(function() return Session.getSnapshot().phase == "InRun" end) and clientsAgree(), dump())

	remote:FireClient(host, "leave")
	check("host leaves mid-run: longest-present takes over", waitFor(function() return #Session.getPlayers() == 4 end, 20) and Session.isHost(a) and orderMatches(), dump())
	check("run continues", Session.getSnapshot().phase == "InRun" and clientsAgree(), dump())
	send(b, "CancelRun") check("member cannot cancel run", refused(b, "CancelRun:NotHost") and Session.getSnapshot().phase == "InRun")
	send(a, "CancelRun")
	check("new host cancels, ready resets", waitFor(function() return Session.getSnapshot().phase == "Lobby" end) and not Session.getSnapshot().members[2].ready and clientsAgree(), dump())

	remote:FireClient(a, "leave") remote:FireClient(b, "leave")
	check("host and next leave together", waitFor(function() return #Session.getPlayers() == 2 end, 20) and Session.isHost(c) and orderMatches() and clientsAgree(), dump())

	refusals[d] = {}
	local before = Session.getSnapshot().phase
	remote:FireClient(d, "flood", 200)
	check("flood of 200 requests is limited", refused(d, ":TooManyRequests") and Session.getSnapshot().phase == before and #refusals[d] <= 22, #refusals[d])
	task.wait(1.2)
	send(d, "SetReady", true) check("player works again after flood", waitFor(function() return Session.getSnapshot().members[2].ready end))

	remote:FireClient(d, "leave")
	check("last member leaves", waitFor(function() return #Session.getPlayers() == 1 end, 20) and Session.isHost(c))
	send(c, "StartRun") check("solo start works", waitFor(function() return Session.getSnapshot().phase == "InRun" end))
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	-- What the server printed, to help find the cause.
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 25), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
