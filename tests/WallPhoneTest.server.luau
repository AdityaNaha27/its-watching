-- The old telephone and the gate on floor 13. Three players.
local arguments = game:GetService("StudioTestService"):GetTestArgs()
if arguments ~= "WallPhoneTest" then return end
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local remote = Instance.new("RemoteEvent") remote.Name = "SessionTestRemote" remote.Parent = RS
local results, failed, said = {}, 0, {}
local function check(name, ok, info) if not ok then failed += 1 end table.insert(results, `{if ok then "ok  " else "FAIL"} {name}{if info ~= nil then " [" .. tostring(info) .. "]" else ""}`) end
local function waitFor(f, s) local e = os.clock() + s repeat if f() then return true end task.wait(0.1) until os.clock() > e return false end
remote.OnServerEvent:Connect(function(p, kind, value) if kind == "said" then said[p] = said[p] or {} table.insert(said[p], value) end end)
local function heard(p, text) for _, line in said[p] or {} do if tostring(line):find(text, 1, true) then return true end end return false end
local Services = script.Parent.Services
local Test = require(script.Parent.TestTeam)
local function run()
	local Real = require(Services.SessionService)
	local Phone, Scares, Journal = require(Services.WallPhoneService), require(Services.ScareService), require(Services.JournalService)
	Test.gather(3)
	local list = Test.getPlayers()
	local a, b, c = list[1], list[2], list[3]
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(a) == nil end, 20)
	remote:FireClient(a, "send", "StartRun")
	waitFor(function() for _, p in list do if not (p.Character and p.Character:GetAttribute("Placed")) then return false end end return true end, 45)
	task.wait(6)
	Scares.setPaused(true)
	local function at(p, x, z) p.Character:PivotTo(CFrame.new(x, 183, z)) end
	local floor = workspace.Hotel.Floor13
	local phone, gate = floor.WallPhone, floor.Gate
	local blocker = gate.Blocker
	local function use(p, o) remote:FireClient(p, "use", o) task.wait(0.7) end
	local function all(text) return heard(a, text) and heard(b, text) and heard(c, text) end

	check("quiet and open at first", Phone.getState().call == "Quiet" and Phone.getState().isOpen and not blocker.CanCollide)
	Phone.shutGate() task.wait(0.3)
	check("shut once she has gone", not Phone.getState().isOpen and blocker.CanCollide)
	at(a, -1, 1021) at(b, 0, 950) at(c, 1, 955) task.wait(1)
	use(a, phone) check("nothing to answer yet", Phone.getState().call == "Quiet")
	use(a, blocker) check("the gate is locked", heard(a, "Locked") and not heard(b, "Locked"))
	-- Walking into it.
	remote:FireClient(a, "crawl", false, Vector3.zAxis, 1.5) task.wait(2)
	check("nobody walks through it", a.Character:GetPivot().Position.Z < 1024.2, a.Character:GetPivot().Position.Z)
	Phone.begin()
	check("it rings by itself", waitFor(function() return Phone.getState().call == "Ringing" end, 8))
	task.wait(0.6)
	check("everyone is told", all("A telephone is ringing"))
	use(b, phone) check("not from far away", Phone.getState().call == "Ringing")
	at(b, 1, 1020) at(a, 2.6, 1020) task.wait(0.7)
	use(b, blocker) check("the gate says what to do", heard(b, "answer that telephone"))
	remote:FireClient(a, "use", phone) remote:FireClient(b, "use", phone) task.wait(0.5)
	check("two at once answer it once", Phone.getState().call == "Talking")
	at(a, 0, 948) -- The one who answered wanders off.
	check("all hear the first line, at any distance", waitFor(function() return all("since the fire, dears.") end, 5))
	local count = 0 for _, l in said[b] do if tostring(l):find("since the fire", 1, true) then count += 1 end end
	check("once each", count == 1, count)
	remote:FireClient(a, "leave") a = b -- And leaves the game.
	local function both(text) return heard(b, text) and heard(c, text) end
	check("it goes on without them", waitFor(function() return both("for her little boy.") end, 12))
	check("she is still looking", waitFor(function() return both("She's still looking.") end, 12) and Phone.getState().call == "Humming")
	check("the last line", waitFor(function() return both("stops... hide.") end, 8))
	check("her humming stops", waitFor(function() return Phone.getState().call == "Listening" end, 7))
	check("still shut", not Phone.getState().isOpen)
	check("the line dies", waitFor(function() return Phone.getState().call == "Dead" end, 5))
	check("silence first", not Phone.getState().isOpen)
	check("the gate opens", waitFor(function() return Phone.getState().isOpen end, 6) and not blocker.CanCollide)
	task.wait(0.6)
	check("everyone knows what is next", both("Follow the glow to the generator"))
	use(b, phone) check("the line stays dead", heard(b, "The line is dead"))
	at(b, 0.8, 1021) task.wait(3)
	remote:FireClient(b, "crawl", false, Vector3.zAxis, 1.6) task.wait(2.2)
	check("people walk through it now", b.Character:GetPivot().Position.Z > 1026, b.Character:GetPivot().Position.Z)
	local Woman = require(Services.WomanService)
	local map = Woman.getMap()
	check("she can still get everywhere", map.size > 5000, map.size)

	local host = if Test.isHost(b) then b else c
	remote:FireClient(host, "send", "CancelRun")
	check("all put back afterwards", waitFor(function() return Phone.getState().call == "Quiet" and Phone.getState().isOpen and not blocker.CanCollide and not blocker:HasTag("Interactable") and not phone:HasTag("Interactable") end, 20))
end
task.spawn(function()
	local ok, problem = pcall(run)
	if not ok then check("finished: " .. tostring(problem), false) end
	table.insert(results, `{#results} checks, {failed} failed`)
	game:GetService("StudioTestService"):EndTest(table.concat(results, "\n"))
end)
