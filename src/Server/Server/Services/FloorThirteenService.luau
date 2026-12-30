--!strict
-- The lift ride that ends on floor 13. After room 1207 the team is told to
-- report to the receptionist. From floor 12, whichever button they press, the
-- lift waits for all of them, starts down, stops, and climbs past the top of
-- the building. The server decides when. FloorThirteenRideController makes the
-- sounds and the shaking. The Observer is only ever heard, on the roof.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).LiftRide
local FirstSightService = require(script.Parent:WaitForChild("FirstSightService"))
local FlashlightService = require(script.Parent:WaitForChild("FlashlightService"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local HidingService = require(script.Parent:WaitForChild("HidingService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))
local JournalService = require(script.Parent:WaitForChild("JournalService"))
local LiftService = require(script.Parent:WaitForChild("LiftService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))
local TowelRoomService = require(script.Parent:WaitForChild("TowelRoomService"))
local WallPhoneService = require(script.Parent:WaitForChild("WallPhoneService"))

type Person = { player: Player, character: Model }

local FloorThirteenService = {}

local FROM = "Floor12"
local STOP = "Floor13"
local ALL_STOPS = { "Office", "Reception", "Floor7", "Floor12" }
-- FirstJobService and SecondJobService look after the other two.
local ALWAYS_OPEN = { "Office", "Reception" }
-- Nobody may leave the others behind while he is after them.
local HOLD = { Burst = true, Chase = true, Over = true }

local event: RemoteEvent
-- Goes up at every reset, so anything still waiting knows to stop.
local run = 0
local stage = "Idle"
-- Set by the test menu, to skip room 1207.
local isSkipped = false
local glow: PointLight? = nil
local arrivedListeners: { () -> () } = {}
local poweredListeners: { (isOn: boolean) -> () } = {}

local function getPeople(): { Person }
	local people = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if HotelService.isInside(player) and character and character:GetAttribute("Placed") then
			table.insert(people, { player = player, character = character })
		end
	end
	return people
end

local function showAll(text: string, count: string)
	for _, person in getPeople() do
		TowelRoomService.showLine(person.player, text, count)
	end
end

-- Waits, then says whether the same shift is still going.
local function pause(this: number, seconds: number): boolean
	task.wait(seconds)
	return run == this
end

-- Returns once everyone is in the lift, or once it has waited long enough.
-- Returns false if they all got out again, or the shift ended.
local function waitForTeam(this: number): boolean
	local begun = os.clock()
	while run == this do
		local people = getPeople()
		local aboard = 0
		for _, person in people do
			if LiftService.isInLift(person.character) then
				aboard += 1
			end
		end
		if aboard == 0 then
			return false
		elseif aboard == #people or os.clock() - begun > Config.WaitSeconds then
			return true
		end
		showAll("Everyone into the lift", `{aboard}/{#people} players`)
		task.wait(0.1)
	end
	return false
end

-- Whoever is still elsewhere wakes up in the lift with the others.
local function bringAlong(this: number, missing: { Person })
	for _, person in missing do
		TowelRoomService.blackOut(person.player)
	end
	task.wait(0.4)
	if run ~= this then
		return
	end
	local spots = LiftService.getCab():FindFirstChild("Spots") :: Instance
	for index, person in missing do
		local spot = spots:FindFirstChild(`Spot{index + 1}`) or spots:FindFirstChild("Spot1")
		if person.character.Parent and spot and spot:IsA("BasePart") then
			HidingService.takeOut(person.player)
			person.character:PivotTo(spot.CFrame * CFrame.new(0, 3.1, 0))
			InteractionService.say(person.player, "You wake up in the lift")
		end
	end
end

-- Someone in her arms is neither here nor there.
local function isAnyoneCaught(): boolean
	for _, person in getPeople() do
		if person.character:GetAttribute("Caught") then
			return true
		end
	end
	return false
end

local function getMissing(): { Person }
	local missing = {}
	for _, person in getPeople() do
		if not LiftService.isInLift(person.character) then
			table.insert(missing, person)
		end
	end
	return missing
end

local function setGlow(isOn: boolean)
	if not isOn then
		if glow then
			glow:Destroy()
			glow = nil
		end
		return
	end
	local display = nil
	-- The one inside, above the doors.
	for _, part in LiftService.getCab():GetChildren() do
		if part.Name == "FloorDisplay" and part:IsA("BasePart") then
			if not display or part.Position.Z < display.Position.Z then
				display = part
			end
		end
	end
	if display then
		local light = Instance.new("PointLight")
		light.Name = "Glow"
		light.Color = Config.NumberColor
		light.Brightness = Config.GlowBrightness
		light.Range = Config.GlowRange
		light.Parent = display
		glow = light
	end
end

local function count(this: number, numbers: { string }, first: number, every: number, action: string?): boolean
	for index, number in numbers do
		if not pause(this, if index == 1 then first else every) then
			return false
		end
		LiftService.show(number)
		if action then
			event:FireAllClients(action)
		end
	end
	return true
end

-- The parts of the ride, in order. Each returns false if the shift ended.
local function goDown(this: number): boolean
	local cab = LiftService.getCab()
	LiftService.show("12")
	cab:SetAttribute("Moving", true)
	event:FireAllClients("Down")
	if not count(this, Config.Down, Config.FirstFloorAfter, Config.DownEvery) or not pause(this, Config.StopAfter) then
		return false
	end
	cab:SetAttribute("Moving", nil)
	event:FireAllClients("Stop")
	for _, moment in Config.BulbDies do
		LiftService.setBulb(moment[1])
		if not pause(this, moment[2]) then
			return false
		end
	end
	LiftService.setBulb(0)
	for _, stop in ALL_STOPS do
		LiftService.setLocked(stop, true)
	end
	LiftService.setNumberColor(Config.NumberColor)
	setGlow(true)
	if not pause(this, Config.FlashlightsAfter) then
		return false
	end
	FlashlightService.setDead(true)
	event:FireAllClients("Quiet")
	return pause(this, Config.SilenceSeconds)
end

local function crossRoof(this: number): boolean
	event:FireAllClients("Bang")
	if not pause(this, Config.StepsAfter) then
		return false
	end
	for step = 1, Config.Steps do
		event:FireAllClients("Step", step)
		if not pause(this, if step < Config.Steps then Config.StepEvery else Config.ClimbAfter) then
			return false
		end
	end
	return true
end

local function climb(this: number): boolean
	LiftService.getCab():SetAttribute("Moving", true)
	event:FireAllClients("Climb")
	if not count(this, Config.Up, Config.FirstUpAfter, Config.UpEvery, "Ding") or not pause(this, Config.GlitchAfter) then
		return false
	end
	-- Each device turns the 2 into a 3 by itself.
	event:FireAllClients("Glitch", LiftService.getCab())
	return pause(this, Config.GlitchSeconds)
end

local function arrive(this: number): boolean
	LiftService.show("13")
	LiftService.getCab():SetAttribute("Moving", nil)
	event:FireAllClients("Thirteen")
	if not pause(this, Config.OpenAfter) then
		return false
	end
	event:FireAllClients("Open")
	LiftService.open(Config.DoorSeconds)
	-- She is already there. The flashlights come back once she has gone.
	if not FirstSightService.play() or run ~= this then
		return false
	end
	FlashlightService.setDead(false)
	return true
end

local function dieBehindThem(this: number): boolean
	local emptySince = os.clock()
	while os.clock() - emptySince < Config.DeadAfter do
		task.wait(0.2)
		if run ~= this then
			return false
		end
		for _, person in getPeople() do
			if LiftService.isInLift(person.character) then
				emptySince = os.clock()
			end
		end
	end
	LiftService.show("")
	setGlow(false)
	event:FireAllClients("Dead")
	return true
end

local function play(this: number)
	stage = "Waiting"
	while true do
		if not waitForTeam(this) then
			if run == this then
				stage = "Idle"
				showAll("", "")
			end
			return
		end
		local missing = getMissing()
		showAll("", "")
		if LiftService.board(STOP) then
			if #missing > 0 then
				task.spawn(bringAlong, this, missing)
			end
			break
		elseif run ~= this then
			return
		end
		-- Someone is in the doorway, so try again.
		task.wait(0.3)
	end

	stage = "Riding"
	-- Nothing else may happen from here on.
	ScareService.setPaused(true)
	if not (goDown(this) and crossRoof(this) and climb(this) and arrive(this)) then
		return
	end
	stage = "Arrived"
	JournalService.setJob("The lift has stopped on a floor that is not on its panel. Find out where you are.")
	WallPhoneService.begin()
	for _, listener in arrivedListeners do
		task.spawn(listener)
	end
	if dieBehindThem(this) then
		stage = "Dead"
		-- Nobody is told. The dark buttons can be pressed, and then they find out.
		for _, stop in ALL_STOPS do
			local control = LiftService.getCab():FindFirstChild(`To{stop}`)
			if control then
				CollectionService:AddTag(control, "Interactable")
			end
		end
	end
end

-- Returns true if the lift should not react by itself.
local function onPressed(player: Player, object: Instance): boolean
	if stage == "Powered" then
		InteractionService.say(player, "It's waiting for everyone")
		return true
	elseif stage == "Over" then
		InteractionService.say(player, "Your shift is over. Leave by the front entrance")
		return true
	elseif stage == "Dead" then
		InteractionService.say(player, "The lift is dead")
		return true
	elseif stage == "Riding" or stage == "Arrived" then
		return true
	elseif LiftService.getStop() ~= FROM then
		return false
	end
	local isCall = object.Name == "CallButton"
	local roomStage = TowelRoomService.getStage()
	if stage == "Waiting" then
		InteractionService.say(player, if isCall then "The lift is waiting on floor 12" else "It's waiting for everyone")
		return true
	elseif isCall then
		return false
	elseif HOLD[roomStage] then
		InteractionService.say(player, "Wait for the others")
		return true
	elseif roomStage ~= "Report" and not isSkipped then
		return false
	end
	InteractionService.playSound("LiftBeep", if object:IsA("Model") then object.PrimaryPart :: BasePart else object :: BasePart)
	task.spawn(play, run)
	return true
end

local function reset()
	run += 1
	stage = "Idle"
	isSkipped = false
	setGlow(false)
	for _, stop in ALWAYS_OPEN do
		LiftService.setLocked(stop, false)
	end
	event:FireAllClients("Clear")
end

-- Calls the listener once everyone on floor 13 can walk.
function FloorThirteenService.onArrived(listener: () -> ())
	table.insert(arrivedListeners, listener)
end

-- Calls the listener when the lift gets its power, and when it loses it again.
function FloorThirteenService.onPowered(listener: (isOn: boolean) -> ())
	table.insert(poweredListeners, listener)
end

-- Yields until everyone who is alive is in the lift. Once the first is, the
-- others have so long, and then they wake up inside. Returns false if the shift
-- or `isStillOn` ended.
function FloorThirteenService.gather(isStillOn: () -> boolean): boolean
	local this = run
	while run == this and isStillOn() do
		if not waitForTeam(this) then
			showAll("", "")
			task.wait(0.1)
			continue
		end
		while run == this and isAnyoneCaught() do
			task.wait(0.1)
		end
		showAll("", "")
		local missing = getMissing()
		if #missing > 0 then
			bringAlong(this, missing)
		end
		return run == this and isStillOn()
	end
	return false
end

-- They are back at reception, for the last time.
function FloorThirteenService.setOver()
	stage = "Over"
	setGlow(false)
end

-- For the test menu: everyone in the first corridor, and the lift still dead.
function FloorThirteenService.jumpToEnd()
	if LiftService.getStop() ~= STOP and not LiftService.board(STOP) then
		return
	end
	LiftService.setNumberColor(Config.NumberColor)
	for _, stop in ALL_STOPS do
		LiftService.setLocked(stop, true)
	end
	for index, person in getPeople() do
		person.character:PivotTo(CFrame.lookAt(Vector3.new((index % 3 - 1) * 1.8, 183, 990), Vector3.new((index % 3 - 1) * 1.8, 183, 960)))
	end
	ScareService.setPaused(true)
	LiftService.open(Config.DoorSeconds)
	stage = "Dead"
end

-- The generator runs, or has stopped again. Only once the lift has died there.
function FloorThirteenService.setPowered(isOn: boolean)
	if LiftService.getStop() ~= STOP or stage ~= (if isOn then "Dead" else "Powered") then
		return
	end
	stage = if isOn then "Powered" else "Dead"
	for _, listener in poweredListeners do
		task.spawn(listener, isOn)
	end
	LiftService.show(if isOn then "13" else "")
	LiftService.setBulb(if isOn then 1 else 0)
	setGlow(isOn)
	if isOn then
		InteractionService.playSound("LiftDing", LiftService.getCab():FindFirstChild("Space") :: BasePart)
	end
end

-- For the automatic tests.
function FloorThirteenService.getStage(): string
	return stage
end

function FloorThirteenService.Init()
	event = Instance.new("RemoteEvent")
	event.Name = "FloorThirteenEvent"
	event.Parent = ReplicatedStorage
	LiftService.onPressed(onPressed)
	HotelService.onReset(reset)
	-- Puts everyone in the lift on floor 12. Press any button to leave.
	ScareService.addShortcut("LiftToFloor13", "Lift ride to floor 13: press a lift button", function()
		LiftService.setLocked(FROM, false)
		isSkipped = true
		task.spawn(function()
			if LiftService.getStop() ~= FROM then
				LiftService.goTo(FROM)
			end
			local spots = LiftService.getCab():FindFirstChild("Spots") :: Instance
			for index, person in getPeople() do
				local spot = spots:FindFirstChild(`Spot{index}`) :: BasePart
				person.character:PivotTo(spot.CFrame * CFrame.new(0, 3.1, 0))
			end
		end)
	end)
end

return FloorThirteenService
