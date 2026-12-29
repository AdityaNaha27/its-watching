--!strict
-- The corridor of the thirteenth floor as it was, on the night of the fire. It
-- is a copy for this player only, far under the hotel. OpeningController says
-- what time it is, and everything here follows from that. People are only ever
-- dark shapes. Settings are in OpeningConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("OpeningConfig"))
local Woman = require(script.Parent:WaitForChild("Woman"))

export type Stage = {
	-- Moves everything to where it is at that second, and returns the view.
	update: (now: number) -> (CFrame, number),
	destroy: () -> (),
}
type Shape = { model: Model, place: (at: CFrame, steps: number) -> () }

local OpeningStage = {}

-- Where the copy lies, and how long the corridor is.
local ORIGIN = Vector3.new(0, -70, 0)
local NEAR_Z, FAR_Z = 947, 1020
local EYES = 4.5
-- Neon, so they stay flat and dark whatever light falls on them.
local DARK = Color3.fromRGB(5, 3, 2)
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function smooth(from: number, to: number, value: number): number
	local part = math.clamp((value - from) / (to - from), 0, 1)
	return part * part * (3 - 2 * part)
end

local function createPart(name: string, size: Vector3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = DARK
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

-- Rounded, so nobody looks like a doll.
local function createRound(name: string, size: Vector3, parent: Instance): Part
	local part = createPart(name, size, parent)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	return part
end

-- Someone running, all dark: the body the Woman in White still has, with the
-- ordinary arms people have. Everyone was asleep, so all wear long nightclothes,
-- and only the mother has long hair and holds out her arms.
local function createRunner(name: string, scale: number, girth: number, isMother: boolean, parent: Instance): Shape
	local woman = Woman.build(scale)
	local model = woman.model
	for _, item in model:GetDescendants() do
		if item:IsA("SurfaceAppearance") then
			item:Destroy()
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("MeshPart") then
			item.TextureID = ""
			item.Color = DARK
			item.Material = Enum.Material.Neon
			item.CastShadow = false
		end
	end
	-- WomanGlowController must not light anyone here.
	for _, tag in model:GetTags() do
		model:RemoveTag(tag)
	end
	model.Name = name
	for _, unwanted in { "ArmsSkin", if isMother then "" else "HairSkin" } do
		local item = model:FindFirstChild(unwanted)
		if item then
			item:Destroy()
		end
	end

	local thick = scale * (if isMother then 1 else 1.25)
	local arms = {}
	for side, letter in { [1] = "L", [-1] = "R" } do
		local function get(joint: string): Bone
			return model:FindFirstChild(joint .. letter, true) :: Bone
		end
		local upper, lower, hand = get("UpperArm"), get("LowerArm"), get("Hand")
		local function rod(joint: string, wide: number, long: number): Part
			local part = createPart(joint, Vector3.new(long * scale, wide * thick, wide * thick), model)
			part.Shape = Enum.PartType.Cylinder
			return part
		end
		table.insert(arms, {
			side = side,
			upper = upper,
			lower = lower,
			hand = hand,
			upperPart = rod("Upper", 0.31, 1.25),
			lowerPart = rod("Lower", 0.25, 1.23),
			elbow = createRound("Elbow", Vector3.one * 0.31 * thick, model),
			palm = createRound("Palm", Vector3.new(0.22 * thick, 0.32 * thick, 0.62 * scale), model),
		})
	end
	local head = model:FindFirstChild("Head", true) :: Bone
	-- The neighbours are not as thin as she is, or as long in the neck.
	local cap = if isMother then nil else createRound("ShortHair", Vector3.new(0.86, 0.84, 0.98) * scale, model)
	local trunk = if isMother then nil else createRound("Trunk", Vector3.new(1.3 * girth, 3, 0.9 * girth) * scale, model)
	local chest = model:FindFirstChild("Spine2", true) :: Bone
	local neck = model:FindFirstChild("Neck2", true) :: Bone
	model.Parent = parent

	return {
		model = model,
		place = function(at, steps)
			woman.moveTo(at)
			woman.setMotion({
				steps = steps,
				walk = 1,
				rock = 0,
				duck = 0,
				run = 1,
				open = if isMother then 0.75 else 0,
				scream = 0,
				turn = 0,
				tilt = 0,
				seconds = steps,
			})
			for _, arm in arms do
				if not isMother then
					-- Bent, and swinging against the legs.
					local swing = math.sin(steps * math.pi + (if arm.side > 0 then 0 else math.pi))
					local upper, lower = arm.upper.CFrame, arm.lower.CFrame
					arm.upper.CFrame = CFrame.new(upper.Position) * CFrame.Angles(math.rad(-2 - 32 * swing), 0, 0) * upper.Rotation
					arm.lower.CFrame = CFrame.new(lower.Position) * CFrame.Angles(0, math.rad((-68 + 14 * swing) * arm.side), 0) * lower.Rotation
				end
				local shoulder, elbow, wrist = arm.upper.WorldPosition, arm.lower.WorldPosition, arm.hand.WorldPosition
				local along = CFrame.Angles(0, math.pi / 2, 0)
				arm.upperPart.CFrame = CFrame.lookAt(shoulder:Lerp(elbow, 0.5), elbow) * along
				arm.lowerPart.CFrame = CFrame.lookAt(elbow:Lerp(wrist, 0.5), wrist) * along
				arm.elbow.Position = elbow
				arm.palm.CFrame = CFrame.lookAt(elbow:Lerp(wrist, 1.12), wrist + (wrist - elbow))
			end
			if cap and trunk then
				neck.CFrame = CFrame.new(neck.CFrame.Position * 0.8) * neck.CFrame.Rotation
				head.CFrame = CFrame.new(head.CFrame.Position * 0.8) * head.CFrame.Rotation
				cap.CFrame = head.WorldCFrame * CFrame.new(0, 0.1 * scale, 0.1 * scale)
				trunk.CFrame = chest.WorldCFrame * CFrame.new(0, -0.35 * scale, 0)
			end
		end,
	}
end

-- A clock whose numbers fall over, on the table in the corridor.
local function createClock(parent: Instance): (CFrame, (string, number) -> ())
	local at = CFrame.new(ORIGIN + Vector3.new(3.2, 3.42, 957.5)) * CFrame.Angles(0, math.rad(62), 0)
	local body = createPart("Clock", Vector3.new(1.75, 0.92, 0.62), parent)
	body.Color = Color3.fromRGB(116, 40, 28)
	body.Material = Enum.Material.SmoothPlastic
	body.CFrame = at
	local face = createPart("Face", Vector3.new(1.5, 0.68, 0.05), parent)
	face.Color = Color3.fromRGB(18, 16, 15)
	face.Material = Enum.Material.SmoothPlastic
	face.CFrame = at * CFrame.new(0, 0, -0.32)
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	-- Small, because letters grow no taller than 100 of these.
	surface.CanvasSize = Vector2.new(230, 104)
	surface.LightInfluence = 0.25
	surface.Parent = face
	local function addCard(name: string, x: number, width: number): TextLabel
		local card = Instance.new("TextLabel")
		card.Name = name
		card.AnchorPoint = Vector2.new(0.5, 0.5)
		card.Position = UDim2.fromScale(x, 0.5)
		card.Size = UDim2.fromScale(width, 0.84)
		card.BackgroundColor3 = Color3.fromRGB(38, 34, 31)
		card.BorderSizePixel = 0
		card.Font = Enum.Font.Oswald
		card.TextColor3 = Color3.fromRGB(240, 228, 200)
		card.TextScaled = true
		card.Parent = surface
		local split = Instance.new("Frame")
		split.AnchorPoint = Vector2.new(0, 0.5)
		split.Position = UDim2.fromScale(0, 0.5)
		split.Size = UDim2.new(1, 0, 0, 2)
		split.BackgroundColor3 = Color3.fromRGB(12, 10, 9)
		split.BorderSizePixel = 0
		split.ZIndex = 3
		split.Parent = card
		return card
	end
	addCard("Hour", 0.22, 0.3).Text = "1"
	local minutes = addCard("Minutes", 0.69, 0.52)
	-- The card that falls: the upper half, folding flat onto the lower one.
	local flap = Instance.new("Frame")
	flap.AnchorPoint = Vector2.new(0, 1)
	flap.Position = UDim2.fromScale(0, 0.5)
	flap.BackgroundColor3 = Color3.fromRGB(58, 52, 46)
	flap.BorderSizePixel = 0
	flap.ZIndex = 2
	flap.Parent = minutes
	return at, function(text: string, fallen: number)
		minutes.Text = text
		flap.Visible = fallen > 0 and fallen < 1
		flap.AnchorPoint = Vector2.new(0, if fallen < 0.5 then 1 else 0)
		flap.Size = UDim2.fromScale(1, 0.5 * math.abs(1 - 2 * fallen))
	end
end

local function createSmoke(parent: Instance): { ParticleEmitter }
	local emitters = {}
	for z = 958, FAR_Z, 10 do
		local source = createPart("Smoke", Vector3.new(6.5, 0.4, 8), parent)
		source.Transparency = 1
		source.Position = ORIGIN + Vector3.new(0, 8.4, z)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = SMOKE
		emitter.Color = ColorSequence.new(Color3.fromRGB(104, 56, 30), Color3.fromRGB(44, 25, 16))
		emitter.LightInfluence = 0
		emitter.LightEmission = 0
		emitter.Size = NumberSequence.new(3, 6)
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.62),
			NumberSequenceKeypoint.new(0.7, 0.72),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Lifetime = NumberRange.new(2.4, 3.6)
		emitter.Speed = NumberRange.new(0.4, 1.4)
		-- Towards the player, and sinking.
		emitter.Acceleration = Vector3.new(0, -0.12, -2.4)
		emitter.SpreadAngle = Vector2.new(60, 60)
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.RotSpeed = NumberRange.new(-22, 22)
		emitter.Rate = 0
		emitter.Shape = Enum.ParticleEmitterShape.Box
		emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		emitter.Parent = source
		table.insert(emitters, emitter)
	end
	return emitters
end

-- Loads the corridor and her shape ahead of time. Nothing here is seen yet.
function OpeningStage.create(): Stage
	local model = (ReplicatedStorage:WaitForChild("Assets"):WaitForChild("OpeningCorridor") :: Model):Clone()
	local lamps = {}
	for _, item in model:GetDescendants() do
		local part = item:FindFirstAncestorOfClass("Part")
		if item:IsA("PointLight") and part then
			table.insert(lamps, { part = part, light = item, brightness = item.Brightness, color = part.Color, z = part.Position.Z })
		end
	end
	-- The far ones fail first.
	table.sort(lamps, function(a, b)
		return a.z > b.z
	end)
	local clockAt, setClock = createClock(model)
	local smokes = createSmoke(model)

	-- The fire is behind the far end: a light, and glowing haze that people
	-- stand out against.
	local source = createPart("FireLight", Vector3.one, model)
	source.Transparency = 1
	source.Position = ORIGIN + Vector3.new(0, 3.4, FAR_Z - 3)
	local fire = Instance.new("PointLight")
	fire.Color = Color3.fromRGB(255, 122, 40)
	fire.Range = 60
	fire.Brightness = 0
	fire.Shadows = false
	fire.Parent = source
	local hazes = {}
	for index = 1, 7 do
		local haze = createPart("Haze", Vector3.new(8, 9, 0.1), model)
		haze.Material = Enum.Material.Neon
		haze.Position = ORIGIN + Vector3.new(0, 4.5, FAR_Z - 1 - (index - 1) * 6.5)
		haze.Color = Color3.fromRGB(255, 132, 42):Lerp(Color3.fromRGB(74, 30, 14), (index - 1) / 6)
		haze.Transparency = 1
		table.insert(hazes, haze)
	end

	local neighbours = {}
	for index, settings in Config.Neighbours do
		table.insert(neighbours, { settings = settings, shape = createRunner("Neighbour", settings[3] / Woman.Height * 1.06, if index % 2 == 0 then 0.92 else 1.1, false, model) })
	end
	local mother = createRunner("Mother", Config.MotherScale, 1, true, model)
	model.Parent = Workspace

	-- Away from the view until they run.
	local function show(shape: Shape, isShown: boolean)
		local wanted = if isShown then model else nil
		if shape.model.Parent ~= wanted then
			shape.model.Parent = wanted
		end
	end

	local stage = {} :: Stage
	function stage.update(now: number): (CFrame, number)
		-- The lights: all well, then going out one after another.
		local burning = smooth(Config.Fire, Config.News - 1.2, now)
		for index, lamp in lamps do
			local dies = Config.Fire + 0.1 + (index - 1) * 1.55
			local level = 1
			if now > dies then
				-- Two dips, never faster than twice a second.
				local since = now - dies
				level = if since < 0.12 then 0.25 elseif since < 0.6 then 0.75 elseif since < 0.75 then 0.15 elseif since < 1.2 then 0.5 else 0
			end
			lamp.light.Brightness = lamp.brightness * level
			lamp.part.Color = Color3.fromRGB(40, 30, 22):Lerp(lamp.color, level)
			lamp.part.Material = if level > 0.1 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		end
		local leaps = 0.82 + 0.3 * math.noise(now * 3.1, 2.7) + 0.16 * math.noise(now * 6.3, 9.1)
		local started = smooth(Config.Fire, Config.Fire + 0.25, now)
		fire.Brightness = started * (2.6 + 9 * burning) * leaps
		for index, haze in hazes do
			local part = smooth((index - 1) * 0.085, 0.3 + (index - 1) * 0.1, burning + 0.16 * started)
			haze.Transparency = 1 - part * (0.66 - 0.06 * index) * (0.9 + 0.2 * leaps)
		end
		for index, emitter in smokes do
			-- It reaches the near end last.
			local from = 1 - index / #smokes
			emitter.Rate = 16 * smooth(from * 0.55, from * 0.55 + 0.25, burning + 0.12 * started)
		end

		for _, neighbour in neighbours do
			local begins, side, _, speed = table.unpack(neighbour.settings)
			local travelled = (now - begins) * speed
			local z = FAR_Z - 8 - travelled
			show(neighbour.shape, now > begins and z > NEAR_Z - 3)
			if now > begins and z > NEAR_Z - 3 then
				local at = ORIGIN + Vector3.new(side + 0.25 * math.sin(travelled * 0.2), 0, z)
				neighbour.shape.place(CFrame.lookAt(at, at - Vector3.zAxis), travelled / 4.4)
			end
		end
		local gone = (now - Config.Mother) * Config.MotherSpeed
		local isRunning = now > Config.Mother and now < Config.News
		show(mother, isRunning)
		if isRunning then
			-- In from beside the view, and away down the middle.
			local at = ORIGIN + Vector3.new(-3.3 + 3.1 * smooth(0, 15, gone), 0, NEAR_Z + 4.6 + gone)
			mother.place(CFrame.lookAt(at, at + Vector3.new(0.12, 0, 1)), gone / 5.1)
		end

		local fallen = (now - Config.Tick) / 0.16
		setClock(if fallen >= 0.5 then "13" else "12", fallen)

		-- The view: slowly in, then the clock, then the corridor again.
		if now >= Config.Clock and now < Config.Fire then
			local closer = (now - Config.Clock) / (Config.Fire - Config.Clock)
			local eye = clockAt * Vector3.new(0.35 - 0.25 * closer, 0.28, -3 + 0.5 * closer)
			return CFrame.lookAt(eye, clockAt.Position), 42
		end
		local begun = if now < Config.Clock then Config.Corridor else Config.Fire
		local pushed = if now < Config.Clock then (now - begun) * 0.9 else 1.4 + (now - begun) * 0.35
		local jolt = if now >= Config.Fire then math.exp(-(now - Config.Fire) * 2.6) else 0
		local shake = Vector3.new(math.noise(now * 9, 1), math.noise(now * 9, 5), 0) * (0.5 * jolt + 0.09 * burning)
		local eye = ORIGIN + Vector3.new(0.2, EYES, NEAR_Z + 0.4 + pushed) + shake
		return CFrame.lookAt(eye, ORIGIN + Vector3.new(0, EYES - 0.5, FAR_Z) + shake * 6), 64
	end
	function stage.destroy()
		for _, neighbour in neighbours do
			neighbour.shape.model:Destroy()
		end
		mother.model:Destroy()
		model:Destroy()
	end
	return stage
end

return OpeningStage
