--!strict
-- The rack that takes the batteries, the ceiling lights that come back with
-- them, and the signs to the generator room. Run in Edit mode after
-- Floor13Decay. The models are ServerStorage.Props.BatteryRack (asset
-- 107765209940995): the rack, and one battery.

local CollectionService = game:GetService("CollectionService")
local floor = workspace.Hotel.Floor13
local V3, rad = Vector3.new, math.rad

local function fresh(name: string): Model
	local old = floor:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = floor
	return model
end

local function part(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- The rack --------------------------------------------------------------------

local master = game:GetService("ServerStorage").Props.BatteryRack
-- The importer turns things round.
local function getMesh(name: string): (MeshPart, CFrame)
	local source = master:FindFirstChild(name, true) :: MeshPart
	local mesh = source:Clone()
	mesh.Anchored = true
	mesh.CanCollide, mesh.CanTouch, mesh.CanQuery = false, false, false
	return mesh, CFrame.Angles(0, math.pi, 0) * source.CFrame
end

local assets = game:GetService("ReplicatedStorage").Assets
if assets:FindFirstChild("Battery") then
	assets.Battery:Destroy()
end
local battery, batteryHome = getMesh("Battery")
battery:SetAttribute("Home", batteryHome)
battery.Parent = assets

local rack = fresh("BatteryRack")
rack.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
-- In front of the engine, facing the door of the room.
local AT = CFrame.new(-67.6, 180.06, 1131.9)
local body, home = getMesh("BatteryRack")
body.Name = "Rack"
body.CFrame = AT * home
body.Parent = rack
for index = 1, 4 do
	-- From the left, as seen from the front.
	local x = 1.5375 - (index - 1) * 1.025
	local one = battery:Clone()
	one.Name = `Battery{index}`
	one.CFrame = AT * CFrame.new(x, 2.55, -0.05) * batteryHome
	one.Transparency = 1
	one.Parent = rack
	local lamp = part(rack, `Lamp{index}`, V3(0.24, 0.24, 0.24), AT * CFrame.new(x, 4.42, 0.4), rgb(44, 30, 18), Enum.Material.Glass)
	lamp.Shape = Enum.PartType.Ball
end
local touch = part(rack, "Touch", V3(4.6, 4.9, 1.4), AT * CFrame.new(0, 2.45, 0), rgb(0, 0, 0), Enum.Material.SmoothPlastic)
touch.Transparency = 1
touch.CanCollide = true
touch.CanQuery = true
rack.PrimaryPart = touch
rack:SetAttribute("Kind", "Generator")
rack:SetAttribute("Prompt", "Look at the generator")
rack:SetAttribute("CarryPrompt", "Plug in the battery")
CollectionService:AddTag(rack, "Interactable")

-- The lights ------------------------------------------------------------------

-- Which battery brings it back, x, z, and whether it goes on failing. The last
-- one lights the way to the lift.
local LIGHTS = {
	{ 1, -60, 1120 }, { 1, -77, 1150 }, { 1, -60, 1099, true }, { 1, -95, 1099 }, { 1, -128, 1099, true }, { 1, -39, 1120 },
	{ 2, -39, 1150, true }, { 2, -60, 1176 }, { 2, 0, 1176 }, { 2, 40, 1176, true }, { 2, 80, 1176 }, { 2, 122, 1176 }, { 2, 39, 1150 },
	{ 3, 39, 1120, true }, { 3, 39, 1085 }, { 3, 58, 1099 }, { 3, 95, 1099, true }, { 3, 130, 1099 }, { 3, 152, 1125 }, { 3, 152, 1065, true },
	{ 4, -39, 1085 }, { 4, 0, 1050 }, { 4, 0, 1031, true }, { 4, -45, 1030 }, { 4, -90, 1030, true }, { 4, 45, 1030 }, { 4, 90, 1030 }, { 4, 130, 1030 }, { 4, -152, 1065, true }, { 4, -152, 1125 },
}
local lights = fresh("PowerLights")
local function mark(p: BasePart, stage: number, isFailing: boolean?)
	p:SetAttribute("Stage", stage)
	p:SetAttribute("Failing", isFailing == true)
	CollectionService:AddTag(p, "PowerLight")
end
for _, entry in LIGHTS :: { { any } } do
	local x, z = entry[2], entry[3]
	-- A caged bulb close under the ceiling.
	local plate = part(lights, "Plate", V3(0.12, 0.7, 0.7), CFrame.new(x, 188.94, z) * CFrame.Angles(0, 0, rad(90)), rgb(120, 104, 84), Enum.Material.CorrodedMetal)
	plate.Shape = Enum.PartType.Cylinder
	plate.MaterialVariant = "OldMetal"
	local neck = part(lights, "Neck", V3(0.3, 0.26, 0.26), CFrame.new(x, 188.76, z) * CFrame.Angles(0, 0, rad(90)), rgb(40, 34, 28), Enum.Material.Metal)
	neck.Shape = Enum.PartType.Cylinder
	local bulb = part(lights, "Bulb", V3(0.42, 0.42, 0.42), CFrame.new(x, 188.44, z), rgb(58, 52, 42), Enum.Material.Glass)
	bulb.Shape = Enum.PartType.Ball
	bulb.CastShadow = false
	mark(bulb, entry[1], entry[4])
	for angle = 0, 135, 45 do
		local ring = CFrame.new(x, 188.5, z) * CFrame.Angles(0, rad(angle), 0)
		for _, side in { -1, 1 } do
			part(lights, "Wire", V3(0.03, 0.62, 0.03), ring * CFrame.new(side * 0.3, 0.12, 0) * CFrame.Angles(0, 0, rad(side * 6)), rgb(60, 50, 40), Enum.Material.Metal)
			part(lights, "Wire", V3(0.32, 0.03, 0.03), ring * CFrame.new(side * 0.15, -0.26, 0) * CFrame.Angles(0, 0, rad(side * 24)), rgb(60, 50, 40), Enum.Material.Metal)
		end
	end
end
-- The two dead tubes of the first corridor.
for _, lamp in floor.Lights:GetChildren() do
	if lamp.Name == "Lamp" and not lamp:FindFirstChildOfClass("PointLight") then
		mark(lamp, 4)
	end
end

-- The signs -------------------------------------------------------------------

local signs = fresh("Signs")
local function sign(text: string, size: Vector2, cframe: CFrame)
	local board = part(signs, "Sign", V3(size.X, size.Y, 0.08), cframe, rgb(66, 58, 44), Enum.Material.CorrodedMetal)
	board.MaterialVariant = "OldMetal"
	local face = part(signs, "Face", V3(size.X - 0.16, size.Y - 0.16, 0.03), cframe * CFrame.new(0, 0, -0.05), rgb(104, 95, 74), Enum.Material.SmoothPlastic)
	-- As dirty as everything else.
	for _, stain in { "damp", "mould" } do
		local from = floor.Stains:FindFirstChild(stain)
		local decal = from and from:FindFirstChildOfClass("Decal")
		if decal then
			local copy = decal:Clone()
			copy.Face = Enum.NormalId.Front
			copy.Transparency = 0.25
			copy.Parent = face
		end
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 70
	gui.LightInfluence = 1
	gui.Parent = face
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.SpecialElite
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = rgb(74, 28, 22)
	label.Parent = gui
	local edge = Instance.new("UIPadding")
	edge.PaddingLeft, edge.PaddingRight = UDim.new(0.05, 0), UDim.new(0.05, 0)
	edge.PaddingTop, edge.PaddingBottom = UDim.new(0.14, 0), UDim.new(0.1, 0)
	edge.Parent = label
end
-- Where a wall stands in one direction, and flat against it.
local function onWall(from: Vector3, direction: Vector3): CFrame
	local hit = workspace:Raycast(from, direction * 30)
	assert(hit, "no wall for a sign")
	return CFrame.lookAlong(hit.Position - direction * 0.05, -direction)
end
sign("GENERATOR  →", Vector2.new(4.6, 1), onWall(V3(0, 188.25, 1064), Vector3.zAxis))
sign("←  GENERATOR", Vector2.new(4.2, 0.95), onWall(V3(-38, 186.3, 1066), -Vector3.xAxis))
sign("GENERATOR", Vector2.new(3.4, 0.62), onWall(V3(-60, 188.3, 1100), Vector3.zAxis))
return `{#LIGHTS} lights`
