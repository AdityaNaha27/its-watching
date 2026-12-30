--!strict
-- The faint shudder of the lift while this player rides in it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Lift
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))

local AFTER_HEAD = Enum.RenderPriority.Camera.Value + 1

local LiftCabController = {}

local strength = 0

-- Whether this player is in a lift that has not stopped yet.
function LiftCabController.isMoving(): boolean
	local character = Players.LocalPlayer.Character
	local hotel = Workspace:FindFirstChild("Hotel")
	if not character or not hotel or not HotelController.isInside() then
		return false
	end
	local position = character:GetPivot().Position
	for _, cab in hotel:GetChildren() do
		if cab:GetAttribute("Moving") then
			local space = cab:FindFirstChild("Space")
			if space and space:IsA("BasePart") then
				local offset = space.CFrame:PointToObjectSpace(position)
				local half = space.Size / 2
				return math.abs(offset.X) < half.X and math.abs(offset.Y) < half.Y and math.abs(offset.Z) < half.Z
			end
		end
	end
	return false
end

function LiftCabController.Start()
	RunService:BindToRenderStep("LiftCab", AFTER_HEAD, function(deltaTime: number)
		local goal = if LiftCabController.isMoving() and MovementController.isHeadMovementOn() then 1 else 0
		strength += (goal - strength) * (1 - math.exp(-5 * deltaTime))
		local camera = Workspace.CurrentCamera
		if strength > 0.01 and camera.CameraType == Enum.CameraType.Custom then
			local now = os.clock()
			local shake = Config.Shake * strength
			camera.CFrame *= CFrame.new(math.noise(now * 9, 0) * shake, math.noise(0, now * 13) * shake, 0)
		end
	end)
end

return LiftCabController
