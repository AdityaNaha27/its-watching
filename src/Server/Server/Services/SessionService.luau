--!strict
-- Owns every team on this server: who is in it, who is host, who is ready, and
-- whether it is in the lobby or on a run. Nothing here trusts the client;
-- callers pass the Player that Roblox says sent the request.
--
-- A player is in one team at most. Members are kept in arrival order and the
-- first one is the host. When the host leaves, the longest-present player
-- therefore becomes host by itself.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LobbyConfig = require(Shared:WaitForChild("LobbyConfig"))
local SessionTypes = require(Shared:WaitForChild("SessionTypes"))

type Member = {
	player: Player,
	ready: boolean,
	-- Place in the original order, for a team arriving together from another
	-- server. Everyone else has math.huge and queues by arrival.
	rank: number,
}

export type Team = {
	id: string,
	members: { Member },
	phase: SessionTypes.Phase,
	friendsOnly: boolean,
	-- Everyone who has been in the team, so someone who drops out may return.
	known: { [number]: boolean },
}

local SessionService = {}

local teams: { [string]: Team } = {}
local teamOf: { [Player]: Team } = {}
local listeners: { (Team) -> () } = {}

local function notifyChanged(team: Team)
	for _, listener in listeners do
		task.spawn(listener, team)
	end
end

local function findIndex(team: Team, player: Player): number?
	for index, member in team.members do
		if member.player == player then
			return index
		end
	end
	return nil
end

local function nameOf(team: Team): string
	return `[Team {team.id:sub(1, 4)}]`
end

-- An empty team. It disappears again once its last member leaves.
function SessionService.createTeam(phase: SessionTypes.Phase?, friendsOnly: boolean?): Team
	local team: Team = {
		id = HttpService:GenerateGUID(false),
		members = {},
		phase = phase or "Lobby",
		friendsOnly = if friendsOnly == nil then LobbyConfig.FriendsOnlyByDefault else friendsOnly,
		known = {},
	}
	teams[team.id] = team
	return team
end

local function removePlayer(player: Player)
	local team = teamOf[player]
	if not team then
		return
	end

	teamOf[player] = nil
	local index = findIndex(team, player) :: number
	table.remove(team.members, index)
	print(`{nameOf(team)} {player.Name} left ({#team.members}/{LobbyConfig.MaxPlayers})`)
	if index == 1 and team.members[1] then
		print(`{nameOf(team)} {team.members[1].player.Name} is the new host`)
	end
	if #team.members == 0 then
		teams[team.id] = nil
	end
	notifyChanged(team)
end

-- Adds a player AdmissionService has cleared, taking them out of the team they
-- were in. Returns false if there is no room or the team is gone.
function SessionService.admit(player: Player, team: Team, rank: number?): boolean
	if teamOf[player] == team then
		return true
	end
	if player.Parent ~= Players or teams[team.id] ~= team or #team.members >= LobbyConfig.MaxPlayers then
		return false
	end
	removePlayer(player)

	-- Someone who left and came back queues again like anyone else.
	local place = if rank and not team.known[player.UserId] then rank else math.huge
	local index = #team.members + 1
	while index > 1 and team.members[index - 1].rank > place do
		index -= 1
	end
	table.insert(team.members, index, { player = player, ready = false, rank = place })
	teamOf[player] = team
	team.known[player.UserId] = true
	print(`{nameOf(team)} {player.Name} joined ({#team.members}/{LobbyConfig.MaxPlayers})`)
	if index == 1 then
		print(`{nameOf(team)} {player.Name} is the host`)
	end
	notifyChanged(team)
	return true
end

-- Takes a player out for good, so they are not let back in as a former member.
function SessionService.release(player: Player)
	local team = teamOf[player]
	if team then
		team.known[player.UserId] = nil
		removePlayer(player)
	end
end

function SessionService.getTeam(player: Player): Team?
	return teamOf[player]
end

function SessionService.getTeamById(id: string): Team?
	return teams[id]
end

function SessionService.getTeams(): { Team }
	local result = {}
	for _, team in teams do
		table.insert(result, team)
	end
	return result
end

-- True for someone who was in this team and dropped out.
function SessionService.wasMember(team: Team, userId: number): boolean
	return team.known[userId] == true
end

function SessionService.getHost(team: Team): Player?
	return if team.members[1] then team.members[1].player else nil
end

function SessionService.isHost(player: Player): boolean
	local team = teamOf[player]
	return team ~= nil and team.members[1].player == player
end

function SessionService.isFull(team: Team): boolean
	return #team.members >= LobbyConfig.MaxPlayers
end

function SessionService.getPlayers(team: Team): { Player }
	local result = {}
	for _, member in team.members do
		table.insert(result, member.player)
	end
	return result
end

function SessionService.getSnapshot(team: Team): SessionTypes.Snapshot
	local infos: { SessionTypes.MemberInfo } = {}
	for index, member in team.members do
		local isHost = index == 1
		table.insert(infos, {
			userId = member.player.UserId,
			displayName = member.player.DisplayName,
			isHost = isHost,
			-- Pressing Start is how the host says they are ready.
			ready = isHost or member.ready,
		})
	end
	return { phase = team.phase, friendsOnly = team.friendsOnly, members = infos }
end

-- Calls the listener with the team that changed. A team with no members left
-- is reported once more and then gone.
function SessionService.onChanged(listener: (Team) -> ())
	table.insert(listeners, listener)
end

function SessionService.setPhase(team: Team, phase: SessionTypes.Phase)
	if team.phase == phase then
		return
	end
	team.phase = phase
	if phase == "Lobby" then
		for _, member in team.members do
			member.ready = false
		end
	end
	print(`{nameOf(team)} is now in phase {phase}`)
	notifyChanged(team)
end

-- Each request returns nil when it worked, or a short reason when it did not.

function SessionService.setReady(player: Player, ready: boolean): string?
	local team = teamOf[player]
	local index = team and findIndex(team, player)
	if not team or not index then
		return "NotInSession"
	elseif team.phase ~= "Lobby" then
		return "NotInLobby"
	elseif index == 1 then
		return "HostIsAlwaysReady"
	end

	if team.members[index].ready ~= ready then
		team.members[index].ready = ready
		notifyChanged(team)
	end
	return nil
end

function SessionService.setFriendsOnly(player: Player, value: boolean): string?
	local team = teamOf[player]
	if not team or not SessionService.isHost(player) then
		return "NotHost"
	end

	if team.friendsOnly ~= value then
		team.friendsOnly = value
		notifyChanged(team)
	end
	return nil
end

-- Whether this player may start their team's run now.
function SessionService.checkStart(player: Player): string?
	local team = teamOf[player]
	if not team or not SessionService.isHost(player) then
		return "NotHost"
	elseif team.phase ~= "Lobby" then
		return "NotInLobby"
	end
	for index, member in team.members do
		if index > 1 and not member.ready then
			return "NotEveryoneReady"
		end
	end
	return nil
end

function SessionService.Start()
	Players.PlayerRemoving:Connect(removePlayer)
end

return SessionService
