--!strict
-- Remembers between visits who has asked for less flashing. The choice itself
-- only changes what that player sees. If saving is unavailable it lasts until
-- they close the game.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local STORE_NAME = "FlashingPreferences"
local SAVED = "ReduceFlashing"
-- Pressing the button over and over is saved once.
local SETTLE_SECONDS = 3

local FlashingService = {}

local waiting: { [Player]: boolean } = {}

local function keyFor(player: Player): string
	return `User_{player.UserId}`
end

local function load(player: Player)
	if RunService:IsStudio() then
		return
	end
	for attempt = 1, 3 do
		local read, saved = pcall(function()
			return DataStoreService:GetDataStore(STORE_NAME):GetAsync(keyFor(player))
		end)
		if read then
			-- A choice made while this was loading counts for more.
			if type(saved) == "boolean" and player:GetAttribute(SAVED) == nil then
				player:SetAttribute(SAVED, saved)
			end
			return
		end
		warn(`[Flashing] Load attempt {attempt}: {saved}`)
		task.wait(attempt * 2)
	end
end

local function save(player: Player)
	local reduced = player:GetAttribute(SAVED)
	if RunService:IsStudio() or type(reduced) ~= "boolean" then
		return
	end
	local saved, message = pcall(function()
		DataStoreService:GetDataStore(STORE_NAME):SetAsync(keyFor(player), reduced, { player.UserId })
	end)
	if not saved then
		warn(`[Flashing] Save: {message}`)
	end
end

function FlashingService.Init()
	local event = Instance.new("RemoteEvent")
	event.Name = "FlashingEvent"
	event.Parent = ReplicatedStorage
	event.OnServerEvent:Connect(function(player: Player, reduced: unknown)
		if type(reduced) ~= "boolean" then
			return
		end
		player:SetAttribute(SAVED, reduced)
		if waiting[player] then
			return
		end
		waiting[player] = true
		task.delay(SETTLE_SECONDS, function()
			if waiting[player] then
				waiting[player] = nil
				save(player)
			end
		end)
	end)
end

function FlashingService.Start()
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(function(player)
		if waiting[player] then
			waiting[player] = nil
			save(player)
		end
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
end

return FlashingService
