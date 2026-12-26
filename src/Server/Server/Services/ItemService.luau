--!strict
-- Things players pick up. The team shares what it finds, so nobody can leave
-- with the only key.

local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))

local ItemService = {}

local held: { [string]: boolean } = {}
-- Where to put each thing back for the next run.
local homes: { [Instance]: Instance } = {}

function ItemService.has(item: string): boolean
	return held[item] == true
end

local function pickUp(player: Player, object: Instance)
	local item = object:GetAttribute("Item")
	local parent = object.Parent
	if type(item) ~= "string" or not parent then
		return
	end
	held[item] = true
	homes[object] = parent
	object.Parent = nil
	InteractionService.announce(`{player.DisplayName} found the {object:GetAttribute("Label") or "item"}`)
end

function ItemService.Init()
	InteractionService.register("Item", pickUp)
	HotelService.onReset(function()
		table.clear(held)
		for object, parent in homes do
			object.Parent = parent
		end
		table.clear(homes)
	end)
end

return ItemService
