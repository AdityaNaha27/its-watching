-- Multiplayer test for the first job. Start with "FirstJobTest" and 3 players.
-- Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "FirstJobTest" then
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
	if kind == "hello" then helloed += 1 elseif kind == "hands" then seen[p] = a elseif kind == "feeds" then feeds[p] = a elseif kind == "said" then table.insert(said[p], a) end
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

	local hotel = workspace.Hotel
	local up, seven, office = hotel.Lift, hotel.LiftFloor7, hotel.Office
	local Lift = require(script.Parent.Services.LiftService)
	local floor = hotel.Floor7
	local cameraB = floor.Cameras.CameraB
	local function isOpen(cab) return math.abs(cab.DoorLeft.Position.X - cab.DoorRight.Position.X) > 5 end
	local function at(p, x, y, z) p.Character:PivotTo(CFrame.new(x, y, z)) task.wait(0.7) end
	local function watch(p) feeds[p] = nil remote:FireClient(p, "feeds") waitFor(function() return feeds[p] end, 6) return feeds[p] or {} end
	local function all(text) return waitFor(function() for _, p in list do if not heard(p, text) then return false end end return true end, 4) end
	waitFor(function() return isOpen(up) end, 25)
	task.wait(2.5)
	check("no orders while everyone is still in the lift", not heard(a, "receptionist"))
	at(a, 0, 3.1, 950)
	check("then everyone is told to talk to the receptionist", all("Talk to the receptionist"))
	check("nobody is sent to the monitors yet", not heard(a, "monitors in the office"))
	local function isLit(cab) return cab.ToFloor7:HasTag("Interactable") and cab.ToFloor7.Button.Material == Enum.Material.Neon end
	at(b, -1, 3.1, 940.5)
	use(b, up.ToFloor7)
	task.wait(2)
	check("floor 7 is closed until the monitors are checked", Lift.getStop() == "Reception" and isOpen(up) and not isLit(up) and not isLit(seven) and not isLit(hotel.LiftOffice))
	local lady = hotel.GroundFloor.Receptionist
	at(a, 20, 3.1, 989)
	at(b, 18, 3.1, 989)
	use(a, lady)
	check("she greets them as before", heard(a, "They never send the same ones twice") and heard(b, "They never send the same ones twice"))
	check("then asks about the monitors by herself", waitFor(function() return heard(a, "The last guards reported them broken") and heard(b, "The last guards reported them broken") end, 9))
	check("someone in the lift does not hear her", not heard(c, "last guards"))
	check("but the whole team is told", waitFor(function() return heard(c, "Check the monitors in the office") end, 10) and all("Check the monitors in the office"))

	at(a, -8.4, -16.9, 992.5)
	use(a, office.MonitorDesk)
	check("everyone hears that camera B is dead", all("Take the lift up to the 7th floor"))
	check("checking them opens floor 7", isLit(up) and isLit(seven) and isLit(hotel.LiftOffice))
	waitFor(function() local f = watch(a) return f.Monitor2 and f.Monitor2.parts > 100 end, 15)
	local f = watch(a)
	check("A has a picture, B does not", f.Monitor2.picture and not f.Monitor3.picture)
	check("screens are off for people elsewhere", next(watch(c)) == nil or not watch(c).Monitor2.on)

	at(b, -1, 3.1, 940.5)
	use(b, up.ToFloor7)
	check("the lift goes to floor 7", waitFor(function() return Lift.getStop() == "Floor7" and isOpen(seven) end, 20) and root(b).Position.Y > 60)
	task.wait(2)
	use(b, seven.ToFloor7)
	check("its button knows where it is", heard(b, "already on this floor"))
	at(b, 0, 63.1, 960)
	f = watch(a)
	local seen1 = f.Monitor2.people[b.Name]
	check("the watcher sees a teammate in the right place", seen1 and (seen1 - root(b).Position).Magnitude < 1, seen1)
	at(b, 0, 63.1, 975)
	local seen2 = watch(a).Monitor2.people[b.Name]
	check("and sees them move", seen2 and (seen2 - root(b).Position).Magnitude < 1, seen2)
	check("nobody else is in the picture", (function() local n = 0 for _ in watch(a).Monitor2.people do n += 1 end return n end)() == 1)

	at(b, -1, 63.1, 1007)
	use(b, floor.FuseBox)
	check("without a fuse, it says where to look", heard(b, "ground floor store") and cameraB:GetAttribute("CameraLive") == false)
	check("and the band has left the radio", hotel.GroundFloor.Furniture.FrontDesk.Radio:GetAttribute("Song") == "Alone")
	use(b, floor.Doors.Room710)
	at(b, 1.5, 63.1, 1005)
	use(b, floor.Doors.Room710)
	check("a sealed room can be knocked on", heard(b, "Something soft"))

	local fuse, home = hotel.GroundFloor.Storeroom.SpareFuse, hotel.GroundFloor.Storeroom
	at(c, 50.6, 3.1, 980)
	use(c, fuse)
	check("everyone hears about the fuse", all("found the spare fuse"))
	use(b, floor.FuseBox)
	at(b, -1, 63.1, 1007)
	use(b, floor.FuseBox)
	check("a teammate can fit it", cameraB:GetAttribute("CameraLive") == true and all("Camera B is working again"))
	check("the far lamps come on", (function() for _, l in floor.Lights:GetChildren() do if l:GetAttribute("Circuit") and l.Material ~= Enum.Material.Neon then return false end end return true end)())
	task.wait(2.5)
	f = watch(a)
	check("camera B has a picture with them in it", f.Monitor3.picture and f.Monitor3.people[b.Name] ~= nil)

	remote:FireClient(a, "send", "CancelRun")
	check("everything is put back afterwards", waitFor(function() return cameraB:GetAttribute("CameraLive") == false and fuse.Parent == home and office.MonitorDesk:HasTag("Interactable") and not isLit(up) and Lift.getStop() == "Reception" end, 20))
	check("the band is back for the next shift", hotel.GroundFloor.Furniture.FrontDesk.Radio:GetAttribute("Song") == "Band")
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 12), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
