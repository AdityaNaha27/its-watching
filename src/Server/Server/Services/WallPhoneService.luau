--!strict
-- The old telephone at the end of floor 13's first corridor. The gate beside it
-- stands open until FirstSightService shuts it in the dark. It starts to ring
-- after the Woman in White has first been seen, until somebody answers. Then
-- the receptionist tells the whole team about her, the line dies, and the gate
-- beside it opens. The server decides when. WallPhoneController shows it, from
-- the attributes Call on the telephone and Open on the gate. Settings are
-- under WallPhone in ScareConfig, and the words are in Dialogue.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("ScareConfig")).WallPhone
local Talk = require(Shared:WaitForChild("HotelConfig")).Talk
local Dialogue = require(Shared:WaitForChild("Dialogue"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))
local JournalService = require(script.Parent:WaitForChild("JournalService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))
local TalkService = require(script.Parent:WaitForChild("TalkService"))

-- Quiet: nothing yet. Ringing, Talking. Humming: she can be heard too.
-- Listening: her humming has stopped. Dead: so has the line.
export type Call = "Quiet" | "Ringing" | "Talking" | "Humming" | "Listening" | "Dead"

local WallPhoneService = {}

local TAG = "Interactable"

local phone: Model
local bell: BasePart
local gate: Model
local blocker: BasePart
local call: Call = "Quiet"
local finishedListeners: { () -> () } = {}
-- Goes up at every reset, so anything still waiting knows to stop.
local run = 0

local function setCall(new: Call)
	call = new
	phone:SetAttribute("Call", new)
end

local function setUsable(object: Instance, usable: boolean)
	if usable then
		CollectionService:AddTag(object, TAG)
	else
		CollectionService:RemoveTag(object, TAG)
	end
end

local function setGate(isOpen: boolean)
	gate:SetAttribute("Open", isOpen)
	setUsable(blocker, not isOpen)
	blocker.CanQuery = not isOpen
	blocker.CanCollide = not isOpen
end

local function getTeam(): { Player }
	local team = {}
	for _, player in Players:GetPlayers() do
		if HotelService.isInside(player) then
			table.insert(team, player)
		end
	end
	return team
end

local function ring()
	if call ~= "Quiet" then
		return
	end
	local this = run
	setCall("Ringing")
	phone:SetAttribute("Prompt", "Answer")
	setUsable(phone, true)
	JournalService.setJob("A telephone is ringing at the end of the corridor. Answer it.")
	InteractionService.announce("A telephone is ringing at the end of the corridor")
	while run == this and call == "Ringing" do
		InteractionService.playSound("WallPhoneRing", bell)
		task.wait(Config.RingEvery)
	end
end

-- Waits, then says whether the same shift is still going.
local function pause(this: number, seconds: number): boolean
	task.wait(seconds)
	return run == this
end

-- It goes on even if whoever answered has left the game.
local function speak(this: number): boolean
	local lines = Dialogue.WallPhone.Lines[1] :: { string }
	for index, written in lines do
		if index == Config.HumLine then
			setCall("Humming")
		end
		local team = getTeam()
		local line = TalkService.fitToTeam(written, #team)
		for _, player in team do
			InteractionService.speak(player, Dialogue.WallPhone.Name, line)
		end
		if not pause(this, #line * Talk.SecondsPerLetter) then
			return false
		end
		if index < #lines and not pause(this, Talk.HoldSeconds) then
			return false
		end
	end
	return true
end

local function answer(player: Player)
	if call ~= "Ringing" then
		if call == "Dead" then
			InteractionService.say(player, "The line is dead")
		end
		return
	end
	local this = run
	setCall("Talking")
	setUsable(phone, false)
	-- Nothing on screen but her words.
	setUsable(blocker, false)
	InteractionService.playSound("PhoneUp", bell)
	if not pause(this, Config.SpeaksAfter) or not speak(this) then
		return
	end
	setCall("Listening")
	if not pause(this, Config.CrackleAfterHum) then
		return
	end
	setCall("Dead")
	phone:SetAttribute("Prompt", "Listen")
	setUsable(phone, true)
	if not pause(this, Config.SilenceSeconds) then
		return
	end
	InteractionService.playSound("Unlock", blocker)
	if not pause(this, Config.OpensAfter) then
		return
	end
	setGate(true)
	JournalService.setJob("The lift has no power. Follow the glow to the generator. If the humming stops, hide.")
	InteractionService.announce("The gate is open. Follow the glow to the generator")
	for _, listener in finishedListeners do
		task.spawn(listener)
	end
end

local function tryGate(player: Player)
	InteractionService.playSound("Locked", blocker)
	InteractionService.say(player, if call == "Ringing" then "Locked. Somebody should answer that telephone" else "Locked")
end

local function reset()
	run += 1
	setUsable(phone, false)
	setCall("Quiet")
	setGate(true)
end

-- Once she has gone. The telephone waits a little longer.
function WallPhoneService.begin()
	local this = run
	setGate(false)
	task.delay(Config.RingAfter, function()
		if run == this then
			ring()
		end
	end)
end

-- Calls the listener once the call is over and the gate has opened.
function WallPhoneService.onFinished(listener: () -> ())
	table.insert(finishedListeners, listener)
end

-- In the dark, as the Woman in White leaves.
function WallPhoneService.shutGate()
	setGate(false)
end

-- For the test menu, which skips the call.
function WallPhoneService.openGate()
	setGate(true)
end

-- For the automatic tests.
function WallPhoneService.getState(): { call: Call, isOpen: boolean }
	return { call = call, isOpen = gate:GetAttribute("Open") == true }
end

function WallPhoneService.Init()
	local floor = (Workspace:WaitForChild("Hotel") :: any).Floor13
	phone, gate = floor.WallPhone, floor.Gate
	bell = phone:FindFirstChild("Touch") :: BasePart
	blocker = gate:FindFirstChild("Blocker") :: BasePart
	InteractionService.register("WallPhone", answer)
	InteractionService.register("Gate", tryGate)
	HotelService.onReset(reset)
	-- Puts everyone near the gate, shuts it, and lets it ring.
	ScareService.addShortcut("WallPhone", "Floor 13: the telephone rings", function()
		reset()
		setGate(false)
		for index, player in getTeam() do
			if player.Character then
				local spot = Vector3.new((index % 3 - 1) * 1.8, 183, 1002)
				player.Character:PivotTo(CFrame.lookAt(spot, spot + Vector3.zAxis))
			end
		end
		task.spawn(ring)
	end)
end

WallPhoneService.Start = reset

return WallPhoneService
