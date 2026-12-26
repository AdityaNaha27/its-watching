--!strict
-- Switches this player between the lobby and the hotel: the camera, the lobby's
-- sounds and screens, and the darkness in between.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SessionTypes = require(Shared:WaitForChild("SessionTypes"))
local Interface = require(script.Parent.Parent:WaitForChild("Interface"))
local LobbySounds = require(script.Parent.Parent:WaitForChild("LobbySounds"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local LobbyCameraController = require(script.Parent:WaitForChild("LobbyCameraController"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))

local FADE_SECONDS = 1.2

local HotelController = {}

local localPlayer = Players.LocalPlayer
local screen: ScreenGui
local cover: Frame
local isInside = false
local lastPhase: SessionTypes.Phase? = nil
local enteredListeners: { () -> () } = {}
local characterListeners: { (Model) -> () } = {}

-- Calls the listener each time this player can see the hotel.
function HotelController.onEntered(listener: () -> ())
	table.insert(enteredListeners, listener)
end

-- Calls the listener with each new body this player gets in the hotel.
function HotelController.onCharacter(listener: (Model) -> ())
	table.insert(characterListeners, listener)
end

function HotelController.isInside(): boolean
	return isInside
end

local function setLobbyActive(active: boolean)
	LobbySounds.SetActive(active)
	for _, gui in localPlayer:WaitForChild("PlayerGui"):GetChildren() do
		if gui.Name == "Feed" and gui:IsA("SurfaceGui") then
			gui.Enabled = active
		end
	end
	if active then
		LobbyCameraController.enable()
	else
		LobbyCameraController.disable()
	end
end

local function fadeCover(transparency: number)
	screen.Enabled = true
	local tween = TweenService:Create(cover, TweenInfo.new(FADE_SECONDS), { BackgroundTransparency = transparency })
	tween.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and transparency == 1 then
			screen.Enabled = false
		end
	end)
	tween:Play()
end

local function onCharacterAdded(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 20)
	local root = character:WaitForChild("HumanoidRootPart", 20)
	if not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	while character.Parent and not character:GetAttribute("Placed") do
		task.wait()
	end
	if not character.Parent then
		return
	end

	if not isInside then
		isInside = true
		setLobbyActive(false)
	end
	localPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
	local camera = Workspace.CurrentCamera
	-- Start out facing the way the body faces, towards the doors.
	camera.CFrame = root.CFrame + Vector3.new(0, 1.5, 0)
	camera.CameraSubject = humanoid :: Humanoid
	camera.CameraType = Enum.CameraType.Custom
	for _, listener in characterListeners do
		task.spawn(listener, character)
	end
	-- One frame for the camera to settle before anything is uncovered.
	task.wait(0.15)
	for _, listener in enteredListeners do
		task.spawn(listener)
	end
end

local function onChanged(snapshot: SessionTypes.Snapshot)
	local previous = lastPhase
	lastPhase = snapshot.phase
	if snapshot.phase == "Leaving" and previous == "InRun" then
		fadeCover(0)
	elseif snapshot.phase == "InRun" and previous == "Leaving" and isInside then
		-- The way back failed, so carry on.
		fadeCover(1)
	elseif snapshot.phase == "Lobby" and isInside then
		isInside = false
		cover.BackgroundTransparency = 0
		localPlayer.CameraMode = Enum.CameraMode.Classic
		setLobbyActive(true)
		fadeCover(1)
	end
end

function HotelController.Start()
	screen = Interface.createScreen("HotelScreen", 8)
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Enabled = false
	cover = Instance.new("Frame")
	cover.Name = "Cover"
	cover.BackgroundColor3 = Theme.Black
	cover.BackgroundTransparency = 1
	cover.BorderSizePixel = 0
	cover.Size = UDim2.fromScale(1, 1)
	cover.Parent = screen

	localPlayer.CharacterAdded:Connect(onCharacterAdded)
	if localPlayer.Character then
		task.spawn(onCharacterAdded, localPlayer.Character)
	end
	LobbyController.onChanged(onChanged)
end

return HotelController
