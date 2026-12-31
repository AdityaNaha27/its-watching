-- Multiplayer test for the tiny lights over papers and items. Start with "BeaconTest" and 3 players.
-- Uses TestTeam and BeaconTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "BeaconTest" then return end
local R = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
require(R.Shared.LobbyConfig).Travel.RideSeconds = 0.5
local Real = require(script.Parent.Services.SessionService)
local Session = require(script.Parent.TestTeam)
local remote = Instance.new("RemoteEvent") remote.Name = "BeaconTestRemote" remote.Parent = R
local results, fails, hello, feed = {}, 0, 0, {}
remote.OnServerEvent:Connect(function(p, kind, a) if kind == "hello" then hello += 1 else feed[p] = a end end)
local function waitFor(f, t) local e = os.clock() + (t or 15) while not f() and os.clock() < e do task.wait(0.05) end return f() end
local function check(name, ok, detail) if not ok then fails += 1 end table.insert(results, `{if ok then "PASS" else "FAIL"} {name}{if ok then "" else " -> " .. tostring(detail)}`) end
local function placed(p) return p.Character ~= nil and p.Character:GetAttribute("Placed") == true end
local function use(p, object) remote:FireClient(p, "use", object) task.wait(1.4) end
local function lit(p) feed[p] = nil remote:FireClient(p, "lit") waitFor(function() return feed[p] end, 5) return feed[p] or {} end
local function at(p, x, y, z) p.Character:PivotTo(CFrame.new(x, y, z)) task.wait(1.8) end
local function show(t) local o = {} for k, v in t do table.insert(o, k .. "=" .. v) end return table.concat(o, ", ") end
local ok, err = pcall(function()
	Session.gather(3)
	assert(waitFor(function() return #Session.getPlayers() == 3 and hello == 3 end, 60), "players did not join")
	local list = Session.getPlayers()
	local a, b, c = list[1], list[2], list[3]
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(a) == nil end, 20)
	remote:FireClient(a, "send", "StartRun")
	assert(waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 40), "no bodies")
	task.wait(3)
	local hotel = workspace.Hotel
	require(script.Parent.Services.ScareService).setPaused(true)
	local NOTE, KEY = "GroundFloor.Reception.PaperComplaint", "GroundFloor.Storeroom.StoreroomKey"
	at(a, 18.6, 3.1, 987) at(b, 18.6, 3.1, 990)
	check("white for a note, red for a key", lit(a)[NOTE] == "white" and lit(a)[KEY] == "red", show(lit(a)))
	check("not for someone far away", lit(c)[NOTE] == nil and lit(c)[KEY] == nil, show(lit(c)))
	use(a, hotel.GroundFloor.Reception.PaperComplaint)
	check("reading puts it out for the reader only", lit(a)[NOTE] == nil and lit(b)[NOTE] == "white", show(lit(a)))
	use(b, hotel.GroundFloor.Storeroom.StoreroomKey)
	check("taking the key puts it out for everyone", lit(a)[KEY] == nil and lit(b)[KEY] == nil)
	at(b, 65.4, 123, 1036.9)
	check("the key under the water has none", next(lit(b)) == nil, show(lit(b)))
	CollectionService:AddTag(hotel.Floor12.Rooms.Room1204Inside.Key1207, "Interactable") task.wait(1)
	check("until it can be reached", lit(b)["Floor12.Rooms.Room1204Inside.Key1207"] == "red", show(lit(b)))
	-- Every hiding place on floor 13, one after another.
	require(script.Parent.Services.WallPhoneService).openGate()
	local Hidden = require(script.Parent.Services.HiddenApplianceService)
	local tried, early, late, wrong, faint = 0, "", "", "", ""
	local last
	for _, place in Hidden.getPlaces() do
		if place.appliance.Parent then
			tried += 1
			local name = place.appliance:GetFullName():gsub("^Workspace%.Hotel%.", "")
			local q = place.appliance:GetPivot().Position
			c.Character.HumanoidRootPart.Anchored = true
			at(c, q.X + 2, q.Y + 2.5, q.Z + 2)
			if place.cover then
				if lit(c)[name] then early ..= name .. " " end
				local cover = place.cover:GetFullName():gsub("^Workspace%.Hotel%.", "")
				if lit(c)[cover] ~= "red" then faint ..= cover .. " " end
				use(c, place.cover) task.wait(2.5)
			end
			if place.cover and not place.appliance:HasTag("Interactable") then wrong ..= name .. " "
			elseif lit(c)[name] ~= "red" then late ..= name .. " " end
			if place.appliance:HasTag("Interactable") then last = place end
		end
	end
	check("batteries were found to try", tried >= 4, tried)
	check("no light before the place is open", early == "", early)
	check("a red one once it is", late == "", late)
	check("a faint one over the shut place", faint == "", faint)
	local empty = 0 for _, place in Hidden.getPlaces() do if place.cover and not place.appliance.Parent then local q = place.cover:GetPivot().Position at(c, q.X + 2, q.Y + 2.5, q.Z + 2) task.wait(1) if lit(c)[place.cover:GetFullName():gsub("^Workspace%.Hotel%.", "")] then empty += 1 end end end
	check("none over an empty place", empty == 0, empty)
	table.insert(results, "     could not be opened from there: " .. wrong)
	if last then
		local name = last.appliance:GetFullName():gsub("^Workspace%.Hotel%.", "")
		local q = last.appliance:GetPivot().Position
		-- From whichever side it can be reached.
		for angle = 0, 330, 30 do
			if Hidden.isCarrying(c) then break end
			at(c, q.X + math.cos(math.rad(angle)) * 1.5, q.Y + 3, q.Z + math.sin(math.rad(angle)) * 1.5)
			use(c, last.appliance)
		end
		check("none while the battery is carried", Hidden.isCarrying(c) and lit(c)[name] == nil, `{Hidden.isCarrying(c)} {show(lit(c))}`)
		c.Character.Humanoid.Health = 0
		at(b, q.X + 2, q.Y + 2.5, q.Z + 2) b.Character.HumanoidRootPart.Anchored = true at(b, q.X + 2, q.Y + 2.5, q.Z + 2)
		check("and it is back when the battery is", waitFor(function() return lit(b)[name] == "red" end, 6), show(lit(b)))
	end
	remote:FireClient(a, "send", "CancelRun")
	waitFor(function() for _, p in list do if p.Character then return false end end return true end, 30) task.wait(4)
	check("none in the lobby", next(lit(a)) == nil and next(lit(b)) == nil, show(lit(a)))
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(a) == nil end, 20)
	remote:FireClient(a, "send", "StartRun")
	waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 40) task.wait(3)
	at(a, 18.6, 3.1, 987)
	check("all lit again on the next shift", lit(a)[NOTE] == "white" and lit(a)[KEY] == "red", show(lit(a)))
end)
if not ok then check("test ran to the end", false, err) end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
