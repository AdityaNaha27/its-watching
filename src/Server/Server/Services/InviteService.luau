--!strict
-- Invites between lobbies. The inviting server sends a message to the server
-- the other player is in, which shows them the invite and moves them over if
-- they accept.
--
-- InviteEvent  client -> server: (action, value)
--                List, Invite (userId), Accept (id), Ignore (id),
--                Block (userId), SetMuted (boolean)
--              server -> client: (action, ...)
--                List (table), Sent (userId), Refused (userId, reason),
--                Incoming (invite), Failed (text)

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Server = script.Parent.Parent
local LobbyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig"))
local CrossServer = require(Server:WaitForChild("CrossServer"))
local LobbyDirectory = require(Server:WaitForChild("LobbyDirectory"))
local TeleportGateway = require(Server:WaitForChild("TeleportGateway"))
local AdmissionService = require(script.Parent:WaitForChild("AdmissionService"))
local InvitePreferences = require(script.Parent:WaitForChild("InvitePreferences"))
local SessionService = require(script.Parent:WaitForChild("SessionService"))

local Config = LobbyConfig.Invite
local REQUESTS_PER_SECOND = 8

type Waiting = {
	destination: TeleportGateway.Destination,
	fromUserId: number,
	expiresAt: number,
}

type Usage = {
	second: number,
	requests: number,
	minute: number,
	invites: number,
}

local InviteService = {}

local inviteEvent: RemoteEvent
local waiting: { [Player]: { [string]: Waiting } } = {}
local usage: { [Player]: Usage } = {}
local lastInvited: { [number]: number } = {}
local publishQueued = false

local function topicFor(serverId: string): string
	return `Lobby_{serverId}`
end

local function getUsage(player: Player): Usage
	local current = usage[player]
	if not current then
		current = { second = 0, requests = 0, minute = 0, invites = 0 }
		usage[player] = current
	end
	return current
end

local function isTooFast(player: Player): boolean
	local current, second = getUsage(player), math.floor(os.clock())
	if current.second ~= second then
		current.second, current.requests = second, 0
	end
	current.requests += 1
	return current.requests > REQUESTS_PER_SECOND
end

local function hasInvitesLeft(player: Player): boolean
	local current, minute = getUsage(player), math.floor(os.clock() / 60)
	if current.minute ~= minute then
		current.minute, current.invites = minute, 0
	end
	return current.invites < Config.PerMinute
end

local function isUserId(value: unknown): boolean
	return type(value) == "number" and value == value and value % 1 == 0 and math.abs(value) < 2 ^ 53
end

local function sendList(player: Player)
	local people = {}
	local lobbies = LobbyDirectory.list()
	for _, lobby in lobbies or {} do
		for _, person in lobby.people do
			if person.userId ~= player.UserId and not InvitePreferences.hasBlocked(player, person.userId) then
				table.insert(people, { userId = person.userId, name = person.name, busy = lobby.phase ~= "Lobby" })
			end
		end
	end
	inviteEvent:FireClient(player, "List", {
		people = people,
		available = lobbies ~= nil,
		muted = InvitePreferences.isMuted(player),
		launchData = AdmissionService.getLaunchData(),
	})
end

local function findLobbyOf(userId: number): LobbyDirectory.Lobby?
	for _, lobby in LobbyDirectory.list() or {} do
		for _, person in lobby.people do
			if person.userId == userId then
				return lobby
			end
		end
	end
	return nil
end

local function invite(player: Player, userId: number): string?
	if SessionService.getPhase() ~= "Lobby" then
		return "The shift has begun"
	elseif SessionService.isFull() then
		return "Lobby is full"
	elseif not hasInvitesLeft(player) then
		return "Too many invites"
	end
	local previous = lastInvited[userId]
	if previous and os.clock() - previous < Config.RepeatSeconds then
		return "Already invited"
	end

	local lobby = findLobbyOf(userId)
	if not lobby then
		return "No longer here"
	elseif lobby.phase ~= "Lobby" then
		return "On a shift"
	end

	getUsage(player).invites += 1
	lastInvited[userId] = os.clock()
	AdmissionService.invite(userId)
	local here = TeleportGateway.getCurrent()
	local sent = CrossServer.publish(topicFor(lobby.destination.id), {
		to = userId,
		from = player.UserId,
		name = player.DisplayName,
		kind = here.kind,
		id = here.id,
		count = #SessionService.getPlayers(),
	})
	return if sent then nil else "Could not send"
end

local function onMessage(message: any)
	if type(message) ~= "table" or type(message.to) ~= "number" or type(message.from) ~= "number" then
		return
	end
	local player = Players:GetPlayerByUserId(message.to)
	if
		not player
		or not SessionService.isMember(player)
		or SessionService.getPhase() ~= "Lobby"
		or InvitePreferences.isMuted(player)
		or InvitePreferences.hasBlocked(player, message.from)
	then
		return
	end

	local list = waiting[player] or {}
	waiting[player] = list
	local count, now = 0, os.clock()
	for id, item in list do
		if item.expiresAt < now then
			list[id] = nil
		elseif item.fromUserId == message.from then
			return
		else
			count += 1
		end
	end
	if count >= Config.MaxWaiting then
		return
	end

	local id = HttpService:GenerateGUID(false)
	list[id] = {
		destination = { kind = message.kind, id = message.id },
		fromUserId = message.from,
		-- A little longer than the popup, so a last-moment press still counts.
		expiresAt = now + Config.PopupSeconds + 5,
	}
	inviteEvent:FireClient(player, "Incoming", {
		id = id,
		fromUserId = message.from,
		name = message.name,
		count = message.count,
	})
end

local function takeWaiting(player: Player, id: unknown): Waiting?
	local list = waiting[player]
	if not list or type(id) ~= "string" then
		return nil
	end
	local item = list[id]
	list[id] = nil
	return if item and os.clock() <= item.expiresAt then item else nil
end

local handlers: { [string]: (Player, any) -> () } = {
	List = function(player)
		sendList(player)
	end,
	Invite = function(player, userId)
		if not isUserId(userId) or userId == player.UserId then
			return
		end
		local reason = invite(player, userId)
		if reason then
			inviteEvent:FireClient(player, "Refused", userId, reason)
		else
			inviteEvent:FireClient(player, "Sent", userId)
		end
	end,
	Accept = function(player, id)
		local item = takeWaiting(player, id)
		if not item or SessionService.getPhase() ~= "Lobby" then
			inviteEvent:FireClient(player, "Failed", "That invite has gone cold")
			return
		end
		TeleportGateway.send(player, item.destination, { joining = true }, function()
			inviteEvent:FireClient(player, "Failed", "Nobody answered. That lobby may be gone")
		end)
	end,
	Ignore = function(player, id)
		takeWaiting(player, id)
	end,
	Block = function(player, userId)
		if isUserId(userId) and userId ~= player.UserId then
			InvitePreferences.block(player, userId)
			for id, item in waiting[player] or {} do
				if item.fromUserId == userId then
					waiting[player][id] = nil
				end
			end
		end
	end,
	SetMuted = function(player, muted)
		if type(muted) == "boolean" then
			InvitePreferences.setMuted(player, muted)
			InviteService.publishSoon()
		end
	end,
}

local function publishNow()
	local people = {}
	for _, player in SessionService.getPlayers() do
		if not InvitePreferences.isMuted(player) then
			table.insert(people, { userId = player.UserId, name = player.DisplayName })
		end
	end
	LobbyDirectory.publish(SessionService.getPhase(), people)
end

-- Joins several quick changes into one update.
function InviteService.publishSoon()
	if publishQueued then
		return
	end
	publishQueued = true
	task.delay(2, function()
		publishQueued = false
		publishNow()
	end)
end

function InviteService.Init()
	inviteEvent = Instance.new("RemoteEvent")
	inviteEvent.Name = "InviteEvent"
	inviteEvent.Parent = ReplicatedStorage

	inviteEvent.OnServerEvent:Connect(function(player, action, value)
		if type(action) ~= "string" or not SessionService.isMember(player) or isTooFast(player) then
			return
		end
		local handler = handlers[action]
		if handler then
			handler(player, value)
		end
	end)
	SessionService.onChanged(InviteService.publishSoon)
end

function InviteService.Start()
	CrossServer.subscribe(topicFor(TeleportGateway.getCurrent().id), onMessage)
	Players.PlayerRemoving:Connect(function(player)
		waiting[player] = nil
		usage[player] = nil
	end)
	game:BindToClose(function()
		LobbyDirectory.publish("Lobby", {})
	end)
	while true do
		task.wait(LobbyConfig.Directory.RefreshSeconds)
		publishNow()
	end
end

return InviteService
