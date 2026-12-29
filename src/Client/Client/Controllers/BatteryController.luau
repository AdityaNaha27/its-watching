--!strict
-- Draws the battery that somebody carries. A teammate's hangs from their left
-- hand by its strap. Whoever looks through this player's screen sees their own
-- low on the left.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Eyes = require(script.Parent.Parent:WaitForChild("Eyes"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local BatteryController = {}

-- After the flashlight, which waits for the camera.
local AFTER_FLASHLIGHT = Enum.RenderPriority.Camera.Value + 3
-- Below the hand: the strap is this far above the bottom of the battery.
local STRAP = 1.04
local OWN_PLACE = CFrame.new(-1.02, -1.62, -2.15) * CFrame.Angles(math.rad(-14), math.rad(202), math.rad(4))

local bodies: { [Player]: BasePart } = {}
local sway = CFrame.identity

local function remove(player: Player)
	local body = bodies[player]
	if body then
		bodies[player] = nil
		body:Destroy()
	end
end

function BatteryController.Start()
	local master = (ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Battery") :: BasePart)
	local home = master:GetAttribute("Home") :: CFrame
	RunService:BindToRenderStep("Batteries", AFTER_FLASHLIGHT, function(deltaTime: number)
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local isCarried = character ~= nil and character:GetAttribute("Carrying") == true and character:GetAttribute("Hiding") == nil and HotelController.isInside()
			if not isCarried or not character then
				remove(player)
				continue
			end
			local body = bodies[player]
			if not body then
				body = master:Clone()
				body.Name = "CarriedBattery"
				body.Parent = Workspace
				bodies[player] = body
				-- Only for whoever holds it, or it would be a black shape.
				local fill = Instance.new("PointLight")
				fill.Name = "Fill"
				fill.Color = Color3.fromRGB(214, 200, 172)
				fill.Brightness = 0.9
				fill.Range = 3.4
				fill.Shadows = false
				fill.Enabled = false
				local from = Instance.new("Attachment")
				from.Name = "From"
				from.Parent = body
				fill.Parent = from
			end
			local root = character:FindFirstChild("HumanoidRootPart")
			local isOwn = player == Eyes.get();
			(body:FindFirstChild("Fill", true) :: PointLight).Enabled = isOwn
			if isOwn then
				-- Heavy, so it follows the view a little late.
				local eyes = Workspace.CurrentCamera.CFrame
				sway = sway.Rotation:Lerp(eyes.Rotation, 1 - math.exp(-13 * deltaTime))
				local moving = if root and root:IsA("BasePart") then math.clamp((root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude / 9, 0, 1.4) else 0
				local swing = math.sin(os.clock() * 6.2) * moving
				body.CastShadow = false
				body.CFrame = CFrame.new(eyes.Position) * eyes.Rotation:Lerp(sway, 0.6) * CFrame.new(swing * 0.03, -math.abs(swing) * 0.03, 0) * OWN_PLACE * CFrame.Angles(0, 0, math.rad(swing * 1.6)) * home;
				(body:FindFirstChild("From") :: Attachment).WorldPosition = eyes * Vector3.new(-0.5, -0.35, -0.4)
			else
				local hand = character:FindFirstChild("LeftHand")
				if hand and hand:IsA("BasePart") and root and root:IsA("BasePart") then
					local _, yaw = root.CFrame:ToOrientation()
					body.CFrame = CFrame.new(hand.Position - Vector3.yAxis * STRAP) * CFrame.Angles(0, yaw + math.rad(90), 0) * home
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(remove)
end

return BatteryController
