--!strict
-- Runs the six security monitors: grain, bursts of static, lost signals and,
-- very rarely, a corridor that should not exist. Runs separately for each
-- player, so two people can disagree about what they saw.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LobbySounds = require(script.Parent.Parent:WaitForChild("LobbySounds"))
local SecurityFeed = require(script.Parent.Parent:WaitForChild("SecurityFeed"))
local LobbyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig"))

local Config = LobbyConfig.Monitors
local SoundConfig = LobbyConfig.Sound

local LobbyMonitorController = {}

local random = Random.new()

local function lookDown(x: number, turnDegrees: number): CFrame
	return CFrame.new(x, 7.1, -0.6) * CFrame.Angles(0, math.rad(turnDegrees), 0) * CFrame.Angles(math.rad(-14), 0, 0)
end

-- In the order the monitors are numbered: bottom row, then top row.
local SCENES: { SecurityFeed.Scene } = {
	{ label = "FL 02", segments = 7, lights = { 2, 5 }, ending = "Lift", camera = lookDown(-2, -7) },
	{ label = "FL 05", segments = 6, lights = { 1, 4 }, ending = "Door", camera = lookDown(2, 7), extra = "Trolley" },
	{ label = "FL 07", segments = 8, lights = { 3 }, ending = "Window", camera = lookDown(0, 0) },
	{ label = "FL 09", segments = 7, lights = { 1, 6 }, ending = "Lift", camera = lookDown(2, 8) },
	{ label = "FL 11", segments = 7, lights = { 3, 6 }, ending = "Door", camera = lookDown(0, 0), extra = "Chair" },
	{ label = "FL 12", segments = 7, lights = { 2 }, ending = "Window", camera = lookDown(-2, -8) },
}

-- No end, no floor number, and doors in the floor and ceiling.
local WRONG_SCENE: SecurityFeed.Scene = {
	label = "FL --",
	segments = 16,
	lights = { 2, 4, 6, 8, 10, 12, 14, 16 },
	ending = "None",
	camera = CFrame.new(0, 4, -0.6) * CFrame.Angles(0, 0, math.rad(24)),
	wrong = true,
}

type Monitor = {
	part: BasePart,
	feed: SecurityFeed.Feed,
	scene: SecurityFeed.Scene,
	-- Stops a screen doing two things at once.
	busy: boolean,
}

local function pick(range: NumberRange): number
	return range.Min + (range.Max - range.Min) * random:NextNumber()
end

local function burst(monitor: Monitor, seconds: number)
	local feed = monitor.feed
	if random:NextNumber() < SoundConfig.StaticHeardChance then
		LobbySounds.PlayStatic(monitor.part, seconds)
	end
	feed.setSlip(random:NextNumber(-0.14, 0.14))
	feed.setStatic(random:NextNumber(0.35, 0.9))
	task.wait(seconds)
	feed.setSlip(0)
	feed.setStatic(0)
end

local function disturb(monitor: Monitor)
	while true do
		task.wait(pick(Config.StaticEvery))
		if monitor.busy then
			continue
		end
		monitor.busy = true
		if random:NextNumber() < Config.LossChance then
			monitor.feed.setStatic(1)
			task.wait(pick(Config.LossSeconds))
		end
		burst(monitor, pick(Config.StaticSeconds))
		monitor.busy = false
	end
end

local function showWrongCorridor(monitor: Monitor)
	monitor.busy = true
	burst(monitor, 0.2)
	-- The room goes quiet for exactly as long as the corridor is there.
	local seconds = pick(Config.WrongSeconds)
	LobbySounds.Hush(seconds, 0.05, true)
	monitor.feed.showScene(WRONG_SCENE)
	task.wait(seconds)
	LobbySounds.PlayStatic(monitor.part, 0.25)
	monitor.feed.setStatic(0.9)
	monitor.feed.showScene(monitor.scene)
	task.wait(0.25)
	monitor.feed.setStatic(0)
	monitor.busy = false
end

function LobbyMonitorController.Start()
	local folder = Workspace:WaitForChild("Lobby"):WaitForChild("Monitors")
	local playerGui = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")
	local monitors: { Monitor } = {}

	for index, scene in SCENES do
		local part = folder:WaitForChild("Monitor" .. index) :: BasePart
		local feed = SecurityFeed.new(part, playerGui)
		feed.showScene(scene)
		local monitor = { part = part, feed = feed, scene = scene, busy = false }
		table.insert(monitors, monitor)
		task.spawn(disturb, monitor)
	end

	-- Screens take turns, so the cost is spread out and they never pulse together.
	task.spawn(function()
		while true do
			for _, monitor in monitors do
				monitor.feed.stepGrain()
				task.wait(1 / (Config.GrainPerSecond * #monitors))
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(pick(Config.WrongEvery))
			local monitor = monitors[random:NextInteger(1, #monitors)]
			if not monitor.busy then
				showWrongCorridor(monitor)
			end
		end
	end)
end

return LobbyMonitorController
