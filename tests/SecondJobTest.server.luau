-- Multiplayer test for the phone call and the bath on floor 12. Start with "SecondJobTest" and 3 players.
-- Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "SecondJobTest" then
	return
end
local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage.Shared.LobbyConfig).Travel.RideSeconds = 0.5
local Config = require(ReplicatedStorage.Shared.HotelConfig)
local Real = require(script.Parent.Services.SessionService)
local Session = require(script.Parent.TestTeam)
local PipeRules = require(ReplicatedStorage.Shared.PipeRules)
local remote = Instance.new("RemoteEvent")
remote.Name = "SessionTestRemote"
remote.Parent = ReplicatedStorage

local feeds = {}
local results, fails, helloed, seen = {}, 0, 0, {}
local said = setmetatable({}, { __index = function(t, p) t[p] = {} return t[p] end })
remote.OnServerEvent:Connect(function(p, kind, a)
	if kind == "hello" then helloed += 1 elseif kind == "hands" then seen[p] = a elseif kind == "feeds" then feeds[p] = a elseif kind == "window" then feeds[p] = a elseif kind == "said" then table.insert(said[p], a) end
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
	local seven, office, twelve = hotel.Floor7, hotel.Office, hotel.Floor12
	local store = hotel.GroundFloor.Storeroom
	local bath, key = twelve.Rooms.Room1204Inside.Bath, twelve.Rooms.Room1204Inside.Key1207
	local keyHome, valve = key.Parent, twelve.Rooms.HydroInside.Valve
	local phone = office.Props.Phone
	-- The pipes beside the valve have a test of their own.
	local Pipes = require(script.Parent.Services.PipeService)
	local function mend(p) use(p, twelve.Rooms.HydroInside.PipePanel) local board, answer = Pipes.getBoard() for _, piece in answer do local cell = board[piece.index] while not PipeRules.isRight(cell, piece.turn) do local was = cell.turn remote:FireClient(p, "turnPipe", piece.index) waitFor(function() return cell.turn ~= was end, 2) if cell.turn == was then return end end end waitFor(Pipes.isSolved, 4) task.wait(4) end
	local Scares = require(script.Parent.Services.ScareService)
	local function at(p, x, y, z) p.Character:PivotTo(CFrame.new(x, y, z)) task.wait(0.8) end
	local function all(text) return waitFor(function() for _, p in list do if not heard(p, text) then return false end end return true end, 5) end
	local function isOpen() return hotel.Lift.ToFloor12:HasTag("Interactable") and hotel.LiftFloor12.ToFloor12:HasTag("Interactable") end
	local function start()
		for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
		waitFor(function() return Real.checkStart(a) == nil end, 20)
		remote:FireClient(a, "send", "StartRun")
		waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 40)
		task.wait(2)
	end
	Scares.setPaused(true)
	check("floor 12 is closed at first", not isOpen() and not phone:HasTag("Interactable") and not key:HasTag("Interactable"))
	at(a, -8.4, -16.9, 992.5) use(a, office.MonitorDesk)
	at(b, 20.5, 3.1, 982) use(b, store.StoreroomKey)
	at(b, 37, 3.1, 982) use(b, store.Door)
	at(b, 50.6, 3.1, 980) use(b, store.SpareFuse)
	at(c, -1, 63.1, 1007) use(c, seven.FuseBox)
	check("after the fuse, everyone is sent back to the monitors", all("check it on the monitors") and office.MonitorDesk:HasTag("Interactable"))
	check("floor 12 is still closed", not isOpen())
	use(a, office.MonitorDesk)
	check("the watcher sees that all is well", heard(a, "Nothing up there") and not office.MonitorDesk:HasTag("Interactable"))
	check("then the phone rings, and everyone knows", waitFor(function() return phone:HasTag("Interactable") end, 40) and all("phone in the office is ringing"))
	at(a, 5, -16.9, 991.5) use(a, phone)
	check("she talks to whoever answers", waitFor(function() return heard(a, "The gentleman in 1207") and heard(a, "The guard before you lost the key") end, 12))
	check("people elsewhere do not hear her", not heard(b, "gentleman in 1207") and not heard(c, "gentleman in 1207"))
	check("but everyone gets the job, and the lift opens", waitFor(function() return heard(a, "find the key to room 1207") end, 12) and all("find the key to room 1207") and isOpen())

	at(b, 0, 123, 988.5) use(b, twelve.Doors.Room1207)
	check("room 1207 is locked", heard(b, "It's locked"))
	at(c, -57, 123, 988) use(c, valve)
	check("the valve will not turn before the key is seen", heard(c, "better not touch that") and not heard(a, "better not touch that") and not heard(a, "opened the drain valve"))
	at(b, 65.4, 123, 1036.9) use(b, key)
	check("the key cannot be taken from the water", key.Parent == keyHome)
	use(b, bath)
	check("the first try finds the key, and everyone is told", heard(b, "Too deep") and all("can see the key") and all("Find a way to empty it"))
	use(b, bath)
	check("the plug does not help, and everyone is told", heard(b, "drain valve must be shut") and all("won't drain"))
	at(c, -57, 123, 986) use(c, valve)
	check("the valve is stuck without water, and everyone is told", heard(c, "no water reaching it") and all("Fix the pipes") and not heard(a, "opened the drain valve"))
	mend(c)
	check("everyone hears that the water runs", Pipes.isSolved() and all("got the water running"))
	use(c, valve)
	check("the valve empties the bath for everyone", all("opened the drain valve"))
	check("it drains at once if somebody is waiting there", waitFor(function() return bath.Water.Size.Y < 1.2 end, 3), bath.Water.Size.Y)
	task.wait(5)
	local middle = bath.Water.Size.Y
	check("the water goes down slowly", middle < 1.15 and middle > 0.3 and not key:HasTag("Interactable"), middle)
	check("then the key can be reached", waitFor(function() return key:HasTag("Interactable") end, 20) and not bath:HasTag("Interactable"))
	use(b, key)
	check("everyone hears about the key", key.Parent == nil and all("found the key to room 1207"))
	at(c, 0, 123, 988.5) use(c, twelve.Doors.Room1207)
	-- The Observer at the window. B is looking the other way at first.
	local Window = require(script.Parent.Services.WindowScareService)
	local function see(p) feeds[p] = nil remote:FireClient(p, "window") waitFor(function() return feeds[p] end, 6) return feeds[p] or {} end
	local function eyes(p, x, y, z) remote:FireClient(p, "face", Vector3.new(x, y, z)) task.wait(0.3) end
	eyes(a, 40, 125, 1036) eyes(c, 40, 125, 1036) at(b, 64, 123, 1036) eyes(b, 60, 125, 1036)
	check("he comes to the window once the key is taken", waitFor(function() return see(b).him end, 8))
	task.wait(3)
	check("and waits to be seen", Window.isThere() and see(b).him and not see(b).roof)
	eyes(b, 71.6, 125.7, 1037)
	check("being seen sends him away", waitFor(function() return not Window.isThere() end, 5))
	check("everyone hears him on the roof", waitFor(function() return see(a).roof and see(b).roof and see(c).roof end, 5))
	task.wait(0.5)
	check("and he is gone from every screen", not see(a).him and not see(b).him and not see(c).him)
	-- Again, with B staring at the empty window.
	at(b, 64, 123, 1036) eyes(b, 71.6, 125.7, 1037)
	task.spawn(Window.visit)
	task.wait(3)
	check("he stays away while somebody watches the window", Window.isThere() and not see(b).him and not see(a).him)
	check("then he drops in on them", waitFor(function() return see(b).him end, 5))
	check("and leaves", waitFor(function() return not Window.isThere() and not see(b).him end, 6))
	check("a teammate can open room 1207 with it", waitFor(function() return twelve.Doors.Room1207:GetAttribute("Prompt") == "Close" end, 4))

	remote:FireClient(a, "send", "CancelRun")
	check("everything is put back afterwards", waitFor(function() return key.Parent == keyHome and not key:HasTag("Interactable") and bath:HasTag("Interactable") and bath.Water.Size.Y > 1.2 and bath.Water.Transparency < 1 and not isOpen() and twelve.Doors.Room1207:GetAttribute("Prompt") == "Open" end, 20))

	-- Again, with the valve turned before the plug is pulled.
	waitFor(function() for _, p in list do if p.Character then return false end end return true end, 20)
	task.wait(3)
	start()
	for _, p in list do table.clear(said[p]) end
	at(c, -57, 123, 988) use(c, valve)
	check("a new shift forgets the key", heard(c, "better not touch that"))
	at(b, 65.4, 123, 1036.9) use(b, bath)
	check("a new shift breaks the pipes again", not Pipes.isSolved())
	at(c, -57, 123, 986) mend(c)
	use(c, valve)
	check("turned before the plug, everyone is told to pull it", all("Now pull the plug"))
	task.wait(3)
	check("the bath stays full with the plug in", bath.Water.Size.Y > 1.2)
	use(b, bath)
	check("and drains once it is out", waitFor(function() return bath.Water.Size.Y < 1 end, 8) and not heard(b, "drain valve must be shut"))
	remote:FireClient(a, "send", "CancelRun")
	check("a bath cut off halfway is full again", waitFor(function() return bath.Water.Size.Y > 1.2 end, 15) and (function() task.wait(2) return bath.Water.Size.Y > 1.2 end)())
	task.wait(2)
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 12), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
