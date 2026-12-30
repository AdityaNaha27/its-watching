--!strict
-- The buttons under a phone player's right thumb. Each controller adds its own.

local Interface = require(script.Parent:WaitForChild("Interface"))

local TouchControls = {}

local TRANSPARENCY = 0.35
local SIZE = Vector2.new(120, 64)
local GAP = 16

local screen: ScreenGui? = nil

local function getScreen(): ScreenGui
	if not screen then
		local new = Interface.createScreen("TouchControls", 2)
		new.Enabled = false
		screen = new
	end
	return screen :: ScreenGui
end

function TouchControls.setVisible(visible: boolean)
	getScreen().Enabled = visible
end

-- Column 0 is furthest right, row 0 is lowest.
function TouchControls.addButton(name: string, text: string, column: number, row: number, onPressed: () -> ())
	local paper = Interface.createButton(name, UDim2.fromOffset(SIZE.X, SIZE.Y), 22, getScreen(), onPressed, true)
	local button = paper.button
	-- Never steps into the controller highlight.
	button.Selectable = false
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.new(1, -28 - column * (SIZE.X + GAP), 1, -36 - row * (SIZE.Y + GAP))
	-- Stays see-through; a tap would otherwise leave it solid.
	button.BackgroundTransparency = TRANSPARENCY
	button:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
		button.BackgroundTransparency = TRANSPARENCY
	end)
	paper.setText(text)
end

return TouchControls
