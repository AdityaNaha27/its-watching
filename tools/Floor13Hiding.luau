--!strict
-- The wardrobes and crates on floor 13 that players can hide in. Run in Edit
-- mode after Floor13Decay. Players know them by their shape: slits in the
-- wardrobes, iron straps and a propped-up lid on the crates.

local Y = 180
local floor = workspace.Hotel.Floor13
local CollectionService = game:GetService("CollectionService")
local V3, rad = Vector3.new, math.rad
local M = Enum.Material

local old = floor:FindFirstChild("HidingSpots")
if old then
	old:Destroy()
end
local folder = Instance.new("Model")
folder.Name = "HidingSpots"

-- These only tint the picture of old wood, which is brown already.
local BROWN, DARKBROWN = Color3.fromRGB(236, 214, 190), Color3.fromRGB(128, 112, 98)
local GREY, RUST = Color3.fromRGB(104, 96, 82), Color3.fromRGB(52, 40, 32)

local variant = game:GetService("MaterialService"):FindFirstChild("OldWood") or Instance.new("MaterialVariant")
variant.Name = "OldWood"
variant.BaseMaterial = M.Wood
variant.ColorMap = "rbxassetid://87669918340109"
variant.NormalMap = "rbxassetid://107135003348831"
variant.StudsPerTile = 3.6
variant.MaterialPattern = Enum.MaterialPattern.Regular
variant.Parent = game:GetService("MaterialService")
local COBWEBS = { 73373407197639, 78627409931833 }
local random = Random.new(1907)

-- As in Floor13Decay: map x, height, map z, and turned by `yaw`.
local function at(x: number, z: number, yaw: number): CFrame
	return CFrame.new(-x, Y, z) * CFrame.Angles(0, rad(-yaw), 0)
end
local function part(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cframe, color, material
	if material == M.Wood then
		p.MaterialVariant = "OldWood"
	end
	p.CanCollide = false
	p.Parent = parent
	return p
end
-- One old board, a little crooked, with the grain along it. No two are alike.
local function board(parent: Instance, wide: number, long: number, thick: number, cframe: CFrame, tilt: number): Part
	local color = BROWN:Lerp(DARKBROWN, random:NextNumber(0, 0.8))
	local turned = CFrame.Angles(0, random:NextInteger(0, 1) * math.pi, random:NextInteger(0, 1) * math.pi)
	return part(parent, "Board", V3(wide, long, thick), cframe * CFrame.Angles(0, 0, rad(random:NextNumber(-tilt, tilt))) * turned, color, M.Wood)
end
-- Turns a board to lie down.
local FLAT = CFrame.Angles(0, 0, math.pi / 2)
local function strap(parent: Instance, size: Vector3, cframe: CFrame)
	part(parent, "Strap", size, cframe, RUST, M.CorrodedMetal)
end
local function cobweb(parent: Instance, size: number, cframe: CFrame)
	local p = part(parent, "Cobweb", V3(size, size, 0.02), cframe, BROWN, M.SmoothPlastic)
	p.Transparency = 1
	p.CanQuery = false
	p.CastShadow = false
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Front
	decal.Texture = `rbxassetid://{COBWEBS[random:NextInteger(1, 2)]}`
	decal.Transparency = 0.15
	decal.Parent = p
end

local count = 0
local function start(base: CFrame, w: number, h: number, d: number): (Model, Model)
	count += 1
	local m = Instance.new("Model")
	m.Name = `HidingSpot{count}`
	-- What everyone bumps into. The rest is only there to be seen.
	local fill = part(m, "Fill", V3(w, h, d), base * CFrame.new(0, h / 2, 0), BROWN, M.Wood)
	fill.Transparency = 1
	fill.CanCollide = true
	fill.CastShadow = false
	m.PrimaryPart = fill
	local door = Instance.new("Model")
	door.Name = "Door"
	door.Parent = m
	return m, door
end
local function finish(m: Model, stance: string, places: { [string]: any })
	m:SetAttribute("Kind", "Hide")
	m:SetAttribute("Prompt", "Hide inside")
	m:SetAttribute("Stance", stance)
	for name, value in places do
		m:SetAttribute(name, value)
	end
	CollectionService:AddTag(m, "Interactable")
	CollectionService:AddTag(m, "HidingSpot")
	m.Parent = folder
end

-- Upright slits at eye level on three sides, solid boards below and above.
local function wardrobe(base: CFrame)
	local w, h, d = 3.6, 7.4, 2.6
	local m, door = start(base, w, h, d)
	part(m, "Back", V3(w, h, 0.15), base * CFrame.new(0, h / 2, d / 2 - 0.08), DARKBROWN, M.Wood)
	part(m, "Floor", V3(w, 0.15, d - 0.1), base * CFrame.new(0, 0.08, 0), DARKBROWN, M.Wood)
	part(m, "Roof", V3(w, 0.15, d - 0.1), base * CFrame.new(0, h - 0.08, 0), DARKBROWN, M.Wood)
	for _, side in { -1, 1 } do
		-- The sides have slits as well, to see along the corridor.
		local wall = base * CFrame.new(side * (w / 2 - 0.06), 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
		for _, s in { { 0, 3.05 }, { 6, h } } do
			local middle, tall = (s[1] + s[2]) / 2, s[2] - s[1]
			part(m, "Lining", V3(d - 0.15, tall, 0.05), base * CFrame.new(side * (w / 2 - 0.14), middle, 0) * CFrame.Angles(0, math.pi / 2, 0), DARKBROWN, M.Wood)
			for i = 0, 3 do
				board(m, d / 4 - 0.03, tall, 0.1, wall * CFrame.new(-d / 2 + (i + 0.5) * d / 4, middle, 0), 0)
			end
		end
		local each = (d - 0.19 * 5) / 6
		for i = 0, 5 do
			board(m, each, 3, 0.07, wall * CFrame.new(-d / 2 + each / 2 + i * (each + 0.19), 4.52, 0), 0.6)
		end
		part(m, "Foot", V3(0.5, 0.3, d + 0.1), base * CFrame.new(side * (w / 2 - 0.2), 0.15, 0), DARKBROWN, M.Wood)
	end
	part(m, "Crown", V3(w + 0.35, 0.3, d + 0.25), base * CFrame.new(0, h + 0.1, 0) * CFrame.Angles(0, 0, rad(random:NextNumber(-1, 1))), DARKBROWN, M.Wood)
	part(m, "Dust", V3(w + 0.2, 0.04, d + 0.1), base * CFrame.new(0, h + 0.27, 0), GREY, M.Sand).Transparency = 0.45

	local front = base * CFrame.new(0, 0, -d / 2 + 0.06)
	local wide = w - 0.2
	local main = part(door, "Rail", V3(0.3, wide, 0.14), front * CFrame.new(0, 2.95, 0) * FLAT, DARKBROWN, M.Wood)
	part(door, "Rail", V3(0.3, wide, 0.14), front * CFrame.new(0, 6.1, 0) * FLAT, DARKBROWN, M.Wood)
	-- Behind the boards, so that no light gets through there.
	part(door, "Lining", V3(wide, 2.8, 0.05), front * CFrame.new(0, 1.55, 0.05), DARKBROWN, M.Wood)
	part(door, "Lining", V3(wide, 1.15, 0.05), front * CFrame.new(0, 6.7, 0.05), DARKBROWN, M.Wood)
	for i = 0, 4 do
		local x = -wide / 2 + (i + 0.5) * wide / 5
		board(door, wide / 5 - 0.03, 2.75, 0.08, front * CFrame.new(x, 1.53, -0.02), 0.5)
		board(door, wide / 5 - 0.03, 1.1, 0.08, front * CFrame.new(x, 6.72, -0.02), 0.8)
	end
	local boards, gap = 8, 0.19
	local each = (wide - gap * (boards - 1)) / boards
	for i = 1, boards do
		board(door, each, 3, 0.07, front * CFrame.new(-wide / 2 + each / 2 + (i - 1) * (each + gap), 4.5, 0), 0.7)
	end
	for _, y in { 1, 6.6 } do
		strap(door, V3(0.9, 0.2, 0.05), front * CFrame.new(-wide / 2 + 0.45, y, -0.09))
	end
	part(door, "Handle", V3(0.14, 0.7, 0.16), front * CFrame.new(wide / 2 - 0.35, 2.3, -0.13), RUST, M.CorrodedMetal)
	door.PrimaryPart = main
	-- It turns on its left edge.
	main.PivotOffset = main.CFrame:ToObjectSpace(front * CFrame.new(-wide / 2, 0, 0))
	cobweb(m, 1.5, base * CFrame.new(w / 2 + 0.75, h - 0.8, 0.4) * CFrame.Angles(0, 0, 0))
	finish(m, "Stand", {
		Swing = V3(0, 100, 0),
		Inside = base * CFrame.new(0, 3.02, 0.2),
		Outside = base * CFrame.new(0, 3.1, -d / 2 - 1.6),
		Eye = base * CFrame.new(0, 4.5, -0.42),
		Lean = V3(0.95, 0, 0.42),
	})
end

-- Solid sides, and a lid that no longer closes: the gap under it is for eyes.
local function crate(base: CFrame)
	local w, d = 3.9, 3.4
	local rim, gap = 2.82, 0.34
	local top = rim + gap
	local m, door = start(base, w, top + 0.2, d)
	part(m, "Floor", V3(w - 0.1, 0.15, d - 0.1), base * CFrame.new(0, 0.08, 0), DARKBROWN, M.Wood)
	local rows = 4
	local tall = rim / rows
	for _, s in { -1, 1 } do
		-- Linings, so that nothing shows between the boards.
		part(m, "Lining", V3(0.06, rim - 0.05, d - 0.2), base * CFrame.new(s * (w / 2 - 0.16), rim / 2, 0), DARKBROWN, M.Wood)
		part(m, "Lining", V3(w - 0.2, rim - 0.05, 0.06), base * CFrame.new(0, rim / 2, s * (d / 2 - 0.16)), DARKBROWN, M.Wood)
		for i = 0, rows - 1 do
			local y = (i + 0.5) * tall
			board(m, tall - 0.04, w - 0.04, 0.12, base * CFrame.new(0, y, s * (d / 2 - 0.06)) * FLAT, 0.5)
			board(m, tall - 0.04, d - 0.04, 0.12, base * CFrame.new(s * (w / 2 - 0.06), y, 0) * CFrame.Angles(0, math.pi / 2, 0) * FLAT, 0.5)
		end
		for _, z in { -1, 1 } do
			-- Thin iron pins hold the lid up, so that they hide next to nothing.
			part(m, "Post", V3(0.3, rim, 0.3), base * CFrame.new(s * (w / 2 - 0.1), rim / 2, z * (d / 2 - 0.1)), DARKBROWN, M.Wood)
			strap(m, V3(0.05, gap + 0.06, 0.05), base * CFrame.new(s * (w / 2 - 0.06), rim + gap / 2, z * (d / 2 - 0.06)))
			strap(m, V3(0.36, 0.35, 0.36), base * CFrame.new(s * (w / 2 - 0.1), 0.3, z * (d / 2 - 0.1)))
		end
		for _, x in { -1, 1 } do
			strap(m, V3(0.22, rim, 0.04), base * CFrame.new(x * w * 0.24, rim / 2, s * (d / 2 + 0.01)))
		end
	end
	local lid = base * CFrame.new(0, top + 0.08, 0)
	local main = part(door, "Lining", V3(w + 0.05, 0.05, d + 0.05), lid * CFrame.new(0, -0.04, 0), DARKBROWN, M.Wood)
	for i = 0, 4 do
		local z = -d / 2 + (i + 0.5) * d / 5
		-- The front one has split and lost its end.
		local short = if i == 1 then 0.5 else 0
		board(door, d / 5 - 0.03, w + 0.2 - short, 0.12, lid * CFrame.new(short / 2, 0.03, z) * CFrame.Angles(math.pi / 2, 0, 0) * FLAT, 0.7)
	end
	for _, x in { -1, 1 } do
		strap(door, V3(0.22, 0.05, d + 0.1), lid * CFrame.new(x * w * 0.24, 0.12, 0))
	end
	part(door, "Dust", V3(w * 0.8, 0.02, d * 0.7), lid * CFrame.new(0.1, 0.1, 0.2) * CFrame.Angles(0, 0.06, 0), GREY, M.Sand).Transparency = 0.45
	door.PrimaryPart = main
	-- It turns on its back edge.
	main.PivotOffset = main.CFrame:ToObjectSpace(lid * CFrame.new(0, 0, d / 2))
	cobweb(m, 1.3, base * CFrame.new(w / 2 + 0.6, rim - 0.6, d / 2 - 0.3))
	finish(m, "Crouch", {
		Swing = V3(78, 0, 0),
		-- Lower than they really crouch, or their heads would come through.
		Inside = base * CFrame.new(0, 1.02, 0.35),
		Over = base * CFrame.new(0, 5.6, -0.6),
		Outside = base * CFrame.new(0, 3.1, -d / 2 - 1.6),
		Eye = base * CFrame.new(0, rim + gap / 2, -0.75),
		Lean = V3(1.05, 0, 0.5),
	})
end

-- Corridors. She must still get past, so they stand against the side that has
-- no doors.
wardrobe(at(-156.2, 1124, 270))
wardrobe(at(-82, 1102.2, 0))
wardrobe(at(-60, 1178.2, 0))
crate(at(95, 1177.8, 0))
wardrobe(at(156.2, 1130, 90))
crate(at(155.8, 1062, 90))
wardrobe(at(90, 1027.8, 180))
wardrobe(at(88, 1102.2, 0))
wardrobe(at(-24, 1138.2, 0))
-- Rooms.
wardrobe(at(-46.8, 1052, 90))
wardrobe(at(-136, 1063.2, 0))
crate(at(47.2, 1060, 270))
wardrobe(at(46.8, 1160, 270))
wardrobe(at(51.8, 1186, 270))
crate(at(-47.2, 1160, 90))
folder.Parent = floor

return function()
	return count
end
