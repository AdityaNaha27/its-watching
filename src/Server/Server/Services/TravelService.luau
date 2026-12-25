--!strict
-- Takes a team from the lobby to a server of its own for the run, and back
-- again. In Studio nobody can move, so the team stays and only its phase
-- changes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Server = script.Parent.Parent
local LobbyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig"))
local RosterStore = require(Server:WaitForChild("RosterStore"))
local TeleportGateway = require(Server:WaitForChild("TeleportGateway"))
local InviteService = require(script.Parent:WaitForChild("InviteService"))
local SessionService = require(script.Parent:WaitForChild("SessionService"))

type Team = SessionService.Team

local TravelService = {}

local pretendLive = false

local function canTravel(): boolean
	return pretendLive or not RunService:IsStudio()
end

local function saveRoster(team: Team): string?
	local userIds = {}
	for _, player in SessionService.getPlayers(team) do
		table.insert(userIds, player.UserId)
	end
	return RosterStore.save({ userIds = userIds, friendsOnly = team.friendsOnly })
end

-- Someone was left behind. If the whole team was, they simply try again.
-- Otherwise the rest have gone, so this player can follow with one press.
local function onLeftBehind(team: Team, player: Player, destination: TeleportGateway.Destination, rosterId: string, size: number)
	task.wait(LobbyConfig.Travel.RegroupSeconds)
	if SessionService.getTeam(player) ~= team or team.phase ~= "Leaving" then
		return
	end
	if #team.members == size then
		SessionService.setPhase(team, "Lobby")
		return
	end
	SessionService.release(player)
	SessionService.admit(player, SessionService.createTeam())
	InviteService.offerReturn(player, destination, { run = rosterId }, size - 1)
end

-- Roblox can accept a move that then never happens, without saying so.
local function giveUpLater(team: Team, leftBehind: (Player) -> ())
	task.delay(LobbyConfig.Travel.GiveUpSeconds, function()
		if team.phase == "Leaving" then
			for _, player in SessionService.getPlayers(team) do
				task.spawn(leftBehind, player)
			end
		end
	end)
end

function TravelService.startRun(player: Player): string?
	local reason = SessionService.checkStart(player)
	local team = SessionService.getTeam(player)
	if reason or not team then
		return reason or "NotInSession"
	end
	SessionService.setPhase(team, "Leaving")
	if not canTravel() then
		task.delay(LobbyConfig.Travel.RideSeconds, function()
			if team.phase == "Leaving" then
				SessionService.setPhase(team, "InRun")
			end
		end)
		return nil
	end

	task.spawn(function()
		local startedAt = os.clock()
		local rosterId = saveRoster(team)
		-- Everyone finishes the lift ride first, and is in the dark by then.
		task.wait(math.max(LobbyConfig.Travel.RideSeconds - (os.clock() - startedAt), 0))
		if not rosterId then
			SessionService.setPhase(team, "Lobby")
			return
		end
		local players = SessionService.getPlayers(team)
		local destination = { kind = "Reserved", id = HttpService:GenerateGUID(false) }
		local function leftBehind(stranded: Player)
			onLeftBehind(team, stranded, destination, rosterId, #players)
		end
		TeleportGateway.sendGroup(players, destination, { run = rosterId }, leftBehind)
		giveUpLater(team, leftBehind)
	end)
	return nil
end

-- Ends the run for everyone and takes the team back to a lobby together.
function TravelService.endRun(player: Player): string?
	local team = SessionService.getTeam(player)
	if not team or not SessionService.isHost(player) then
		return "NotHost"
	elseif team.phase ~= "InRun" then
		return "NotInRun"
	end
	if not canTravel() then
		SessionService.setPhase(team, "Lobby")
		return nil
	end

	SessionService.setPhase(team, "Leaving")
	task.spawn(function()
		local rosterId = saveRoster(team)
		task.wait(LobbyConfig.Travel.FadeSeconds)
		-- Without a list they still get back, each to a lobby of their own.
		local function leftBehind(stranded: Player)
			if SessionService.getTeam(stranded) == team and team.phase == "Leaving" then
				SessionService.setPhase(team, "InRun")
			end
		end
		local destination = { kind = "Public", id = "" }
		TeleportGateway.sendGroup(SessionService.getPlayers(team), destination, { reunion = rosterId }, leftBehind)
		giveUpLater(team, leftBehind)
	end)
	return nil
end

-- Makes Studio behave like the live game, so tests can check the travel rules.
function TravelService.setPretendLive(value: boolean)
	pretendLive = value
end

return TravelService
