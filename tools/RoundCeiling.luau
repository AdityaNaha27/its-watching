-- Reception's ceiling and chandelier, in place of plain beams and sticks. The
-- models are made by art/props/ceiling.py and chandelier.py. Run once in Edit
-- mode, with the numbers of the five assets.
return function(assets: { number })
	local InsertService = game:GetService("InsertService")
	local Props = game:GetService("ServerStorage").Props
	local Ground = workspace.Hotel.GroundFloor
	local TURN = CFrame.Angles(0, math.pi, 0) -- the importer turns models round
	local V3 = Vector3.new

	for _, id in assets do
		local loaded = InsertService:LoadAsset(id)
		for _, part in loaded:GetDescendants() do
			if part:IsA("MeshPart") then
				local old = Props:FindFirstChild(part.Name)
				if old then
					old:Destroy()
				end
				part:SetAttribute("Home", part.CFrame)
				part:SetAttribute("Asset", id)
				part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
				part.Parent = Props
			end
		end
		loaded:Destroy()
	end

	local function put(name: string, at: Vector3, parent: Instance): MeshPart
		local master = Props[name]
		local part = master:Clone()
		part.CFrame = CFrame.new(at) * CFrame.new((TURN * master:GetAttribute("Home")).Position) * TURN
		part:SetAttribute("Home", nil)
		part:SetAttribute("Asset", nil)
		part.Parent = parent
		return part
	end
	local function strip(part: MeshPart, material: Enum.Material, color: Color3)
		part:ClearAllChildren()
		part.TextureID = ""
		part.Material, part.Color = material, color
	end

	-- The plain ones go. None of them was solid.
	for _, part in Ground.Dressing:GetChildren() do
		if part:IsA("BasePart") and part.Position.Y > 15 and (part.Name == "Beam" or part.Name == "Cornice") then
			part:Destroy()
		end
	end
	local old = Ground:FindFirstChild("RealCeiling")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "RealCeiling"
	folder.Parent = Ground

	-- Darker than their pictures, to match the old panelling below.
	local function tint(name: string, color: Color3)
		local skin = Props[name]:FindFirstChildOfClass("SurfaceAppearance")
		if skin then
			skin.Color = color
		end
	end
	tint("CeilingRose", Color3.fromRGB(128, 116, 98))
	for _, name in { "CeilingCoffers", "CeilingBeams", "ColumnCapital" } do
		tint(name, Color3.fromRGB(150, 138, 128))
	end

	local middle = V3(2, 16, 986.5)
	put("CeilingCoffers", middle, folder)
	put("CeilingBeams", middle, folder)
	strip(put("CeilingBeads", middle, folder), Enum.Material.Plaster, Color3.fromRGB(74, 62, 50))
	for _, column in Ground.Furniture.Columns:GetChildren() do
		if column.Name == "Cap" then
			column:Destroy()
		elseif column.Name == "Column" then
			put("ColumnCapital", V3(column.Position.X, 16, column.Position.Z), folder)
		end
	end

	local hook = V3(0, 16, 986)
	local rose = put("CeilingRose", hook, folder)
	rose.CastShadow = false

	local chandelier = Ground.Furniture.Chandelier
	local light = chandelier:FindFirstChildWhichIsA("PointLight", true):Clone()
	chandelier:ClearAllChildren()
	for _, name in { "ChandelierBody", "ChandelierWax", "ChandelierGlass" } do
		local part = put(name, hook, chandelier)
		part.CastShadow = false
		if name == "ChandelierGlass" then
			strip(part, Enum.Material.Glass, Color3.fromRGB(150, 138, 116))
			part.Transparency = 0.55
			part.Reflectance = 0.05
		end
	end
	-- As before, only three of its eight bulbs still work.
	for index = 0, 7 do
		local angle = 2 * math.pi * (index + 0.5) / 8
		local bulb = put("ChandelierFlame", hook + V3(2.45 * math.cos(angle), -3.96, 2.45 * math.sin(angle)), chandelier)
		bulb.Name = "Candle"
		bulb.CastShadow = false
		local isLit = index == 1 or index == 4 or index == 6
		strip(bulb, if isLit then Enum.Material.Neon else Enum.Material.SmoothPlastic, if isLit then Color3.fromRGB(226, 176, 108) else Color3.fromRGB(120, 104, 80))
		if isLit then
			light:Clone().Parent = bulb
		end
	end
	return #chandelier:GetChildren()
end
