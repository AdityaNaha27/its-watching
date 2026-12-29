--!strict
-- The rules of the pipe puzzle in the hydro room: which pieces there are, how
-- they join, how far the water gets, and new boards that can always be solved.
-- Knows nothing about players or pictures, so server and client both use it.
--
-- A board is a list of cells, row by row from the top left. The water comes in
-- from the right, and has to leave on the left, toward the wheel.

export type Kind = "Straight" | "Elbow" | "Blank"
export type Cell = {
	kind: Kind,
	-- Quarter turns clockwise, from 0 to 3.
	turn: number,
	-- Rusted solid, so it cannot be turned.
	isStuck: boolean,
}
-- One piece with water in it. Directions are 0 up, 1 right, 2 down, 3 left.
export type Wet = { index: number, from: number, to: number }

local PipeRules = {}

PipeRules.Size = 5
PipeRules.InletRow = 2
PipeRules.OutletRow = 3

local SIZE = PipeRules.Size
local START = (PipeRules.InletRow - 1) * SIZE + SIZE
local FINISH = (PipeRules.OutletRow - 1) * SIZE + 1
local RIGHT, LEFT = 1, 3
-- How many pieces the way through takes.
local SHORTEST, LONGEST = 9, 13
-- Pieces on the way through that are already right, and cannot be turned.
local STUCK_ON_WAY = 3
local STUCK_ELSEWHERE = 2
local BLANKS = NumberRange.new(2, 4)
-- At least this many pieces have to be turned.
local FEWEST_WRONG = 6

local OPENINGS: { [string]: { number } } = { Straight = { 1, 3 }, Elbow = { 0, 1 }, Blank = {} }

local function neighbour(index: number, direction: number): number?
	local column, row = (index - 1) % SIZE, (index - 1) // SIZE
	if direction == 0 then
		row -= 1
	elseif direction == 1 then
		column += 1
	elseif direction == 2 then
		row += 1
	else
		column -= 1
	end
	if column < 0 or row < 0 or column >= SIZE or row >= SIZE then
		return nil
	end
	return row * SIZE + column + 1
end

local function opposite(direction: number): number
	return (direction + 2) % 4
end

-- Where water that comes in from one side goes out, or nil if it cannot get in.
function PipeRules.getExit(cell: Cell, from: number): number?
	local openings = OPENINGS[cell.kind]
	if #openings == 0 then
		return nil
	end
	local first, second = (openings[1] + cell.turn) % 4, (openings[2] + cell.turn) % 4
	return if first == from then second elseif second == from then first else nil
end

-- Every piece with water in it, in order, and whether it reaches the wheel.
function PipeRules.trace(board: { Cell }): ({ Wet }, boolean)
	local wet: { Wet } = {}
	local index: number?, from = START, RIGHT
	while index and #wet < SIZE * SIZE do
		local to = PipeRules.getExit(board[index], from)
		if not to then
			break
		end
		table.insert(wet, { index = index, from = from, to = to })
		if index == FINISH and to == LEFT then
			return wet, true
		end
		index = neighbour(index, to)
		from = opposite(to)
	end
	return wet, false
end

local function findTurn(kind: Kind, from: number, to: number): number
	for turn = 0, 3 do
		if PipeRules.getExit({ kind = kind, turn = turn, isStuck = false }, from) == to then
			return turn
		end
	end
	error("No piece joins these sides")
end

-- A way through the board that wanders, as a list of pieces.
local function findWay(random: Random): { Wet }
	while true do
		local way: { Wet } = {}
		local isUsed: { [number]: boolean } = {}
		local index, from = START, RIGHT
		while #way < LONGEST do
			isUsed[index] = true
			if index == FINISH and from ~= LEFT and #way + 1 >= SHORTEST then
				table.insert(way, { index = index, from = from, to = LEFT })
				return way
			end
			local choices = {}
			for direction = 0, 3 do
				local next = neighbour(index, direction)
				-- Not down from the first piece, which could then not begin both dry
				-- and one tap away.
				local isAllowed = #way > 0 or direction ~= 2
				if direction ~= from and next and isAllowed and not isUsed[next] then
					table.insert(choices, direction)
				end
			end
			if #choices == 0 then
				break
			end
			local to = choices[random:NextInteger(1, #choices)]
			table.insert(way, { index = index, from = from, to = to })
			index = neighbour(index, to) :: number
			from = opposite(to)
		end
	end
end

-- A new board, and one way to solve it: the turn each piece on the way needs.
function PipeRules.create(random: Random): ({ Cell }, { { index: number, turn: number } })
	while true do
		local board: { Cell } = {}
		local way = findWay(random)
		local answer = {}
		local wrong = 0
		-- Never the first two, and never two beside each other.
		local stuck: { [number]: boolean } = {}
		local places = {}
		for place = 3, #way do
			table.insert(places, place)
		end
		random:Shuffle(places)
		local left = STUCK_ON_WAY
		for _, place in places do
			if left > 0 and not stuck[place - 1] and not stuck[place + 1] then
				stuck[place] = true
				left -= 1
			end
		end
		for place, piece in way do
			local kind: Kind = if piece.to == opposite(piece.from) then "Straight" else "Elbow"
			local right = findTurn(kind, piece.from, piece.to)
			local turn = right
			if place == 1 then
				-- One tap away, so the first tap shows what a tap does.
				turn = (right + 3) % 4
			elseif not stuck[place] then
				turn = if kind == "Straight" then right + random:NextInteger(0, 5) else right + random:NextInteger(0, 3)
				turn %= 4
			end
			if kind == "Straight" then
				right %= 2
			end
			local isWrong = if kind == "Straight" then turn % 2 ~= right else turn ~= right
			wrong += if isWrong then 1 else 0
			board[piece.index] = { kind = kind, turn = turn, isStuck = stuck[place] == true }
			table.insert(answer, { index = piece.index, turn = right })
		end
		local rest = {}
		for index = 1, SIZE * SIZE do
			if not board[index] then
				table.insert(rest, index)
			end
		end
		random:Shuffle(rest)
		local blanks = random:NextInteger(BLANKS.Min, BLANKS.Max)
		for place, index in rest do
			board[index] = {
				kind = if place <= blanks then "Blank" elseif random:NextNumber() < 0.6 then "Elbow" else "Straight",
				turn = random:NextInteger(0, 3),
				isStuck = place > blanks and place <= blanks + STUCK_ELSEWHERE,
			}
		end
		if wrong >= FEWEST_WRONG then
			return board, answer
		end
	end
end

-- Whether a piece is the right way round for that answer.
function PipeRules.isRight(cell: Cell, turn: number): boolean
	return if cell.kind == "Straight" then cell.turn % 2 == turn % 2 else cell.turn == turn
end

return PipeRules
