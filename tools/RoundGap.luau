-- The staff room's hole in the wall, its rubble, the magazine at reception, and
-- papers that sank into the thicker table tops. The models are made by
-- art/props/wallhole.py. Run once in Edit mode, with the asset's number.
return function(assetId: number)
	local G = workspace.Hotel.GroundFloor
	local Props = game:GetService("ServerStorage").Props
	local TURN = CFrame.Angles(0, math.pi, 0) -- the importer turns models round
	local loaded = game:GetService("InsertService"):LoadAsset(assetId)
	for _, part in loaded:GetDescendants() do
		if part:IsA("MeshPart") then
			local old = Props:FindFirstChild(part.Name)
			if old then
				old:Destroy()
			end
			part:SetAttribute("Home", part.CFrame)
			part:SetAttribute("Asset", assetId)
			part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
			part.Parent = Props
		end
	end
	loaded:Destroy()
	local function put(name: string, base: CFrame, parent: Instance, scale: number?): MeshPart
		local master = Props[name]
		local part = master:Clone()
		local s = scale or 1
		part.Size = master.Size * s
		part.CFrame = base * CFrame.new((TURN * master:GetAttribute("Home")).Position * s) * TURN
		part:SetAttribute("Home", nil)
		part:SetAttribute("Asset", nil)
		part.Parent = parent
		return part
	end

	-- The wall: the plain pieces step back, and what they leave stays solid.
	local X, Z, SIDE, TOP = 34.5, 936, 2.75, 4.75
	local gap = G.Furniture.LowGap
	gap:ClearAllChildren()
	local function solid(z1: number, z2: number, y1: number, y2: number)
		local part = Instance.new("Part")
		part.Name = "Solid"
		part.Anchored = true
		part.Transparency = 1
		part.CastShadow = false
		part.Material = Enum.Material.Plaster
		part.Size = Vector3.new(1, y2 - y1, z2 - z1)
		part.Position = Vector3.new(X, (y1 + y2) / 2, (z1 + z2) / 2)
		part:SetAttribute("Solid", true)
		part.Parent = gap
	end
	for _, wall in G.StaffRoom:GetChildren() do
		if wall.Name == "Wall" and wall:IsA("BasePart") and math.abs(wall.Position.X - X) < 0.1 and wall.Size.X < 1.1 then
			local z1, z2 = wall.Position.Z - wall.Size.Z / 2, wall.Position.Z + wall.Size.Z / 2
			if math.abs(z1 - (Z - 2)) < 0.05 and math.abs(z2 - (Z + 2)) < 0.05 then
				wall.Size = Vector3.new(1, 10 - TOP, SIDE * 2)
				wall.Position = Vector3.new(X, (10 + TOP) / 2, Z)
			elseif math.abs(z2 - (Z - 2)) < 0.05 then
				wall.Size = Vector3.new(1, wall.Size.Y, Z - SIDE - z1)
				wall.Position = Vector3.new(X, wall.Position.Y, (z1 + Z - SIDE) / 2)
			elseif math.abs(z1 - (Z + 2)) < 0.05 then
				wall.Size = Vector3.new(1, wall.Size.Y, z2 - Z - SIDE)
				wall.Position = Vector3.new(X, wall.Position.Y, (z2 + Z + SIDE) / 2)
			end
		end
	end
	solid(Z - SIDE, Z - 2, 0, TOP)
	solid(Z + 2, Z + SIDE, 0, TOP)
	solid(Z - 2, Z + 2, 3.9, TOP)
	put("WallHole", CFrame.new(X, 0, Z), gap)
	-- Against the wall, beside the way through.
	local function heap(x: number, z: number, scale: number)
		local toWall = if x < X then Vector3.xAxis else -Vector3.xAxis
		local at = Vector3.new(x, 0, z)
		put("Rubble", CFrame.lookAt(at, at - toWall), gap, scale)
	end
	heap(33.5, 933.55, 0.8)
	heap(33.55, 938.6, 0.7)
	heap(35.5, 938.7, 0.8)
	heap(35.45, 933.7, 0.6)

	-- How high something drawn is at a place, by its real shape.
	local function getTop(mesh: MeshPart, x: number, z: number): number
		local copy = mesh:Clone()
		copy:ClearAllChildren()
		copy.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition
		copy.CanQuery = true
		copy.Parent = workspace
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { copy }
		local top = -math.huge
		for dx = -2, 2 do
			for dz = -2, 2 do
				local hit = workspace:Raycast(Vector3.new(x + dx * 0.22, mesh.Position.Y + 3, z + dz * 0.3), Vector3.new(0, -6, 0), params)
				top = math.max(top, hit and hit.Position.Y or top)
			end
		end
		copy:Destroy()
		return top
	end
	local seating = G.Furniture.Seating
	local old = seating:FindFirstChild("Magazine")
	if old then
		old:Destroy()
	end
	local top = getTop(seating.TableTopL, -5, 986.4)
	put("Magazine", CFrame.new(-5, top + 0.002, 986.4) * CFrame.Angles(0, math.rad(17), 0), seating)

	for path, up in { [G.StaffRoom.PaperHousekeeping] = 0.03, [G.Reception.PaperComplaint] = 0.012, [G.ElectricalRoom.PaperNewspaper] = 0.008, [workspace.Hotel.Office.PaperGuardLog] = 0.014 } do
		path:PivotTo(path:GetPivot() + Vector3.new(0, up, 0))
	end
	return `table top {top}`
end
