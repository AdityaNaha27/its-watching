-- Multiplayer test for the Observer in room 1207. Start with "TowelRoomTest" and 3 players.
-- Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "TowelRoomTest" then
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

	local Numbers = require(ReplicatedStorage.Shared.ScareConfig).Room1207
	Numbers.StragglerSeconds, Numbers.ElsewhereSeconds = 5, 8
	local door = workspace.Hotel.Floor12.Doors.Room1207
	local Doors = require(script.Parent.Services.DoorService)
	local Towels = require(script.Parent.Services.TowelRoomService)
	local Scares = require(script.Parent.Services.ScareService)
	local function at(p, x, z) p.Character:PivotTo(CFrame.new(x, 123, z)) end
	local function see(p) feeds[p] = nil remote:FireClient(p, "towel") waitFor(function() return feeds[p] end, 6) return feeds[p] or {} end
	local function everyone(test, t) return waitFor(function() for _, p in list do if not test(see(p)) then return false end end return true end, t or 6) end
	local function reaches(stage, t) return waitFor(function() return Towels.getStage() == stage end, t) end
	local function where(p) return p.Character:GetPivot().Position end
	local function isShut() return math.abs(door.Leaf.Position.Z - 992.5) < 0.3 and door.Leaf.CanCollide end
	local function open() task.spawn(function() Doors.holdOpen(door) Doors.release(door) end) end
	local function start()
		for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
		waitFor(function() return Real.checkStart(a) == nil end, 20)
		remote:FireClient(a, "send", "StartRun")
		waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 40)
		task.wait(2)
		Scares.setPaused(true)
	end
	Scares.setPaused(true)
	check("nothing on screen before the room is open", everyone(function(s) return not s.shown end))
	for i, p in list do at(p, i * 2 - 4, 984) end
	open()
	check("everyone is told to inspect the opening", everyone(function(s) return s.shown and s.words == "Inspect the opening in the room" and s.count == "0/3 players" end), see(a).count)
	at(a, 4, 1016) task.wait(0.4)
	check("the path does not count as the opening", see(b).count == "0/3 players", see(b).count)
	at(a, 4, 1023.5)
	check("everyone sees one in the opening", everyone(function(s) return s.count == "1/3 players" end))
	at(b, 7, 1024)
	check("then two", everyone(function(s) return s.count == "2/3 players" end))
	check("he is still waiting", Towels.getStage() == "Waiting")
	at(c, 1, 1024)
	check("he comes once all three are in", reaches("Quiet", 2))
	at(b, 0, 995) task.wait(0.5) use(b, door) task.wait(1.2)
	check("nobody can shut the others in", not isShut() and door:GetAttribute("Prompt") == "Close")
	check("nobody sees him before he bursts out", not see(a).him)
	check("he bursts out", reaches("Burst", 6) and everyone(function(s) return s.him end, 2))
	check("the frantic music is called for", workspace.Hotel.Floor12:GetAttribute("Mood") == "Chase")
	check("the scream is heard by everyone", everyone(function(s) return s.scream end, 2))
	check("then he walks, and they are told to get out", reaches("Chase", 5) and waitFor(function() return see(a).words == "Get out of room 1207" end, 2))
	at(a, 0, 986) at(b, 2, 984)
	check("those who are out are no longer told to", waitFor(function() return not see(a).shown and not see(b).shown end, 3))
	check("the one who froze is lifted off the floor", waitFor(function() return where(c).Y > 125.5 end, 12), where(c).Y)
	check("their view is on his face, and nobody else's is", see(c).held and not see(a).held and not see(b).held)
	check("then they black out", waitFor(function() return see(c).dark end, 5))
	check("and wake in the corridor, unhurt", waitFor(function() return where(c).Z < 986 and where(c).Y > 121 end, 3) and c.Character.Humanoid.Health == 100, tostring(where(c)))
	check("the door is still open until they wake", not isShut())
	check("and the frantic music goes on", workspace.Hotel.Floor12:GetAttribute("Mood") == "Chase")
	check("then it slams", waitFor(isShut, 9))
	check("and the floor's own music comes back", waitFor(function() return workspace.Hotel.Floor12:GetAttribute("Mood") == nil end, 2))
	check("and he is gone", everyone(function(s) return not s.him end))
	check("they can see again, and look where they like", waitFor(function() local s = see(c) return not s.dark and not s.held end, 5) and not c.Character.HumanoidRootPart.Anchored)
	check("everyone is told to report to the receptionist", waitFor(function() for _, p in list do if not heard(p, "Report to the receptionist") then return false end end return true end, 8))
	use(a, door) task.wait(1.5)
	check("the room stays shut", isShut() and heard(a, "It's locked"))

	-- Again: one goes in, one hangs back on the path, one is on another floor.
	local function again()
		remote:FireClient(a, "send", "CancelRun")
		waitFor(function() for _, p in list do if p.Character then return false end end return true end, 20)
		task.wait(3)
		start()
	end
	again()
	check("the next shift starts with nothing on screen", everyone(function(s) return not s.shown and not s.him and not s.dark and s.torn == 0 end))
	at(a, 4, 1024) at(b, 0, 997) c.Character:PivotTo(CFrame.new(0, 63.1, 1000))
	open()
	check("those elsewhere are counted too", waitFor(function() return see(c).count == "1/3 players" end, 5), see(c).count)
	task.wait(4)
	check("he gives those elsewhere time", Towels.getStage() == "Waiting")
	check("but not for ever", reaches("Quiet", 8))
	at(a, 0, 986) at(b, 1, 985)
	check("he does not come for an empty room", reaches("Waiting", 6) and not see(a).him)
	at(a, 4, 1024) at(b, 4, 1012) c.Character:PivotTo(CFrame.new(0, 123, 984))
	task.wait(0.3) at(c, 0, 997)
	local begun = os.clock()
	check("a straggler cannot hold him up", reaches("Quiet", 8) and os.clock() - begun > 3, os.clock() - begun)
	check("he comes again", reaches("Chase", 10))
	check("somebody on the path is told to get out too", waitFor(function() return see(b).words == "Get out of room 1207" end, 2))
	at(a, 0, 986)
	-- B stands still on the path, and he has to walk there.
	local spot = nil
	task.wait(2)
	spot = ReplicatedStorage.TowelRoomEvent:GetAttribute("At").Position
	check("he walks, and does not fly", see(b).him and not see(b).dark, tostring(spot))
	check("he follows them down the path", waitFor(function() return where(b).Y > 125 end, 14))
	-- The shift ends while he is holding somebody.
	remote:FireClient(a, "send", "CancelRun")
	waitFor(function() for _, p in list do if p.Character then return false end end return true end, 20)
	check("ending the shift clears everything", everyone(function(s) return not s.shown and not s.him and not s.dark and s.torn == 0 and s.thrown == 0 end))
	task.wait(3)
	start()
	check("and the frantic music is over", workspace.Hotel.Floor12:GetAttribute("Mood") == nil)
	check("and the room is locked again", isShut() and Towels.getStage() == "Closed")
	for i, p in list do at(p, i * 2 - 4, 984) end
	open() task.wait(1.5)
	-- Everyone gets out by walking.
	for _, p in list do at(p, 4, 1023) end
	reaches("Chase", 12)
	local first = os.clock()
	for _, p in list do at(p, 0, 986) end
	check("when all are out it slams at once", waitFor(isShut, 3), os.clock() - first)
	check("and nobody blacked out", everyone(function(s) return not s.dark end))
	-- Two freeze side by side. He takes one, and the other can still run.
	again()
	for i, p in list do at(p, i * 2 - 4, 984) end
	open() task.wait(1.5)
	at(a, 3.2, 1023.5) at(b, 4.4, 1023.5) at(c, 7, 1024)
	reaches("Chase", 12)
	at(c, 0, 986)
	waitFor(function() return where(a).Y > 125.5 or where(b).Y > 125.5 end, 12)
	local held, other = a, b
	if where(b).Y > where(a).Y then held, other = b, a end
	check("he holds one at a time", where(held).Y > 125.5 and where(other).Y < 124, where(other).Y)
	at(other, -2, 986) task.wait(0.6)
	check("the other can get away meanwhile", where(other).Z < 990 and not see(other).dark)
	check("he stays until he has let go", see(c).him and not isShut())
	check("the first wakes in the corridor too", waitFor(function() return where(held).Z < 990 and not see(held).held end, 5))
	check("and then the door slams", waitFor(isShut, 10))
	remote:FireClient(a, "send", "CancelRun")
	task.wait(2)
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 12), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
