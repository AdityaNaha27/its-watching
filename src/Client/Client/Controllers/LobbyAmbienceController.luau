--!strict
-- Makes the lobby light behave like a failing tube. Gaps, kinds of
-- disturbance, depths and lengths are all random, so no rhythm forms.
-- Runs separately for each player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig")).Flicker

local DEAD_TUBE = Color3.fromRGB(52, 46, 38)

local LobbyAmbienceController = {}

local random = Random.new()
-- How bright the ceiling light should be, from 0 to 1.
local level = 1
-- Replaces the level while something else is in charge of the light.
local override: number? = nil
local lastDrop = -math.huge

local function between(low: number, high: number): number
	return low + (high - low) * random:NextNumber()
end

local function pick(range: NumberRange): number
	return between(range.Min, range.Max)
end

-- A random wait with no typical length: mostly short, occasionally very long.
local function irregular(average: number): number
	return -math.log(1 - random:NextNumber()) * average
end

-- Every fall in brightness goes through here, which keeps flashes slow enough
-- to be safe.
local function drop(to: number)
	local early = Config.MinSecondsBetweenDrops - (os.clock() - lastDrop)
	if early > 0 then
		task.wait(early)
	end
	lastDrop = os.clock()
	level = to
end

local function fade(to: number, seconds: number)
	local from, start = level, os.clock()
	while os.clock() - start < seconds do
		level = from + (to - from) * (os.clock() - start) / seconds
		task.wait()
	end
	level = to
end

-- Some recoveries snap back and some creep.
local function recover()
	if random:NextNumber() < 0.6 then
		level = 1
	else
		fade(1, between(0.1, 0.9))
	end
end

local function dip()
	-- Squaring favours short dips, with a few that hang.
	local hang = random:NextNumber() ^ 2
	drop(between(0.1, 0.85))
	task.wait(0.03 + hang * 0.4)
	recover()
end

local Disturbances: { [string]: () -> () } = {
	Tick = dip,

	Stutter = function()
		for _ = 1, random:NextInteger(2, 7) do
			dip()
			task.wait(irregular(Config.StutterAverage))
		end
	end,

	Sag = function()
		local low = pick(Config.SagLevel)
		lastDrop = os.clock()
		fade(low, between(0.05, 1.2))
		task.wait(pick(Config.SagSeconds))
		if random:NextNumber() < 0.35 then
			drop(low * 0.4)
			task.wait(between(0.05, 0.3))
		end
		recover()
	end,

	Fail = function()
		drop(Config.OutLevel)
		task.wait(pick(Config.OutSeconds))
		-- It catches weakly, perhaps more than once, before it holds.
		for _ = 1, random:NextInteger(0, 3) do
			level = between(0.15, 0.7)
			task.wait(between(0.04, 0.25))
			drop(between(Config.OutLevel, 0.12))
			task.wait(between(0.1, 0.9))
		end
		recover()
	end,
}

local function choose(): () -> ()
	local total = 0
	for _, weight in Config.Weights do
		total += weight
	end
	local roll = random:NextNumber() * total
	for name, weight in Config.Weights do
		roll -= weight
		if roll <= 0 then
			return Disturbances[name]
		end
	end
	return dip
end

local function disturb()
	while true do
		local calm = irregular(Config.CalmAverage)
		task.wait(math.clamp(calm, Config.CalmLimits.Min, Config.CalmLimits.Max))
		choose()()
	end
end

-- How bright the ceiling light is meant to be right now, from 0 to 1.
function LobbyAmbienceController.GetLightLevel(): number
	return override or level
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

	local tubeColor = tube.Color
	local mainBrightness, spillBrightness = main.Brightness, spill.Brightness
	local elevatorBrightness = elevator.Brightness

	RunService.PreRender:Connect(function()
		local now = os.clock()
		local noise = math.noise(now * 9, 0.5) * 0.6 + math.noise(now * 1.7, 7.5) * 0.4
		local shown = (override or level) * (1 - Config.Tremble * math.clamp(0.5 + noise, 0, 1))
		main.Brightness = mainBrightness * shown
		spill.Brightness = spillBrightness * shown
		tube.Color = DEAD_TUBE:Lerp(tubeColor, shown)

		local pulse = 0.5 + 0.5 * math.sin(now / Config.ElevatorPulseSeconds * 2 * math.pi)
		elevator.Brightness = elevatorBrightness * (1 - Config.ElevatorPulseAmount * pulse)
	end)

	task.spawn(disturb)
end

return LobbyAmbienceController
