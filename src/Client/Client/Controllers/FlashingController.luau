--!strict
-- Keeps this player's choice about flashing between visits, and softens the
-- lights that the server makes flicker: the dying lamps on floor 13 and the
-- bulbs in the lifts. With the switch on they fade instead.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Flashing = require(script.Parent.Parent:WaitForChild("Flashing"))

local SAVED = "ReduceFlashing"
-- Seconds for a light to get most of the way to its new brightness. Sooner up
-- than down, so whoever a light is meant to show is still seen.
local SOFT_UP, SOFT_DOWN = 0.16, 0.45

type Soft = { light: Light, wanted: number, shown: number, written: number }

local FlashingController = {}

local lights: { [Light]: Soft } = {}

local function isServerLit(light: Instance): boolean
	local parent = light.Parent
	if not parent or not light:IsA("Light") then
		return false
	end
	return parent.Name == "Bulb" or (parent.Parent ~= nil and parent.Parent.Name == "Lights" and light:FindFirstAncestor("Floor13") ~= nil)
end

local function add(item: Instance)
	if not item:IsA("Light") or lights[item] or not isServerLit(item) then
		return
	end
	local soft: Soft = { light = item, wanted = item.Brightness, shown = item.Brightness, written = item.Brightness }
	lights[item] = soft
	item:GetPropertyChangedSignal("Brightness"):Connect(function()
		-- Anything this script did not write comes from the server.
		if item.Brightness ~= soft.written then
			soft.wanted = item.Brightness
			if Flashing.isReduced() then
				soft.written = soft.shown
				item.Brightness = soft.shown
			else
				soft.shown = soft.wanted
				soft.written = soft.wanted
			end
		end
	end)
	item.Destroying:Once(function()
		lights[item] = nil
	end)
end

local function soften(passed: number)
	local up, down = 1 - math.exp(-passed / SOFT_UP), 1 - math.exp(-passed / SOFT_DOWN)
	for light, soft in lights do
		if soft.shown ~= soft.wanted then
			soft.shown += (soft.wanted - soft.shown) * (if soft.wanted > soft.shown then up else down)
			if not Flashing.isReduced() or math.abs(soft.wanted - soft.shown) < 0.004 then
				soft.shown = soft.wanted
			end
			soft.written = soft.shown
			light.Brightness = soft.shown
			-- Brightness is stored with fewer digits than this.
			soft.written = light.Brightness
		end
	end
end

function FlashingController.Start()
	local player = Players.LocalPlayer
	local event = ReplicatedStorage:WaitForChild("FlashingEvent") :: RemoteEvent
	local isFromServer = false
	local function load()
		local saved = player:GetAttribute(SAVED)
		if type(saved) == "boolean" then
			isFromServer = true
			Flashing.set(saved)
			isFromServer = false
		end
	end
	Flashing.onChanged(function(reduced)
		if not isFromServer then
			event:FireServer(reduced)
		end
	end)
	player:GetAttributeChangedSignal(SAVED):Connect(load)
	load()

	local hotel = Workspace:WaitForChild("Hotel")
	hotel.DescendantAdded:Connect(function(item)
		if item:IsA("Light") then
			-- Its place in the hotel is set by now.
			task.defer(add, item)
		end
	end)
	for _, item in hotel:GetDescendants() do
		add(item)
	end
	RunService.PreRender:Connect(soften)
end

return FlashingController
