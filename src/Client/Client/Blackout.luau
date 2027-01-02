--!strict
-- Puts lights out for this player alone, one at a time, and brings them all
-- back. Whatever else makes them flicker goes on underneath and is not seen.

local Workspace = game:GetService("Workspace")

export type Lamp = { light: Light, at: Vector3 }

local Blackout = {}

local undo: { () -> () } = {}
local isOut: { [Instance]: boolean } = {}

local function getPlace(light: Light): Vector3?
	local parent = light.Parent
	if parent and parent:IsA("Attachment") then
		return parent.WorldPosition
	elseif parent and parent:IsA("BasePart") then
		return parent.Position
	end
	return nil
end

-- Every light of the hotel that is lit, on the same floor and within reach.
function Blackout.find(around: Vector3, reach: number, height: number): { Lamp }
	local lamps = {}
	local hotel = Workspace:FindFirstChild("Hotel")
	for _, light in if hotel then hotel:QueryDescendants("Light") else {} do
		local item = light :: Light
		local at = getPlace(item)
		if at and item.Enabled and not isOut[item] and math.abs(at.Y - around.Y) < height and (at - around).Magnitude < reach then
			table.insert(lamps, { light = item, at = at })
		end
	end
	return lamps
end

local function keep(object: any, property: string, value: any)
	local before = object[property]
	object[property] = value
	table.insert(undo, function()
		if object.Parent and object[property] == value then
			object[property] = before
		end
	end)
end

function Blackout.put(lamp: Lamp)
	local light = lamp.light
	if isOut[light] then
		return
	end
	isOut[light] = true
	keep(light, "Enabled", false)
	-- The glass and the shade no longer glow.
	local glass = light:FindFirstAncestorWhichIsA("BasePart")
	if glass and not isOut[glass] then
		isOut[glass] = true
		if glass.Material == Enum.Material.Neon then
			keep(glass, "Material", Enum.Material.SmoothPlastic)
		end
	end
end

function Blackout.restore()
	for index = #undo, 1, -1 do
		undo[index]()
	end
	table.clear(undo)
	table.clear(isOut)
end

return Blackout
