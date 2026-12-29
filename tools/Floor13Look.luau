--!strict
-- Puts the rotten textures on floor 13. Run in Edit mode after Floor13Shell and
-- Floor13Decay. The pictures are in art/floor13, the grey ones made by grey.py.
-- Before they were grey (overseer's choice, for the Woman in White): wallpaper
-- 105336484401224, boards 117971945894984, ceiling 71793204966044, tiles
-- 86066582842905.

local MaterialService = game:GetService("MaterialService")
local floor = workspace.Hotel.Floor13
local M = Enum.Material

local VARIANTS = {
	RottenWallpaper = { M.Plaster, 110941712941364, nil, 9 },
	RottenBoards = { M.WoodPlanks, 124195035156806, 132135470687269, 8 },
	DampCeiling = { M.Concrete, 102206647301964, 86034298991133, 13 },
	FilthyTiles = { M.CeramicTiles, 93825131109267, 114088493881669, 7 },
}
local ART = { cobweb = 73373407197639, cobweb2 = 78627409931833, mould = 115258227762378, damp = 94395234548807 }

for name, v in VARIANTS do
	local variant = MaterialService:FindFirstChild(name) or Instance.new("MaterialVariant")
	variant.Name = name
	variant.BaseMaterial = v[1]
	variant.ColorMap = `rbxassetid://{v[2]}`
	-- The wallpaper looks wet and oily with one.
	variant.NormalMap = if v[3] then `rbxassetid://{v[3]}` else ""
	-- Without this the walls shine a little, and every light beside one makes a
	-- bright patch like a lamp.
	variant.RoughnessMap = if name == "RottenWallpaper" then "rbxassetid://97345873844519" else ""
	variant.StudsPerTile = v[4]
	variant.MaterialPattern = Enum.MaterialPattern.Regular
	variant.Parent = MaterialService
end

local function dress(part: BasePart, variant: string, color: Color3)
	part.Material = VARIANTS[variant][1]
	part.MaterialVariant = variant
	part.Color = color
end
local PALE = Color3.fromRGB(250, 251, 255)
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
			dress(part, "DampCeiling", Color3.fromRGB(180, 182, 188))
		elseif name == "Skirting" then
			part.Color = Color3.fromRGB(34, 33, 33)
		elseif name == "Panelling" then
			dress(part, "RottenBoards", Color3.fromRGB(136, 136, 138))
		end
	elseif part:IsA("Decal") and part:GetAttribute("Art") then
		part.Texture = `rbxassetid://{ART[part:GetAttribute("Art")]}`
	end
end

return function() end
