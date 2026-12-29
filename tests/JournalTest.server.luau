-- Multiplayer test for papers and the shared journal. Start with "JournalTest" and 3 players.
-- Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "JournalTest" then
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
	if kind == "hello" then helloed += 1 elseif kind == "hands" then seen[p] = a elseif kind == "journal" then feeds[p] = a elseif kind == "said" then table.insert(said[p], a) end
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

	local hotel = workspace.Hotel
	local ground = hotel.GroundFloor
	local function at(p, x, y, z) p.Character:PivotTo(CFrame.new(x, y, z)) task.wait(0.7) end
	local function journal(p) feeds[p] = nil remote:FireClient(p, "journal") waitFor(function() return feeds[p] end, 6) return feeds[p] or {} end
	local function job(p) return (journal(p).state or {}).job or "" end
	local function jobIs(text) return waitFor(function() for _, p in list do if not job(p):find(text, 1, true) then return false end end return true end, 6) end

	check("everyone's journal starts with the receptionist", waitFor(function() return jobIs("receptionist") end, 20))

	at(b, 18.6, 3.1, 990.4)
	at(c, 0, 3.1, 950)
	use(b, ground.Reception.PaperComplaint)
	task.wait(0.4)
	local Documents = require(game:GetService("ReplicatedStorage").Shared.Documents)
	local page = journal(b)
	check("the reader sees the page", page.open and page.title == "Guest complaint form" and page.picture == `rbxassetid://{Documents.Complaint.Picture}`, page.title)
	check("nobody else has it put in front of them", not journal(a).open and not journal(c).open)
	check("the team hears about it", heard(a, "found a guest complaint") and heard(c, "found a guest complaint"))
	check("it is in everyone's journal", #journal(a).state.papers == 1 and #journal(c).state.papers == 1 and journal(c).state.papers[1].by == b.DisplayName)

	at(a, 18.6, 3.1, 990.4)
	said[c] = {}
	use(a, ground.Reception.PaperComplaint)
	task.wait(0.4)
	check("a teammate can read the same one", journal(a).open)
	check("but it is only news once", #journal(a).state.papers == 1 and not heard(c, "guest complaint"))

	at(c, 18.6, 3.1, 985)
	use(c, ground.Storeroom.StoreroomKey)
	check("key items are listed with who found them", waitFor(function() local i = journal(a).state.items return #i == 1 and i[1].name == "storeroom key" and i[1].by == c.DisplayName end, 5))
	check("a page stays open when news arrives", journal(b).open and journal(b).title == "Guest complaint form")

	at(c, 19, 3.1, 989)
	use(c, ground.Receptionist)
	check("the job moves on after she has spoken", waitFor(function() return jobIs("Check the monitors") end, 18))
	at(c, -8.4, -16.9, 992.5)
	use(c, hotel.Office.MonitorDesk)
	check("then to floor 7", jobIs("lift up to floor 7"))
	at(c, -1, 63.1, 1007)
	use(c, hotel.Floor7.FuseBox)
	check("then to the storeroom, and where its key is", jobIs("key is kept at the front desk"))
	at(c, 50.6, 3.1, 980)
	use(c, ground.Storeroom.PaperRepairNote)
	use(c, ground.Storeroom.SpareFuse)
	check("then to fitting the fuse", jobIs("fit it in the fuse box"))
	at(c, -1, 63.1, 1007)
	use(c, hotel.Floor7.FuseBox)
	check("and then it is done", jobIs("working again"))

	for name, place in { GuardLog = { hotel.Office, -5.3, -16.9, 992.6 }, Letter = { hotel.Floor7, 15.6, 63.1, 971 }, Housekeeping = { ground.StaffRoom, 22.6, 3.1, 942 }, Newspaper = { ground.ElectricalRoom, 42.4, 3.1, 934 } } do
		at(c, place[2], place[3], place[4])
		use(c, place[1]["Paper" .. name])
	end
	at(c, -5.6, -16.9, 992)
	use(c, hotel.Office.PaperGuardLog)
	task.wait(0.4)
	check("the log opens as its own page", journal(c).open and journal(c).title == Documents.GuardLog.Title and journal(c).picture == `rbxassetid://{Documents.GuardLog.Picture}`, journal(c).picture)
	check("all six papers can be reached and read", #journal(a).state.papers == 6, #journal(a).state.papers)

	local old = c.Character
	c.Character.Humanoid.Health = 0
	waitFor(function() return c.Character ~= old and placed(c) end, 20)
	task.wait(1)
	check("someone who falls keeps the journal", #journal(c).state.papers == 6 and #journal(c).state.items == 2)

	remote:FireClient(a, "send", "CancelRun")
	check("closed and empty afterwards", waitFor(function() for _, p in list do local j = journal(p) if j.open or j.busy or #j.state.papers > 0 or #j.state.items > 0 then return false end end return true end, 20))
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 12), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
