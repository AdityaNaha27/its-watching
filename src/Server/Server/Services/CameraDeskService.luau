--!strict
-- Who is looking through the office cameras. Their feet stay where they are
-- until they step back. CameraDeskController moves their view.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HotelService = require(script.Parent:WaitForChild("HotelService"))

local CameraDeskService = {}

local event: RemoteEvent
-- The part of them that is held still.
local viewers: { [Player]: BasePart } = {}

local function release(player: Player)
	local root = viewers[player]
	viewers[player] = nil
	if root and root.Parent then
		root.Anchored = false
	end
end

-- With `isLocked` they cannot step back by themselves. Their own game lets
-- them go when the scene is over.
function CameraDeskService.open(player: Player, isLocked: boolean)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	viewers[player] = root
	root.Anchored = true
	event:FireClient(player, "Open", isLocked)
end

function CameraDeskService.getViewers(): { Player }
	local list = {}
	for player in viewers do
		table.insert(list, player)
	end
	return list
end

function CameraDeskService.Init()
	event = Instance.new("RemoteEvent")
	event.Name = "CameraDeskEvent"
	event.Parent = ReplicatedStorage
	event.OnServerEvent:Connect(function(player: Player, action: unknown)
		if action == "Leave" then
			release(player)
		end
	end)
	Players.PlayerRemoving:Connect(release)
	HotelService.onReset(function()
		for player in table.clone(viewers) do
			release(player)
		end
	end)
end

return CameraDeskService
