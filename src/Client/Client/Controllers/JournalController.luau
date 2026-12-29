--!strict
-- The page this player reads, and the team's journal: the current job, the
-- items found, and every paper so far. The game carries on while it is open.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Documents = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Documents"))
local HotelSounds = require(Client:WaitForChild("HotelSounds"))
local Interface = require(Client:WaitForChild("Interface"))
local PaperSheet = require(Client:WaitForChild("PaperSheet"))
local Theme = require(Client:WaitForChild("Theme"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))
local MovementController = require(script.Parent:WaitForChild("MovementController"))

type Tab = "Job" | "Items" | "Papers"
type Entry = { name: string, by: string }
type State = { job: string, items: { Entry }, papers: { Entry } }

local WINDOW = "Journal"
local TABS: { Tab } = { "Job", "Items", "Papers" }
local TAB_NAMES: { [Tab]: string } = { Job = "Current job", Items = "Items", Papers = "Papers" }
-- The key that closes a page also picks one up, so it is let go first.
local RELEASE_SECONDS = 0.15

local JournalController = {}

local event: RemoteEvent
local state: State = { job = "", items = {}, papers = {} }

local screen: ScreenGui
local cornerScreen: ScreenGui
local corner: Frame
local page: Frame
local title: TextLabel
local content: ScrollingFrame
local list: UIListLayout
local tabButtons: { [Tab]: Interface.PaperButton } = {}
local closeButton: Interface.PaperButton
local backButton: Interface.PaperButton
local rows: { Interface.PaperButton } = {}

local isOpen = false
local tab: Tab = "Job"
-- The paper on show, or nil for the journal itself.
local paper: string? = nil
-- Opened from the journal, so there is something to go back to.
local cameFromJournal = false
local textSize = 26

local function findEntry(entries: { Entry }, name: string): Entry?
	for _, entry in entries do
		if entry.name == name then
			return entry
		end
	end
	return nil
end

local function addLine(text: string, color: Color3, scale: number?): TextLabel
	local label = Interface.createText("Line", math.round(textSize * (scale or 1)), color, content)
	label.LayoutOrder = #content:GetChildren()
	label.TextWrapped = true
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Size = UDim2.new(1, -14, 0, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.Text = text
	return label
end

local function focus()
	local choices: { Interface.PaperButton } = {}
	for _, row in rows do
		table.insert(choices, row)
	end
	if not paper then
		for _, name in TABS do
			table.insert(choices, tabButtons[name])
		end
	end
	table.insert(choices, closeButton)
	Interface.focusForGamepad(choices, WINDOW)
end

local draw: () -> ()

local function showPaper(id: string, fromJournal: boolean)
	paper = id
	cameFromJournal = fromJournal
	HotelSounds.play("Paper", SoundService)
	content.CanvasPosition = Vector2.zero
	draw()
end

local function drawPaper(id: string)
	local document = Documents[id]
	title.Text = document.Title
	-- One label for each paragraph. A single label stops growing at the height
	-- of the window, and on a phone that hides the end of the page.
	for _, paragraph in string.split(document.Text, "\n\n") do
		addLine(paragraph, Theme.Ink)
	end
	local entry = findEntry(state.papers, id)
	if entry then
		addLine(`Found by {entry.by}`, Theme.InkFaded, 0.8)
	end
end

local function drawJournal()
	title.Text = "Journal"
	if tab == "Job" then
		addLine(if state.job == "" then "Wait for the lift to arrive." else state.job, Theme.Ink, 1.1)
		local lives = Players.LocalPlayer:GetAttribute("Lives")
		if type(lives) == "number" and lives > 0 then
			addLine(if lives == 1 then "You have 1 life left." else `You have {lives} lives left.`, if lives == 1 then Theme.Stamp else Theme.InkFaded)
		end
	elseif tab == "Items" then
		if #state.items == 0 then
			addLine("Nothing found yet.", Theme.InkFaded)
		end
		for _, item in state.items do
			addLine(`{string.upper(string.sub(item.name, 1, 1))}{string.sub(item.name, 2)}, found by {item.by}`, Theme.Ink)
		end
	else
		if #state.papers == 0 then
			addLine("No papers found yet.", Theme.InkFaded)
		end
		for index, entry in state.papers do
			local row = Interface.createButton(`Paper{index}`, UDim2.new(1, -18, 0, math.max(44, textSize * 2)), textSize, content, function()
				showPaper(entry.name, true)
			end)
			row.button.LayoutOrder = index
			row.setText(Documents[entry.name].Title)
			table.insert(rows, row)
		end
	end
end

draw = function()
	if not isOpen then
		return
	end
	if paper and Documents[paper].Picture then
		local entry = findEntry(state.papers, paper)
		page.Visible = false
		PaperSheet.show(paper, { foundBy = if entry then entry.by else nil, canGoBack = cameFromJournal })
		return
	end
	PaperSheet.hide()
	page.Visible = true
	-- The highlight cannot stay on something about to be removed.
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(content) then
		GuiService.SelectedObject = nil
	end
	table.clear(rows)
	for _, child in content:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	for name, button in tabButtons do
		button.setVisible(paper == nil)
		button.setText(if name == tab then `[ {TAB_NAMES[name]} ]` else TAB_NAMES[name])
	end
	backButton.setVisible(paper ~= nil and cameFromJournal)
	closeButton.setText(if paper and not cameFromJournal then "Put it down" else "Close")

	-- Sized by the screen, so the words stay readable on a phone.
	local view = Workspace.CurrentCamera.ViewportSize
	textSize = math.clamp(math.round(28 * math.min(view.X / Theme.DesignSize.X, view.Y / Theme.DesignSize.Y)), 16, 44)
	local unit = textSize
	local width, height = math.min(view.X * 0.92, unit * 34), math.min(view.Y * 0.92, unit * 36)
	page.Size = UDim2.fromOffset(width, height)
	local margin, row = unit * 1.6, math.max(38, unit * 2)
	title.TextSize = math.round(unit * 1.35)
	title.Position = UDim2.fromOffset(margin, unit * 0.9)
	title.Size = UDim2.new(1, -margin * 2, 0, unit * 1.6)
	local top = unit * 3.1
	if not paper then
		local gap = unit * 0.5
		local each = (width - margin * 2 - gap * (#TABS - 1)) / #TABS
		for index, name in TABS do
			local button = tabButtons[name].button
			button.Position = UDim2.fromOffset(margin + (index - 1) * (each + gap), top)
			button.Size = UDim2.fromOffset(each, row)
		end
		top += row + unit * 0.9
	end
	content.Position = UDim2.fromOffset(margin, top)
	content.Size = UDim2.fromOffset(width - margin * 2, height - top - row - unit * 1.8)
	content.ScrollBarThickness = math.max(5, unit * 0.25)
	list.Padding = UDim.new(0, unit * 0.7)
	closeButton.button.Size = UDim2.fromOffset(unit * 9, row)
	closeButton.button.Position = UDim2.new(1, -margin, 1, -unit)
	backButton.button.Size = UDim2.fromOffset(unit * 9, row)
	backButton.button.Position = UDim2.new(0, margin, 1, -unit)
	for _, button in { closeButton, backButton, tabButtons.Job, tabButtons.Items, tabButtons.Papers } do
		(button.button:FindFirstChild("Label") :: TextLabel).TextSize = unit
	end

	if paper then
		drawPaper(paper)
	else
		drawJournal()
	end
	focus()
end

local function setOpen(open: boolean)
	if isOpen == open or (open and (not HotelController.isInside() or Interface.hasActiveWindow())) then
		return
	end
	isOpen = open
	if open then
		MovementController.setControls(false)
		Interface.setActiveWindow(WINDOW)
		draw()
	else
		paper = nil
		page.Visible = false
		PaperSheet.hide()
		task.delay(RELEASE_SECONDS, function()
			if not isOpen then
				MovementController.setControls(true)
				Interface.setActiveWindow(nil)
			end
		end)
	end
end

local function openJournal()
	if not isOpen then
		paper = nil
		setOpen(true)
		HotelSounds.play("Paper", SoundService)
	end
end

local function read(id: string)
	if not Documents[id] then
		return
	end
	setOpen(true)
	if isOpen then
		showPaper(id, false)
	end
end

local function create()
	screen = Interface.createScreen("Journal", 5)
	-- Measured against the whole screen, so the page sits in the middle.
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Enabled = false

	-- Below the menu button, for fingers.
	cornerScreen = Interface.createScreen("JournalButton", 3)
	cornerScreen.Enabled = false
	corner = Instance.new("Frame")
	corner.Name = "Corner"
	corner.BackgroundTransparency = 1
	corner.AnchorPoint = Vector2.new(1, 0)
	corner.Position = UDim2.new(1, -18, 0, 14)
	corner.Size = UDim2.fromOffset(130, 104)
	Interface.scaleWithScreen(corner, Theme.WindowMinScale)
	corner.Parent = cornerScreen
	local openButton = Interface.createButton("OpenButton", UDim2.fromOffset(130, 48), 20, corner, openJournal)
	openButton.button.Position = UDim2.fromOffset(0, 56)
	openButton.button.Selectable = false
	openButton.setText("JOURNAL")

	page = Instance.new("Frame")
	page.Name = "Page"
	page.AnchorPoint = Vector2.new(0.5, 0.5)
	page.Position = UDim2.fromScale(0.5, 0.5)
	page.Visible = false
	-- Stops taps from reaching what is behind.
	page.Active = true
	Interface.applyPaper(page, 65)
	page.Parent = screen
	title = Interface.createText("Title", 34, Theme.Ink, page)
	title.TextTruncate = Enum.TextTruncate.AtEnd

	content = Instance.new("ScrollingFrame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.CanvasSize = UDim2.new()
	content.ScrollingDirection = Enum.ScrollingDirection.Y
	content.ScrollBarImageColor3 = Theme.InkFaded
	content.Parent = page
	list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = content
	-- Room for the outline around each button.
	local edge = UDim.new(0, 4)
	local padding = Instance.new("UIPadding")
	padding.PaddingTop, padding.PaddingBottom, padding.PaddingLeft = edge, edge, edge
	padding.Parent = content

	for _, name in TABS do
		local button = Interface.createButton(`{name}Tab`, UDim2.new(), 24, page, function()
			tab = name
			content.CanvasPosition = Vector2.zero
			draw()
		end)
		tabButtons[name] = button
	end
	closeButton = Interface.createButton("CloseButton", UDim2.new(), 24, page, function()
		setOpen(false)
	end)
	closeButton.button.AnchorPoint = Vector2.new(1, 1)
	-- Lets the mouse go while the page is open, even in first person.
	closeButton.button.Modal = true
	local function goBack()
		paper = nil
		content.CanvasPosition = Vector2.zero
		draw()
	end
	backButton = Interface.createButton("BackButton", UDim2.new(), 24, page, goBack)
	backButton.button.AnchorPoint = Vector2.new(0, 1)
	backButton.setText("Back")

	PaperSheet.create(screen, function()
		setOpen(false)
	end, goBack)
end

local function bindKeys()
	local context = Instance.new("InputContext")
	context.Name = "Journal"
	context.Priority = 2200
	local function bind(name: string, keys: { Enum.KeyCode }, onPressed: () -> ())
		local action = Instance.new("InputAction")
		action.Name = name
		action.Type = Enum.InputActionType.Bool
		for _, key in keys do
			local binding = Instance.new("InputBinding")
			binding.KeyCode = key
			binding.Parent = action
		end
		action.Parent = context
		action.Pressed:Connect(onPressed)
	end
	bind("Toggle", { Enum.KeyCode.J }, function()
		if isOpen then
			setOpen(false)
		else
			openJournal()
		end
	end)
	bind("Open", { Enum.KeyCode.DPadDown }, openJournal)
	bind("Close", { Enum.KeyCode.E, Enum.KeyCode.ButtonB }, function()
		if isOpen then
			setOpen(false)
		end
	end)
	context.Parent = ReplicatedStorage
end

-- For something that needs the whole screen.
function JournalController.close()
	setOpen(false)
end

function JournalController.isOpen(): boolean
	return isOpen
end

function JournalController.getState(): State
	return state
end

function JournalController.Start()
	event = ReplicatedStorage:WaitForChild("JournalEvent") :: RemoteEvent
	create()
	bindKeys()
	local function refreshCorner()
		corner.Visible = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end
	refreshCorner()
	Interface.onPreferredInputChanged(function()
		refreshCorner()
		if isOpen then
			if paper and Documents[paper].Picture then
				draw()
			else
				focus()
			end
		end
	end)
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(draw)

	event.OnClientEvent:Connect(function(action: string, value: any)
		if action == "State" then
			state = value
			-- Nobody loses their place in a page because a teammate found one.
			if not paper or Documents[paper].Picture then
				draw()
			end
		elseif action == "Read" then
			read(value)
		end
	end)
	HotelController.onEntered(function()
		screen.Enabled = true
		cornerScreen.Enabled = true
		event:FireServer()
		task.spawn(PaperSheet.preload)
	end)
	LobbyController.onChanged(function(snapshot)
		if snapshot.phase ~= "InRun" then
			setOpen(false)
			screen.Enabled = false
			cornerScreen.Enabled = false
			tab = "Job"
			state = { job = "", items = {}, papers = {} }
		end
	end)
end

return JournalController
