-- Multiplayer test for the doors that slam on floor 12. Start with "DoorSlamTest" and 3 players.
-- Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "DoorSlamTest" then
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

	local Numbers = require(ReplicatedStorage.Shared.ScareConfig).DoorSlam
	Numbers.After, Numbers.Between, Numbers.Chance = NumberRange.new(1, 1.5), NumberRange.new(2, 2), 1
	local floor = workspace.Hotel.Floor12
	local Slams = require(script.Parent.Services.DoorSlamService)
	local Doors = require(script.Parent.Services.DoorService)
	local Scares = require(script.Parent.Services.ScareService)
	local Window = require(script.Parent.Services.WindowScareService)
	local function at(p, x, z) p.Character:PivotTo(CFrame.new(x, 123, z)) end
	local function isOpen(name) return Doors.isOpen(floor.Doors[name]) end
	local function open(p, name, x, z) at(p, x, z) task.wait(0.8) use(p, floor.Doors[name]) task.wait(1.3) return isOpen(name) end
	local shut = {} for _, d in floor.Doors:GetChildren() do if d:FindFirstChild("Leaf") then shut[d.Name] = d.Leaf.Position end end
	local function isShut(name) local d = floor.Doors[name] return (d.Leaf.Position - shut[name]).Magnitude < 0.05 and d.Leaf.CanCollide end
	Scares.setPaused(true)
	check("a door can be opened", open(a, "Room1202", 1.5, 962))
	at(a, 14, 956) task.wait(4)
	check("nothing slams while scares are off", isOpen("Room1202") and Slams.getCount() == 0)
	Scares.setPaused(false) Scares.keepQuiet(600)
	at(b, 2, 962)
	task.wait(4)
	check("nor while somebody stands in the doorway", isOpen("Room1202"))
	at(b, 0, 940)
	check("it slams once somebody is in the room and the doorway is clear", waitFor(function() return isShut("Room1202") end, 6) and Slams.getCount() == 1)
	check("whoever is inside is unhurt", a.Character.Humanoid.Health == 100 and (a.Character:GetPivot().Position - Vector3.new(14, 123, 956)).Magnitude < 3)
	check("and it is not locked", open(a, "Room1202", 9, 962))
	at(a, 0, 948) at(b, 0, 945) at(c, 0, 942)
	task.wait(4)
	check("an empty room is left alone", isOpen("Room1202") and Slams.getCount() == 1)
	check("room 1204 can be opened", open(c, "Room1204", 51, 1020))
	task.spawn(Window.visit) task.wait(0.3)
	at(c, 68, 1014)
	task.wait(5)
	check("never while he is at the window", Window.isThere() and isOpen("Room1204") and Slams.getCount() == 1)
	remote:FireClient(c, "face", Vector3.new(60, 125, 1014))
	check("but once he has gone", waitFor(function() return isShut("Room1204") end, 45) and Slams.getCount() == 2)
	check("a third door", open(b, "Room1203", -1.5, 968))
	at(b, -14, 962) task.wait(6)
	check("never slams, because two is the most", isOpen("Room1203") and Slams.getCount() == 2)
	Doors.holdOpen(floor.Doors.Room1207) Doors.release(floor.Doors.Room1207)
	remote:FireClient(a, "send", "CancelRun")
	check("every door is shut again afterwards", waitFor(function() for name in shut do if not isShut(name) then return false end end return true end, 20) and Slams.getCount() == 0)
	task.wait(2)
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 12), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
