--!strict
-- The team's shared journal: the current job, the key items found, and the
-- papers read. Everyone sees the same one. It empties when a run ends.
-- A paper is an object of kind "Paper" with a Paper attribute from Documents.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Documents = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Documents"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))

type Entry = { name: string, by: string }
type State = { job: string, items: { Entry }, papers: { Entry } }

local JournalService = {}

local ASKS_PER_SECOND = 2

local event: RemoteEvent
local state: State = { job = "", items = {}, papers = {} }
local lastAsk: { [Player]: number } = {}

local function share()
	for _, player in Players:GetPlayers() do
		if HotelService.isInside(player) then
			event:FireClient(player, "State", state)
		end
	end
end

-- What the team should do next, in a sentence or two.
function JournalService.setJob(job: string)
	if state.job ~= job then
		state.job = job
		share()
	end
end

function JournalService.addItem(name: string, by: string)
	table.insert(state.items, { name = name, by = by })
	share()
end

-- Forgets every item whose name begins like this.
function JournalService.removeItems(prefix: string)
	for index = #state.items, 1, -1 do
		if state.items[index].name:sub(1, #prefix) == prefix then
			table.remove(state.items, index)
		end
	end
	share()
end

local function read(player: Player, object: Instance)
	local id = object:GetAttribute("Paper")
	local document = if type(id) == "string" then Documents[id] else nil
	if type(id) ~= "string" or not document then
		return
	end
	local isNew = true
	for _, paper in state.papers do
		if paper.name == id then
			isNew = false
		end
	end
	if isNew then
		table.insert(state.papers, { name = id, by = player.DisplayName })
		share()
		InteractionService.sayToAll(`{player.DisplayName} found {document.Found}`)
	end
	-- Only the person who picked it up sees the page. It stays where it was.
	event:FireClient(player, "Read", id)
end

function JournalService.Init()
	event = Instance.new("RemoteEvent")
	event.Name = "JournalEvent"
	event.Parent = ReplicatedStorage
	-- Someone who has just arrived asks for the journal so far.
	event.OnServerEvent:Connect(function(player)
		local now = os.clock()
		if HotelService.isInside(player) and now - (lastAsk[player] or 0) > 1 / ASKS_PER_SECOND then
			lastAsk[player] = now
			event:FireClient(player, "State", state)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastAsk[player] = nil
	end)
	InteractionService.register("Paper", read)
	HotelService.onReset(function()
		state = { job = "", items = {}, papers = {} }
	end)
end

return JournalService
