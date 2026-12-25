--!strict
-- Draws the invite window and the slip shown when someone invites you.
-- InviteController decides what goes in them.

local Interface = require(script.Parent:WaitForChild("Interface"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local WIDTH = 640
local MAX_HEIGHT = 760
local ROW_HEIGHT = 70
local HEADER_HEIGHT = 104
local FOOTER_HEIGHT = 92

export type Row = {
	key: string,
	name: string,
	detail: string,
	buttonText: string,
	enabled: boolean,
}

export type Callbacks = {
	onInvite: (key: string) -> (),
	onClose: () -> (),
	onToggleMuted: () -> (),
	onCloseLobby: () -> (),
	onAccept: () -> (),
	onIgnore: () -> (),
	onBlock: () -> (),
}

type RowView = {
	frame: Frame,
	name: TextLabel,
	detail: TextLabel,
	button: Interface.PaperButton,
}

local InviteWindow = {}
InviteWindow.__index = InviteWindow

local function createRow(key: string, parent: Instance, onInvite: (string) -> ()): RowView
	local frame = Instance.new("Frame")
	frame.Name = key
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.new(1, -14, 0, ROW_HEIGHT)

	local name = Interface.createText("PersonName", 25, Theme.Ink, frame)
	name.Position = UDim2.fromOffset(4, 10)
	name.Size = UDim2.new(1, -190, 0, 28)
	name.TextTruncate = Enum.TextTruncate.AtEnd

	local detail = Interface.createText("Detail", 19, Theme.InkFaded, frame)
	detail.Position = UDim2.fromOffset(4, 38)
	detail.Size = UDim2.new(1, -190, 0, 22)
	detail.TextTruncate = Enum.TextTruncate.AtEnd

	local button = Interface.createButton("InviteButton", UDim2.fromOffset(168, 52), 21, frame, function()
		onInvite(key)
	end)
	button.button.AnchorPoint = Vector2.new(1, 0.5)
	button.button.Position = UDim2.new(1, -4, 0.5, 0)

	local rule = Instance.new("Frame")
	rule.Name = "Rule"
	rule.BorderSizePixel = 0
	rule.BackgroundColor3 = Theme.Ink
	rule.BackgroundTransparency = 0.6
	rule.Position = UDim2.new(0, 0, 1, -1)
	rule.Size = UDim2.new(1, 0, 0, 1)
	rule.Parent = frame

	frame.Parent = parent
	return { frame = frame, name = name, detail = detail, button = button }
end

function InviteWindow.new(callbacks: Callbacks)
	local self = setmetatable({}, InviteWindow)
	self.callbacks = callbacks
	self.rows = {} :: { [string]: RowView }

	local screen = Interface.createScreen("InviteScreen", 20)
	screen.Enabled = false
	self.screen = screen

	-- Darkens the lobby and keeps presses from reaching it.
	local shade = Instance.new("TextButton")
	shade.Name = "Shade"
	shade.AutoButtonColor = false
	shade.Selectable = false
	shade.Text = ""
	shade.BackgroundColor3 = Theme.Black
	shade.BackgroundTransparency = 0.35
	shade.BorderSizePixel = 0
	shade.Position = UDim2.fromOffset(0, -200)
	shade.Size = UDim2.new(1, 0, 1, 400)
	shade.Activated:Connect(callbacks.onClose)
	shade.Parent = screen

	local sheet = Instance.new("Frame")
	sheet.Name = "Sheet"
	sheet.Active = true
	sheet.AnchorPoint = Vector2.new(0.5, 0.5)
	sheet.Position = UDim2.fromScale(0.5, 0.5)
	Interface.applyPaper(sheet, 70)
	local scale = Interface.scaleWithScreen(sheet, Theme.WindowMinScale)
	sheet.Parent = screen

	local function fitHeight()
		local available = screen.AbsoluteSize.Y / scale.Scale - 24
		sheet.Size = UDim2.fromOffset(WIDTH, math.clamp(available, 300, MAX_HEIGHT))
	end
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitHeight)
	scale:GetPropertyChangedSignal("Scale"):Connect(fitHeight)
	fitHeight()

	local title = Interface.createText("Title", 34, Theme.Ink, sheet)
	title.Position = UDim2.fromOffset(24, 18)
	title.Size = UDim2.new(1, -190, 0, 38)
	title.Text = "Call someone in"

	local subtitle = Interface.createText("Subtitle", 20, Theme.InkFaded, sheet)
	subtitle.Position = UDim2.fromOffset(24, 60)
	subtitle.Size = UDim2.new(1, -190, 0, 24)
	self.subtitle = subtitle

	self.closeButton = Interface.createButton("CloseButton", UDim2.fromOffset(128, 54), 22, sheet, callbacks.onClose)
	self.closeButton.button.AnchorPoint = Vector2.new(1, 0)
	self.closeButton.button.Position = UDim2.new(1, -24, 0, 22)
	self.closeButton.setText("CLOSE")

	local list = Instance.new("ScrollingFrame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(24, HEADER_HEIGHT)
	list.Size = UDim2.new(1, -48, 1, -HEADER_HEIGHT - FOOTER_HEIGHT)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ScrollBarThickness = 8
	list.ScrollBarImageColor3 = Theme.Ink
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.Parent = sheet
	self.list = list

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	local empty = Interface.createText("Empty", 24, Theme.InkFaded, sheet)
	empty.Position = UDim2.fromOffset(40, HEADER_HEIGHT + 24)
	empty.Size = UDim2.new(1, -80, 0, 70)
	empty.TextXAlignment = Enum.TextXAlignment.Center
	empty.TextWrapped = true
	self.empty = empty

	self.muteButton = Interface.createButton("MuteButton", UDim2.fromOffset(286, 58), 21, sheet, callbacks.onToggleMuted)
	self.muteButton.button.AnchorPoint = Vector2.new(0, 1)
	self.muteButton.button.Position = UDim2.new(0, 24, 1, -18)

	self.closeLobbyButton =
		Interface.createButton("CloseLobbyButton", UDim2.fromOffset(286, 58), 21, sheet, callbacks.onCloseLobby)
	self.closeLobbyButton.button.AnchorPoint = Vector2.new(1, 1)
	self.closeLobbyButton.button.Position = UDim2.new(1, -24, 1, -18)

	-- The slip that slides in when somebody invites you.
	local slipScreen = Interface.createScreen("InviteSlipScreen", 30)
	slipScreen.Enabled = false
	self.slipScreen = slipScreen

	local slip = Instance.new("Frame")
	slip.Name = "Slip"
	slip.Active = true
	slip.AnchorPoint = Vector2.new(0.5, 0)
	slip.Position = UDim2.new(0.5, 0, 0, 10)
	slip.Size = UDim2.fromOffset(620, 196)
	slip.Rotation = 0.6
	Interface.applyPaper(slip, 70)
	Interface.scaleWithScreen(slip, Theme.WindowMinScale)
	slip.Parent = slipScreen

	local caller = Interface.createText("Caller", 29, Theme.Ink, slip)
	caller.Position = UDim2.fromOffset(22, 16)
	caller.Size = UDim2.new(1, -44, 0, 34)
	caller.TextXAlignment = Enum.TextXAlignment.Center
	caller.TextTruncate = Enum.TextTruncate.AtEnd
	self.caller = caller

	local request = Interface.createText("Request", 21, Theme.InkFaded, slip)
	request.Position = UDim2.fromOffset(22, 54)
	request.Size = UDim2.new(1, -44, 0, 26)
	request.TextXAlignment = Enum.TextXAlignment.Center
	self.request = request

	local function slipButton(name: string, text: string, x: number, width: number, onPressed: () -> ())
		local button = Interface.createButton(name, UDim2.fromOffset(width, 68), 24, slip, onPressed)
		button.button.Position = UDim2.fromOffset(x, 106)
		button.setText(text)
		return button
	end
	self.acceptButton = slipButton("AcceptButton", "JOIN THEM", 22, 236, callbacks.onAccept)
	self.ignoreButton = slipButton("IgnoreButton", "Ignore", 270, 156, callbacks.onIgnore)
	self.blockButton = slipButton("BlockButton", "Block", 438, 160, callbacks.onBlock)

	return self
end

function InviteWindow.setRows(self: any, rows: { Row }, emptyText: string)
	local wanted = {}
	for order, row in rows do
		wanted[row.key] = true
		local view = self.rows[row.key]
		if not view then
			view = createRow(row.key, self.list, self.callbacks.onInvite)
			self.rows[row.key] = view
		end
		view.frame.LayoutOrder = order
		view.name.Text = row.name
		view.detail.Text = row.detail
		view.button.setText(row.buttonText)
		view.button.setEnabled(row.enabled)
	end
	for key, view in self.rows do
		if not wanted[key] then
			view.frame:Destroy()
			self.rows[key] = nil
		end
	end
	self.empty.Text = if #rows == 0 then emptyText else ""
end

function InviteWindow.setOpen(self: any, isOpen: boolean)
	self.screen.Enabled = isOpen
end

function InviteWindow.showSlip(self: any, name: string, request: string)
	self.caller.Text = name
	self.request.Text = request
	self.slipScreen.Enabled = true
end

function InviteWindow.setSlipBusy(self: any, isBusy: boolean)
	for _, button in { self.acceptButton, self.ignoreButton, self.blockButton } do
		button.setEnabled(not isBusy)
	end
end

function InviteWindow.hideSlip(self: any)
	self.slipScreen.Enabled = false
end

return InviteWindow
