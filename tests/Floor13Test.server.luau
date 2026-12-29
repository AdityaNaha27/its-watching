-- Multiplayer test for floor 13: crawl spaces and hidden batteries. Start with "Floor13Test" and 3 players.
-- Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "Floor13Test" then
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

	local Hidden = require(script.Parent.Services.HiddenApplianceService)
	local Numbers = Config.HiddenAppliances
	local floor = workspace.Hotel.Floor13
	local function at(p, x, z) p.Character:PivotTo(CFrame.new(-x, 183.1, z)) task.wait(0.4) end
	local function where(p) return p.Character:GetPivot().Position end
	-- Walks along map x or z for a while, and says how far they got.
	local function walk(p, crouched, dx, dz, seconds)
		remote:FireClient(p, "crawl", crouched, Vector3.new(-dx, 0, dz), seconds)
		task.wait(seconds + 1.2)
		return where(p)
	end
	for _, d in { { "corridor, south west", -12, 1030, -1, 0, -29 }, { "corridor, west", -154, 1064, 0, 1, 1081 }, { "into the playroom from the corridor", -64, 1099.6, 0, 1, 1109 }, { "drying room into the boiler room", 125, 1059, 0, 1, 1071 }, { "flat D into flat F", -122, 1146, 1, 0, -110 }, { "kitchen into flat B", -90, 1088, -1, 0, -100 }, { "flat C into flat E", -121, 1130, 1, 0, -111 }, { "flat F into the playroom", -88, 1150, 1, 0, -76 }, { "laundry under the stairs", 51, 1050, -1, 0, 39 }, { "laundry into the boiler room", 95, 1090, 1, 0, 105 }, { "generator room into the caretaker's", 79, 1118, 1, 0, 89 }, { "flat G into flat H", 95, 1217, 1, 0, 105 }, { "flat E into flat F", -106, 1133, 0, 1, 1143 }, { "into the jammed cage", 112, 1155.6, 0, 1, 1164 } } do
		local axis = if d[4] ~= 0 then function(v) return -v.X * d[4] end else function(v) return v.Z * d[5] end
		local goal = d[6] * (if d[4] ~= 0 then d[4] else d[5])
		at(a, d[2], d[3])
		local standing = axis(walk(a, false, d[4], d[5], 2.6))
		at(a, d[2], d[3])
		local crouching = axis(walk(a, true, d[4], d[5], 5.2))
		check(`{d[1]}: blocked standing, open crouching`, standing < goal and crouching > goal - 2, `{standing} {crouching} goal {goal}`)
	end

	local places = Hidden.getPlaces()
	local function used() local n = 0 for _, place in places do if place.appliance.Parent then n += 1 end end return n end
	check("sixteen places to search", #places == 16, #places)
	local zones = {}
	for _, place in places do if place.appliance.Parent then zones[place.zone] = (zones[place.zone] or 0) + 1 end end
	local most, kinds = 0, 0
	for _, n in zones do most, kinds = math.max(most, n), kinds + 1 end
	check("spread over four parts of the floor", kinds == 4 and most == Numbers.Count / 4, most)
	check("only some hold a battery", used() == Numbers.Count, used())
	local first = {}
	for _, place in places do first[place.model.Name] = place.appliance.Parent ~= nil end
	local empty, taken = 0, 0
	local function beside(p, object)
		local point = object:GetPivot().Position
		for angle = 0, 330, 30 do
			for _, away in { 2.6, 3.6, 4.6 } do
				local spot = point + Vector3.new(math.cos(math.rad(angle)) * away, 0, math.sin(math.rad(angle)) * away)
				p.Character:PivotTo(CFrame.new(spot.X, 183.1, spot.Z))
				task.wait(0.35)
				local before = Hidden.getFound()
				local was = object:HasTag("Interactable")
				remote:FireClient(p, "use", object)
				task.wait(0.35)
				if was and (not object:HasTag("Interactable") or not object.Parent or Hidden.getFound() > before) then
					return true
				end
			end
		end
		return false
	end
	for _, place in places do
		-- Only someone crouching sees under the bed.
		local isLow = place.model.Name == "UnderBed"
		if isLow then remote:FireClient(b, "crouch") task.wait(0.6) end
		local holds = place.appliance.Parent ~= nil
		if place.cover then
			check(`{place.model.Name}: cannot be taken before it is opened`, not place.appliance:HasTag("Interactable"))
			check(`{place.model.Name}: opens`, beside(b, place.cover))
			task.wait(Numbers.CoverSeconds + 0.4)
			check(`{place.model.Name}: the cover moved`, (place.cover:GetPivot().Position - place.closed.Position).Magnitude > 0.5)
		end
		if holds then
			check(`{place.model.Name}: gives a battery`, beside(b, place.appliance) and not place.appliance.Parent)
			-- Only one can be carried, so it is used up at once.
			check(`{place.model.Name}: is carried`, b.Character:GetAttribute("Carrying") == true and Hidden.use(b) and not Hidden.isCarrying(b))
			taken += 1
		else
			empty += 1
		end
		if isLow then remote:FireClient(b, "crouch") task.wait(0.4) end
	end
	check("all of them found", Hidden.getFound() == Numbers.Count and taken == Numbers.Count, Hidden.getFound())
	check("empty ones say so", heard(b, "Nothing but dust"))
	check("the whole team is told", heard(c, "has a battery"))
	remote:FireClient(a, "send", "CancelRun")
	check("hidden again afterwards", waitFor(function() return Hidden.getFound() == 0 and used() == Numbers.Count end, 20))
	local back = true
	for _, place in places do if place.cover and (place.cover:GetPivot().Position - place.closed.Position).Magnitude > 0.05 then back = false end end
	check("covers are back", back)
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 12), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
