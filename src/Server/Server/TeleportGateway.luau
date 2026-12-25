--!strict
-- The only place that moves players between servers. Retries when Roblox is
-- busy. In Studio it only reports what it would have done.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local MAX_ATTEMPTS = 4

-- "Server" is one public server, "Public" is whichever public server Roblox
-- picks, and "Reserved" is a private one that we create for a run.
export type Destination = {
	kind: string,
	id: string,
}

export type Data = { [string]: any }

type Job = {
	destination: Destination,
	data: Data,
	attempts: number,
	onFailed: (Player) -> (),
}

local TeleportGateway = {}

local pending: { [Player]: Job } = {}
local studioId = HttpService:GenerateGUID(false)
local testHandler: ((Player, Destination, Data) -> ())? = nil

-- True on a server created for one team's run.
function TeleportGateway.isRunServer(): boolean
	return game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
end

function TeleportGateway.getCurrent(): Destination
	if TeleportGateway.isRunServer() then
		return { kind = "Reserved", id = game.PrivateServerId }
	end
	return { kind = "Server", id = if RunService:IsStudio() then studioId else game.JobId }
end

local function createOptions(job: Job): TeleportOptions
	local options = Instance.new("TeleportOptions")
	if job.destination.kind == "Reserved" then
		options.ReservedServerId = job.destination.id
	elseif job.destination.kind == "Server" then
		options.ServerInstanceId = job.destination.id
	end
	options:SetTeleportData(job.data)
	return options
end

-- Players with this job who are still here.
local function stillWaiting(players: { Player }, job: Job): { Player }
	local result = {}
	for _, player in players do
		if player.Parent == Players and pending[player] == job then
			table.insert(result, player)
		end
	end
	return result
end

local function fail(players: { Player }, job: Job)
	for _, player in stillWaiting(players, job) do
		pending[player] = nil
		task.spawn(job.onFailed, player)
	end
end

local function attempt(players: { Player }, job: Job)
	while true do
		local group = stillWaiting(players, job)
		if #group == 0 then
			return
		end
		job.attempts += 1
		local started, message = pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, group, createOptions(job))
		end)
		if started then
			return
		end
		warn(`[Teleport] {#group} player(s), attempt {job.attempts}: {message}`)
		if job.attempts >= MAX_ATTEMPTS then
			fail(group, job)
			return
		end
		task.wait(1)
	end
end

-- Sends players to the same server together. Calls onFailed for each one who
-- is still here at the end.
function TeleportGateway.sendGroup(players: { Player }, destination: Destination, data: Data, onFailed: (Player) -> ())
	if testHandler then
		for _, player in players do
			testHandler(player, destination, data)
		end
		return
	end
	if RunService:IsStudio() then
		print(`[Teleport] Studio: would send {#players} player(s) to {destination.kind} {destination.id}`)
		return
	end
	local job: Job = { destination = destination, data = data, attempts = 0, onFailed = onFailed }
	for _, player in players do
		pending[player] = job
	end
	task.spawn(attempt, players, job)
end

function TeleportGateway.send(player: Player, destination: Destination, data: Data, onFailed: (Player) -> ())
	TeleportGateway.sendGroup({ player }, destination, data, onFailed)
end

function TeleportGateway.setTestHandler(handler: ((Player, Destination, Data) -> ())?)
	testHandler = handler
end

-- A teleport can still fail for one player after Roblox accepted it.
TeleportService.TeleportInitFailed:Connect(function(player, result)
	local shared = pending[player]
	if not shared then
		return
	end
	-- From here on this player is on their own, with their own count.
	local job = table.clone(shared)
	pending[player] = job
	local canRetry = result == Enum.TeleportResult.Flooded or result == Enum.TeleportResult.Failure
	if canRetry and job.attempts < MAX_ATTEMPTS then
		task.wait(if result == Enum.TeleportResult.Flooded then 15 else 1)
		attempt({ player }, job)
	else
		fail({ player }, job)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	pending[player] = nil
end)

return TeleportGateway
