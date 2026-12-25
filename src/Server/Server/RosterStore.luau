--!strict
-- Carries a team's member list from one server to the next. The list stays on
-- Roblox's servers and only its id travels with the players, so nobody can
-- change it to slip into another team.

local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local RunService = game:GetService("RunService")

-- Long enough for the longest run, so someone who drops out can be let back in.
local EXPIRE_SECONDS = 3 * 60 * 60
local ATTEMPTS = 3

export type Roster = {
	-- Longest-present player first.
	userIds: { number },
	friendsOnly: boolean,
}

local RosterStore = {}

local map = MemoryStoreService:GetHashMap(if RunService:IsStudio() then "StudioRosters" else "Rosters")

-- Yields. Returns the id to send with the players, or nil if saving failed.
function RosterStore.save(roster: Roster): string?
	local id = HttpService:GenerateGUID(false)
	for attempt = 1, ATTEMPTS do
		local saved, message = pcall(function()
			map:SetAsync(id, roster, EXPIRE_SECONDS)
		end)
		if saved then
			return id
		end
		warn(`[Roster] Save attempt {attempt}: {message}`)
		task.wait(attempt)
	end
	return nil
end

-- Yields. Returns nil if there is no such list or it cannot be read.
function RosterStore.load(id: string): Roster?
	for attempt = 1, ATTEMPTS do
		local read, value = pcall(function()
			return map:GetAsync(id)
		end)
		if read then
			return if type(value) == "table" and type(value.userIds) == "table" then value else nil
		end
		warn(`[Roster] Load attempt {attempt}: {value}`)
		task.wait(attempt)
	end
	return nil
end

return RosterStore
