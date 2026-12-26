-- Multiplayer test for doors, switches, pick-ups and flashlights. Start with
-- "HandsTest" and 3 players. Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "HandsTest" then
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
	if kind == "hello" then helloed += 1 elseif kind == "hands" then seen[p] = a elseif kind == "said" and a ~= "ding" then table.insert(said[p], a) end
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

	local room = workspace.Hotel.GroundFloor.Storeroom
	local door, key, switch = room.Door, room.StoreroomKey, room.Switch
	local shut = door.Leaf.Position
	use(a, door)
	check("too far away does nothing", (function() for _, line in said[a] do if line:find("locked", 1, true) then return false end end return true end)(), table.concat(said[a], " / "))
	stand(a, 37, 982)
	use(a, door)
	check("door is locked, only they are told", heard(a, "locked") and not heard(b, "locked") and (door.Leaf.Position - shut).Magnitude < 0.01)
	stand(b, 18.6, 985)
	use(b, key)
	check("key is taken, everyone is told", key.Parent == nil and heard(a, "found the storeroom key") and heard(c, "found the storeroom key"))
	local all = waitFor(function() for _, p in list do if not (look(p, p).news or ""):find("found the storeroom key", 1, true) then return false end end return true end, 12)
	check("the find is on every screen, even from the lift", all)
	stand(c, 38.5, 985.3)
	use(c, switch)
	check("a switch cannot be used through a wall", look(a, a).lamp == false)
	use(a, door)
	check("a teammate's key opens it", waitFor(function() return (door.Leaf.Position - shut).Magnitude > 2 end, 4) and heard(c, "unlocked the storeroom"))
	task.wait(1.2)
	local x = door.Leaf.Position.X
	check("it swings away from them", x > 41, x)
	check("everyone sees it open", (look(b, a).leaf or 0) > 41 and (look(c, a).leaf or 0) > 41, look(b, a).leaf)
	stand(c, 44, 984)
	use(c, switch)
	check("switch lights the room for everyone", waitFor(function() return look(a, a).lamp and look(b, a).lamp end, 4))
	check("its prompt changes", switch:GetAttribute("Prompt") == "Turn off")

	stand(b, 0, 958) stand(a, 0, 967)
	remote:FireClient(a, "face", Vector3.new(0, 4.5, 950))
	remote:FireClient(b, "face", Vector3.new(0, 4, 967))
	remote:FireClient(a, "torch", true)
	local level
	check("teammate sees the flashlight, arm raised", waitFor(function() level = look(b, a) return level.lit and level.hand > 2.9 end, 5), game:GetService("HttpService"):JSONEncode(level or {}))
	if workspace:GetAttribute("Hold") then task.wait(workspace:GetAttribute("Hold")) end
	remote:FireClient(a, "face", Vector3.new(0, 12, 958))
	local up
	check("beam follows when they look up", waitFor(function() up = look(b, a) return (up.aim or 0) > 0.4 end, 5), up and up.aim)
	remote:FireClient(a, "torch", false)
	check("teammate sees it go off", waitFor(function() return look(b, a).lit == false end, 5))
	remote:FireClient(a, "badHands")
	task.wait(0.5)
	check("nonsense is ignored", a.Character:GetAttribute("Flashlight") == false and math.abs(a.Character:GetAttribute("LookPitch")) <= 85)

	stand(c, 40.5, 982) stand(a, 36, 982)
	use(a, door)
	task.wait(1.6)
	check("door never closes on someone solidly", door.Leaf.CanCollide == false)
	stand(c, 36, 978)
	check("...and is solid once they move", waitFor(function() return door.Leaf.CanCollide end, 3))

	local lady = workspace.Hotel.GroundFloor.Receptionist
	stand(a, 18.4, 988) stand(b, 18.4, 985.5) stand(c, 38, 954)
	said[a], said[b], said[c] = {}, {}, {}
	use(a, lady)
	check("receptionist speaks to everyone nearby, not further off", heard(a, "new guards") and heard(b, "new guards") and not heard(c, "new guards"))
	use(b, lady)
	check("she cannot be interrupted", #said[b] == 1, #said[b])
	task.wait(14)
	use(b, lady)
	check("next line follows on for the team", heard(a, "locked until six"))

	remote:FireClient(a, "send", "CancelRun")
	check("everything is put back afterwards", waitFor(function()
		return key.Parent ~= nil and (door.Leaf.Position - shut).Magnitude < 0.01 and door:GetAttribute("Prompt") == "Open" and switch:GetAttribute("Prompt") == "Turn on"
	end, 20))
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 12), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
