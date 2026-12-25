--!strict
-- Owns the session: who is in it, who is host, who is ready, and whether the
-- team is in the lobby or in a run. Nothing here trusts the client; callers
-- pass the Player that Roblox says sent the request.
--
-- Members are kept in arrival order and the first one is the host. When the
-- host leaves, the longest-present player therefore becomes host by itself.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LobbyConfig = require(Shared:WaitForChild("LobbyConfig"))
local SessionTypes = require(Shared:WaitForChild("SessionTypes"))

type Member = {
	player: Player,
	ready: boolean,
}

local SessionService = {}

local members: { Member } = {}
local phase: SessionTypes.Phase = "Lobby"
local friendsOnly: boolean = LobbyConfig.FriendsOnlyByDefault
local listeners: { () -> () } = {}
local knownUserIds: { [number]: boolean } = {}

local function notifyChanged()
	for _, listener in listeners do
		task.spawn(listener)
	end
end

local function findIndex(player: Player): number?
	for index, member in members do
		if member.player == player then
			return index
		end
	end
	return nil
end

-- Adds a player AdmissionService has cleared. Returns false if there is no room.
function SessionService.admit(player: Player): boolean
	if findIndex(player) then
		return true
	end
	if player.Parent ~= Players or #members >= LobbyConfig.MaxPlayers then
		return false
	end

	table.insert(members, { player = player, ready = false })
	knownUserIds[player.UserId] = true
	print(`[Session] {player.Name} joined ({#members}/{LobbyConfig.MaxPlayers})`)
	if #members == 1 then
		print(`[Session] {player.Name} is the host`)
	end
	notifyChanged()
	return true
end

local function removePlayer(player: Player)
	local index = findIndex(player)
	if not index then
		return
	end

	table.remove(members, index)
	print(`[Session] {player.Name} left ({#members}/{LobbyConfig.MaxPlayers})`)
	if index == 1 and members[1] then
		print(`[Session] {members[1].player.Name} is the new host`)
	end
	if #members == 0 then
		phase = "Lobby"
		friendsOnly = LobbyConfig.FriendsOnlyByDefault
		table.clear(knownUserIds)
	end
	notifyChanged()
end

-- Takes a player out for good, so they are not let back in as a former member.
function SessionService.release(player: Player)
	knownUserIds[player.UserId] = nil
	removePlayer(player)
end

-- True for someone who was in this session and dropped out.
function SessionService.wasMember(userId: number): boolean
	return knownUserIds[userId] == true
end

function SessionService.getHost(): Player?
	return if members[1] then members[1].player else nil
end

function SessionService.isFull(): boolean
	return #members >= LobbyConfig.MaxPlayers
end

function SessionService.getPhase(): SessionTypes.Phase
	return phase
end

function SessionService.isFriendsOnly(): boolean
	return friendsOnly
end

function SessionService.isMember(player: Player): boolean
	return findIndex(player) ~= nil
end

function SessionService.isHost(player: Player): boolean
	return findIndex(player) == 1
end

function SessionService.getPlayers(): { Player }
	local result = {}
	for _, member in members do
		table.insert(result, member.player)
	end
	return result
end

function SessionService.getSnapshot(): SessionTypes.Snapshot
	local infos: { SessionTypes.MemberInfo } = {}
	for index, member in members do
		local isHost = index == 1
		table.insert(infos, {
			userId = member.player.UserId,
			displayName = member.player.DisplayName,
			isHost = isHost,
			-- Pressing Start is how the host says they are ready.
			ready = isHost or member.ready,
		})
	end
	return { phase = phase, friendsOnly = friendsOnly, members = infos }
end

function SessionService.onChanged(listener: () -> ())
	table.insert(listeners, listener)
end

-- Each request returns nil when it worked, or a short reason when it did not.

function SessionService.setReady(player: Player, ready: boolean): string?
	local index = findIndex(player)
	if not index then
		return "NotInSession"
	elseif phase ~= "Lobby" then
		return "NotInLobby"
	elseif index == 1 then
		return "HostIsAlwaysReady"
	end

	if members[index].ready ~= ready then
		members[index].ready = ready
		notifyChanged()
	end
	return nil
end

function SessionService.setFriendsOnly(player: Player, value: boolean): string?
	if not SessionService.isHost(player) then
		return "NotHost"
	end

	if friendsOnly ~= value then
		friendsOnly = value
		notifyChanged()
	end
	return nil
end

function SessionService.startRun(player: Player): string?
	if not SessionService.isHost(player) then
		return "NotHost"
	elseif phase ~= "Lobby" then
		return "NotInLobby"
	end
	for index, member in members do
		if index > 1 and not member.ready then
			return "NotEveryoneReady"
		end
	end

	phase = "InRun"
	print(`[Session] Run started with {#members} player(s)`)
	notifyChanged()
	return nil
end

function SessionService.cancelRun(player: Player): string?
	if not SessionService.isHost(player) then
		return "NotHost"
	elseif phase ~= "InRun" then
		return "NotInRun"
	end

	phase = "Lobby"
	for _, member in members do
		member.ready = false
	end
	print("[Session] Run cancelled, back to the lobby")
	notifyChanged()
	return nil
end

function SessionService.Start()
	Players.PlayerRemoving:Connect(removePlayer)
end

return SessionService
