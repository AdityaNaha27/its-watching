--!strict
-- A map of where a tall walker fits on one floor, measured square stud by
-- square stud, and the way from one place to another on it. Roblox's own
-- pathfinding could not enter the tiled rooms of floor 13.

local Workspace = game:GetService("Workspace")

export type Settings = {
	-- The corners of the area, and the height of its floor.
	From: Vector2,
	To: Vector2,
	FloorHeight: number,
	-- Half her width, and the heights between which nothing may be in the way.
	Radius: number,
	Low: number,
	High: number,
	-- Things that are not in the way, such as doors that open.
	Ignore: { Instance },
}

export type WalkMap = {
	-- The way there, without the start. Nil if there is none.
	findPath: (from: Vector3, to: Vector3) -> { Vector3 }?,
	-- The nearest place she can stand and walk to, within some studs.
	getNearest: (point: Vector3, within: number) -> Vector3?,
	-- Whether she can walk there in a straight line.
	isClear: (from: Vector3, to: Vector3) -> boolean,
	-- Everywhere she can get to, about this many studs apart.
	getPlaces: (apart: number) -> { Vector3 },
	-- How many square studs she can get to.
	size: number,
}

local WalkMap = {}

local CHECKS_PER_FRAME = 1500
-- Walking close to a wall counts as this much longer, for each stud under three.
local WALL_COST = 0.6
local DIAGONAL = math.sqrt(2)

-- Yields while it measures. `start` is a place she can certainly stand.
function WalkMap.build(settings: Settings, start: Vector3): WalkMap
	local width = math.floor(settings.To.X - settings.From.X) + 1
	local depth = math.floor(settings.To.Y - settings.From.Y) + 1
	local count = width * depth
	-- 0 where she cannot be. Otherwise studs to the nearest wall, up to 3.
	local room = buffer.create(count)

	local function toIndex(x: number, z: number): number?
		local column, row = math.round(x - settings.From.X), math.round(z - settings.From.Y)
		if column < 0 or row < 0 or column >= width or row >= depth then
			return nil
		end
		return row * width + column
	end
	local function toPoint(index: number): Vector3
		return Vector3.new(settings.From.X + index % width, settings.FloorHeight, settings.From.Y + index // width)
	end
	local function isOpen(index: number?): boolean
		return index ~= nil and buffer.readu8(room, index) > 0
	end

	-- What is in the way ---------------------------------------------------
	local params = OverlapParams.new()
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = settings.Ignore
	params.MaxParts = 1
	local floorParams = RaycastParams.new()
	floorParams.RespectCanCollide = true
	floorParams.FilterDescendantsInstances = settings.Ignore
	local size = Vector3.new(settings.Radius * 2, settings.High - settings.Low, settings.Radius * 2)
	local middle = Vector3.yAxis * (settings.High + settings.Low) / 2
	for index = 0, count - 1 do
		local point = toPoint(index)
		if #Workspace:GetPartBoundsInBox(CFrame.new(point + middle), size, params) == 0 then
			local floor = Workspace:Raycast(point + Vector3.yAxis * settings.Low, -Vector3.yAxis * (settings.Low + 0.6), floorParams)
			if floor then
				buffer.writeu8(room, index, 1)
			end
		end
		if index % CHECKS_PER_FRAME == CHECKS_PER_FRAME - 1 then
			task.wait()
		end
	end

	-- Only what can be reached from the start ------------------------------
	local reached = buffer.create(count)
	local first = toIndex(start.X, start.Z)
	assert(isOpen(first), "she cannot stand at the start")
	local queue = { first :: number }
	buffer.writeu8(reached, first :: number, 1)
	local head = 1
	while head <= #queue do
		local index = queue[head]
		head += 1
		local column = index % width
		for _, step in { 1, -1, width, -width } do
			local other = index + step
			if (step == 1 and column == width - 1) or (step == -1 and column == 0) or other < 0 or other >= count then
				continue
			end
			if buffer.readu8(room, other) > 0 and buffer.readu8(reached, other) == 0 then
				buffer.writeu8(reached, other, 1)
				table.insert(queue, other)
			end
		end
	end
	room = reached

	-- How far from the walls, twice as many steps as studs that matter.
	for distance = 1, 2 do
		local wider = {}
		for _, index in queue do
			local isInside = buffer.readu8(room, index) == distance
			if isInside then
				for _, step in { 1, -1, width, -width } do
					local other = index + step
					if other < 0 or other >= count or buffer.readu8(room, other) < distance then
						isInside = false
						break
					end
				end
			end
			if isInside then
				table.insert(wider, index)
			end
		end
		for _, index in wider do
			buffer.writeu8(room, index, distance + 1)
		end
	end
	task.wait()

	local map = {} :: WalkMap
	map.size = #queue

	function map.getNearest(point: Vector3, within: number): Vector3?
		local best: Vector3? = nil
		local closest = within
		for z = -math.ceil(within), math.ceil(within) do
			for x = -math.ceil(within), math.ceil(within) do
				local index = toIndex(point.X + x, point.Z + z)
				if index and isOpen(index) then
					local place = toPoint(index)
					local away = Vector2.new(place.X - point.X, place.Z - point.Z).Magnitude
					if away < closest then
						best, closest = place, away
					end
				end
			end
		end
		return best
	end

	function map.isClear(from: Vector3, to: Vector3): boolean
		local step = Vector2.new(to.X - from.X, to.Z - from.Z)
		local parts = math.max(math.ceil(step.Magnitude * 2), 1)
		for part = 0, parts do
			if not isOpen(toIndex(from.X + step.X * part / parts, from.Z + step.Y * part / parts)) then
				return false
			end
		end
		return true
	end

	function map.getPlaces(apart: number): { Vector3 }
		local places = {}
		for row = 0, depth - 1, apart do
			for column = 0, width - 1, apart do
				local index = row * width + column
				-- Not squeezed against anything.
				if buffer.readu8(room, index) >= 2 then
					table.insert(places, toPoint(index))
				end
			end
		end
		return places
	end

	local steps = {
		{ 1, 0, 1 }, { -1, 0, 1 }, { 0, 1, 1 }, { 0, -1, 1 },
		{ 1, 1, DIAGONAL }, { 1, -1, DIAGONAL }, { -1, 1, DIAGONAL }, { -1, -1, DIAGONAL },
	}

	function map.findPath(from: Vector3, to: Vector3): { Vector3 }?
		local near, far = map.getNearest(from, 4), map.getNearest(to, 4)
		if not near or not far then
			return nil
		end
		local startAt, goal = toIndex(near.X, near.Z) :: number, toIndex(far.X, far.Z) :: number
		local goalColumn, goalRow = goal % width, goal // width

		-- A*, with the open places kept in a heap, nearest to the goal on top.
		local cost: { [number]: number } = { [startAt] = 0 }
		local cameFrom: { [number]: number } = {}
		local isDone: { [number]: boolean } = {}
		local heap, weight = { startAt }, { 0 }
		local function push(index: number, value: number)
			local at = #heap + 1
			while at > 1 do
				local parent = at // 2
				if weight[parent] <= value then
					break
				end
				heap[at], weight[at] = heap[parent], weight[parent]
				at = parent
			end
			heap[at], weight[at] = index, value
		end
		local function pop(): number
			local top = heap[1]
			local last = #heap
			local index, value = heap[last], weight[last]
			heap[last], weight[last] = nil, nil
			last -= 1
			if last > 0 then
				local at = 1
				while true do
					local child = at * 2
					if child > last then
						break
					end
					if child < last and weight[child + 1] < weight[child] then
						child += 1
					end
					if weight[child] >= value then
						break
					end
					heap[at], weight[at] = heap[child], weight[child]
					at = child
				end
				heap[at], weight[at] = index, value
			end
			return top
		end

		while #heap > 0 do
			local index = pop()
			if index == goal then
				break
			end
			if isDone[index] then
				continue
			end
			isDone[index] = true
			local column, row = index % width, index // width
			for _, step in steps do
				local x, z = column + step[1], row + step[2]
				if x < 0 or z < 0 or x >= width or z >= depth then
					continue
				end
				local other = z * width + x
				local free = buffer.readu8(room, other)
				if free == 0 or isDone[other] then
					continue
				end
				-- Not across the corner of something.
				if step[3] > 1 and (buffer.readu8(room, row * width + x) == 0 or buffer.readu8(room, z * width + column) == 0) then
					continue
				end
				local total = cost[index] + step[3] * (1 + WALL_COST * (3 - free))
				if total < (cost[other] or math.huge) then
					cost[other] = total
					cameFrom[other] = index
					local dx, dz = math.abs(x - goalColumn), math.abs(z - goalRow)
					push(other, total + math.max(dx, dz) + (DIAGONAL - 1) * math.min(dx, dz))
				end
			end
		end
		if goal ~= startAt and not cameFrom[goal] then
			return nil
		end

		local squares = { goal }
		local at = goal
		while cameFrom[at] do
			at = cameFrom[at]
			table.insert(squares, 1, at)
		end
		-- Straight lines wherever nothing is in between.
		local path = {}
		local current = 1
		while current < #squares do
			local next = math.min(current + 14, #squares)
			while next > current + 1 and not map.isClear(toPoint(squares[current]), toPoint(squares[next])) do
				next -= 1
			end
			table.insert(path, toPoint(squares[next]))
			current = next
		end
		if #path == 0 then
			table.insert(path, far)
		end
		return path
	end

	return map
end

return WalkMap
