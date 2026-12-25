--!strict
-- Keeps one figure in the lobby for every session member. The first member
-- stands in Slot1, the second in Slot2, and so on, so a gap closes by itself
-- when someone leaves.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local AvatarConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LobbyConfig")).Avatar
local AvatarBuilder = require(script.Parent.Parent:WaitForChild("AvatarBuilder"))
local SessionService = require(script.Parent:WaitForChild("SessionService"))

type Figure = {
	player: Player,
	slotIndex: number,
	model: Model?,
	isReal: boolean,
}

local AvatarService = {}

local figures: { [Player]: Figure } = {}
local container: Folder
local slots: Instance

local function placeFigure(figure: Figure)
	local slot = slots:FindFirstChild(`Slot{figure.slotIndex}`)
	if figure.model and slot and slot:IsA("BasePart") then
		AvatarBuilder.place(figure.model, slot)
		-- Clients read this to choose the pose for the position.
		figure.model:SetAttribute("SlotIndex", figure.slotIndex)
	end
end

local function isCurrent(figure: Figure): boolean
	return figures[figure.player] == figure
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
	model.Name = figure.player.Name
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
	if created then
		setModel(figure, result, false)
	else
		warn(`[Avatar] Could not create the stand-in guard: {result}`)
	end
end

local function getUserId(player: Player): number
	-- Simulated players have no real avatar, so Studio tests can lend them one.
	if RunService:IsStudio() then
		local testUserId = player:GetAttribute("TestAvatarUserId")
		if type(testUserId) == "number" then
			return testUserId
		end
	end
	return player.UserId
end

local function loadFigure(figure: Figure)
	task.delay(AvatarConfig.GuardAfterSeconds, showGuard, figure)

	local attempt = 0
	while isCurrent(figure) do
		attempt += 1
		local loaded, result = pcall(AvatarBuilder.loadAvatar, getUserId(figure.player))
		if loaded then
			setModel(figure, result, true)
			return
		end

		if attempt == 1 then
			warn(`[Avatar] {figure.player.Name}'s avatar did not load, retrying: {result}`)
			task.spawn(showGuard, figure)
		end
		local waits = AvatarConfig.RetrySeconds
		task.wait(waits[math.min(attempt, #waits)])
	end
end

local function refresh()
	local present: { [Player]: boolean } = {}
	for index, player in SessionService.getPlayers() do
		present[player] = true
		local figure = figures[player]
		if not figure then
			local newFigure: Figure = { player = player, slotIndex = index, model = nil, isReal = false }
			figures[player] = newFigure
			task.spawn(loadFigure, newFigure)
		elseif figure.slotIndex ~= index then
			figure.slotIndex = index
			placeFigure(figure)
		end
	end

	for player, figure in figures do
		if not present[player] then
			figures[player] = nil
			if figure.model then
				figure.model:Destroy()
			end
		end
	end
end

function AvatarService.Init()
	local lobby = Workspace:WaitForChild("Lobby")
	slots = lobby:WaitForChild("Slots")
	container = Instance.new("Folder")
	container.Name = "Avatars"
	container.Parent = lobby

	SessionService.onChanged(refresh)
end

return AvatarService
