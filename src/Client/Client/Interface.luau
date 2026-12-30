--!strict
-- Small building blocks shared by every screen.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Theme = require(script.Parent:WaitForChild("Theme"))

local Interface = {}

-- A finger on a sheet of paper, by art/music/papertap.py.
local tap = Instance.new("Sound")
tap.Name = "PaperTap"
tap.SoundId = "rbxassetid://118887838758648"
tap.Volume = 0.8
tap.Parent = SoundService

-- The window that currently owns the controller highlight, if any.
local activeWindow: string? = nil
local windowListeners: { () -> () } = {}

export type PaperButton = {
	button: TextButton,
	setText: (string) -> (),
	-- A smaller second line. Pass "" to remove it.
	setNote: (string) -> (),
	setEnabled: (boolean) -> (),
	setVisible: (boolean) -> (),
}

function Interface.createScreen(name: string, displayOrder: number): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name = name
	screen.DisplayOrder = displayOrder
	screen.ResetOnSpawn = false
	screen.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return screen
end

-- Keeps the object a sensible size on every screen, from phones to televisions.
-- Windows full of buttons pass a larger minimum, so fingers can hit them.
function Interface.scaleWithScreen(object: GuiObject, minScale: number?): UIScale
	local scale = Instance.new("UIScale")
	scale.Parent = object

	local function update()
		local camera = Workspace.CurrentCamera
		if camera then
			local ratio = camera.ViewportSize / Theme.DesignSize
			scale.Scale = math.clamp(math.min(ratio.X, ratio.Y), minScale or Theme.MinScale, Theme.MaxScale)
		end
	end
	update()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(update)
	end
	return scale
end

function Interface.createText(name: string, size: number, color: Color3, parent: Instance): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Font = Theme.Font
	label.TextSize = size
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = ""
	label.Parent = parent
	return label
end

-- Gives a surface the uneven shade and dark edge of old paper.
function Interface.applyPaper(object: GuiObject, shadeRotation: number)
	object.BackgroundColor3 = Color3.new(1, 1, 1)
	object.BorderSizePixel = 0

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = shadeRotation
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Theme.PaperWorn),
		ColorSequenceKeypoint.new(0.18, Theme.Paper),
		ColorSequenceKeypoint.new(0.7, Theme.Paper),
		ColorSequenceKeypoint.new(1, Theme.PaperWorn),
	})
	gradient.Parent = object

	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Theme.Ink
	edge.Transparency = 0.35
	edge.Thickness = 2
	edge.Parent = object
end

-- `isSilent` is for buttons pressed all the time while playing.
function Interface.createButton(name: string, size: UDim2, textSize: number, parent: Instance, onPressed: () -> (), isSilent: boolean?): PaperButton
	local button = Instance.new("TextButton")
	button.Name = name
	button.Size = size
	button.AutoButtonColor = false
	button.Text = ""
	Interface.applyPaper(button, 90)
	button.Parent = parent

	-- A separate label, because the paper gradient would also tint button text.
	local label = Interface.createText("Label", textSize, Theme.Stamp, button)
	label.Size = UDim2.fromScale(1, 1)
	label.TextXAlignment = Enum.TextXAlignment.Center

	local note = Interface.createText("Note", 19, Theme.InkFaded, button)
	note.AnchorPoint = Vector2.new(0, 1)
	note.Position = UDim2.new(0, 0, 1, -10)
	note.Size = UDim2.new(1, 0, 0, 20)
	note.TextXAlignment = Enum.TextXAlignment.Center

	local outline = Instance.new("Frame")
	outline.BackgroundTransparency = 1
	outline.Size = UDim2.new(1, 10, 1, 10)
	outline.Position = UDim2.fromOffset(-5, -5)
	local outlineStroke = Instance.new("UIStroke")
	outlineStroke.Color = Theme.Bone
	outlineStroke.Thickness = 3
	outlineStroke.Parent = outline
	button.SelectionImageObject = outline

	local enabled = true
	local hovered = false
	local function draw()
		button.BackgroundTransparency = if enabled then 0 else 0.55
		label.TextTransparency = if enabled then 0 else 0.45
		label.TextColor3 = if enabled and hovered then Theme.Ink else Theme.Stamp
	end
	button.MouseEnter:Connect(function()
		hovered = true
		draw()
	end)
	button.MouseLeave:Connect(function()
		hovered = false
		draw()
	end)
	button.Activated:Connect(function()
		if enabled then
			if not isSilent then
				-- Never twice quite the same.
				tap.PlaybackSpeed = 0.94 + math.random() * 0.12
				tap.TimePosition = 0
				tap:Play()
			end
			onPressed()
		end
	end)

	return {
		button = button,
		setText = function(text: string)
			label.Text = text
		end,
		setNote = function(text: string)
			note.Text = text
			label.Size = if text == "" then UDim2.fromScale(1, 1) else UDim2.new(1, 0, 1, -24)
		end,
		setEnabled = function(value: boolean)
			enabled = value
			draw()
		end,
		setVisible = function(value: boolean)
			button.Visible = value
		end,
	}
end

function Interface.setActiveWindow(window: string?)
	activeWindow = window
	GuiService.SelectedObject = nil
	for _, listener in windowListeners do
		listener()
	end
end

function Interface.hasActiveWindow(): boolean
	return activeWindow ~= nil
end

function Interface.onActiveWindowChanged(listener: () -> ())
	table.insert(windowListeners, listener)
end

function Interface.isUsingGamepad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

function Interface.onPreferredInputChanged(listener: () -> ())
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(listener)
end

-- Controllers need one highlighted button. Keeps the current one if it is
-- still usable, otherwise moves to the first visible choice.
-- Screens behind an open window leave the highlight alone.
function Interface.focusForGamepad(choices: { PaperButton }, window: string?)
	if window ~= activeWindow then
		return
	end
	local selected = GuiService.SelectedObject
	if not Interface.isUsingGamepad() then
		-- The player put the controller down, so take the highlight away.
		for _, choice in choices do
			if choice.button == selected then
				GuiService.SelectedObject = nil
			end
		end
		return
	end
	local first: TextButton? = nil
	for _, choice in choices do
		if choice.button.Visible then
			if choice.button == selected then
				return
			end
			first = first or choice.button
		end
	end
	GuiService.SelectedObject = first
end

return Interface
