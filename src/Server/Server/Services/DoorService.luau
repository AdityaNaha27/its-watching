--!strict
-- Doors that swing on a hinge, away from whoever opens them. The model's pivot
-- is the hinge. A Locked attribute names the item that opens it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Door
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))
local ItemService = require(script.Parent:WaitForChild("ItemService"))

type Door = {
	model: Model,
	leaf: BasePart,
	closed: CFrame,
	-- Degrees from shut, and where it is heading.
	angle: number,
	isOpen: boolean,
	isMoving: boolean,
	lock: string?,
	-- Nobody can use it for now.
	isHeld: boolean,
}

local DoorService = {}

local doors: { [Instance]: Door } = {}
local unlockListeners: { (object: Instance) -> () } = {}
local useListeners: { (player: Player, object: Instance) -> () } = {}

-- Calls the listener when a locked door is unlocked.
function DoorService.onUnlocked(listener: (object: Instance) -> ())
	table.insert(unlockListeners, listener)
end

-- Calls the listener whenever a player opens or closes a door.
function DoorService.onUsed(listener: (player: Player, object: Instance) -> ())
	table.insert(useListeners, listener)
end

local function unlock(object: Instance, door: Door)
	door.lock = nil
	for _, listener in unlockListeners do
		task.spawn(listener, object)
	end
end

local function setAngle(door: Door, degrees: number)
	door.angle = degrees
	door.model:PivotTo(door.closed * CFrame.Angles(0, math.rad(degrees), 0))
end

local function isBlocked(door: Door): boolean
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local bodies: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(bodies, player.Character)
		end
	end
	params.FilterDescendantsInstances = bodies
	return #workspace:GetPartsInPart(door.leaf, params) > 0
end

-- Yields until it is there. The door must already be marked as moving.
local function turn(door: Door, target: number, seconds: number, style: Enum.EasingStyle, direction: Enum.EasingDirection)
	local start, begun = door.angle, os.clock()
	while true do
		local progress = math.min((os.clock() - begun) / seconds, 1)
		local eased = TweenService:GetValue(progress, style, direction)
		setAngle(door, start + (target - start) * eased)
		if progress == 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
end

local function startMoving(door: Door)
	door.isMoving = true
	-- People can pass through it while it moves, so it never pushes or traps.
	door.leaf.CanCollide = false
end

-- Solid again once nobody is standing in it.
local function stopMoving(door: Door)
	door.isMoving = false
	while not door.isMoving and isBlocked(door) do
		task.wait(0.1)
	end
	if not door.isMoving then
		door.leaf.CanCollide = true
	end
end

-- Yields until the door has stopped.
local function swing(door: Door, target: number)
	startMoving(door)
	turn(door, target, Config.Seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	stopMoving(door)
end

local function use(player: Player, object: Instance)
	local door = doors[object]
	if not door or door.isMoving or door.isHeld then
		return
	end
	if door.lock then
		if not ItemService.has(door.lock) then
			InteractionService.playSound("Locked", door.leaf)
			InteractionService.say(player, "It's locked")
			return
		end
		unlock(object, door)
		InteractionService.playSound("Unlock", door.leaf)
		InteractionService.sayToAll(`{player.DisplayName} unlocked the {object:GetAttribute("Label") or "door"}`)
	end

	door.isOpen = not door.isOpen
	object:SetAttribute("Prompt", if door.isOpen then "Close" else "Open")
	for _, listener in useListeners do
		task.spawn(listener, player, object)
	end
	if door.isOpen then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local side = if root and root:IsA("BasePart") then door.closed:PointToObjectSpace(root.Position).Z else 1
		InteractionService.playSound("DoorOpen", door.leaf)
		InteractionService.playSound("DoorCreak", door.leaf)
		swing(door, if side > 0 then Config.OpenDegrees else -Config.OpenDegrees)
	else
		task.delay(Config.Seconds - 0.15, InteractionService.playSound, "DoorClose", door.leaf)
		swing(door, 0)
	end
end

local function reset()
	for object, door in doors do
		local lock = object:GetAttribute("Locked")
		door.lock = if type(lock) == "string" then lock else nil
		door.isOpen = false
		door.isHeld = false
		object:SetAttribute("Prompt", "Open")
		if not door.isMoving then
			setAngle(door, 0)
			door.leaf.CanCollide = true
		else
			task.spawn(function()
				while door.isMoving do
					task.wait()
				end
				if not door.isOpen then
					setAngle(door, 0)
				end
			end)
		end
	end
end

-- Stands a shut door open without a sound, for when nobody is there to see.
-- Returns false if it is open, moving or locked.
function DoorService.openQuietly(object: Instance): boolean
	local door = doors[object]
	if not door or door.isOpen or door.isMoving or door.lock then
		return false
	end
	door.isOpen = true
	object:SetAttribute("Prompt", "Close")
	setAngle(door, Config.OpenDegrees)
	return true
end

-- Opens it, unlocking it if need be, and keeps anyone from shutting it.
function DoorService.holdOpen(object: Instance)
	local door = doors[object]
	if not door then
		return
	end
	door.isHeld = true
	if door.lock then
		unlock(object, door)
	end
	while door.isMoving do
		task.wait()
	end
	if not door.isOpen then
		door.isOpen = true
		object:SetAttribute("Prompt", "Close")
		InteractionService.playSound("DoorOpen", door.leaf)
		swing(door, Config.OpenDegrees)
	end
end

-- Lets people use it again.
function DoorService.release(object: Instance)
	local door = doors[object]
	if door then
		door.isHeld = false
	end
end

-- Something other than a player pushes it open, slowly, away from where it
-- stands. Yields until it is open. Returns false if it is locked.
function DoorService.pushOpen(object: Instance, from: Vector3, seconds: number): boolean
	local door = doors[object]
	if not door or door.lock then
		return false
	end
	while door.isMoving do
		task.wait()
	end
	if not door.isOpen then
		door.isOpen = true
		object:SetAttribute("Prompt", "Close")
		local side = door.closed:PointToObjectSpace(from).Z
		InteractionService.playSound("DoorCreak", door.leaf)
		startMoving(door)
		turn(door, if side > 0 then Config.OpenDegrees else -Config.OpenDegrees, seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		task.spawn(stopMoving, door)
	end
	return true
end

-- Whether something would have to open it to go through.
function DoorService.isShut(object: Instance): boolean
	local door = doors[object]
	return door ~= nil and (not door.isOpen or door.isMoving)
end

function DoorService.isOpen(object: Instance): boolean
	local door = doors[object]
	return door ~= nil and door.isOpen and not door.isMoving and not door.isHeld
end

-- Slams it by itself. With `forGood`, nothing opens it until the shift ends.
function DoorService.slam(object: Instance, forGood: boolean)
	local door = doors[object]
	if not door then
		return
	end
	door.isHeld = true
	while door.isMoving do
		task.wait()
	end
	door.isOpen = false
	object:SetAttribute("Prompt", "Open")
	if forGood then
		door.lock = "Nothing"
	end
	startMoving(door)
	InteractionService.playSound("DoorCreakHard", door.leaf)
	turn(door, door.angle * (1 - Config.CreakPart), Config.CreakSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	-- Sounds take a moment to be heard, so it starts with the swing.
	InteractionService.playSound("DoorSlam", door.leaf)
	turn(door, 0, Config.SlamSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	door.isHeld = false
	stopMoving(door)
end

function DoorService.Init()
	InteractionService.register("Door", use)
	-- Doors that never open, such as the main entrance.
	InteractionService.register("Sealed", function(player, object)
		local part = if object:IsA("Model") then object.PrimaryPart else nil
		if part then
			InteractionService.playSound(object:GetAttribute("Sound") or "Locked", part)
		end
		InteractionService.say(player, object:GetAttribute("Message") or "It won't open")
	end)
	HotelService.onReset(reset)
end

function DoorService.Start()
	for _, object in InteractionService.getAll("Door") do
		local leaf = object:FindFirstChild("Leaf")
		if object:IsA("Model") and leaf and leaf:IsA("BasePart") then
			doors[object] = {
				model = object,
				leaf = leaf,
				closed = object:GetPivot(),
				angle = 0,
				isOpen = false,
				isMoving = false,
				lock = nil,
				isHeld = false,
			}
		else
			warn(`[Doors] {object:GetFullName()} needs to be a model with a part called Leaf`)
		end
	end
	reset()
end

return DoorService
