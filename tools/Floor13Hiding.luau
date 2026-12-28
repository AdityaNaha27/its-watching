--!strict
-- The wardrobes and crates on floor 13 that players can hide in. Run in Edit
-- mode after Floor13Decay. All of them are the same worn green, with gaps, so
-- that players know them at a glance.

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

local GREEN, DARKGREEN, IRON = Color3.fromRGB(66, 84, 66), Color3.fromRGB(44, 56, 45), Color3.fromRGB(60, 52, 40)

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
	p.CanCollide = false
	p.Parent = parent
	return p
end

type Shape = { w: number, h: number, d: number, eye: number, eyeZ: number, root: number, stance: string }
local WARDROBE: Shape = { w = 3.6, h = 7.4, d = 2.6, eye = 4.5, eyeZ = -0.42, root = 3.02, stance = "Stand" }
local CRATE: Shape = { w = 3.9, h = 4.5, d = 3.4, eye = 3, eyeZ = -0.84, root = 1.68, stance = "Crouch" }

local count = 0
local function build(base: CFrame, s: Shape)
	count += 1
	local m = Instance.new("Model")
	m.Name = `HidingSpot{count}`
	local w, h, d = s.w, s.h, s.d
	-- What everyone bumps into. The rest is only there to be seen.
	local fill = part(m, "Fill", V3(w, h, d), base * CFrame.new(0, h / 2, 0), GREEN, M.Wood)
	fill.Transparency = 1
	fill.CanCollide = true
	fill.CastShadow = false
	m.PrimaryPart = fill
	part(m, "Back", V3(w, h, 0.15), base * CFrame.new(0, h / 2, d / 2 - 0.08), DARKGREEN, M.WoodPlanks)
	part(m, "Floor", V3(w, 0.15, d - 0.1), base * CFrame.new(0, 0.08, 0), DARKGREEN, M.WoodPlanks)
	part(m, "Roof", V3(w, 0.15, d - 0.1), base * CFrame.new(0, h - 0.08, 0), DARKGREEN, M.WoodPlanks)
	for _, side in { -1, 1 } do
		part(m, "Side", V3(0.15, h, d - 0.1), base * CFrame.new(side * (w / 2 - 0.08), h / 2, 0), GREEN, M.WoodPlanks)
	end

	local door = Instance.new("Model")
	door.Name = "Door"
	door.Parent = m
	local front = base * CFrame.new(0, 0, -d / 2 + 0.06)
	local main: Part
	if s.stance == "Stand" then
		-- Boards with upright slits between them, closed off below and above.
		main = part(door, "Low", V3(w - 0.2, 2.9, 0.12), front * CFrame.new(0, 1.6, 0), GREEN, M.WoodPlanks)
		part(door, "High", V3(w - 0.2, 1.3, 0.12), front * CFrame.new(0, 6.6, 0), GREEN, M.WoodPlanks)
		local boards, gap = 8, 0.19
		local wide = (w - 0.2 - gap * (boards - 1)) / boards
		for i = 1, boards do
			part(door, "Board", V3(wide, 3, 0.07), front * CFrame.new(-(w - 0.2) / 2 + wide / 2 + (i - 1) * (wide + gap), 4.5, 0), GREEN, M.Wood)
		end
		part(m, "Crown", V3(w + 0.3, 0.3, d + 0.2), base * CFrame.new(0, h + 0.1, 0), DARKGREEN, M.Wood)
		for _, side in { -1, 1 } do
			part(m, "Foot", V3(0.4, 0.3, d), base * CFrame.new(side * (w / 2 - 0.2), 0.15, 0), DARKGREEN, M.Wood)
		end
		part(door, "Handle", V3(0.14, 0.7, 0.16), front * CFrame.new(w / 2 - 0.45, 2.6, -0.13), IRON, M.Metal)
	else
		-- Planks with gaps lying between them.
		main = part(door, "Low", V3(w - 0.2, 1.7, 0.12), front * CFrame.new(0, 1, 0), GREEN, M.WoodPlanks)
		-- One gap is level with their eyes.
		for i = 0, 4 do
			part(door, "Board", V3(w - 0.2, 0.33, 0.07), front * CFrame.new(0, 2.22 + i * 0.52, 0), GREEN, M.Wood)
		end
		for _, side in { -1, 1 } do
			part(door, "Batten", V3(0.3, h - 0.3, 0.1), front * CFrame.new(side * (w / 2 - 0.35), h / 2, -0.1), DARKGREEN, M.Wood)
			for _, y in { 0.2, h - 0.2 } do
				part(m, "Rim", V3(0.12, 0.3, d + 0.05), base * CFrame.new(side * (w / 2 + 0.03), y, 0), DARKGREEN, M.Wood)
			end
		end
	end
	door.PrimaryPart = main
	-- It turns on its left edge.
	main.PivotOffset = main.CFrame:ToObjectSpace(front * CFrame.new(-(w - 0.2) / 2, 0, 0))

	m:SetAttribute("Kind", "Hide")
	m:SetAttribute("Prompt", "Hide inside")
	m:SetAttribute("Stance", s.stance)
	m:SetAttribute("Inside", base * CFrame.new(0, s.root, 0.2))
	m:SetAttribute("Outside", base * CFrame.new(0, 3.1, -d / 2 - 1.6))
	m:SetAttribute("Eye", base * CFrame.new(0, s.eye, s.eyeZ))
	CollectionService:AddTag(m, "Interactable")
	CollectionService:AddTag(m, "HidingSpot")
	m.Parent = folder
end

-- Corridors. She must still get past, so they stand against the side that has
-- no doors.
build(at(-156.2, 1124, 270), WARDROBE)
build(at(-82, 1102.2, 0), WARDROBE)
build(at(-60, 1178.2, 0), WARDROBE)
build(at(95, 1177.8, 0), CRATE)
build(at(156.2, 1130, 90), WARDROBE)
build(at(155.8, 1062, 90), CRATE)
build(at(90, 1027.8, 180), WARDROBE)
build(at(88, 1102.2, 0), WARDROBE)
build(at(-24, 1138.2, 0), WARDROBE)
-- Rooms.
build(at(-46.8, 1052, 90), WARDROBE)
build(at(-136, 1063.2, 0), WARDROBE)
build(at(47.2, 1060, 270), CRATE)
build(at(46.8, 1160, 270), WARDROBE)
build(at(51.8, 1186, 270), WARDROBE)
build(at(-47.2, 1160, 90), CRATE)
folder.Parent = floor

return function()
	return count
end
