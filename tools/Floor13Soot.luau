--!strict
-- Soot around flat 13D, her home, so players know the door from the opening.
-- Run in Edit mode after Floor13Decay. The pictures are drawn by
-- art/floor13/soot.py. Black and brown only: this is smoke, never blood.

local floor = workspace.Hotel.Floor13
local V3 = Vector3.new
local old = floor:FindFirstChild("Soot")
if old then
	old:Destroy()
end
local soot = Instance.new("Model")
soot.Name = "Soot"
soot.Parent = floor

local function picture(name: string, id: number, size: Vector3, cframe: CFrame)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	-- Pictures do not show on every material.
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = 1
	p.Size = size
	p.CFrame = cframe
	local decal = Instance.new("Decal")
	decal.Name = name
	decal.Face = Enum.NormalId.Front
	decal.ColorMapContent = Content.fromAssetId(id)
	decal.Parent = p
	p.Parent = soot
end

local TO_CORRIDOR = -Vector3.xAxis
-- Above the rail, the door and its frame, and the ceiling from wall to wall.
local wall, door, ceiling = V3(3.985, 186, 977), V3(3.8, 183.93, 977), V3(0, 188.985, 977)
picture("Wall", 121644834049214, V3(11, 6, 0.02), CFrame.lookAlong(wall, TO_CORRIDOR))
picture("Door", 88274742108244, V3(4.92, 7.86, 0.02), CFrame.lookAlong(door, TO_CORRIDOR))
picture("Ceiling", 138755131593978, V3(8, 14, 0.02), CFrame.fromMatrix(ceiling, Vector3.xAxis, -Vector3.zAxis, Vector3.yAxis))
-- The strip along the top of the wall: only the top slice of the same picture.
local strip = Instance.new("Part")
strip.Name = "Cornice"
strip.Anchored = true
strip.CanCollide, strip.CanTouch, strip.CanQuery, strip.CastShadow = false, false, false, false
strip.Material = Enum.Material.SmoothPlastic
strip.Transparency = 1
strip.Size = V3(11, 0.32, 0.02)
strip.CFrame = CFrame.lookAlong(V3(3.728, 188.84, 977), TO_CORRIDOR)
local slice = Instance.new("Texture")
slice.Name = "Cornice"
slice.Face = Enum.NormalId.Front
slice.ColorMapContent = Content.fromAssetId(121644834049214)
slice.StudsPerTileU, slice.StudsPerTileV = 11, 6
slice.Parent = strip
strip.Parent = soot

-- Her number is dulled, but can still be read.
for _, plate in floor.Doors:GetChildren() do
	if plate.Name == "Number" and math.abs(plate.Position.Z - 977) < 0.5 then
		plate.Color = Color3.fromRGB(74, 58, 36)
	end
end
return "soot"
