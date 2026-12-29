--!strict
-- The second job of the night. Once camera B is back, somebody looks at the
-- monitors again. Then the office phone rings: nobody answers in room 1207,
-- and the last guard lost its key on floor 12. The key lies in a bath of black
-- water in room 1204, and the valve that drains it is in the hydro room. No
-- water reaches the valve until somebody mends the pipes beside it.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).SecondJob
local FirstJobService = require(script.Parent:WaitForChild("FirstJobService"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))
local ItemService = require(script.Parent:WaitForChild("ItemService"))
local JournalService = require(script.Parent:WaitForChild("JournalService"))
local LiftService = require(script.Parent:WaitForChild("LiftService"))
local PipeService = require(script.Parent:WaitForChild("PipeService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))
local TalkService = require(script.Parent:WaitForChild("TalkService"))

local SecondJobService = {}

local TAG = "Interactable"
local STOP = "Floor12"
local KEY = "Key1207"
local PHONE = "Phone"

local phone: Model
local bath: Model
local water: BasePart
local waterHome: CFrame
local waterSize: Vector3
local key: Model
local valve: Model
local valveHome: CFrame

-- Goes up at every reset, so anything still waiting knows to stop.
local run = 0
local isRinging = false
local isCalled = false
local isKeySeen = false
local isPlugOut = false
local isValveTried = false
local isValveOpen = false
local isDraining = false
local isEmpty = false

local function setUsable(object: Instance, usable: boolean)
	if usable then
		CollectionService:AddTag(object, TAG)
	else
		CollectionService:RemoveTag(object, TAG)
	end
end

local function getPart(model: Instance, name: string): BasePart
	return model:FindFirstChild(name) :: BasePart
end

-- Keeps the journal on the step the team has reached.
local function updateJob()
	local job: string? = nil
	if ItemService.has(KEY) then
		job = "Unlock room 1207 on floor 12. It faces the lift."
	elseif isEmpty then
		job = "The bath in room 1204 is empty. Take the key to room 1207."
	elseif isDraining then
		job = "The bath in room 1204 is draining. The key to room 1207 is at the bottom."
	elseif isPlugOut and isValveOpen then
		job = "The drain valve is open. Go back to the bath in room 1204."
	elseif isValveOpen then
		job = "The drain valve is open. Pull the plug in the bath in room 1204."
	elseif isKeySeen and PipeService.isSolved() then
		job = "Water reaches the drain wheel in the hydro room again. Turn it."
	elseif isValveTried then
		job = "The drain wheel in the hydro room on floor 12 is stuck, because no water reaches it. Turn the pipes beside it until water runs to the wheel."
	elseif isPlugOut then
		job = "The key to room 1207 is in the bath in room 1204, but the water will not drain. Find the valve. It must be somewhere on this floor."
	elseif isKeySeen then
		job = "The key to room 1207 is at the bottom of the bath in room 1204. Find a way to empty it."
	elseif isCalled then
		job = "Nobody answers in room 1207. The last guard lost its key while on patrol on floor 12. Take the lift up and search for it."
	elseif isRinging then
		job = "The phone in the office is ringing. Answer it."
	end
	if job then
		JournalService.setJob(job)
	end
end

-- The phone call -------------------------------------------------------------

local function ring()
	if isRinging or isCalled then
		return
	end
	local this = run
	isRinging = true
	setUsable(phone, true)
	updateJob()
	InteractionService.announce("The phone in the office is ringing")
	local bell = getPart(phone, "Dial")
	while run == this and isRinging do
		InteractionService.playSound("PhoneRing", bell)
		task.wait(Config.RingEvery)
	end
end

local function onRechecked()
	local this = run
	-- The one at the screens gets a moment alone with them first.
	task.wait(Config.ScareAfter)
	if run ~= this then
		return
	end
	ScareService.offer("OfficeFromBehind")
	local earliest = os.clock() + Config.RingAfter
	local latest = os.clock() + Config.RingLatest
	while run == this and os.clock() < latest and (os.clock() < earliest or ScareService.getActive() ~= nil) do
		task.wait(0.5)
	end
	if run == this then
		ring()
	end
end

local function answer(player: Player, object: Instance)
	if not isRinging then
		return
	end
	isRinging = false
	setUsable(phone, false)
	InteractionService.playSound("PhoneUp", getPart(phone, "Dial"))
	TalkService.talk(player, object)
end

-- For everybody, including those too far away to hear the phone.
local function onSpoken(who: string)
	if who ~= PHONE or isCalled then
		return
	end
	isCalled = true
	LiftService.setLocked(STOP, false)
	updateJob()
	InteractionService.announce("Take the lift up to floor 12 and find the key to room 1207")
end

-- The bath -------------------------------------------------------------------

local function drain()
	if isDraining or isEmpty then
		return
	end
	local this = run
	isDraining = true
	setUsable(bath, false)
	updateJob()
	local tub = getPart(bath, "Tub")
	InteractionService.playSound("Drain", tub)
	task.delay(Config.DrainSeconds * 0.36, function()
		if run == this then
			InteractionService.playSound("DrainEnd", tub)
		end
	end)
	local begun = os.clock()
	local lowest = 0.02
	while run == this do
		local part = math.min((os.clock() - begun) / Config.DrainSeconds, 1)
		local height = waterSize.Y + (lowest - waterSize.Y) * part
		water.Size = Vector3.new(waterSize.X, height, waterSize.Z)
		water.CFrame = waterHome - Vector3.new(0, (waterSize.Y - height) / 2, 0)
		if part == 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
	if run ~= this then
		return
	end
	water.Transparency = 1
	isEmpty = true
	setUsable(key, true)
	updateJob()
end

local function useBath(player: Player)
	if isDraining or isEmpty then
		return
	end
	local tub = getPart(bath, "Tub")
	if not isKeySeen then
		isKeySeen = true
		PipeService.setReady()
		bath:SetAttribute("Prompt", "Pull the plug")
		InteractionService.playSound("WaterReach", tub)
		InteractionService.say(player, "Too deep, and something moved. It needs draining")
		InteractionService.announce(`{player.DisplayName} can see the key at the bottom of a bath in room 1204. Find a way to empty it`)
	elseif not isPlugOut then
		isPlugOut = true
		bath:SetAttribute("Prompt", "Look at the drain")
		getPart(bath, "ChainIn").Transparency = 1
		getPart(bath, "PlugOut").Transparency = 0
		InteractionService.playSound("PlugPull", tub)
		-- With the valve already open, the water goes by itself.
		if not isValveOpen then
			InteractionService.say(player, "The plug is out, but the water isn't moving. The drain valve must be shut")
			InteractionService.announce("The bath in room 1204 won't drain. Find the valve that opens it")
		end
	elseif not isValveOpen then
		InteractionService.say(player, "The water isn't moving. The drain valve must be shut")
	end
	updateJob()
end

local function isSomebodyAtBath(): boolean
	local tub = getPart(bath, "Tub").Position
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character and (character:GetPivot().Position - tub).Magnitude < Config.BathDistance then
			return true
		end
	end
	return false
end

local function useValve(player: Player)
	if isValveOpen then
		InteractionService.say(player, "It won't turn any further")
		return
	end
	-- Nobody knows yet what it is for.
	if not isKeySeen then
		InteractionService.say(player, "Oops, better not touch that")
		return
	end
	if not PipeService.isSolved() then
		InteractionService.playSound("PipeStuck", valve.PrimaryPart :: BasePart)
		InteractionService.say(player, "It won't move. There's no water reaching it")
		if not isValveTried then
			isValveTried = true
			InteractionService.announce(`{player.DisplayName} found the drain wheel. No water reaches it. Fix the pipes beside it`)
			updateJob()
		end
		return
	end
	local this = run
	isValveOpen = true
	setUsable(valve, false)
	InteractionService.playSound("ValveTurn", valve.PrimaryPart :: BasePart)
	local begun = os.clock()
	while run == this do
		local part = math.min((os.clock() - begun) / Config.ValveSeconds, 1)
		-- It sticks, then gives.
		local turned = part + math.sin(part * 6 * math.pi) * 0.03
		valve:PivotTo(valveHome * CFrame.Angles(math.rad(Config.ValveDegrees * turned), 0, 0))
		if part == 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
	if run ~= this then
		return
	end
	setUsable(valve, true)
	-- In the walls, so it is heard wherever anyone is.
	InteractionService.playEverywhere("PipeGroan")
	InteractionService.announce(
		if isPlugOut
			then `{player.DisplayName} opened the drain valve. Go back to the bath in room 1204`
			else `{player.DisplayName} opened the drain valve. Now pull the plug in the bath in room 1204`
	)
	updateJob()
	-- The water waits for the plug, and for a witness, or somebody alone would
	-- miss it.
	while run == this and not (isPlugOut and isSomebodyAtBath()) do
		task.wait(0.3)
	end
	if run == this then
		drain()
	end
end

-- Starting and ending --------------------------------------------------------

local function reset()
	run += 1
	isRinging, isCalled = false, false
	isKeySeen, isPlugOut, isValveTried, isValveOpen = false, false, false, false
	isDraining, isEmpty = false, false
	LiftService.setLocked(STOP, true)
	setUsable(phone, false)
	setUsable(bath, true)
	setUsable(key, false)
	setUsable(valve, true)
	bath:SetAttribute("Prompt", "Reach into the water")
	getPart(bath, "ChainIn").Transparency = 0
	getPart(bath, "PlugOut").Transparency = 1
	water.Size = waterSize
	water.CFrame = waterHome
	water.Transparency = Config.WaterTransparency
	valve:PivotTo(valveHome)
end

function SecondJobService.Init()
	local hotel = Workspace:WaitForChild("Hotel") :: any
	phone = hotel.Office.Props.Phone
	local rooms = hotel.Floor12.Rooms
	bath = rooms.Room1204Inside.Bath
	key = rooms.Room1204Inside.Key1207
	valve = rooms.HydroInside.Valve
	water = getPart(bath, "Water")
	waterHome, waterSize = water.CFrame, water.Size
	valveHome = valve:GetPivot()

	InteractionService.register("Phone", answer)
	InteractionService.register("Bath", useBath)
	InteractionService.register("Valve", useValve)
	PipeService.onSolved(function(player)
		InteractionService.announce(`{player.DisplayName} got the water running. Now turn the wheel`)
		updateJob()
	end)
	FirstJobService.onRechecked(onRechecked)
	TalkService.onSpoken(onSpoken)
	ItemService.onFound(updateJob)
	HotelService.onReset(reset)

	-- Shortcuts in the test menu, so the first job need not be played each time.
	ScareService.addShortcut("RingPhone", "Ring the office phone", ring)
	ScareService.addShortcut("GoToFloor12", "Go to floor 12", function(player)
		LiftService.setLocked(STOP, false)
		if player.Character then
			player.Character:PivotTo(CFrame.lookAt(Vector3.new(0, 123, 948), Vector3.new(0, 123, 990)))
		end
	end)
end

SecondJobService.Start = reset

return SecondJobService
