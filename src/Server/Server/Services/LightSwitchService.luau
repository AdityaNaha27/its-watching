--!strict
-- Wall switches. A switch turns on every lamp that has the same Circuit
-- attribute. Lamps carry the "Lamp" tag.

local CollectionService = game:GetService("CollectionService")

local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))

local LightSwitchService = {}

local GLASS_OFF = Color3.fromRGB(62, 58, 50)

local isOn: { [string]: boolean } = {}
local glassOn: { [BasePart]: Color3 } = {}

function LightSwitchService.isOn(circuit: string): boolean
	return isOn[circuit] == true
end

function LightSwitchService.set(circuit: string, on: boolean)
	isOn[circuit] = on
	for _, lamp in CollectionService:GetTagged("Lamp") do
		if lamp:GetAttribute("Circuit") == circuit and lamp:IsA("BasePart") then
			glassOn[lamp] = glassOn[lamp] or lamp.Color
			lamp.Material = if on then Enum.Material.Neon else Enum.Material.Glass
			lamp.Color = if on then glassOn[lamp] else GLASS_OFF
			for _, light in lamp:GetDescendants() do
				if light:IsA("Light") then
					light.Enabled = on
				end
			end
		end
	end
	for _, switch in InteractionService.getAll("Switch") do
		if switch:GetAttribute("Circuit") == circuit then
			switch:SetAttribute("Prompt", if on then "Turn off" else "Turn on")
			local lever = switch:FindFirstChild("Lever")
			local plate = switch:FindFirstChild("Plate")
			if lever and plate and lever:IsA("BasePart") and plate:IsA("BasePart") then
				lever.CFrame = plate.CFrame * CFrame.new(0, 0, -0.1) * CFrame.Angles(math.rad(if on then 25 else -25), 0, 0)
			end
		end
	end
end

local function reset()
	for _, switch in InteractionService.getAll("Switch") do
		local circuit = switch:GetAttribute("Circuit")
		if type(circuit) == "string" then
			LightSwitchService.set(circuit, switch:GetAttribute("StartsOn") == true)
		end
	end
end

function LightSwitchService.Init()
	InteractionService.register("Switch", function(_, object)
		local circuit = object:GetAttribute("Circuit")
		local plate = object:FindFirstChild("Plate")
		if type(circuit) == "string" then
			LightSwitchService.set(circuit, not LightSwitchService.isOn(circuit))
			if plate and plate:IsA("BasePart") then
				InteractionService.playSound("Switch", plate)
			end
		end
	end)
	HotelService.onReset(reset)
end

LightSwitchService.Start = reset

return LightSwitchService
