-- Three lives, watching, and nobody left. Three players.
if game:GetService("StudioTestService"):GetTestArgs() ~= "LivesTest" then return end
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local remote = Instance.new("RemoteEvent") remote.Name = "SessionTestRemote" remote.Parent = RS
local results, failed, said, feeds = {}, 0, {}, {}
local function check(name, ok, info) if not ok then failed += 1 end table.insert(results, `{if ok then "ok  " else "FAIL"} {name}{if info ~= nil then " [" .. tostring(info) .. "]" else ""}`) end
local function waitFor(f, s) local e = os.clock() + s repeat if f() then return true end task.wait(0.1) until os.clock() > e return false end
remote.OnServerEvent:Connect(function(p, kind, value) if kind == "said" then said[p] = said[p] or {} table.insert(said[p], value) elseif kind == "window" then feeds[p] = value end end)
local function heard(p, text) for _, line in said[p] or {} do if tostring(line):find(text, 1, true) then return true end end return false end
local function see(p) feeds[p] = nil remote:FireClient(p, "lives") waitFor(function() return feeds[p] end, 4) return feeds[p] or {} end
local Services = script.Parent.Services
local Test = require(script.Parent.TestTeam)
local function run()
	local Real = require(Services.SessionService)
	local Lives, Scares, Woman, Chat, Batteries, Journal = require(Services.LivesService), require(Services.ScareService), require(Services.WomanService), require(Services.TeamChatService), require(Services.HiddenApplianceService), require(Services.JournalService)
	Test.gather(3)
	local list = Test.getPlayers()
	local a, b, c = list[1], list[2], list[3]
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(a) == nil end, 20)
	remote:FireClient(a, "send", "StartRun")
	local function placed(p) return p.Character and p.Character:GetAttribute("Placed") end
	waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 45)
	task.wait(5)
	Scares.setPaused(true)
	local function at(p, x, z) p.Character:PivotTo(CFrame.new(x, 183, z)) end
	-- The lift has to be up there, because people wake up in it.
	-- It cannot leave while its doors are still opening for them.
	waitFor(function() require(Services.FloorThirteenService).jumpToEnd() return require(Services.LiftService).getStop() == "Floor13" end, 20) task.wait(4)
	require(Services.WallPhoneService).openGate()
	check("no lives shown before floor 13", a:GetAttribute("Lives") == nil)
	Lives.begin()
	check("three each", a:GetAttribute("Lives") == 3 and b:GetAttribute("Lives") == 3 and c:GetAttribute("Lives") == 3)
	at(a, 0, 948) at(b, 1, 951) at(c, 0, 1060) task.wait(1.5)

	-- Really caught, by her.
	local function catch(p)
		local before = Lives.getLives(p)
		waitFor(function() Woman.appearAt(p.Character:GetPivot().Position + Vector3.new(0, 0, 9)) Woman.notice(p) return waitFor(function() return Lives.getLives(p) < before end, 5) end, 25)
		return Lives.getLives(p) == before - 1
	end
	check("caught costs one life", catch(c), Lives.getLives(c))
	task.wait(0.9)
	check("the black screen says so", see(c).title == "2 lives left", see(c).title)
	check("the others are told", heard(a, "She caught") and heard(b, "She caught") and not heard(c, "She caught"))
	check("wakes by the lift", waitFor(function() return c.Character:GetPivot().Position.Z < 960 end, 3))
	check("wakes up told so", waitFor(function() return heard(c, "You wake up by the lift") end, 5))
	Woman.hide()
	-- Resetting from Roblox's menu is no way out.
	local old = c.Character
	c.Character.Humanoid.Health = 0
	check("resetting costs a life", waitFor(function() return Lives.getLives(c) == 1 end, 3) and heard(a, "lost a life"), Lives.getLives(c))
	task.wait(0.9) check("one left", see(c).title == "1 life left", see(c).title)
	check("and they wake up on floor 13", waitFor(function() return c.Character ~= old and placed(c) end, 20) and c.Character:GetPivot().Position.Y > 172 and Lives.getLives(c) == 1, `{c.Character ~= old} {c.Character and c.Character:GetPivot().Position} {Lives.getLives(c)}`)
	Woman.hide() task.wait(9)
	at(c, 0, 1060) task.wait(5)
	check("chat still reaches the others", Chat.mayWarn(c, a))
	check("third time", catch(c), Lives.getLives(c))
	Woman.hide()
	task.wait(1.2)
	local v = see(c)
	check("she has them now", v.title == "She has you now." and v.dark, v.title)
	check("no body is left", c.Character == nil)
	check("the others are told of that", heard(a, "She has taken"))
	check("still on the shift", require(Services.HotelService).isInside(c) and not Lives.isNobodyLeft())
	check("then they watch", waitFor(function() local s = see(c) return s.watching and not s.dark and s.away and s.away < 1 end, 12), see(c).who)
	check("the mouse is free", see(c).mode == "Classic" and see(c).view == "Scriptable")
	local first = see(c).target
	at(b, 2, 1080) at(a, 0, 949)
	check("what surrounds them is sent too", c.ReplicationFocus ~= nil)
	task.wait(1)
	check("the view follows them", (see(c).away or 99) < 1, see(c).away)
	check("cannot warn the living", not Chat.mayWarn(c, a) and Chat.mayWarn(a, c))
	check("no new body by itself", c.Character == nil)
	remote:FireClient(c, "sendLives", "Again") task.wait(0.5)
	check("cannot start again while others live", Lives.isOut(c) and not Lives.isNobodyLeft())
	remote:FireClient(c, "sendLives", "Watch", c) remote:FireClient(c, "sendLives", "Watch", "x") remote:FireClient(c, "sendLives", {}) task.wait(0.5)
	check("nonsense changes nothing", c.ReplicationFocus ~= nil and Lives.isOut(c))

	-- The next ones without her, which is quicker. A battery is found first.
	Journal.addItem("Battery from an old radio", a.DisplayName) Journal.addItem("key", a.DisplayName)
	local lose = Lives.loseLife
	lose(a) lose(a) lose(a) task.wait(0.5)
	check("a second one out", Lives.isOut(a) and not Lives.isNobodyLeft())
	check("the first one watches whoever is left", waitFor(function() return see(c).target == b.Name end, 6), first)
	lose(b) lose(b) lose(b)
	check("nobody left", waitFor(function() return Lives.isNobodyLeft() end, 2))
	check("everyone reads it", waitFor(function() return see(a).title == "Nobody left." and see(b).title == "Nobody left." and see(c).title == "Nobody left." end, 14), see(b).title)
	check("only the host chooses", waitFor(function() return see(a).buttons end, 5) and not see(b).buttons and not see(c).buttons)
	check("the others see who does", waitFor(function() return (see(b).note or ""):find("is choosing", 1, true) ~= nil and see(b).note == see(c).note end, 12), see(b).note)
	remote:FireClient(b, "sendLives", "Again") task.wait(0.8)
	check("nobody else can", Lives.isNobodyLeft())
	remote:FireClient(a, "sendLives", "Again") remote:FireClient(a, "sendLives", "Again")
	check("everyone is back", waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 15))
	task.wait(0.5)
	check("by the lift, three lives each", (function() for _, p in list do local w = p.Character:GetPivot().Position if w.Y < 172 or w.Z > 960 or p:GetAttribute("Lives") ~= 3 or p:GetAttribute("Out") then return false end end return true end)())
	check("they see again", waitFor(function() local s = see(a) local t = see(c) return not s.dark and s.title == "" and s.mode == "LockFirstPerson" and s.view == "Custom" and not t.watching and t.view == "Custom" and not t.dark end, 8), `{see(c).view} {see(c).mode} {see(c).dark}`)
	check("batteries are back", Batteries.getFound() == 0)
	remote:FireClient(a, "journal") task.wait(1)
	check("the gate stays open", require(Services.WallPhoneService).getState().isOpen)
	check("everyone can walk", not a.Character.HumanoidRootPart.Anchored and not c.Character.HumanoidRootPart.Anchored)

	-- The host leaves while nobody is left: the next one chooses.
	for _ = 1, 3 do lose(a) lose(b) lose(c) end
	check("nobody left again", waitFor(function() return see(a).buttons end, 14))
	remote:FireClient(a, "leave")
	check("the next host chooses", waitFor(function() return see(b).buttons end, 10) and not see(c).buttons)
	remote:FireClient(b, "send", "CancelRun")
	check("back to the lobby", waitFor(function() local s = see(b) return s.title == "" and not s.dark and not s.buttons and not s.watching end, 12))
	check("lives are full next time", b:GetAttribute("Lives") == nil and not Lives.isOut(b) and b.ReplicationFocus == nil)

	-- And the last one standing leaves the game.
	task.wait(3)
	remote:FireClient(c, "send", "SetReady", true)
	waitFor(function() return Real.checkStart(b) == nil end, 20)
	remote:FireClient(b, "send", "StartRun")
	check("a second shift starts", waitFor(function() return placed(b) and placed(c) end, 45))
	task.wait(4)
	Lives.begin() lose(c) lose(c) lose(c) task.wait(1)
	remote:FireClient(b, "leave")
	check("the last one leaving ends it", waitFor(function() return Lives.isNobodyLeft() end, 8))
	check("and whoever is left chooses", waitFor(function() return see(c).buttons end, 14))
end
task.spawn(function()
	local ok, problem = pcall(run)
	if not ok then check("finished: " .. tostring(problem), false) end
	table.insert(results, `{#results} checks, {failed} failed`)
	game:GetService("StudioTestService"):EndTest(table.concat(results, "\n"))
end)
