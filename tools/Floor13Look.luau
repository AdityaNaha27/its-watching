--!strict
-- Puts the rotten textures on floor 13. Run in Edit mode after Floor13Shell and
-- Floor13Decay. The pictures are in art/floor13.

local MaterialService = game:GetService("MaterialService")
local floor = workspace.Hotel.Floor13
local M = Enum.Material

local VARIANTS = {
	RottenWallpaper = { M.Plaster, 105336484401224, nil, 9 },
	RottenBoards = { M.WoodPlanks, 117971945894984, 132135470687269, 8 },
	DampCeiling = { M.Concrete, 71793204966044, 86034298991133, 13 },
	FilthyTiles = { M.CeramicTiles, 86066582842905, 114088493881669, 7 },
}
local ART = { cobweb = 73373407197639, cobweb2 = 78627409931833, mould = 115258227762378, damp = 94395234548807 }

for name, v in VARIANTS do
	local variant = MaterialService:FindFirstChild(name) or Instance.new("MaterialVariant")
	variant.Name = name
	variant.BaseMaterial = v[1]
	variant.ColorMap = `rbxassetid://{v[2]}`
	-- The wallpaper looks wet and oily with one.
	variant.NormalMap = if v[3] then `rbxassetid://{v[3]}` else ""
	variant.StudsPerTile = v[4]
	variant.MaterialPattern = Enum.MaterialPattern.Regular
	variant.Parent = MaterialService
end

local function dress(part: BasePart, variant: string, color: Color3)
	part.Material = VARIANTS[variant][1]
	part.MaterialVariant = variant
	part.Color = color
end
local PALE = Color3.fromRGB(255, 250, 236)
for _, part in floor:GetDescendants() do
	if part:IsA("BasePart") then
		local name = part.Name
		if name == "Wall" or name == "Sill" and part.Material == M.Plaster then
			dress(part, "RottenWallpaper", PALE)
		elseif name == "Floor" then
			dress(part, "RottenBoards", PALE)
		elseif name == "Ceiling" then
			dress(part, "DampCeiling", PALE)
		elseif name == "Tiles" then
			dress(part, "FilthyTiles", PALE)
		elseif name == "Slab" or name == "Plaster" or name == "Rubble" then
			dress(part, "DampCeiling", Color3.fromRGB(190, 182, 166))
		elseif name == "Panelling" then
			dress(part, "RottenBoards", Color3.fromRGB(150, 134, 116))
		end
	elseif part:IsA("Decal") and part:GetAttribute("Art") then
		part.Texture = `rbxassetid://{ART[part:GetAttribute("Art")]}`
	end
end

return function() end
