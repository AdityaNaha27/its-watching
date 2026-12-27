--!strict
-- Drives the failing ceiling light in the lobby, and the slow pulse of the
-- light by the elevator. Runs separately for each player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig")).Flicker

local FailingLight = require(script.Parent.Parent:WaitForChild("FailingLight"))

local DEAD_TUBE = Color3.fromRGB(52, 46, 38)

local LobbyAmbienceController = {}

local getLevel: () -> number = function()
	return 1
end
-- Replaces the level while something else is in charge of the light.
local override: number? = nil

-- How bright the ceiling light is meant to be right now, from 0 to 1.
function LobbyAmbienceController.GetLightLevel(): number
	return override or getLevel()
end

function LobbyAmbienceController.GetOverride(): number?
	return override
end

-- Holds the light at a level, or hands it back with nil.
function LobbyAmbienceController.SetOverride(value: number?)
	override = value
end

function LobbyAmbienceController.Start()
	local lights = Workspace:WaitForChild("Lobby"):WaitForChild("Lights")
	local tube = lights:WaitForChild("CeilingTube") :: BasePart
	local main = tube:WaitForChild("Light") :: SurfaceLight
	local spill = tube:WaitForChild("SpillPoint"):WaitForChild("Spill") :: PointLight
	local elevator = lights:WaitForChild("ElevatorGlow"):WaitForChild("Light") :: Light

	getLevel = FailingLight.start()

	local tubeColor = tube.Color
	local mainBrightness, spillBrightness = main.Brightness, spill.Brightness
	local elevatorBrightness = elevator.Brightness

	RunService.PreRender:Connect(function()
		local now = os.clock()
		local shown = LobbyAmbienceController.GetLightLevel() * FailingLight.tremble(0)
		main.Brightness = mainBrightness * shown
		spill.Brightness = spillBrightness * shown
		tube.Color = DEAD_TUBE:Lerp(tubeColor, shown)

		local pulse = 0.5 + 0.5 * math.sin(now / Config.ElevatorPulseSeconds * 2 * math.pi)
		elevator.Brightness = elevatorBrightness * (1 - Config.ElevatorPulseAmount * pulse)
	end)
end

return LobbyAmbienceController
