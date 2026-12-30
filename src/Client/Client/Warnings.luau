--!strict
-- The warnings, written on the dark opening screen the first time a player sees
-- the lobby. Once each time they open the game: never on the way into the hotel
-- or back. NoticeController shows them. The words are in LobbyConfig.Warnings.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig")).Warnings
local Interface = require(script.Parent:WaitForChild("Interface"))
local Theme = require(script.Parent:WaitForChild("Theme"))

-- Travels with the player from server to server, until they close the game.
local SEEN = "SawWarnings"
local WIDTH = 1120

local Warnings = {}

local labels: { TextLabel } = {}

local function write(text: string, size: number, color: Color3, order: number, parent: Instance)
	local label = Interface.createText(`Line{order}`, size, color, parent)
	label.LayoutOrder = order
	label.Size = UDim2.fromOffset(WIDTH, 0)
	label.AutomaticSize = Enum.AutomaticSize.Y
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextTransparency = 1
	label.Text = text
	table.insert(labels, label)
end

local function space(height: number, order: number, parent: Instance)
	local gap = Instance.new("Frame")
	gap.BackgroundTransparency = 1
	gap.LayoutOrder = order
	gap.Size = UDim2.fromOffset(1, height)
	gap.Parent = parent
end

function Warnings.wereSeen(): boolean
	local _, seen = pcall(function()
		return TeleportService:GetTeleportSetting(SEEN)
	end)
	return seen == true
end

function Warnings.markSeen()
	pcall(function()
		TeleportService:SetTeleportSetting(SEEN, true)
	end)
end

function Warnings.create(parent: Instance)
	local page = Instance.new("Frame")
	page.Name = "Warnings"
	page.AnchorPoint = Vector2.new(0.5, 0.5)
	page.BackgroundTransparency = 1
	page.Position = UDim2.fromScale(0.5, 0.5)
	page.Size = UDim2.fromOffset(WIDTH, 600)
	page.Parent = parent
	Interface.scaleWithScreen(page)
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page

	write(Config.Title, 58, Theme.Bone, 1, page)
	space(38, 2, page)
	for index, line in Config.Lines do
		write(line, 33, Theme.Bone, index * 2 + 1, page)
		space(24, index * 2 + 2, page)
	end
	write(Config.Advice, 27, Theme.PaperWorn, 100, page)
end

function Warnings.fade(transparency: number, seconds: number)
	for _, label in labels do
		TweenService:Create(label, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { TextTransparency = transparency }):Play()
	end
end

return Warnings
