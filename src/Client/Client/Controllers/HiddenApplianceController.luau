--!strict
-- How a hidden battery gives itself away: a crackle that comes from where it
-- is, a tiny red light that blinks, and, when a team finds nothing for a long
-- time, its outline through the walls (attribute Shows). Settings are under
-- HiddenAppliances in HotelConfig.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).HiddenAppliances
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local LIGHT_ON = Color3.fromRGB(255, 60, 40)
local LIGHT_OFF = Color3.fromRGB(60, 14, 10)
local CRACKLE = "ApplianceCrackle"
-- Soft circles inside each other.
local CIRCLES = 12
local CIRCLE_STRENGTH = 0.05

local HiddenApplianceController = {}

-- One in every battery, so it is heard from the right side.
local function getCrackle(appliance: Model): Sound?
	local root = appliance.PrimaryPart
	if not root then
		return nil
	end
	local old = root:FindFirstChild(CRACKLE)
	if old then
		return old :: Sound
	end
	local crackle = Instance.new("Sound")
	crackle.Name = CRACKLE
	crackle.SoundId = `rbxassetid://{Config.CrackleId}`
	crackle.PlaybackRegionsEnabled = true
	crackle.PlaybackRegion = NumberRange.new(Config.CrackleStart, Config.CrackleStop)
	crackle.LoopRegion = crackle.PlaybackRegion
	crackle.Looped = true
	crackle.Volume = Config.CrackleVolume
	crackle.PlaybackSpeed = 0.8
	crackle.RollOffMode = Enum.RollOffMode.LinearSquare
	crackle.RollOffMinDistance = Config.HeardFull
	crackle.RollOffMaxDistance = Config.HeardWithin
	crackle.Parent = root
	return crackle
end

-- The outline, and a soft spot of light around it that is as big from far away.
local function makeHelp(): (Highlight, Frame, { Frame })
	local parent = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")
	local outline = Instance.new("Highlight")
	outline.Name = "BatteryGlow"
	outline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	outline.FillColor = Config.HelpColor
	outline.OutlineColor = Config.HelpColor
	outline.Enabled = false
	outline.Parent = parent
	local screen = Instance.new("ScreenGui")
	screen.Name = "BatterySpot"
	screen.IgnoreGuiInset = true
	screen.ResetOnSpawn = false
	screen.DisplayOrder = -10
	screen.Parent = parent
	local spot = Instance.new("Frame")
	spot.Name = "Spot"
	spot.AnchorPoint = Vector2.new(0.5, 0.5)
	spot.BackgroundTransparency = 1
	spot.Size = UDim2.fromScale(Config.HelpSpot, Config.HelpSpot)
	spot.SizeConstraint = Enum.SizeConstraint.RelativeYY
	spot.Visible = false
	spot.Parent = screen
	local circles: { Frame } = {}
	for index = 1, CIRCLES do
		local circle = Instance.new("Frame")
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		circle.Position = UDim2.fromScale(0.5, 0.5)
		circle.Size = UDim2.fromScale(index / CIRCLES, index / CIRCLES)
		circle.BackgroundColor3 = Config.HelpColor
		circle.BackgroundTransparency = 1
		circle.BorderSizePixel = 0
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = circle
		circle.Parent = spot
		table.insert(circles, circle)
	end
	return outline, spot, circles
end

function HiddenApplianceController.Start()
	local outline, spot, circles = makeHelp()
	local shown = 0
	local target: Model? = nil

	RunService.PreRender:Connect(function(deltaTime: number)
		local isInside = HotelController.isInside()
		local from = Workspace.CurrentCamera.CFrame.Position
		local isWanted = false
		for _, object in CollectionService:GetTagged("HiddenAppliance") do
			if not object:IsDescendantOf(Workspace) or not object:IsA("Model") then
				continue
			end
			local away = (object:GetPivot().Position - from).Magnitude
			local crackle = getCrackle(object)
			if crackle then
				local isNear = isInside and away < Config.HeardWithin
				if isNear and not crackle.IsPlaying then
					crackle:Play()
				elseif not isNear and crackle.IsPlaying then
					crackle:Stop()
				end
			end
			local light = object:FindFirstChild("Light")
			if light and light:IsA("BasePart") and away < 60 then
				local isLit = os.clock() % Config.BlinkEvery < Config.BlinkSeconds
				light.Color = if isLit then LIGHT_ON else LIGHT_OFF
				light.Material = if isLit then Enum.Material.Neon else Enum.Material.SmoothPlastic
			end
			if isInside and object:GetAttribute("Shows") == true then
				target, isWanted = object, true
			end
		end

		shown = math.clamp(shown + (if isWanted then 1 else -1) * deltaTime / Config.HelpFades, 0, 1)
		local isOn = shown > 0 and target ~= nil and (target :: Model).PrimaryPart ~= nil
		outline.Enabled = isOn
		if not isOn then
			target = nil
			spot.Visible = false
			return
		end
		-- Its old plain parts are unseen, so only the new model is drawn round.
		local model = target :: Model
		outline.Adornee = model:FindFirstChildWhichIsA("MeshPart") or model
		local point, isAhead = Workspace.CurrentCamera:WorldToViewportPoint((model.PrimaryPart :: BasePart).Position)
		spot.Visible = isAhead
		spot.Position = UDim2.fromOffset(point.X, point.Y)
		-- Slowly brighter and fainter, never a flash.
		local pulse = shown * (0.75 + 0.25 * math.sin(os.clock() * 2 * math.pi / Config.HelpPulse))
		outline.OutlineTransparency = 1 - pulse
		outline.FillTransparency = 1 - pulse * Config.HelpFill
		for _, circle in circles do
			circle.BackgroundTransparency = 1 - pulse * CIRCLE_STRENGTH
		end
	end)
end

return HiddenApplianceController
