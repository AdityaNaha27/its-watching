--!strict
-- Makes a light behave like a failing tube. Gaps, kinds of disturbance, depths
-- and lengths are all random, so no rhythm forms. Every light made here fails
-- on its own, separately for each player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig")).Flicker

local Flashing = require(script.Parent:WaitForChild("Flashing"))

local FailingLight = {}

local random = Random.new()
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

-- Starts a failing light. Returns a function that gives its level right now,
-- from 0 to 1, without the constant faint tremble.
function FailingLight.start(): () -> number
	local level = 1
	local lastDrop = -math.huge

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

	task.spawn(disturb)
	return function()
		return if Flashing.isReduced() then Flashing.SteadyLevel else level
	end
end

-- The unsteadiness of a tube that is working, as a multiplier.
function FailingLight.tremble(offset: number): number
	if Flashing.isReduced() then
		return 1
	end
	local now = os.clock()
	local noise = math.noise(now * 9, 0.5 + offset) * 0.6 + math.noise(now * 1.7, 7.5 + offset) * 0.4
	return 1 - Config.Tremble * math.clamp(0.5 + noise, 0, 1)
end

return FailingLight
