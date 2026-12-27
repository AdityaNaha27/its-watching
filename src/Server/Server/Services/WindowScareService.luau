--!strict
-- The Observer at the bathroom window in room 1204, once the key is taken.
-- The server decides when he comes and when he goes. Each player's own device
-- draws him, and the first to get a proper look at him sends him away for all.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Window
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))
local ItemService = require(script.Parent:WaitForChild("ItemService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))

local WindowScareService = {}

local KEY = "Key1207"

local event: RemoteEvent
local glass: BasePart
-- Goes up at every reset, so an old visit knows to stop.
local run = 0
local isThere = false
local wasSeen = false

-- For the automatic tests.
function WindowScareService.isThere(): boolean
	return isThere
end

local function visit()
	if isThere then
		return
	end
	local this = run
	isThere = true
	wasSeen = false
	-- Nothing else may steal the moment.
	ScareService.keepQuiet(Config.LongestSeconds + Config.QuietAfter)
	task.wait(Config.After)
	if run ~= this then
		return
	end
	event:FireAllClients("Arrive", glass)
	task.wait(Config.ArriveSeconds)
	local latest = os.clock() + Config.LongestSeconds
	local nextTap = 0
	while run == this and not wasSeen and os.clock() < latest do
		if os.clock() >= nextTap then
			nextTap = os.clock() + Config.TapEvery
			InteractionService.playSound("GlassTap", glass)
		end
		task.wait(0.05)
	end
	if run ~= this then
		return
	end
	event:FireAllClients("Flee")
	task.wait(Config.StareSeconds + Config.FleeSeconds)
	if run == this then
		isThere = false
	end
end

local function onSeen(player: Player)
	local character = player.Character
	if not isThere or not character or not HotelService.isInside(player) then
		return
	end
	-- Only somebody who could really have seen him.
	if (character:GetPivot().Position - glass.Position).Magnitude < Config.SightDistance + 6 then
		wasSeen = true
	end
end

function WindowScareService.Init()
	local hotel = Workspace:WaitForChild("Hotel") :: any
	glass = hotel.Floor12.Rooms.Room1204Inside.BathWindow
	event = Instance.new("RemoteEvent")
	event.Name = "WindowEvent"
	event.Parent = ReplicatedStorage
	event.OnServerEvent:Connect(onSeen)
	ItemService.onFound(function(item)
		if item == KEY then
			visit()
		end
	end)
	HotelService.onReset(function()
		run += 1
		isThere = false
		wasSeen = false
		if #Players:GetPlayers() > 0 then
			event:FireAllClients("Clear")
		end
	end)
	ScareService.addShortcut("Window", "Observer at the window", visit)
end

return WindowScareService
