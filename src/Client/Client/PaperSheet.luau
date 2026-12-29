--!strict
-- A paper held up to read: one picture of the whole page, with nothing to
-- scroll. Pressing it brings it closer, and then it can be dragged about. On a
-- phone that is how the writing gets big enough.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Documents = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Documents"))
local Interface = require(script.Parent:WaitForChild("Interface"))
local Theme = require(script.Parent:WaitForChild("Theme"))

export type Options = {
	-- Who found it, or nil if that is not known yet.
	foundBy: string?,
	-- Opened from the journal, so there is something to go back to.
	canGoBack: boolean,
}

-- Pages are drawn three wide by four high.
local SHAPE = 3 / 4
local MOVE = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
-- A finger that moved less than this pressed the page. More, and it dragged it.
local DRAG_PIXELS = 9
local STICK_SPEED = 900
local WHEEL_STEP = 90

local PaperSheet = {}

local back: Frame
local sheet: ImageButton
local foundBy: TextLabel
local closeButton: Interface.PaperButton
local closerButton: Interface.PaperButton
local backButton: Interface.PaperButton
local corner: UIScale

local shown: string? = nil
local isClose = false
-- From the middle of the screen, in pixels.
local offset = Vector2.zero
local moving: Tween? = nil

local function view(): Vector2
	return (Workspace.CurrentCamera :: Camera).ViewportSize
end

local function getSize(close: boolean): Vector2
	local screen = view()
	local height = math.min(screen.Y * 0.97, screen.X * 0.96 / SHAPE)
	if close then
		-- As wide as the screen allows, but never so big that it blurs.
		height *= math.clamp(screen.X * 0.94 / (height * SHAPE), 1.5, 2.3)
	end
	return Vector2.new(height * SHAPE, height)
end

local function place(isSudden: boolean)
	local size, screen = getSize(isClose), view()
	-- The edges can be reached, but the page cannot be lost.
	local room = Vector2.new(math.max(0, (size.X - screen.X) / 2 + 24), math.max(0, (size.Y - screen.Y) / 2 + 24))
	offset = if isClose then Vector2.new(math.clamp(offset.X, -room.X, room.X), math.clamp(offset.Y, -room.Y, room.Y)) else Vector2.zero
	local goal = { Position = UDim2.new(0.5, offset.X, 0.5, offset.Y), Size = UDim2.fromOffset(size.X, size.Y) }
	if moving then
		moving:Cancel()
		moving = nil
	end
	if isSudden then
		sheet.Position, sheet.Size = goal.Position, goal.Size
	else
		moving = TweenService:Create(sheet, MOVE, goal);
		(moving :: Tween):Play()
	end
	closerButton.setText(if isClose then "Hold it back" else "Look closer")
	-- Up close the writing reaches that corner.
	foundBy.Visible = not isClose
end

-- What was pressed stays under the finger.
local function toggle(at: Vector2?)
	isClose = not isClose
	if isClose then
		local before, after = getSize(false), getSize(true)
		if at then
			offset = (view() / 2 - at) * (after.Y / before.Y) + (at - view() / 2)
		else
			offset = Vector2.new(0, after.Y)
		end
	end
	place(false)
end

local function followDrags()
	local held: InputObject? = nil
	local start, startOffset, hasMoved = Vector2.zero, Vector2.zero, false
	local function where(input: InputObject): Vector2
		return Vector2.new(input.Position.X, input.Position.Y)
	end
	sheet.InputBegan:Connect(function(input)
		if not held and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			held, start, startOffset, hasMoved = input, where(input), offset, false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not shown then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel and isClose then
			offset += Vector2.new(0, input.Position.Z * WHEEL_STEP)
			place(false)
		elseif held and (input == held or (input.UserInputType == Enum.UserInputType.MouseMovement and held.UserInputType == Enum.UserInputType.MouseButton1)) then
			local moved = where(input) - start
			hasMoved = hasMoved or moved.Magnitude > DRAG_PIXELS
			if hasMoved and isClose then
				offset = startOffset + moved
				place(true)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if held and (input == held or input.UserInputType == held.UserInputType and input.UserInputType == Enum.UserInputType.MouseButton1) then
			held = nil
			if shown and not hasMoved then
				toggle(where(input))
			end
		end
	end)
	-- Either stick, for a controller.
	game:GetService("RunService").RenderStepped:Connect(function(deltaTime)
		if not shown or not isClose or not Interface.isUsingGamepad() then
			return
		end
		local push = Vector2.zero
		for _, state in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
			if state.KeyCode == Enum.KeyCode.Thumbstick2 then
				push += Vector2.new(-state.Position.X, state.Position.Y)
			end
		end
		if push.Magnitude > 0.2 then
			offset += push * STICK_SPEED * deltaTime
			place(true)
		end
	end)
end

function PaperSheet.create(screen: ScreenGui, onClose: () -> (), onBack: () -> ())
	back = Instance.new("Frame")
	back.Name = "PaperSheet"
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Theme.Black
	back.BackgroundTransparency = 0.35
	back.BorderSizePixel = 0
	-- Stops taps from reaching what is behind.
	back.Active = true
	back.Visible = false
	back.Parent = screen

	sheet = Instance.new("ImageButton")
	sheet.Name = "Sheet"
	sheet.AnchorPoint = Vector2.new(0.5, 0.5)
	sheet.BackgroundTransparency = 1
	sheet.AutoButtonColor = false
	-- A controller uses the button in the corner instead.
	sheet.Selectable = false
	sheet.Parent = back

	-- The buttons keep to the corners, off the page.
	local buttons = Instance.new("Frame")
	buttons.Name = "Buttons"
	buttons.BackgroundTransparency = 1
	buttons.AnchorPoint = Vector2.new(0.5, 0.5)
	buttons.Position = UDim2.fromScale(0.5, 0.5)
	buttons.ZIndex = 2
	buttons.Parent = back
	corner = Interface.scaleWithScreen(buttons, Theme.WindowMinScale)
	local function fit()
		buttons.Size = UDim2.fromScale(1 / corner.Scale, 1 / corner.Scale)
	end
	fit()
	corner:GetPropertyChangedSignal("Scale"):Connect(fit)

	local size = UDim2.fromOffset(210, 60)
	closeButton = Interface.createButton("CloseButton", size, 25, buttons, onClose)
	closeButton.button.AnchorPoint = Vector2.new(1, 1)
	closeButton.button.Position = UDim2.new(1, -28, 1, -28)
	-- Lets the mouse go while the page is open, even in first person.
	closeButton.button.Modal = true
	closerButton = Interface.createButton("CloserButton", size, 25, buttons, function()
		toggle(nil)
	end)
	closerButton.button.AnchorPoint = Vector2.new(1, 1)
	closerButton.button.Position = UDim2.new(1, -28, 1, -104)
	backButton = Interface.createButton("BackButton", size, 25, buttons, onBack)
	backButton.button.AnchorPoint = Vector2.new(0, 1)
	backButton.button.Position = UDim2.new(0, 28, 1, -28)
	backButton.setText("Back")
	foundBy = Interface.createText("FoundBy", 21, Theme.Bone, buttons)
	foundBy.AnchorPoint = Vector2.new(0, 1)
	foundBy.Size = UDim2.fromOffset(230, 60)
	foundBy.TextWrapped = true
	foundBy.TextYAlignment = Enum.TextYAlignment.Bottom

	followDrags()
end

-- Shows a page from Documents that has a Picture.
function PaperSheet.show(id: string, options: Options)
	if shown ~= id then
		isClose, offset = false, Vector2.zero
	end
	shown = id
	sheet.Image = `rbxassetid://{Documents[id].Picture}`
	sheet:SetAttribute("Title", Documents[id].Title)
	foundBy.Text = if options.foundBy then `Found by {options.foundBy}` else ""
	foundBy.Position = UDim2.new(0, 28, 1, if options.canGoBack then -104 else -28)
	backButton.setVisible(options.canGoBack)
	closeButton.setText(if options.canGoBack then "Close" else "Put it down")
	back.Visible = true
	place(true)
	Interface.focusForGamepad({ closeButton, closerButton, backButton }, "Journal")
end

function PaperSheet.hide()
	shown = nil
	back.Visible = false
end

-- Fetches the pages ahead of time, so none opens as an empty sheet.
function PaperSheet.preload()
	local pictures = {}
	for _, document in Documents do
		if document.Picture then
			local picture = Instance.new("ImageLabel")
			picture.Image = `rbxassetid://{document.Picture}`
			table.insert(pictures, picture)
		end
	end
	ContentProvider:PreloadAsync(pictures)
end

return PaperSheet
