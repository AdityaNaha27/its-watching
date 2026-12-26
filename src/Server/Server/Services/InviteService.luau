--!strict
-- Invites between lobbies. Someone on this server is asked directly and walks
-- over at once. For someone elsewhere, a message goes to their server, which
-- shows them the invite and moves them here if they accept.
--
-- InviteEvent  client -> server: (action, value)
--                List, Invite (userId), Accept (id), Ignore (id),
--                Block (userId), SetMuted (boolean)
--              server -> client: (action, ...)
--                List (table), Sent (userId), Refused (userId, reason),
--                Incoming (invite), Arrived, Failed (title, text)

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

type Team = SessionService.Team

type Waiting = {
	destination: TeleportGateway.Destination,
	data: TeleportGateway.Data,
	-- Set when the lobby is on this server.
	localTeam: string?,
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
-- When each person was last invited, by team id and user id.
local lastInvited: { [string]: { [number]: number } } = {}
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

-- Everyone on this server who accepts invites.
local function listHere(): { LobbyDirectory.Person }
	local people = {}
	for _, team in SessionService.getTeams() do
		for _, member in SessionService.getPlayers(team) do
			if not InvitePreferences.isMuted(member) then
				table.insert(people, { userId = member.UserId, name = member.DisplayName, busy = team.phase ~= "Lobby" })
			end
		end
	end
	return people
end

local function sendList(player: Player)
	local people = {}
	for _, person in listHere() do
		if person.userId ~= player.UserId and not InvitePreferences.hasBlocked(player, person.userId) then
			table.insert(people, person)
		end
	end
	local lobbies = LobbyDirectory.list()
	for _, lobby in lobbies or {} do
		for _, person in lobby.people do
			if person.userId ~= player.UserId and not InvitePreferences.hasBlocked(player, person.userId) then
				table.insert(people, person)
			end
		end
	end
	inviteEvent:FireClient(player, "List", {
		people = people,
		available = lobbies ~= nil,
		muted = InvitePreferences.isMuted(player),
	})
end

local function findElsewhere(userId: number): (LobbyDirectory.Lobby?, LobbyDirectory.Person?)
	for _, lobby in LobbyDirectory.list() or {} do
		for _, person in lobby.people do
			if person.userId == userId then
				return lobby, person
			end
		end
	end
	return nil, nil
end

-- Puts an invite on a player's screen. Says nothing if they do not want it.
local function show(player: Player, item: Waiting, details: { [string]: any })
	local list = waiting[player] or {}
	waiting[player] = list
	local count = 0
	for id, other in list do
		if other.expiresAt < os.clock() then
			list[id] = nil
		elseif other.fromUserId == item.fromUserId then
			return
		else
			count += 1
		end
	end
	if count >= Config.MaxWaiting then
		return
	end

	local id = HttpService:GenerateGUID(false)
	list[id] = item
	details.id = id
	details.fromUserId = item.fromUserId
	inviteEvent:FireClient(player, "Incoming", details)
end

-- An invite has reached the server the invited player is on.
local function deliver(message: any)
	if
		type(message) ~= "table"
		or type(message.to) ~= "number"
		or type(message.from) ~= "number"
		or type(message.team) ~= "string"
	then
		return
	end
	local player = Players:GetPlayerByUserId(message.to)
	local team = player and SessionService.getTeam(player)
	if
		not player
		or not team
		or team.phase ~= "Lobby"
		or team.id == message.team
		or InvitePreferences.isMuted(player)
		or InvitePreferences.hasBlocked(player, message.from)
	then
		return
	end

	show(player, {
		destination = { kind = message.kind, id = message.id },
		data = { team = message.team },
		localTeam = if message.id == TeleportGateway.getCurrent().id then message.team else nil,
		fromUserId = message.from,
		-- A little longer than the popup, so a last-moment press still counts.
		expiresAt = os.clock() + Config.PopupSeconds + 5,
	}, { name = message.name, count = message.count })
end

local function invite(player: Player, userId: number): string?
	local team = SessionService.getTeam(player)
	if not team or team.phase ~= "Lobby" then
		return "The shift has begun"
	elseif SessionService.isFull(team) then
		return "Lobby is full"
	elseif not hasInvitesLeft(player) then
		return "Too many invites"
	end
	local recent = lastInvited[team.id] or {}
	lastInvited[team.id] = recent
	if recent[userId] and os.clock() - recent[userId] < Config.RepeatSeconds then
		return "Already invited"
	end

	local here = Players:GetPlayerByUserId(userId)
	local theirTeam = here and SessionService.getTeam(here)
	local lobby, person = nil, nil
	if theirTeam == team then
		return "Already here"
	elseif theirTeam then
		if theirTeam.phase ~= "Lobby" then
			return "On a shift"
		end
	else
		lobby, person = findElsewhere(userId)
		if not lobby or not person then
			return "No longer here"
		elseif person.busy then
			return "On a shift"
		end
	end

	getUsage(player).invites += 1
	recent[userId] = os.clock()
	AdmissionService.invite(team, userId)
	local current = TeleportGateway.getCurrent()
	local message = {
		to = userId,
		from = player.UserId,
		name = player.DisplayName,
		kind = current.kind,
		id = current.id,
		team = team.id,
		count = #team.members,
	}
	if theirTeam then
		deliver(message)
		return nil
	end
	local sent = CrossServer.publish(topicFor((lobby :: LobbyDirectory.Lobby).destination.id), message)
	return if sent then nil else "Could not send"
end

-- Offers a way back to a team that left without this player.
function InviteService.offerReturn(
	player: Player,
	destination: TeleportGateway.Destination,
	data: TeleportGateway.Data,
	count: number
)
	show(player, {
		destination = destination,
		data = data,
		localTeam = nil,
		fromUserId = 0,
		expiresAt = os.clock() + Config.PopupSeconds + 5,
	}, { name = "Your team", count = count, isReturn = true })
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
		local team = SessionService.getTeam(player)
		if not item or not team or team.phase ~= "Lobby" then
			inviteEvent:FireClient(player, "Failed", "Too late", "That invite has gone cold")
			return
		end
		if item.localTeam then
			local reason = AdmissionService.join(player, item.localTeam)
			if reason then
				local title = if reason == LobbyConfig.Messages.Rejected then "Turned away" else "Too late"
				inviteEvent:FireClient(player, "Failed", title, reason)
			else
				inviteEvent:FireClient(player, "Arrived")
			end
			return
		end
		TeleportGateway.send(player, item.destination, item.data, function()
			inviteEvent:FireClient(player, "Failed", "No answer", "That lobby may be gone")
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
	LobbyDirectory.publish(listHere())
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
		if type(action) ~= "string" or not SessionService.getTeam(player) or isTooFast(player) then
			return
		end
		local handler = handlers[action]
		if handler then
			handler(player, value)
		end
	end)
	SessionService.onChanged(function(team: Team)
		if #team.members == 0 then
			lastInvited[team.id] = nil
		end
		InviteService.publishSoon()
	end)
end

function InviteService.Start()
	CrossServer.subscribe(topicFor(TeleportGateway.getCurrent().id), deliver)
	Players.PlayerRemoving:Connect(function(player)
		waiting[player] = nil
		usage[player] = nil
	end)
	game:BindToClose(function()
		LobbyDirectory.publish({})
	end)
	while true do
		task.wait(LobbyConfig.Directory.RefreshSeconds)
		publishNow()
	end
end

return InviteService
