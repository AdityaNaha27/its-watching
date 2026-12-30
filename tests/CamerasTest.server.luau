-- Multiplayer test for looking through the office cameras, and the jumpscare on them. Start with "CamerasTest" and 3 players.
-- Uses TestTeam and CamerasTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "CamerasTest" then return end
local R = game:GetService("ReplicatedStorage")
require(R.Shared.LobbyConfig).Travel.RideSeconds = 0.5
local Real = require(script.Parent.Services.SessionService)
local Session = require(script.Parent.TestTeam)
local remote = Instance.new("RemoteEvent") remote.Name = "CamerasTestRemote" remote.Parent = R
local results, fails, hello = {}, 0, 0
local said, state = {}, {}
remote.OnServerEvent:Connect(function(p, kind, a)
	said[p] = said[p] or {}
	if kind == "hello" then hello += 1 elseif kind == "said" then table.insert(said[p], a) elseif kind == "state" then state[p] = a end
end)
local function waitFor(f, t) local e = os.clock() + (t or 15) while not f() and os.clock() < e do task.wait(0.03) end return f() end
local function check(name, ok, detail) if not ok then fails += 1 end table.insert(results, `{if ok then "PASS" else "FAIL"} {name}{if ok then "" else " -> " .. tostring(detail)}`) end
local function placed(p) return p.Character ~= nil and p.Character:GetAttribute("Placed") == true end
local function use(p, object) remote:FireClient(p, "use", object) task.wait(0.5) end
local function heard(p, text) for _, line in said[p] do if line:find(text, 1, true) then return true end end return false end
local function at(p, x, y, z) p.Character:PivotTo(CFrame.new(x, y, z)) task.wait(0.8) end
local ok, err = pcall(function()
	Session.gather(3)
	assert(waitFor(function() return #Session.getPlayers() == 3 and hello == 3 end, 60), "players did not join")
	local list = Session.getPlayers()
	local a, b, c = list[1], list[2], list[3]
	local function start()
		for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
		waitFor(function() return Real.checkStart(a) == nil end, 20)
		remote:FireClient(a, "send", "StartRun")
		assert(waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 40), "no bodies")
		task.wait(3)
	end
	local hotel = workspace.Hotel
	local seven, office, store = hotel.Floor7, hotel.Office, hotel.GroundFloor.Storeroom
	local desk, phone = office.MonitorDesk, office.Props.Phone
	local Scares = require(script.Parent.Services.ScareService)
	local function mend(p)
		at(p, 20.5, 3.1, 982) use(p, store.StoreroomKey) at(p, 37, 3.1, 982) use(p, store.Door) at(p, 50.6, 3.1, 980) use(p, store.SpareFuse)
		at(p, -1, 63.1, 1007) use(p, seven.FuseBox)
	end
	start()
	Scares.setPaused(true)
	at(a, -8.4, -16.9, 992.5) at(b, -5.5, -16.9, 993)
	check("it cannot happen before the fuse", not Scares.trigger("OfficeFromBehind"))
	use(a, desk)
	check("the first look moves the view in, with a way out", waitFor(function() return state[a].open and state[a].exit and state[a].held end, 3) and not state[a].locked)
	check("only for the one who asked", not state[b].open and not state[b].held)
	use(b, desk)
	check("a teammate can look at the same time", waitFor(function() return state[b].open end, 3))
	remote:FireClient(b, "leave")
	check("leaving lets them walk again", waitFor(function() return not state[b].open and not state[b].held end, 3))
	remote:FireClient(a, "leave")
	check("everyone hears that camera B is dead", waitFor(function() return heard(a, "Camera B has no signal") and heard(b, "Camera B has no signal") and heard(c, "Camera B has no signal") end, 6))
	mend(c)
	check("the fuse is in, and nothing happens by itself", seven.Cameras.CameraB:GetAttribute("CameraLive") == true)
	task.wait(5)
	check("not until somebody looks", Scares.getActive() == nil and not state[a].him and not state[b].him)
	at(c, 0, 3.1, 960)
	local t0 = os.clock()
	remote:FireClient(a, "use", desk)
	check("the one who looks is held, with no way out", waitFor(function() return state[a].open and state[a].locked and state[a].held end, 2) and not state[a].exit)
	remote:FireClient(a, "leave") task.wait(0.4)
	check("and cannot step back", state[a].open and state[a].held)
	check("a calm moment first", not state[a].him and not state[a].face)
	check("he appears for both at the desk", waitFor(function() return state[a].him and state[b].him end, 3) and not state[c].him, os.clock() - t0)
	check("the office music has broken off", office:GetAttribute("MusicOver") == true)
	check("the teammate stays free", not state[b].held and not state[b].open)
	check("his face, for both", waitFor(function() return state[a].face and state[b].face end, 5) and not state[c].face)
	local took = os.clock() - t0
	check("about five seconds after looking", took > 4.6 and took < 5.8, took)
	check("somebody far away hears the laugh", waitFor(function() return state[c].laugh end, 3) and not state[a].laugh and not state[b].laugh)
	at(c, -11, -16.9, 993) use(c, desk)
	check("a latecomer has to wait", heard(c, "Somebody is at the cameras") and not state[c].open)
	check("then they are let go", waitFor(function() return not state[a].open and not state[a].held end, 5))
	check("and the office music comes back", waitFor(function() return office:GetAttribute("MusicOver") == nil end, 8))
	check("and the phone rings", waitFor(function() return phone:HasTag("Interactable") end, 12))
	use(a, desk)
	check("later looks are normal again", waitFor(function() return state[a].open and state[a].exit end, 3) and not state[a].locked and Scares.getActive() == nil)
	-- Ending the shift from there must let go of them.
	remote:FireClient(a, "send", "CancelRun")
	waitFor(function() for _, p in list do if p.Character then return false end end return true end, 30)
	task.wait(4)
	check("the end of a shift closes it", not state[a].open and not state[a].locked)
	check("and the music is back for the next one", office:GetAttribute("MusicOver") == nil)

	-- Second shift: B is already watching when the fuse goes in, then quits.
	start()
	Scares.setPaused(true)
	at(b, -8.4, -16.9, 992.5) use(b, desk) at(a, 0, 3.1, 960)
	mend(c)
	check("somebody already watching gets it too", waitFor(function() return state[b].locked end, 7))
	task.wait(2.4)
	b:Kick("test")
	check("if they quit, it waits for the next one", waitFor(function() return Scares.getActive() == nil end, 5))
	task.wait(4)
	check("and the phone stays quiet", not phone:HasTag("Interactable"))
	at(a, -8.4, -16.9, 992.5) use(a, desk)
	check("the next one meets him", waitFor(function() return state[a].face end, 8))
	check("and the phone rings then", waitFor(function() return phone:HasTag("Interactable") end, 15) and not state[a].held)
end)
if not ok then check("test ran to the end", false, err) end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
