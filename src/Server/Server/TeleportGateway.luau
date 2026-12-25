--!strict
-- The only place that moves players between servers. Retries when Roblox is
-- busy. In Studio it only reports what it would have done.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local MAX_ATTEMPTS = 4

-- "Server" is a public server, "Reserved" one that we created ourselves.
export type Destination = {
	kind: string,
	id: string,
}

type Pending = {
	destination: Destination,
	data: { [string]: any },
	attempts: number,
	onFailed: (Player) -> (),
}

local TeleportGateway = {}

local pending: { [Player]: Pending } = {}
local studioId = HttpService:GenerateGUID(false)
local testHandler: ((Player, Destination, { [string]: any }) -> ())? = nil

function TeleportGateway.getCurrent(): Destination
	if game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0 then
		return { kind = "Reserved", id = game.PrivateServerId }
	end
	return { kind = "Server", id = if RunService:IsStudio() then studioId else game.JobId }
end

local function attempt(player: Player)
	local job = pending[player]
	if not job then
		return
	end

	while player.Parent == Players and pending[player] == job do
		job.attempts += 1
		local options = Instance.new("TeleportOptions")
		if job.destination.kind == "Reserved" then
			options.ReservedServerId = job.destination.id
		else
			options.ServerInstanceId = job.destination.id
		end
		options:SetTeleportData(job.data)

		local started, message = pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, { player }, options)
		end)
		if started then
			return
		end
		warn(`[Teleport] {player.Name}, attempt {job.attempts}: {message}`)
		if job.attempts >= MAX_ATTEMPTS then
			pending[player] = nil
			job.onFailed(player)
			return
		end
		task.wait(1)
	end
end

-- Sends one player to a lobby. Calls onFailed if they are still here at the end.
function TeleportGateway.send(player: Player, destination: Destination, data: { [string]: any }, onFailed: (Player) -> ())
	if testHandler then
		testHandler(player, destination, data)
		return
	end
	if RunService:IsStudio() then
		print(`[Teleport] Studio: would send {player.Name} to {destination.kind} {destination.id}`)
		return
	end
	pending[player] = { destination = destination, data = data, attempts = 0, onFailed = onFailed }
	task.spawn(attempt, player)
end

function TeleportGateway.sendToOwnLobby(player: Player, onFailed: (Player) -> ())
	TeleportGateway.send(player, { kind = "Reserved", id = HttpService:GenerateGUID(false) }, {}, onFailed)
end

function TeleportGateway.setTestHandler(handler: ((Player, Destination, { [string]: any }) -> ())?)
	testHandler = handler
end

-- A teleport can still fail after Roblox accepted it.
TeleportService.TeleportInitFailed:Connect(function(player, result)
	local job = pending[player]
	if not job then
		return
	end
	local canRetry = result == Enum.TeleportResult.Flooded or result == Enum.TeleportResult.Failure
	if canRetry and job.attempts < MAX_ATTEMPTS then
		task.wait(if result == Enum.TeleportResult.Flooded then 15 else 1)
		attempt(player)
	else
		pending[player] = nil
		job.onFailed(player)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	pending[player] = nil
end)

return TeleportGateway
