--!strict
-- Shows each player's name in front of their feet, in the game's own style.
-- It sits low so the host's name never covers the elevator behind them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LobbyConfig = require(Shared:WaitForChild("LobbyConfig"))
local SessionTypes = require(Shared:WaitForChild("SessionTypes"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))

local TagConfig = LobbyConfig.NameTag

local NameTagController = {}

local labels: { TextLabel } = {}

local function createLabel(index: number, slot: BasePart, parent: Instance): TextLabel
	-- A slot faces the camera, so its forward direction is towards the viewer.
	local anchor = Instance.new("Attachment")
	anchor.Name = "NameTagAnchor"
	anchor.Position = Vector3.new(0, TagConfig.HeightOffset, -TagConfig.ForwardOffset)
	anchor.Parent = slot

	local billboard = Instance.new("BillboardGui")
	billboard.Name = `NameTag{index}`
	billboard.Adornee = anchor
	-- Drawn in the scene, not over it. The anchor keeps it clear of the floor.
	billboard.AlwaysOnTop = false
	billboard.ResetOnSpawn = false
	billboard.Size = UDim2.fromScale(TagConfig.Width, TagConfig.Height)

	local label = Instance.new("TextLabel")
	label.Name = "PlayerName"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = TagConfig.Font
	label.TextColor3 = TagConfig.Color
	label.TextScaled = true
	label.Text = ""
	label.Parent = billboard

	local outline = Instance.new("UIStroke")
	outline.Color = TagConfig.OutlineColor
	outline.Thickness = 2
	outline.Parent = label

	billboard.Parent = parent
	return label
end

local function show(snapshot: SessionTypes.Snapshot)
	for index, label in labels do
		local member = if snapshot.phase == "Lobby" then snapshot.members[index] else nil
		label.Text = if member then member.displayName else ""
	end
end

function NameTagController.Start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local slots = Workspace:WaitForChild("Lobby"):WaitForChild("Slots")
	for index = 1, LobbyConfig.MaxPlayers do
		labels[index] = createLabel(index, slots:WaitForChild(`Slot{index}`) :: BasePart, playerGui)
	end
	LobbyController.onChanged(show)
end

return NameTagController
