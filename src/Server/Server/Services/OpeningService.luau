--!strict
-- Plays the opening for the whole team at once, when everyone is standing in
-- the closed lift. HotelService waits for it before the doors open.
-- OpeningController draws it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("OpeningConfig"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))

local OpeningService = {}

local event: RemoteEvent
local isSkipped = false

-- For the automatic tests, which would only wait for it.
function OpeningService.setSkipped(skipped: boolean)
	isSkipped = skipped
end

-- Yields until it is over, or until the shift has ended.
local function play(isStillOn: () -> boolean)
	if isSkipped then
		return
	end
	event:FireAllClients("Play")
	local ends = os.clock() + Config.Seconds
	while os.clock() < ends and isStillOn() do
		task.wait(0.1)
	end
end

function OpeningService.Init()
	event = Instance.new("RemoteEvent")
	event.Name = "OpeningEvent"
	event.Parent = ReplicatedStorage
	HotelService.beforeDoors(play)
	HotelService.onReset(function()
		event:FireAllClients("Stop")
	end)
	ScareService.addShortcut("Opening", "The opening: the fire, the news and the welcome", function()
		event:FireAllClients("Play")
	end)
end

return OpeningService
