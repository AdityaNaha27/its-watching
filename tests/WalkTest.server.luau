-- Multiplayer test for walking around the hotel. Start with "WalkTest" and 4
-- players. Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "WalkTest" then
	return
end
local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage.Shared.LobbyConfig).Travel.RideSeconds = 0.5
local Config = require(ReplicatedStorage.Shared.HotelConfig)
local Real = require(script.Parent.Services.SessionService)
local Session = require(script.Parent.TestTeam)
local remote = Instance.new("RemoteEvent")
remote.Name = "SessionTestRemote"
remote.Parent = ReplicatedStorage

local results, fails, helloed, seen = {}, 0, 0, {}
remote.OnServerEvent:Connect(function(p, kind, a)
	if kind == "hello" then helloed += 1 elseif kind == "body" then seen[p] = a end
end)
local function waitFor(f, t) local e = os.clock() + (t or 15) while not f() and os.clock() < e do task.wait(0.05) end return f() end
local function check(name, ok, detail)
	if not ok then fails += 1 end
	table.insert(results, `{if ok then "PASS" else "FAIL"} {name}{if ok then "" else " -> " .. tostring(detail)}`)
end
-- What one player's own screen shows of somebody.
local function look(p, target)
	seen[p] = nil
	remote:FireClient(p, "body", target.Name)
	waitFor(function() return seen[p] end, 6)
	return seen[p] or {}
end
local function root(p) return p.Character and p.Character:FindFirstChild("HumanoidRootPart") end
local function placed(p) return p.Character ~= nil and p.Character:GetAttribute("Placed") == true end

local ok, err = pcall(function()
	Session.gather(4)
	assert(waitFor(function() return #Session.getPlayers() == 4 and helloed == 4 end, 60), "players did not join")
	local list = Session.getPlayers()
	local lift = workspace.Hotel.Lift
	local shut = lift.DoorLeft.Position
	local bodies = 0
	for _, p in list do if p.Character then bodies += 1 end end
	check("nobody has a body in the lobby", bodies == 0, bodies)

	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(list[1]) == nil end, 20)
	remote:FireClient(list[1], "send", "StartRun")
	check("everyone gets a body", waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 40))
	local inLift, apart = true, true
	for i, p in list do
		local at = root(p).Position
		if math.abs(at.X) > 2.6 or at.Z < 936 or at.Z > 944 then inLift = false end
		for j = i + 1, #list do if (at - root(list[j]).Position).Magnitude < 1 then apart = false end end
	end
	check("all in the lift, not on top of each other", inLift and apart)
	check("doors open for the team", waitFor(function() return (lift.DoorLeft.Position - shut).Magnitude > 2 end, 25))
	for _, p in list do
		local own
		local fine = waitFor(function() own = look(p, p) return own.menu and own.eye and own.eye < 2 end, 20)
		check(`{p.Name} is in first person, lobby gone, screen clear`, fine and not own.lobby and not own.dark, game:GetService("HttpService"):JSONEncode(own or {}))
	end
	-- Eye level above the feet. Standing still sways a little.
	local low, high = math.huge, 0
	for _, p in list do
		local height = p.Character.Head.Position.Y
		low, high = math.min(low, height), math.max(high, height)
	end
	check("everyone is the same height", high - low < 0.2, `{low} to {high}`)

	local a, b = list[1], list[2]
	local start = root(a).Position
	a.Character.Humanoid:MoveTo(Vector3.new(0, 3, 975))
	check("walks out onto the floor", waitFor(function() return root(a).Position.Z > 970 end, 15), root(a).Position)
	check("teammates hear the footsteps", (look(b, a).steps or 0) >= 4, look(b, a).steps)
	check("players pass through each other", not root(a):CanCollideWith(root(b)))

	remote:FireClient(a, "crouch")
	check("crouch reaches the server", waitFor(function() return a.Character:GetAttribute("Stance") == "Crouch" end, 5))
	task.wait(1.5)
	local view = look(b, a)
	check("teammate sees them crouched, feet on the floor", (view.knee or 0) < -80 and math.abs(view.foot or 9) < 0.6 and (view.head or 9) < 4, game:GetService("HttpService"):JSONEncode(view))
	remote:FireClient(a, "crouch")
	check("stands up again", waitFor(function() return a.Character:GetAttribute("Stance") == "Stand" end, 5))
	remote:FireClient(a, "badStance")
	task.wait(0.5)
	check("made-up stance is ignored", a.Character:GetAttribute("Stance") == "Stand")

	local old = b.Character
	b.Character.Humanoid.Health = 0
	check("someone who falls comes back in the lift", waitFor(function() return b.Character ~= old and placed(b) and root(b).Position.Z < 945 end, Config.Arrival.RespawnSeconds + 15))

	remote:FireClient(a, "send", "CancelRun")
	check("ending the shift removes the bodies", waitFor(function() for _, p in list do if p.Character then return false end end return true end, 20))
	check("doors shut again", waitFor(function() return (lift.DoorLeft.Position - shut).Magnitude < 0.01 end, 5))
	local home
	check("lobby is back on screen", waitFor(function() home = look(a, a) return home.lobby and not home.menu and not home.dark end, 15), game:GetService("HttpService"):JSONEncode(home or {}))
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 20), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
