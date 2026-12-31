-- What gets easier for one or two people, and the help for a team that finds no
-- battery. Start with "EaseTest" and 1 player, and again with 2.
if game:GetService("StudioTestService"):GetTestArgs() ~= "EaseTest" then return end
local RS = game:GetService("ReplicatedStorage")
local remote = Instance.new("RemoteEvent") remote.Name = "SessionTestRemote" remote.Parent = RS
local results, failed, said = {}, 0, {}
local function check(name, ok, info) if not ok then failed += 1 end table.insert(results, `{if ok then "ok  " else "FAIL"} {name}{if info ~= nil then " [" .. tostring(info) .. "]" else ""}`) end
local function waitFor(f, s) local e = os.clock() + s repeat if f() then return true end task.wait(0.05) until os.clock() > e return false end
remote.OnServerEvent:Connect(function(p, kind, value) if kind == "said" then said[p] = said[p] or {} table.insert(said[p], value) end end)
local function heard(p, text) for _, line in said[p] or {} do if tostring(line):find(text, 1, true) then return true end end return false end
local Services = script.Parent.Services
local Test = require(script.Parent.TestTeam)
local Config = require(RS.Shared.ScareConfig)
local Hiding = require(RS.Shared.HotelConfig).HiddenAppliances
local function run()
	local Real = require(Services.SessionService)
	local Gen, Hidden, Lives, Scares, Woman = require(Services.GeneratorService), require(Services.HiddenApplianceService), require(Services.LivesService), require(Services.ScareService), require(Services.WomanService)
	-- As many as were asked for: nobody new for a while.
	local size, since = 0, os.clock()
	while size == 0 or os.clock() - since < 12 do
		local now = #game:GetService("Players"):GetPlayers()
		if now ~= size then size, since = now, os.clock() end
		task.wait(0.2)
	end
	Test.gather(size)
	local list = Test.getPlayers()
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(list[1]) == nil end, 20)
	remote:FireClient(list[1], "send", "StartRun")
	local function placed(p) return p.Character and p.Character:GetAttribute("Placed") end
	waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 45)
	task.wait(12)
	Scares.setPaused(true)
	require(Services.WallPhoneService).openGate()
	Lives.begin()
	local a = list[1]
	local rack = workspace.Hotel.Floor13.BatteryRack
	local event = RS.WomanEvent
	local function at(p, x, z) p.Character:PivotTo(CFrame.new(x, 183, z)) end
	local few = Config.Woman.ForFew[size]
	check("counts who is there", Woman.getTeamSize() == size, Woman.getTeamSize())
	for name, value in few do check(`her {name}`, Woman.getSetting(name) == value) end
	check("the rest is as for a team", Woman.getSetting("SeesDark") == Config.Woman.SeesDark)

	-- The generator.
	for _, p in list do at(p, 0, 951) end
	task.spawn(Gen.showTheWay) task.wait(1)
	local already = if size == 1 then 1 else 0
	check("what is in the rack at first", Gen.getFitted() == already and rack:GetAttribute("Fitted") == already and rack.Battery1.Transparency == 1 - already, Gen.getFitted())
	check("it still shows the way", rack:GetAttribute("Glows") == true)
	at(a, -66.5, 1128)
	check("what it says when found", waitFor(function() return heard(a, if size == 1 then "1 battery already and needs 3 more" else "It needs 4 batteries") end, 5))

	-- How fast she is. Batteries in the rack count for less.
	Gen.fit()
	local function fastest(mode, seconds)
		local top = 0
		waitFor(function() local s = Woman.getState() if s.mode == mode then top = math.max(top, s.speed) end return false end, seconds)
		return top
	end
	at(a, 0, 1034) task.wait(0.3)
	Woman.appearAt(Vector3.new(-39, 180, 1100))
	Woman.makeNoise(Vector3.new(39, 183, 1066), 400)
	local walks = fastest("Walk", 5)
	local gain = Gen.getFitted() * few.BatteryGain
	local most = few.SearchSpeed + gain * Config.Woman.PerBattery.Search
	check("how fast she searches", math.abs(walks - most) < 0.15, `{walks} of {most}`)
	Woman.hide()
	at(a, -66.5, 1110) task.wait(0.5)
	Woman.appearAt(Vector3.new(-66.5, 180, 1040)) Woman.notice(a)
	check("she freezes for longer", waitFor(function() return Woman.getState().mode == "Spot" end, 4) and event:GetAttribute("SpotSeconds") >= few.SpotSeconds - 0.2, event:GetAttribute("SpotSeconds"))
	local runs = fastest("Chase", 6)
	most = few.ChaseSpeed + gain * Config.Woman.PerBattery.Chase
	check("how fast she runs", math.abs(runs - most) < 0.15, `{runs} of {most}`)
	Woman.hide()
	waitFor(function() return placed(a) and not a.Character:GetAttribute("Caught") end, 8) task.wait(2)

	-- She loses someone, and rests.
	at(a, -66.5, 1110) task.wait(0.3)
	Woman.appearAt(Vector3.new(-66.5, 180, 1040)) Woman.notice(a)
	waitFor(function() return Woman.getState().mode == "Chase" end, 5) task.wait(0.5)
	at(a, 0, 951)
	local rested = waitFor(function() return Woman.getState().mode == "Rock" end, 60)
	local since = os.clock()
	waitFor(function() return Woman.getState().mode ~= "Rock" end, 20)
	check("she rests after losing someone", rested and os.clock() - since > few.CalmSeconds.Min - 0.5, os.clock() - since)
	Woman.hide()

	-- Nobody finds anything for a long time.
	Hiding.HelpAfter, Hiding.HelpAfterAlone, Hiding.HelpSeconds = if size == 1 then 60 else 3, if size == 1 then 3 else 60, 4
	Hidden.setHelping(true)
	local function getShown() local n, which = 0, nil for _, place in Hidden.getPlaces() do if place.appliance:GetAttribute("Shows") then n += 1 which = place end end return n, which end
	check("not at once", getShown() == 0)
	check("then one shows", waitFor(function() return getShown() == 1 end, 7))
	local _, shown = getShown()
	local best, nearest = nil, math.huge
	for _, place in Hidden.getPlaces() do if place.appliance.Parent then for _, p in list do local d = (p.Character:GetPivot().Position - place.appliance:GetPivot().Position).Magnitude if d < nearest then best, nearest = place, d end end end end
	check("the nearest one", shown == best, shown and shown.model.Name)
	check("everyone is told", waitFor(function() return heard(a, "Look for the red glow") end, 12))
	check("not for ever", waitFor(function() return getShown() == 0 end, 6))

	-- Fewer people alive.
	if size == 2 then
		for _ = 1, 3 do Lives.loseLife(list[2]) end
		check("easier once only one is left", waitFor(function() return Woman.getTeamSize() == 1 end, 2) and Woman.getSetting("ChaseSpeed") == Config.Woman.ForFew[1].ChaseSpeed)
		check("but no battery for it", Gen.getFitted() == 1)
	end
	while not Lives.isOut(a) do Lives.loseLife(a) end
	check("nobody left", waitFor(function() return Lives.isNobodyLeft() end, 3))
	task.wait(7) remote:FireClient(a, "sendLives", "Again")
	check("another try starts the same way", waitFor(function() return Woman.getTeamSize() == size and Gen.getFitted() == already end, 6), Gen.getFitted())
	task.wait(5)
	check("and stays so", Woman.getTeamSize() == size and Gen.getFitted() == already)
	waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 12)
	for _ = already + 1, 4 do Gen.fit() end
	check("four are enough", Gen.getFitted() == 4)
	remote:FireClient(a, "send", "CancelRun")
	check("all put back", waitFor(function() return Gen.getFitted() == 0 end, 20))
end
task.spawn(function()
	local ok, problem = pcall(run)
	if not ok then check("finished: " .. tostring(problem), false) end
	table.insert(results, `{#results} checks, {failed} failed`)
	game:GetService("StudioTestService"):EndTest(table.concat(results, "\n"))
end)
