-- "Jumpscare everyone". Three players. Nothing is really bought.
if game:GetService("StudioTestService"):GetTestArgs() ~= "SentScareTest" then return end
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
	local Purchases, Sent, Config = require(Services.PurchaseService), require(Services.SentScareService), require(RS.Shared.ScareConfig).SentScare
	local Shop = require(RS.Shared.ShopConfig)
	local event = RS.SentScareEvent
	local offers = {}
	Purchases.offer = function(p, name) table.insert(offers, p.Name .. name) end
	local function look(p) feeds[p] = nil remote:FireClient(p, "sent") waitFor(function() return feeds[p] end, 4) return feeds[p] or {} end
	local number = 0
	local function pay(p) number += 1 return Purchases.pretendReceipt(p, "Jumpscare", `scare{number}`) end
	local function send(p, ...) remote:FireClient(p, "sendSent", ...) end
	-- Waits until it is on someone's screen.
	local function comes(p, seconds) return waitFor(function() return look(p).on == true end, seconds) end
	local function ready() event:SetAttribute("ReadyAt", 0) end

	-- At the start of a shift.
	Shop.Jumpscare.Id = 54321
	task.wait(1.5)
	check("not offered before they have met him", event:GetAttribute("Open") == false and not look(a).send)
	send(a, "Send") task.wait(0.5)
	check("nor can it be asked for", #offers == 0)

	waitFor(function() require(Services.FloorThirteenService).jumpToEnd() return require(Services.LiftService).getStop() == "Floor13" end, 20) task.wait(4)
	require(Services.WallPhoneService).openGate()
	Lives.begin()
	at(a, 0, 948) at(b, 1, 951) at(c, 0.5, 985)
	check("offered now", waitFor(function() return event:GetAttribute("Open") == true end, 4))
	task.wait(0.6)
	remote:FireClient(a, "menuKey") task.wait(0.5)
	check("in the menu, with the price and for how many, and the switch", waitFor(function() local s = look(a) return s.send and s.switch and s.note == "30 Robux, scares 2 people" end, 3), look(a).note)
	remote:FireClient(a, "menuKey")
	send(a, "Send")
	check("asks Roblox for the money", waitFor(function() return #offers == 1 end, 3) and offers[1] == a.Name .. "Jumpscare")
	task.wait(1)
	check("and nothing comes before it is paid", not look(b).on)

	-- The Woman in White is out looking for them.
	Woman.appearAt(Vector3.new(0, 183, 1060)) Woman.setAway(false)
	task.wait(5)
	-- One of them has the menu open, so he cannot come running at that one.
	remote:FireClient(b, "menuKey")
	local usual = look(c)
	check("paid", pay(a))
	check("the buyer is told", waitFor(function() return heard(a, "It is on its way") end, 3) and not heard(b, "on its way"))
	task.wait(3.5)
	check("not at once", not look(b).on and not look(c).on)
	local begun = os.clock()
	check("it comes", comes(b, 16))
	local stillAt = Woman.getState().at
	check("for the other one as well", look(c).on)
	local s = look(a)
	check("not for the buyer", not s.on and not s.stage and (s.away or 99) < 3, s.away)
	check("with a window open their view is borrowed", waitFor(function() local v = look(b) return (v.away or 0) > 500 and v.stage end, 3))
	check("the menu is out of the way", waitFor(function() return look(b).menu == false end, 2))
	local there = look(c)
	check("in the corridor he comes to them", there.on and there.away < 3 and there.stage, there.away)
	check("the lights go out for them alone", waitFor(function() return look(c).lit < usual.lit end, 8) and look(a).lit == usual.lit, usual.lit)
	local hasText = {}
	check("who did it", waitFor(function() for _, p in { b, c } do if look(p).text == `{a.DisplayName} scared you` then hasText[p] = true end end return hasText[b] and hasText[c] end, 18), look(c).text)
	check("they get their view back", waitFor(function() local v, w = look(b), look(c) return not v.on and not v.stage and v.away < 3 and v.menu and v.view == "Custom" and not w.on and not w.stage and w.away < 3 end, 9))
	local after = look(c)
	check("the lights and the others are back", after.lit == usual.lit and after.seen == usual.seen, `{after.lit}/{usual.lit} {after.seen}/{usual.seen}`)
	check("she has not moved", (Woman.getState().at - stillAt).Magnitude < 0.05 and Woman.getState().isHere, (Woman.getState().at - stillAt).Magnitude)
	check("nobody lost anything", Lives.getLives(b) == 3 and Lives.getLives(c) == 3 and placed(b))
	check("the buyer hears how many", heard(a, "You scared 2 people"))
	check("it was used up", Purchases.getSaved(a, "Jumpscare") == 0)
	check("then she goes on", waitFor(function() return Woman.getState().speed > 1 end, 25))

	-- Again too soon.
	local before = #offers
	send(a, "Send") task.wait(0.6)
	check("not again at once", #offers == before)
	check("paid anyway is kept", pay(b) and waitFor(function() return heard(b, "Send it from the menu") end, 3) and Purchases.getSaved(b, "Jumpscare") == 1)
	waitFor(function() return look(b).note ~= nil end, 2)

	-- Someone does not want it. The wait is skipped by changing the clock it uses.
	send(c, "Off", true)
	check("the switch is kept", waitFor(function() return c:GetAttribute("NoSentScares") == true end, 3))
	Woman.hide() Woman.setAway(true)
	local left = event:GetAttribute("ReadyAt") - workspace:GetServerTimeNow()
	check("about a minute and a half between them", left > 40 and left < 100, left)
	task.wait(left + 0.5)
	-- This time he comes to a wardrobe.
	local spot = workspace.Hotel.Floor13.HidingSpots.HidingSpot10
	a.Character:PivotTo(CFrame.new(50.2, 183, 1052)) task.wait(2)
	remote:FireClient(a, "use", spot)
	check("someone hides", waitFor(function() return a.Character:GetAttribute("Hiding") == "HidingSpot10" end, 5)) task.wait(3)
	local closed = spot.Door:GetPivot()
	said[b] = {}
	send(b, "Send")
	check("sent from the menu, already paid", waitFor(function() return heard(b, "It is on its way") end, 3) and #offers == before)
	check("only who wants it", comes(a, 18) and not look(c).on and not look(b).on)
	check("he opens the door, for them alone", waitFor(function() return (look(a).door.Position - closed.Position).Magnitude > 0.01 or look(a).door.LookVector:Dot(closed.LookVector) < 0.9 end, 8) and spot.Door:GetPivot() == closed and look(b).door.LookVector:Dot(closed.LookVector) > 0.999)
	check("says one name", waitFor(function() return heard(b, `You scared {a.DisplayName}`) end, 3))
	task.wait(9)
	local now = look(a)
	check("the door is shut again and they are still in there", now.door.LookVector:Dot(closed.LookVector) > 0.999 and not now.on and now.away < 3 and a.Character:GetAttribute("Hiding") == "HidingSpot10", now.away)
	task.wait(4)

	-- In the middle of a chase it waits.
	send(c, "Off", false)
	left = event:GetAttribute("ReadyAt") - workspace:GetServerTimeNow()
	task.wait(left + 0.5)
	Woman.isBusy = function() return true end
	pay(c)
	task.wait(17)
	check("it waits while she is after someone", not look(a).on and not look(b).on and Purchases.getSaved(c, "Jumpscare") == 1)
	check("nobody else can send one meanwhile", event:GetAttribute("OnItsWay") == true)
	Woman.isBusy = function() return false end
	check("and comes when it is over", comes(a, 4))
	task.wait(1)
	remote:FireClient(a, "send", "CancelRun")
	check("the end of the shift cuts it short", waitFor(function() local v = look(a) return not v.on and not v.stage end, 8))
end
task.spawn(function()
	local ok, problem = pcall(run)
	if not ok then check("finished: " .. tostring(problem), false) end
	table.insert(results, `{#results} checks, {failed} failed`)
	game:GetService("StudioTestService"):EndTest(table.concat(results, "\n"))
end)
task.delay(700, function() table.insert(results, "FAIL took too long") game:GetService("StudioTestService"):EndTest(table.concat(results, "\n")) end)
