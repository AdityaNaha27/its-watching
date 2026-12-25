--!strict
-- The only door between clients and the session. Checks the shape and rate of
-- every request, passes valid ones to SessionService, and sends the result out.
--
-- LobbyEvent    client -> server: (action, value)
--               server -> client: (action, reason) when a request is refused
-- SessionEvent  server -> client: (snapshot) of the player's own team, on every
--               change and after GetState. Other teams are never mentioned.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LobbyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig"))
local AdmissionService = require(script.Parent:WaitForChild("AdmissionService"))
local SessionService = require(script.Parent:WaitForChild("SessionService"))
local TravelService = require(script.Parent:WaitForChild("TravelService"))

type RateWindow = {
	startedAt: number,
	count: number,
}

local LobbyService = {}

local lobbyEvent: RemoteEvent
local sessionEvent: RemoteEvent
local rateWindows: { [Player]: RateWindow } = {}

local handlers: { [string]: (Player, unknown) -> string? } = {
	-- Sent by each client once it is listening, because a snapshot sent while
	-- the client is still loading can be missed.
	GetState = function(player)
		local team = SessionService.getTeam(player)
		if not team then
			return "NotInSession"
		end
		sessionEvent:FireClient(player, SessionService.getSnapshot(team))
		return nil
	end,
	SetReady = function(player, value)
		if type(value) ~= "boolean" then
			return "BadRequest"
		end
		return SessionService.setReady(player, value)
	end,
	SetFriendsOnly = function(player, value)
		if type(value) ~= "boolean" then
			return "BadRequest"
		end
		return SessionService.setFriendsOnly(player, value)
	end,
	StartRun = function(player)
		return TravelService.startRun(player)
	end,
	CancelRun = function(player)
		return TravelService.endRun(player)
	end,
	CloseLobby = function(player)
		return AdmissionService.closeLobby(player)
	end,
	LeaveLobby = function(player)
		return AdmissionService.leaveLobby(player)
	end,
}

local function createRemote(name: string, parent: Instance): RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = parent
	return remote
end

-- Returns how many requests this player has sent in the current second.
local function countRequest(player: Player): number
	local now = os.clock()
	local window = rateWindows[player]
	if not window or now - window.startedAt >= 1 then
		window = { startedAt = now, count = 0 }
		rateWindows[player] = window
	end
	window.count += 1
	return window.count
end

local function onRequest(player: Player, action: unknown, value: unknown)
	if player.Parent ~= Players then
		return
	end

	local count = countRequest(player)
	if count > LobbyConfig.RequestsPerSecond then
		-- Answer once per second, so a flood is not echoed back.
		if count == LobbyConfig.RequestsPerSecond + 1 then
			lobbyEvent:FireClient(player, "", "TooManyRequests")
		end
		return
	end

	local handler = if type(action) == "string" then handlers[action] else nil
	if not handler then
		lobbyEvent:FireClient(player, "", "BadRequest")
		return
	end

	local reason = handler(player, value)
	if reason then
		lobbyEvent:FireClient(player, action, reason)
	end
end

local function broadcast(team: SessionService.Team)
	local snapshot = SessionService.getSnapshot(team)
	for _, player in SessionService.getPlayers(team) do
		sessionEvent:FireClient(player, snapshot)
	end
end

function LobbyService.Init()
	local remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	lobbyEvent = createRemote("LobbyEvent", remotes)
	sessionEvent = createRemote("SessionEvent", remotes)
	remotes.Parent = ReplicatedStorage

	lobbyEvent.OnServerEvent:Connect(onRequest)
	SessionService.onChanged(broadcast)
	Players.PlayerRemoving:Connect(function(player)
		rateWindows[player] = nil
	end)
end

return LobbyService
