-- Multiplayer test for the lobby interface. Start with "InterfaceTest" and 3
-- players. Uses SessionTestClient, which reports what is on each screen.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "InterfaceTest" then
	return
end

local Players = game:GetService("Players")
-- The full lift ride would only slow the test down.
require(game:GetService("ReplicatedStorage").Shared.LobbyConfig).Travel.RideSeconds = 0.5
local Session = require(script.Parent.TestTeam)
local remote = Instance.new("RemoteEvent")
remote.Name = "SessionTestRemote"
remote.Parent = game:GetService("ReplicatedStorage")

local results, fails, helloed, seen = {}, 0, 0, {}
remote.OnServerEvent:Connect(function(p, kind, a)
	if kind == "hello" then helloed += 1 elseif kind == "ui" then seen[p] = a end
end)
local function waitFor(f, t) local e = os.clock() + (t or 10) while not f() and os.clock() < e do task.wait(0.05) end return f() end
local function expect(name, p, parts, absent)
	local function matches()
		remote:FireClient(p, "ui")
		task.wait(0.15)
		if not seen[p] then return false end
		for _, part in parts do if not seen[p]:find(part, 1, true) then return false end end
		for _, part in absent or {} do if seen[p]:find(part, 1, true) then return false end end
		return true
	end
	local ok = waitFor(matches, 5)
	if not ok then fails += 1 end
	table.insert(results, `{if ok then "PASS" else "FAIL"} {name}{if ok then "" else " -> " .. tostring(seen[p])}`)
end
local function send(p, ...) remote:FireClient(p, "send", ...) end

local ok, err = pcall(function()
	Session.gather(3)
	assert(waitFor(function() return #Session.getPlayers() == 3 and helloed == 3 end, 60), "players did not join")
	local list = Session.getPlayers()
	local host, a, b = list[1], list[2], list[3]
	local sheet = `{host.DisplayName}:HOST|{a.DisplayName}:not ready|{b.DisplayName}:not ready|:|:`
	for _, p in list do expect(`{p.Name} sees the full sheet`, p, { "lobby=true shift=false", sheet, "Entry: friends only" }) end
	expect("host: Start dimmed, waiting for 2", host, { "StartButton[START SHIFT,dim]", "AccessButton[Let anyone join]", "hint=waiting for 2 players" }, { "ReadyButton" })
	expect("member: only Ready", a, { "ReadyButton[READY UP]" }, { "StartButton", "AccessButton" })

	send(a, "SetReady", true)
	expect("ready member can undo, sees who is left", a, { "ReadyButton[UNDO READY]", "hint=waiting for 1 player|" })
	expect("others see the ready stamp", b, { `{a.DisplayName}:READY` })
	send(a, "SetReady", false)
	expect("undo reaches the host", host, { `{a.DisplayName}:not ready`, "hint=waiting for 2 players" })
	send(a, "SetReady", true) send(b, "SetReady", true)
	expect("host: Start lights up", host, { "StartButton[START SHIFT]", "hint=|" })
	expect("member waits for the host", b, { "hint=waiting for the host" })

	send(host, "SetFriendsOnly", false)
	expect("setting reaches members", b, { "Entry: open to anyone" })
	expect("host button flips", host, { "AccessButton[Limit to friends]" })

	send(host, "StartRun")
	for _, p in list do expect(`{p.Name} sees the shift screen`, p, { "lobby=false shift=true", `back={p == host}` }) end

	remote:FireClient(host, "leave")
	waitFor(function() return #Session.getPlayers() == 2 end, 20)
	expect("new host gets the back button", a, { "shift=true", "back=true" })
	send(a, "CancelRun")
	expect("new host returns to host buttons", a, { "lobby=true shift=false", `{a.DisplayName}:HOST|{b.DisplayName}:not ready|:`, "StartButton[START SHIFT,dim]" }, { "ReadyButton" })
	remote:FireClient(b, "leave")
	waitFor(function() return #Session.getPlayers() == 1 end, 20)
	expect("alone: Start is ready at once", a, { "StartButton[START SHIFT]", "hint=|" })
end)
if not ok then fails += 1 table.insert(results, "FAIL test ran to the end -> " .. tostring(err)) end
if fails > 0 then
	-- What the server printed, to help find the cause.
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 25), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
