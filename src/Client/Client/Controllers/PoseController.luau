--!strict
-- Gives every lobby figure the pose that belongs to the position it stands in.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Poses = require(script.Parent.Parent:WaitForChild("Poses"))
local PosePlayer = require(script.Parent.Parent:WaitForChild("PosePlayer"))

local PoseController = {}

local players: { [Model]: PosePlayer.PosePlayer } = {}

local function poseFor(model: Model): Poses.Pose
	local slotIndex = model:GetAttribute("SlotIndex")
	return (type(slotIndex) == "number" and Poses.BySlot[slotIndex]) or Poses.Default
end

local function addFigure(model: Instance)
	if not model:IsA("Model") then
		return
	end
	-- The limbs can arrive a moment after the model itself.
	if not model:WaitForChild("UpperTorso", 10) then
		return
	end
	task.wait()
	if not model.Parent then
		return
	end

	local player = PosePlayer.new(model, poseFor(model))
	if player then
		players[model] = player
		model:GetAttributeChangedSignal("SlotIndex"):Connect(function()
			player.setPose(poseFor(model))
		end)
	end
end

function PoseController.Start()
	local avatars = Workspace:WaitForChild("Lobby"):WaitForChild("Avatars")
	avatars.ChildAdded:Connect(addFigure)
	avatars.ChildRemoved:Connect(function(model)
		local player = players[model :: Model]
		if player then
			player.destroy()
			players[model :: Model] = nil
		end
	end)
	for _, model in avatars:GetChildren() do
		task.spawn(addFigure, model)
	end

	RunService.PreSimulation:Connect(function(deltaTime)
		for _, player in players do
			player.step(deltaTime)
		end
	end)
end

return PoseController
