--!strict
-- The one way players use things in the hotel. Anything with the
-- "Interactable" tag can be used. Its Kind attribute decides what happens, and
-- its Prompt attribute is the word players see.
-- Other services register what each kind does.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Interaction
local HotelService = require(script.Parent:WaitForChild("HotelService"))

export type Handler = (player: Player, object: Instance) -> ()

local TAG = "Interactable"

local InteractionService = {}

local event: RemoteEvent
local handlers: { [string]: Handler } = {}
local lastUse: { [Player]: number } = {}

function InteractionService.register(kind: string, handler: Handler)
	handlers[kind] = handler
end

-- Everything of one kind in the hotel.
function InteractionService.getAll(kind: string): { Instance }
	local result = {}
	for _, object in CollectionService:GetTagged(TAG) do
		if object:GetAttribute("Kind") == kind then
			table.insert(result, object)
		end
	end
	return result
end

-- A short line of text on one player's screen.
function InteractionService.say(player: Player, text: string)
	event:FireClient(player, "Say", text)
end

function InteractionService.sayToAll(text: string)
	for _, player in Players:GetPlayers() do
		if HotelService.isInside(player) then
			event:FireClient(player, "Say", text)
		end
	end
end

-- Something said aloud by a person in the hotel.
function InteractionService.speak(player: Player, name: string, line: string)
	event:FireClient(player, "Speak", name, line)
end

-- Tells the whole team, wherever they are, about something that matters. It
-- has its own place on screen, and nothing can replace it before it is read.
function InteractionService.announce(text: string)
	for _, player in Players:GetPlayers() do
		if HotelService.isInside(player) then
			event:FireClient(player, "Announce", text)
		end
	end
end

-- Plays a sound from HotelConfig.Sound.Effects where everyone nearby hears it.
function InteractionService.playSound(name: string, at: BasePart)
	event:FireAllClients("Sound", name, at)
end

-- The same, but it comes from nowhere and everyone hears it.
function InteractionService.playEverywhere(name: string)
	event:FireAllClients("Sound", name, SoundService)
end

local function getParts(object: Instance): { BasePart }
	local parts = {}
	if object:IsA("BasePart") then
		table.insert(parts, object)
	end
	for _, part in object:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
		end
	end
	return parts
end

-- Close enough, and nothing solid in between.
local function canReach(character: Model, object: Instance): boolean
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return false
	end
	local from = head.Position
	local nearest, distance = nil :: Vector3?, math.huge
	-- People are reached by their face. Their hands may be behind a desk.
	for _, part in getParts(object:FindFirstChild("Head") or object) do
		local point = part:GetClosestPointOnSurface(from)
		local away = (point - from).Magnitude
		if away < distance then
			nearest, distance = point, away
		end
	end
	if not nearest or distance > Config.Distance + Config.ServerSlack then
		return false
	end

	local params = RaycastParams.new()
	local ignored: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignored, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignored
	local result = workspace:Raycast(from, nearest - from, params)
	return result == nil
		or result.Instance == object
		or result.Instance:IsDescendantOf(object)
		or (result.Position - nearest).Magnitude < 0.3
end

local function onUse(player: Player, object: unknown)
	local now = os.clock()
	if now - (lastUse[player] or 0) < Config.CooldownSeconds then
		return
	end
	lastUse[player] = now
	if typeof(object) ~= "Instance" or not object:HasTag(TAG) or not object:IsDescendantOf(workspace) then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 or not HotelService.isInside(player) then
		return
	end
	local kind = object:GetAttribute("Kind")
	local handler = if type(kind) == "string" then handlers[kind] else nil
	if handler and canReach(character, object) then
		handler(player, object)
	end
end

function InteractionService.Init()
	event = Instance.new("RemoteEvent")
	event.Name = "InteractionEvent"
	event.Parent = ReplicatedStorage
	event.OnServerEvent:Connect(onUse)
	Players.PlayerRemoving:Connect(function(player)
		lastUse[player] = nil
	end)
end

return InteractionService
