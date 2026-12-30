--!strict
-- How a shift ends. With the lift powered, the Woman in White hunts everyone
-- until the living are all in it. Her humming stops dead, the lights go out one
-- by one, and the Observer is there to see them off. Then it is six in the
-- morning, and whoever opens the front door starts the last scene for the whole
-- team. EndingController draws all of it. Settings are under Ending in
-- ScareConfig.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ScareConfig = require(Shared:WaitForChild("ScareConfig"))
local Dialogue = require(Shared:WaitForChild("Dialogue"))
local Config = ScareConfig.Ending
local FlashlightService = require(script.Parent:WaitForChild("FlashlightService"))
local FloorThirteenService = require(script.Parent:WaitForChild("FloorThirteenService"))
local GeneratorService = require(script.Parent:WaitForChild("GeneratorService"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))
local JournalService = require(script.Parent:WaitForChild("JournalService"))
local LiftService = require(script.Parent:WaitForChild("LiftService"))
local LivesService = require(script.Parent:WaitForChild("LivesService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))
local SessionService = require(script.Parent:WaitForChild("SessionService"))
local TalkService = require(script.Parent:WaitForChild("TalkService"))
local TravelService = require(script.Parent:WaitForChild("TravelService"))
local WomanService = require(script.Parent:WaitForChild("WomanService"))

type Lamp = { part: BasePart, light: PointLight, brightness: number, color: Color3, isFailing: boolean }
type Stage = "Idle" | "Run" | "Observer" | "Ride" | "Morning" | "Scene"

local EndingService = {}

local FAILING = "FailingLight"
local OUT = Color3.fromRGB(52, 48, 42)
local MORNING = "ReceptionistMorning"
-- He faces the lift, and so does she.
local TO_LIFT = -Vector3.zAxis
-- How far from the middle of the lift someone may stand while the doors shut.
local CLEAR_OF_DOORS = 1.6

local event: RemoteEvent
local frontDoors: Model
local receptionist: Model
local radio: Instance
local stage: Stage = "Idle"
-- Goes up whenever everything is put back, so whatever is waiting knows.
local current = 0
local lamps: { Lamp } = {}
local heldRoots: { BasePart } = {}
local doorsBefore: { [string]: any } = {}
local moonlights: { { light: Light, brightness: number, color: Color3 } } = {}

local function getTeam(): { Player }
	local team = {}
	for _, player in Players:GetPlayers() do
		if HotelService.isInside(player) then
			table.insert(team, player)
		end
	end
	return team
end

-- Waits, then says whether it is still going.
local function pause(this: number, seconds: number): boolean
	task.wait(seconds)
	return current == this
end

-- Holding still ---------------------------------------------------------------

local function hold()
	for _, player in getTeam() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and not root.Anchored then
			root.Anchored = true
			table.insert(heldRoots, root)
		end
	end
end

local function letGo()
	for _, root in heldRoots do
		if root.Parent then
			root.Anchored = false
		end
	end
	table.clear(heldRoots)
end

-- Nobody may be left standing where the doors will shut.
local function clearDoorway()
	local cab = LiftService.getCab()
	local middle = (cab:FindFirstChild("Space") :: BasePart).Position
	for _, player in getTeam() do
		local character = player.Character
		if character and LiftService.isInLift(character) then
			local over = character:GetPivot().Position.Z - middle.Z - CLEAR_OF_DOORS
			if over > 0 then
				character:PivotTo(character:GetPivot() - Vector3.zAxis * over)
			end
		end
	end
end

-- The lights of the first corridor, nearest first -----------------------------

local function takeLamps()
	table.clear(lamps)
	for _, part in (Workspace :: any).Hotel.Floor13.Lights:GetChildren() do
		local light = part:FindFirstChildOfClass("PointLight")
		if part:IsA("BasePart") and light and part.Position.Z < ScareConfig.Woman.MapFrom.Y then
			table.insert(lamps, { part = part, light = light, brightness = light.Brightness, color = part.Color, isFailing = part:HasTag(FAILING) })
		end
	end
	table.sort(lamps, function(a, b)
		return a.part.Position.Z < b.part.Position.Z
	end)
	-- Failing by itself, a light would undo what happens here.
	for _, lamp in lamps do
		CollectionService:RemoveTag(lamp.part, FAILING)
	end
end

local function setLamp(lamp: Lamp, level: number)
	lamp.light.Brightness = lamp.brightness * level
	lamp.part.Color = OUT:Lerp(lamp.color, math.min(level, 1))
	lamp.part.Material = if level > 0.08 then Enum.Material.Neon else Enum.Material.SmoothPlastic
end

local function giveLampsBack()
	for _, lamp in lamps do
		setLamp(lamp, 1)
		if lamp.isFailing then
			CollectionService:AddTag(lamp.part, FAILING)
		end
	end
	table.clear(lamps)
end

-- The one he stands under.
local function getHisLamp(): Lamp
	local his = lamps[1]
	for _, lamp in lamps do
		if math.abs(lamp.part.Position.Z - Config.LampAt) < math.abs(his.part.Position.Z - Config.LampAt) then
			his = lamp
		end
	end
	return his
end

-- The run to the lift ----------------------------------------------------------

local function isEveryoneSafe(): boolean
	local isAnyone = false
	for _, player in getTeam() do
		local character = player.Character
		if character and character:GetAttribute("Placed") then
			isAnyone = true
			if character:GetPivot().Position.Z > ScareConfig.Woman.MapFrom.Y - 12 or character:GetAttribute("Caught") then
				return false
			end
		end
	end
	return isAnyone
end

-- Once they are all in the first corridor she comes to the gate and hums there.
local function standAtGate(this: number)
	local isThere = false
	while current == this and stage == "Run" do
		local isSafe = isEveryoneSafe()
		if isSafe ~= isThere then
			isThere = isSafe
			WomanService.setAway(isSafe)
			if isSafe then
				WomanService.pose(Config.GateAt, TO_LIFT, "Rock")
			end
			event:FireAllClients(if isSafe then "Hum" else "Silence")
		end
		task.wait(0.25)
	end
end

-- The Observer -----------------------------------------------------------------

local function darken(this: number): boolean
	for _, moment in Config.LightsDip do
		for _, lamp in lamps do
			setLamp(lamp, moment[1])
		end
		if not pause(this, moment[2]) then
			return false
		end
	end
	for index = #lamps, 1, -1 do
		setLamp(lamps[index], 0)
		if index == 1 then
			LiftService.setBulb(0)
			FlashlightService.setDead(true)
		end
		if not pause(this, Config.OutEvery) then
			return false
		end
	end
	return pause(this, Config.DarkSeconds)
end

local function seeThemOff(this: number): boolean
	if not pause(this, Config.SilenceSeconds) then
		return false
	end
	takeLamps()
	if not darken(this) then
		return false
	end
	local lamp = getHisLamp()
	local at = Vector3.new(lamp.part.Position.X, ScareConfig.Woman.FloorHeight, lamp.part.Position.Z) - TO_LIFT * Config.BehindLight
	setLamp(lamp, Config.Boost)
	event:FireAllClients("Appear", CFrame.lookAlong(at, TO_LIFT))
	if not pause(this, Config.LooksFor) then
		return false
	end
	event:FireAllClients("Speak", 1)
	if not pause(this, Config.LineSeconds) then
		return false
	end
	event:FireAllClients("Speak", 2)
	return pause(this, Config.DoorsAfter)
end

-- Six in the morning -------------------------------------------------------------

local function setMorning(isMorning: boolean)
	for name, value in doorsBefore do
		frontDoors:SetAttribute(name, value)
	end
	if isMorning then
		frontDoors:SetAttribute("Kind", "FrontDoor")
		frontDoors:SetAttribute("Prompt", "Leave the hotel")
		-- As if nothing had happened.
		radio:SetAttribute("Song", "Band")
	end
	receptionist:SetAttribute("Who", if isMorning then MORNING else "Receptionist")
	for _, moon in moonlights do
		moon.light.Brightness = if isMorning then Config.DawnBrightness else moon.brightness
		moon.light.Color = if isMorning then Config.DawnColor else moon.color
	end
end

local function greet(this: number)
	if not pause(this, Config.SpeaksAfter) then
		return
	end
	local speaker = Dialogue[MORNING]
	local team = getTeam()
	-- Everyone hears it, wherever they stand.
	for _, player in team do
		InteractionService.speak(player, speaker.Name, TalkService.fitToTeam(speaker.Lines[1] :: string, #team))
	end
	if not pause(this, Config.JobAfter) then
		return
	end
	JournalService.setJob("Your shift is over. Leave the hotel by the front entrance.")
	InteractionService.announce("Your shift is over. Leave by the front entrance")
end

local function goHome(this: number): boolean
	stage = "Ride"
	clearDoorway()
	if not LiftService.board("Reception", Config.DoorSeconds, true) or current ~= this then
		return false
	end
	event:FireAllClients("Gone")
	giveLampsBack()
	letGo()
	FlashlightService.setDead(false)
	setMorning(true)
	task.spawn(LivesService.escape)
	if not LiftService.travelFrom("Floor13") or current ~= this then
		return false
	end
	FloorThirteenService.setOver()
	stage = "Morning"
	greet(this)
	return true
end

local function play(this: number)
	stage = "Run"
	WomanService.setHunting(true)
	event:FireAllClients("Tune")
	task.spawn(standAtGate, this)
	local isStillOn = function(): boolean
		return current == this
	end
	if not FloorThirteenService.gather(isStillOn) then
		return
	end
	stage = "Observer"
	-- Dead, in the middle of a note. There is nowhere to hide.
	WomanService.setAway(true)
	WomanService.setHunting(false)
	event:FireAllClients("Silence")
	-- Her toy piano is all that goes on.
	event:FireAllClients("TuneNear")
	hold()
	if seeThemOff(this) then
		goHome(this)
	end
end

-- The front door ------------------------------------------------------------------

local function finishScene()
	FlashlightService.setDead(false)
	letGo()
	event:FireAllClients("SceneOver")
end

local function leave(_: Player)
	if stage ~= "Morning" then
		return
	end
	stage = "Scene"
	local this = current
	hold()
	-- They would light up the scene from wherever people stand.
	FlashlightService.setDead(true)
	local names = {}
	for _, player in getTeam() do
		table.insert(names, player.DisplayName)
	end
	event:FireAllClients("Scene", names)
	if not pause(this, Config.Scene.Seconds) then
		return
	end
	local team = getTeam()[1] and SessionService.getTeam(getTeam()[1])
	local host = team and SessionService.getHost(team)
	if not host or TravelService.endRun(host) then
		stage = "Morning"
		finishScene()
	end
end

local function reset()
	current += 1
	stage = "Idle"
	giveLampsBack()
	letGo()
	FlashlightService.setDead(false)
	setMorning(false)
	event:FireAllClients("Clear")
end

-- For the automatic tests.
function EndingService.getStage(): string
	return stage
end

function EndingService.Init()
	event = Instance.new("RemoteEvent")
	event.Name = "EndingEvent"
	event.Parent = ReplicatedStorage
	local hotel = Workspace:WaitForChild("Hotel") :: any
	frontDoors = hotel.GroundFloor.Entrance.Doors
	receptionist = hotel.GroundFloor.Receptionist
	radio = hotel.GroundFloor.Furniture.FrontDesk.Radio
	for _, name in { "Kind", "Prompt" } do
		doorsBefore[name] = frontDoors:GetAttribute(name)
	end
	for _, part in hotel.Street:GetChildren() do
		local light = part:FindFirstChildOfClass("PointLight")
		if part.Name == "MoonFill" and light then
			table.insert(moonlights, { light = light, brightness = light.Brightness, color = light.Color })
		end
	end

	InteractionService.register("FrontDoor", leave)
	FloorThirteenService.onPowered(function(isOn)
		current += 1
		if isOn then
			task.spawn(play, current)
		else
			-- They try floor 13 again.
			stage = "Idle"
			WomanService.setAway(false)
			WomanService.setHunting(false)
			event:FireAllClients("Clear")
		end
	end)
	-- The way back to the lobby failed, so they are still here.
	SessionService.onChanged(function(team)
		if stage == "Scene" and team.phase == "Leaving" then
			event:SetAttribute("Leaving", true)
		elseif stage == "Scene" and team.phase == "InRun" and event:GetAttribute("Leaving") then
			event:SetAttribute("Leaving", nil)
			stage = "Morning"
			finishScene()
		end
	end)
	HotelService.onReset(function()
		event:SetAttribute("Leaving", nil)
		reset()
	end)
	ScareService.addShortcut("Ending", "The ending: plug in all four batteries", function()
		if stage ~= "Idle" then
			return
		end
		FloorThirteenService.jumpToEnd()
		LivesService.begin()
		for _ = GeneratorService.getFitted() + 1, ScareConfig.Generator.Batteries do
			GeneratorService.fit()
		end
	end)
	ScareService.addShortcut("Morning", "The ending: six o'clock at reception", function()
		if stage ~= "Idle" then
			return
		end
		current += 1
		stage = "Morning"
		setMorning(true)
		for index, player in getTeam() do
			if player.Character then
				local spot = Vector3.new(-15, 3.1, 982 + index * 2)
				player.Character:PivotTo(CFrame.lookAt(spot, spot - Vector3.xAxis))
			end
		end
		greet(current)
	end)
end

return EndingService
