-- Multiplayer test for who gets in, invites, blocking and closing. Start with
-- "AdmissionTest" and 2 players. Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "AdmissionTest" then
	return
end

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Services = script.Parent.Services
local Admission = require(Services.AdmissionService)
local Session = require(Services.SessionService)
local Preferences = require(Services.InvitePreferences)
local Gateway = require(script.Parent.TeleportGateway)
local Directory = require(script.Parent.LobbyDirectory)
local CrossServer = require(script.Parent.CrossServer)
local Messages = require(game:GetService("ReplicatedStorage").Shared.LobbyConfig).Messages

-- Only Player1 and Player2 are friends. These strangers pressed Join on someone.
local followers = { Player4 = true, Player8 = true, Player9 = true, Player10 = true }
Admission.setTestChecks({
	isFriend = function(_, p) return p.Name == "Player1" or p.Name == "Player2" end,
	isFollowing = function(p) return followers[p.Name] == true end,
})
local moved = {}
Gateway.setTestHandler(function(p, destination, data) moved[p.Name] = { kind = destination.kind, id = destination.id, joining = data.joining == true } end)

local remote = Instance.new("RemoteEvent")
remote.Name = "SessionTestRemote"
remote.Parent = game:GetService("ReplicatedStorage")
local results, fails, hello, notices, invites = {}, 0, {}, {}, {}
remote.OnServerEvent:Connect(function(p, kind, a, b, c)
	if kind == "hello" then hello[p] = true
	elseif kind == "notice" then notices[p] = a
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
local function names() local t = {} for _, p in Session.getPlayers() do table.insert(t, p.Name) end return table.concat(t, ",") end
local function add(name)
	StudioTestService:AddPlayers(1)
	waitFor(function() return Players:FindFirstChild(name) ~= nil end, 60)
	local p = Players:FindFirstChild(name)
	waitFor(function() return p and hello[p] end, 40)
	return p
end
local function seesNotice(p, text)
	return waitFor(function() remote:FireClient(p, "notice") task.wait(0.2) return notices[p] == "true|" .. text end, 8)
end
local function leave(p) remote:FireClient(p, "leave") waitFor(function() return p.Parent == nil end, 15) end
local function send(p, ...) remote:FireClient(p, "inviteSend", ...) end

local ok, err = pcall(function()
	check("host and friend get in", waitFor(function() return #Session.getPlayers() == 2 end, 60) and names() == "Player1,Player2", names())
	local host, friend = Session.getPlayers()[1], Session.getPlayers()[2]
	waitFor(function() return hello[host] and hello[friend] end, 40)

	-- Outgoing invites
	local other, sentMessages = "other-server", {}
	Directory.setTestLobbies({
		{ destination = { kind = "Server", id = other }, phase = "Lobby", people = { { userId = -100, name = "Stranger" } } },
		{ destination = { kind = "Reserved", id = "busy-server" }, phase = "InRun", people = { { userId = -101, name = "Busy" } } },
	})
	CrossServer.subscribe("Lobby_" .. other, function(m) table.insert(sentMessages, m) end)
	send(host, "List")
	local list = got(host, "List")
	check("list shows people in other lobbies", list and #list.a.people == 2 and list.a.available)
	local ticket = list and HttpService:JSONDecode(list.a.launchData)
	check("Roblox invite text fits 200 characters", list and #list.a.launchData <= 200 and ticket.i == Gateway.getCurrent().id, list and #list.a.launchData)
	send(host, "Invite", -100)
	check("invite is sent to the right server", got(host, "Sent") and #sentMessages == 1 and sentMessages[1].to == -100 and sentMessages[1].from == host.UserId and sentMessages[1].id == Gateway.getCurrent().id)
	send(friend, "Invite", -100)
	check("same person cannot be spammed", got(friend, "Refused", function(m) return m.b == "Already invited" end) and #sentMessages == 1)
	send(host, "Invite", -101) check("player on a shift cannot be invited", got(host, "Refused", function(m) return m.a == -101 and m.b == "On a shift" end))
	send(host, "Invite", -555) check("made-up player is refused", got(host, "Refused", function(m) return m.a == -555 and m.b == "No longer here" end))
	send(host, "Invite", "abc") send(host, "Invite", 0 / 0) send(host, "Invite", {}) send(host, 5, 5) send(host, "Nonsense")
	task.wait(1.2)
	check("bad requests change nothing", #sentMessages == 1)

	-- Incoming invites
	local here = "Lobby_" .. Gateway.getCurrent().id
	local function incoming(from) CrossServer.publish(here, { to = friend.UserId, from = from, name = "Caller", kind = "Server", id = other, count = 2 }) end
	incoming(-200)
	local slip = got(friend, "Incoming")
	check("invite reaches the right player only", slip and slip.a.name == "Caller" and not got(host, "Incoming"))
	send(host, "Accept", slip.a.id)
	check("another player cannot use the invite", got(host, "Failed") and not moved.Player1)
	send(friend, "Accept", slip.a.id)
	check("accepting moves the player there", waitFor(function() return moved.Player2 ~= nil end) and moved.Player2.id == other and moved.Player2.joining)
	moved.Player2 = nil
	send(friend, "Accept", slip.a.id) task.wait(0.6)
	check("an invite works only once", moved.Player2 == nil)
	task.wait(1)
	invites[friend] = {}
	send(friend, "Block", -200) task.wait(0.5) incoming(-200) task.wait(0.8)
	check("blocked player cannot invite again", #(invites[friend]) == 0)
	incoming(-201) check("others still can", got(friend, "Incoming"))
	send(friend, "SetMuted", true) task.wait(0.5) invites[friend] = {} incoming(-202) task.wait(0.8)
	check("invites off means none arrive", #(invites[friend]) == 0)

	-- Who gets in
	local p3 = add("Player3")
	check("stranger from matchmaking: moved, no message", waitFor(function() return moved.Player3 ~= nil end, 15) and moved.Player3.kind == "Reserved" and p3:GetAttribute("TurnedAway") == "" and seesNotice(p3, ""), notices[p3])
	check("stranger never joined the team", names() == "Player1,Player2", names())
	leave(p3)
	local p4 = add("Player4")
	check("stranger who pressed Join sees your message", waitFor(function() return p4:GetAttribute("TurnedAway") ~= nil end, 15) and seesNotice(p4, Messages.Rejected), notices[p4])
	check("...and is then moved", waitFor(function() return moved.Player4 ~= nil end, 30) and moved.Player4.kind == "Reserved")
	leave(p4)
	Admission.invite(-5)
	add("Player5")
	check("invited stranger gets in", waitFor(function() return names() == "Player1,Player2,Player5" end, 15), names())
	Session.setFriendsOnly(host, false)
	add("Player6")
	check("open lobby lets strangers in", waitFor(function() return #Session.getPlayers() == 4 end, 15), names())
	add("Player7")
	check("lobby fills to 5", waitFor(function() return #Session.getPlayers() == 5 end, 15), names())
	local p8 = add("Player8")
	check("6th player: lobby is full", waitFor(function() return p8:GetAttribute("TurnedAway") == Messages.Full end, 15) and #Session.getPlayers() == 5, p8:GetAttribute("TurnedAway"))
	leave(p8) leave(Players.Player7)
	Preferences.block(host, -9)
	local p9 = add("Player9")
	check("player the host blocked is kept out of an open lobby", waitFor(function() return p9:GetAttribute("TurnedAway") == Messages.Rejected end, 15), p9:GetAttribute("TurnedAway"))
	leave(p9)
	for _, p in Session.getPlayers() do Session.setReady(p, true) end
	check("run starts", Session.startRun(host) == nil and Session.getPhase() == "InRun")
	local p10 = add("Player10")
	check("run in progress: turned away", waitFor(function() return p10:GetAttribute("TurnedAway") == Messages.Started end, 15), p10:GetAttribute("TurnedAway"))
	leave(p10)
	check("lobby cannot be closed mid-run", Admission.closeLobby(host) == "NotInLobby")
	leave(Players.Player6)
	check("someone who dropped out may return", Session.wasMember(-6) and not Session.wasMember(-3))
	Session.cancelRun(host)

	check("only the host can close the lobby", Admission.closeLobby(friend) == "NotHost" and #Session.getPlayers() == 3)
	moved = {}
	Admission.closeLobby(host)
	check("closing leaves only the host", names() == "Player1", names())
	check("the others are told", friend:GetAttribute("TurnedAway") == Messages.Closed and seesNotice(friend, Messages.Closed))
	check("...and each gets their own lobby", waitFor(function() return moved.Player2 and moved.Player5 end, 30) and moved.Player2.id ~= moved.Player5.id and not moved.Player1)
end)
if not ok then check("test ran to the end", false, err) end
StudioTestService:EndTest(`{fails} failed of {#results}\n` .. table.concat(results, "\n"))
