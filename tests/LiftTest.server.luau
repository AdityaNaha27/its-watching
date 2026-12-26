-- Multiplayer test for the hotel lift. Start with "LiftTest" and 3 players.
-- Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "LiftTest" then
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
local said = setmetatable({}, { __index = function(t, p) t[p] = {} return t[p] end })
remote.OnServerEvent:Connect(function(p, kind, a)
	if kind == "hello" then helloed += 1 elseif kind == "hands" then seen[p] = a elseif kind == "said" then table.insert(said[p], a) end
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
local function level(p) return if root(p).Position.Y < -10 then "Office" else "Reception" end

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

	local Lift = require(script.Parent.Services.LiftService)
	local up, down = workspace.Hotel.Lift, workspace.Hotel.LiftOffice
	local function isOpen(cab) return math.abs(cab.DoorLeft.Position.X - cab.DoorRight.Position.X) > 5 end
	waitFor(function() return isOpen(up) end, 25)
	task.wait(0.5)
	check("starts at reception, office doors shut", isOpen(up) and not isOpen(down) and Lift.getStop() == "Reception")

	stand(c, 0, 949)
	stand(b, 0, 944.1)
	use(a, up.ToOffice)
	task.wait(2)
	check("waits for someone in the doorway", isOpen(up) and Lift.getStop() == "Reception")
	stand(b, -1.5, 940)
	local before = root(b).Position - root(a).Position
	check("two ride down together", waitFor(function() return level(a) == "Office" and level(b) == "Office" end, 8))
	check("the one outside stays", level(c) == "Reception")
	check("they keep their places", (root(b).Position - root(a).Position - before).Magnitude < 0.6)
	check("doors are shut while it moves", not isOpen(up) and not isOpen(down))
	use(c, up.CallButton)
	check("cannot be called while moving", heard(c, "moving"))
	check("doors open at the office", waitFor(function() return isOpen(down) end, 12))
	check("the bell rings as it arrives", heard(a, "ding") and heard(c, "ding"))
	check("the floor display changes", up.FloorDisplay.SurfaceGui.FloorText.Text == "B")
	task.wait(1)

	local old = c.Character
	c.Character.Humanoid.Health = 0
	check("someone who falls comes back where the lift is", waitFor(function() return c.Character ~= old and placed(c) and level(c) == "Office" end, 20))
	c.Character:PivotTo(CFrame.new(0, 3.1, 950)) task.wait(0.6)
	a.Character:PivotTo(CFrame.new(0, -16.9, 955)) task.wait(0.6)
	b.Character:PivotTo(CFrame.new(3, -16.9, 990)) task.wait(0.6)
	use(c, up.CallButton)
	check("called up empty, nobody is taken along", waitFor(function() return isOpen(up) end, 15) and level(a) == "Office" and level(b) == "Office")

	remote:FireClient(a, "send", "CancelRun")
	check("shut and back at reception afterwards", waitFor(function() return not isOpen(up) and not isOpen(down) and Lift.getStop() == "Reception" end, 20))
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 12), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
