--!strict
-- The Observer at the bathroom window in room 1204, once the key is taken.
-- The server decides when he comes and when he goes. Each player's own device
-- draws him, and the first to get a proper look at him sends him away for all.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Window
local HotelService = require(script.Parent:WaitForChild("HotelService"))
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
-- Who has the window in view at this moment, by their own device's word.
local watching: { [Player]: boolean } = {}

-- For the automatic tests.
function WindowScareService.isThere(): boolean
	return isThere
end

local function isWatched(): boolean
	for player in watching do
		if player.Parent and HotelService.isInside(player) then
			return true
		end
	end
	return false
end

-- Also for the automatic tests.
function WindowScareService.visit()
	if isThere then
		return
	end
	local this = run
	isThere = true
	wasSeen = false
	table.clear(watching)
	event:FireAllClients("Watch", glass)
	-- The floor's music stops dead. FloorSoundController hears of it here.
	local floor = (Workspace :: any).Hotel.Floor12
	floor:SetAttribute("Mood", "Silent")
	-- Nothing else may steal the moment.
	ScareService.keepQuiet(Config.LongestSeconds + Config.QuietAfter)
	task.wait(Config.After)
	if run ~= this then
		return
	end
	local patience = os.clock() + Config.WatchedSeconds
	while run == this and isWatched() and os.clock() < patience do
		task.wait(0.05)
	end
	if run ~= this then
		return
	end
	local isDrop = isWatched()
	event:FireAllClients("Arrive", glass, isDrop)
	if isDrop then
		wasSeen = true
		task.wait(Config.DropSeconds)
	else
		task.wait(Config.ArriveSeconds)
	end
	local latest = os.clock() + Config.LongestSeconds
	local nextTap = 0
	while run == this and not wasSeen and os.clock() < latest do
		if os.clock() >= nextTap then
			nextTap = os.clock() + Config.TapEvery
			event:FireAllClients("Tap", glass)
		end
		task.wait(0.05)
	end
	if run ~= this then
		return
	end
	event:FireAllClients("Flee")
	task.wait(Config.StareSeconds + Config.FleeSeconds)
	if run ~= this then
		return
	end
	isThere = false
	-- Once he has crossed the roof and laughed.
	task.wait(Config.MusicBackAfter)
	if run == this and floor:GetAttribute("Mood") == "Silent" then
		floor:SetAttribute("MoodSince", Workspace:GetServerTimeNow())
		floor:SetAttribute("Mood", nil)
	end
end

local function onEvent(player: Player, action: any, isLooking: any)
	if action == "Looking" then
		watching[player] = if isLooking == true then true else nil
		return
	end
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
	event.OnServerEvent:Connect(onEvent)
	ItemService.onFound(function(item)
		if item == KEY then
			WindowScareService.visit()
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		watching[player] = nil
	end)
	HotelService.onReset(function()
		run += 1
		isThere = false
		wasSeen = false
		if #Players:GetPlayers() > 0 then
			event:FireAllClients("Clear")
		end
	end)
	ScareService.addShortcut("Window", "Observer at the window", WindowScareService.visit)
end

return WindowScareService
