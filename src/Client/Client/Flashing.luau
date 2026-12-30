--!strict
-- Whether this player has asked for less flashing. Everything that flickers
-- asks here, so there is one switch. FlashingController keeps the choice.

local GuiService = game:GetService("GuiService")
local TeleportService = game:GetService("TeleportService")

-- Kept by Roblox on this device while the player moves between servers.
local SETTING = "ReduceFlashing"

local Flashing = {}

-- How bright a failing light burns when it may not flicker.
Flashing.SteadyLevel = 0.92
-- How much is left of the static on a security screen.
Flashing.StaticLeft = 0.3
-- And how many of the flames in room 1207.
Flashing.FlamesLeft = 0.35
Flashing.FlameSpeed = 0.5

local listeners: { (boolean) -> () } = {}
local isReduced: boolean

do
	local _, kept = pcall(function()
		return TeleportService:GetTeleportSetting(SETTING)
	end)
	-- Somebody who has asked Roblox for less movement gets it to begin with.
	isReduced = if type(kept) == "boolean" then kept else GuiService.ReducedMotionEnabled
end

function Flashing.isReduced(): boolean
	return isReduced
end

function Flashing.set(reduced: boolean)
	pcall(function()
		TeleportService:SetTeleportSetting(SETTING, reduced)
	end)
	if isReduced == reduced then
		return
	end
	isReduced = reduced
	for _, listener in listeners do
		task.spawn(listener, reduced)
	end
end

function Flashing.onChanged(listener: (boolean) -> ())
	table.insert(listeners, listener)
end

-- What the button says, in the lobby and in the hotel.
function Flashing.describe(): string
	return if isReduced then "Reduce flashing: ON" else "Reduce flashing: OFF"
end

return Flashing
