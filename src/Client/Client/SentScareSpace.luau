--!strict
-- Finds out whether the Observer can come running at somebody where they stand:
-- a long way with nothing in it, high enough for him, with a floor all along.
-- SentScareController asks just before a scare. It changes nothing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).SentScare.Corridor

export type Way = {
	-- On the floor in the middle of the way, beside whoever it is for.
	middle: Vector3,
	-- From there to where he comes from.
	direction: Vector3,
	length: number,
	-- They are looking that way already.
	isAhead: boolean,
}

local SentScareSpace = {}

local FLAT = Vector3.new(1, 0, 1)
local WAYS = { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis }
-- His width, and from the knees to above his head.
local WIDTH, LOW, HIGH = 2.6, 1.3, 8.1
-- Above this is floor 13.
SentScareSpace.DustAbove = 172

local function getFloor(at: Vector3, params: RaycastParams): number?
	local hit = Workspace:Raycast(at, Vector3.yAxis * -9, params)
	return hit and hit.Position.Y
end

-- How far it is clear from a point on the floor, up to `longest`.
local function measure(from: Vector3, way: Vector3, longest: number, params: RaycastParams): number
	local size = Vector3.new(WIDTH, HIGH - LOW, 0.4)
	local at = from + Vector3.yAxis * (LOW + HIGH) / 2
	local hit = Workspace:Blockcast(CFrame.lookAlong(at, way), size, way * longest, params)
	local length = if hit then hit.Distance - 0.8 else longest
	for far = 3, length, 3 do
		local floor = getFloor(from + way * far + Vector3.yAxis * 2, params)
		if not floor or math.abs(floor - from.Y) > 0.7 then
			return far - 3
		end
	end
	return length
end

-- `at` is where somebody stands and `look` where they look. `ignored` are all the
-- people, and `her` is where the Woman in White is, if she is there.
function SentScareSpace.find(at: Vector3, look: Vector3, ignored: { Instance }, her: Vector3?): Way?
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = ignored
	local floor = getFloor(at, params)
	if not floor then
		return nil
	end
	local longest = if at.Y > SentScareSpace.DustAbove then Config.LongestInDust else Config.Longest
	local feet = Vector3.new(at.X, floor, at.Z)
	local chest = feet + Vector3.yAxis * 3
	local facing = (look * FLAT)
	facing = if facing.Magnitude > 0.05 then facing.Unit else Vector3.zAxis
	local best: Way? = nil
	local highest = -math.huge
	for _, way in WAYS do
		-- He keeps to the middle of it.
		local across = Vector3.new(-way.Z, 0, way.X)
		local right, left = Workspace:Raycast(chest, across * 9, params), Workspace:Raycast(chest, across * -9, params)
		local shift = 0
		if right and left then
			shift = (right.Distance - left.Distance) / 2
		elseif right then
			shift = math.min(right.Distance - 2.5, 0)
		elseif left then
			shift = math.max(2.5 - left.Distance, 0)
		end
		local middle = feet + across * shift
		local length = measure(middle, way, longest, params)
		if length >= Config.Shortest then
			if her then
				local off = (her - middle) * FLAT
				local along = math.clamp(off:Dot(way), 0, length)
				if (off - way * along).Magnitude < 3.5 then
					continue
				end
			end
			local isAhead = facing:Dot(way) > math.cos(math.rad(Config.SeenDegrees))
			local score = length + (if isAhead then 100 else 0)
			if score > highest then
				highest = score
				best = { middle = middle, direction = way, length = length, isAhead = isAhead }
			end
		end
	end
	return best
end

-- Nothing solid between two points.
function SentScareSpace.isClear(from: Vector3, to: Vector3, ignored: { Instance }): boolean
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = ignored
	return Workspace:Raycast(from, to - from, params) == nil
end

return SentScareSpace
