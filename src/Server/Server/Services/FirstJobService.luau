--!strict
-- The first job of the night. The team is sent to the receptionist, who asks
-- them to check the monitors in the office. Camera B on floor 7 is dead because a fuse has
-- blown. The spare is in the locked store on the ground floor. Fitting it
-- brings back the camera and the lights at that end of the corridor.
-- The office screens follow the CameraLive attribute on the floor's CameraB.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).FirstJob
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))
local JournalService = require(script.Parent:WaitForChild("JournalService"))
local ItemService = require(script.Parent:WaitForChild("ItemService"))
local LiftService = require(script.Parent:WaitForChild("LiftService"))
local LightSwitchService = require(script.Parent:WaitForChild("LightSwitchService"))
local TalkService = require(script.Parent:WaitForChild("TalkService"))

local FirstJobService = {}

local FUSE = "SpareFuse"
local CIRCUIT = "Floor7Far"
local BLOWN = Color3.fromRGB(26, 20, 16)
local GOOD = Color3.fromRGB(168, 160, 140)
local PILOT_OFF = Color3.fromRGB(200, 34, 22)
local PILOT_ON = Color3.fromRGB(90, 220, 110)
local LED_OFF = Color3.fromRGB(40, 18, 16)
local LED_ON = Color3.fromRGB(220, 40, 26)

local GUIDE = "Receptionist"
-- Closed until the monitors are checked, so nobody wanders ahead.
local STOP = "Floor7"
-- Closed until the fuse is fitted.
local NEXT_STOP = "Floor12"

local isFixed = false
local isChecked = false
local isGreeted = false
local isBoxSeen = false
-- Goes up at every reset, so an old wait knows to stop.
local run = 0

local floor: Instance
local monitors: Instance

-- Keeps the journal on the step the team has reached.
local function updateJob()
	local job
	if isFixed then
		job = "Camera B is working again. Keep an eye on the monitors."
	elseif isChecked and ItemService.has(FUSE) then
		job = "Take the spare fuse up to floor 7 and fit it in the fuse box at the far end of the corridor."
	elseif isBoxSeen then
		job = "A fuse has blown on floor 7. Find a spare in the ground floor storeroom. It is locked, and the key is kept at the front desk."
	elseif isChecked then
		job = "Camera B on floor 7 has no signal. Take the lift up to floor 7 and find out why."
	elseif isGreeted then
		job = "Check the monitors in the office. It is one floor below reception."
	else
		job = "Talk to the receptionist at the front desk."
	end
	JournalService.setJob(job)
end

local function setFixed(fixed: boolean)
	isFixed = fixed
	local box = floor:FindFirstChild("FuseBox") :: Instance
	local fuse = box:FindFirstChild("Fuse2") :: BasePart
	fuse.Color = if fixed then GOOD else BLOWN
	fuse.Material = if fixed then Enum.Material.Glass else Enum.Material.Slate
	local pilot = box:FindFirstChild("Pilot") :: BasePart
	pilot.Color = if fixed then PILOT_ON else PILOT_OFF
	-- Red in the dark, so the box can be found.
	pilot.Material = Enum.Material.Neon
	local camera = (floor:FindFirstChild("Cameras") :: Instance):FindFirstChild("CameraB") :: Instance
	local led = camera:FindFirstChild("Led") :: BasePart
	led.Color = if fixed then LED_ON else LED_OFF
	led.Material = if fixed then Enum.Material.Neon else Enum.Material.SmoothPlastic
	camera:SetAttribute("CameraLive", fixed)
	LightSwitchService.set(CIRCUIT, fixed)
end

function FirstJobService.isFixed(): boolean
	return isFixed
end

local function useMonitors(_, object: Instance)
	-- Once checked, nothing on screen should cover the pictures.
	object:RemoveTag("Interactable")
	isChecked = true
	LiftService.setLocked(STOP, false)
	updateJob()
	if not isFixed then
		InteractionService.announce("Camera B has no signal. Take the lift up to the 7th floor and find out why")
	end
end

local function useFuseBox(player: Player, object: Instance)
	if isFixed then
		InteractionService.say(player, "All three fuses are good")
	elseif ItemService.has(FUSE) then
		setFixed(true)
		LiftService.setLocked(NEXT_STOP, false)
		updateJob()
		InteractionService.playSound("FuseFit", (object :: Model).PrimaryPart :: BasePart)
		InteractionService.announce(`{player.DisplayName} fitted the fuse. Camera B is working again`)
	elseif not isBoxSeen then
		isBoxSeen = true
		updateJob()
		InteractionService.announce("One fuse has blown. Spares are in the ground floor store")
	else
		InteractionService.say(player, "One fuse has blown. Spares are in the ground floor store")
	end
end

local function hasSomeoneLeftLift(): boolean
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character and character:GetAttribute("Placed") and not LiftService.isInLift(character) then
			return true
		end
	end
	return false
end

local function giveOrders()
	local this = run
	local latest = os.clock() + Config.OrdersLatest
	while run == this and os.clock() < latest and not hasSomeoneLeftLift() do
		task.wait(0.2)
	end
	task.wait(Config.OrdersDelay)
	-- Someone quick may have talked to her already.
	if run == this and TalkService.getCount(GUIDE) == 0 and not isChecked then
		InteractionService.announce("Your shift has started. Talk to the receptionist")
	end
end

-- For teammates too far away to hear her.
local function onSpoken(who: string, count: number)
	if who == GUIDE then
		isGreeted = true
		updateJob()
	end
	if who == GUIDE and count == 1 and not isChecked then
		InteractionService.announce("Check the monitors in the office, one floor below")
	end
end

local function reset()
	run += 1
	isChecked = false
	isGreeted = false
	isBoxSeen = false
	LiftService.setLocked(STOP, true)
	LiftService.setLocked(NEXT_STOP, true)
	setFixed(false)
	monitors:AddTag("Interactable")
end

function FirstJobService.Init()
	local hotel = Workspace:WaitForChild("Hotel")
	floor = hotel:WaitForChild("Floor7")
	monitors = hotel:WaitForChild("Office"):WaitForChild("MonitorDesk")
	monitors:SetAttribute("PromptLow", true)
	InteractionService.register("Monitors", useMonitors)
	InteractionService.register("FuseBox", useFuseBox)
	HotelService.onReset(reset)
	HotelService.onTeamReady(updateJob)
	HotelService.onTeamReady(giveOrders)
	ItemService.onFound(updateJob)
	TalkService.onSpoken(onSpoken)
end

FirstJobService.Start = reset

return FirstJobService
