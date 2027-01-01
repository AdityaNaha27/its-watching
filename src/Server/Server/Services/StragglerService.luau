--!strict
-- Counts how long each player has stayed in one hiding place on floor 13. After
-- a while the Woman in White comes to wander near whoever has stayed longest,
-- and later she takes them out. WomanService does the walking and the taking.
-- Settings are under Straggler in ScareConfig.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Woman.Straggler
local HidingService = require(script.Parent:WaitForChild("HidingService"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))
local WomanService = require(script.Parent:WaitForChild("WomanService"))

-- `stayed` is how long they were in there altogether, and `away` how long they
-- have been out of it since.
type Stay = { spot: Model, stayed: number, away: number }

local StragglerService = {}

local EVERY = 0.25

local stays: { [Player]: Stay } = {}

-- Someone alone has longer.
local function getLimits(): { DriftAfter: number, TakeAfter: number }
	return if WomanService.getTeamSize() == 1 then Config.Alone else Config.Team
end

function StragglerService.getStayed(player: Player): number
	local stay = stays[player]
	return if stay then stay.stayed else 0
end

local function count(passed: number)
	for _, player in Players:GetPlayers() do
		local spot, stay = HidingService.getSpot(player), stays[player]
		if spot then
			if not stay or stay.spot ~= spot then
				stay = { spot = spot, stayed = 0, away = 0 }
				stays[player] = stay
			end
			stay.stayed += passed
			stay.away = 0
		elseif stay then
			-- Stepping out and straight back in does not start it again.
			stay.away += passed
			if stay.away >= Config.ForgetAfter then
				stays[player] = nil
			end
		end
	end
end

-- Tells her who has stayed longest, if it is long enough.
local function choose()
	local limits = getLimits()
	local longest, most = nil :: Player?, limits.DriftAfter
	for player, stay in stays do
		if stay.away == 0 and stay.stayed >= most then
			longest, most = player, stay.stayed
		end
	end
	if longest then
		WomanService.setStraggler({ player = longest, spot = stays[longest].spot, isDue = most >= limits.TakeAfter })
	else
		WomanService.setStraggler(nil)
	end
end

function StragglerService.Init()
	Players.PlayerRemoving:Connect(function(player)
		stays[player] = nil
	end)
	HotelService.onReset(function()
		table.clear(stays)
	end)
	WomanService.onCaught(function(player)
		stays[player] = nil
	end)
	ScareService.addShortcut("Straggler", "Woman in White: you have hidden too long (hide first)", function(player)
		local stay = stays[player]
		if stay then
			stay.stayed = math.max(stay.stayed, getLimits().TakeAfter)
		end
	end)
end

function StragglerService.Start()
	task.spawn(function()
		while true do
			count(task.wait(EVERY))
			choose()
		end
	end)
end

return StragglerService
