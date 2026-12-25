-- Multiplayer test for going to a run and coming back. Start with "TravelTest"
-- and 4 players. Studio cannot move anyone, so moves are recorded and arrivals
-- are played out by new players carrying the same data.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "TravelTest" then
	return
end

local Players = game:GetService("Players")
-- The full lift ride would only slow the test down.
require(game:GetService("ReplicatedStorage").Shared.LobbyConfig).Travel.RideSeconds = 0.5
local Services = script.Parent.Services
local Admission = require(Services.AdmissionService)
local Session = require(Services.SessionService)
local Travel = require(Services.TravelService)
local Gateway = require(script.Parent.TeleportGateway)
local Rosters = require(script.Parent.RosterStore)

local data = {}
Admission.setTestChecks({ isFriend = function() return true end, getFollowed = function() return nil end, getData = function(p) return data[p.Name] end })
Travel.setPretendLive(true)
local moves = {}
Gateway.setTestHandler(function(p, destination, d) table.insert(moves, { player = p, destination = destination, data = d }) end)

local remote = Instance.new("RemoteEvent")
remote.Name = "SessionTestRemote"
remote.Parent = game:GetService("ReplicatedStorage")
local results, fails, hello, invites, seen = {}, 0, {}, {}, {}
remote.OnServerEvent:Connect(function(p, kind, a, b)
	if kind == "hello" then hello[p] = true elseif kind == "ui" then seen[p] = a
	elseif kind == "invite" then invites[p] = invites[p] or {} table.insert(invites[p], { action = a, a = b }) end
end)
local function check(name, ok, detail)
	if not ok then fails += 1 end
	table.insert(results, `{if ok then "PASS" else "FAIL"} {name}{if ok then "" else " -> " .. tostring(detail)}`)
end
local function waitFor(f, t) local e = os.clock() + (t or 8) while not f() and os.clock() < e do task.wait(0.05) end return f() end
local function names(p) local team = Session.getTeam(p) local t = {} for _, m in team and Session.getPlayers(team) or {} do table.insert(t, m.Name) end return table.concat(t, ",") end
local function shows(p, text) return waitFor(function() remote:FireClient(p, "ui") task.wait(0.15) return seen[p] and seen[p]:find(text, 1, true) end, 5) end
local function leave(p) remote:FireClient(p, "leave") waitFor(function() return p.Parent == nil end, 15) end

local ok, err = pcall(function()
	local p = {}
	waitFor(function() for i = 1, 4 do p[i] = Players:FindFirstChild("Player" .. i) if not p[i] or not hello[p[i]] or not Session.getTeam(p[i]) then return false end end return true end, 60)
	local team = Session.getTeam(p[1])
	Session.admit(p[2], team) Session.admit(p[3], team)
	Session.setFriendsOnly(p[1], false)
	check("start waits for everyone", Travel.startRun(p[1]) == "NotEveryoneReady" and #moves == 0)
	check("a member cannot start", Travel.startRun(p[2]) == "NotHost")
	Session.setReady(p[2], true) Session.setReady(p[3], true)
	check("host starts", Travel.startRun(p[1]) == nil and team.phase == "Leaving")
	check("the paperwork leaves the screen, for that team only", shows(p[2], "lobby=false") and shows(p[4], "lobby=true shift=false"), seen[p[2]])
	check("nobody can press Start twice", Travel.startRun(p[1]) == "NotInLobby")
	check("the whole team is sent together", waitFor(function() return #moves == 3 end), #moves)
	check("...to one private server", moves[1].destination.kind == "Reserved" and moves[1].destination.id == moves[3].destination.id)
	check("...and the other team stays", names(p[4]) == "Player4" and Session.getTeam(p[4]).phase == "Lobby")
	local roster = Rosters.load(moves[1].data.run)
	check("the team list is kept in order, off the players' devices", roster and roster.userIds[1] == p[1].UserId and roster.userIds[2] == p[2].UserId and roster.userIds[3] == p[3].UserId and roster.friendsOnly == false)

	-- Player3's move fails after the others have gone.
	local size = #Session.getPlayers(team)
	local run = moves[1]
	leave(p[1]) leave(p[2])
	check("the rest have left", names(p[3]) == "Player3" and team.phase == "Leaving")
	check("someone left behind gets a lobby and a way to follow", waitFor(function()
		for _, m in invites[p[3]] or {} do if m.action == "Incoming" and m.a.isReturn then return true end end return false
	end, 70) and Session.getTeam(p[3]).phase == "Lobby" and Session.getTeam(p[3]) ~= team)
	local slip
	for _, m in invites[p[3]] or {} do if m.action == "Incoming" then slip = m.a end end
	moves = {}
	remote:FireClient(p[3], "inviteSend", "Accept", slip and slip.id)
	check("...which leads to the same run", waitFor(function() return #moves == 1 end) and moves[1].destination.id == run.destination.id and moves[1].data.run == run.data.run)

	-- Nobody could leave: everyone is put back in the lobby.
	Session.admit(p[4], Session.getTeam(p[3])) Session.setReady(p[4], true)
	Travel.startRun(p[3])
	check("if the whole move fails, the team is back in its lobby", waitFor(function() return Session.getTeam(p[3]).phase == "Leaving" end) and waitFor(function() return Session.getTeam(p[3]).phase == "Lobby" end, 75) and names(p[3]) == "Player3,Player4")

	-- Ending a run
	moves = {}
	Session.setPhase(Session.getTeam(p[3]), "InRun")
	check("a member cannot end the run", Travel.endRun(p[4]) == "NotHost")
	Travel.endRun(p[3])
	check("the team is sent back together", waitFor(function() return #moves == 2 end) and moves[1].destination.kind == "Public" and moves[1].data.reunion == moves[2].data.reunion)

	-- Coming back: new players arrive with a list, in the wrong order.
	local id = Rosters.save({ userIds = { -6, -5 }, friendsOnly = false })
	data.Player5, data.Player6, data.Player7 = { reunion = id }, { reunion = id }, { reunion = id }
	StudioTestService:AddPlayers(1)
	waitFor(function() local x = Players:FindFirstChild("Player5") return x and Session.getTeam(x) end, 60)
	StudioTestService:AddPlayers(1)
	waitFor(function() local x = Players:FindFirstChild("Player6") return x and Session.getTeam(x) end, 60)
	local p5 = Players.Player5
	check("a returning team is reunited in its old order", names(p5) == "Player6,Player5" and Session.getTeam(p5).friendsOnly == false, names(p5))
	StudioTestService:AddPlayers(1)
	waitFor(function() local x = Players:FindFirstChild("Player7") return x and Session.getTeam(x) end, 60)
	check("someone not on the list cannot slip in", names(Players.Player7) == "Player7", names(Players.Player7))
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	-- What the server printed, to help find the cause.
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 25), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
