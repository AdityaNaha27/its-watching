--!strict
-- The dark screen a player sees before they are let into a lobby, and the
-- unsettling message shown when they are turned away.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Interface = require(script.Parent.Parent:WaitForChild("Interface"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))

local ATTRIBUTE = "TurnedAway"
local FADE_SECONDS = 1.2
local SECONDS_PER_LETTER = 0.055

local NoticeController = {}

local screen: ScreenGui
local cover: Frame
local label: TextLabel
local isTurnedAway = false

-- Types the message out, then lets it tremble and stutter.
local function haunt(message: string)
	label.Text = message
	label.MaxVisibleGraphemes = 0
	label.TextTransparency = 0

	local started = os.clock()
	local home = label.Position
	local nextTwitch = 0
	RunService.PreRender:Connect(function()
		local elapsed = os.clock() - started
		label.MaxVisibleGraphemes = math.floor(elapsed / SECONDS_PER_LETTER)
		if elapsed < nextTwitch then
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

local function checkTurnedAway()
	local message = Players.LocalPlayer:GetAttribute(ATTRIBUTE)
	if type(message) ~= "string" or isTurnedAway then
		return
	end
	isTurnedAway = true
	Interface.setActiveWindow("Notice")
	cover.BackgroundTransparency = 0
	screen.Enabled = true
	if message ~= "" then
		haunt(message)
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

	Players.LocalPlayer:GetAttributeChangedSignal(ATTRIBUTE):Connect(checkTurnedAway)
	checkTurnedAway()

	local isRevealed = false
	LobbyController.onChanged(function()
		if isRevealed or isTurnedAway then
			return
		end
		isRevealed = true
		local fade = TweenService:Create(cover, TweenInfo.new(FADE_SECONDS), { BackgroundTransparency = 1 })
		fade:Play()
		fade.Completed:Wait()
		if not isTurnedAway then
			screen.Enabled = false
		end
	end)
end

return NoticeController
