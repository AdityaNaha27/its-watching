--!strict
-- The dark screen a player sees before they are let into a lobby, and the
-- unsettling message shown when they are turned away. Afterwards the screen
-- lifts on a lobby of their own. On first joining it is also the opening screen,
-- which carries the warnings and stays until Roblox has had time to draw the
-- lights.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Arrival = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Arrival
local LobbyConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig"))
local SessionTypes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SessionTypes"))
local Interface = require(script.Parent.Parent:WaitForChild("Interface"))
local Flashing = require(script.Parent.Parent:WaitForChild("Flashing"))
local LobbySounds = require(script.Parent.Parent:WaitForChild("LobbySounds"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local Warnings = require(script.Parent.Parent:WaitForChild("Warnings"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local LobbyAmbienceController = require(script.Parent:WaitForChild("LobbyAmbienceController"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))

local Opening = LobbyConfig.Opening
local Timing = LobbyConfig.Warnings

local ATTRIBUTE = "TurnedAway"
local FADE_SECONDS = 1.2
local SECONDS_PER_LETTER = 0.055

local NoticeController = {}

local screen: ScreenGui
local cover: Frame
local label: TextLabel
local home: UDim2
local isTurnedAway = false
local trembling: RBXScriptConnection? = nil
local fade: Tween? = nil
-- When this device started, and the words shown until the lights are ready.
local begun = os.clock()
local title: TextLabel
local line: TextLabel
local isOpening = true
local isWaiting = false
local hasWarnings = false

-- Types the message out, then lets it tremble and stutter.
local function haunt(message: string)
	label.Text = message
	label.MaxVisibleGraphemes = 0
	label.TextTransparency = 0

	local started = os.clock()
	local nextTwitch = 0
	trembling = RunService.PreRender:Connect(function()
		local elapsed = os.clock() - started
		label.MaxVisibleGraphemes = math.floor(elapsed / SECONDS_PER_LETTER)
		if elapsed < nextTwitch or Flashing.isReduced() then
			return
		end
		local isJolt = math.random() < 0.12
		local reach = if isJolt then 7 else 1.5
		label.Position = home + UDim2.fromOffset((math.random() - 0.5) * 2 * reach, (math.random() - 0.5) * 2 * reach)
		label.Rotation = if isJolt then (math.random() - 0.5) * 3 else 0
		label.TextTransparency = if isJolt then 0.55 else math.random() * 0.12
		nextTwitch = elapsed + (if isJolt then 0.05 else 0.07)
	end)
end

local function calm()
	if trembling then
		trembling:Disconnect()
		trembling = nil
	end
	label.Text = ""
	label.Position = home
	label.Rotation = 0
end

local function cancelFade()
	if fade then
		fade:Cancel()
		fade = nil
	end
end

local function setOpeningWords(transparency: number, seconds: number)
	for _, words in { title, line } do
		TweenService:Create(words, TweenInfo.new(seconds), { TextTransparency = transparency }):Play()
	end
end

-- Waits until `isDone` or for so many seconds. Returns false if the player was
-- turned away or left the lobby in the meantime.
local function waitInLobby(seconds: number, isDone: (() -> boolean)?): boolean
	local ends = os.clock() + seconds
	while os.clock() < ends and not (isDone and isDone()) do
		local snapshot = LobbyController.getSnapshot()
		if isTurnedAway or (snapshot and snapshot.phase ~= "Lobby") then
			return false
		end
		task.wait()
	end
	return true
end

-- The warnings and then the title, with the waltz alone in the dark. The hum of the room comes
-- back with the picture.
local function warnThem()
	Interface.setActiveWindow("Notice")
	LobbySounds.Hush(Timing.FadeIn + Timing.Seconds + Timing.WordsFadeOut + Timing.TitleSeconds + 10, 0)
	local waltz = SoundService:FindFirstChild("LobbyMusic") :: Sound?
	local isRead = waitInLobby(6, function()
		return game:IsLoaded() and (not waltz or waltz.IsLoaded)
	end)
	if isRead then
		Warnings.fade(0, Timing.FadeIn)
		isRead = waitInLobby(Timing.FadeIn + Timing.Seconds)
	end
	if isRead then
		Warnings.markSeen()
		hasWarnings = false
		Warnings.fade(1, Timing.WordsFadeOut)
		-- Then the hotel's name, as on every other visit.
		if waitInLobby(Timing.WordsFadeOut + Timing.DarkSeconds) then
			setOpeningWords(0, 1.2)
			waitInLobby(1.2 + Timing.TitleSeconds)
		end
	else
		Warnings.fade(1, 0.05)
	end
	LobbySounds.EndHush(3)
	if not isTurnedAway then
		Interface.setActiveWindow(nil)
	end
end

-- The lobby's ceiling light struggles on as the screen lifts.
local function catchLight()
	if Flashing.isReduced() then
		-- Or it simply comes up.
		local started, level = os.clock(), 0
		while level < 1 and LobbyAmbienceController.GetOverride() == level do
			task.wait()
			level = math.min((os.clock() - started) / Opening.SoftSeconds, 1)
			LobbyAmbienceController.SetOverride(level)
		end
		if LobbyAmbienceController.GetOverride() == level then
			LobbyAmbienceController.SetOverride(nil)
		end
		return
	end
	for _, step in Opening.Catches do
		LobbyAmbienceController.SetOverride(step.Level)
		task.wait(step.Seconds)
		-- The lift ride has taken the light over.
		if LobbyAmbienceController.GetOverride() ~= step.Level then
			return
		end
	end
	LobbyAmbienceController.SetOverride(nil)
end

-- Lifts the dark screen once the player has a lobby to look at.
local function reveal()
	if isTurnedAway or not screen.Enabled or fade or isWaiting then
		return
	end
	if isOpening then
		isWaiting = true
		if hasWarnings then
			warnThem()
		end
		local left = Opening.DarkSeconds - (os.clock() - begun)
		if left > 0 then
			task.wait(left)
		end
		setOpeningWords(1, 0.5)
		task.wait(0.5)
		isWaiting = false
		isOpening = false
		if isTurnedAway then
			LobbyAmbienceController.SetOverride(nil)
			return
		end
		task.spawn(catchLight)
	end
	local current = TweenService:Create(cover, TweenInfo.new(FADE_SECONDS), { BackgroundTransparency = 1 })
	fade = current
	current.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			screen.Enabled = false
			fade = nil
		end
	end)
	current:Play()
end

local function checkTurnedAway()
	local message = Players.LocalPlayer:GetAttribute(ATTRIBUTE)
	calm()
	if type(message) == "string" then
		isTurnedAway = true
		setOpeningWords(1, 0.05)
		cancelFade()
		Interface.setActiveWindow("Notice")
		cover.BackgroundTransparency = 0
		screen.Enabled = true
		haunt(message)
	elseif isTurnedAway then
		-- The screen stays dark until their own lobby arrives.
		isTurnedAway = false
		Interface.setActiveWindow(nil)
		-- In case the new lobby arrived before this change did.
		task.delay(1, reveal)
	end
end

function NoticeController.Start()
	screen = Interface.createScreen("NoticeScreen", 100)
	screen.ScreenInsets = Enum.ScreenInsets.None

	cover = Instance.new("Frame")
	cover.Name = "Cover"
	cover.Active = true
	cover.BackgroundColor3 = Theme.Black
	cover.BorderSizePixel = 0
	cover.Size = UDim2.fromScale(1, 1)
	cover.Parent = screen

	label = Interface.createText("Message", 54, Color3.new(1, 1, 1), cover)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromOffset(1500, 200)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextWrapped = true
	Interface.scaleWithScreen(label)
	home = label.Position

	title = Interface.createText("Title", 46, Theme.Bone, cover)
	line = Interface.createText("Line", 26, Theme.PaperWorn, cover)
	for index, words in { title, line } do
		words.AnchorPoint = Vector2.new(0.5, 0.5)
		words.Position = UDim2.fromScale(0.5, if index == 1 then 0.47 else 0.545)
		words.Size = UDim2.fromOffset(1200, 60)
		words.TextXAlignment = Enum.TextXAlignment.Center
		words.TextTransparency = 1
		Interface.scaleWithScreen(words)
	end
	title.Text = Opening.Title
	line.Text = Opening.Line
	hasWarnings = not Warnings.wereSeen()
	if hasWarnings then
		Warnings.create(cover)
	else
		setOpeningWords(0, 1.2)
	end
	LobbyAmbienceController.SetOverride(0)

	Players.LocalPlayer:GetAttributeChangedSignal(ATTRIBUTE):Connect(checkTurnedAway)
	checkTurnedAway()

	LobbyController.onChanged(function(snapshot: SessionTypes.Snapshot)
		if snapshot.phase == "Lobby" then
			reveal()
		end
	end)
	-- Arriving on a run server: dark until they stand in the lift.
	HotelController.onEntered(function()
		if screen.Enabled then
			task.wait(Arrival.DarkSeconds)
			reveal()
		end
	end)
end

return NoticeController
