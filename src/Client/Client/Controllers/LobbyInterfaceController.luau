--!strict
-- The lobby screen: the sign-in sheet on the left, the main button at the lower
-- right and the host's entry setting at the lower left. Draws whatever the server says and never decides anything itself.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LobbyConfig = require(Shared:WaitForChild("LobbyConfig"))
local SessionTypes = require(Shared:WaitForChild("SessionTypes"))
local Flashing = require(script.Parent.Parent:WaitForChild("Flashing"))
local Interface = require(script.Parent.Parent:WaitForChild("Interface"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local InviteController = require(script.Parent:WaitForChild("InviteController"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))

local SHEET_WIDTH = 330
local ROW_HEIGHT = 58
local HEADER_HEIGHT = 92
local FOOTER_HEIGHT = 46
local MARGIN = 22
local SLIDE_SECONDS = 0.5

type Row = {
	name: TextLabel,
	status: TextLabel,
}

local LobbyInterfaceController = {}

local screen: ScreenGui
local rows: { Row } = {}
-- The sheet and the button corners, with where they belong and where they hide.
local panels: { { object: GuiObject, home: UDim2, away: UDim2 } } = {}
local accessLabel: TextLabel
local startButton: Interface.PaperButton
local readyButton: Interface.PaperButton
local accessButton: Interface.PaperButton
local inviteButton: Interface.PaperButton
local flashButton: Interface.PaperButton

local isReady = false
-- True while the lift ride has the screen.
local isHidden = false
local isFriendsOnly = true

local function addPanel(object: GuiObject, offset: UDim2)
	table.insert(panels, { object = object, home = object.Position, away = object.Position + offset })
end

local function createRule(y: number, thickness: number, parent: Instance)
	local rule = Instance.new("Frame")
	rule.Name = "Rule"
	rule.BorderSizePixel = 0
	rule.BackgroundColor3 = Theme.Ink
	rule.BackgroundTransparency = 0.5
	rule.Position = UDim2.fromOffset(16, y)
	rule.Size = UDim2.new(1, -32, 0, thickness)
	rule.Parent = parent
end

local function createSheet()
	local sheet = Instance.new("Frame")
	sheet.Name = "SignInSheet"
	sheet.Position = UDim2.fromOffset(MARGIN, MARGIN)
	sheet.Size = UDim2.fromOffset(SHEET_WIDTH, HEADER_HEIGHT + ROW_HEIGHT * LobbyConfig.MaxPlayers + FOOTER_HEIGHT)
	sheet.Rotation = -1
	Interface.applyPaper(sheet, 70)
	Interface.scaleWithScreen(sheet)
	sheet.Parent = screen
	addPanel(sheet, UDim2.fromScale(-0.6, 0))

	local building = Interface.createText("Building", 18, Theme.InkFaded, sheet)
	building.Position = UDim2.fromOffset(16, 14)
	building.Size = UDim2.new(1, -32, 0, 20)
	building.Text = "MERIDIAN HOTEL"

	local title = Interface.createText("Title", 29, Theme.Ink, sheet)
	title.Position = UDim2.fromOffset(16, 40)
	title.Size = UDim2.new(1, -32, 0, 34)
	title.Text = "Night shift sign-in"

	createRule(HEADER_HEIGHT - 8, 3, sheet)

	for index = 1, LobbyConfig.MaxPlayers do
		local top = HEADER_HEIGHT + (index - 1) * ROW_HEIGHT

		local name = Interface.createText(`Name{index}`, 24, Theme.Ink, sheet)
		name.Position = UDim2.fromOffset(16, top + 4)
		name.Size = UDim2.new(1, -32, 0, 26)
		name.TextScaled = true
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 24
		limit.Parent = name

		local status = Interface.createText(`Status{index}`, 19, Theme.InkFaded, sheet)
		status.Position = UDim2.fromOffset(16, top + 30)
		status.Size = UDim2.new(1, -32, 0, 20)

		createRule(top + ROW_HEIGHT - 4, 1, sheet)
		rows[index] = { name = name, status = status }
	end

	accessLabel = Interface.createText("Access", 19, Theme.InkFaded, sheet)
	accessLabel.Position = UDim2.new(0, 16, 1, -FOOTER_HEIGHT + 8)
	accessLabel.Size = UDim2.new(1, -32, 0, 26)
end

-- A corner of the screen that holds one button.
local function createCorner(name: string, side: number, size: Vector2, isTop: boolean?): Frame
	local corner = Instance.new("Frame")
	corner.Name = name
	corner.BackgroundTransparency = 1
	local up = if isTop then 0 else 1
	corner.AnchorPoint = Vector2.new(side, up)
	corner.Position = UDim2.new(side, if side == 0 then MARGIN else -MARGIN, up, if isTop then MARGIN else -MARGIN)
	corner.Size = UDim2.fromOffset(size.X, size.Y)
	Interface.scaleWithScreen(corner)
	corner.Parent = screen
	addPanel(corner, UDim2.fromScale(0, if isTop then -0.4 else 0.4))
	return corner
end

local function createButtons()
	local fill = UDim2.fromScale(1, 1)

	local accessCorner = createCorner("AccessCorner", 0, Vector2.new(500, 80))
	inviteButton = Interface.createButton("InviteButton", UDim2.new(0, 220, 1, 0), 23, accessCorner, InviteController.open)
	inviteButton.setText("Invite players")
	accessButton = Interface.createButton("AccessButton", UDim2.new(0, 236, 1, 0), 23, accessCorner, function()
		LobbyController.setFriendsOnly(not isFriendsOnly)
	end)
	accessButton.button.Position = UDim2.fromOffset(232, 0)

	local mainCorner = createCorner("MainCorner", 1, Vector2.new(290, 92))
	startButton = Interface.createButton("StartButton", fill, 32, mainCorner, LobbyController.startRun)
	startButton.setText("START SHIFT")
	readyButton = Interface.createButton("ReadyButton", fill, 32, mainCorner, function()
		LobbyController.setReady(not isReady)
	end)

	-- Here as well as in the hotel's menu, because the lights fail from the start.
	local flashCorner = createCorner("FlashCorner", 1, Vector2.new(250, 52), true)
	flashButton = Interface.createButton("FlashButton", fill, 20, flashCorner, function()
		Flashing.set(not Flashing.isReduced())
	end)
	local function describe()
		flashButton.setText(Flashing.describe())
	end
	describe()
	Flashing.onChanged(describe)
	for _, below in { startButton, readyButton } do
		below.button.NextSelectionUp = flashButton.button
	end

	startButton.button.NextSelectionLeft = accessButton.button
	accessButton.button.NextSelectionRight = startButton.button
	accessButton.button.NextSelectionLeft = inviteButton.button
	inviteButton.button.NextSelectionRight = accessButton.button
	readyButton.button.NextSelectionLeft = inviteButton.button
end

-- The team is on its way, so the paperwork slides off the screen.
local function slideAway()
	for _, panel in panels do
		local info = TweenInfo.new(SLIDE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(panel.object, info, { Position = panel.away }):Play()
	end
	task.delay(SLIDE_SECONDS, function()
		local snapshot = LobbyController.getSnapshot()
		screen.Enabled = snapshot ~= nil and snapshot.phase == "Lobby"
	end)
end

local function describeWaiting(count: number): string
	return if count == 1 then "waiting for 1 player" else `waiting for {count} players`
end

local function refreshFocus()
	if screen.Enabled then
		Interface.focusForGamepad({ startButton, readyButton, accessButton, inviteButton, flashButton })
	end
end

local function drawRows(snapshot: SessionTypes.Snapshot)
	for index, row in rows do
		local member = snapshot.members[index]
		if not member then
			row.name.Text = ""
			row.status.Text = ""
		else
			row.name.Text = member.displayName
			if member.isHost then
				row.status.Text = "HOST"
				row.status.TextColor3 = Theme.Ink
			elseif member.ready then
				row.status.Text = "READY"
				row.status.TextColor3 = Theme.Stamp
			else
				row.status.Text = "not ready"
				row.status.TextColor3 = Theme.InkFaded
			end
		end
	end
end

local function draw(snapshot: SessionTypes.Snapshot)
	if snapshot.phase == "Leaving" and screen.Enabled then
		slideAway()
		return
	end
	screen.Enabled = snapshot.phase == "Lobby" and not isHidden
	for _, panel in panels do
		panel.object.Position = panel.home
	end
	isFriendsOnly = snapshot.friendsOnly
	drawRows(snapshot)
	accessLabel.Text = if isFriendsOnly then "Entry: friends only" else "Entry: open to anyone"

	local isHost = false
	local waitingFor = 0
	isReady = false
	for _, member in snapshot.members do
		if member.userId == Players.LocalPlayer.UserId then
			isHost = member.isHost
			isReady = member.ready
		end
		if not member.ready then
			waitingFor += 1
		end
	end

	startButton.setVisible(isHost)
	accessButton.setVisible(isHost)
	readyButton.setVisible(not isHost)
	flashButton.button.NextSelectionDown = if isHost then startButton.button else readyButton.button
	inviteButton.button.NextSelectionRight = if isHost then accessButton.button else readyButton.button

	if isHost then
		startButton.setEnabled(waitingFor == 0)
		startButton.setNote(if waitingFor == 0 then "" else describeWaiting(waitingFor))
		accessButton.setText(if isFriendsOnly then "Let anyone join" else "Limit to friends")
	else
		readyButton.setText(if isReady then "UNDO READY" else "READY UP")
		readyButton.setNote(
			if not isReady then "" elseif waitingFor == 0 then "waiting for the host" else describeWaiting(waitingFor)
		)
	end

	refreshFocus()
end

-- Keeps the lobby screen away even if the team is back in the lobby.
function LobbyInterfaceController.setHidden(hidden: boolean)
	isHidden = hidden
	local snapshot = LobbyController.getSnapshot()
	if snapshot and not hidden then
		draw(snapshot)
	end
end

-- Roblox's own player list repeats the sheet and breaks the mood.
local function hideRobloxPlayerList()
	for _ = 1, 10 do
		local hidden = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		end)
		if hidden then
			return
		end
		task.wait(0.5)
	end
end

function LobbyInterfaceController.Start()
	screen = Interface.createScreen("LobbyScreen", 1)
	screen.Enabled = false
	createSheet()
	createButtons()

	LobbyController.onChanged(draw)
	Interface.onPreferredInputChanged(refreshFocus)
	Interface.onActiveWindowChanged(refreshFocus)
	hideRobloxPlayerList()
end

return LobbyInterfaceController
