-- Multiplayer test for lobby avatars. Start with "AvatarTest" and 4 players.
-- Figures are built on each player's screen, so every check asks the clients.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "AvatarTest" then
	return
end

local Players = game:GetService("Players")
local Session = require(script.Parent.TestTeam)
local remote = Instance.new("RemoteEvent")
remote.Name = "SessionTestRemote"
remote.Parent = game:GetService("ReplicatedStorage")

-- Public accounts, lent to simulated players. Player4 keeps an invalid id.
local lent = { Player1 = 1, Player2 = 156, Player3 = 261, Player5 = 1, Player6 = 1 }
local function lend(p) p:SetAttribute("TestAvatarUserId", lent[p.Name]) end
Players.PlayerAdded:Connect(lend)
for _, p in Players:GetPlayers() do lend(p) end

local slots = workspace:WaitForChild("Lobby").Slots
local results, fails, hello, seen, held = {}, 0, {}, {}, {}
remote.OnServerEvent:Connect(function(p, kind, a)
	if kind == "hello" then hello[p] = true elseif kind == "avatars" then seen[p] = a elseif kind == "held" then held[p] = a end
end)
local function check(name, ok, detail)
	if not ok then fails += 1 end
	table.insert(results, `{if ok then "PASS" else "FAIL"} {name}{if ok then "" else " -> " .. tostring(detail)}`)
end
local function waitFor(f, t) local e = os.clock() + (t or 15) while not f() and os.clock() < e do task.wait(0.1) end return f() end
local function look(viewer) seen[viewer] = nil remote:FireClient(viewer, "avatars") waitFor(function() return seen[viewer] end, 3) return seen[viewer] or {} end
local function find(list, p) for _, m in list do if m.userId == p.UserId then return m end end return nil end
-- Every member's screen shows exactly the team, in order, on the right spots.
local function formed()
	local team = Session.getPlayers()
	for _, viewer in team do
		local list = look(viewer)
		if #list ~= #team then return false end
		for i, p in team do
			local m, at = find(list, p), slots["Slot" .. i].Position
			if not m or m.slot ~= i or math.abs(m.x - at.X) + math.abs(m.z - at.Z) > 0.05 then return false end
		end
	end
	return true
end
local function allSee(p, test) for _, viewer in Session.getPlayers() do local m = find(look(viewer), p) if not m or not test(m) then return false end end return true end
local function dump() local t = {} for _, v in Session.getPlayers() do table.insert(t, v.Name .. " sees " .. game:GetService("HttpService"):JSONEncode(look(v))) end return table.concat(t, "\n   ") end

local ok, err = pcall(function()
	Session.gather(4)
	local list = Session.getPlayers()
	check("4 players join", #list == 4 and waitFor(function() for _, p in list do if not hello[p] then return false end end return true end, 40))
	check("every screen shows all 4 in order", waitFor(formed, 40), dump())
	for _, p in list do
		if p.Name == "Player4" then
			check("invalid avatar shows the guard", waitFor(function() return allSee(p, function(m) return not m.real end) end))
		else
			check(`{p.Name} has a real avatar on every screen`, waitFor(function() return allSee(p, function(m) return m.real end) end, 40), dump())
		end
	end
	check("Roblox name tags hidden", allSee(list[1], function(m) return m.hidden end) and allSee(list[4], function(m) return m.hidden end))
	list[4]:SetAttribute("TestAvatarUserId", 156)
	check("guard is replaced once loading works", waitFor(function() return allSee(list[4], function(m) return m.real end) end, 60))

	StudioTestService:AddPlayers(1)
	waitFor(function() return #Session.getPlayers() == 5 and hello[Session.getPlayers()[5]] end, 60)
	check("5th player fills slot 5 on every screen", waitFor(formed, 40), dump())
	remote:FireClient(list[2], "leave")
	check("middle player leaves, gap closes", waitFor(function() return #Session.getPlayers() == 4 and formed() end, 30), dump())
	remote:FireClient(list[1], "leave")
	check("host leaves, new host moves to the front", waitFor(function() return #Session.getPlayers() == 3 and formed() end, 30) and Session.isHost(list[3]), dump())

	-- Someone leaves while their avatar is still loading.
	local viewer = Session.getPlayers()[1]
	remote:FireClient(viewer, "slowAvatars")
	StudioTestService:AddPlayers(1)
	waitFor(function() return #Session.getPlayers() == 4 and hello[Session.getPlayers()[4]] end, 60)
	task.wait(2)
	remote:FireClient(Session.getPlayers()[4], "leave")
	waitFor(function() return #Session.getPlayers() == 3 end, 20)
	remote:FireClient(viewer, "releaseAvatars")
	task.wait(3)
	check("leaving while loading leaves nothing behind", held[viewer] == 1 and formed(), dump())
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	-- What the server printed, to help find the cause.
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 25), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
