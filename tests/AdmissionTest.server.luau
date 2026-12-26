-- Multiplayer test for joining, invites, blocking and closing when many teams
-- share a server. Start with "AdmissionTest" and 3 players. Takes minutes.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "AdmissionTest" then
	return
end

local Players = game:GetService("Players")
-- The full lift ride would only slow the test down.
require(game:GetService("ReplicatedStorage").Shared.LobbyConfig).Travel.RideSeconds = 0.5
local Services = script.Parent.Services
local Admission = require(Services.AdmissionService)
local Session = require(Services.SessionService)
local Preferences = require(Services.InvitePreferences)
local Chat = require(Services.TeamChatService)
local Gateway = require(script.Parent.TeleportGateway)
local Directory = require(script.Parent.LobbyDirectory)
local CrossServer = require(script.Parent.CrossServer)
local Messages = require(game:GetService("ReplicatedStorage").Shared.LobbyConfig).Messages

local follows, friends, data = {}, {}, {}
Admission.setTestChecks({
	isFriend = function(host, p) return friends[host.Name .. p.Name] == true end,
	getFollowed = function(p) return follows[p.Name] and Players:FindFirstChild(follows[p.Name]) end,
	getData = function(p) return data[p.Name] end,
})
local moved = {}
Gateway.setTestHandler(function(p, destination, d) moved[p.Name] = { kind = destination.kind, id = destination.id, data = d } end)

local remote = Instance.new("RemoteEvent")
remote.Name = "SessionTestRemote"
remote.Parent = game:GetService("ReplicatedStorage")
local results, fails, hello, notices, invites, seen, figures = {}, 0, {}, {}, {}, {}, {}
remote.OnServerEvent:Connect(function(p, kind, a, b, c)
	if kind == "hello" then hello[p] = true
	elseif kind == "notice" then notices[p] = a
	elseif kind == "snapshot" then seen[p] = a
	elseif kind == "avatars" then figures[p] = a
	elseif kind == "invite" then invites[p] = invites[p] or {} table.insert(invites[p], { action = a, a = b, b = c }) end
end)
local function check(name, ok, detail)
	if not ok then fails += 1 end
	table.insert(results, `{if ok then "PASS" else "FAIL"} {name}{if ok then "" else " -> " .. tostring(detail)}`)
end
local function waitFor(f, t) local e = os.clock() + (t or 8) while not f() and os.clock() < e do task.wait(0.05) end return f() end
local function got(p, action, test)
	return waitFor(function() for _, m in invites[p] or {} do if m.action == action and (not test or test(m)) then return m end end return nil end, 5)
end
local function names(p) local team = Session.getTeam(p) local t = {} for _, m in team and Session.getPlayers(team) or {} do table.insert(t, m.Name) end return table.concat(t, ",") end
local function add(name)
	StudioTestService:AddPlayers(1)
	waitFor(function() return Players:FindFirstChild(name) ~= nil end, 60)
	local p = Players:FindFirstChild(name)
	waitFor(function() return p and hello[p] end, 40)
	return p
end
local function notice(p) notices[p] = nil remote:FireClient(p, "notice") waitFor(function() return notices[p] end, 2) return notices[p] end
local function sees(p, text, t) return waitFor(function() return notice(p) == text end, t or 8) end
local function leave(p) remote:FireClient(p, "leave") waitFor(function() return p.Parent == nil end, 15) end
local function send(p, ...) remote:FireClient(p, "inviteSend", ...) end
local function drawn(p) figures[p] = nil remote:FireClient(p, "avatars") waitFor(function() return figures[p] end, 2) return figures[p] and #figures[p] or -1 end

-- Not the real list, which can still hold a test that has just ended.
require(script.Parent.LobbyDirectory).setTestLobbies({})
local ok, err = pcall(function()
	local p1, p2, p3
	waitFor(function() p1, p2, p3 = Players:FindFirstChild("Player1"), Players:FindFirstChild("Player2"), Players:FindFirstChild("Player3") return p1 and p2 and p3 and hello[p1] and hello[p2] and hello[p3] end, 60)
	check("everyone who presses Play gets their own lobby", waitFor(function() return names(p1) == "Player1" and names(p2) == "Player2" and names(p3) == "Player3" end), names(p1) .. "/" .. names(p2) .. "/" .. names(p3))
	check("...with no message and no dark screen left", sees(p1, "false|") and sees(p2, "false|"), notice(p1))
	check("nobody else is on their screen", waitFor(function() return drawn(p1) == 1 and drawn(p2) == 1 and drawn(p3) == 1 end, 20), drawn(p1))
	check("teams cannot read each other's chat", not Chat.areTogether(p1, p2) and Chat.areTogether(p1, p1))

	-- Invites on the same server
	send(p1, "List")
	local list = got(p1, "List")
	check("window lists people on this server", list and #list.a.people == 2, list and #list.a.people)
	send(p1, "Invite", p2.UserId)
	local slip = got(p2, "Incoming")
	check("invite arrives, only for them", slip and got(p1, "Sent") and not (invites[p3] and #invites[p3] > 0))
	send(p3, "Accept", slip.a.id)
	check("another player cannot use it", got(p3, "Failed") and names(p3) == "Player3")
	send(p2, "Accept", slip.a.id)
	check("accepting moves them at once, without leaving", waitFor(function() return names(p1) == "Player1,Player2" end, 2) and got(p2, "Arrived") and not moved.Player2, names(p1))
	check("both see the same team", waitFor(function() return seen[p1] == seen[p2] and seen[p1]:find("Player2") ~= nil end), seen[p1])
	check("both screens show two figures, the other shows one", waitFor(function() return drawn(p1) == 2 and drawn(p2) == 2 and drawn(p3) == 1 end, 20))
	check("they can chat now, still not with others", Chat.areTogether(p1, p2) and not Chat.areTogether(p1, p3))
	local before = seen[p3]
	Session.setReady(p2, true) task.wait(0.6)
	check("another team is told nothing", seen[p3] == before and seen[p1]:find("true$") ~= nil)
	invites[p2] = {}
	send(p2, "Accept", slip.a.id)
	check("an invite works only once", got(p2, "Failed") and names(p1) == "Player1,Player2")
	invites[p1] = {}
	send(p1, "Invite", p2.UserId)
	check("a teammate cannot be invited", got(p1, "Refused"))
	send(p1, "Invite", "abc") send(p1, "Invite", 0 / 0) send(p1, "Invite", {}) send(p1, 5, 5) send(p1, "Nonsense")

	-- Blocking and muting
	send(p3, "Block", p1.UserId) task.wait(0.4) invites[p3] = {}
	send(p1, "Invite", p3.UserId) task.wait(0.8)
	check("a blocked player's invite never shows", #invites[p3] == 0)
	send(p3, "SetMuted", true) task.wait(0.4) invites[p2] = {}
	send(p2, "List")
	list = got(p2, "List")
	check("invites off hides them from the window", list and #list.a.people == 1 and list.a.people[1].userId == p1.UserId, list and #list.a.people)

	-- Other servers
	local other, out = "other-server", {}
	Directory.setTestLobbies({ { destination = { kind = "Server", id = other }, people = { { userId = -100, name = "Stranger", busy = false }, { userId = -101, name = "Busy", busy = true } } } })
	CrossServer.subscribe("Lobby_" .. other, function(m) table.insert(out, m) end)
	send(p1, "Invite", -100)
	check("invite to another server is sent there", waitFor(function() return #out == 1 end) and out[1].to == -100 and out[1].team == Session.getTeam(p1).id and out[1].id == Gateway.getCurrent().id)
	invites[p2] = {} send(p2, "Invite", -100)
	check("same person cannot be spammed", got(p2, "Refused", function(m) return m.b == "Already invited" end) and #out == 1)
	send(p2, "Invite", -101) check("player on a shift cannot be invited", got(p2, "Refused", function(m) return m.b == "On a shift" end))
	send(p2, "Invite", -555) check("made-up player is refused", got(p2, "Refused", function(m) return m.b == "No longer here" end))
	invites[p2] = {}
	CrossServer.publish("Lobby_" .. Gateway.getCurrent().id, { to = p2.UserId, from = -200, name = "Caller", kind = "Server", id = other, team = "their-team", count = 2 })
	slip = got(p2, "Incoming")
	send(p2, "Accept", slip.a.id)
	check("accepting an invite from elsewhere travels there", waitFor(function() return moved.Player2 end) and moved.Player2.id == other and moved.Player2.data.team == "their-team")
	moved = {}

	-- Arriving to join someone
	follows.Player4 = "Player1"
	local p4 = add("Player4")
	check("stranger who pressed Join sees your message", waitFor(function() return p4:GetAttribute("TurnedAway") == Messages.Rejected end, 15) and sees(p4, "true|" .. Messages.Rejected), notices[p4])
	check("...then gets their own lobby, without travelling", waitFor(function() return names(p4) == "Player4" end, 30) and sees(p4, "false|", 6) and not moved.Player4, notice(p4))
	follows.Player5, friends.Player1Player5 = "Player1", true
	local p5 = add("Player5")
	check("friend who pressed Join walks straight in", waitFor(function() return names(p1) == "Player1,Player2,Player5" end, 15) and p5:GetAttribute("TurnedAway") == nil, names(p1))
	Admission.invite(Session.getTeam(p1), -6)
	data.Player6 = { team = Session.getTeam(p1).id }
	local p6 = add("Player6")
	check("invited from another server gets in", waitFor(function() return names(p1) == "Player1,Player2,Player5,Player6" end, 15), names(p1))
	data.Player7 = { team = Session.getTeam(p1).id }
	local p7 = add("Player7")
	check("forged invite is rejected", waitFor(function() return p7:GetAttribute("TurnedAway") == Messages.Rejected end, 15))
	waitFor(function() return names(p7) == "Player7" end, 30)
	Session.setFriendsOnly(p1, false)
	check("open lobby lets a stranger in", Admission.join(p7, Session.getTeam(p1).id) == nil and names(p1) == "Player1,Player2,Player5,Player6,Player7", names(p1))
	check("6th player: no room", Admission.join(p4, Session.getTeam(p1).id) == Messages.Full and names(p4) == "Player4")

	-- Leaving and closing
	check("a member can leave to their own lobby", Admission.leaveLobby(p7) == nil and names(p7) == "Player7" and #Session.getPlayers(Session.getTeam(p1)) == 4)
	check("someone alone cannot leave", Admission.leaveLobby(p7) == "AlreadyAlone")
	Preferences.block(p1, p7.UserId)
	check("player the host blocked is kept out of an open lobby", Admission.join(p7, Session.getTeam(p1).id) == Messages.Rejected)
	for _, p in Session.getPlayers(Session.getTeam(p1)) do Session.setReady(p, true) end
	Session.setPhase(Session.getTeam(p1), "InRun")
	check("a run in progress cannot be joined", Admission.join(p4, Session.getTeam(p1).id) == Messages.Started)
	check("lobby cannot be closed mid-run", Admission.closeLobby(p1) == "NotInLobby")
	Session.setPhase(Session.getTeam(p1), "Lobby")
	check("only the host can close the lobby", Admission.closeLobby(p2) == "NotHost")
	Admission.closeLobby(p1)
	check("closing leaves only the host", names(p1) == "Player1", names(p1))
	check("the others are told", sees(p2, "true|" .. Messages.Closed), notices[p2])
	check("...and each gets their own lobby", waitFor(function() return names(p2) == "Player2" and names(p5) == "Player5" and names(p6) == "Player6" end, 30) and sees(p2, "false|", 6))
	check("no team lost anyone", #Session.getTeams() == #Players:GetPlayers(), #Session.getTeams())
	leave(p7) leave(p6)
	check("empty teams disappear", waitFor(function() return #Session.getTeams() == #Players:GetPlayers() end), #Session.getTeams())
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	-- What the server printed, to help find the cause.
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 25), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
