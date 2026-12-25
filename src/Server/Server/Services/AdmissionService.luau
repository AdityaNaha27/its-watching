--!strict
-- Decides who may stay in this lobby. Everyone else is told why, if they were
-- trying to join someone, and moved to a lobby of their own.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Server = script.Parent.Parent
local LobbyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig"))
local TeleportGateway = require(Server:WaitForChild("TeleportGateway"))
local InvitePreferences = require(script.Parent:WaitForChild("InvitePreferences"))
local SessionService = require(script.Parent:WaitForChild("SessionService"))

local Messages = LobbyConfig.Messages
-- Roblox can take a few seconds to say which invite a player arrived from.
local LAUNCH_DATA_SECONDS = 10
local REJECT_GRACE_SECONDS = 4

type LaunchTicket = {
	destination: TeleportGateway.Destination,
	key: string,
}

-- Simulated players have no friends and follow nobody, so tests supply both.
type TestChecks = {
	isFriend: (Player, Player) -> boolean,
	isFollowing: (Player) -> boolean,
}

local AdmissionService = {}

-- Carried by Roblox invites, so whoever arrives with it was invited.
local sessionKey = HttpService:GenerateGUID(false)
local invitedUntil: { [number]: number } = {}
local testChecks: TestChecks? = nil

local function readTicket(player: Player): LaunchTicket?
	local read, joinData = pcall(function()
		return player:GetJoinData()
	end)
	if not read or type(joinData.LaunchData) ~= "string" or joinData.LaunchData == "" then
		return nil
	end
	local decoded, ticket = pcall(function()
		return HttpService:JSONDecode(joinData.LaunchData)
	end)
	if
		not decoded
		or type(ticket) ~= "table"
		or type(ticket.i) ~= "string"
		or type(ticket.t) ~= "string"
		or (ticket.k ~= "Server" and ticket.k ~= "Reserved")
	then
		return nil
	end
	return { destination = { kind = ticket.k, id = ticket.i }, key = ticket.t }
end

local function getTeleportData(player: Player): { [string]: any }
	local read, joinData = pcall(function()
		return player:GetJoinData()
	end)
	return if read and type(joinData.TeleportData) == "table" then joinData.TeleportData else {}
end

local function wasTryingToJoin(player: Player): boolean
	if testChecks then
		return testChecks.isFollowing(player)
	end
	return player.FollowUserId ~= 0 or readTicket(player) ~= nil or getTeleportData(player).joining == true
end

local function isFriend(host: Player, player: Player): boolean
	if testChecks then
		return testChecks.isFriend(host, player)
	end
	if RunService:IsStudio() and player.UserId < 0 then
		return true
	end
	local checked, result = pcall(function()
		return host:IsFriendsWithAsync(player.UserId)
	end)
	return checked and result == true
end

local function sharesParty(player: Player): boolean
	if player.PartyId == "" then
		return false
	end
	for _, member in SessionService.getPlayers() do
		if member.PartyId == player.PartyId then
			return true
		end
	end
	return false
end

local function isInvited(player: Player): boolean
	local expires = invitedUntil[player.UserId]
	if expires and os.clock() < expires then
		return true
	end
	local ticket = readTicket(player)
	return ticket ~= nil and ticket.key == sessionKey
end

-- Yields. Returns whether the player was let in, and the reason if not.
local function decide(player: Player): (boolean, string?)
	local startedAt = os.clock()
	while player.Parent == Players do
		local host = SessionService.getHost()
		if not host or (SessionService.wasMember(player.UserId) and not SessionService.isFull()) then
			if SessionService.admit(player) then
				return true, nil
			end
		elseif SessionService.isFull() then
			return false, Messages.Full
		elseif SessionService.getPhase() ~= "Lobby" then
			return false, Messages.Started
		elseif InvitePreferences.hasBlocked(host, player.UserId) then
			return false, Messages.Rejected
		else
			local allowed = not SessionService.isFriendsOnly()
				or isInvited(player)
				or sharesParty(player)
				or isFriend(host, player)
			-- The friend check takes time, so make sure nothing changed meanwhile.
			if allowed and SessionService.getHost() == host and SessionService.getPhase() == "Lobby" then
				if SessionService.admit(player) then
					return true, nil
				end
			elseif not allowed and os.clock() - startedAt > REJECT_GRACE_SECONDS then
				return false, Messages.Rejected
			end
		end
		task.wait(0.5)
	end
	return false, nil
end

local function waitUntilLoaded(player: Player)
	local deadline = os.clock() + 20
	while player.Parent == Players and player.Presence ~= Enum.PlayerPresence.Connected and os.clock() < deadline do
		task.wait(0.2)
	end
end

local function onStranded(player: Player)
	player:Kick("Could not open a lobby for you. Please join again.")
end

-- Shows a message, or only a dark screen, then moves the player on.
local function turnAway(player: Player, message: string?)
	player:SetAttribute("TurnedAway", message or "")
	if message then
		waitUntilLoaded(player)
		task.wait(LobbyConfig.MessageSeconds)
	end
	if player.Parent == Players then
		TeleportGateway.sendToOwnLobby(player, onStranded)
	end
end

-- An invited player can land in the wrong server. Sends them to the right one.
local function followTicket(player: Player)
	if getTeleportData(player).joining == true then
		return
	end
	local current = TeleportGateway.getCurrent()
	local deadline = os.clock() + LAUNCH_DATA_SECONDS
	while player.Parent == Players and os.clock() < deadline do
		local ticket = readTicket(player)
		if ticket then
			if ticket.destination.id ~= current.id then
				TeleportGateway.send(player, ticket.destination, { joining = true }, function()
					-- That lobby has closed. They keep the one they are in.
				end)
			end
			return
		end
		task.wait(1)
	end
end

local function onPlayerAdded(player: Player)
	task.spawn(followTicket, player)
	local admitted, reason = decide(player)
	if admitted or player.Parent ~= Players then
		return
	end
	print(`[Admission] {player.Name} turned away: {reason}`)
	turnAway(player, if wasTryingToJoin(player) then reason else nil)
end

-- Lets someone into a friends-only lobby for a few minutes.
function AdmissionService.invite(userId: number)
	invitedUntil[userId] = os.clock() + LobbyConfig.Invite.ValidSeconds
end

-- The text a Roblox invite carries. Roblox allows 200 characters.
function AdmissionService.getLaunchData(): string
	local current = TeleportGateway.getCurrent()
	return HttpService:JSONEncode({ k = current.kind, i = current.id, t = sessionKey })
end

-- Sends everyone but the host to a lobby of their own.
function AdmissionService.closeLobby(player: Player): string?
	if not SessionService.isHost(player) then
		return "NotHost"
	elseif SessionService.getPhase() ~= "Lobby" then
		return "NotInLobby"
	end

	table.clear(invitedUntil)
	for _, member in SessionService.getPlayers() do
		if member ~= player then
			SessionService.release(member)
			task.spawn(turnAway, member, Messages.Closed)
		end
	end
	return nil
end

function AdmissionService.setTestChecks(checks: TestChecks?)
	testChecks = checks
end

function AdmissionService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return AdmissionService
