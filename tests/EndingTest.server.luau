-- The end of a shift: the run, the Observer, six o'clock and the last scene.
-- Three players, one of them out of lives.
if game:GetService("StudioTestService"):GetTestArgs() ~= "EndingTest" then return end
local RS = game:GetService("ReplicatedStorage")
local remote = Instance.new("RemoteEvent") remote.Name = "SessionTestRemote" remote.Parent = RS
local results, failed, said, seen = {}, 0, {}, {}
local function check(name, ok, info) if not ok then failed += 1 end table.insert(results, `{if ok then "ok  " else "FAIL"} {name}{if info ~= nil then " [" .. tostring(info) .. "]" else ""}`) end
local function waitFor(f, s) local e = os.clock() + s repeat if f() then return true end task.wait(0.1) until os.clock() > e return false end
remote.OnServerEvent:Connect(function(p, kind, value) if kind == "said" then said[p] = said[p] or {} table.insert(said[p], value) elseif kind == "ending" then seen[p] = value end end)
local function heard(p, text) for _, line in said[p] or {} do if tostring(line):find(text, 1, true) then return true end end return false end
local function see(p) seen[p] = nil remote:FireClient(p, "ending") waitFor(function() return seen[p] end, 3) return seen[p] or {} end
local Services = script.Parent.Services
local Test = require(script.Parent.TestTeam)
local Config = require(RS.Shared.ScareConfig)
local function run()
	local Real, Ending = require(Services.SessionService), require(Services.EndingService)
	local Gen, Ride, Lives, Scares, Woman, Lift = require(Services.GeneratorService), require(Services.FloorThirteenService), require(Services.LivesService), require(Services.ScareService), require(Services.WomanService), require(Services.LiftService)
	Test.gather(3)
	local list = Test.getPlayers()
	local a, b, c = list[1], list[2], list[3]
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(a) == nil end, 20)
	remote:FireClient(a, "send", "StartRun")
	local function placed(p) return p.Character and p.Character:GetAttribute("Placed") end
	waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 45)
	task.wait(12)
	Scares.setPaused(true)
	Config.LiftRide.WaitSeconds = 4
	local ground = workspace.Hotel.GroundFloor
	local doors = ground.Entrance.Doors
	local function at(p, x, z, y) p.Character:PivotTo(CFrame.new(x, y or 183, z)) end
	local function held(p) return p.Character.HumanoidRootPart.Anchored end
	local function height(p) return p.Character:GetPivot().Position.Y end
	local function every(f) for _, p in list do if not f(p) then return false end end return true end

	check("nothing yet, and the front door is shut", Ending.getStage() == "Idle" and doors:GetAttribute("Kind") == "Sealed")
	require(Services.WallPhoneService).openGate()
	Ride.jumpToEnd() Lives.begin()
	task.wait(1)
	for _ = 1, 3 do Lives.loseLife(c) end
	check("one of them is out", c:GetAttribute("Out") == true and waitFor(function() return c.Character == nil end, 3))
	for _ = 1, 4 do Gen.fit() end
	check("the power starts the run", waitFor(function() return Ending.getStage() == "Run" and Ride.getStage() == "Powered" end, 12))
	check("she hums at the gate once they are all in the first corridor", waitFor(function() local s = Woman.getState() return s.mode == "Rock" and math.abs(s.at.Z - Config.Ending.GateAt.Z) < 1 and see(a).hum end, 3))

	-- The team starts again halfway.
	Gen.startOver()
	check("losing the power calls it off", Ending.getStage() == "Idle" and Ride.getStage() == "Dead" and waitFor(function() return see(a).hum == false end, 2))
	for _ = 1, 4 do Gen.fit() end
	check("and it can begin again", waitFor(function() return Ending.getStage() == "Run" end, 12))

	-- Out past the gate she comes for them, seen or not.
	at(a, 0, 1050) at(b, 0, 985)
	check("she stops humming there when one goes back", waitFor(function() return see(b).hum == false end, 3))
	Woman.appearAt(Vector3.new(0, 180, 1150))
	check("she goes after whoever she can reach", waitFor(function() local m = Woman.getState().mode return m == "Spot" or m == "Chase" end, 8), Woman.getState().mode)
	at(a, 0, 985)
	check("and gives up by the lift", waitFor(function() return see(a).hum end, 6))

	-- Into the lift.
	at(a, 0, 940.3)
	check("the lift counts the living", waitFor(function() return see(a).count == "1/2 players" end, 3), see(a).count)
	check("nothing happens before they are all in", Ending.getStage() == "Run" and not held(a))
	check("someone who never comes wakes up inside", waitFor(function() return Ending.getStage() == "Observer" and heard(b, "You wake up in the lift") end, 8) and Lift.isInLift(b.Character))
	check("her humming stops dead", see(a).hum == false and see(b).hum == false and not Woman.getState().isHere)
	check("their feet are held, but not their eyes", waitFor(function() return held(a) and held(b) end, 2) and not see(a).held)
	check("he stands under the closest light", waitFor(function() return (see(a).him or 0) > 950 and (see(b).him or 0) > 950 end, 14), see(a).him)
	check("he is only a picture on their own screens", workspace:FindFirstChild("Observer") == nil)
	check("the first thing he says", waitFor(function() return see(a).line:find("It seems you humans beat my illusion", 1, true) end, 8) and see(b).line ~= "", see(a).line)
	check("the second", waitFor(function() return see(a).line:find("no one ever escapes this hotel", 1, true) end, 12), see(a).line)
	check("the doors shut on him", waitFor(function() return Ending.getStage() == "Ride" and height(a) < 20 and height(b) < 20 end, 8) and waitFor(function() return see(a).him == nil end, 2))
	check("they can walk again", waitFor(function() return not held(a) and not held(b) end, 2))
	check("whoever was out rides with them", waitFor(function() return placed(c) and Lift.isInLift(c.Character) and not see(c).watching end, 8) and c:GetAttribute("Out") == nil and a:GetAttribute("Lives") == nil)

	-- Six in the morning.
	check("it opens at reception", waitFor(function() return Ending.getStage() == "Morning" end, 25) and Lift.getStop() == "Reception")
	check("the receptionist says so", waitFor(function() return see(a).line:find("Six o'clock, dears. The door's open.", 1, true) and see(c).line:find("Six o'clock", 1, true) end, 6), see(a).line)
	check("everyone is told how to leave", waitFor(function() return heard(a, "Leave by the front entrance") and heard(c, "Leave by the front entrance") end, 8))
	check("the front door can be used", doors:GetAttribute("Kind") == "FrontDoor" and doors:GetAttribute("Prompt") == "Leave the hotel")
	remote:FireClient(b, "use", workspace.Hotel.Lift.ToOffice) task.wait(0.6)
	check("the lift goes nowhere", Lift.getStop() == "Reception")
	remote:FireClient(b, "use", doors) task.wait(0.6)
	check("not from across the room", Ending.getStage() == "Morning")
	at(b, -24.5, 986, 3.1) at(c, 24, 960, 3.1) task.wait(0.6)
	remote:FireClient(b, "use", doors)
	check("one opens it, and everyone is in the scene", waitFor(function() return Ending.getStage() == "Scene" and every(function(p) local s = see(p) return s.on and s.held and not s.hands end) end, 3))
	local begun = os.clock()
	check("nobody sits at the desk", see(a).desk == false and see(c).desk == false)
	check("the question is about all of them", waitFor(function() return see(a).line:find("how did the receptionist call us there?", 1, true) end, 10), see(a).line)
	check("she is there", waitFor(function() return every(function(p) return see(p).her end) end, 9 ), os.clock() - begun)
	check("she answers", waitFor(function() return see(a).line:find("I told you... No one", 1, true) end, 6), see(a).line)
	check("it goes black before the last word is out", waitFor(function() local s = see(a) return s.dark and not s.line:find("escapes\"", 1, true) end, 4), see(a).line)
	check("she is gone", waitFor(function() return see(a).her == false end, 2))
	check("the book has all three names", waitFor(function() local s = see(c) return s.book and #s.names == 3 end, 5), table.concat(see(c).names or {}, ", "))
	check("then the lobby", waitFor(function() return Real.getSnapshot(Test.team).phase == "Lobby" and every(function(p) local s = see(p) return s.lobby and not s.dark end) end, 12))
	check("all put back", Ending.getStage() == "Idle" and Ride.getStage() == "Idle" and doors:GetAttribute("Kind") == "Sealed" and doors:GetAttribute("Prompt") == "Try the doors" and ground.Receptionist:GetAttribute("Who") == "Receptionist" and see(a).desk == true)

	-- Another shift.
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(a) == nil end, 20)
	remote:FireClient(a, "send", "StartRun")
	check("another shift can start", waitFor(function() return every(placed) end, 45))
	task.wait(3)
	local lamp = workspace.Hotel.Floor13.Lights
	local lit = 0 for _, part in lamp:GetChildren() do local l = part:FindFirstChildOfClass("PointLight") if l and part.Position.Z < 1024 and l.Brightness > 0 then lit += 1 end end
	check("with floor 13's corridor as it was", lit == 2 and Ending.getStage() == "Idle", lit)
end
local ok, message = pcall(run)
if not ok then failed += 1 table.insert(results, "ERROR " .. tostring(message)) end
table.insert(results, `{failed} failed`)
game:GetService("StudioTestService"):EndTest(table.concat(results, "\n"))
