--!strict
-- TEMPORARY. Stands in for the real game after the host presses Start, so the
-- lobby can be tested from end to end. Remove it in Milestone 2.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local SessionTypes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SessionTypes"))
local Interface = require(script.Parent.Parent:WaitForChild("Interface"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))

local FADE_SECONDS = 1.5

local ShiftScreenController = {}

local screen: ScreenGui
local cover: CanvasGroup
local note: TextLabel
local backButton: Interface.PaperButton

local function create()
	screen = Interface.createScreen("ShiftScreen", 10)
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Enabled = false

	cover = Instance.new("CanvasGroup")
	cover.Name = "Cover"
	cover.BackgroundColor3 = Theme.Black
	cover.BorderSizePixel = 0
	cover.Size = UDim2.fromScale(1, 1)
	cover.Parent = screen

	local middle = Instance.new("Frame")
	middle.Name = "Middle"
	middle.BackgroundTransparency = 1
	middle.AnchorPoint = Vector2.new(0.5, 0.5)
	middle.Position = UDim2.fromScale(0.5, 0.5)
	middle.Size = UDim2.fromOffset(900, 330)
	Interface.scaleWithScreen(middle)
	middle.Parent = cover

	local title = Interface.createText("Title", 64, Theme.Bone, middle)
	title.Size = UDim2.new(1, 0, 0, 80)
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.Text = "The shift begins"

	note = Interface.createText("Note", 26, Theme.InkFaded, middle)
	note.Position = UDim2.fromOffset(0, 110)
	note.Size = UDim2.new(1, 0, 0, 34)
	note.TextXAlignment = Enum.TextXAlignment.Center

	backButton = Interface.createButton("BackButton", UDim2.fromOffset(330, 80), 28, middle, LobbyController.cancelRun)
	backButton.button.Position = UDim2.new(0.5, -165, 0, 210)
	backButton.setText("BACK TO LOBBY")
end

local function refreshFocus()
	if screen.Enabled then
		Interface.focusForGamepad({ backButton })
	end
end

local function draw(snapshot: SessionTypes.Snapshot)
	local host = snapshot.members[1]
	local isHost = host ~= nil and host.userId == Players.LocalPlayer.UserId
	backButton.setVisible(isHost)
	note.Text = if isHost then "The building is not built yet" else "Waiting for the host to go back to the lobby"

	local inRun = snapshot.phase == "InRun"
	if inRun and not screen.Enabled then
		cover.GroupTransparency = 1
		screen.Enabled = true
		TweenService:Create(cover, TweenInfo.new(FADE_SECONDS), { GroupTransparency = 0 }):Play()
	elseif not inRun then
		screen.Enabled = false
	end
	refreshFocus()
end

function ShiftScreenController.Start()
	create()
	LobbyController.onChanged(draw)
	Interface.onPreferredInputChanged(refreshFocus)
end

return ShiftScreenController
