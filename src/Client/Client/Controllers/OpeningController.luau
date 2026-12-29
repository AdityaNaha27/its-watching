--!strict
-- The opening, for this player: the bulb of the lift dying on the first blows
-- of the music, the night of the fire (OpeningStage), the news, the thirteenth
-- floor being erased, and the welcome. OpeningService says when to begin. The
-- view is theirs again before the doors open. Agreed with the overseer: it
-- cannot be skipped. Settings are in OpeningConfig.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("OpeningConfig"))
local HotelSounds = require(Client:WaitForChild("HotelSounds"))
local Interface = require(Client:WaitForChild("Interface"))
local OpeningStage = require(Client:WaitForChild("OpeningStage"))
local Theme = require(Client:WaitForChild("Theme"))
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local OpeningController = {}

local AFTER_EVERYTHING = Enum.RenderPriority.Last.Value
-- Pictures are four wide by three high.
local PICTURE = Vector2.new(1024, 768)

local screen: ScreenGui
local dark: Frame
local words: TextLabel
local title: TextLabel
local pictures: { [string]: ImageLabel } = {}
local wipes: { [string]: UIGradient } = {}
local music: Sound
local sounds: { [string]: Sound } = {}

local stage: OpeningStage.Stage? = nil
local isPlaying = false
local begun = 0
-- Things that happen once, such as sounds, and which of them have.
local cues: { { at: number, act: () -> () } } = {}
local nextCue = 1
local hidden: { ScreenGui } = {}
local bulb: { part: BasePart, light: Light, brightness: number, color: Color3 }? = nil
local normalView = 70

local function smooth(from: number, to: number, value: number): number
	local part = math.clamp((value - from) / (to - from), 0, 1)
	return part * part * (3 - 2 * part)
end

-- Pictures ------------------------------------------------------------------

local function createPicture(name: string, order: number, parent: Instance): ImageLabel
	local picture = Instance.new("ImageLabel")
	picture.Name = name
	picture.BackgroundTransparency = 1
	picture.Image = `rbxassetid://{(Config.Pictures :: any)[name]}`
	picture.ZIndex = order
	picture.Visible = false
	picture.Parent = parent
	pictures[name] = picture
	return picture
end

-- Lets a picture be wiped away from the left, or drawn in from there.
local function addWipe(name: string, isDrawnIn: boolean)
	local gradient = Instance.new("UIGradient")
	local first, last = if isDrawnIn then 0 else 1, if isDrawnIn then 1 else 0
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, first),
		NumberSequenceKeypoint.new(0.488, first),
		NumberSequenceKeypoint.new(0.512, last),
		NumberSequenceKeypoint.new(1, last),
	})
	gradient.Parent = pictures[name]
	wipes[name] = gradient
end

-- Where the edge of the wipe is, from 0 on the left to 1 on the right.
local function setWipe(name: string, edge: number)
	wipes[name].Offset = Vector2.new(edge - 0.5, 0)
end

-- Out of sight, but still drawn as a speck in the corner. A picture that is not
-- drawn takes a moment to arrive, and the cuts are too quick for that.
local function putAway()
	for _, picture in pictures do
		picture.AnchorPoint = Vector2.zero
		picture.Position = UDim2.fromOffset(0, 0)
		picture.Size = UDim2.fromOffset(3, 3)
		picture.ImageTransparency = 0.97
		picture.Visible = true
	end
end

-- The whole picture in the middle, black at the sides.
local function showWhole(name: string, zoom: number)
	local picture = pictures[name]
	local view = screen.AbsoluteSize
	local height = math.min(view.Y, view.X / PICTURE.X * PICTURE.Y) * zoom
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromScale(0.5, 0.5)
	picture.Size = UDim2.fromOffset(height * PICTURE.X / PICTURE.Y, height)
	picture.ImageTransparency = 0
end

-- As wide as the screen, with one height of the picture in the middle.
local function showWide(name: string, zoom: number, focus: number)
	local picture = pictures[name]
	local view = screen.AbsoluteSize
	local width = math.max(view.X, view.Y * PICTURE.X / PICTURE.Y) * zoom
	local height = width * PICTURE.Y / PICTURE.X
	local most = view.Y / 2 / height
	picture.AnchorPoint = Vector2.new(0.5, math.clamp(focus, most, 1 - most))
	picture.Position = UDim2.fromScale(0.5, 0.5)
	picture.Size = UDim2.fromOffset(width, height)
	picture.ImageTransparency = 0
end

-- The parts, each drawn from the clock alone ----------------------------------

-- The bulb over their heads flares on each blow, and is weaker after it.
local function dimLift(now: number)
	local level = if now < Config.Music.Blows[1] then 0.85 else 0
	for index, blow in Config.Music.Blows do
		if now >= blow then
			local left = 1 - (index - 1) / #Config.Music.Blows
			level = math.max(level, left * math.exp(-(now - blow) * 2.7))
		end
	end
	local lamp = bulb
	if lamp then
		lamp.light.Brightness = lamp.brightness * level * 2.4
		lamp.part.Color = Color3.fromRGB(30, 22, 14):Lerp(lamp.color, math.min(level, 1))
	end
	dark.BackgroundTransparency = math.clamp(level * 1.25, 0, 1)
end

local function drawNews(now: number)
	showWhole("News", 1 + 0.004 * (now - Config.News))
	local isFull = now >= Config.NewsLine
	if isFull then
		showWhole("NewsLine", 1 + 0.004 * (now - Config.News))
	end
	-- A tired screen: never quite steady.
	local light = smooth(0, 0.5, now - Config.News) * (0.95 + 0.07 * math.noise(now * 8, 3))
	for _, name in { "News", "NewsLine" } do
		pictures[name].ImageColor3 = Color3.new(light, light, light)
	end
end

local function drawPlan(now: number)
	local since = now - Config.Plan
	local zoom = 1.03 + 0.012 * since
	showWhole("PlanRubbed", zoom)
	showWhole("Plan", zoom)
	showWhole("PlanTwelve", zoom)
	-- Rubbed out from left to right, scrubbing up and down.
	local rubbed = math.clamp((since - 0.45) / 1.25, 0, 1)
	local edge = 0.355 + 0.32 * rubbed
	setWipe("Plan", if rubbed <= 0 then 0 elseif rubbed >= 1 then 1 else edge)
	local eraser = pictures.Eraser
	local plan = pictures.Plan
	eraser.AnchorPoint = Vector2.new(0.3, 0.6)
	eraser.ImageTransparency = if since > 0.1 and since < 2.15 then 0 else 1
	local away = smooth(1.75, 2.1, since)
	local x = edge + 0.02 + (1 - smooth(0.1, 0.45, since)) * 0.35 + away * 0.6
	local y = 0.165 + 0.055 * math.sin(rubbed * 50) - away * 0.2
	eraser.Position = UDim2.fromOffset(
		plan.AbsolutePosition.X - screen.AbsolutePosition.X + x * plan.AbsoluteSize.X,
		plan.AbsolutePosition.Y - screen.AbsolutePosition.Y + y * plan.AbsoluteSize.Y
	)
	eraser.Size = UDim2.fromOffset(plan.AbsoluteSize.X * 0.2, plan.AbsoluteSize.X * 0.2 * 311 / 441)
	eraser.Rotation = 6 * math.sin(rubbed * 50)
	-- Then twelve floors, in red.
	setWipe("PlanTwelve", math.clamp((since - 2.05) / 0.85, 0, 1) * 0.8)
end

local function drawPanel(now: number)
	local since = now - Config.Panel
	local slam = math.exp(-math.max(since - 1.9, 0) * 16) * (if since >= 1.9 then 1 else 0)
	local zoom = 1 + 0.012 * since + 0.03 * slam
	showWide("PanelHole", zoom, 0.33)
	if since >= 1.9 then
		showWide("PanelPlate", zoom, 0.33)
	end
	-- Unscrewed, and then it drops.
	local button = pictures.Button
	local panel = pictures.PanelHole
	local falls = math.max(since - 0.85, 0)
	button.AnchorPoint = Vector2.new(0.5, 0.5)
	button.ImageTransparency = if since < 1.9 then 0 else 1
	local scale = panel.AbsoluteSize.X / PICTURE.X
	button.Size = UDim2.fromOffset(200 * scale, 200 * scale)
	button.Rotation = -70 * smooth(0.15, 0.85, since) - 190 * falls
	button.Position = UDim2.fromOffset(
		panel.AbsolutePosition.X - screen.AbsolutePosition.X + (512 + 30 * falls) * scale,
		panel.AbsolutePosition.Y - screen.AbsolutePosition.Y + (146 + 1500 * falls ^ 2) * scale
	)
end

local function drawSign(now: number)
	local since = now - Config.Sign
	local zoom = 1 + 0.014 * since
	showWide("SignScraped", zoom, 0.4)
	showWide("Sign", zoom, 0.4)
	-- Scraped off in jerks.
	local part = math.clamp((since - 0.35) / 1.35, 0, 1)
	setWipe("Sign", if part <= 0 then 0 else 0.08 + 0.8 * (part + 0.035 * math.sin(part * 40)))
end

local function draw(now: number)
	putAway()
	words.TextTransparency = 1
	title.TextTransparency = 1
	if now < Config.Corridor then
		dimLift(now)
	elseif now < Config.News then
		local current = stage
		if current then
			local view, width = current.update(now)
			local camera = Workspace.CurrentCamera
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = view
			camera.FieldOfView = width
		end
		-- Out of the dark, and into it again under the smoke.
		local into = smooth(Config.Corridor, Config.Corridor + 0.8, now)
		local out = smooth(Config.News - 0.95, Config.News - 0.1, now)
		dark.BackgroundTransparency = into * (1 - out)
		if now > Config.WordsAt and now < Config.WordsUntil then
			words.TextTransparency = 1 - smooth(0, 0.12, now - Config.WordsAt) * (1 - smooth(-0.4, 0, now - Config.WordsUntil))
		end
	elseif now < Config.Welcome then
		dark.BackgroundTransparency = 0
		if now < Config.Plan then
			drawNews(now)
		elseif now < Config.Panel then
			drawPlan(now)
		elseif now < Config.Sign then
			drawPanel(now)
		elseif now < Config.Advert then
			drawSign(now)
		else
			showWhole("Advert", 1 + 0.006 * (now - Config.Advert))
		end
	else
		local since = now - Config.Welcome
		dark.BackgroundTransparency = 0
		title.TextTransparency = 1 - smooth(0, 0.3, since) * (1 - smooth(2.9, 3.7, since))
	end
end

-- Starting and stopping --------------------------------------------------------

local function hideScreens()
	for _, gui in Players.LocalPlayer:WaitForChild("PlayerGui"):GetChildren() do
		if gui:IsA("ScreenGui") and gui ~= screen and gui.Enabled and gui.DisplayOrder < screen.DisplayOrder and gui.DisplayOrder >= 0 then
			gui.Enabled = false
			table.insert(hidden, gui)
		end
	end
end

local function finish()
	if not isPlaying then
		return
	end
	isPlaying = false
	RunService:UnbindFromRenderStep("Opening")
	music:Stop()
	for _, sound in sounds do
		sound:Stop()
	end
	if stage then
		stage.destroy()
		stage = nil
	end
	for _, gui in hidden do
		gui.Enabled = true
	end
	table.clear(hidden)
	if bulb then
		bulb.light.Brightness = bulb.brightness
		bulb.part.Color = bulb.color
		bulb = nil
	end
	local camera = Workspace.CurrentCamera
	camera.FieldOfView = normalView
	local character = Players.LocalPlayer.Character
	if HotelController.isInside() and character then
		-- Facing the doors, which are about to open.
		local eyes = character:GetPivot().Position + Vector3.yAxis * 1.5
		camera.CFrame = CFrame.lookAt(eyes, eyes + Vector3.zAxis)
		camera.CameraType = Enum.CameraType.Custom
	end
	for _, picture in pictures do
		picture.Visible = false
	end
	words.TextTransparency = 1
	title.TextTransparency = 1
	-- The dark lifts on the lift.
	local lifts = os.clock()
	while not isPlaying and os.clock() - lifts < 0.9 do
		dark.BackgroundTransparency = smooth(0, 0.9, os.clock() - lifts)
		RunService.PreRender:Wait()
	end
	if not isPlaying then
		screen.Enabled = false
	end
end

local function start()
	if isPlaying or not HotelController.isInside() then
		return
	end
	isPlaying = true
	normalView = Workspace.CurrentCamera.FieldOfView
	nextCue = 1
	stage = OpeningStage.create()
	local cab = Workspace:FindFirstChild("Hotel") and (Workspace :: any).Hotel:FindFirstChild("Lift")
	local part = cab and cab:FindFirstChild("Bulb")
	local light = part and part:FindFirstChildOfClass("PointLight")
	if part and light then
		bulb = { part = part, light = light, brightness = light.Brightness, color = part.Color }
	end
	hideScreens()
	dark.BackgroundTransparency = 1
	screen.Enabled = true
	HotelAmbienceController.hush(Config.Seconds, 0.4)
	music.TimePosition = 0
	music.Volume = Config.Music.Volume
	music:Play()
	begun = os.clock()
	RunService:BindToRenderStep("Opening", AFTER_EVERYTHING, function()
		local now = os.clock() - begun
		while cues[nextCue] and now >= cues[nextCue].at do
			cues[nextCue].act()
			nextCue += 1
		end
		if now >= Config.Seconds then
			task.spawn(finish)
			return
		end
		draw(now)
	end)
end

local function playSound(name: string, volume: number)
	local sound = sounds[name]
	sound.Volume = (Config.Sounds :: any)[name].Volume * volume
	sound:Play()
end

local function addCue(at: number, act: () -> ())
	table.insert(cues, { at = at, act = act })
end

function OpeningController.Start()
	screen = Interface.createScreen("Opening", 60)
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Enabled = false
	dark = Instance.new("Frame")
	dark.Name = "Dark"
	dark.BackgroundColor3 = Color3.new()
	dark.BorderSizePixel = 0
	dark.Size = UDim2.fromScale(1, 1)
	-- Taps must not reach what is behind.
	dark.Active = true
	dark.Parent = screen
	for index, name in {
		"News", "NewsLine", "PlanRubbed", "Plan", "PlanTwelve", "Eraser", "PanelHole", "Button", "PanelPlate", "SignScraped", "Sign", "Advert",
	} do
		createPicture(name, index + 1, screen)
	end
	addWipe("Plan", false)
	addWipe("PlanTwelve", true)
	addWipe("Sign", false)

	local function addText(name: string, size: number, y: number, text: string): TextLabel
		local label = Interface.createText(name, size, Theme.Bone, screen)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, y)
		label.Size = UDim2.fromOffset(1600, 140)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextTransparency = 1
		label.ZIndex = 20
		label.Text = text
		Interface.scaleWithScreen(label, Theme.WindowMinScale)
		return label
	end
	words = addText("Words", 40, 0.84, Config.Words)
	title = addText("Title", 72, 0.5, Config.Title)

	music = Instance.new("Sound")
	music.Name = "OpeningMusic"
	music.SoundId = `rbxassetid://{Config.Music.Id}`
	music.Parent = SoundService
	for name, settings in Config.Sounds :: any do
		local sound = Instance.new("Sound")
		sound.Name = `Opening{name}`
		sound.SoundId = `rbxassetid://{settings.Id}`
		sound.Looped = settings.Looped
		sound.Parent = SoundService
		if settings.HighGain then
			local muffled = Instance.new("EqualizerSoundEffect")
			muffled.HighGain = settings.HighGain
			muffled.MidGain = settings.HighGain / 3
			muffled.LowGain = 0
			muffled.Parent = sound
		end
		sounds[name] = sound
	end

	addCue(Config.Tick, function()
		HotelSounds.play("Switch", SoundService)
	end)
	addCue(Config.Fire, function()
		playSound("Fire", 0.6)
		playSound("Rumble", 1)
	end)
	addCue(Config.Mother, function()
		sounds.Fire.Volume = Config.Sounds.Fire.Volume
	end)
	-- Everything stops dead for the news.
	addCue(Config.News, function()
		music:Stop()
		sounds.Fire:Stop()
		sounds.Rumble:Stop()
		playSound("City", 1)
	end)
	addCue(Config.Music.ReturnsAt, function()
		music:Play()
		music.TimePosition = Config.Music.ReturnsFrom
	end)
	addCue(Config.Plan, function()
		sounds.City:Stop()
	end)
	addCue(Config.Panel + 1.9, function()
		HotelSounds.play("LiftClunk", SoundService)
	end)

	-- Long before it is needed, so that nothing arrives late.
	task.spawn(function()
		local wanted: { any } = { music, ReplicatedStorage:WaitForChild("Assets"):WaitForChild("OpeningCorridor") }
		for _, picture in pictures do
			table.insert(wanted, picture)
		end
		for _, sound in sounds do
			table.insert(wanted, sound)
		end
		ContentProvider:PreloadAsync(wanted)
	end)

	local event = ReplicatedStorage:WaitForChild("OpeningEvent") :: RemoteEvent
	event.OnClientEvent:Connect(function(action: string)
		if action == "Play" then
			start()
		elseif action == "Stop" then
			finish()
		end
	end)
end

return OpeningController
