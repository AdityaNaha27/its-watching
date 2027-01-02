--!strict
-- What this player sees of their lives: how many are left while the screen is
-- black, the end of the last one, and the choice when nobody is left. In between
-- WatchController lets them watch. LivesService decides everything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Lives
local Interface = require(script.Parent.Parent:WaitForChild("Interface"))
local LivesOffer = require(script.Parent.Parent:WaitForChild("LivesOffer"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local HotelMenuController = require(script.Parent:WaitForChild("HotelMenuController"))
local JournalController = require(script.Parent:WaitForChild("JournalController"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))
local WatchController = require(script.Parent:WaitForChild("WatchController"))

local WINDOW = "NobodyLeft"

local LivesController = {}

local event: RemoteEvent
local screen: ScreenGui
local cover: Frame
local title: TextLabel
local note: TextLabel
local buttons: Frame
local againButton: Interface.PaperButton
local lobbyButton: Interface.PaperButton
local offerHolder: Frame
local offerButton: Interface.PaperButton
-- Goes up whenever the screen shows something else.
local count = 0
local isChoosing = false
local hasPicked = false
-- From the moment nobody is left until someone is back.
local isOver = false
local lastPhase = ""

local sounds: { [string]: Sound } = {}

local function play(name: string, speed: number?)
	for _, sound in sounds do
		sound:Stop()
	end
	local sound = sounds[name]
	sound.PlaybackSpeed = speed or 1
	sound.TimePosition = 0
	sound:Play()
end

local function fade(object: GuiObject, goal: { [string]: any }, seconds: number)
	TweenService:Create(object, TweenInfo.new(seconds, Enum.EasingStyle.Sine), goal):Play()
end

local function setCover(isDark: boolean, seconds: number)
	fade(cover, { BackgroundTransparency = if isDark then 0 else 1 }, seconds)
end

local function clearChoice()
	isOver = false
	if isChoosing then
		isChoosing = false
		buttons.Visible, offerHolder.Visible = false, false
		Interface.setActiveWindow(nil)
	end
	note.TextTransparency = 1
end

local function showLost(left: number)
	count += 1
	local this = count
	-- Lower still when it was the last but one.
	play("Lost", if left == 1 then 0.84 else 1)
	title.Text = if left == 1 then "1 life left" else `{left} lives left`
	title.TextColor3 = if left == 1 then Theme.Stamp else Theme.Bone
	fade(title, { TextTransparency = 0 }, 0.5)
	task.wait(Config.CountSeconds)
	if count == this then
		fade(title, { TextTransparency = 1 }, 0.6)
	end
end

-- Whoever is host may change while it is up.
local function drawChoice()
	if not isChoosing then
		return
	end
	local snapshot = LobbyController.getSnapshot()
	local host = snapshot and snapshot.members[1]
	local isHost = host ~= nil and host.userId == Players.LocalPlayer.UserId
	buttons.Visible = isHost and not hasPicked
	note.Text = if isHost then "" else `{if host then host.displayName else "The host"} is choosing what happens next`
	offerHolder.Visible = not hasPicked
	if buttons.Visible then
		Interface.focusForGamepad({ againButton, lobbyButton, offerButton }, WINDOW)
	elseif offerHolder.Visible then
		Interface.focusForGamepad({ offerButton }, WINDOW)
	end
end

local function showNobodyLeft()
	count += 1
	isOver = true
	local this = count
	JournalController.close()
	HotelMenuController.close()
	setCover(true, 0.8)
	fade(title, { TextTransparency = 1 }, 0.4)
	task.wait(1)
	if count ~= this then
		return
	end
	WatchController.stop()
	Players.LocalPlayer.CameraMode = Enum.CameraMode.Classic
	play("Nobody")
	title.Text = Config.NobodyText
	title.TextColor3 = Theme.Bone
	fade(title, { TextTransparency = 0 }, 1.2)
	task.wait(1.4)
	if count ~= this then
		return
	end
	isChoosing, hasPicked = true, false
	Interface.setActiveWindow(WINDOW)
	fade(note, { TextTransparency = 0 }, 0.8)
	drawChoice()
end

local function showOut()
	count += 1
	local this = count
	JournalController.close()
	HotelMenuController.close()
	cover.BackgroundTransparency = 0
	play("Out")
	title.Text = Config.OutText
	title.TextColor3 = Theme.Bone
	fade(title, { TextTransparency = 0 }, 1)
	task.wait(Config.OutSeconds)
	if count ~= this then
		return
	end
	if event:GetAttribute("NobodyLeft") then
		showNobodyLeft()
		return
	end
	fade(title, { TextTransparency = 1 }, 0.8)
	WatchController.start()
	setCover(false, 1.4)
end

-- Someone else came back, so there is somebody to watch again.
local function goOnWatching()
	if not isOver then
		return
	end
	count += 1
	clearChoice()
	fade(title, { TextTransparency = 1 }, 0.5)
	WatchController.start()
	setCover(false, 1.4)
end

local function clear()
	count += 1
	WatchController.stop()
	clearChoice()
	title.TextTransparency = 1
	cover.BackgroundTransparency = 1
end

local function goAgain()
	count += 1
	setCover(true, 0.4)
	clearChoice()
	fade(title, { TextTransparency = 1 }, 0.6)
	task.wait(0.45)
	WatchController.stop()
end

local function create()
	-- Above the black screen of being caught.
	screen = Interface.createScreen("Lives", 9)
	screen.ScreenInsets = Enum.ScreenInsets.None
	cover = Instance.new("Frame")
	cover.Name = "Cover"
	cover.BackgroundColor3 = Color3.new(0, 0, 0)
	cover.BackgroundTransparency = 1
	cover.BorderSizePixel = 0
	cover.Size = UDim2.fromScale(1, 1)
	cover.Parent = screen
	local holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromOffset(900, 380)
	Interface.scaleWithScreen(holder, 0.62)
	holder.Parent = screen
	local function addText(name: string, size: number, y: number): TextLabel
		local label = Interface.createText(name, size, Theme.Bone, holder)
		label.Position = UDim2.fromOffset(0, y)
		label.Size = UDim2.new(1, 0, 0, size + 14)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextTransparency = 1
		return label
	end
	title = addText("Title", 54, 118)
	note = addText("Note", 26, 214)
	note.TextColor3 = Theme.PaperWorn
	buttons = Instance.new("Frame")
	buttons.Name = "Buttons"
	buttons.BackgroundTransparency = 1
	buttons.Position = UDim2.fromOffset(0, 218)
	buttons.Size = UDim2.new(1, 0, 0, 90)
	buttons.Visible = false
	buttons.Parent = holder
	againButton = Interface.createButton("Again", UDim2.fromOffset(400, 84), 28, buttons, function()
		if isChoosing and not hasPicked then
			hasPicked = true
			drawChoice()
			event:FireServer("Again")
		end
	end)
	againButton.setText("Try floor 13 again")
	againButton.button.Position = UDim2.fromOffset(30, 0)
	againButton.button.Modal = true
	lobbyButton = Interface.createButton("Lobby", UDim2.fromOffset(400, 84), 28, buttons, function()
		if isChoosing and not hasPicked then
			hasPicked = true
			drawChoice()
			LobbyController.cancelRun()
		end
	end)
	lobbyButton.setText("Back to the lobby")
	lobbyButton.button.AnchorPoint = Vector2.new(1, 0)
	lobbyButton.button.Position = UDim2.new(1, -30, 0, 0)
	-- Everybody can do this one, not only the host.
	offerHolder = Instance.new("Frame")
	offerHolder.Name = "Offer"
	offerHolder.BackgroundTransparency = 1
	offerHolder.Position = UDim2.fromOffset(0, 326)
	offerHolder.Size = UDim2.new(1, 0, 0, 80)
	offerHolder.Visible = false
	offerHolder.Parent = holder
	offerButton = LivesOffer.createButton(offerHolder)
	offerButton.button.AnchorPoint = Vector2.new(0.5, 0)
	offerButton.button.Position = UDim2.fromScale(0.5, 0)
	LivesOffer.onChanged(drawChoice)
end

function LivesController.Start()
	event = ReplicatedStorage:WaitForChild("LivesEvent") :: RemoteEvent
	create()
	LivesOffer.start()
	for name, settings in Config.Sounds do
		local sound = Instance.new("Sound")
		sound.Name = `Lives{name}`
		sound.SoundId = `rbxassetid://{settings.Id}`
		sound.Volume = settings.Volume
		sound.Parent = SoundService
		sounds[name] = sound
	end
	event.OnClientEvent:Connect(function(action: string, left: number)
		if not HotelController.isInside() then
			return
		elseif action == "Lost" then
			showLost(left)
		elseif action == "Out" then
			showOut()
		elseif action == "Again" then
			goAgain()
		elseif action == "Back" then
			goOnWatching()
		end
	end)
	event:GetAttributeChangedSignal("NobodyLeft"):Connect(function()
		-- Someone who was just caught finishes reading first.
		if event:GetAttribute("NobodyLeft") and WatchController.isWatching() then
			showNobodyLeft()
		end
	end)
	-- A new body, so the screen opens again.
	HotelController.onCharacter(function()
		if Players.LocalPlayer:GetAttribute("Out") then
			return
		end
		if cover.BackgroundTransparency < 1 or WatchController.isWatching() then
			count += 1
			WatchController.stop()
			Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
			clearChoice()
			title.TextTransparency = 1
			task.wait(0.3)
			setCover(false, Config.FadeSeconds * 1.5)
		end
	end)
	LobbyController.onChanged(function(snapshot)
		if snapshot.phase == "Lobby" then
			clear()
		else
			-- The way to the lobby failed, so they may choose again.
			if snapshot.phase == "InRun" and lastPhase == "Leaving" then
				hasPicked = false
			end
			drawChoice()
		end
		lastPhase = snapshot.phase
	end)
	Interface.onPreferredInputChanged(drawChoice)
end

return LivesController
