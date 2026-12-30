--!strict
-- Lets a scare be heard over the music: the music sinks while it plays, and
-- rises again afterwards. Whatever plays music multiplies its volume by
-- `getLevel()`. The chase music in room 1207 never sinks.

local RunService = game:GetService("RunService")

local MusicDuck = {}

local SINK_SECONDS = 0.25
local RISE_SECONDS = 3

local level = 1
-- Each reason has its own level, and the lowest one counts.
local holds: { [string]: { level: number, ends: number } } = {}

-- 1 leaves the music alone and 0 is silence.
function MusicDuck.dip(reason: string, to: number, seconds: number)
	holds[reason] = { level = to, ends = os.clock() + seconds }
end

function MusicDuck.release(reason: string)
	holds[reason] = nil
end

function MusicDuck.getLevel(): number
	return level
end

RunService.Heartbeat:Connect(function(passed)
	local goal = 1
	for reason, hold in holds do
		if os.clock() > hold.ends then
			holds[reason] = nil
		else
			goal = math.min(goal, hold.level)
		end
	end
	level = if goal < level then math.max(level - passed / SINK_SECONDS, goal) else math.min(level + passed / RISE_SECONDS, goal)
end)

return MusicDuck
