-- Run in the command bar, in Edit. Colours the towels of room 1207: grey and
-- black, with some maroon. The dropped ones are never maroon, because crumpled
-- they would look like flesh. The pictures come from towel_colours.py.
-- Every lit surface in Roblox has a sheen, which turns black towels grey and
-- maroon ones pink in a flashlight's beam. So those are black Neon, which light
-- never touches, under a mostly see-through layer of Fabric called Cloth.
local CLOTH = { Black = 0.64, Maroon = 0.45 } -- how see-through
local PICTURES = {
	["100041009032067"] = { Black = 97316807550071, Grey = 70824935625223, Maroon = 109307494563215 }, -- folded
	["92373734221155"] = { Black = 72984375632422, Grey = 130638698217831, Maroon = 113167802994367 }, -- rolled
	["138578219033321"] = { Black = 81934805356176, Grey = 123606267014551, Maroon = 78773433909891 }, -- long
	["96333002578709"] = { Black = 96943108182723, Grey = 121659789293631, Maroon = 121659789293631 }, -- dropped
}

local random = Random.new(31)
local list = {}
for _, part in workspace.Hotel.Floor12.Rooms.Room1207Inside:GetDescendants() do
	if part:IsA("MeshPart") and part.Name ~= "Cloth" and PICTURES[part.MeshId:match("%d+")] then
		table.insert(list, part)
	end
end
table.sort(list, function(a, b)
	local p, q = a.Position, b.Position
	if p.X ~= q.X then
		return p.X < q.X
	elseif p.Z ~= q.Z then
		return p.Z < q.Z
	end
	return p.Y < q.Y
end)
for _, part in list do
	local pick = random:NextNumber()
	random:NextNumber()
	local kind = part.MeshId:match("%d+")
	local name = if pick < 0.24 then "Maroon" elseif pick < 0.62 then "Black" else "Grey"
	if name == "Maroon" and kind == "96333002578709" then
		name = "Grey"
	end
	part:ClearAllChildren()
	local picture = `rbxassetid://{PICTURES[kind][name]}`
	if name == "Grey" then
		part.Material = Enum.Material.Fabric
		part.TextureID = picture
	else
		local cloth = part:Clone()
		cloth.Name = "Cloth"
		cloth.Material = Enum.Material.Fabric
		cloth.TextureID = picture
		cloth.Transparency = CLOTH[name]
		cloth.Size = part.Size * 1.003
		cloth.CanCollide, cloth.CanQuery, cloth.CanTouch = false, false, false
		cloth.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = Color3.new(0, 0, 0)
		part.TextureID = ""
		cloth.Parent = part
	end
end
return #list
