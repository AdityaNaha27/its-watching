--!strict
-- Shares each guard's flashlight with the team: whether it is on, and how far
-- up or down they are looking. Both are attributes on the body, which every
-- client reads to draw the beam.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Flashlight
local HotelService = require(script.Parent:WaitForChild("HotelService"))

local FlashlightService = {}

local lastSwitch: { [Player]: number } = {}
-- While they are dead, who had theirs on.
local wasOn: { [Model]: boolean }? = nil

-- Every flashlight dies, and stays dead until this is called with false. Then
-- the ones that were on come back.
function FlashlightService.setDead(isDead: boolean)
	if isDead and not wasOn then
		local on = {}
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character and character:GetAttribute("Flashlight") then
				on[character] = true
				character:SetAttribute("Flashlight", false)
			end
		end
		wasOn = on
	elseif not isDead and wasOn then
		for character in wasOn do
			character:SetAttribute("Flashlight", true)
		end
		wasOn = nil
	end
end

function FlashlightService.Init()
	local switchEvent = Instance.new("RemoteEvent")
	switchEvent.Name = "FlashlightEvent"
	switchEvent.Parent = ReplicatedStorage
	-- Lost messages do not matter, because the next one follows at once.
	local lookEvent = Instance.new("UnreliableRemoteEvent")
	lookEvent.Name = "LookEvent"
	lookEvent.Parent = ReplicatedStorage

	switchEvent.OnServerEvent:Connect(function(player: Player, on: unknown)
		local character = player.Character
		if type(on) ~= "boolean" or not character or not HotelService.isInside(player) then
			return
		end
		local now = os.clock()
		if now - (lastSwitch[player] or 0) < Config.SwitchSeconds * 0.5 then
			return
		end
		lastSwitch[player] = now
		-- Nor inside a wardrobe, where it would shine through the gaps.
		if wasOn or character:GetAttribute("Hiding") then
			return
		end
		character:SetAttribute("Flashlight", on)
	end)
	lookEvent.OnServerEvent:Connect(function(player: Player, degrees: unknown)
		local character = player.Character
		if type(degrees) == "number" and degrees == degrees and character and HotelService.isInside(player) then
			character:SetAttribute("LookPitch", math.clamp(math.round(degrees), -85, 85))
		end
	end)
	HotelService.onReset(function()
		wasOn = nil
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastSwitch[player] = nil
	end)
end

return FlashlightService
