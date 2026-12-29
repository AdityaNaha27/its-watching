--!strict
-- The folding gate at the end of floor 13's first corridor: upright bars with
-- crossed slats between them. `place` puts every piece where it belongs for
-- how far the gate is open. Each piece knows its Column, and a slat its Row
-- and Slant. tools/Floor13Gate builds them.

local FoldingGate = {}

FoldingGate.Columns = 9
FoldingGate.Rows = 3
FoldingGate.SlatLength = 1.5

-- The first bar never moves. The others fold up against it.
local FIRST_X = -2.27
local Z = 1024.5
local FLOOR = 180
local BAR_HEIGHT = 8.3
local FIRST_ROW, ROW_EVERY = 1.75, 2.5
local CLOSED, OPEN = 0.5675, 0.13

function FoldingGate.place(gate: Instance, opened: number)
	local pieces = gate:FindFirstChild("Pieces")
	if not pieces then
		return
	end
	local gap = CLOSED + (OPEN - CLOSED) * opened
	local slope = math.acos(math.clamp(gap / FoldingGate.SlatLength, 0, 1))
	for _, piece in pieces:GetChildren() do
		local column = piece:GetAttribute("Column")
		if not piece:IsA("BasePart") or type(column) ~= "number" then
			continue
		end
		local x = FIRST_X + (column - 1) * gap
		local slant = piece:GetAttribute("Slant")
		if type(slant) == "number" then
			local height = FIRST_ROW + ((piece:GetAttribute("Row") :: number) - 1) * ROW_EVERY
			piece.CFrame = CFrame.new(x + gap / 2, FLOOR + height, Z + slant * 0.045) * CFrame.Angles(0, 0, slant * slope)
		else
			piece.CFrame = CFrame.new(x, FLOOR + 0.12 + BAR_HEIGHT / 2, Z) * (piece:GetAttribute("Offset") :: CFrame? or CFrame.identity)
		end
	end
end

return FoldingGate
