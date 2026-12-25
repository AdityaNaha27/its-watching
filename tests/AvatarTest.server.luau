-- Multiplayer test for lobby avatars. Start with the argument "AvatarTest" and
-- 4 players. Uses SessionTestClient for the client side.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "AvatarTest" then
	return
end

local Players = game:GetService("Players")
local Session = require(script.Parent.Services.SessionService)
local remote = Instance.new("RemoteEvent")
remote.Name = "SessionTestRemote"
remote.Parent = game:GetService("ReplicatedStorage")

-- Public accounts, lent to simulated players. Player4 keeps an invalid id.
local lent = { Player1 = 1, Player2 = 156, Player3 = 261, Player5 = 1 }
local function lend(p) p:SetAttribute("TestAvatarUserId", lent[p.Name]) end
Players.PlayerAdded:Connect(lend)
for _, p in Players:GetPlayers() do lend(p) end

local lobby = workspace:WaitForChild("Lobby")
local results, fails, hello = {}, 0, {}
remote.OnServerEvent:Connect(function(p, kind) if kind == "hello" then hello[p] = true end end)
local function check(name, ok, detail)
	if not ok then fails += 1 end
	table.insert(results, `{if ok then "PASS" else "FAIL"} {name}{if ok then "" else " -> " .. tostring(detail)}`)
end
local function waitFor(f, t) local e = os.clock() + (t or 15) while not f() and os.clock() < e do task.wait(0.05) end return f() end
local function avatar(p) return lobby.Avatars:FindFirstChild(p.Name) end
local function isReal(p) local m = avatar(p) return m ~= nil and m:FindFirstChildWhichIsA("Accoutrement") ~= nil or m ~= nil and m:FindFirstChildWhichIsA("Clothing") ~= nil end
local function formed()
	local list = Session.getPlayers()
	if #lobby.Avatars:GetChildren() ~= #list then return false end
	for i, p in list do
		local m = avatar(p)
		if not m then return false end
		local a, b = m:GetPivot().Position, lobby.Slots["Slot" .. i].Position
		if (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude > 0.05 then return false end
	end
	return true
end
local function dump() local t = {} for _, m in lobby.Avatars:GetChildren() do table.insert(t, `{m.Name}@{m:GetPivot().Position}`) end return table.concat(t, " ") end
local function helloCount() local n = 0 for p in hello do if p.Parent then n += 1 end end return n end

local ok, err = pcall(function()
	check("4 players join", waitFor(function() return #Session.getPlayers() == 4 and helloCount() == 4 end, 60))
	local list = Session.getPlayers()
	check("every slot filled in order", waitFor(formed, 30), dump())
	for i, p in list do
		if p.Name == "Player4" then
			check("invalid avatar shows the guard", waitFor(function() return avatar(p) ~= nil end) and not isReal(p))
		else
			check(`{p.Name} gets a real avatar`, waitFor(function() return isReal(p) end, 40), dump())
		end
	end
	for _, m in lobby.Avatars:GetChildren() do
		local h = m.Humanoid
		check(`{m.Name}: Roblox name tag hidden`, h.DisplayDistanceType == Enum.HumanoidDisplayDistanceType.None)
	end
	local p4 = Players:FindFirstChild("Player4")
	p4:SetAttribute("TestAvatarUserId", 156)
	check("guard is replaced once loading works", waitFor(function() return isReal(p4) end, 40))
	task.wait(6)

	StudioTestService:AddPlayers(1)
	local late
	Players.PlayerAdded:Connect(function(p) late = p end)
	waitFor(function() return #Players:GetPlayers() == 5 end, 60)
	late = Session.getPlayers()[5]
	check("5th player fills slot 5", waitFor(function() return late and avatar(late) ~= nil and formed() end, 40), dump())

	check("5th player gets a real avatar", waitFor(function() return isReal(late) end, 40))

	remote:FireClient(list[2], "leave")
	check("middle player leaves, gap closes", waitFor(function() return #Session.getPlayers() == 4 and formed() end, 20), dump())
	remote:FireClient(list[1], "leave")
	check("host leaves, new host moves to the front", waitFor(function() return #Session.getPlayers() == 3 and formed() end, 20) and Session.isHost(list[3]), dump())

	-- Make loading slow to finish, then leave in the middle of it.
	local Builder = require(script.Parent.AvatarBuilder)
	local original = Builder.loadAvatar
	local loading, finished, release = 0, 0, false
	Builder.loadAvatar = function()
		loading += 1
		local m = original(1)
		while not release do task.wait() end
		finished += 1
		return m
	end
	StudioTestService:AddPlayers(1)
	waitFor(function() return #Session.getPlayers() == 4 end, 60)
	local quitter = Session.getPlayers()[4]
	waitFor(function() return hello[quitter] end, 30)
	remote:FireClient(quitter, "leave")
	waitFor(function() return #Session.getPlayers() == 3 end, 20)
	local before = finished
	release = true
	task.wait(5)
	Builder.loadAvatar = original
	check("avatar was still loading when they left", loading == 1 and before == 0 and finished == 1, `{loading} started, {before} then {finished}`)
	check("leaving while loading leaves nothing behind", formed(), dump())
end)
if not ok then check("test ran to the end", false, err) end
StudioTestService:EndTest(`{fails} failed of {#results}\n` .. table.concat(results, "\n"))
