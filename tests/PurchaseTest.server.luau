-- Three more lives for Robux. Three players. Nothing is really bought.
if game:GetService("StudioTestService"):GetTestArgs() ~= "PurchaseTest" then return end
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
	local Purchases = require(Services.PurchaseService)
	local Shop = require(RS.Shared.ShopConfig)
	local offers = {}
	Purchases.offer = function(p, name) table.insert(offers, p.Name .. name) end
	local lose = Lives.loseLife
	local function out(p) for _ = 1, 3 do lose(p) end end
	local function isBack(p) return not Lives.isOut(p) and Lives.getLives(p) == 3 and placed(p) ~= nil end
	local function sees(p) local s = see(p) return not s.dark and s.title == "" and not s.watching and s.view == "Custom" and s.mode == "LockFirstPerson" end
	local number = 0
	local function pay(p, id) number += 1 return Purchases.pretendReceipt(p, "Lives", id or `receipt{number}`) end
	Lives.begin()
	at(a, 0, 948) at(b, 1, 951) at(c, 0, 1060) task.wait(1)

	Shop.Lives.Id = 0
	out(c)
	waitFor(function() return see(c).watching end, 14)
	check("no product yet, so nothing is offered", c:GetAttribute("MayBuyLives") == nil and see(c).offer == nil)
	remote:FireClient(c, "sendLives", "More") task.wait(0.6)
	check("and asking for it does nothing", #offers == 0 and Lives.isOut(c))
	Shop.Lives.Id = 12345
	Lives.begin()
	check("offered while watching", waitFor(function() return see(c).offer == "3 more lives/10 Robux" end, 5), see(c).offer)
	check("not to those who live", see(a).offer == nil and a:GetAttribute("MayBuyLives") == nil)
	remote:FireClient(a, "sendLives", "More") task.wait(0.6)
	check("and they cannot ask", #offers == 0)
	remote:FireClient(c, "sendLives", "More")
	check("asking opens Roblox's window once", waitFor(function() return #offers == 1 end, 3) and offers[1] == c.Name .. "Lives" and Lives.isOut(c))
	check("the receipt is taken", pay(c, "first"))
	check("they come back with three lives", waitFor(function() return isBack(c) end, 12), Lives.getLives(c))
	task.wait(0.5)
	check("by the lift", c.Character:GetPivot().Position.Z < 960 and c.Character:GetPivot().Position.Y > 172, c.Character:GetPivot().Position)
	check("they see again", waitFor(function() return sees(c) end, 8))
	check("the others read it", waitFor(function() return heard(a, "has come back") end, 3))
	check("it was used up", Purchases.getSaved(c, "Lives") == 0 and see(c).offer == nil)
	check("the same receipt twice is only counted once", pay(c, "first") and (task.wait(0.5) or true) and Purchases.getSaved(c, "Lives") == 0)

	check("bought while alive is kept", pay(a) and waitFor(function() return Purchases.getSaved(a, "Lives") == 1 end, 3) and waitFor(function() return heard(a, "are saved for when you need them") end, 3))
	out(a)
	check("then it is already paid for", waitFor(function() return see(a).offer == "Use your 3 saved lives/Already paid for" end, 14), see(a).offer)
	local before = #offers
	remote:FireClient(a, "sendLives", "More")
	check("and used without paying again", waitFor(function() return isBack(a) end, 12) and #offers == before and Purchases.getSaved(a, "Lives") == 0)

	out(c)
	waitFor(function() return see(c).offer end, 14)
	check("a second time works", pay(c) and waitFor(function() return isBack(c) end, 12))
	task.wait(1)
	out(c)
	waitFor(function() return see(c).watching end, 14)
	check("a third time is not offered", see(c).offer == nil and c:GetAttribute("MayBuyLives") == nil)
	check("and if it is paid for anyway, it is kept", pay(c) and (task.wait(1.5) or true) and Lives.isOut(c) and Purchases.getSaved(c, "Lives") == 1)

	out(a) out(b)
	check("nobody left", waitFor(function() return see(a).buttons and see(b).title == "Nobody left." and see(c).title == "Nobody left." end, 16))
	check("offered there too, also to those who are not host", waitFor(function() return see(a).offer == "3 more lives/10 Robux, batteries stay in" and see(b).offer == see(a).offer end, 5) and see(c).offer == nil, `{see(a).offer} {see(b).offer} {see(c).offer}`)
	check("bought there", pay(b) and waitFor(function() return isBack(b) end, 12) and not Lives.isNobodyLeft())
	check("they see again", waitFor(function() return sees(b) end, 8))
	check("the others watch them", waitFor(function() local s, t = see(a), see(c) return s.watching and s.target == b.Name and not s.dark and s.title == "" and not s.buttons and t.watching and t.target == b.Name and not t.dark end, 8))
	check("with the mouse free", see(a).mode == "Classic")
	check("she can come again", waitFor(function() at(b, 0, 1060) Woman.appearAt(Vector3.new(0, 183, 1069)) Woman.notice(b) return waitFor(function() return Lives.getLives(b) == 2 end, 6) end, 25))
	Woman.hide() task.wait(5)
	out(b)
	waitFor(function() return see(a).buttons end, 16)
	remote:FireClient(a, "sendLives", "Again") task.wait(0.15)
	check("paid just as the host starts again: kept", pay(b) and waitFor(function() return isBack(a) and isBack(b) and isBack(c) end, 15) and Purchases.getSaved(b, "Lives") == 1)
	check("everyone sees", waitFor(function() return sees(a) and sees(b) and sees(c) end, 10))
	out(c)
	check("a new try, so it is offered again", waitFor(function() return see(c).offer == "Use your 3 saved lives/Already paid for" end, 14), see(c).offer)
	at(a, 0, 948) out(b)
	waitFor(function() return see(b).watching end, 14)
	_G.PurchaseShot = true
	remote:FireClient(a, "send", "CancelRun")
	check("back to the lobby", waitFor(function() local s = see(c) return s.title == "" and not s.dark and not s.watching and s.offer == nil end, 15))
	check("what was paid for is still there", Purchases.getSaved(c, "Lives") == 1 and Purchases.getSaved(b, "Lives") == 1)
end
task.spawn(function()
	local ok, problem = pcall(run)
	if not ok then check("finished: " .. tostring(problem), false) end
	table.insert(results, `{#results} checks, {failed} failed`)
	game:GetService("StudioTestService"):EndTest(table.concat(results, "\n"))
end)
task.delay(540, function() table.insert(results, "FAIL took too long") game:GetService("StudioTestService"):EndTest(table.concat(results, "\n")) end)
