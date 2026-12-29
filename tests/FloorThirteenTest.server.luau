-- Multiplayer test for the lift ride to floor 13. Start with "FloorThirteenTest" and 3 players.
-- Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "FloorThirteenTest" then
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
	if kind == "hello" then helloed += 1 elseif kind == "hands" then seen[p] = a elseif kind == "feeds" then feeds[p] = a elseif kind == "window" or kind == "towel" or kind == "first" then feeds[p] = a elseif kind == "said" then table.insert(said[p], a) end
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

	local Numbers = require(ReplicatedStorage.Shared.ScareConfig).LiftRide
	local Ride = require(script.Parent.Services.FloorThirteenService)
	local Lift = require(script.Parent.Services.LiftService)
	local Towels = require(script.Parent.Services.TowelRoomService)
	local realStage, roomStage = Towels.getStage, "Report"
	Towels.getStage = function() return roomStage end
	local twelve, thirteen = workspace.Hotel.LiftFloor12, workspace.Hotel.LiftFloor13
	local function isOpen(cab) return math.abs(cab.DoorLeft.Position.X - cab.DoorRight.Position.X) > 5 end
	local function at(p, x, y, z) p.Character:PivotTo(CFrame.new(x, y, z)) end
	local function height(p) return p.Character:GetPivot().Position.Y end
	local function see(p) feeds[p] = nil remote:FireClient(p, "towel") waitFor(function() return feeds[p] end, 6) return feeds[p] or {} end
	local function goUp()
		waitFor(function() return isOpen(workspace.Hotel.Lift) end, 25)
		task.wait(1)
		Lift.setLocked("Floor12", false)
		Lift.goTo("Floor12")
		waitFor(function() return isOpen(twelve) end, 15)
		task.wait(0.5)
	end
	goUp()
	at(a, -2, 123, 940) at(b, 1, 123, 940) at(c, 0, 123, 955) task.wait(0.6)

	roomStage = "Chase"
	use(a, twelve.ToReception)
	check("nobody leaves the others during the chase", Ride.getStage() == "Idle" and Lift.getStop() == "Floor12" and heard(a, "Wait for the others"))
	roomStage = "Report"
	a.Character:SetAttribute("Flashlight", true)
	local shown = {}
	local text = thirteen.FloorDisplay.SurfaceGui.FloorText
	text:GetPropertyChangedSignal("Text"):Connect(function() table.insert(shown, text.Text) end)
	task.wait(1)
	use(a, twelve.ToReception)
	check("waits for the whole team", Ride.getStage() == "Waiting" and isOpen(twelve))
	local line = see(c)
	check("everyone sees who is missing", line.shown and line.count == "2/3 players", line.count)
	at(a, 0, 123, 956) at(b, 1, 123, 957)
	check("calls it off if everyone steps out", waitFor(function() return Ride.getStage() == "Idle" end, 3) and see(c).shown == false)
	at(a, -2, 123, 940) at(b, 1, 123, 940) task.wait(1)
	use(a, twelve.ToOffice)
	check("any button starts it", Ride.getStage() == "Waiting")
	at(c, 0, 123, 939) 
	check("leaves by itself once all are in", waitFor(function() return Ride.getStage() == "Riding" end, 8))
	check("all three ride together", math.abs(height(a) - 183) < 2 and math.abs(height(b) - 183) < 2 and math.abs(height(c) - 183) < 2)
	check("the line is gone", see(b).shown == false)
	check("the light is on at first", thirteen.Bulb.Light.Brightness > 1)
	check("the light dies", waitFor(function() return thirteen.Bulb.Light.Brightness == 0 end, 12))
	check("flashlights die too", waitFor(function() return a.Character:GetAttribute("Flashlight") == false end, 3))
	task.wait(0.5)
	remote:FireClient(b, "light", true) task.wait(0.6)
	check("and cannot be switched on", not b.Character:GetAttribute("Flashlight"))
	use(b, thirteen.ToOffice)
	check("buttons do nothing on the way", Ride.getStage() == "Riding" and Lift.getStop() == "Floor13")
	check("it climbs to 12", waitFor(function() return text.Text == "12" end, 30))
	local glitched = {}
	waitFor(function() for _, p in list do if not glitched[p] and see(p).glitch then glitched[p] = true end end return glitched[a] and glitched[b] and glitched[c] end, 6)
	check("everyone sees the 2 break up", glitched[a] and glitched[b] and glitched[c])
	check("the light never goes out there", thirteen:FindFirstChild("Glow", true) ~= nil and text.Text == "12")
	check("then 13", waitFor(function() return text.Text == "13" end, 10))
	task.wait(0.5)
	check("the display is whole again", not see(a).glitch and not see(c).glitch)
	check("no shriek", not see(a).scream and not see(b).scream)
	check("nobody's view is taken over", not see(a).held)
	check("the count was right", table.concat(shown, ",") == "11,10,9,8,9,10,11,12,13", table.concat(shown, ","))
	check("doors open on floor 13", waitFor(function() return isOpen(thirteen) end, 14))
	-- The Woman in White's first appearance.
	local First = require(script.Parent.Services.FirstSightService)
	local Woman = require(script.Parent.Services.WomanService)
	local function first(p) feeds[p] = nil remote:FireClient(p, "first") waitFor(function() return feeds[p] end, 6) return feeds[p] or {} end
	local function all(f) for _, p in list do if not f(first(p)) then return false end end return true end
	local Gate = require(script.Parent.Services.WallPhoneService)
	check("the gate stands open behind her", Gate.getState().isOpen)
	check("she is there when the doors open", First.isPlaying() and all(function(v) return v.her and math.abs(v.her - 1011.6) < 1 end), first(a).her)
	check("the dust does not hide her", all(function(v) return v.fog > 200 end), first(b).fog)
	check("her tune plays", all(function(v) return v.tune end))
	check("nobody can walk", root(a).Anchored and root(b).Anchored and root(c).Anchored)
	check("everyone can still look", all(function(v) return v.view == "Custom" end), first(c).view)
	check("flashlights are still dead", not a.Character:GetAttribute("Flashlight"))
	check("everyone reads her words", waitFor(function() return all(function(v) return v.line == '"My baby... is that you?"' end) end, 12), first(a).line)
	check("the tune stopped dead", all(function(v) return not v.tune end))
	check("she is gone with the light", waitFor(function() return all(function(v) return not v.her and v.lamps["1009"] == 0 end) end, 8))
	check("then she is close", waitFor(function() local v = first(b) return v.her and math.abs(v.her - 972.6) < 1 end, 6))
	check("and gone again", waitFor(function() return all(function(v) return not v.her and v.lamps["970"] == 0 end) end, 3))
	check("her last words", waitFor(function() return all(function(v) return v.line == [["You're not my baby."]] end) end, 5), first(a).line)
	check("the gate shuts in the dark", waitFor(function() return not Gate.getState().isOpen end, 4) and root(a).Anchored and first(a).lamps["970"] == 0)
	check("then they can walk", waitFor(function() return not First.isPlaying() and not root(a).Anchored and not root(b).Anchored and not root(c).Anchored end, 8))
	task.wait(1.5)
	check("the lights are as they were", first(a).lamps["970"] > 0.6 and first(a).lamps["970"] < 0.9, first(a).lamps["970"])
	check("the dust has closed in", first(a).fog < 45, first(a).fog)
	check("she is not on the floor yet", not Woman.getState().isHere)
	check("only the flashlight that was on comes back", waitFor(function() return a.Character:GetAttribute("Flashlight") == true end, 3) and not b.Character:GetAttribute("Flashlight"))
	task.wait(3)
	check("still alive with people in it", Ride.getStage() == "Arrived")
	at(a, 0, 183, 955) at(b, 1, 183, 957) at(c, -1, 183, 947.5)
	check("dies once all are out", waitFor(function() return Ride.getStage() == "Dead" end, 6) and text.Text == "")
	task.wait(0.5)
	at(c, 2, 183, 947) task.wait(0.6)
	use(c, thirteen.CallButton)
	check("nobody is told that it died", not heard(a, "dead") and not heard(b, "dead"))
	check("no way back", heard(c, "The lift is dead") and Lift.getStop() == "Floor13")
	at(b, -2, 183, 940) task.wait(0.6)
	use(b, thirteen.ToReception)
	check("the buttons inside say so too", heard(b, "The lift is dead") and Lift.getStop() == "Floor13")
	-- The generator gives it power again.
	local Gen = require(script.Parent.Services.GeneratorService)
	Gen.fit() Gen.fit() Gen.fit() task.wait(1)
	check("three batteries do nothing for the lift", Ride.getStage() == "Dead" and thirteen.Bulb.Light.Brightness == 0)
	Gen.fit()
	check("four bring its light back", waitFor(function() return Ride.getStage() == "Powered" and thirteen.Bulb.Light.Brightness > 1 and text.Text == "13" end, 12), text.Text)
	at(b, -2, 183, 940) task.wait(0.6)
	use(b, thirteen.ToReception)
	check("but its buttons do nothing", heard(b, "It has power, but the button does nothing") and Lift.getStop() == "Floor13")
	local old = c.Character
	c.Character.Humanoid.Health = 0
	check("someone who falls comes back on floor 13", waitFor(function() return c.Character ~= old and placed(c) and math.abs(height(c) - 183) < 3 end, 20))
	remote:FireClient(a, "send", "CancelRun")
	check("all put back afterwards", waitFor(function() return Ride.getStage() == "Idle" and Lift.getStop() == "Reception" and not isOpen(thirteen) and thirteen.Bulb.Light.Brightness > 1 and thirteen:FindFirstChild("Glow", true) == nil and workspace.Hotel.Lift.ToOffice:HasTag("Interactable") and workspace.Hotel.Lift.ToReception:HasTag("Interactable") and not workspace.Hotel.Lift.ToFloor12:HasTag("Interactable") end, 20))
	check("the number is orange again", text.TextColor3 ~= Numbers.NumberColor)

	-- Again, with someone who never comes.
	task.wait(3)
	Numbers.WaitSeconds = 3
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(a) == nil end, 20)
	remote:FireClient(a, "send", "StartRun")
	check("a second shift starts", waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 40))
	waitFor(function() return look(a, a).ready end, 20)
	goUp()
	at(a, -2, 123, 940) at(b, 1, 123, 940) at(c, 0, 3.1, 955) task.wait(0.8)
	use(a, twelve.ToReception)
	check("someone who never comes is brought along", waitFor(function() return Ride.getStage() == "Riding" and math.abs(height(c) - 183) < 3 end, 15), height(c))
	check("they are told", waitFor(function() return heard(c, "wake up in the lift") end, 3))
	remote:FireClient(a, "send", "CancelRun")
	check("leaving in the middle is safe", waitFor(function() return Ride.getStage() == "Idle" and Lift.getStop() == "Reception" and thirteen.Bulb.Light.Brightness > 1 end, 20))
	task.wait(2)
	check("no glitch is left over", not see(a).glitch)

	-- And while she is there.
	Numbers.WaitSeconds = 45
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(a) == nil end, 20)
	remote:FireClient(a, "send", "StartRun")
	check("a third shift starts", waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 40))
	waitFor(function() return look(a, a).ready end, 20)
	for i, p in list do at(p, i * 2 - 4, 183, 951) end task.wait(0.5)
	task.spawn(First.play)
	task.wait(3)
	check("she can be met again", First.isPlaying() and first(a).her ~= nil)
	remote:FireClient(a, "send", "CancelRun")
	check("ending the shift clears her away", waitFor(function() return not First.isPlaying() and thirteen.Parent.Floor13.Lights ~= nil and first(a).her == nil and not first(a).tune end, 20))
	local far; for _, lamp in workspace.Hotel.Floor13.Lights:GetChildren() do if lamp:FindFirstChildOfClass("PointLight") and lamp.Position.Z > 1000 then far = lamp end end
	check("the far light fails by itself again", far:HasTag("FailingLight") and math.abs(far.PointLight.Brightness - 0.75) < 0.01, far.PointLight.Brightness)
	Towels.getStage = realStage
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 12), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
