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

type Listener = (who: string, count: number) -> ()

local spoken: { [string]: number } = {}
local busy: { [string]: boolean } = {}
local listeners: { Listener } = {}
-- Goes up at every reset, so an old conversation knows to stop.
local run = 0

-- Calls the listener once someone has finished speaking, with how many times
-- they have now been talked to.
function TalkService.onSpoken(listener: Listener)
	table.insert(listeners, listener)
end

function TalkService.getCount(who: string): number
	return spoken[who] or 0
end

-- Picks the words for one person or for several.
function TalkService.fitToTeam(line: string, people: number): string
	return (line:gsub("{([^|}]*)|([^}]*)}", if people == 1 then "%1" else "%2"))
end

local function countTeam(): number
	local count = 0
	for _, player in Players:GetPlayers() do
		if HotelService.isInside(player) then
			count += 1
		end
	end
	return count
end

local function sayAloud(object: Model, name: string, line: string)
	local from = object:GetPivot().Position
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character and HotelService.isInside(player) then
			if (character:GetPivot().Position - from).Magnitude < Config.HearingDistance then
				InteractionService.speak(player, name, line)
			end
		end
	end
end

-- Yields until they have finished.
function TalkService.talk(_: Player, object: Instance)
	local who = object:GetAttribute("Who")
	local speaker = if type(who) == "string" then Dialogue[who] else nil
	if not speaker or type(who) ~= "string" or busy[who] then
		return
	end
	busy[who] = true
	local this = run

	local count = (spoken[who] or 0) + 1
	spoken[who] = count
	local entry = speaker.Lines[count]
	if not entry then
		entry = speaker.Repeats[(count - #speaker.Lines - 1) % #speaker.Repeats + 1]
	end
	local lines = if type(entry) == "table" then entry else { entry }
	for _, written in lines do
		local line = TalkService.fitToTeam(written, countTeam())
		sayAloud(object :: Model, speaker.Name, line)
		task.wait(Config.HoldSeconds + #line * Config.SecondsPerLetter)
		if run ~= this then
			return
		end
	end
	busy[who] = nil
	for _, listener in listeners do
		task.spawn(listener, who, count)
	end
end

function TalkService.Init()
	InteractionService.register("Talk", TalkService.talk)
	HotelService.onReset(function()
		run += 1
		table.clear(spoken)
		table.clear(busy)
	end)
end

return TalkService
