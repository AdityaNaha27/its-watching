--!strict
-- The air on floor 13: dust so thick that a flashlight only reaches a few
-- metres. Fog hides what is far, specks and puffs float around the player, and
-- the beam of their own flashlight shows as a cone. Settings are under
-- DustyAir in HotelConfig.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).DustyAir
local Eyes = require(script.Parent.Parent:WaitForChild("Eyes"))
local FlashlightController = require(script.Parent:WaitForChild("FlashlightController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

-- After the flashlight has been placed.
local AFTER_FLASHLIGHT = Enum.RenderPriority.Camera.Value + 3
local FAR = 400
-- The light around the player floats this far in front of them, in studs.
local GLOW_AHEAD = 4

local DustyAirController = {}

local FirstSight = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).FirstSight
-- 1 while the dust holds back, so people can see all the way down a corridor.
local isThin = false
local thinness = 0

-- Thin at once. It closes in slowly afterwards.
function DustyAirController.setThin(on: boolean)
	isThin = on
end

local function createEmitter(parent: Instance, texture: string): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture
	-- Only what light falls on can be seen.
	emitter.LightInfluence = 1
	emitter.LightEmission = 0
	emitter.Rate = 0
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Parent = parent
	return emitter
end

local function fadeInOut(opacity: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 1 - opacity),
		NumberSequenceKeypoint.new(0.75, 1 - opacity),
		NumberSequenceKeypoint.new(1, 1),
	})
end

function DustyAirController.Start()
	local cloud = Instance.new("Part")
	cloud.Name = "DustCloud"
	cloud.Anchored = true
	cloud.CanCollide = false
	cloud.CanQuery = false
	cloud.CanTouch = false
	cloud.Transparency = 1
	cloud.Size = Vector3.new(Config.Around, 8, Config.Around)
	cloud.Parent = Workspace

	local specks = createEmitter(cloud, "rbxasset://textures/particles/smoke_main.dds")
	specks.Size = NumberSequence.new(0.055, 0.055)
	specks.Transparency = fadeInOut(Config.SpeckOpacity)
	specks.Color = ColorSequence.new(Color3.fromRGB(196, 186, 164))
	specks.Lifetime = NumberRange.new(5, 9)
	specks.Speed = NumberRange.new(0.05, 0.35)
	specks.Acceleration = Vector3.new(0.02, -0.03, 0.01)

	local puffs = createEmitter(cloud, "rbxasset://textures/particles/smoke_main.dds")
	puffs.Size = NumberSequence.new(4, 7)
	puffs.Transparency = fadeInOut(Config.PuffOpacity)
	puffs.Color = ColorSequence.new(Color3.fromRGB(150, 142, 126))
	puffs.Lifetime = NumberRange.new(6, 10)
	puffs.Speed = NumberRange.new(0.1, 0.5)
	puffs.Rotation = NumberRange.new(0, 360)
	puffs.RotSpeed = NumberRange.new(-6, 6)

	-- The cone in front of this player's flashlight.
	local near, far = Instance.new("Attachment"), Instance.new("Attachment")
	near.Name, far.Name = "BeamNear", "BeamFar"
	near.Parent, far.Parent = cloud, cloud
	local cone = Instance.new("Beam")
	cone.Attachment0, cone.Attachment1 = near, far
	cone.Texture = "rbxasset://textures/particles/smoke_main.dds"
	cone.TextureMode = Enum.TextureMode.Stretch
	cone.TextureSpeed = 0.04
	cone.Width0, cone.Width1 = 0.5, 11
	cone.FaceCamera = true
	cone.LightEmission = 0.4
	cone.LightInfluence = 0
	cone.Color = ColorSequence.new(Color3.fromRGB(150, 138, 112))
	cone.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 1 - Config.BeamOpacity),
		NumberSequenceKeypoint.new(1, 1),
	})
	cone.Enabled = false
	cone.Parent = cloud

	local glow = Instance.new("Attachment")
	glow.Name = "Glow"
	glow.Position = Vector3.zero
	glow.Parent = cloud
	local bounce = Instance.new("PointLight")
	bounce.Color = Color3.fromRGB(255, 232, 196)
	bounce.Brightness = 0
	bounce.Range = Config.GlowRange
	bounce.Parent = glow

	local cold = Instance.new("ColorCorrectionEffect")
	cold.Name = "ColdFloor"
	cold.Enabled = false
	cold.Parent = Lighting

	-- Fog does nothing while there is an Atmosphere.
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	local clear = { start = Lighting.FogStart, finish = Lighting.FogEnd, color = Lighting.FogColor }
	local thickness = 0
	-- 0 without a flashlight, 1 with one.
	local lit = 0
	local wasDusty = false
	local glowAhead = GLOW_AHEAD
	local sightParams = RaycastParams.new()
	sightParams.FilterType = Enum.RaycastFilterType.Exclude

	RunService:BindToRenderStep("DustyAir", AFTER_FLASHLIGHT, function(deltaTime: number)
		local camera = Workspace.CurrentCamera
		local isDusty = HotelController.isInside() and camera.CFrame.Position.Y > Config.AboveHeight
		if isDusty ~= wasDusty then
			wasDusty = isDusty
			thickness = 0
			cold.Enabled = isDusty
			specks.Rate = if isDusty then Config.SpecksPerSecond else 0
			puffs.Rate = if isDusty then Config.PuffsPerSecond else 0
			if atmosphere then
				atmosphere.Parent = if isDusty then nil else Lighting
			end
			if not isDusty then
				specks:Clear()
				puffs:Clear()
				cone.Enabled = false
				bounce.Brightness = 0
				Lighting.FogStart, Lighting.FogEnd, Lighting.FogColor = clear.start, clear.finish, clear.color
			end
		end
		if not isDusty then
			return
		end
		thickness = math.min(thickness + deltaTime / Config.CloseIn, 1)
		local eased = 1 - (1 - thickness) ^ 3
		Lighting.FogStart = Config.FogStart
		thinness = if isThin then 1 else math.max(thinness - deltaTime / FirstSight.DustClosesIn, 0)
		Lighting.FogEnd = FAR + (Config.FogEnd - FAR) * eased
		Lighting.FogEnd += math.max(FirstSight.DustReach - Lighting.FogEnd, 0) * thinness ^ 2
		cold.TintColor = Color3.new(1, 1, 1):Lerp(Config.ColdTint, eased)
		cold.Saturation = Config.ColdSaturation * eased
		cold.Contrast = Config.ColdContrast * eased
		cloud.CFrame = CFrame.new(camera.CFrame.Position)

		local character = Eyes.get().Character
		local isLit = character ~= nil and character:GetAttribute("Flashlight") == true
		local taken = FlashlightController.getTaken()
		if taken ~= nil then
			isLit = taken
		end
		lit += ((if isLit then 1 else 0) - lit) * (1 - math.exp(-9 * deltaTime))
		Lighting.FogColor = Config.FogColor:Lerp(Config.LitFogColor, lit)
		bounce.Brightness = Config.GlowBrightness * lit
		cone.Enabled = isLit
		-- Never behind a wall that is close by, or the wall would stay dark.
		sightParams.FilterDescendantsInstances = if character then { character } else {}
		local ahead = Workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * GLOW_AHEAD * 1.5, sightParams)
		local free = if ahead then math.clamp(ahead.Distance - 1.5, 0, GLOW_AHEAD) else GLOW_AHEAD
		glowAhead += (free - glowAhead) * (1 - math.exp(-10 * deltaTime))
		glow.WorldPosition = camera.CFrame * Vector3.new(0, 0.3, -glowAhead)
		if isLit then
			near.WorldPosition = camera.CFrame * Vector3.new(0.35, -0.55, -1.2)
			far.WorldPosition = camera.CFrame * Vector3.new(0, 0, -Config.BeamLength)
		end
	end)
end

return DustyAirController
