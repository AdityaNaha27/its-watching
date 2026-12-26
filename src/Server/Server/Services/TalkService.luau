--!strict
-- People who can be talked to. Everyone nearby hears each line, and the team
-- shares one place in the conversation, so no line is heard twice by accident.
-- A person is a model of kind "Talk" with a Who attribute from Dialogue.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("HotelConfig")).Talk
local Dialogue = require(Shared:WaitForChild("Dialogue"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))

local TalkService = {}

local spoken: { [string]: number } = {}
local busyUntil: { [string]: number } = {}

local function talk(_: Player, object: Instance)
	local who = object:GetAttribute("Who")
	local speaker = if type(who) == "string" then Dialogue[who] else nil
	if not speaker or type(who) ~= "string" or os.clock() < (busyUntil[who] or 0) then
		return
	end

	local count = (spoken[who] or 0) + 1
	spoken[who] = count
	local line = speaker.Lines[count]
	if not line then
		line = speaker.Repeats[(count - #speaker.Lines - 1) % #speaker.Repeats + 1]
	end
	local seconds = Config.HoldSeconds + #line * Config.SecondsPerLetter
	busyUntil[who] = os.clock() + seconds

	local from = (object :: Model):GetPivot().Position
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character and HotelService.isInside(player) then
			if (character:GetPivot().Position - from).Magnitude < Config.HearingDistance then
				InteractionService.speak(player, speaker.Name, line)
			end
		end
	end
end

function TalkService.Init()
	InteractionService.register("Talk", talk)
	HotelService.onReset(function()
		table.clear(spoken)
		table.clear(busyUntil)
	end)
end

return TalkService
