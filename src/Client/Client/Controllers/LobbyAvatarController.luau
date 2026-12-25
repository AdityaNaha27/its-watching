--!strict
-- Keeps one figure in the lobby for every member of the player's own team. The
-- figures exist only on this player's screen, so teams that share a server
-- never see each other. The first member stands in Slot1, the second in Slot2,
-- and so on, so a gap closes by itself when someone leaves.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AvatarConfig = require(Shared:WaitForChild("LobbyConfig")).Avatar
local SessionTypes = require(Shared:WaitForChild("SessionTypes"))
local AvatarBuilder = require(script.Parent.Parent:WaitForChild("AvatarBuilder"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))

type Figure = {
	userId: number,
	slotIndex: number,
	model: Model?,
	isReal: boolean,
}

local LobbyAvatarController = {}

local figures: { [number]: Figure } = {}
local container: Folder
local slots: Instance

local function placeFigure(figure: Figure)
	local slot = slots:FindFirstChild(`Slot{figure.slotIndex}`)
	if figure.model and slot and slot:IsA("BasePart") then
		AvatarBuilder.place(figure.model, slot)
		-- PoseController reads this to choose the pose for the position.
		figure.model:SetAttribute("SlotIndex", figure.slotIndex)
	end
end

local function isCurrent(figure: Figure): boolean
	return figures[figure.userId] == figure
end

-- Swaps in a new model, unless the player left while it was loading.
local function setModel(figure: Figure, model: Model, isReal: boolean)
	if not isCurrent(figure) or (figure.isReal and not isReal) then
		model:Destroy()
		return
	end

	if figure.model then
		figure.model:Destroy()
	end
	model.Name = tostring(figure.userId)
	figure.model = model
	figure.isReal = isReal
	placeFigure(figure)
	model.Parent = container
end

local function showGuard(figure: Figure)
	if figure.model or not isCurrent(figure) then
		return
	end
	local created, result = pcall(AvatarBuilder.createGuard)
	if not created then
		warn(`[Avatar] Could not create the stand-in guard: {result}`)
	elseif figure.model then
		-- The real one arrived first.
		result:Destroy()
	else
		setModel(figure, result, false)
	end
end

local function getAvatarId(userId: number): number
	-- Simulated players have no real avatar, so Studio tests can lend them one.
	if RunService:IsStudio() then
		local player = Players:GetPlayerByUserId(userId)
		local testUserId = player and player:GetAttribute("TestAvatarUserId")
		if type(testUserId) == "number" then
			return testUserId
		end
	end
	return userId
end

local function loadFigure(figure: Figure)
	task.delay(AvatarConfig.GuardAfterSeconds, showGuard, figure)

	local attempt = 0
	while isCurrent(figure) do
		attempt += 1
		local loaded, result = pcall(AvatarBuilder.loadAvatar, getAvatarId(figure.userId))
		if loaded then
			setModel(figure, result, true)
			return
		end

		if attempt == 1 then
			warn(`[Avatar] An avatar did not load, retrying: {result}`)
			task.spawn(showGuard, figure)
		end
		local waits = AvatarConfig.RetrySeconds
		task.wait(waits[math.min(attempt, #waits)])
	end
end

local function refresh(snapshot: SessionTypes.Snapshot)
	local present: { [number]: boolean } = {}
	for index, member in snapshot.members do
		present[member.userId] = true
		local figure = figures[member.userId]
		if not figure then
			local newFigure: Figure = { userId = member.userId, slotIndex = index, model = nil, isReal = false }
			figures[member.userId] = newFigure
			task.spawn(loadFigure, newFigure)
		elseif figure.slotIndex ~= index then
			figure.slotIndex = index
			placeFigure(figure)
		end
	end

	for userId, figure in figures do
		if not present[userId] then
			figures[userId] = nil
			if figure.model then
				figure.model:Destroy()
			end
		end
	end
end

function LobbyAvatarController.Init()
	local lobby = Workspace:WaitForChild("Lobby")
	slots = lobby:WaitForChild("Slots")
	container = Instance.new("Folder")
	container.Name = "Avatars"
	container.Parent = lobby
end

function LobbyAvatarController.Start()
	LobbyController.onChanged(refresh)
end

return LobbyAvatarController
