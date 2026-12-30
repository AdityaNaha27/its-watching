--!strict
-- Swings every pendulum with the "Pendulum" tag from its pivot, the point it
-- hangs from. Only a look, made on each player's own device.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TAG = "Pendulum"
-- There and back. The disc must not touch the sides of the case.
local SECONDS = 2
local DEGREES = 3.1
local SEEN_WITHIN = 90

local PendulumController = {}

local hanging: { [PVInstance]: CFrame } = {}

local function add(object: Instance)
	if object:IsA("PVInstance") and object:IsDescendantOf(Workspace) then
		hanging[object] = object:GetPivot()
	end
end

function PendulumController.Start()
	for _, object in CollectionService:GetTagged(TAG) do
		add(object)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(object)
		hanging[object :: PVInstance] = nil
	end)
	RunService.PreRender:Connect(function()
		local eyes = Workspace.CurrentCamera.CFrame.Position
		local angle = math.rad(DEGREES) * math.sin(os.clock() * 2 * math.pi / SECONDS)
		for object, rest in hanging do
			if (rest.Position - eyes).Magnitude < SEEN_WITHIN then
				object:PivotTo(rest * CFrame.Angles(0, 0, angle))
			end
		end
	end)
end

return PendulumController
