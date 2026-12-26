--!strict
-- The hotel lift. Each floor it serves has its own copy of the cab, all
-- identical. When the doors shut, everyone inside is moved to the same spot in
-- the next cab, so nobody can tell. Only one cab is ever in use.
-- Cabs are models in Workspace.Hotel with a "Stop" attribute.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Lift
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))

type Cab = {
	stop: string,
	-- Which floor this is: -1 is the office, 0 is reception.
	level: number,
	model: Model,
	doors: { { part: BasePart, closed: CFrame, side: number, slide: Tween? } },
	-- The space inside, used to find who is riding.
	space: BasePart,
	displays: { TextLabel },
}

local LiftService = {}

local FIRST_STOP = "Reception"
-- A working button glows. A dark one cannot be pressed.
local BUTTON_ON = Color3.fromRGB(214, 120, 44)
local BUTTON_OFF = Color3.fromRGB(84, 74, 60)
local NUMBER_ON = Color3.fromRGB(255, 214, 150)
local NUMBER_OFF = Color3.fromRGB(150, 136, 110)

local cabs: { [string]: Cab } = {}
local current: Cab
local isBusy = false
local locked: { [string]: boolean } = {}
-- Goes up at every reset, so an old ride knows to stop.
local run = 0

local function setDoors(cab: Cab, open: boolean, seconds: number)
	for _, door in cab.doors do
		-- A door still sliding would carry on over the top of this.
		if door.slide then
			door.slide:Cancel()
			door.slide = nil
		end
		local goal = door.closed + Vector3.new(if open then door.side * Config.DoorTravel else 0, 0, 0)
		if seconds == 0 then
			door.part.CFrame = goal
		else
			local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			local slide = TweenService:Create(door.part, info, { CFrame = goal })
			door.slide = slide
			slide:Play()
		end
	end
	if seconds > 0 then
		InteractionService.playSound("LiftDoors", cab.space)
	end
end

local function getBodies(): { Instance }
	local bodies: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(bodies, player.Character)
		end
	end
	return bodies
end

local function isDoorwayBlocked(cab: Cab): boolean
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = getBodies()
	local middle = cab.doors[1].closed.Position:Lerp(cab.doors[2].closed.Position, 0.5)
	return #Workspace:GetPartBoundsInBox(CFrame.new(middle), Vector3.new(4.2, 7, 0.4), params) > 0
end

local function isRiding(cab: Cab, character: Model): boolean
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	local offset = cab.space.CFrame:PointToObjectSpace(root.Position)
	local half = cab.space.Size / 2
	return math.abs(offset.X) <= half.X and math.abs(offset.Y) <= half.Y and math.abs(offset.Z) <= half.Z
end

local function getFloorName(level: number): string
	return if level < 0 then "B" elseif level == 0 then "G" else tostring(level)
end

local function show(text: string)
	for _, cab in cabs do
		for _, display in cab.displays do
			display.Text = text
		end
	end
end

-- Moves the lift, with whoever is inside. Yields. Returns false if someone
-- kept standing in the doorway.
function LiftService.goTo(stop: string): boolean
	local target = cabs[stop]
	if not target or locked[stop] or isBusy or target == current then
		return false
	end
	isBusy = true
	local this = run
	local from = current

	local patience = os.clock() + Config.DoorwaySeconds
	while isDoorwayBlocked(from) do
		if os.clock() > patience or run ~= this then
			isBusy = false
			return false
		end
		task.wait(0.1)
	end

	setDoors(from, false, Config.DoorSeconds)
	task.wait(Config.DoorSeconds + 0.3)
	if run ~= this then
		return false
	end
	-- Someone stepped in at the last moment, so let them out again.
	if isDoorwayBlocked(from) then
		setDoors(from, true, Config.DoorSeconds)
		task.wait(Config.DoorSeconds)
		isBusy = false
		return false
	end

	local shift = target.space.Position - from.space.Position
	for _, body in getBodies() do
		local character = body :: Model
		if isRiding(from, character) then
			character:PivotTo(character:GetPivot() + shift)
		end
	end
	current = target
	HotelService.setSpots(target.model:FindFirstChild("Spots") :: Instance)

	target.model:SetAttribute("Moving", true)
	InteractionService.playSound("LiftMotor", target.space)
	-- The display counts every floor on the way.
	local floors = math.abs(target.level - from.level)
	local direction = math.sign(target.level - from.level)
	local seconds = Config.RideSeconds + (floors - 1) * Config.SecondsPerFloor
	if seconds > Config.MotorSeconds then
		task.delay(seconds - Config.MotorSeconds, function()
			if run == this then
				InteractionService.playSound("LiftMotor", target.space)
			end
		end)
	end
	task.wait(seconds * 0.2)
	for floor = 1, floors do
		task.wait(seconds * 0.4 / floors)
		if run ~= this then
			return false
		end
		show(getFloorName(from.level + direction * floor))
	end
	task.wait(seconds * 0.4)
	target.model:SetAttribute("Moving", nil)
	if run ~= this then
		return false
	end
	InteractionService.playSound("LiftClunk", target.space)
	task.wait(0.35)
	InteractionService.playSound("LiftDing", target.space)
	task.wait(0.55)
	if run ~= this then
		return false
	end
	setDoors(target, true, Config.DoorSeconds)
	task.wait(Config.DoorSeconds)
	if run == this then
		isBusy = false
	end
	return true
end

-- Closes a stop to everyone, or opens it. Its button goes dark in every cab.
function LiftService.setLocked(stop: string, isLocked: boolean)
	locked[stop] = isLocked
	for _, cab in cabs do
		local control = cab.model:FindFirstChild(`To{stop}`)
		if not control then
			continue
		end
		if isLocked then
			CollectionService:RemoveTag(control, "Interactable")
		else
			CollectionService:AddTag(control, "Interactable")
		end
		local button = control:FindFirstChild("Button") :: BasePart
		button.Color = if isLocked then BUTTON_OFF else BUTTON_ON
		button.Material = if isLocked then Enum.Material.SmoothPlastic else Enum.Material.Neon
		local gui = (control:FindFirstChild("Number") :: Instance):FindFirstChildOfClass("SurfaceGui") :: SurfaceGui
		gui.LightInfluence = if isLocked then 1 else 0;
		(gui:FindFirstChild("Text") :: TextLabel).TextColor3 = if isLocked then NUMBER_OFF else NUMBER_ON
	end
end

-- True for someone standing in the lift, wherever it is.
function LiftService.isInLift(character: Model): boolean
	return isRiding(current, character)
end

function LiftService.getStop(): string
	return current.stop
end

local function reset()
	run += 1
	isBusy = false
	current = cabs[FIRST_STOP]
	for _, cab in cabs do
		setDoors(cab, false, 0)
		cab.model:SetAttribute("Moving", nil)
	end
	show(getFloorName(current.level))
	HotelService.setSpots(current.model:FindFirstChild("Spots") :: Instance)
end

local function openForArrival()
	isBusy = true
	local this = run
	InteractionService.playSound("LiftDing", current.space)
	task.wait(0.55)
	setDoors(current, true, Config.DoorSeconds)
	task.wait(Config.DoorSeconds)
	if run == this then
		isBusy = false
	end
end

local function addCab(model: Model, stop: string)
	local cab: Cab = {
		stop = stop,
		level = model:GetAttribute("Level") :: number,
		model = model,
		doors = {},
		space = model:WaitForChild("Space") :: BasePart,
		displays = {},
	}
	for _, item in model:GetDescendants() do
		if item.Name == "FloorText" and item:IsA("TextLabel") then
			table.insert(cab.displays, item)
		end
	end
	for name, side in { DoorLeft = -1, DoorRight = 1 } do
		local part = model:WaitForChild(name) :: BasePart
		table.insert(cab.doors, { part = part, closed = part.CFrame, side = side, slide = nil })
	end
	local bulb = model:WaitForChild("Bulb") :: BasePart
	bulb.Material = Enum.Material.Neon
	bulb.Color = Color3.fromRGB(255, 214, 150);
	(bulb:WaitForChild("Light") :: PointLight).Enabled = true
	cabs[stop] = cab
end

function LiftService.Init()
	for _, model in Workspace:WaitForChild("Hotel"):GetChildren() do
		local stop = model:GetAttribute("Stop")
		if model:IsA("Model") and type(stop) == "string" then
			addCab(model, stop)
		end
	end
	HotelService.onReset(reset)
	HotelService.onTeamReady(openForArrival)
	-- The buttons inside, and the call button outside. Each names the stop it
	-- leads to in a Target attribute.
	InteractionService.register("Lift", function(player, object)
		local target = object:GetAttribute("Target")
		if type(target) ~= "string" then
			return
		end
		InteractionService.playSound("Switch", if object:IsA("Model") then object.PrimaryPart :: BasePart else object :: BasePart)
		local isCall = object.Name == "CallButton"
		if target == current.stop and isBusy then
			InteractionService.say(player, if isCall then "It's coming" else "The lift is moving")
		elseif target == current.stop then
			InteractionService.say(player, if isCall then "The lift is here" else "You're already on this floor")
		elseif isBusy then
			InteractionService.say(player, "The lift is moving")
		else
			LiftService.goTo(target)
		end
	end)
	reset()
end

return LiftService
