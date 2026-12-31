-- A real looking call button at every lift, over the plain one, which stays
-- unseen and is still what a player points at. The model is made by
-- art/props/callbutton.py. Run once in Edit mode, with the asset's number.
return function(assetId: number): number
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
			part.CastShadow = false
			if part.Name ~= "CallPlate" then
				part:ClearAllChildren()
				part.TextureID = ""
			end
			if part.Name == "CallLamp" then
				part.Material = Enum.Material.Neon
				part.Color = Color3.fromRGB(190, 48, 20)
				part.Size = Vector3.new(0.15, 0.15, 0.024) -- a bulb, smaller than its glass
			elseif part.Name == "CallGlass" then
				part.Material = Enum.Material.SmoothPlastic
				part.Color = Color3.fromRGB(130, 16, 9)
				part.Transparency = 0.22
				part.Reflectance = 0.04
			end
			part.Parent = Props
		end
	end
	loaded:Destroy()

	local count = 0
	for _, button in workspace:GetDescendants() do
		if button.Name ~= "CallButton" or not button:IsA("Model") then
			continue
		end
		for _, name in { "CallPlate", "CallLamp", "CallGlass", "CallGlow" } do
			local old = button:FindFirstChild(name)
			if old then
				old:Destroy()
			end
		end
		local plate = button:FindFirstChild("Plate") :: BasePart
		-- The wall is right behind the old plate, which faces the corridor.
		local at = plate.Position - Vector3.zAxis * plate.Size.Z / 2
		local base = CFrame.lookAt(at, at + Vector3.zAxis)
		for _, name in { "CallPlate", "CallLamp", "CallGlass" } do
			local master = Props[name]
			local part = master:Clone()
			part.CFrame = base * CFrame.new((TURN * master:GetAttribute("Home")).Position) * TURN
			part:SetAttribute("Home", nil)
			part:SetAttribute("Asset", nil)
			part.Parent = button
			if name == "CallLamp" then
				local glow = Instance.new("PointLight")
				glow.Name = "CallGlow"
				glow.Color = Color3.fromRGB(255, 92, 52)
				glow.Range = 2.5
				glow.Brightness = 0.55
				glow.Shadows = false
				glow.Parent = part
			end
		end
		for _, name in { "Plate", "Button" } do
			local old = button:FindFirstChild(name) :: BasePart
			old.Transparency = 1
			old.CastShadow = false
			old:SetAttribute("Solid", true)
		end
		count += 1
	end
	return count
end
