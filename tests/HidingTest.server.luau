-- Multiplayer test for hiding in wardrobes and crates. Start with "HidingTest" and 3 players.
-- Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "HidingTest" then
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

local feeds = {}
local results, fails, helloed, seen = {}, 0, 0, {}
local said = setmetatable({}, { __index = function(t, p) t[p] = {} return t[p] end })
remote.OnServerEvent:Connect(function(p, kind, a)
	if kind == "hello" then helloed += 1 elseif kind == "hands" then seen[p] = a elseif kind == "feeds" then feeds[p] = a elseif kind == "window" or kind == "towel" then feeds[p] = a elseif kind == "said" then table.insert(said[p], a) end
end)
local function waitFor(f, t) local e = os.clock() + (t or 15) while not f() and os.clock() < e do task.wait(0.05) end return f() end
local function check(name, ok, detail)
	if not ok then fails += 1 end
	table.insert(results, `{if ok then "PASS" else "FAIL"} {name}{if ok then "" else " -> " .. tostring(detail)}`)
end
local function look(p, target)
	seen[p] = nil
	remote:FireClient(p, "hands", target.Name)
	waitFor(function() return seen[p] end, 6)
	return seen[p] or {}
end
local function placed(p) return p.Character ~= nil and p.Character:GetAttribute("Placed") == true end
local function stand(p, x, z) p.Character:PivotTo(CFrame.new(x, 3.1, z)) task.wait(0.6) end
local function use(p, object) remote:FireClient(p, "use", object) task.wait(0.5) end
local function heard(p, text) for _, line in said[p] do if line:find(text, 1, true) then return true end end return false end

local function root(p) return p.Character and p.Character:FindFirstChild("HumanoidRootPart") end
local ok, err = pcall(function()
	Session.gather(3)
	assert(waitFor(function() return #Session.getPlayers() == 3 and helloed == 3 end, 60), "players did not join")
	local list = Session.getPlayers()
	local a, b, c = list[1], list[2], list[3]
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(a) == nil end, 20)
	remote:FireClient(a, "send", "StartRun")
	assert(waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 40), "no bodies")
	waitFor(function() return look(a, a).ready and look(b, b).ready and look(c, c).ready end, 20)

	local Hiding = require(script.Parent.Services.HidingService)
	local Numbers = Config.Hiding
	local moving = Numbers.DoorSeconds * 2 + Numbers.ClimbSeconds + 0.5
	local spots = workspace.Hotel.Floor13.HidingSpots:GetChildren()
	local function before(p, spot) p.Character:PivotTo(spot:GetAttribute("Outside")) task.wait(0.4) end
	local function hiding(p) return p.Character and p.Character:GetAttribute("Hiding") end
	local function lit(p) return p.Character:GetAttribute("Flashlight") == true end
	local function closed(spot) return (spot.Door.PrimaryPart.CFrame.LookVector - spot.PrimaryPart.CFrame.LookVector).Magnitude < 0.01 end
	check("fifteen places", #spots == 15, #spots)
	remote:FireClient(a, "torch", true)
	task.wait(0.6)
	for _, spot in spots do
		before(a, spot)
		remote:FireClient(a, "use", spot)
		task.wait(moving)
		local inside = hiding(a) == spot.Name and Hiding.isHidden(a) and Hiding.getSpot(a) == spot
		local close = (root(a).Position - spot:GetAttribute("Inside").Position).Magnitude < 0.3
		check(`{spot.Name}: gets in, and the door shuts`, inside and close and closed(spot) and not lit(a), `{hiding(a)} {close} {closed(spot)} {lit(a)}`)
		local stance = a.Character:GetAttribute("Stance")
		check(`{spot.Name}: stands or crouches`, stance == spot:GetAttribute("Stance"), stance)
		remote:FireClient(a, "use", spot)
		task.wait(moving)
		local out = root(a).Position - spot:GetAttribute("Outside").Position
		check(`{spot.Name}: gets out on their feet`, not hiding(a) and not Hiding.isHidden(a) and not root(a).Anchored and Vector3.new(out.X, 0, out.Z).Magnitude < 1 and math.abs(out.Y) < 0.6 and lit(a) and closed(spot), tostring(out))
	end

	-- The order of the places can change, and the first one must be a wardrobe.
	table.sort(spots, function(p, q) return (p:GetAttribute("Stance") == "Stand") and q:GetAttribute("Stance") ~= "Stand" end)
	local first, second = spots[1], spots[2]
	before(a, first)
	before(b, first)
	remote:FireClient(a, "use", first)
	task.wait(moving)
	check("others see that it is taken", first:GetAttribute("Prompt") == "Someone is hiding here")
	remote:FireClient(b, "use", first)
	task.wait(0.8)
	check("only one fits", not hiding(b) and not Hiding.isHidden(b) and hiding(a) == first.Name)
	check("the other is told", heard(b, "Someone is hiding here"))
	remote:FireClient(a, "torch", true)
	task.wait(0.6)
	check("no flashlight in there", not lit(a))
	remote:FireClient(a, "crouch")
	task.wait(0.6)
	check("no crouching in a wardrobe", a.Character:GetAttribute("Stance") == "Stand")
	remote:FireClient(a, "use", first)
	task.wait(moving)
	check("gets out again", not hiding(a))
	remote:FireClient(b, "use", first)
	task.wait(moving)
	check("then it is free again", hiding(b) == first.Name, hiding(b))

	-- Two at the same moment.
	before(a, second)
	before(c, second)
	remote:FireClient(a, "use", second)
	remote:FireClient(c, "use", second)
	task.wait(moving)
	check("two at once: one gets in", (hiding(a) == second.Name) ~= (hiding(c) == second.Name), `{hiding(a)} {hiding(c)}`)
	local winner, loser = if hiding(a) then a else c, if hiding(a) then c else a
	winner.Character.Humanoid.Health = 0
	check("dying empties it", waitFor(function() return not Hiding.isHidden(winner) and second:GetAttribute("Prompt") == "Hide inside" end, 5) and closed(second))
	check("comes back able to move", waitFor(function() return placed(winner) and winner.Character.Humanoid.Health > 0 and not root(winner).Anchored and not hiding(winner) end, 25))
	before(loser, second)
	remote:FireClient(loser, "use", second)
	-- Gone while the door is still moving.
	task.wait(0.3)
	if loser == a then
		loser.Character:Destroy()
	else
		remote:FireClient(loser, "leave")
	end
	check("vanishing halfway empties it", waitFor(function() return second:GetAttribute("Prompt") == "Hide inside" and not Hiding.isHidden(loser) end, 10))
	check("the door is shut", closed(second))
	check("someone else is still hidden", hiding(b) == first.Name)
	remote:FireClient(a, "send", "CancelRun")
	check("all empty after the shift", waitFor(function()
		for _, spot in spots do if spot:GetAttribute("Prompt") ~= "Hide inside" or not closed(spot) then return false end end
		return not Hiding.isHidden(b)
	end, 20))
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 12), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
