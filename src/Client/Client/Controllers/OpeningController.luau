--!strict
-- The opening, for this player: the night of the fire as a comic, the news, the
-- thirteenth floor being erased, and the welcome. OpeningService says when to
-- begin. The view is theirs again before the doors open. Agreed with the
-- overseer: it cannot be skipped. Settings are in OpeningConfig.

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
local Theme = require(Client:WaitForChild("Theme"))
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local Flashing = require(script.Parent.Parent:WaitForChild("Flashing"))

local OpeningController = {}

local AFTER_EVERYTHING = Enum.RenderPriority.Last.Value
-- Pictures are four wide by three high, the poster is wider.
local PICTURE = Vector2.new(1024, 768)
local POSTER = Vector2.new(1024, 607)
local PAGE = Vector2.new(1920, 1080)
local INK, CREAM = Color3.fromRGB(22, 14, 12), Color3.fromRGB(240, 226, 192)
-- Sounds start silently this much early, to be in the right place in time.
local LEAD = 0.4

type Voice = { sound: Sound, at: number, from: number, volume: { { number } }, ends: number, hasStarted: boolean, isPlaced: boolean }
type Piece = { object: GuiObject, at: number, middle: Vector2, size: Vector2, turn: number, soft: number?, fade: (number) -> () }

local screen: ScreenGui
local dark: Frame
local title: TextLabel
local pictures: { [string]: ImageLabel } = {}
local wipes: { [string]: UIGradient } = {}
local voices: { Voice } = {}
-- The comic: a frame for each page, and what lies on it.
local pages: { { frame: Frame, pieces: { Piece } } } = {}

local isPlaying = false
local begun = 0
-- Things that happen once, such as sounds, and which of them have.
local cues: { { at: number, act: () -> () } } = {}
local nextCue = 1
local hidden: { ScreenGui } = {}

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
		if picture.Parent ~= screen then
			continue
		end
		picture.AnchorPoint = Vector2.zero
		picture.Position = UDim2.fromOffset(0, 0)
		picture.Size = UDim2.fromOffset(3, 3)
		picture.ImageTransparency = 0.97
		picture.Visible = true
	end
end

-- The whole picture in the middle, black at the sides.
local function showWhole(name: string, zoom: number, shape: Vector2?)
	local picture = pictures[name]
	local view = screen.AbsoluteSize
	local across = shape or PICTURE
	local height = math.min(view.Y, view.X / across.X * across.Y) * zoom
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.Position = UDim2.fromScale(0.5, 0.5)
	picture.Size = UDim2.fromOffset(height * across.X / across.Y, height)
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

-- Shakes that die away after each of these moments.
-- Small and slow for her fists, because four in a row at full strength made the
-- bright picture flicker too fast to be safe.
local function shake(now: number, moments: { number }, amount: number, pace: number): number
	local sum = 0
	if Flashing.isReduced() then
		return sum
	end
	for _, moment in moments do
		if now >= moment then
			sum += amount * math.exp(-(now - moment) * 15) * math.sin((now - moment) * pace)
		end
	end
	return sum
end

-- One page of the comic, seen from `zoom` with this point of it in the middle.
local function drawPage(index: number, now: number, at: Vector2, zoom: number)
	local page = pages[index]
	local view = screen.AbsoluteSize
	local scale = math.min(view.X / PAGE.X, view.Y / PAGE.Y) * zoom
	page.frame.Position = UDim2.fromOffset(view.X / 2 - at.X * scale, view.Y / 2 - at.Y * scale)
	page.frame.Size = UDim2.fromOffset(PAGE.X * scale, PAGE.Y * scale)
	for _, piece in page.pieces do
		local since = now - piece.at
		if since < 0 then
			piece.fade(1)
			continue
		end
		local size, turn = 1, 0
		if piece.soft then
			piece.fade(1 - smooth(0, piece.soft, since))
			size = 1.035 - 0.035 * smooth(0, piece.soft * 1.5, since)
		else
			piece.fade(1 - math.min(since / 0.05 + 0.35, 1))
			size = 1 + 0.2 * math.exp(-since * 15)
			turn = 1.4 * math.exp(-since * 15)
		end
		piece.object.Size = UDim2.fromScale(piece.size.X / PAGE.X * size, piece.size.Y / PAGE.Y * size)
		piece.object.Rotation = piece.turn - turn
	end
end

-- Fades every panel of a page but one. Captions said aloud stay.
local function sink(index: number, kept: string, gone: number)
	if gone <= 0 then
		return
	end
	for _, piece in pages[index].pieces do
		if piece.object.Name ~= kept and not (index == 2 and piece.object.Name == "Caption") then
			piece.fade(gone)
		end
	end
end

local function drawComic(now: number)
	local isFirst = now < Config.Fire
	pages[1].frame.Visible = isFirst
	pages[2].frame.Visible = not isFirst
	if isFirst then
		pictures.ClockThirteen.ImageTransparency = if now >= Config.Tick then 0 else 1
		-- Closer and closer to the clock.
		local near = smooth(Config.Clock, Config.Clock + 1.3, now)
		local zoom = 0.955 + 0.006 * now
		zoom += (2 - zoom + 0.06 * math.max(now - Config.Clock - 1.2, 0)) * near
		drawPage(1, now, Vector2.new(960 + 316.5 * near, 540 + 215.4 * near), zoom)
		-- Everything but the clock sinks into the dark. So many bright windows
		-- rushing past would flicker too fast to be safe.
		sink(1, "ClockTwelve", smooth(Config.Clock - 0.45, Config.Clock + 0.2, now))
	else
		-- Closer to her, until the news cuts it off.
		local near = math.clamp((now - Config.Mother - 0.5) / (Config.News - Config.Mother - 0.5), 0, 1) ^ 1.7
		local knocks = { Config.Words + 0.04, Config.Words + 0.24, Config.Words + 0.43, Config.Words + 0.61 }
		local slams = { Config.Fire, Config.Fire + 2, Config.Mother, Config.Words }
		drawPage(2, now, Vector2.new(
			960 + 220 * near + shake(now, knocks, 1.5, 40),
			540 + 5 * near + shake(now, slams, 9, 70) + shake(now, knocks, 5, 24)
		), 0.965 + 0.004 * (now - Config.Fire) + 0.3 * near)
		sink(2, "Mother", smooth(Config.Words - 0.2, Config.Words + 0.6, now))
	end
end

local function drawNews(now: number)
	showWhole("News", 1 + 0.004 * (now - Config.News))
	local isFull = now >= Config.NewsLine
	if isFull then
		showWhole("NewsLine", 1 + 0.004 * (now - Config.News))
	end
	-- A tired screen: never quite steady.
	local light = (0.95 + 0.07 * math.noise(now * 8, 3))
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
	title.TextTransparency = 1
	-- The light in the lift goes, once.
	dark.BackgroundTransparency = 1 - smooth(0, 0.5, now)
	if now < Config.News then
		drawComic(now)
		return
	end
	pages[1].frame.Visible = false
	pages[2].frame.Visible = false
	if now < Config.Plan then
		drawNews(now)
	elseif now < Config.Panel then
		drawPlan(now)
	elseif now < Config.Sign then
		drawPanel(now)
	elseif now < Config.Advert then
		drawSign(now)
	elseif now < Config.Welcome then
		local since = now - Config.Advert
		showWhole("Advert", 1 + 0.012 * since + 0.1 * math.exp(-since * 13), POSTER)
		pictures.Advert.ImageTransparency = smooth(Config.AdvertFades, Config.Welcome - 0.25, now)
	else
		local since = now - Config.Welcome
		title.TextTransparency = 1 - smooth(0, 0.3, since) * (1 - smooth(2.9, 3.7, since))
	end
end

-- How loud something is, from its list of moments.
local function getVolume(moments: { { number } }, now: number): number
	for index = #moments, 1, -1 do
		local moment = moments[index]
		if now >= moment[1] then
			local after = moments[index + 1]
			if not after then
				return moment[2]
			end
			return moment[2] + (after[2] - moment[2]) * (now - moment[1]) / (after[1] - moment[1])
		end
	end
	return 0
end

local function playVoices(now: number)
	for _, voice in voices do
		local sound = voice.sound
		if now >= voice.ends then
			if sound.IsPlaying then
				sound:Stop()
			end
			continue
		end
		local wanted = voice.from + now - voice.at
		if not voice.hasStarted then
			if now < voice.at - LEAD or wanted < 0 then
				continue
			end
			voice.hasStarted = true
			sound.Volume = 0
			sound:Play()
			sound.TimePosition = wanted
		elseif not sound.Looped then
			-- A sound can start late. It is put right once before it is heard, and
			-- after that only if it is badly wrong.
			local isDue = not voice.isPlaced and now >= voice.at - 0.12
			local wrong = math.abs(sound.TimePosition - wanted)
			if sound.IsLoaded and sound.IsPlaying and (isDue and wrong > 0.03 or wrong > 0.2) then
				sound.TimePosition = wanted
			end
			voice.isPlaced = voice.isPlaced or isDue
		end
		sound.Volume = if now >= voice.at then getVolume(voice.volume, now) else 0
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
	for _, voice in voices do
		voice.sound:Stop()
	end
	for _, page in pages do
		page.frame.Visible = false
	end
	for _, gui in hidden do
		gui.Enabled = true
	end
	table.clear(hidden)
	local camera = Workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	if HotelController.isInside() and character then
		-- Facing the doors, which are about to open.
		local eyes = character:GetPivot().Position + Vector3.yAxis * 1.5
		camera.CFrame = CFrame.lookAt(eyes, eyes + Vector3.zAxis)
		camera.CameraType = Enum.CameraType.Custom
	end
	for _, picture in pictures do
		-- The panels of the comic are hidden by their page, and are needed again.
		if picture.Parent == screen then
			picture.Visible = false
		end
	end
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
	nextCue = 1
	hideScreens()
	dark.BackgroundTransparency = 1
	screen.Enabled = true
	HotelAmbienceController.hush(Config.Seconds, 0.4)
	for _, voice in voices do
		voice.hasStarted = false
		voice.isPlaced = false
	end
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
		playVoices(now)
		draw(now)
	end)
end

-- Panels and captions, laid out on their page.
local function createPages()
	for index, panels in Config.Pages do
		local frame = Instance.new("Frame")
		frame.Name = `Page{index}`
		frame.BackgroundTransparency = 1
		frame.ZIndex = 2
		frame.Visible = false
		frame.Parent = screen
		local pieces: { Piece } = {}
		local function place(object: GuiObject, middle: Vector2)
			object.AnchorPoint = Vector2.new(0.5, 0.5)
			object.Position = UDim2.fromScale(middle.X / PAGE.X, middle.Y / PAGE.Y)
		end
		for order, panel in panels :: any do
			local box = panel.Box
			local picture = createPicture(panel.Name, order, frame)
			local middle = Vector2.new(box[1] + box[3] / 2, box[2] + box[4] / 2)
			picture.Visible = true
			place(picture, middle)
			table.insert(pieces, {
				object = picture, at = panel.At, middle = middle, size = Vector2.new(box[3], box[4]), turn = 0, soft = panel.Soft,
				fade = function(hidden)
					picture.ImageTransparency = hidden
				end,
			})
			if panel.Name == "ClockTwelve" then
				-- The next minute lies over it, ready.
				local after = createPicture("ClockThirteen", order + 1, picture)
				after.Size = UDim2.fromScale(1, 1)
				after.ImageTransparency = 1
				after.Visible = true
			end
		end
		for _, caption in Config.Captions :: any do
			if caption.Page ~= index then
				continue
			end
			local label = Instance.new("TextLabel")
			label.Name = "Caption"
			label.BackgroundColor3 = CREAM
			label.BorderSizePixel = 0
			label.Font = Theme.Font
			label.Text = caption.Text
			label.TextColor3 = if caption.IsLoud then Color3.fromRGB(120, 14, 12) else INK
			label.TextScaled = true
			label.ZIndex = 10
			local margin = Instance.new("UIPadding")
			margin.PaddingTop = UDim.new(0.2, 0)
			margin.PaddingBottom = UDim.new(0.16, 0)
			margin.PaddingLeft = UDim.new(0.03, 0)
			margin.PaddingRight = UDim.new(0.03, 0)
			margin.Parent = label
			local edge = Instance.new("UIStroke")
			edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			edge.Color = INK
			edge.Thickness = 2
			edge.LineJoinMode = Enum.LineJoinMode.Miter
			edge.Parent = label
			label.Parent = frame
			local middle = Vector2.new(caption.Middle[1], caption.Middle[2])
			place(label, middle)
			table.insert(pieces, {
				object = label, at = caption.At, middle = middle, size = Vector2.new(caption.Size[1], caption.Size[2]), turn = caption.Turn, soft = caption.Soft,
				fade = function(hidden)
					label.BackgroundTransparency = hidden
					label.TextTransparency = hidden
					edge.Transparency = hidden
				end,
			})
		end
		pages[index] = { frame = frame, pieces = pieces }
	end
end

local function createVoices()
	local folder = Instance.new("Folder")
	folder.Name = "Opening"
	folder.Parent = SoundService
	for index, settings in Config.Voices :: any do
		local sound = Instance.new("Sound")
		sound.Name = `Voice{index}`
		sound.SoundId = `rbxassetid://{settings.Id}`
		sound.Looped = settings.Looped == true
		sound.Volume = 0
		sound.Parent = folder
		if settings.HighGain then
			local muffled = Instance.new("EqualizerSoundEffect")
			muffled.HighGain = settings.HighGain
			muffled.MidGain = settings.HighGain / 3
			muffled.LowGain = 0
			muffled.Parent = sound
		end
		table.insert(voices, {
			sound = sound, at = settings.At, from = settings.From, volume = settings.Volume,
			ends = settings.Volume[#settings.Volume][1], hasStarted = false, isPlaced = false,
		})
	end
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
	title = addText("Title", 72, 0.5, Config.Title)

	createPages()
	createVoices()

	addCue(Config.Tick, function()
		HotelSounds.play("Switch", SoundService)
	end)
	addCue(Config.Panel + 1.9, function()
		HotelSounds.play("LiftClunk", SoundService)
	end)

	-- Long before it is needed, so that nothing arrives late.
	task.spawn(function()
		local wanted: { any } = {}
		for _, picture in pictures do
			table.insert(wanted, picture)
		end
		for _, voice in voices do
			table.insert(wanted, voice.sound)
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
