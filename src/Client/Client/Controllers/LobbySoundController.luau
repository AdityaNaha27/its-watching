--!strict
-- Decides when the lobby makes a sound. LobbySounds decides how each one
-- sounds. Runs separately for each player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local LobbyAmbienceController = require(script.Parent:WaitForChild("LobbyAmbienceController"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))
local LobbySounds = require(script.Parent.Parent:WaitForChild("LobbySounds"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig")).Sound

-- The light has failed below the first, and is back above the second.
local LIGHT_OUT = 0.15
local LIGHT_BACK = 0.4

local LobbySoundController = {}

local random = Random.new()

local function pick(range: NumberRange): number
	return range.Min + (range.Max - range.Min) * random:NextNumber()
end

function LobbySoundController.Start()
	local lobby = Workspace:WaitForChild("Lobby")
	local tube = lobby:WaitForChild("Lights"):WaitForChild("CeilingTube") :: BasePart
	local lift = lobby:WaitForChild("Corridor"):WaitForChild("ElevatorDoorLeft") :: BasePart

	task.spawn(LobbySounds.Preload)

	local update = LobbySounds.StartLoops(tube)
	LobbyController.onChanged(function(snapshot)
		if snapshot.phase == "Lobby" then
			LobbySounds.StartMusic()
		end
	end)
	local wasOut = false
	RunService.PreRender:Connect(function()
		local level = LobbyAmbienceController.GetLightLevel()
		update(level)
		if level < LIGHT_OUT then
			wasOut = true
		elseif wasOut and level > LIGHT_BACK then
			wasOut = false
			LobbySounds.PlaySpark(tube)
		end
	end)

	task.spawn(function()
		while true do
			local gap = -math.log(1 - random:NextNumber()) * Config.CreakAverage
			task.wait(math.clamp(gap, Config.CreakLimits.Min, Config.CreakLimits.Max))
			LobbySounds.PlayCreak()
		end
	end)

	task.spawn(function()
		while true do
			task.wait(pick(Config.LiftEvery))
			LobbySounds.PlayLift(lift.Position)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(pick(Config.HushEvery))
			LobbySounds.Hush(pick(Config.HushSeconds), 1.2)
		end
	end)
end

return LobbySoundController
