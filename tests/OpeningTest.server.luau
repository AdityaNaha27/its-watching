-- Multiplayer test for the opening. Start with "OpeningTest" and 3 players.
-- Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "OpeningTest" then
	return
end
local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage.Shared.LobbyConfig).Travel.RideSeconds = 0.5
local Config = require(ReplicatedStorage.Shared.OpeningConfig)
local Real = require(script.Parent.Services.SessionService)
local Session = require(script.Parent.TestTeam)
require(script.Parent.Services.OpeningService).setSkipped(false)
local remote = Instance.new("RemoteEvent")
remote.Name = "SessionTestRemote"
remote.Parent = ReplicatedStorage

local results, fails, helloed, seen = {}, 0, 0, {}
remote.OnServerEvent:Connect(function(p, kind, a)
	if kind == "hello" then helloed += 1 elseif kind == "window" then seen[p] = a end
end)
local function waitFor(f, t) local e = os.clock() + (t or 15) while not f() and os.clock() < e do task.wait(0.05) end return f() end
local function describe(value) return game:GetService("HttpService"):JSONEncode(value) end
local function check(name, ok, detail)
	if not ok then fails += 1 end
	table.insert(results, `{if ok then "PASS" else "FAIL"} {name}{if ok then "" else " -> " .. tostring(detail)}`)
end
local function placed(p) return p.Character ~= nil and p.Character:GetAttribute("Placed") == true end

local ok, err = pcall(function()
	Session.gather(3)
	assert(waitFor(function() return #Session.getPlayers() == 3 and helloed == 3 end, 60), "players did not join")
	local list = Session.getPlayers()
	local a, c = list[1], list[3]
	local lift = workspace.Hotel.Lift
	local function isOpen() return math.abs(lift.DoorLeft.Position.X - lift.DoorRight.Position.X) > 5 end
	-- What everyone sees at the same moment.
	local function look()
		table.clear(seen)
		for _, p in list do remote:FireClient(p, "opening") end
		waitFor(function() for _, p in list do if not seen[p] then return false end end return true end, 6)
		local out = {}
		for i, p in list do out[i] = seen[p] or {} end
		return out
	end
	local function all(views, f) for _, v in views do if not f(v) then return false end end return #views == 3 end
	local function begin()
		for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
		waitFor(function() return Real.checkStart(a) == nil end, 20)
		remote:FireClient(a, "send", "StartRun")
		return waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 40)
	end

	assert(begin(), "no bodies")
	local views
	check("starts for the whole team", waitFor(function() views = look() return all(views, function(v) return v.on end) end, 25), describe(views))
	local started = os.clock()
	task.wait(1)
	views = look()
	local least, most = math.huge, -math.huge
	for _, v in views do least, most = math.min(least, v.music or 0), math.max(most, v.music or 0) end
	check("music plays for everyone, together", least > 0 and most - least < 0.6, describe(views))
	check("nothing else is on the screen", all(views, function(v) return v.others <= 3 end), describe(views))
	check("doors are shut", not isOpen())
	task.wait(5)
	views = look()
	check("everyone is in the corridor of that night", all(views, function(v) return v.corridor and v.held end), describe(views))
	c.Character.Humanoid.Health = 0
	waitFor(function() return os.clock() - started > Config.News + 1 end, 30)
	views = look()
	check("everyone sees the news, also someone who fell", all(views, function(v) return v.on and v.news end), describe(views))
	waitFor(function() return os.clock() - started > Config.Welcome + 1 end, 30)
	views = look()
	check("everyone is welcomed, doors still shut", all(views, function(v) return v.title end) and not isOpen(), describe(views))
	check("doors open when it is over", waitFor(isOpen, 12))
	check("lasts as long as planned", math.abs(os.clock() - started - Config.Seconds) < 4, os.clock() - started)
	task.wait(1.5)
	views = look()
	check("everyone has their own view again", all(views, function(v) return not v.on and not v.held and math.abs(v.view - 70) < 0.1 and v.others > 3 end), describe(views))
	check("the corridor is gone, the bulb is back", all(views, function(v) return not v.corridor and v.bulb > 1 and v.music < 0 end), describe(views))

	remote:FireClient(a, "send", "CancelRun")
	waitFor(function() for _, p in list do if p.Character then return false end end return true end, 20)
	task.wait(3)
	check("a second shift starts", begin())
	check("it plays again", waitFor(function() views = look() return all(views, function(v) return v.on end) end, 25), describe(views))
	task.wait(7)
	remote:FireClient(a, "send", "CancelRun")
	check("ending the shift stops it for everyone", waitFor(function() views = look() return all(views, function(v) return not v.on and v.music < 0 and not v.corridor end) end, 10), describe(views))
	task.wait(3)
	views = look()
	check("the lobby is back as it was", all(views, function(v) return v.others > 0 and v.held end) and not isOpen(), describe(views))
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 20), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
