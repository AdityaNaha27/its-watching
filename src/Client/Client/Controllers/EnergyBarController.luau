--!strict
-- The white bar that shows how much running is left. It appears when the player
-- runs, and fades away once it has filled up again.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).EnergyBar
local Interface = require(script.Parent.Parent:WaitForChild("Interface"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))

local EnergyBarController = {}

function EnergyBarController.Start()
	local screen = Interface.createScreen("EnergyBar", 1)
	screen.Enabled = false

	local back = Instance.new("Frame")
	back.Name = "Back"
	back.AnchorPoint = Vector2.new(0.5, 1)
	back.Position = UDim2.new(0.5, 0, 1, -30)
	back.BackgroundColor3 = Color3.new(0, 0, 0)
	back.BorderSizePixel = 0
	Interface.scaleWithScreen(back, Theme.WindowMinScale)
	back.Parent = screen
	local function resize()
		local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		back.Size = UDim2.fromOffset(if isTouch then Config.TouchWidth else Config.Width, Config.Height)
	end
	resize()
	Interface.onPreferredInputChanged(resize)

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(1, 1)
	fill.Parent = back

	local shown = 0
	RunService.RenderStepped:Connect(function(deltaTime: number)
		local energy, isWinded = MovementController.getEnergy()
		local isWanted = HotelController.isInside() and energy < 1
		local step = deltaTime / Config.FadeSeconds
		shown = if HotelController.isInside() then math.clamp(shown + (if isWanted then step else -step), 0, 1) else 0
		screen.Enabled = shown > 0
		if shown == 0 then
			return
		end
		fill.Size = UDim2.fromScale(energy, 1)
		-- Dimmed while the player is too out of breath to run.
		local strength = if isWinded then Config.WindedStrength else 1
		fill.BackgroundTransparency = 1 - shown * strength
		back.BackgroundTransparency = 1 - shown * 0.5
	end)
end

return EnergyBarController
