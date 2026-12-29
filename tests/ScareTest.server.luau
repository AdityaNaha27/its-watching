-- Multiplayer test for the scares. Start with "ScareTest" and 3 players.
-- Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "ScareTest" then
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
	if kind == "hello" then helloed += 1 elseif kind == "hands" then seen[p] = a elseif kind == "scare" then feeds[p] = a elseif kind == "said" then table.insert(said[p], a) end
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
	local Scares = require(script.Parent.Services.ScareService)
	local Settings = require(ReplicatedStorage.Shared.ScareConfig)
	-- Nothing by itself until the end of this test.
	Settings.Director.FirstAfter = NumberRange.new(9999, 9999)
	Settings.Director.QuietBetween = NumberRange.new(0, 0)
	Settings.Director.LookEvery = 0.5
	local function at(p, x, y, z, tx, tz) p.Character:PivotTo(CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(tx or x, y, tz or z + 5))) task.wait(0.7) end
	local function eyes(p, x, y, z) remote:FireClient(p, "face", Vector3.new(x, y, z)) task.wait(0.3) end
	local function look(p) feeds[p] = nil remote:FireClient(p, "scare") waitFor(function() return feeds[p] end, 6) return feeds[p] or { screens = {} } end
	local function over() return waitFor(function() return Scares.getActive() == nil end, 60) end
	waitFor(function() return math.abs(hotel.Lift.DoorLeft.Position.X - hotel.Lift.DoorRight.Position.X) > 5 end, 25)
	task.wait(1)

	Scares.setPaused(true)
	check("nothing on camera without a watcher", not Scares.trigger("FigureOnCamera") and not Scares.trigger("OfficeFromBehind"))
	check("no silence among friends", not Scares.trigger("Silence"))
	at(a, -8.4, -16.9, 992.5, -8.4, 988)
	task.wait(2)
	eyes(a, -8.4, -14, 988)
	check("no extra person when nobody is up there", not Scares.trigger("ExtraPerson"))
	at(b, 0, 63.1, 966, 0, 980)
	at(c, -10, 3.1, 986, 10, 986)
	check("extra person starts for the watcher", Scares.trigger("ExtraPerson"))
	check("one at a time", not Scares.trigger("Silence"))
	task.wait(1)
	check("the watcher sees two, not one", #(look(a).screens.Monitor2 or {}) == 2, #(look(a).screens.Monitor2 or {}))
	eyes(a, -8.4, -14, 1010) over()
	check("then only the real one again", #(look(a).screens.Monitor2 or {}) == 1)

	eyes(a, -8.4, -14, 1010)
	check("figure starts", Scares.trigger("FigureOnCamera"))
	task.wait(1.2)
	check("it is on the watcher's screen", table.find(look(a).screens.Monitor2 or {}, "Observer") ~= nil)
	eyes(a, -8.4, -14, 988) task.wait(1.8) eyes(a, -8.4, -14, 1010) over()
	check("it goes when they look away", table.find(look(a).screens.Monitor2 or {}, "Observer") == nil)

	check("the office from behind", Scares.trigger("OfficeFromBehind") and waitFor(function() return look(a).behind end, 8) and not look(c).behind)
	eyes(a, -8.4, -12, 988) task.wait(1.8) eyes(a, -8.4, -14, 1010) over()
	check("and the normal picture returns", not look(a).behind)
	check("looking away in time means no scream, and no laugh", not look(a).scream and not look(b).laugh and not look(c).laugh)

	check("the office from behind again", Scares.trigger("OfficeFromBehind") and waitFor(function() return look(a).behind end, 8))
	eyes(a, -8.4, -12, 988)
	check("staring brings the scream", waitFor(function() return look(a).scream end, 8))
	check("only the watcher is screamed at", not look(b).scream and not look(c).scream)
	check("everyone else hears the laugh", waitFor(function() return look(b).laugh and look(c).laugh end, 4))
	check("the watcher does not", not look(a).laugh)
	check("then the screens come back", over() and not look(a).scream and not look(a).behind and look(a).screens.Monitor2 ~= nil)
	eyes(a, -8.4, -14, 1010)

	eyes(c, 10, 4, 986)
	check("somebody across the street", Scares.trigger("AcrossStreet") and waitFor(function() return look(c).street end, 5))
	check("only for that player", not look(a).street and not look(b).street)
	eyes(c, -73, 3, 989.5) task.wait(1.8) eyes(c, 10, 4, 986) over()
	check("gone when they look away", not look(c).street)

	at(b, 0, 63.1, 958, 0, 1000)
	check("feet under a door ahead", Scares.trigger("FeetUnderDoor") and workspace:FindFirstChild("Feet") ~= nil)
	local feet = workspace:FindFirstChild("Feet")
	if feet then
		local spot = feet:GetChildren()[1].Position
		task.wait(1.5) at(b, 0, 63.1, spot.Z - 4)
	end
	check("they leave when someone comes close", over() and workspace:FindFirstChild("Feet") == nil)

	at(b, 0, 63.1, 985, 0, 950)
	check("a knock from a room behind them", Scares.trigger("KnockBack"))
	over()
	check("the baby is heard by everyone", Scares.trigger("Crying") and waitFor(function() return look(b).crying and look(c).crying end, 5))
	local leaf
	for _, door in hotel.Floor7.Doors:GetChildren() do if door:GetAttribute("Kind") == "Sealed" then leaf = door.Leaf at(b, 0, 63.1, leaf.Position.Z) if Scares.getActive() == nil then break end end end
	check("and stops when someone reaches the door", over() and not look(b).crying and not look(c).crying)

	local door = hotel.Floor7.Doors.Room704
	check("room 704 stays shut while someone is there", not Scares.trigger("OpenDoor") and door:GetAttribute("Prompt") == "Open")
	at(b, 24, 3.1, 942)
	check("and is open once they have gone", Scares.trigger("OpenDoor") and door:GetAttribute("Prompt") == "Close")
	over()

	local store = hotel.GroundFloor.Furniture.Store
	-- Its body: the one part that is solid, and has to be again once it is home.
	local body
	for _, part in store:GetChildren() do if part:IsA("BasePart") and part.CanCollide then body = part end end
	local home = body.Position
	check("the pram waits until it has been seen", not Scares.trigger("Pram"))
	at(b, 47, 3.1, 983) task.wait(1.2)
	check("and never moves in front of anyone", not Scares.trigger("Pram") and body.Position == home)
	at(b, 36.5, 3.1, 990)
	check("then it is in the corridor", Scares.trigger("Pram") and (body.Position - home).Magnitude > 20 and body.CanCollide == false, body.Position)
	over()
	check("silence for somebody alone", Scares.trigger("Silence"))
	over()

	remote:FireClient(a, "send", "CancelRun")
	check("everything is put back afterwards", waitFor(function() return body.Position == home and body.CanCollide and door:GetAttribute("Prompt") == "Open" and Scares.getActive() == nil end, 20))

	-- A second shift, where the director works by itself.
	Settings.Director.FirstAfter = NumberRange.new(0, 0)
	Settings.Director.PerShift = NumberRange.new(2, 2)
	waitFor(function() for _, p in list do if p.Character then return false end end return true end, 20)
	task.wait(3)
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(a) == nil end, 20)
	local count, before = 0, nil
	remote:FireClient(a, "send", "StartRun")
	waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 40)
	at(c, 0, 63.1, 958, 0, 1000) at(b, 24, 3.1, 942) at(a, 47, 3.1, 983)
	local latest = os.clock() + 60
	while os.clock() < latest do
		local now = Scares.getActive()
		if now and now ~= before then count += 1 end
		before = now
		task.wait(0.05)
	end
	check("left alone, it uses two scares and no more", count == 2, count)
	remote:FireClient(a, "send", "CancelRun")
	task.wait(3)

	-- A third shift with no cap on the total, to reach every limit.
	Settings.Director.PerShift = NumberRange.new(99, 99)
	Settings.Director.LookEvery = 0.2
	Settings.Crying.LongestSeconds = 1
	Settings.FeetUnderDoor.LongestSeconds = 1
	waitFor(function() for _, p in list do if p.Character then return false end end return true end, 20)
	task.wait(3)
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(a) == nil end, 20)
	remote:FireClient(a, "send", "StartRun")
	waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 40)
	at(c, 0, 63.1, 958, 0, 1000) at(b, 24, 3.1, 942) at(a, 47, 3.1, 983)
	local uses, byPlayer = Scares.getUses()
	local function breaths(p) return byPlayer.Silence and byPlayer.Silence[p.UserId] or 0 end
	waitFor(function() return (uses.Crying or 0) >= 3 and (uses.FeetUnderDoor or 0) >= 1 and breaths(a) + breaths(b) + breaths(c) >= 3 end, 90)
	-- Time enough to go over, if anything could.
	task.wait(20)
	check("the baby cries three times and no more", uses.Crying == 3, uses.Crying)
	check("feet under a door once and no more", uses.FeetUnderDoor == 1, uses.FeetUnderDoor)
	check("one breath for each player and no more", breaths(a) == 1 and breaths(b) == 1 and breaths(c) == 1, `{breaths(a)} {breaths(b)} {breaths(c)}`)
	for name, count in uses do
		if name ~= "Crying" and name ~= "Silence" then check(`{name} no more than once`, count <= 1, count) end
	end
	remote:FireClient(a, "send", "CancelRun")
	task.wait(3)
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 12), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
