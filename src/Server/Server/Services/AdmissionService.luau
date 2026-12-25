--!strict
-- Decides which team each player belongs to.
--
-- On a normal server a new player gets a lobby of their own, unless they came
-- to join someone. If that lobby will not have them, they are told why and get
-- their own. On a run server only the team that was sent there may stay.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Server = script.Parent.Parent
local LobbyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig"))
local RosterStore = require(Server:WaitForChild("RosterStore"))
local TeleportGateway = require(Server:WaitForChild("TeleportGateway"))
local InvitePreferences = require(script.Parent:WaitForChild("InvitePreferences"))
local SessionService = require(script.Parent:WaitForChild("SessionService"))

local Messages = LobbyConfig.Messages
-- Friend and party details can lag behind a player who has just arrived.
local REJECT_GRACE_SECONDS = 2

type Team = SessionService.Team

-- Simulated players have no friends and follow nobody, so tests supply both.
type TestChecks = {
	isFriend: (Player, Player) -> boolean,
	getFollowed: (Player) -> Player?,
	getData: ((Player) -> { [string]: any }?)?,
}

local AdmissionService = {}

-- When each invited player's welcome runs out, by team id and user id.
local invitedUntil: { [string]: { [number]: number } } = {}
-- Teams put back together from a list, by the id of that list.
local reunited: { [string]: Team } = {}
local testChecks: TestChecks? = nil

local function getTeleportData(player: Player): { [string]: any }
	if testChecks and testChecks.getData then
		return testChecks.getData(player) or {}
	end
	local read, joinData = pcall(function()
		return player:GetJoinData()
	end)
	return if read and type(joinData.TeleportData) == "table" then joinData.TeleportData else {}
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

local function isInvited(team: Team, player: Player): boolean
	local expires = (invitedUntil[team.id] or {})[player.UserId]
	return expires ~= nil and os.clock() < expires
end

local function sharesParty(team: Team, player: Player): boolean
	if player.PartyId == "" then
		return false
	end
	for _, member in SessionService.getPlayers(team) do
		if member.PartyId == player.PartyId then
			return true
		end
	end
	return false
end

-- The team a new player came to join, and whether they asked for it. Roblox
-- can also place party members together without anyone asking.
local function findTarget(player: Player, data: { [string]: any }): (Team?, boolean)
	if type(data.team) == "string" then
		return SessionService.getTeamById(data.team), true
	end

	local followed: Player? = nil
	if testChecks then
		followed = testChecks.getFollowed(player)
	elseif player.FollowUserId ~= 0 then
		followed = Players:GetPlayerByUserId(player.FollowUserId)
	end
	local followedTeam = followed and SessionService.getTeam(followed)
	if followedTeam then
		return followedTeam, true
	end

	for _, team in SessionService.getTeams() do
		if sharesParty(team, player) then
			return team, false
		end
	end
	return nil, false
end

-- Yields. Lets the player into the team, or returns the message to show them.
local function tryJoin(player: Player, team: Team): string?
	local startedAt = os.clock()
	while player.Parent == Players do
		local host = SessionService.getHost(team)
		if not host then
			return Messages.Closed
		elseif SessionService.isFull(team) then
			return Messages.Full
		elseif team.phase ~= "Lobby" then
			return Messages.Started
		elseif InvitePreferences.hasBlocked(host, player.UserId) then
			return Messages.Rejected
		end

		local allowed = not team.friendsOnly
			or SessionService.wasMember(team, player.UserId)
			or isInvited(team, player)
			or sharesParty(team, player)
			or isFriend(host, player)
		-- The friend check takes time, so make sure nothing changed meanwhile.
		if allowed and SessionService.getHost(team) == host and team.phase == "Lobby" then
			if SessionService.admit(player, team) then
				return nil
			end
		elseif not allowed and os.clock() - startedAt > REJECT_GRACE_SECONDS then
			return Messages.Rejected
		end
		task.wait(0.5)
	end
	return nil
end

local function giveOwnLobby(player: Player)
	if player.Parent == Players and not SessionService.getTeam(player) then
		SessionService.admit(player, SessionService.createTeam())
	end
end

local function waitUntilLoaded(player: Player)
	local deadline = os.clock() + 20
	while player.Parent == Players and player.Presence ~= Enum.PlayerPresence.Connected and os.clock() < deadline do
		task.wait(0.2)
	end
end

-- Shows the message on a dark screen, then opens a lobby of their own.
local function turnAway(player: Player, message: string)
	print(`[Admission] {player.Name} turned away: {message}`)
	player:SetAttribute("TurnedAway", message)
	waitUntilLoaded(player)
	task.wait(LobbyConfig.MessageSeconds)
	player:SetAttribute("TurnedAway", nil)
	giveOwnLobby(player)
end

-- Yields. Puts a team that travelled together back in its old order. Returns
-- false if this player is not on the list, or there is no list.
local function reunite(player: Player, rosterId: unknown, phase: "Lobby" | "InRun"): boolean
	if type(rosterId) ~= "string" then
		return false
	end
	local roster = RosterStore.load(rosterId)
	local rank = roster and table.find(roster.userIds, player.UserId)
	if not roster or not rank or player.Parent ~= Players then
		return false
	end

	local team = reunited[rosterId]
	if not team or SessionService.getTeamById(team.id) ~= team then
		team = SessionService.createTeam(phase, roster.friendsOnly)
		reunited[rosterId] = team
	end
	return SessionService.admit(player, team, rank)
end

local function onPlayerAdded(player: Player)
	local data = getTeleportData(player)
	if TeleportGateway.isRunServer() then
		if not reunite(player, data.run, "InRun") and player.Parent == Players then
			TeleportGateway.send(player, { kind = "Public", id = "" }, {}, function(stranded)
				stranded:Kick("Could not open a lobby for you. Please join again.")
			end)
		end
		return
	end

	if reunite(player, data.reunion, "Lobby") then
		return
	end
	local target, askedToJoin = findTarget(player, data)
	local message = if target
		then tryJoin(player, target)
		elseif askedToJoin then Messages.Closed
		else nil
	if message and askedToJoin then
		turnAway(player, message)
	else
		giveOwnLobby(player)
	end
end

-- Lets someone into a friends-only lobby for a few minutes.
function AdmissionService.invite(team: Team, userId: number)
	local list = invitedUntil[team.id] or {}
	invitedUntil[team.id] = list
	list[userId] = os.clock() + LobbyConfig.Invite.ValidSeconds
end

-- Yields. Moves a player who is already here into another team on this server.
-- Returns the message to show them if that team will not have them.
function AdmissionService.join(player: Player, teamId: string): string?
	local team = SessionService.getTeamById(teamId)
	return if team then tryJoin(player, team) else Messages.Closed
end

-- Sends everyone but the host to a lobby of their own.
function AdmissionService.closeLobby(player: Player): string?
	local team = SessionService.getTeam(player)
	if not team or not SessionService.isHost(player) then
		return "NotHost"
	elseif team.phase ~= "Lobby" then
		return "NotInLobby"
	end

	invitedUntil[team.id] = nil
	for _, member in SessionService.getPlayers(team) do
		if member ~= player then
			SessionService.release(member)
			task.spawn(turnAway, member, Messages.Closed)
		end
	end
	return nil
end

-- Lets a member go back to a lobby of their own.
function AdmissionService.leaveLobby(player: Player): string?
	local team = SessionService.getTeam(player)
	if not team then
		return "NotInSession"
	elseif team.phase ~= "Lobby" then
		return "NotInLobby"
	elseif #team.members == 1 then
		return "AlreadyAlone"
	end
	SessionService.release(player)
	giveOwnLobby(player)
	return nil
end

function AdmissionService.setTestChecks(checks: TestChecks?)
	testChecks = checks
end

function AdmissionService.Start()
	SessionService.onChanged(function(team)
		if #team.members == 0 then
			invitedUntil[team.id] = nil
			for rosterId, other in reunited do
				if other == team then
					reunited[rosterId] = nil
				end
			end
		end
	end)
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
end

return AdmissionService
