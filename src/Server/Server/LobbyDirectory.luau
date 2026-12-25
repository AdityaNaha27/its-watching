--!strict
-- A shared list of every open lobby and who is in it, so players in different
-- servers can find each other. Each server refreshes its own entry, and an
-- entry disappears by itself if its server stops.

local MemoryStoreService = game:GetService("MemoryStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig")).Directory
local TeleportGateway = require(script.Parent:WaitForChild("TeleportGateway"))

export type Person = {
	userId: number,
	name: string,
}

export type Lobby = {
	destination: TeleportGateway.Destination,
	phase: string,
	people: { Person },
}

local LobbyDirectory = {}

local map = MemoryStoreService:GetSortedMap(if RunService:IsStudio() then "StudioLobbies" else "Lobbies")
local cache: { Lobby } = {}
local cachedAt = -math.huge
local testLobbies: { Lobby }? = nil

local function ownKey(): string
	return TeleportGateway.getCurrent().id
end

function LobbyDirectory.publish(phase: string, people: { Person })
	local lobby: Lobby = { destination = TeleportGateway.getCurrent(), phase = phase, people = people }
	local saved, message = pcall(function()
		if #people == 0 then
			map:RemoveAsync(ownKey())
		else
			map:SetAsync(ownKey(), lobby, Config.ExpireSeconds, os.time())
		end
	end)
	if not saved then
		warn(`[Directory] Publish: {message}`)
	end
end

-- Yields. Returns every lobby but this one, or nil if the list is unavailable.
function LobbyDirectory.list(): { Lobby }?
	if testLobbies then
		return testLobbies
	end
	if os.clock() - cachedAt < Config.CacheSeconds then
		return cache
	end

	local read, entries = pcall(function()
		return map:GetRangeAsync(Enum.SortDirection.Descending, Config.MaxLobbies)
	end)
	if not read then
		warn(`[Directory] List: {entries}`)
		return nil
	end

	local lobbies = {}
	for _, entry in entries do
		if entry.key ~= ownKey() and type(entry.value) == "table" then
			table.insert(lobbies, entry.value)
		end
	end
	cache = lobbies
	cachedAt = os.clock()
	return lobbies
end

function LobbyDirectory.setTestLobbies(lobbies: { Lobby }?)
	testLobbies = lobbies
end

return LobbyDirectory
