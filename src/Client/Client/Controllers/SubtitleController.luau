--!strict
-- Shows what people say, one letter at a time, like a typewriter.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Talk
local Interface = require(script.Parent.Parent:WaitForChild("Interface"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))

local SubtitleController = {}

local label: TextLabel
local edge: UIStroke
local count = 0

local function speak(name: string, line: string)
	if not HotelController.isInside() then
		return
	end
	count += 1
	local this = count
	-- Clear of the buttons under a phone player's thumbs.
	local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	label.Position = UDim2.fromScale(0.5, if isTouch then 0.32 else 0.82)
	label.Text = `{name}:  "{line}"`
	label.TextTransparency = 0
	edge.Transparency = 0.1
	-- The name is there at once; the words follow.
	local letters = utf8.len(label.Text) or #label.Text
	for index = #name + 3, letters do
		label.MaxVisibleGraphemes = index
		task.wait(Config.SecondsPerLetter)
		if count ~= this then
			return
		end
	end
	task.wait(Config.HoldSeconds)
	if count == this then
		TweenService:Create(label, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
		TweenService:Create(edge, TweenInfo.new(0.6), { Transparency = 1 }):Play()
	end
end

function SubtitleController.Start()
	local screen = Interface.createScreen("Subtitles", 4)
	screen.ScreenInsets = Enum.ScreenInsets.None
	label = Interface.createText("Line", 28, Theme.Bone, screen)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Size = UDim2.fromOffset(880, 90)
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextTransparency = 1
	edge = Instance.new("UIStroke")
	edge.Color = Theme.Black
	edge.Thickness = 2
	edge.Transparency = 1
	edge.Parent = label
	Interface.scaleWithScreen(label, Theme.WindowMinScale)

	local event = ReplicatedStorage:WaitForChild("InteractionEvent") :: RemoteEvent
	event.OnClientEvent:Connect(function(action: string, name: string, line: string)
		if action == "Speak" then
			speak(name, line)
		end
	end)
	LobbyController.onChanged(function(snapshot)
		if snapshot.phase == "Lobby" then
			count += 1
			label.TextTransparency = 1
			edge.Transparency = 1
		end
	end)
end

return SubtitleController
