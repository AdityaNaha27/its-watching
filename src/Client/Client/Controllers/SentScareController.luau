--!strict
-- The jumpscare that a teammate has paid for, on this player's own screen. Their
-- view is borrowed for a moment: everything is dark and silent, a flashlight
-- stutters on, and the Observer is right there. Then his face, his scream, and
-- who sent him. He stands in a black box far above the hotel, so it looks the
-- same wherever they are, even inside a wardrobe. Nothing happens to them in the
-- hotel. SentScareService says when. Settings are under SentScare in ScareConfig.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("ScareConfig")).SentScare
local Torch = require(Shared:WaitForChild("HotelConfig")).Flashlight
local Flashing = require(Client:WaitForChild("Flashing"))
local HotelSounds = require(Client:WaitForChild("HotelSounds"))
local Interface = require(Client:WaitForChild("Interface"))
local MusicDuck = require(Client:WaitForChild("MusicDuck"))
local Observer = require(Client:WaitForChild("Observer"))
local ObserverPoses = require(Client:WaitForChild("ObserverPoses"))
local ObserverScream = require(Client:WaitForChild("ObserverScream"))
local Theme = require(Client:WaitForChild("Theme"))
local HotelAmbienceController = require(script.Parent:WaitForChild("HotelAmbienceController"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local SentScareController = {}

local STAGE = CFrame.new(0, 2400, 0)
local BOX = 70
local FIRST, LAST = Enum.RenderPriority.First.Value, Enum.RenderPriority.Last.Value
local BLACK_AT = Config.LungeAt + Config.ScreamSeconds
local OVER_AT = BLACK_AT + Config.BlackSeconds + Config.FadeSeconds

local screen: ScreenGui
local cover: Frame
local line: TextLabel

local stage: Folder? = nil
local him: Observer.Observer? = nil
local scream: ObserverScream.Scream? = nil
local lights: { { light: SpotLight, brightness: number } } = {}
local lamp: BasePart? = nil
local hidden: { ScreenGui } = {}
-- Where they were really looking, while the view is borrowed.
local ownView: CFrame? = nil
local ownFieldOfView = 70
-- Goes up with every scare and when one is cut short.
local current = 0

local function smooth(from: number, to: number, value: number): number
	local part = math.clamp((value - from) / (to - from), 0, 1)
	return part * part * (3 - 2 * part)
end

local function makePart(name: string, size: Vector3, at: CFrame, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Color = Color3.new()
	-- Black whatever shines on it.
	part.Material = Enum.Material.Neon
	part.Size = size
	part.CFrame = at
	part.Parent = parent
	return part
end

local function build()
	local folder = Instance.new("Folder")
	folder.Name = "SentScare"
	for _, side in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
		for way = -1, 1, 2 do
			makePart("Dark", Vector3.one * BOX - side * (BOX - 1), STAGE * CFrame.new(side * way * BOX / 2), folder)
		end
	end
	local held = makePart("Lamp", Vector3.one * 0.1, STAGE, folder)
	held.Transparency = 1
	lamp = held
	table.clear(lights)
	for _, settings in Torch.Lights do
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Front
		light.Color = settings.Color
		light.Angle = settings.Angle
		light.Range = settings.Range
		light.Shadows = (settings :: any).Shadows == true
		light.Brightness = 0
		light.Parent = held
		table.insert(lights, { light = light, brightness = settings.Brightness })
	end
	local observer = Observer.build(STAGE, false)
	observer.model.Parent = folder
	him = observer
	folder.Parent = Workspace
	stage = folder
end

local function giveBackView()
	local camera = Workspace.CurrentCamera
	if ownView then
		camera.CFrame = ownView
		camera.FieldOfView = ownFieldOfView
		ownView = nil
	end
end

local function clear()
	current += 1
	RunService:UnbindFromRenderStep("SentScareReturn")
	RunService:UnbindFromRenderStep("SentScare")
	giveBackView()
	if him then
		him.destroy()
		him = nil
	end
	if stage then
		stage:Destroy()
		stage = nil
	end
	if scream then
		scream.destroy()
		scream = nil
	end
	for _, gui in hidden do
		gui.Enabled = true
	end
	table.clear(hidden)
	cover.Active = false
	screen.Enabled = false
end

local function isLit(seconds: number): boolean
	local since = seconds - Config.LightAt
	if Flashing.isReduced() then
		return since >= 0
	end
	for _, flicker in Config.Flickers do
		if since >= flicker.From and since < flicker.To then
			return true
		end
	end
	return false
end

-- One picture of him, so many seconds in.
local function draw(observer: Observer.Observer, seconds: number)
	local lunge = math.clamp((seconds - Config.LungeAt) / Config.LungeSeconds, 0, 1) ^ 1.6
	local screamed = seconds - Config.LungeAt - Config.LungeSeconds * 0.5
	local open = math.clamp(screamed / 0.12, 0, 1)
	-- His head tips over while he looks, and rolls the other way as he screams.
	local tilt = 0.25 + 0.5 * smooth(Config.LightAt, Config.LungeAt, seconds)
	tilt += (-0.45 - tilt) * smooth(0.08, 0.6, screamed)
	local shake = if open > 0 then math.noise(seconds * 19, 3.3) * 0.07 else 0
	observer.setPose(ObserverPoses.scream(ObserverPoses.standing(seconds, tilt, 0.55), math.max(open + shake * 2, 0)))
	observer.moveTo(STAGE)
	-- The middle of his face, which gets longer as his mouth opens. The view stays
	-- where it is, and he comes to it.
	local face = observer.getHead() * Vector3.new(0, 0.05 - 0.12 * open, -0.3)
	local away = Config.StandsAt + (Config.FaceAt - Config.StandsAt) * lunge
	away -= 0.2 * smooth(0, Config.ScreamSeconds, screamed)
	-- He faces -Z. From a little below, because he is taller, until he bends down.
	local eyes = face + Vector3.new(shake, -0.3 * (1 - lunge) + shake * 0.7, -away)
	local camera = Workspace.CurrentCamera
	local view = CFrame.lookAt(eyes, face + Vector3.new(0, -0.25 * (1 - lunge), 0))
	camera.CFrame = view
	camera.FieldOfView = Config.FieldOfView
	if lamp then
		lamp.CFrame = view * CFrame.new(0.5, -0.55, 0.4)
		lamp.CFrame = CFrame.lookAt(lamp.Position, face)
	end
	-- Up close it would bleach him.
	local glow = if isLit(seconds) then Config.Brightness * (1 + (0.5 - 1) * lunge) else 0
	if Flashing.isReduced() then
		glow *= smooth(Config.LightAt, Config.LightAt + 0.3, seconds)
	end
	for _, entry in lights do
		entry.light.Brightness = entry.brightness * glow
	end
end

local function play(from: string)
	clear()
	if not HotelController.isInside() then
		return
	end
	local this = current
	for _, gui in Players.LocalPlayer:WaitForChild("PlayerGui"):GetChildren() do
		if gui:IsA("ScreenGui") and gui ~= screen and gui.Enabled and gui.DisplayOrder >= 0 and gui.DisplayOrder < screen.DisplayOrder then
			gui.Enabled = false
			table.insert(hidden, gui)
		end
	end
	line.Text = Config.Line:format(from)
	line.TextTransparency = 1
	cover.BackgroundTransparency = 0
	cover.Active = true
	screen.Enabled = true
	build()
	local voice = ObserverScream.prepare(Config.ScreamLead + Config.ScreamSeconds)
	scream = voice
	HotelAmbienceController.hush(BLACK_AT + 1, 0.05)
	MusicDuck.dip("SentScare", 0, BLACK_AT + 0.5)
	HotelSounds.play("FlashlightOff", SoundService)

	local begun = os.clock()
	local hasClicked, hasScreamed, isBlack = false, false, false
	-- Everything else goes on looking from where they really are. The far away
	-- view is only put there to be drawn, and to hear nothing of the hotel.
	RunService:BindToRenderStep("SentScareReturn", FIRST, giveBackView)
	RunService:BindToRenderStep("SentScare", LAST, function()
		local seconds = os.clock() - begun
		local camera = Workspace.CurrentCamera
		ownView, ownFieldOfView = camera.CFrame, camera.FieldOfView
		if seconds >= OVER_AT - Config.FadeSeconds then
			-- The hotel again, behind the black.
			ownView = nil
			RunService:UnbindFromRenderStep("SentScareReturn")
			RunService:UnbindFromRenderStep("SentScare")
			return
		end
		if him and not isBlack then
			draw(him, seconds)
		else
			camera.CFrame = STAGE
		end
		cover.BackgroundTransparency = if seconds >= Config.LightAt - 0.02 and not isBlack then 1 else 0
		if not hasClicked and seconds >= Config.LightAt - 0.05 then
			hasClicked = true
			HotelSounds.play("FlashlightOn", SoundService)
		end
		if not hasScreamed and seconds >= Config.LungeAt + Config.LungeSeconds * 0.5 - Config.ScreamLead then
			hasScreamed = true
			voice.play(1, 0)
		end
		if seconds >= BLACK_AT and not isBlack then
			isBlack = true
			cover.BackgroundTransparency = 0
			TweenService:Create(line, TweenInfo.new(0.35), { TextTransparency = 0 }):Play()
		end
	end)

	task.wait(OVER_AT - Config.FadeSeconds + 0.05)
	if this ~= current then
		return
	end
	for _, gui in hidden do
		gui.Enabled = true
	end
	table.clear(hidden)
	cover.Active = false
	TweenService:Create(cover, TweenInfo.new(Config.FadeSeconds, Enum.EasingStyle.Sine), { BackgroundTransparency = 1 }):Play()
	task.wait(Config.LineHolds)
	if this ~= current then
		return
	end
	TweenService:Create(line, TweenInfo.new(0.7), { TextTransparency = 1 }):Play()
	task.wait(0.8)
	if this == current then
		clear()
	end
end

-- For the automatic tests: whether it is on screen, and what it says.
function SentScareController.getState(): { isOn: boolean, text: string }
	return { isOn = screen.Enabled, text = if screen.Enabled and line.TextTransparency < 0.5 then line.Text else "" }
end

function SentScareController.Start()
	screen = Interface.createScreen("SentScare", 90)
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Enabled = false
	cover = Instance.new("Frame")
	cover.Name = "Cover"
	cover.BackgroundColor3 = Color3.new()
	cover.BorderSizePixel = 0
	cover.Size = UDim2.fromScale(1, 1)
	cover.Parent = screen
	line = Interface.createText("Line", 46, Theme.Bone, screen)
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.fromScale(0.5, 0.5)
	line.Size = UDim2.fromOffset(1500, 60)
	line.TextXAlignment = Enum.TextXAlignment.Center
	Interface.scaleWithScreen(line)
	local event = ReplicatedStorage:WaitForChild("SentScareEvent") :: RemoteEvent
	event.OnClientEvent:Connect(function(from: string?)
		if from then
			play(from)
		else
			clear()
		end
	end)
end

return SentScareController
