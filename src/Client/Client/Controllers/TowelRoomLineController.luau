--!strict
-- The line at the bottom of the screen while room 1207 is open: what to do, and
-- how many players are in the opening. Also the black screen of being caught.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Room1207
local HotelSounds = require(script.Parent.Parent:WaitForChild("HotelSounds"))
local Interface = require(script.Parent.Parent:WaitForChild("Interface"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))

local TowelRoomLineController = {}

local screen: ScreenGui
local words: TextLabel
local count: TextLabel
local countScale: UIScale
local cover: Frame
local blackouts = 0

local function createLine(name: string, size: number, fromBottom: number, parent: Instance): TextLabel
	local label = Interface.createText(name, size, Theme.Bone, parent)
	label.AnchorPoint = Vector2.new(0.5, 1)
	label.Position = UDim2.new(0.5, 0, 1, -fromBottom)
	label.Size = UDim2.new(1, 0, 0, size + 4)
	label.TextXAlignment = Enum.TextXAlignment.Center
	local edge = Instance.new("UIStroke")
	edge.Color = Theme.Black
	edge.Thickness = 2
	edge.Transparency = 0.1
	edge.Parent = label
	return label
end

local function setLine(text: string, number: string)
	screen.Enabled = text ~= ""
	words.Text = text
	-- Without a number, the words sit where the number was.
	words.Position = UDim2.new(0.5, 0, 1, if number == "" then 0 else -36)
	if number ~= count.Text and number ~= "" and count.Text ~= "" then
		countScale.Scale = 1.25
		TweenService:Create(countScale, TweenInfo.new(0.35), { Scale = 1 }):Play()
	end
	count.Text = number
end

local function blackOut()
	blackouts += 1
	local this = blackouts
	cover.Visible = true
	TweenService:Create(cover, TweenInfo.new(0.12), { BackgroundTransparency = 0 }):Play()
	task.wait(0.35)
	HotelSounds.play("TowelDrop", game:GetService("SoundService"))
	task.wait(Config.BlackoutSeconds)
	if blackouts ~= this then
		return
	end
	-- Eyes opening.
	local wake = TweenService:Create(cover, TweenInfo.new(Config.WakeSeconds, Enum.EasingStyle.Sine), { BackgroundTransparency = 1 })
	wake:Play()
	wake.Completed:Wait()
	if blackouts == this then
		cover.Visible = false
	end
end

local function clear()
	setLine("", "")
	blackouts += 1
	cover.Visible = false
	cover.BackgroundTransparency = 1
end

function TowelRoomLineController.Start()
	screen = Interface.createScreen("TowelRoomLine", 2)
	screen.Enabled = false
	-- Above the bar that shows how much running is left.
	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.Position = UDim2.new(0.5, 0, 1, -44)
	holder.Size = UDim2.fromOffset(700, 72)
	holder.Parent = screen
	Interface.scaleWithScreen(holder, 0.7)
	words = createLine("Task", 26, 36, holder)
	count = createLine("Count", 30, 0, holder)
	countScale = Instance.new("UIScale")
	countScale.Parent = count

	local dark = Interface.createScreen("Blackout", 7)
	dark.ScreenInsets = Enum.ScreenInsets.None
	cover = Instance.new("Frame")
	cover.Name = "Cover"
	cover.BackgroundColor3 = Color3.new(0, 0, 0)
	cover.BackgroundTransparency = 1
	cover.BorderSizePixel = 0
	cover.Size = UDim2.fromScale(1, 1)
	cover.Visible = false
	cover.Parent = dark

	local event = ReplicatedStorage:WaitForChild("TowelRoomEvent") :: RemoteEvent
	event.OnClientEvent:Connect(function(action: string, text: string, number: string)
		if action == "Line" then
			setLine(text, number)
		elseif action == "Caught" then
			blackOut()
		elseif action == "Clear" then
			clear()
		end
	end)
	LobbyController.onChanged(function(snapshot)
		if snapshot.phase == "Lobby" then
			clear()
		end
	end)
end

return TowelRoomLineController
