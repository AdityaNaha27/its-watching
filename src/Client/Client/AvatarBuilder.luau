--!strict
-- Builds the figures that stand in the lobby and fits them to a slot.
-- Knows nothing about the team; LobbyAvatarController decides who stands where.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AvatarConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig")).Avatar

local GUARD_COLOR = Color3.fromRGB(92, 94, 98)

local AvatarBuilder = {}

type Bounds = {
	min: Vector3,
	max: Vector3,
}

-- Measures the body in the space of the given frame, ignoring accessories.
local function measureBody(model: Model, frame: CFrame): Bounds
	local min = Vector3.one * math.huge
	local max = -min
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			local relative = frame:ToObjectSpace(part.CFrame)
			local half = part.Size / 2
			local right, up, look = relative.RightVector, relative.UpVector, relative.LookVector
			local extent = Vector3.new(
				math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z,
				math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(look.Y) * half.Z,
				math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z
			)
			min = min:Min(relative.Position - extent)
			max = max:Max(relative.Position + extent)
		end
	end
	return { min = min, max = max }
end

local function prepare(model: Model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("LuaSourceContainer") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		end
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		-- Hides Roblox's own name tag and health bar.
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end

	-- Only the root is anchored, so animations can still move the limbs.
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Anchored = true
	end
end

-- Brings an unusually large or small body back within the configured limits.
function AvatarBuilder.fit(model: Model)
	local bounds = measureBody(model, model:GetPivot())
	local size = bounds.max - bounds.min
	if size.X <= 0 or size.Y <= 0 or size.X == math.huge then
		return
	end

	local scale = 1
	if size.Y < AvatarConfig.MinHeight then
		scale = AvatarConfig.MinHeight / size.Y
	end
	scale = math.min(scale, AvatarConfig.MaxHeight / size.Y, AvatarConfig.MaxWidth / size.X)
	if math.abs(scale - 1) > 0.01 then
		model:ScaleTo(model:GetScale() * scale)
	end
end

-- Stands the figure on the floor of a slot, facing the way the slot faces.
function AvatarBuilder.place(model: Model, slot: BasePart)
	model:PivotTo(slot.CFrame)
	local bounds = measureBody(model, slot.CFrame)
	model:PivotTo(slot.CFrame * CFrame.new(0, -bounds.min.Y, 0))
end

-- Yields. Errors if Roblox cannot provide the avatar.
function AvatarBuilder.loadAvatar(userId: number): Model
	local description = Players:GetHumanoidDescriptionFromUserIdAsync(userId)
	local model = Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	prepare(model)
	AvatarBuilder.fit(model)
	return model
end

-- Yields. The plain grey figure used when an avatar is not available.
function AvatarBuilder.createGuard(): Model
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = GUARD_COLOR
	description.TorsoColor = GUARD_COLOR
	description.LeftArmColor = GUARD_COLOR
	description.RightArmColor = GUARD_COLOR
	description.LeftLegColor = GUARD_COLOR
	description.RightLegColor = GUARD_COLOR
	local model = Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	prepare(model)
	return model
end

return AvatarBuilder
