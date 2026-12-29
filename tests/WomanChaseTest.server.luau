-- Multiplayer test for the Woman in White seeing, chasing and catching. Start with "WomanChaseTest" and 3 players.
-- Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "WomanChaseTest" then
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
	Session.gather(3)
	assert(waitFor(function() return #Session.getPlayers() == 3 and helloed == 3 end, 60), "players did not join")
	local list = Session.getPlayers()
	local a, b, c = list[1], list[2], list[3]
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(a) == nil end, 20)
	remote:FireClient(a, "send", "StartRun")
	assert(waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 40), "no bodies")
	task.wait(8)
	local Woman = require(script.Parent.Services.WomanService)
	local Hiding = require(script.Parent.Services.HidingService)
	local Doors = require(script.Parent.Services.DoorService)
	local state = Woman.getState
	local caught = {}
	Woman.onCaught(function(p) caught[p] = (caught[p] or 0) + 1 end)
	Woman.getMap()
	local function away() put(a, -2, 960) put(b, 0, 960) put(c, 2, 960) task.wait(0.3) end
	-- Puts her somewhere, looking along the corridor, standing still.
	local function her(x, z, faceX, faceZ)
		Woman.appearAt(Vector3.new(x, 180, z), Vector3.new(faceX, 0, faceZ))
	end
	local function mode() return state().mode end
	local function spots(t) return waitFor(function() return mode() == "Spot" end, t) end

	-- The long corridor in the west runs along z 1030. She is at 120 and looks toward 0.
	away()
	put(a, 98, 1030) stance(a, "Stand")
	her(120, 1030, -1, 0)
	local t = os.clock()
	check("sees someone standing 22 studs away in the dark", spots(2.5), mode())
	check("but not in an instant", os.clock() - t > 0.35, os.clock() - t)
	away()
	put(a, 86, 1030)
	her(120, 1030, -1, 0)
	check("does not see them in the dark at 34", not spots(1.2), mode())
	away()
	put(a, 86, 1030) a.Character:SetAttribute("Flashlight", true)
	her(120, 1030, -1, 0)
	check("sees a flashlight at 34", spots(2.5), mode())
	a.Character:SetAttribute("Flashlight", false)
	away()
	put(a, 100, 1030) stance(a, "Crouch")
	her(120, 1030, -1, 0)
	check("does not see someone crouched 20 away in the dark", not spots(1.2), mode())
	stance(a, "Stand")
	away()
	put(a, 138, 1030)
	her(120, 1030, -1, 0)
	check("does not see behind her", not spots(0.9), mode())
	away()
	-- Through a wall: the corridor and the office next to it.
	put(a, 110, 1046)
	her(110, 1030, 0, 1)
	check("does not see through a wall", not spots(1), mode())
	away()
	her(0, 1050, 0, -1)
	put(a, 0, 1016)
	check("does not see anyone by the lift", not spots(1.2), mode())

	-- The chase.
	away()
	put(a, 96, 1030)
	her(120, 1030, -1, 0)
	spots(2.5)
	t = os.clock()
	local where = state().at
	check("runs after a moment", waitFor(function() return mode() == "Chase" end, 3) and os.clock() - t > 1.2 and (state().at - where).Magnitude < 1, os.clock() - t)
	local top = 0
	local watch = RunService.Heartbeat:Connect(function() if state().mode == "Chase" then top = math.max(top, state().speed) end end)
	check("catches someone who stands still", waitFor(function() return mode() == "Catch" end, 6), mode())
	check("they cannot move while she screams", pos(a).Z > 1024 and a.Character.HumanoidRootPart.Anchored)
	check("wake up by the lift", waitFor(function() return pos(a).Z < 960 and not a.Character.HumanoidRootPart.Anchored end, 4), pos(a))
	check("and it is counted once", waitFor(function() return caught[a] == 1 end, 3), caught[a])
	check("nobody else was touched", not caught[b] and not caught[c])
	check("ran as fast as a player", top > 13.5 and top < 15.1, top)
	check("she calms down first", waitFor(function() return mode() == "Rock" end, 3) and (task.wait(0.5) or true) and mode() == "Rock", mode())
	task.wait(3)
	check("free to move about again", not a.Character:GetAttribute("Caught") and not a.Character.HumanoidRootPart.Anchored)

	-- Someone who keeps running at the same speed in a straight line is not caught at once.
	away()
	put(b, 96, 1030)
	her(120, 1030, -1, 0)
	spots(2.5)
	local begun = os.clock()
	local run = RunService.Heartbeat:Connect(function(dt)
		if pos(b).X > 32 and mode() ~= "Catch" then b.Character:PivotTo(CFrame.new(pos(b) - Vector3.new(15 * dt, 0, 0))) end
	end)
	task.wait(5)
	check("five seconds of running keeps ahead of her", not caught[b] and mode() == "Chase", mode())
	run:Disconnect()
	check("and then she has them", waitFor(function() return caught[b] == 1 end, 8), mode())
	task.wait(4)

	-- Somebody on the far side of a crawl gap: she takes the long way round.
	away()
	put(c, 60, 1030)
	her(84, 1030, -1, 0)
	Woman.notice(c)
	waitFor(function() return mode() == "Chase" end, 4)
	put(c, 6, 1030)
	Woman.notice(c)
	local still, most, last = os.clock(), 0, state().at
	local ends = os.clock() + 14
	while os.clock() < ends and mode() == "Chase" do
		task.wait()
		if (state().at - last).Magnitude > 0.5 then still, last = os.clock(), state().at end
		most = math.max(most, os.clock() - still)
	end
	check("never freezes on the way round", most < 3.2, most)
	away()
	task.wait(1.5)
	local soFar = caught[c] or 0

	-- Hiding.
	local spot
	for _, s in game:GetService("CollectionService"):GetTagged("HidingSpot") do if s.Name == "HidingSpot7" then spot = s end end
	local out = (spot:GetAttribute("Outside") :: CFrame).Position
	away()
	c.Character:PivotTo(CFrame.new(out))
	her(out.X + 26, 1030, -1, 0)
	check("sees them by the wardrobe", spots(3), mode())
	c.Character:PivotTo(CFrame.new(out))
	remote:FireClient(c, "use", spot)
	check("they get in", waitFor(function() return Hiding.isHidden(c) end, 2))
	check("she comes to stand outside", waitFor(function() return mode() == "Wait" end, 8), mode())
	check("right outside", ((state().at - out) * FLAT).Magnitude < 5, state().at)
	task.wait(1.5)
	check("and stays there", mode() == "Wait", mode())
	check("and cannot touch them", Hiding.isHidden(c) and (caught[c] or 0) == soFar)
	local stood = state().at
	check("then she leaves", waitFor(function() return mode() == "Walk" and (state().at - stood).Magnitude > 20 end, 15), mode())
	check("still hidden and safe", Hiding.isHidden(c) and (caught[c] or 0) == soFar)
	-- Out too early.
	her(out.X + 26, 1030, -1, 0)
	task.wait(0.5)
	remote:FireClient(c, "use", spot)
	check("coming out, she sees or hears it", waitFor(function() return mode() == "Spot" or mode() == "Listen" or mode() == "Chase" end, 5), mode())
	c.Character:PivotTo(CFrame.new(0, 183.1, 960))
	task.wait(1.5)

	-- Reaching the lift.
	away()
	put(a, 0, 1036)
	her(0, 1056, 0, -1)
	check("sees them near the way to the lift", spots(3), mode())
	put(a, 0, 1012)
	check("turns away from the lift", waitFor(function() return (state().at - Vector3.new(0, 180, 1030)).Magnitude > 45 end, 14), state().at)
	check("without catching anyone", caught[a] == 1, caught[a])

	-- Out of reach: flat F, behind a gap to crawl through.
	away()
	put(b, 100, 1148) stance(b, "Crouch")
	Woman.appearAt(Vector3.new(126, 180, 1146), Vector3.new(-1, 0, 0))
	Woman.notice(b)
	waitFor(function() return mode() == "Chase" end, 4)
	task.wait(5)
	check("cannot get at someone behind a crawl gap", caught[b] == 1 and (state().at.X > 116 or state().at.X < 82 or state().at.Z < 1138), `{caught[b]} {state().at}`)
	stance(b, "Stand")

	-- Two at once: she catches one, the other gets away.
	away()
	put(a, 98, 1029) put(b, 96, 1031)
	her(118, 1030, -1, 0)
	spots(3)
	waitFor(function() return mode() == "Catch" end, 8)
	local one = (caught[a] or 0) + (caught[b] or 0)
	put(a, 0, 960) put(b, 1, 960)
	task.wait(3)
	check("one at a time", (caught[a] or 0) + (caught[b] or 0) == 3, `{caught[a]} {caught[b]} {one}`)

	-- Leaving in the middle of it.
	away()
	put(c, 98, 1030)
	her(118, 1030, -1, 0)
	spots(3)
	waitFor(function() return mode() == "Catch" end, 8)
	remote:FireClient(c, "leave")
	task.wait(5)
	check("goes on after someone leaves while caught", state().isHere and mode() ~= "Catch" and mode() ~= "Chase", mode())
	check("the others can still move", not a.Character.HumanoidRootPart.Anchored and not b.Character.HumanoidRootPart.Anchored)

	-- The shift ends in the middle of a chase.
	put(b, 98, 1030)
	her(120, 1030, -1, 0)
	waitFor(function() return mode() == "Chase" end, 5)
	remote:FireClient(a, "send", "CancelRun")
	check("gone when the shift ends", waitFor(function() return not state().isHere end, 25))
	watch:Disconnect()
	task.wait(2)
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 12), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
