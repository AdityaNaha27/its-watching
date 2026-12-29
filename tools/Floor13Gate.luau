--!strict
-- The folding gate at the end of floor 13's first corridor, and the old wall
-- telephone beside it. Run in Edit mode after Floor13Decay. The telephone is
-- the model ServerStorage.Props.WallPhone (asset 80976765839436).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local floor = workspace.Hotel.Floor13
local Folding = require(ReplicatedStorage.Shared.FoldingGate:Clone())
local V3 = Vector3.new

local function fresh(name: string): Model
	local old = floor:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = name
	-- Always there for every player, so it never arrives in an old position.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = floor
	return model
end

local function part(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cframe
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if color then
		p.Color = color
		p.Material = Enum.Material.CorrodedMetal
		p.MaterialVariant = "OldMetal"
	else
		p.Transparency = 1
		p.CastShadow = false
	end
	p.Parent = parent
	return p
end

-- The gate --------------------------------------------------------------------

local IRON, LIGHTER, BRASS = Color3.fromRGB(150, 132, 112), Color3.fromRGB(172, 152, 126), Color3.fromRGB(190, 150, 84)
local gate = fresh("Gate")
-- A wall on each side, because the corridor is wider than the gate.
local plaster, wood
for _, wall in floor.Walls:GetChildren() do
	if wall:IsA("BasePart") and math.abs(wall.Position.X) == 4.5 then
		plaster = wall
	end
end
for _, strip in floor.Frames:GetChildren() do
	if strip.Name == "Skirting" and math.abs(strip.Position.X) == 4.5 then
		wood = strip
	end
end
for _, side in { -1, 1 } do
	local wall = part(gate, "Side", V3(1.52, 9, 0.6), CFrame.new(side * 3.26, 184.5, 1024.5), plaster.Color)
	wall.Material, wall.MaterialVariant = plaster.Material, plaster.MaterialVariant
	wall.CanCollide = true
	local strip = part(gate, "Skirting", V3(1.5, 0.55, 0.76), CFrame.new(side * 3.255, 180.27, 1024.5), wood.Color)
	strip.Material, strip.MaterialVariant = wood.Material, wood.MaterialVariant
end
for _, side in { -1, 1 } do
	part(gate, "Frame", V3(0.16, 9, 0.72), CFrame.new(side * 2.42, 184.5, 1024.5), IRON)
end
part(gate, "Frame", V3(4.7, 0.5, 0.72), CFrame.new(0, 188.74, 1024.5), IRON)
part(gate, "Frame", V3(4.7, 0.05, 0.4), CFrame.new(0, 180.03, 1024.5), IRON)

local pieces = Instance.new("Model")
pieces.Name = "Pieces"
pieces.Parent = gate
for column = 1, Folding.Columns do
	-- Round bars, lying along x until they are stood up.
	local isEnd = column == 1 or column == Folding.Columns
	local thick = if isEnd then 0.15 else 0.085
	local bar = part(pieces, "Bar", V3(8.3, thick, thick), CFrame.identity, IRON)
	bar.Shape = Enum.PartType.Cylinder
	bar:SetAttribute("Column", column)
	bar:SetAttribute("Offset", CFrame.Angles(0, 0, math.rad(90)))
	if column < Folding.Columns then
		for row = 1, Folding.Rows do
			for _, slant in { -1, 1 } do
				local slat = part(pieces, "Slat", V3(Folding.SlatLength, 0.075, 0.03), CFrame.identity, LIGHTER)
				slat:SetAttribute("Column", column)
				slat:SetAttribute("Row", row)
				slat:SetAttribute("Slant", slant)
			end
		end
	end
end
-- The lock on the bar that moves, and its keyhole and handle.
local function onLast(name: string, size: Vector3, offset: CFrame, color: Color3, shape: Enum.PartType?)
	local p = part(pieces, name, size, CFrame.identity, color)
	if shape then
		p.Shape = shape
	end
	p:SetAttribute("Column", Folding.Columns)
	p:SetAttribute("Offset", offset)
end
onLast("Lock", V3(0.34, 0.8, 0.2), CFrame.new(-0.1, -0.75, 0), IRON)
for _, side in { -1, 1 } do
	onLast("Plate", V3(0.03, 0.2, 0.2), CFrame.new(-0.1, -0.62, side * 0.11) * CFrame.Angles(0, math.rad(90), 0), BRASS, Enum.PartType.Cylinder)
	onLast("Handle", V3(0.22, 0.06, 0.06), CFrame.new(-0.12, -0.92, side * 0.16), BRASS, Enum.PartType.Cylinder)
	onLast("Handle", V3(0.12, 0.05, 0.05), CFrame.new(-0.03, -0.92, side * 0.13) * CFrame.Angles(0, math.rad(90), 0), BRASS, Enum.PartType.Cylinder)
end
Folding.place(gate, 0)

-- What stops people: all of it while it is shut, and the folded end always.
local blocker = part(gate, "Blocker", V3(4.7, 9, 0.3), CFrame.new(0, 184.5, 1024.5))
blocker.CanCollide = true
blocker:SetAttribute("Kind", "Gate")
blocker:SetAttribute("Prompt", "Open the gate")
local stack = part(gate, "Stack", V3(1.2, 9, 0.3), CFrame.new(-1.8, 184.5, 1024.5))
stack.CanCollide = true
stack.CanQuery = false

-- The telephone ---------------------------------------------------------------

local phone = fresh("WallPhone")
-- The middle of its board, against the wall and facing the lift.
local AT = CFrame.new(3.27, 184.9, 1024.2)
local master = game:GetService("ServerStorage").Props.WallPhone
for _, name in { "PhoneBody", "PhoneHandset", "PhoneCordUp", "PhoneCordDown" } do
	local source = master:FindFirstChild(name, true) :: MeshPart
	local mesh = source:Clone()
	mesh.Name = name:sub(6)
	mesh.Anchored = true
	mesh.CanCollide, mesh.CanTouch, mesh.CanQuery = false, false, false
	-- The importer turns things round.
	local home = CFrame.Angles(0, math.pi, 0) * source.CFrame
	mesh:SetAttribute("Home", home)
	mesh.CFrame = AT * (if name == "PhoneHandset" then CFrame.new(0, 0.99, -0.5) else CFrame.identity) * home
	mesh.Transparency = if name == "PhoneCordDown" then 1 else 0
	mesh.Parent = phone
end
phone:SetAttribute("At", AT)
phone:SetAttribute("Kind", "WallPhone")
phone:SetAttribute("Prompt", "Answer")
-- What people point at.
local touch = part(phone, "Touch", V3(1.3, 2.3, 0.8), AT * CFrame.new(0, 0, -0.4))
phone.PrimaryPart = touch
game:GetService("CollectionService"):AddTag(blocker, "Interactable")
return "built"
