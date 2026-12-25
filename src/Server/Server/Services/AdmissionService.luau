--!strict
-- Decides who may stay in this lobby. Everyone else is told why, if they were
-- trying to join someone, and moved to a lobby of their own.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Server = script.Parent.Parent
local LobbyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig"))
local TeleportGateway = require(Server:WaitForChild("TeleportGateway"))
local InvitePreferences = require(script.Parent:WaitForChild("InvitePreferences"))
local SessionService = require(script.Parent:WaitForChild("SessionService"))

local Messages = LobbyConfig.Messages
-- Friend and party details can lag behind a player who has just arrived.
local REJECT_GRACE_SECONDS = 2

-- Simulated players have no friends and follow nobody, so tests supply both.
type TestChecks = {
	isFriend: (Player, Player) -> boolean,
	isFollowing: (Player) -> boolean,
}

local AdmissionService = {}

local invitedUntil: { [number]: number } = {}
local testChecks: TestChecks? = nil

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
	return player.FollowUserId ~= 0 or getTeleportData(player).joining == true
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
	return expires ~= nil and os.clock() < expires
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

local function onPlayerAdded(player: Player)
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
