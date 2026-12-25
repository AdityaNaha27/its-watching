--!strict
-- Makes the lobby lights misbehave: long calm spells, sudden dips, and the
-- occasional failure. Runs separately for each player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig")).Flicker

local DEAD_TUBE = Color3.fromRGB(44, 48, 46)

local LobbyAmbienceController = {}

local random = Random.new()
-- How bright the office light should be, from 0 to 1.
local level = 1

local function pick(range: NumberRange): number
	return random:NextNumber(range.Min, range.Max)
end

local function dip()
	level = pick(Config.DipLevel)
	task.wait(pick(Config.DipSeconds))
	level = 1
end

local function blackout()
	level = Config.BlackoutLevel
	task.wait(pick(Config.BlackoutSeconds))
	-- It catches weakly before it comes back.
	level = 0.4
	task.wait(0.12)
	level = 0.1
	task.wait(0.4)
	level = 1
end

local function disturb()
	while true do
		task.wait(pick(Config.CalmSeconds))
		for _ = 1, random:NextInteger(Config.Dips.Min, Config.Dips.Max) do
			dip()
			task.wait(pick(Config.SecondsBetweenDips))
		end
		if random:NextNumber() < Config.BlackoutChance then
			blackout()
		end
	end
end

function LobbyAmbienceController.Start()
	local lights = Workspace:WaitForChild("Lobby"):WaitForChild("Lights")
	local tube = lights:WaitForChild("OfficeTube") :: BasePart
	local main = tube:WaitForChild("Light") :: SurfaceLight
	local spill = tube:WaitForChild("Spill") :: PointLight
	local elevator = lights:WaitForChild("ElevatorGlow"):WaitForChild("Light") :: Light

	local tubeColor = tube.Color
	local mainBrightness, spillBrightness = main.Brightness, spill.Brightness
	local elevatorBrightness = elevator.Brightness

	RunService.PreRender:Connect(function()
		local now = os.clock()
		local tremble = 1 - Config.TrembleAmount * (0.5 + 0.5 * math.noise(now * 9, 0.5))
		local shown = level * tremble
		main.Brightness = mainBrightness * shown
		spill.Brightness = spillBrightness * shown
		tube.Color = DEAD_TUBE:Lerp(tubeColor, shown)

		local pulse = 0.5 + 0.5 * math.sin(now / Config.ElevatorPulseSeconds * 2 * math.pi)
		elevator.Brightness = elevatorBrightness * (1 - Config.ElevatorPulseAmount * pulse)
	end)

	task.spawn(disturb)
end

return LobbyAmbienceController
