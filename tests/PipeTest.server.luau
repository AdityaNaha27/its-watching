-- Multiplayer test for the pipe puzzle in the hydro room. Start with "PipeTest" and 3 players.
-- Uses SessionTestClient.
local StudioTestService = game:GetService("StudioTestService")
if StudioTestService:GetTestArgs() ~= "PipeTest" then
	return
end
local ReplicatedStorage = game:GetService("ReplicatedStorage")
require(ReplicatedStorage.Shared.LobbyConfig).Travel.RideSeconds = 0.5
local Config = require(ReplicatedStorage.Shared.HotelConfig).Pipes
pcall(function() Config.HintAfter = 6 end)
local Rules = require(ReplicatedStorage.Shared.PipeRules)
local Real = require(script.Parent.Services.SessionService)
local Session = require(script.Parent.TestTeam)
local remote = Instance.new("RemoteEvent")
remote.Name = "SessionTestRemote"
remote.Parent = ReplicatedStorage

local results, fails, helloed, seen = {}, 0, 0, {}
local said = setmetatable({}, { __index = function(t, p) t[p] = {} return t[p] end })
remote.OnServerEvent:Connect(function(p, kind, a)
	if kind == "hello" then helloed += 1 elseif kind == "window" then seen[p] = a elseif kind == "said" then table.insert(said[p], a) end
end)
local function waitFor(f, t) local e = os.clock() + (t or 15) while not f() and os.clock() < e do task.wait(0.05) end return f() end
local function check(name, ok, detail)
	if not ok then fails += 1 end
	table.insert(results, `{if ok then "PASS" else "FAIL"} {name}{if ok then "" else " -> " .. tostring(detail)}`)
end
local function placed(p) return p.Character ~= nil and p.Character:GetAttribute("Placed") == true end
local function use(p, object) remote:FireClient(p, "use", object) task.wait(0.6) end
local function heard(p, text) for _, line in said[p] do if line:find(text, 1, true) then return true end end return false end
local function look(p) seen[p] = nil remote:FireClient(p, "pipes") waitFor(function() return seen[p] end, 4) return seen[p] or { turns = {} } end

local ok, err = pcall(function()
	Session.gather(3)
	assert(waitFor(function() return #Session.getPlayers() == 3 and helloed == 3 end, 60), "players did not join")
	local list = Session.getPlayers()
	local a, b, c = list[1], list[2], list[3]
	for i, p in list do if i > 1 then remote:FireClient(p, "send", "SetReady", true) end end
	waitFor(function() return Real.checkStart(a) == nil end, 20)
	remote:FireClient(a, "send", "StartRun")
	assert(waitFor(function() for _, p in list do if not placed(p) then return false end end return true end, 40), "no bodies")
	task.wait(9)
	local Pipes = require(script.Parent.Services.PipeService)
	local rooms = workspace.Hotel.Floor12.Rooms
	local panel, valve, bath = rooms.HydroInside.PipePanel, rooms.HydroInside.Valve, rooms.Room1204Inside.Bath
	local function at(p, x, z) p.Character:PivotTo(CFrame.new(x, 123, z)) task.wait(0.8) end
	local function same(p) local turns, board = look(p).turns, Pipes.getBoard() for i, cell in board do if turns[i] ~= cell.turn then return false end end return #turns == 25 end
	local random = Random.new(3)
	local broken, early, stuckWrong = 0, 0, 0
	for i = 1, 1500 do
		local board, answer = Rules.create(random)
		if #Rules.trace(board) > 0 then early += 1 end
		for _, piece in answer do
			local cell = board[piece.index]
			if cell.isStuck and not Rules.isRight(cell, piece.turn) then stuckWrong += 1 end
			cell.turn = piece.turn
		end
		if not select(2, Rules.trace(board)) then broken += 1 end
		if i % 100 == 0 then task.wait() end
	end
	check("1500 boards can all be solved", broken == 0 and stuckWrong == 0, `{broken} {stuckWrong}`)
	check("and all start dry", early == 0, early)

	at(a, -56, 986) at(b, -56, 984) at(c, 65.4, 1036.9)
	use(a, panel)
	check("left alone before the key is seen", heard(a, "better not touch that") and not look(a).open)
	use(c, bath)
	use(a, panel)
	check("the panel opens for whoever uses it", look(a).open and not look(b).open)
	use(b, panel)
	check("and for nobody else meanwhile", heard(b, "is working on the pipes") and not look(b).open)
	local board, answer = Pipes.getBoard()
	check("everyone sees the same pipes", same(a) and same(b) and same(c))
	local first = answer[1].index
	local before = board[first].turn
	remote:FireClient(b, "cheatPipe", first)
	task.wait(0.5)
	check("someone else cannot turn them", board[first].turn == before)
	local stuck for i, cell in board do if cell.isStuck then stuck = i end end
	before = board[stuck].turn
	remote:FireClient(a, "cheatPipe", stuck) remote:FireClient(a, "cheatPipe", 99) remote:FireClient(a, "cheatPipe", 0 / 0) remote:FireClient(a, "cheatPipe", "x")
	task.wait(0.5)
	check("a stuck piece never turns, and nonsense does nothing", board[stuck].turn == before)
	remote:FireClient(a, "turnPipe", first)
	check("one tap lets the water in", waitFor(function() return #Rules.trace(board) > 0 end, 3))
	check("and everyone sees it turn", waitFor(function() return same(a) and same(b) and same(c) end, 4))
	-- Quick fingers.
	local second = answer[2].index
	for _ = 1, 9 do remote:FireClient(a, "turnPipe", second) end
	task.wait(1)
	check("quick taps end up the same for everyone", same(a) and same(b) and same(c))
	at(a, -48, 1010)
	check("walking off closes it", waitFor(function() return not look(a).open end, 5))
	use(b, panel)
	check("a teammate takes over where it was left", look(b).open and same(b))
	use(b, valve)
	check("the wheel stays stuck", heard(b, "no water reaching it") and heard(c, "Fix the pipes"))
	for _, piece in answer do
		local cell = board[piece.index]
		while not Rules.isRight(cell, piece.turn) do
			local was = cell.turn
			remote:FireClient(b, "turnPipe", piece.index)
			if not waitFor(function() return cell.turn ~= was end, 2) then error("a piece did not turn") end
		end
	end
	check("water reaches the wheel", waitFor(Pipes.isSolved, 3))
	check("everyone is told", waitFor(function() return heard(a, "got the water running") and heard(c, "got the water running") end, 5))
	check("it closes by itself, and stays as it is", waitFor(function() return not look(b).open end, 6) and not panel:HasTag("Interactable"))
	use(b, valve)
	check("and the wheel turns", waitFor(function() return heard(a, "opened the drain valve") end, 6))

	remote:FireClient(a, "send", "CancelRun")
	check("a new shift has new pipes", waitFor(function() return not Pipes.isSolved() and panel:HasTag("Interactable") and Pipes.getBoard() ~= board end, 25))
	task.wait(2)
end)
if not ok then check("test ran to the end", false, err) end
if fails > 0 then
	local history = game:GetService("LogService"):GetLogHistory()
	for i = math.max(1, #history - 12), #history do table.insert(results, "log: " .. history[i].message) end
end
StudioTestService:EndTest(`{fails} failed. {#results} lines\n` .. table.concat(results, "\n"))
