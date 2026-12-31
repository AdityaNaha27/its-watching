-- Batteries, the generator, the lights, and what it does to her. Three players.
if game:GetService("StudioTestService"):GetTestArgs() ~= "GeneratorTest" then return end
local RS = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local remote = Instance.new("RemoteEvent") remote.Name = "SessionTestRemote" remote.Parent = RS
local results, failed, said = {}, 0, {}
local function check(name, ok, info) if not ok then failed += 1 end table.insert(results, `{if ok then "ok  " else "FAIL"} {name}{if info ~= nil then " [" .. tostring(info) .. "]" else ""}`) end
local function waitFor(f, s) local e = os.clock() + s repeat if f() then return true end task.wait(0.1) until os.clock() > e return false end
local feeds = {}
remote.OnServerEvent:Connect(function(p, kind, value) if kind == "said" then said[p] = said[p] or {} table.insert(said[p], value) elseif kind == "journal" or kind == "window" then feeds[p] = value end end)
local function heard(p, text) for _, line in said[p] or {} do if tostring(line):find(text, 1, true) then return true end end return false end
local Services = script.Parent.Services
local Test = require(script.Parent.TestTeam)
local Config = require(RS.Shared.ScareConfig)
local function run()
	local Real = require(Services.SessionService)
	local Gen, Hidden, Lives, Scares, Woman, Lift = require(Services.GeneratorService), require(Services.HiddenApplianceService), require(Services.LivesService), require(Services.ScareService), require(Services.WomanService), require(Services.LiftService)
	Test.gather(3)
	local list = Test.getPlayers()
	local a, b, c = list[1], list[2], list[3]
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(a) == nil end, 20)
	remote:FireClient(a, "send", "StartRun")
	local function placed(p) return p.Character and p.Character:GetAttribute("Placed") end
	waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 45)
	-- The first job is given a little after the doors open.
	task.wait(12)
	Scares.setPaused(true)
	require(Services.WallPhoneService).openGate()
	Lives.begin()
	local floor = workspace.Hotel.Floor13
	local rack = floor.BatteryRack
	local function at(p, x, z) p.Character:PivotTo(CFrame.new(x, 183, z)) end
	local function use(p, o) remote:FireClient(p, "use", o) task.wait(0.6) end
	local function carries(p) return p.Character and p.Character:GetAttribute("Carrying") == true and Hidden.isCarrying(p) end
	local function lit() local n = 0 for _, l in CollectionService:GetTagged("PowerLight") do if l:FindFirstChild("PowerLight") then n += 1 end end return n end
	local function job(p) feeds[p] = nil remote:FireClient(p, "journal") waitFor(function() return feeds[p] end, 4) return feeds[p] and feeds[p].state.job or "" end

	check("dark and still at first", Gen.getFitted() == 0 and lit() == 0 and rack:GetAttribute("Fitted") == 0 and rack.Battery1.Transparency == 1)
	at(a, -66.5, 1128) at(b, 0, 951) at(c, 1.5, 951) task.wait(0.8)
	use(a, rack)
	check("whoever finds it tells everyone", heard(b, "found the generator. It needs 4 batteries") and heard(c, "found the generator"))
	check("and the journal says what to do", job(b):find("0 of 4 are in", 1, true) ~= nil, job(b))
	use(a, rack) check("empty hands do nothing", Gen.getFitted() == 0 and heard(a, "It needs 4 more"))

	-- Takes a real one out of its hiding place.
	local function find(p)
		for _, place in Hidden.getPlaces() do
			if place.appliance.Parent and place.model.Name ~= "UnderBed" and place.model.Name ~= "Wardrobe" then
				local function beside(object, isDone)
					local point = object:GetPivot().Position
					for angle = 0, 330, 30 do
						for _, away in { 2.6, 3.8 } do
							at(p, point.X + math.cos(math.rad(angle)) * away, point.Z + math.sin(math.rad(angle)) * away) task.wait(0.3)
							use(p, object)
							if isDone() then return true end
						end
					end
					return false
				end
				if place.cover and place.cover:HasTag("Interactable") then beside(place.cover, function() return not place.cover:HasTag("Interactable") end) task.wait(1.4) end
				if beside(place.appliance, function() return carries(p) end) then return place end
			end
		end
		return nil
	end
	local first = find(a)
	check("a battery can be carried", first ~= nil and carries(a) and not first.appliance.Parent)
	check("everyone is told", heard(b, "has a battery. It goes to the generator"))
	-- A second one.
	local other for _, place in Hidden.getPlaces() do if place.appliance.Parent and not place.cover and place.model.Name ~= "UnderBed" then other = place end end
	local before = Hidden.getFound()
	if not other then for _, place in Hidden.getPlaces() do if place.appliance.Parent and place.model.Name ~= "Wardrobe" and place.model.Name ~= "UnderBed" and place.model.Name ~= "Oven" then other = place end end CollectionService:AddTag(other.appliance, "Interactable") if other.cover then other.cover:PivotTo(other.closed * other.cover:GetAttribute("Opened")) for _, d in other.cover:GetDescendants() do if d:IsA("BasePart") then d.CanQuery, d.CanCollide = false, false end end end end
	local q = other.appliance:GetPivot().Position
	for _, away in { 2.6, 3.8 } do for angle = 0, 330, 30 do if heard(a, "all you can carry") then break end at(a, q.X + math.cos(math.rad(angle)) * away, q.Z + math.sin(math.rad(angle)) * away) task.wait(0.3) use(a, other.appliance) end end
	check("one is all anyone can carry", Hidden.getFound() == before and heard(a, "all you can carry"), `{before} {Hidden.getFound()} {other.model:GetFullName()} {q} said {table.concat(said[a] or {}, " / "):sub(-200)}`)

	-- Caught.
	at(a, 0, 1060) task.wait(0.5)
	Woman.appearAt(Vector3.new(0, 180, 1069)) Woman.notice(a)
	check("caught loses it", waitFor(function() return Lives.getLives(a) == 2 end, 12) and not carries(a) and Hidden.getFound() == 0)
	Woman.hide()
	check("it is back where it was", first.appliance.Parent == first.model and first.appliance:HasTag("Interactable"))
	check("and everyone knows where", waitFor(function() return heard(c, "lost the battery. It is back in the old") end, 3))
	-- Falling.
	task.wait(9)
	local second = find(b)
	check("someone else can take it", second ~= nil and carries(b))
	local old = b.Character
	b.Character.Humanoid.Health = 0
	check("falling loses it too", waitFor(function() return Hidden.getFound() == 0 end, 3) and second.appliance.Parent == second.model)
	waitFor(function() return b.Character ~= old and placed(b) end, 20) task.wait(0.5)

	-- Plugging in.
	local third = find(b)
	check("carried once more", third ~= nil and carries(b))
	at(b, -66.5, 1128) at(a, 0, 951) task.wait(0.8)
	Woman.appearAt(Vector3.new(-96, 180, 1060)) task.wait(0.2)
	use(b, rack)
	check("it goes into the rack", Gen.getFitted() == 1 and not carries(b) and rack.Battery1.Transparency == 0 and rack.Battery2.Transparency == 1 and rack.Lamp1.Material == Enum.Material.Neon)
	check("everyone is told how many", heard(a, "plugged in a battery (1/4)"))
	check("she comes to look", waitFor(function() local s = Woman.getState() return s.mode == "Listen" or s.mode == "Walk" and (s.at - rack:GetPivot().Position).Magnitude < 60 or s.mode == "Spot" or s.mode == "Chase" end, 14), Woman.getState().mode)
	at(b, 0, 953) Woman.hide()
	check("some lights come back, not all", waitFor(function() return lit() == 6 end, 10), lit())
	check("the same battery cannot be used twice", not Hidden.use(b))

	Gen.fit() Gen.fit()
	check("three in", Gen.getFitted() == 3 and rack:GetAttribute("Fitted") == 3)
	-- Faster now.
	at(c, 0, 1034) task.wait(0.3)
	Woman.appearAt(Vector3.new(-39, 180, 1100))
	Woman.makeNoise(Vector3.new(39, 183, 1066), 400)
	local top = 0 waitFor(function() top = math.max(top, Woman.getState().speed) return false end, 6)
	local limit = Config.Woman.SearchSpeed + 3 * Config.Woman.PerBattery.Search
	check("she searches faster, but no faster than she should", top > Config.Woman.SearchSpeed + 0.5 and (top <= limit + 0.1 or Woman.getState().mode == "Chase"), top)
	at(c, 1.5, 951) Woman.hide()
	Gen.fit()
	check("four in", Gen.getFitted() == 4 and rack.Battery4.Transparency == 0)
	check("a fifth does nothing", (function() Gen.fit() return Gen.getFitted() == 4 end)())
	check("the journal sends them back", job(c):find("Run back to it", 1, true) ~= nil, job(c))
	check("every light is back", waitFor(function() return lit() == 32 end, 10), lit())
	at(a, -66.5, 1128) task.wait(0.8) use(a, rack) check("nothing more to do there", heard(a, "All four are in"))

	-- Everybody out, and again.
	at(a, 0, 951)
	for _, p in list do for _ = 1, 3 do Lives.loseLife(p) end end
	check("nobody left", waitFor(function() return Lives.isNobodyLeft() end, 3))
	task.wait(7) remote:FireClient(a, "sendLives", "Again")
	check("all of it is put back", waitFor(function() return Gen.getFitted() == 0 and lit() == 0 and Hidden.getFound() == 0 and rack:GetAttribute("Fitted") == 0 and rack.Battery1.Transparency == 1 end, 6))
	check("they still know where it is", waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 12) and job(a):find("0 of 4 are in", 1, true) ~= nil)
	local n = 0 for _, place in Hidden.getPlaces() do if place.appliance.Parent then n += 1 end end
	check("four batteries again", n == 4, n)

	-- Whoever carries one leaves.
	task.wait(1) Woman.hide()
	local fourth = find(c)
	check("carried again", fourth ~= nil and carries(c))
	remote:FireClient(c, "leave")
	check("leaving puts it back", waitFor(function() return Hidden.getFound() == 0 and fourth.appliance.Parent == fourth.model end, 10))
	Gen.fit() task.wait(1)
	remote:FireClient(a, "send", "CancelRun")
	check("dark again after the shift", waitFor(function() return Gen.getFitted() == 0 and lit() == 0 end, 20))
end
task.spawn(function()
	local ok, problem = pcall(run)
	if not ok then check("finished: " .. tostring(problem), false) end
	table.insert(results, `{#results} checks, {failed} failed`)
	game:GetService("StudioTestService"):EndTest(table.concat(results, "\n"))
end)
