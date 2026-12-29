--!strict
-- The broken pipes beside the drain wheel in the hydro room. Until water
-- reaches the wheel, it will not turn. One player works the panel, and everyone
-- sees the pieces move on the wall. The rules are in Shared.PipeRules, and
-- PipePuzzleController draws it.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("HotelConfig")).Pipes
local PipeRules = require(Shared:WaitForChild("PipeRules"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))

local PipeService = {}

local TAG = "Interactable"

type Gauge = { needle: BasePart, home: CFrame, middle: Vector3 }

local event: RemoteEvent
local panel: Model
local screen: BasePart
local gauges: { Gauge } = {}
local random = Random.new()
local solvedListeners: { (player: Player) -> () } = {}

-- Goes up at every reset.
local run = 0
local board: { PipeRules.Cell } = {}
local answer: { { index: number, turn: number } } = {}
local isReady = false
local isSolved = false
-- Whoever is at the panel, and when they came or last got the water further.
local worker: Player? = nil
local progressAt = 0
local furthest = 0
local lastTurn = 0

-- Calls the listener with whoever finished it, once the water has arrived.
function PipeService.onSolved(listener: (player: Player) -> ())
	table.insert(solvedListeners, listener)
end

function PipeService.isSolved(): boolean
	return isSolved
end

-- Before this nobody knows what the pipes are for, and they are left alone.
function PipeService.setReady()
	isReady = true
end

-- For the automatic tests.
function PipeService.getBoard(): ({ PipeRules.Cell }, { { index: number, turn: number } })
	return board, answer
end

local function sendState(player: Player?)
	local state = { cells = board, isSolved = isSolved }
	if player then
		event:FireClient(player, "State", state)
	else
		event:FireAllClients("State", state)
	end
end

local function setGauges(part: number)
	for _, gauge in gauges do
		gauge.needle.CFrame = CFrame.new(gauge.middle)
			* CFrame.Angles(math.rad(Config.GaugeDegrees * part), 0, 0)
			* CFrame.new(-gauge.middle)
			* gauge.home
	end
end

local function release()
	local player = worker
	worker = nil
	if player and player.Parent then
		event:FireClient(player, "Close")
	end
end

-- The needles jump up, tremble and settle.
local function raiseGauges(this: number)
	local begun = os.clock()
	while run == this do
		local seconds = os.clock() - begun
		local part = 1 - math.exp(-seconds * 3) * math.cos(seconds * 16)
		setGauges(part)
		if seconds > 2.2 then
			setGauges(1)
			return
		end
		RunService.Heartbeat:Wait()
	end
end

local function finish(player: Player, length: number)
	local this = run
	isSolved = true
	CollectionService:RemoveTag(panel, TAG)
	-- The water runs the whole way first.
	task.wait(length * Config.FillSeconds + 0.5)
	if run ~= this then
		return
	end
	InteractionService.playSound("PipeRush", screen)
	InteractionService.playEverywhere("PipeGroan")
	task.spawn(raiseGauges, this)
	for _, listener in solvedListeners do
		task.spawn(listener, player)
	end
	task.wait(Config.LookSeconds)
	if run == this then
		release()
	end
end

local function turn(player: Player, index: unknown)
	if player ~= worker or isSolved or type(index) ~= "number" then
		return
	end
	local cell = board[index]
	if not cell then
		return
	end
	local now = os.clock()
	if cell.kind == "Blank" or cell.isStuck or now - lastTurn < Config.TurnEvery then
		-- Their screen has already turned it, so it is put right.
		event:FireClient(player, "Turned", index, cell.turn)
		return
	end
	lastTurn = now
	cell.turn = (cell.turn + 1) % 4
	-- Not to the one who turned it. They may be a turn further by now.
	for _, other in Players:GetPlayers() do
		if other ~= player then
			event:FireClient(other, "Turned", index, cell.turn)
		end
	end
	local wet, isThrough = PipeRules.trace(board)
	if #wet > furthest then
		furthest = #wet
		progressAt = now
	end
	if isThrough then
		finish(player, #wet)
	end
end

local function use(player: Player)
	if isSolved then
		return
	elseif not isReady then
		InteractionService.say(player, "Oops, better not touch that")
	elseif worker == player then
		event:FireClient(player, "Open")
	elseif worker then
		InteractionService.say(player, `{worker.DisplayName} is working on the pipes`)
	else
		worker = player
		progressAt = os.clock()
		event:FireClient(player, "Open")
	end
end

-- The next piece that has to be turned, for someone who is stuck.
local function getHint(): number?
	for _, piece in answer do
		local cell = board[piece.index]
		if not PipeRules.isRight(cell, piece.turn) then
			return piece.index
		end
	end
	return nil
end

local function watch()
	while true do
		task.wait(0.4)
		local player = worker
		if player and not isSolved then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local isHere = HotelService.isInside(player)
				and character
				and humanoid
				and humanoid.Health > 0
				and (character:GetPivot().Position - screen.Position).Magnitude < Config.LeaveDistance
			if not isHere then
				release()
			elseif os.clock() - progressAt > Config.HintAfter then
				progressAt += Config.HintEvery
				local index = getHint()
				if index then
					event:FireAllClients("Rattle", index)
				end
			end
		end
	end
end

local function reset()
	run += 1
	release()
	isReady, isSolved = false, false
	furthest = 0
	board, answer = PipeRules.create(random)
	setGauges(0)
	CollectionService:AddTag(panel, TAG)
	sendState()
end

function PipeService.Init()
	event = Instance.new("RemoteEvent")
	event.Name = "PipeEvent"
	event.Parent = ReplicatedStorage
	local room = (Workspace:WaitForChild("Hotel") :: any).Floor12.Rooms.HydroInside
	panel = room.PipePanel
	screen = panel:FindFirstChild("Screen") :: BasePart
	-- Every needle turns about the middle of the nearest gauge.
	for _, needle in room.Plumbing:GetChildren() do
		if needle.Name == "Needle" then
			for _, dial in room.Plumbing:GetChildren() do
				if dial.Name == "Gauge" and (dial.Position - needle.Position).Magnitude < 1 then
					table.insert(gauges, { needle = needle, home = needle.CFrame, middle = dial.Position })
				end
			end
		end
	end
	InteractionService.register("PipePanel", use)
	event.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
		if action == "Turn" then
			turn(player, value)
		elseif action == "Leave" and player == worker then
			worker = nil
		elseif action == "Ready" then
			sendState(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		if player == worker then
			worker = nil
		end
	end)
	HotelService.onReset(reset)
	ScareService.addShortcut("FixPipes", "Fix the pipes in the hydro room", function(player)
		if not isSolved then
			for _, piece in answer do
				board[piece.index].turn = piece.turn
			end
			sendState()
			finish(player, 0)
		end
	end)
	reset()
end

function PipeService.Start()
	task.spawn(watch)
end

return PipeService
