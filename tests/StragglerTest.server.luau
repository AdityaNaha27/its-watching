-- Multiplayer test for hiding in one place too long. Start with "StragglerTest" and 1 or 3 players.
-- Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "StragglerTest" then
	return
end
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
require(ReplicatedStorage.Shared.LobbyConfig).Travel.RideSeconds = 0.5
local Config = require(ReplicatedStorage.Shared.ScareConfig).Woman
-- She comes only when the test says so.
Config.FirstAfter = 100000
Config.LeftAloneSeconds = 2
Config.WaitSeconds = NumberRange.new(3, 3)
Config.CalmSeconds = NumberRange.new(1, 1)
for _, few in Config.ForFew do few.CalmSeconds = NumberRange.new(1, 1) end
local Numbers = Config.Straggler
local real = { team = table.clone(Numbers.Team), alone = table.clone(Numbers.Alone) }
-- Shorter, so that it does not take all day.
Numbers.Team = { DriftAfter = 5, TakeAfter = 9 }
Numbers.Alone = { DriftAfter = 7, TakeAfter = 12 }
Numbers.ForgetAfter = 4
local Real = require(script.Parent.Services.SessionService)
local Session = require(script.Parent.TestTeam)
local remote = Instance.new("RemoteEvent")
remote.Name = "SessionTestRemote"
remote.Parent = ReplicatedStorage

local results, fails, helloed = {}, 0, 0
local seen = {}
remote.OnServerEvent:Connect(function(p, kind, a) if kind == "hello" then helloed += 1 elseif kind == "window" then seen[p] = a end end)
local function waitFor(f, t) local e = os.clock() + (t or 15) while not f() and os.clock() < e do task.wait(0.03) end return f() end
local function check(name, ok, detail)
	if not ok then fails += 1 end
	table.insert(results, `{if ok then "PASS" else "FAIL"} {name}{if ok then "" else " -> " .. tostring(detail)}`)
end
local function placed(p) return p.Character ~= nil and p.Character:GetAttribute("Placed") == true end
local FLAT = Vector3.new(1, 0, 1)
local function put(p, x, z) p.Character:PivotTo(CFrame.new(x, 183.1, z)) end
local function pos(p) return p.Character:GetPivot().Position end
local function stance(p, s) p.Character:SetAttribute("Stance", s) end
local function look(p) seen[p] = nil remote:FireClient(p, "woman") waitFor(function() return seen[p] end, 3) return seen[p] or {} end

local ok, err = pcall(function()
	local size, since = 0, os.clock()
	while size == 0 or os.clock() - since < 14 do
		local now = #game:GetService("Players"):GetPlayers()
		if now ~= size then size, since = now, os.clock() end
		task.wait(0.2)
	end
	Session.gather(size)
	assert(waitFor(function() return #Session.getPlayers() == size and helloed == size end, 60), "players did not join")
	local list = Session.getPlayers()
	local a, b, c = list[1], list[2], list[3]
	task.wait(4)
	local function all3() for _, p in list do if not placed(p) then return false end end return true end
	local why
	for _ = 1, 4 do
		for i, p in list do if i > 1 then why = `{p.Name} {Real.setReady(p, true)}` end end
		waitFor(function() return Real.checkStart(a) == nil end, 6)
		remote:FireClient(a, "send", "StartRun")
		if waitFor(all3, 15) then break end
	end
	assert(all3(), `no bodies: {Real.checkStart(a)} {why}`)
	task.wait(8)
	local Woman = require(script.Parent.Services.WomanService)
	local Hiding = require(script.Parent.Services.HidingService)
	local Lives = require(script.Parent.Services.LivesService)
	local Straggler = require(script.Parent.Services.StragglerService)
	local state = Woman.getState
	local caught = {}
	Woman.onCaught(function(p) caught[p] = (caught[p] or 0) + 1 end)
	Woman.getMap()
	Lives.begin()
	Woman.setTeamSize(size)
	local function mode() return state().mode end
	local function away() for i, p in list do put(p, i * 2 - 4, 960) end task.wait(0.3) end
	local all = {}
	for _, s in workspace.Hotel.Floor13.HidingSpots:GetChildren() do all[s.Name] = s end
	local function hide(p, name)
		p.Character:PivotTo(all[name]:GetAttribute("Outside"))
		task.wait(0.5)
		remote:FireClient(p, "use", all[name])
		return waitFor(function() return Hiding.getSpot(p) == all[name] end, 3)
	end
	local function near(name, off)
		local out = all[name]:GetAttribute("Outside").Position
		local best, least
		for _, x in { -1, 1 } do for _, z in { -1, 1 } do
			local at = Woman.getMap().getNearest(Vector3.new(out.X + x * off, 180, out.Z + z * off), 20)
			if at then best = best or at end
		end end
		return best
	end

	check("real times", real.team.DriftAfter == 90 and real.team.TakeAfter == 120 and real.alone.TakeAfter == 150)
	local cannot, short = {}, {}
	for name, s in all do
		local from, to = Woman.getPass(s)
		local front = s:GetAttribute("Outside").Position
		if not from then table.insert(cannot, name)
		elseif not Woman.getMap().findPath(Vector3.new(0, 180, 1040), from) then table.insert(cannot, name .. " no way") end
		if from and ((from - to) * FLAT).Magnitude < 6 then table.insert(short, `{name} {((from - to) * FLAT).Magnitude}`) end
	end
	check("she can walk past every hiding place", #cannot == 0, table.concat(cannot, ", "))
	check("and it looks like walking past", #short == 0, table.concat(short, ", "))

	if size > 1 then
		-- What a teammate sees of somebody in there.
		for _, name in { "HidingSpot6", "HidingSpot1" } do
			away()
			hide(a, name)
			task.wait(2.5)
			local out = all[name]:GetAttribute("Outside")
			b.Character:PivotTo(CFrame.lookAt(out.Position + Vector3.zAxis * 8, out.Position))
			task.wait(1)
			seen[b] = nil
			remote:FireClient(b, "packed", a, all[name])
			waitFor(function() return seen[b] end, 5)
			local now = seen[b] or {}
			check(`nobody sticks out of {name}`, now.wide and now.wide < -0.15 and now.high < 0, `{now.name} {now.wide}, top {now.high} {now.more}`)
			remote:FireClient(a, "use", all[name])
			waitFor(function() return Hiding.getSpot(a) == nil end, 5)
			task.wait(1)
		end
	end

	local limit = if size == 1 then 12 else 9
	away()
	Woman.appearAt(near("HidingSpot7", 30), Vector3.new(0, 0, 1))
	check("gets in", hide(a, "HidingSpot7"))
	since = os.clock()
	local early = false
	while os.clock() - since < limit - 0.6 do
		task.wait()
		if mode() == "Halt" or mode() == "Crane" or mode() == "Tear" then early = true end
	end
	check("nothing before the time is up", not early and not caught[a] and Hiding.isHidden(a))
	check("she wanders close by", ((state().at - all.HidingSpot7:GetPivot().Position) * FLAT).Magnitude < 60, state().at)
	check("stops dead beside them", waitFor(function() return mode() == "Halt" end, 25), mode())
	check("soon enough", os.clock() - since < limit + 22, os.clock() - since)
	local stood = state().at
	local spot = all.HidingSpot7
	check("right beside it", ((stood - spot:GetAttribute("Outside").Position) * FLAT).Magnitude < 4.5, stood)
	remote:FireClient(a, "use", spot)
	task.wait(1)
	check("the door will not open now", Hiding.isHidden(a) and mode() == "Halt", mode())
	check("her head turns", waitFor(function() return mode() == "Crane" end, 3))
	check("but not her feet", ((state().at - stood) * FLAT).Magnitude < 0.05)
	check("tears it open", waitFor(function() return mode() == "Tear" end, 5))
	check("they are out of it, and held", waitFor(function() return not Hiding.isHidden(a) and a.Character.HumanoidRootPart.Anchored end, 1))
	check("screams", waitFor(function() return mode() == "Catch" end, 4))
	check("holds them up, eyes level with hers", math.abs(a.Character.Head.Position.Y - 187.3) < 0.5 and a.Character:GetAttribute("Held") == true, a.Character.Head.Position.Y)
	check("wakes up by the lift", waitFor(function() return pos(a).Z < 960 and not a.Character.HumanoidRootPart.Anchored and not a.Character:GetAttribute("Caught") end, 5), pos(a))
	check("one life gone", waitFor(function() return caught[a] == 1 and Lives.getLives(a) == 2 end, 3), `{caught[a]} {Lives.getLives(a)}`)
	check("and lets go", a.Character:GetAttribute("Held") == nil)
	check("nobody else", size == 1 or (not caught[b] and not caught[c]))
	check("the door lies on the floor", math.abs(select(1, spot.Door:GetBoundingBox()).Position.Y - 180.2) < 0.5 and spot:GetAttribute("Broken") == true, select(1, spot.Door:GetBoundingBox()).Position)
	a.Character:PivotTo(spot:GetAttribute("Outside")) task.wait(0.5)
	remote:FireClient(a, "use", spot) task.wait(0.8)
	check("nobody can hide there any more", not Hiding.isHidden(a))
	local function read(p, object) seen[p] = nil remote:FireClient(p, "message", object) waitFor(function() return seen[p] end, 3) return seen[p] or {} end
	-- Brought here from far away, so the place has to load for them first.
	local late = 0
	local function try(p, object)
		p.Character:PivotTo(object:GetAttribute("Outside"))
		task.wait(0.5)
		local begun = os.clock()
		while os.clock() - begun < 8 do
			seen[p] = nil
			remote:FireClient(p, "has", object)
			waitFor(function() return seen[p] end, 3)
			if seen[p] and seen[p].has then break end
			late += 1
			task.wait(0.1)
		end
		task.wait(0.2)
		remote:FireClient(p, "use", object) task.wait(0.8)
		return read(p, object).text
	end
	local words = read(a, spot)
	-- A line that comes while the last one is fading must still be seen.
	local I = require(script.Parent.Services.InteractionService)
	task.wait(5) I.say(a, "first") task.wait(3.8) I.say(a, "second") task.wait(1.2)
	check("no line fades with the one before", read(a, spot).text == "second")
	check("and it says why", words.text == "This hiding spot has been destroyed" and words.prompt == "Hide inside", `{words.text} {words.prompt}`)
	away()

	-- Leaving in time.
	task.wait(3)
	hide(a, "HidingSpot9")
	check("the time counts", waitFor(function() return Straggler.getStayed(a) > 3 end, 6), Straggler.getStayed(a))
	local had = Straggler.getStayed(a)
	remote:FireClient(a, "use", all.HidingSpot9) task.wait(1.3)
	check("gets out", not Hiding.isHidden(a))
	check("straight back in does not start again", hide(a, "HidingSpot9") and Straggler.getStayed(a) >= had, `{had} {Straggler.getStayed(a)}`)
	task.wait(1.6)
	remote:FireClient(a, "use", all.HidingSpot9)
	check("gets out again", waitFor(function() return not Hiding.isHidden(a) end, 3))
	task.wait(0.5)
	away() task.wait(4.5)
	check("forgotten after a while", Straggler.getStayed(a) == 0, Straggler.getStayed(a))
	check("leaving in time is safe", caught[a] == 1)

	-- A crate.
	Woman.appearAt(near("HidingSpot6", 30), Vector3.new(0, 0, 1))
	hide(a, "HidingSpot6")
	check("a crate as well", waitFor(function() return mode() == "Tear" end, limit + 35), mode())
	check("caught again", waitFor(function() return caught[a] == 2 end, 5), caught[a])
	check("two doors gone", all.HidingSpot6:GetAttribute("Broken") == true)
	task.wait(3)
	-- Not while she is about, or she takes whoever stands there.
	Woman.hide()
	if b then
		local text = try(b, spot)
		check("to a teammate too", text == "This hiding spot has been destroyed" and not Hiding.isHidden(b), `{text} late {late}`)
		put(b, 0, 960)
	end
	local crate = try(a, all.HidingSpot6)
	check("the crate says so too", crate == "This hiding spot has been destroyed" and not Hiding.isHidden(a), `{crate} late {late}`)
	table.insert(results, `loaded late {late} times`)
	away()

	if size == 3 then
		-- Two of them. The one who came first goes first.
		task.wait(1)
		Woman.appearAt(Vector3.new(0, 180, 1050), Vector3.new(0, 0, 1))
		local isInB = hide(b, "HidingSpot1") task.wait(2) local isInC = hide(c, "HidingSpot5")
		check("both get in", isInB and isInC, `{isInB} {isInC}`)
		check("the longest first", waitFor(function() return caught[b] or caught[c] end, 50) and caught[b] == 1 and not caught[c], `{caught[b]} {caught[c]}`)
		check("then the other", waitFor(function() return caught[c] == 1 end, 80), `{mode()} at {state().at} here {state().isHere} stayed {Straggler.getStayed(c)} in {Hiding.getSpot(c)} c {pos(c)} placed {c.Character:GetAttribute("Placed")} lives {Lives.getLives(c)}`)
		task.wait(3)
		-- Chasing someone comes first.
		away()
		task.wait(1)
		hide(b, "HidingSpot10")
		waitFor(function() return Straggler.getStayed(b) > 8 end, 12)
		put(c, 96, 1030)
		Woman.appearAt(Vector3.new(120, 180, 1030), Vector3.new(-1, 0, 0))
		Woman.notice(c)
		check("she finishes a chase first", waitFor(function() return caught[c] == 2 or caught[b] == 2 end, 20) and caught[c] == 2, `{caught[b]} {caught[c]}`)
		check("and then comes for them", waitFor(function() return caught[b] == 2 end, 50), mode())
		task.wait(3)
	end
	away()
	-- Vanishing half way lets them go.
	hide(a, "HidingSpot13")
	Woman.appearAt(near("HidingSpot13", 30), Vector3.new(0, 0, 1))
	waitFor(function() return mode() == "Halt" end, limit + 35)
	Woman.hide()
	task.wait(0.5)
	remote:FireClient(a, "use", all.HidingSpot13) task.wait(1.5)
	check("if she has to vanish they can get out", not Hiding.isHidden(a) and not a.Character.HumanoidRootPart.Anchored)
	Hiding.startOver()
	check("whole again for another try", all.HidingSpot7:GetAttribute("Broken") == nil and all.HidingSpot7:GetAttribute("Prompt") ~= nil)
	a.Character:PivotTo(all.HidingSpot7:GetAttribute("Outside")) task.wait(0.4)
	check("and can be used", hide(a, "HidingSpot7"))
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 12), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
