--!strict
-- Builds the picture on one security monitor: a small model of a hotel
-- corridor seen by a camera, with grain and a floor label over it. Everything
-- is made from parts and frames, so there are no images to upload.

local Flashing = require(script.Parent:WaitForChild("Flashing"))
local Theme = require(script.Parent:WaitForChild("Theme"))

export type Scene = {
	label: string,
	segments: number,
	-- Segments whose ceiling light still works.
	lights: { number },
	ending: "Lift" | "Window" | "Door" | "None",
	camera: CFrame,
	extra: ("Trolley" | "Chair")?,
	-- Doors where no door could be.
	wrong: boolean?,
}

export type Feed = {
	gui: SurfaceGui,
	view: ViewportFrame,
	camera: Camera,
	setLabel: (string) -> (),
	-- The words in the middle of a screen with no picture.
	setNotice: (string) -> (),
	showScene: (Scene) -> (),
	-- 0 is a clear picture, 1 is nothing but static.
	setStatic: (number) -> (),
	stepGrain: () -> (),
	setSlip: (number) -> (),
}

local SEGMENT = 5
local WIDTH = 7
local HEIGHT = 8
local STRIPS = 18
local PIXELS_PER_STUD = 130
local TINT = Color3.fromRGB(176, 206, 214)

local WALL = Color3.fromRGB(150, 128, 108)
local PANEL = Color3.fromRGB(84, 62, 50)
local CARPET = Color3.fromRGB(112, 60, 58)
local CEILING = Color3.fromRGB(140, 130, 118)
local DOOR = Color3.fromRGB(58, 42, 34)
local FRAME = Color3.fromRGB(176, 154, 130)

local SecurityFeed = {}

local random = Random.new()

local function brightnessAt(scene: Scene, segment: number): number
	local total = 0.14
	for _, light in scene.lights do
		total += 0.95 * math.exp(-math.abs(light - segment) / 0.85)
	end
	return math.min(total, 0.72)
end

local function addPart(parent: Instance, size: Vector3, frame: CFrame, color: Color3, light: number)
	local part = Instance.new("Part")
	part.Anchored = true
	part.Size = size
	part.CFrame = frame
	-- Old cameras barely see color.
	local grey = color.R * 0.35 + color.G * 0.5 + color.B * 0.15
	local faded = color:Lerp(Color3.new(grey, grey, grey), 0.8)
	part.Color = Color3.new(faded.R * light, faded.G * light, faded.B * light)
	part.Material = Enum.Material.SmoothPlastic
	part.Parent = parent
end

-- A door lying flat against a surface. `base` is the foot of the door, with
-- its up vector along the door and its look vector out into the corridor.
local function addDoor(parent: Instance, base: CFrame, light: number)
	addPart(parent, Vector3.new(2.9, 6, 0.12), base * CFrame.new(0, 3, 0), FRAME, light)
	addPart(parent, Vector3.new(2.3, 5.6, 0.2), base * CFrame.new(0, 2.8, 0), DOOR, light)
	addPart(parent, Vector3.new(0.7, 0.4, 0.3), base * CFrame.new(0, 4.5, 0), FRAME, light)
end

local function buildCorridor(scene: Scene): Model
	local model = Instance.new("Model")
	local half = WIDTH / 2

	for segment = 1, scene.segments do
		local z = -(segment - 0.5) * SEGMENT
		local light = brightnessAt(scene, segment)
		addPart(model, Vector3.new(WIDTH, 0.2, SEGMENT), CFrame.new(0, -0.1, z), PANEL, light)
		addPart(model, Vector3.new(WIDTH - 2.4, 0.1, SEGMENT), CFrame.new(0, 0.05, z), CARPET, light)
		addPart(model, Vector3.new(WIDTH, 0.2, SEGMENT), CFrame.new(0, HEIGHT + 0.1, z), CEILING, light * 0.8)
		for side = -1, 1, 2 do
			addPart(model, Vector3.new(0.2, HEIGHT, SEGMENT), CFrame.new(side * (half + 0.1), HEIGHT / 2, z), WALL, light)
			addPart(model, Vector3.new(0.3, 2.4, SEGMENT), CFrame.new(side * half, 1.2, z), PANEL, light)
			if scene.wrong or (segment + (side + 1) / 2) % 2 == 0 then
				local facing = CFrame.Angles(0, side * math.pi / 2, 0)
				addDoor(model, CFrame.new(side * (half - 0.12), 0, z) * facing, light)
			end
		end
		if table.find(scene.lights, segment) then
			addPart(model, Vector3.new(2.2, 0.1, 0.8), CFrame.new(0, HEIGHT - 0.05, z), Color3.new(1, 1, 1), 1)
		end
		if scene.wrong then
			-- Doors in the floor and the ceiling.
			addDoor(model, CFrame.new(0, 0.2, z + 2.4) * CFrame.Angles(-math.pi / 2, 0, 0), light)
			addDoor(model, CFrame.new(0, HEIGHT - 0.2, z - 2.4) * CFrame.Angles(math.pi / 2, 0, 0), light)
		end
	end

	local endZ = -scene.segments * SEGMENT
	local endLight = brightnessAt(scene, scene.segments)
	if scene.ending ~= "None" then
		addPart(model, Vector3.new(WIDTH, HEIGHT, 0.2), CFrame.new(0, HEIGHT / 2, endZ), WALL, endLight)
	end
	if scene.ending == "Lift" then
		addPart(model, Vector3.new(4.6, 6.8, 0.3), CFrame.new(0, 3.4, endZ), PANEL, endLight)
		addPart(model, Vector3.new(1.9, 6.2, 0.4), CFrame.new(-1, 3.1, endZ), CEILING, endLight)
		addPart(model, Vector3.new(1.9, 6.2, 0.4), CFrame.new(1, 3.1, endZ), CEILING, endLight)
	elseif scene.ending == "Window" then
		addPart(model, Vector3.new(3, 4, 0.3), CFrame.new(0, 4.4, endZ), FRAME, endLight)
		addPart(model, Vector3.new(1.2, 3.6, 0.4), CFrame.new(-0.7, 4.4, endZ), TINT, 0.6)
		addPart(model, Vector3.new(1.2, 3.6, 0.4), CFrame.new(0.7, 4.4, endZ), TINT, 0.6)
	elseif scene.ending == "Door" then
		addDoor(model, CFrame.new(0, 0, endZ + 0.2), endLight)
	end

	if scene.extra == "Trolley" then
		local light = brightnessAt(scene, 3)
		addPart(model, Vector3.new(1.6, 0.2, 3), CFrame.new(1.9, 3.2, -12), FRAME, light)
		addPart(model, Vector3.new(1.6, 0.2, 3), CFrame.new(1.9, 0.9, -12), FRAME, light)
		addPart(model, Vector3.new(1.3, 1.1, 2), CFrame.new(1.9, 3.8, -12), CEILING, light)
		for _, corner in { Vector3.new(1.2, 0, 1.4), Vector3.new(2.6, 0, 1.4), Vector3.new(1.2, 0, -1.4), Vector3.new(2.6, 0, -1.4) } do
			addPart(model, Vector3.new(0.15, 3.4, 0.15), CFrame.new(corner.X, 1.7, -12 + corner.Z), PANEL, light)
		end
	elseif scene.extra == "Chair" then
		-- A single chair in the middle of the corridor, facing the camera.
		local light = brightnessAt(scene, 3)
		addPart(model, Vector3.new(1.7, 0.25, 1.7), CFrame.new(0, 1.8, -13), DOOR, light)
		addPart(model, Vector3.new(1.7, 2.4, 0.25), CFrame.new(0, 3.1, -13.8), DOOR, light)
		for x = -1, 1, 2 do
			for z = -1, 1, 2 do
				addPart(model, Vector3.new(0.2, 1.8, 0.2), CFrame.new(x * 0.7, 0.9, -13 + z * 0.7), DOOR, light)
			end
		end
	end

	return model
end

local function randomGrain(): NumberSequence
	local points = {}
	for index = 0, 19 do
		table.insert(points, NumberSequenceKeypoint.new(index / 19, random:NextNumber() ^ 0.6))
	end
	return NumberSequence.new(points)
end

function SecurityFeed.new(monitor: BasePart, parent: Instance, name: string?): Feed
	local gui = Instance.new("SurfaceGui")
	gui.Name = name or "Feed"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.Brightness = 1.7
	gui.ResetOnSpawn = false
	gui.ClipsDescendants = true

	local screen = Instance.new("Frame")
	screen.Name = "Screen"
	screen.BorderSizePixel = 0
	screen.ClipsDescendants = true
	screen.BackgroundColor3 = Color3.fromRGB(7, 10, 12)
	screen.AnchorPoint = Vector2.new(0.5, 0.5)
	screen.Position = UDim2.fromScale(0.5, 0.48)
	screen.Size = UDim2.fromScale(0.88, 0.84)
	screen.Parent = gui

	-- Drawn over the edge of the picture to round its corners like old glass.
	local bezel = Instance.new("Frame")
	bezel.BackgroundTransparency = 1
	bezel.AnchorPoint = screen.AnchorPoint
	bezel.Position = screen.Position
	bezel.Size = screen.Size
	bezel.ZIndex = 5
	bezel.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 26)
	corner.Parent = bezel
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(16, 14, 13)
	stroke.Thickness = 12
	stroke.Parent = bezel

	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.Ambient = Color3.fromRGB(235, 235, 235)
	view.LightColor = Color3.fromRGB(110, 110, 110)
	view.LightDirection = Vector3.new(0.3, -1, -0.6)
	view.ImageColor3 = TINT
	view.Parent = screen
	local camera = Instance.new("Camera")
	camera.FieldOfView = 68
	camera.Parent = view
	view.CurrentCamera = camera

	local strips: { { frame: Frame, gradient: UIGradient } } = {}
	for index = 1, STRIPS do
		local frame = Instance.new("Frame")
		frame.BorderSizePixel = 0
		frame.BackgroundColor3 = TINT
		frame.Position = UDim2.fromScale(-0.25, (index - 1) / STRIPS)
		frame.Size = UDim2.fromScale(1.5, 1 / STRIPS)
		frame.ZIndex = 2
		local gradient = Instance.new("UIGradient")
		gradient.Transparency = randomGrain()
		gradient.Parent = frame
		frame.Parent = screen
		table.insert(strips, { frame = frame, gradient = gradient })
	end

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Theme.Font
	label.TextColor3 = TINT
	label.TextSize = 26
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Position = UDim2.fromScale(0.07, 0.05)
	label.Size = UDim2.fromScale(0.8, 0.14)
	label.ZIndex = 3
	label.Parent = screen

	local notice = label:Clone()
	notice.Text = ""
	notice.TextSize = 34
	notice.TextXAlignment = Enum.TextXAlignment.Center
	notice.Position = UDim2.fromScale(0, 0.4)
	notice.Size = UDim2.fromScale(1, 0.2)
	notice.Parent = screen

	local model: Model? = nil
	-- The view inside is only drawn when the screen belongs to the player's
	-- interface, so it is attached to the monitor instead of placed in it.
	gui.Adornee = monitor
	gui.Parent = parent

	local feed = { gui = gui, view = view, camera = camera }

	function feed.setLabel(text: string)
		label.Text = text
	end

	function feed.setNotice(text: string)
		notice.Text = text
	end

	function feed.showScene(scene: Scene)
		if model then
			model:Destroy()
		end
		local built = buildCorridor(scene)
		built.Parent = view
		model = built
		camera.CFrame = scene.camera
		label.Text = scene.label
	end

	function feed.setStatic(amount: number)
		if Flashing.isReduced() then
			amount *= Flashing.StaticLeft
		end
		for _, strip in strips do
			strip.frame.BackgroundTransparency = 0.86 - amount * 0.46
		end
		view.ImageTransparency = amount * 0.9
	end

	function feed.stepGrain()
		-- The grain stays, but it holds still.
		if Flashing.isReduced() then
			return
		end
		for _, strip in strips do
			strip.gradient.Offset = Vector2.new(random:NextNumber(-0.25, 0.25), 0)
		end
	end

	function feed.setSlip(amount: number)
		view.Position = UDim2.fromScale(amount, 0)
	end

	feed.setStatic(0)
	return feed
end

return SecurityFeed
