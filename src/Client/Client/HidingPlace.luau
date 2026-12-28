--!strict
-- Which wardrobe or crate this player is hiding in, if any.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local HidingPlace = {}

local found: Model? = nil

function HidingPlace.get(): Model?
	local character = Players.LocalPlayer.Character
	local name = character and character:GetAttribute("Hiding")
	if type(name) ~= "string" then
		found = nil
		return nil
	end
	if not found or found.Name ~= name or not found.Parent then
		found = nil
		for _, model in CollectionService:GetTagged("HidingSpot") do
			if model.Name == name and model:IsA("Model") and model:IsDescendantOf(workspace) then
				found = model
			end
		end
	end
	return found
end

return HidingPlace
