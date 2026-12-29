--!strict
-- The noise and the shaking of floor 13's generator. It coughs and turns over
-- with every battery, then runs louder and smoother than before. Everything
-- comes from the attribute Fitted on the rack. Settings are under Generator in
-- ScareConfig.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Generator
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local GeneratorController = {}

-- Further than this nobody sees it shake.
local SEEN_WITHIN = 70

local function makeSound(name: string, id: number, isLooped: boolean): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{id}`
	sound.Looped = isLooped
	sound.Volume = 0
	sound.Parent = SoundService
	return sound
end

-- Its outline, through every wall, from the end of the call until somebody has
-- found it.
local function followGlow(floor: Instance, rack: Model)
	local outline = Instance.new("Highlight")
	outline.Name = "GeneratorGlow"
	outline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	outline.FillColor = Config.GlowColor
	outline.OutlineColor = Config.GlowColor
	outline.FillTransparency = 1
	outline.OutlineTransparency = 1
	outline.Enabled = false
	outline.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local shown = 0
	RunService.PreRender:Connect(function(deltaTime: number)
		local isOn = rack:GetAttribute("Glows") == true and HotelController.isInside()
		shown = math.clamp(shown + (if isOn then 1 else -1) * deltaTime / Config.GlowFades, 0, 1)
		outline.Enabled = shown > 0
		if shown == 0 then
			return
		end
		local furniture = floor:FindFirstChild("Furniture")
		local engine = furniture and furniture:FindFirstChild("Generator")
		outline.Adornee = engine and engine:FindFirstChild("GeneratorModel")
		-- Slowly brighter and fainter, so it catches the eye.
		local pulse = 0.72 + 0.28 * math.sin(os.clock() * 2 * math.pi / Config.GlowPulse)
		outline.OutlineTransparency = 1 - shown * pulse
		outline.FillTransparency = 1 - shown * pulse * Config.GlowFill
	end)
end

function GeneratorController.Start()
	local diesel = makeSound("GeneratorDiesel", Config.DieselId, true)
	local sputter = makeSound("GeneratorSputter", Config.SputterId, true)
	local start = makeSound("GeneratorStart", Config.StartId, false)
	-- Through the walls only the low part comes.
	local muffles: { EqualizerSoundEffect } = {}
	for _, sound in { diesel, sputter, start } do
		local muffle = Instance.new("EqualizerSoundEffect")
		muffle.Parent = sound
		table.insert(muffles, muffle)
	end

	local floor = Workspace:WaitForChild("Hotel"):WaitForChild("Floor13")
	local rack = floor:WaitForChild("BatteryRack") :: Model
	local at = rack:GetPivot().Position + Vector3.zAxis * 5

	-- 0 to 1: how far it has come up to how it should run now.
	local strength = 0
	local running = { Diesel = 0, Sputter = 0, Speed = 0.5, Reach = 30 }
	local coughUntil = 0
	local fittedAt = 0
	local shaken: { [BasePart]: CFrame } = {}

	local function onFitted()
		local fitted = rack:GetAttribute("Fitted")
		if type(fitted) == "number" and fitted > 0 and HotelController.isInside() then
			fittedAt = os.clock()
			coughUntil = fittedAt + Config.TurnsAfter + 2.4
			task.delay(Config.TurnsAfter, function()
				start.TimePosition = 0
				start:Play()
			end)
		else
			strength = 0
			start:Stop()
		end
	end
	rack:GetAttributeChangedSignal("Fitted"):Connect(onFitted)
	followGlow(floor, rack)

	RunService.PreRender:Connect(function(deltaTime: number)
		local fitted = rack:GetAttribute("Fitted")
		local isOn = type(fitted) == "number" and fitted > 0 and HotelController.isInside()
		local from = Workspace.CurrentCamera.CFrame.Position
		-- Nothing carries between the floors.
		local distance = if math.abs(from.Y - at.Y) > 14 then math.huge else (from - at).Magnitude
		if not isOn then
			for _, sound in { diesel, sputter } do
				if sound.IsPlaying then
					sound:Stop()
				end
			end
			running.Diesel, running.Sputter = 0, 0
			for part, home in shaken do
				part.CFrame = home
				shaken[part] = nil
			end
			return
		end
		local goal = Config.Running[math.min(fitted :: number, #Config.Running)]
		local isCoughing = os.clock() < coughUntil
		if not isCoughing then
			local part = 1 - math.exp(-1.1 * deltaTime)
			for name, value in goal do
				(running :: any)[name] += (value - (running :: any)[name]) * part
			end
			strength += (1 - strength) * part
		else
			running.Reach = math.max(running.Reach, goal.Reach)
		end
		local near = 1 - math.clamp((distance - Config.FullWithin) / (running.Reach - Config.FullWithin), 0, 1)
		local loudness = near ^ 1.6
		local walls = math.clamp((distance - 20) / 40, 0, 1)
		for _, muffle in muffles do
			muffle.HighGain, muffle.MidGain, muffle.LowGain = -26 * walls, -11 * walls, 0
		end
		-- It is about to stall, now and then, while there is too little power.
		local unsteady = 1 - 0.12 * (4 - (fitted :: number)) * math.max(math.noise(os.clock() * 0.9, 3.7), 0) * 2
		diesel.Volume = running.Diesel * loudness * unsteady
		sputter.Volume = running.Sputter * loudness * unsteady
		start.Volume = 1.1 * loudness
		diesel.PlaybackSpeed = running.Speed * unsteady
		sputter.PlaybackSpeed = running.Speed * 0.9 * unsteady
		for _, sound in { diesel, sputter } do
			if loudness > 0 and not sound.IsPlaying then
				sound:Play()
			elseif loudness == 0 and sound.IsPlaying then
				sound:Stop()
			end
		end

		local engine = floor:FindFirstChild("Furniture") and floor.Furniture:FindFirstChild("Generator")
		local body = engine and engine:FindFirstChild("GeneratorModel")
		if body and body:IsA("BasePart") and distance < SEEN_WITHIN then
			local home = shaken[body] or body.CFrame
			shaken[body] = home
			local now = os.clock() * 24 * running.Speed
			local most = Config.Shake * (if isCoughing then 1.6 else 0.45 + 0.14 * (fitted :: number))
			body.CFrame = home * CFrame.new(math.noise(now, 1) * most, math.noise(now, 5) * most, math.noise(now, 9) * most)
		end
	end)
end

return GeneratorController
