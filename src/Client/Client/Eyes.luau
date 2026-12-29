--!strict
-- Whose eyes this player looks through: their own, or a teammate's while they
-- watch. WatchController sets it. The flashlight and the dust draw for them.

local Players = game:GetService("Players")

local Eyes = {}

local watched: Player? = nil

function Eyes.set(player: Player?)
	watched = player
end

function Eyes.get(): Player
	return watched or Players.LocalPlayer
end

return Eyes
