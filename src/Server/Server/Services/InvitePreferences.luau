--!strict
-- Who each player has blocked, and whether they want invites at all. Saved
-- between visits. If saving is unavailable the choices last for this visit.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local STORE_NAME = "InvitePreferences"
local MAX_BLOCKED = 200

type Preferences = {
	muted: boolean,
	blocked: { [string]: boolean },
	-- False until the saved choices are read, so a failed read is never
	-- followed by a save that wipes them.
	loaded: boolean,
}

local InvitePreferences = {}

local preferences: { [Player]: Preferences } = {}

local function keyFor(player: Player): string
	return `User_{player.UserId}`
end

local function get(player: Player): Preferences
	local current = preferences[player]
	if not current then
		current = { muted = false, blocked = {}, loaded = false }
		preferences[player] = current
	end
	return current
end

local function load(player: Player)
	local current = get(player)
	if RunService:IsStudio() then
		return
	end
	for attempt = 1, 3 do
		local read, saved = pcall(function()
			return DataStoreService:GetDataStore(STORE_NAME):GetAsync(keyFor(player))
		end)
		if read then
			if type(saved) == "table" then
				current.muted = current.muted or saved.muted == true
				for userId in saved.blocked or {} do
					current.blocked[userId] = true
				end
			end
			current.loaded = true
			return
		end
		warn(`[Preferences] Load attempt {attempt}: {saved}`)
		task.wait(attempt * 2)
	end
end

local function save(player: Player)
	local current = get(player)
	if not current.loaded then
		return
	end
	local saved, message = pcall(function()
		DataStoreService:GetDataStore(STORE_NAME):UpdateAsync(keyFor(player), function()
			return { muted = current.muted, blocked = current.blocked }, { player.UserId }
		end)
	end)
	if not saved then
		warn(`[Preferences] Save: {message}`)
	end
end

function InvitePreferences.isMuted(player: Player): boolean
	return get(player).muted
end

function InvitePreferences.setMuted(player: Player, muted: boolean)
	local current = get(player)
	if current.muted ~= muted then
		current.muted = muted
		task.spawn(save, player)
	end
end

function InvitePreferences.hasBlocked(player: Player, userId: number): boolean
	return get(player).blocked[tostring(userId)] == true
end

function InvitePreferences.block(player: Player, userId: number)
	local blocked = get(player).blocked
	local count = 0
	for _ in blocked do
		count += 1
	end
	if count < MAX_BLOCKED and not blocked[tostring(userId)] then
		blocked[tostring(userId)] = true
		task.spawn(save, player)
	end
end

function InvitePreferences.Start()
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(function(player)
		preferences[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
end

return InvitePreferences
