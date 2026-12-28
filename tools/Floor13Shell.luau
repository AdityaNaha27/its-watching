--!strict
-- Builds the walls, floors, ceilings and doors of floor 13 from the map. Run in
-- Edit mode. It replaces everything in Hotel.Floor13 except the arrival
-- corridor, which it opens at the far end. Lines are the middles of walls.

local Y, H = 180, 9
local hotel = workspace.Hotel
local floor = hotel.Floor13
local V3 = Vector3.new

-- What to build -------------------------------------------------------------

-- { fixed coordinate, from, to, openings }. An opening is { middle, kind }.
-- door: a door that opens. way: a doorway without a door. low: a hole to crawl
-- through. shut: a door that stays closed.
local ALONG_Z = {
	{ -4.5, 1034, 1060 }, { 4.5, 1034, 1060 }, { -4.5, 1023, 1026 }, { 4.5, 1023, 1026 },
	{ -158, 1026, 1180 }, { 158, 1026, 1180 },
	{ -150, 1034, 1096, { { 1050, "door" }, { 1080, "way" } } },
	{ -150, 1104, 1172, { { 1112, "door" }, { 1146, "door" } } },
	{ 150, 1034, 1096 }, { 150, 1104, 1172, { { 1112, "door" }, { 1155, "way" } } },
	{ -45, 1034, 1096, { { 1066, "way" } } }, { -45, 1104, 1172, { { 1126, "door" } } },
	{ 45, 1034, 1096, { { 1050, "low" }, { 1070, "door" } } }, { 45, 1104, 1172, { { 1125, "door" } } },
	{ -4.5, 1140, 1172 }, { 4.5, 1140, 1172 },
	{ -96, 1034, 1096, { { 1088, "low" } } },
	{ -120, 1034, 1065, { { 1041, "way" }, { 1058, "way" } } }, { -120, 1065, 1096, { { 1073, "way" }, { 1089, "door" } } },
	{ -116, 1104, 1172, { { 1130, "low" }, { 1146, "way" } } }, { -82, 1104, 1172, { { 1150, "low" } } },
	{ -132, 1123, 1138 }, { -98, 1123, 1138 }, { -132, 1157, 1172 }, { -98, 1157, 1172 },
	{ 100, 1034, 1096, { { 1050, "way" }, { 1078, "door" }, { 1090, "low" } } },
	{ 84, 1104, 1172, { { 1118, "low" }, { 1155, "door" } } }, { 121, 1104, 1138, { { 1110, "way" }, { 1131, "way" } } },
	{ 50, 1180, 1232 }, { 150, 1180, 1232 }, { 100, 1180, 1232, { { 1192, "way" }, { 1217, "low" } } },
	{ 75, 1206, 1232 }, { 81, 1180, 1206, { { 1194, "way" } } }, { 125, 1206, 1232 }, { 131, 1180, 1206, { { 1194, "way" } } },
}
local ALONG_X = {
	{ 1026, -158, -4.5 }, { 1026, 4.5, 158 },
	{ 1034, -150, -4.5, { { -125, "door" }, { -70, "door" }, { -20, "way" } } },
	{ 1034, 4.5, 150, { { 70, "door" }, { 125, "way" } } },
	{ 1060, -45, -4.5 }, { 1060, 4.5, 45 }, { 1140, -45, -4.5 }, { 1140, 4.5, 45 },
	{ 1096, -150, -45, { { -125, "door" }, { -85, "way" } } }, { 1104, -150, -45, { { -133, "door" }, { -100, "door" }, { -64, "way" } } },
	{ 1096, 45, 150, { { 75, "way" }, { 125, "door" } } }, { 1104, 45, 150, { { 60, "door" }, { 110, "door" } } },
	{ 1172, -150, -4.5, { { -25, "way" } } }, { 1172, 4.5, 150, { { 25, "way" }, { 65, "door" } } },
	{ 1180, -158, 158, { { -104, "shut" }, { 66, "door" }, { 135, "door" } } },
	{ 1232, 50, 150 },
	{ 1065, -150, -96 }, { 1074, -96, -45, { { -60, "way" } } }, { 1051, -120, -96 }, { 1082, -120, -96 },
	{ 1123, -150, -82, { { -142, "way" }, { -124, "way" }, { -108, "way" }, { -90, "way" } } },
	{ 1138, -150, -82, { { -106, "low" } } },
	{ 1157, -150, -82, { { -142, "way" }, { -124, "way" }, { -108, "way" }, { -90, "way" } } },
	{ 1065, 100, 150, { { 125, "way" } } }, { 1138, 84, 150 }, { 1123, 121, 150 },
	{ 1206, 50, 150, { { 62, "way" }, { 88, "way" }, { 112, "way" }, { 138, "way" } } },
}
-- { from x, from z, to x, to z }. The courtyard has neither floor nor ceiling here.
local SLABS = {
	{ -158.5, 1023, 158.5, 1060 }, { -158.5, 1140, 158.5, 1180.5 }, { -158.5, 1060, -35, 1140 }, { 35, 1060, 158.5, 1140 },
	{ -35, 1060, 35, 1070 }, { -35, 1130, 35, 1140 }, { 49.5, 1180.5, 150.5, 1232.5 },
}
-- Rooms with tiles instead of boards.
local TILED = {
	{ -96, 1074, -45, 1096 }, { -120, 1034, -96, 1051 }, { -120, 1065, -96, 1082 }, { -132, 1123, -116, 1138 }, { -98, 1123, -82, 1138 },
	{ -132, 1157, -116, 1172 }, { -98, 1157, -82, 1172 }, { 4.5, 1140, 45, 1172 }, { 45, 1034, 100, 1096 }, { 100, 1034, 150, 1096 },
	{ 45, 1104, 84, 1172 }, { 84, 1138, 150, 1172 }, { 121, 1104, 150, 1123 }, { 81, 1180, 100, 1206 }, { 131, 1180, 150, 1206 },
}
-- The map is drawn as seen when leaving the lift, where left is +X.
for _, line in ALONG_Z do
	line[1] = -line[1]
end
for _, line in ALONG_X do
	line[2], line[3] = -line[3], -line[2]
	for _, opening in line[4] or {} do
		opening[1] = -opening[1]
	end
end
for _, list in { SLABS, TILED } do
	for _, r in list do
		r[1], r[3] = -r[3], -r[1]
	end
end
local WIDTH = { door = 4, way = 4.2, low = 3.6, shut = 4 }
local TOP = { door = 7.5, way = 7.6, low = 3.6, shut = 7.5 }

-- Helpers -------------------------------------------------------------------

local COLORS = {
	wall = Color3.fromRGB(94, 90, 72), floor = Color3.fromRGB(70, 58, 46), ceiling = Color3.fromRGB(88, 84, 74),
	tile = Color3.fromRGB(104, 100, 88), wood = Color3.fromRGB(44, 32, 24), rubble = Color3.fromRGB(80, 75, 66),
}

local function group(name: string): Model
	local old = floor:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = floor
	return model
end

local function part(name: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = at
	p.Color = color
	p.Material = material
	p.Parent = parent
	return p
end

local walls, slabs, doors, frames = group("Walls"), group("Slabs"), group("Homes"), group("Frames")
local template = hotel.Floor12.Doors.Room1202

-- One wall. `turn` maps along-the-wall to +X.
local function build(fixed: number, from: number, to: number, openings: { any }?, isAlongX: boolean)
	local function at(middle: number, y: number): CFrame
		return if isAlongX then CFrame.new(middle, Y + y, fixed) else CFrame.new(fixed, Y + y, middle) * CFrame.Angles(0, -math.pi / 2, 0)
	end
	local function piece(a: number, b: number, low: number, high: number)
		if b - a > 0.02 then
			part("Wall", V3(b - a, high - low, 1), at((a + b) / 2, (low + high) / 2), COLORS.wall, Enum.Material.Plaster, walls)
			if low == 0 then
				local skirting = part("Skirting", V3(b - a, 0.55, 1.16), at((a + b) / 2, 0.27), COLORS.wood, Enum.Material.Wood, frames)
				skirting.CanCollide = false
			end
		end
	end
	local list = openings or {}
	table.sort(list, function(a, b)
		return a[1] < b[1]
	end)
	local cursor = from - 0.5
	for _, opening in list do
		local middle, kind = opening[1], opening[2]
		local half, top = WIDTH[kind] / 2, TOP[kind]
		piece(cursor, middle - half, 0, H)
		piece(middle - half, middle + half, top, H)
		cursor = middle + half
		if kind ~= "low" then
			for _, side in { -1, 1 } do
				part("Casing", V3(0.3, top + 0.3, 1.2), at(middle + side * (half + 0.15), (top + 0.3) / 2), COLORS.wood, Enum.Material.Wood, frames)
			end
			part("Casing", V3(half * 2 + 0.6, 0.4, 1.24), at(middle, top + 0.2), COLORS.wood, Enum.Material.Wood, frames)
		else
			-- Without this, someone standing is squeezed down and through.
			local duck = part("Duck", V3(half * 2, top - 2.95, 0.8), at(middle, (top + 2.95) / 2), COLORS.wood, Enum.Material.Wood, frames)
			duck.Transparency = 1
			duck.CastShadow = false
			-- A ragged edge of broken lath.
			for i = 1, 7 do
				local x = middle - half + (i - 0.5) * half * 2 / 7
				local long = 0.25 + 0.35 * math.abs(math.noise(fixed * 0.37, x * 0.9))
				local lath = part("Lath", V3(0.36, long, 0.1), at(x, top - long / 2 + 0.05) * CFrame.new(0, 0, (i % 2 - 0.5) * 0.6), COLORS.wood, Enum.Material.Wood, frames)
				lath.CanCollide = false
			end
		end
		if kind == "door" or kind == "shut" then
			local door = template:Clone()
			door.Name = "Door"
			door:PivotTo(at(middle - half, 0))
			door:SetAttribute("Label", nil)
			if kind == "shut" then
				door.PrimaryPart = door.Leaf
				door:SetAttribute("Kind", "Sealed")
				door:SetAttribute("Sound", "Locked")
				door:SetAttribute("Message", "It won't open")
			end
			door.Parent = doors
		end
	end
	piece(cursor, to + 0.5, 0, H)
end

-- Work ----------------------------------------------------------------------

-- Open the far end of the arrival corridor.
for _, name in { "EndDoor" } do
	local old = floor.Doors:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end
for _, item in floor.Doors:GetChildren() do
	if item:GetAttribute("End") then
		item:Destroy()
	end
end
for _, item in floor.Shell:GetChildren() do
	if item.Name == "Wall" and item.Size.X > 9 and math.abs(item.Position.Z - 1022.5) < 0.2 then
		item:Destroy()
	end
end

for _, line in ALONG_Z do
	build(line[1], line[2], line[3], line[4], false)
end
for _, line in ALONG_X do
	build(line[1], line[2], line[3], line[4], true)
end
for _, s in SLABS do
	local size = V3(s[3] - s[1], 1, s[4] - s[2])
	local middle = V3((s[1] + s[3]) / 2, 0, (s[2] + s[4]) / 2)
	part("Floor", size, CFrame.new(middle + V3(0, Y - 0.5, 0)), COLORS.floor, Enum.Material.WoodPlanks, slabs)
	part("Ceiling", size, CFrame.new(middle + V3(0, Y + H + 0.5, 0)), COLORS.ceiling, Enum.Material.Concrete, slabs)
end
for _, t in TILED do
	part("Tiles", V3(t[3] - t[1] - 1, 0.06, t[4] - t[2] - 1), CFrame.new((t[1] + t[3]) / 2, Y + 0.03, (t[2] + t[4]) / 2), COLORS.tile, Enum.Material.CeramicTiles, slabs)
end

-- The courtyard: earth, tall walls going up into nothing, windows, a dead tree.
local yard = group("Courtyard")
part("Earth", V3(70, 1, 60), CFrame.new(0, Y - 1.5, 1100), Color3.fromRGB(34, 32, 26), Enum.Material.Ground, yard)
for _, side in { { V3(0, 0, 1070), 70, true }, { V3(0, 0, 1130), 70, true }, { V3(-35, 0, 1100), 60, false }, { V3(35, 0, 1100), 60, false } } do
	local middle, long, isAlongX = side[1] :: Vector3, side[2] :: number, side[3] :: boolean
	local base = CFrame.new(middle + V3(0, Y, 0)) * (if isAlongX then CFrame.identity else CFrame.Angles(0, -math.pi / 2, 0))
	part("Sill", V3(long + 1, 4.2, 1), base * CFrame.new(0, 0.1, 0), COLORS.wall, Enum.Material.Plaster, yard)
	part("Lintel", V3(long + 1, 34, 1), base * CFrame.new(0, 24.8, 0), COLORS.wall, Enum.Material.Brick, yard)
	local count = long / 10
	for i = 0, count do
		part("Post", V3(1.4, 5.8, 1.1), base * CFrame.new(-long / 2 + i * 10, 5, 0), COLORS.wood, Enum.Material.Wood, yard)
		if i < count then
			local x = -long / 2 + i * 10 + 5
			local glass = part("Glass", V3(8.6, 5.6, 0.1), base * CFrame.new(x, 5, 0), Color3.fromRGB(70, 78, 70), Enum.Material.Glass, yard)
			glass.Transparency = 0.62
			part("Bar", V3(0.18, 5.6, 0.24), base * CFrame.new(x, 5, 0), COLORS.wood, Enum.Material.Wood, yard)
			part("Bar", V3(8.6, 0.18, 0.24), base * CFrame.new(x, 6, 0), COLORS.wood, Enum.Material.Wood, yard)
		end
	end
end
local random = Random.new(13)
local function branch(from: Vector3, way: Vector3, long: number, thick: number, depth: number)
	local to = from + way * long
	local limb = part("Limb", V3(long + thick * 0.4, thick, thick), CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(58, 54, 48), Enum.Material.Wood, yard)
	limb.Shape = Enum.PartType.Cylinder
	limb.CanCollide = false
	if depth == 0 then
		return
	end
	for _ = 1, if depth > 2 then 3 else 2 do
		local bend = (way + V3(random:NextNumber(-0.9, 0.9), random:NextNumber(-0.15, 0.5), random:NextNumber(-0.9, 0.9))).Unit
		branch(to, bend, long * random:NextNumber(0.62, 0.82), thick * 0.62, depth - 1)
	end
end
branch(V3(1, Y - 1.4, 1101), V3(0.08, 1, 0.04).Unit, 7, 1.7, 4)

local n = #floor:GetDescendants()
return `built, {n} pieces`
