--!strict
-- Holds the lobby camera on a fixed shot with a very slow drift. The shot is
-- set by two invisible parts in Workspace.Lobby: CameraPoint and CameraFocus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CameraConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig")).Camera

local LobbyCameraController = {}

local connection: RBXScriptConnection? = nil
local takeover: ((lobbyView: CFrame, lobbyFieldOfView: number, deltaTime: number) -> (CFrame, number))? = nil

local function fieldOfViewFor(viewport: Vector2): number
	local halfHeight = math.tan(math.rad(CameraConfig.FieldOfView / 2))
	if viewport.X > 0 and viewport.Y > 0 then
		halfHeight = math.max(halfHeight, CameraConfig.MinHalfWidth * viewport.Y / viewport.X)
	end
	return math.min(math.deg(math.atan(halfHeight)) * 2, CameraConfig.MaxFieldOfView)
end

function LobbyCameraController.enable()
	if connection then
		return
	end

	local lobby = Workspace:WaitForChild("Lobby")
	local base = (lobby:WaitForChild("CameraPoint") :: BasePart).CFrame
	local focus = (lobby:WaitForChild("CameraFocus") :: BasePart).Position
	local elapsed = 0

	connection = RunService.PreRender:Connect(function(deltaTime)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end

		elapsed += deltaTime
		local angle = elapsed / CameraConfig.DriftSeconds * 2 * math.pi
		-- The two speeds differ so the path does not visibly repeat.
		local sideways = math.sin(angle) * CameraConfig.DriftDistance
		local upwards = math.sin(angle * 0.73) * CameraConfig.DriftDistance * 0.4
		local position = base.Position + base.RightVector * sideways + base.UpVector * upwards

		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = fieldOfViewFor(camera.ViewportSize)
		local turn = if camera.ViewportSize.Y <= CameraConfig.PhoneMaxHeight then CameraConfig.PhoneTurnDegrees else 0
		camera.CFrame = CFrame.lookAt(position, focus) * CFrame.Angles(0, math.rad(turn), 0)
		if takeover then
			camera.CFrame, camera.FieldOfView = takeover(camera.CFrame, camera.FieldOfView, deltaTime)
		end
	end)
end

-- Lets another system steer the camera, starting from the lobby shot. Pass nil
-- to go back to it.
function LobbyCameraController.setTakeover(
	steer: ((lobbyView: CFrame, lobbyFieldOfView: number, deltaTime: number) -> (CFrame, number))?
)
	takeover = steer
end

function LobbyCameraController.disable()
	if connection then
		connection:Disconnect()
		connection = nil
	end
end

function LobbyCameraController.Start()
	LobbyCameraController.enable()
end

return LobbyCameraController
