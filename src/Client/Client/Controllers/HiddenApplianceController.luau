--!strict
-- How a hidden appliance gives itself away: a faint crackle from close by, and
-- a tiny red light that blinks.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).HiddenAppliances
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local LIGHT_ON = Color3.fromRGB(255, 60, 40)
local LIGHT_OFF = Color3.fromRGB(60, 14, 10)

local HiddenApplianceController = {}

function HiddenApplianceController.Start()
	-- One sound for the nearest one. Its loudness is set from the distance.
	local crackle = Instance.new("Sound")
	crackle.Name = "ApplianceCrackle"
	crackle.SoundId = `rbxassetid://{Config.CrackleId}`
	crackle.PlaybackRegionsEnabled = true
	crackle.PlaybackRegion = NumberRange.new(Config.CrackleStart, Config.CrackleStop)
	crackle.LoopRegion = crackle.PlaybackRegion
	crackle.Looped = true
	crackle.Volume = 0
	crackle.PlaybackSpeed = 0.8
	crackle.Parent = SoundService

	RunService.Heartbeat:Connect(function()
		local nearest = math.huge
		if HotelController.isInside() then
			local from = Workspace.CurrentCamera.CFrame.Position
			for _, appliance in CollectionService:GetTagged("HiddenAppliance") do
				if not appliance:IsDescendantOf(Workspace) then
					continue
				end
				local away = ((appliance :: Model):GetPivot().Position - from).Magnitude
				nearest = math.min(nearest, away)
				local light = appliance:FindFirstChild("Light")
				if light and light:IsA("BasePart") and away < 60 then
					local isLit = os.clock() % Config.BlinkEvery < Config.BlinkSeconds
					light.Color = if isLit then LIGHT_ON else LIGHT_OFF
					light.Material = if isLit then Enum.Material.Neon else Enum.Material.SmoothPlastic
				end
			end
		end
		local near = math.clamp(1 - nearest / Config.HeardWithin, 0, 1)
		crackle.Volume = Config.CrackleVolume * near * near
		if near > 0 and not crackle.IsPlaying then
			crackle:Play()
		elseif near == 0 and crackle.IsPlaying then
			crackle:Stop()
		end
	end)
end

return HiddenApplianceController
