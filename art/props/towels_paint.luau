-- Run once in the command bar, in Edit. Colours the towels of room 1207:
-- mostly grey and black, with some maroon. The dropped ones are never maroon,
-- because wet and crumpled they would look like flesh. Everything in Roblox
-- has a slight sheen, and on dark towels it looked like metal pipes. Using the
-- colour picture as the metalness picture too takes that sheen away.
local MAROON = Color3.new(0.16, 0.012, 0.02)
local BLACK = Color3.new(0.11, 0.108, 0.11)
local GREY = Color3.new(0.19, 0.186, 0.188)

local random = Random.new(31)
local list = {}
for _, look in workspace.Hotel.Floor12.Rooms.Room1207Inside:GetDescendants() do
	if look:IsA("SurfaceAppearance") then
		table.insert(list, look)
	end
end
table.sort(list, function(a, b)
	local p, q = a.Parent.Position, b.Parent.Position
	if p.X ~= q.X then
		return p.X < q.X
	elseif p.Z ~= q.Z then
		return p.Z < q.Z
	end
	return p.Y < q.Y
end)
for _, look in list do
	local pick = random:NextNumber()
	local isLoose = look.Parent.Parent.Name == "Loose"
	local color = if pick < 0.24 then (if isLoose then GREY else MAROON) elseif pick < 0.62 then BLACK else GREY
	local shade = random:NextNumber(0.85, 1.15)
	look.Color = Color3.new(color.R * shade, color.G * shade, color.B * shade)
	look.MetalnessMap = look.ColorMap
end
return #list
