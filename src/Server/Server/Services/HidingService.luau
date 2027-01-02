--!strict
-- Wardrobes and crates that a player can hide inside. One fits in each. Whoever
-- hides cannot be hurt: anything that hunts must ask isHidden first. Only if they
-- stay too long does WomanService tear it open.
-- A spot has the "HidingSpot" tag and a Door, which may be a lid. Swing is how
-- far that turns to open, in degrees. Inside and Outside are places for the
-- body, Over is one to climb across on the way, Eye is for looking out, and Lean is how far
-- that moves when they look sideways.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Hiding
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))

type Spot = {
	model: Model,
	door: Model,
	closed: CFrame,
	player: Player?,
	character: Model?,
	-- Getting in or out, when nothing else can happen to it.
	isMoving: boolean,
	wasLit: boolean,
	-- Held shut from outside, and torn open for good.
	isTrapped: boolean,
	isBroken: boolean,
	-- Goes up whenever it is emptied, so a move under way knows to stop.
	run: number,
}

local HidingService = {}

local TAG = "HidingSpot"
local PROMPT = "Hide inside"
local TAKEN = "Someone is hiding here"
local TRAPPED = "It won't open"
local DESTROYED = "This hiding spot has been destroyed"
-- How long a torn off door flies.
local FLY_SECONDS = 0.4

local spots: { [Instance]: Spot } = {}
local spotOf: { [Player]: Spot } = {}
local listeners: { (player: Player, spot: Model, isIn: boolean) -> () } = {}

-- True from the moment they climb in until they climb out.
function HidingService.isHidden(player: Player): boolean
	return spotOf[player] ~= nil
end

-- The wardrobe or crate they are in, for something that saw them go in.
function HidingService.getSpot(player: Player): Model?
	local spot = spotOf[player]
	return if spot then spot.model else nil
end

-- Calls the listener when somebody starts to climb in or out. Both creak.
function HidingService.onMoved(listener: (player: Player, spot: Model, isIn: boolean) -> ())
	table.insert(listeners, listener)
end

local function report(player: Player, spot: Spot, isIn: boolean)
	for _, listener in listeners do
		task.spawn(listener, player, spot.model, isIn)
	end
end

local function move(spot: Spot, seconds: number, step: (number) -> ()): boolean
	local this = spot.run
	local begun = os.clock()
	while spot.run == this do
		local part = math.min((os.clock() - begun) / seconds, 1)
		step(TweenService:GetValue(part, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut))
		if part == 1 then
			return true
		end
		RunService.Heartbeat:Wait()
	end
	return false
end

local function swing(spot: Spot, from: number, to: number): boolean
	return move(spot, Config.DoorSeconds, function(part)
		local turned = (spot.model:GetAttribute("Swing") :: Vector3) * math.rad(from + (to - from) * part)
		spot.door:PivotTo(spot.closed * CFrame.Angles(turned.X, turned.Y, turned.Z))
	end)
end

-- Straight in, or up and over the edge.
local function carry(spot: Spot, character: Model, from: CFrame, to: CFrame): boolean
	local over = spot.model:GetAttribute("Over")
	if typeof(over) ~= "CFrame" then
		return move(spot, Config.StepSeconds, function(part)
			character:PivotTo(from:Lerp(to, part))
		end)
	end
	return move(spot, Config.ClimbSeconds, function(part)
		character:PivotTo(from:Lerp(over, part):Lerp(over:Lerp(to, part), part))
	end)
end

local function getRoot(character: Model): BasePart?
	local root = character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Empties a spot at once, whatever was going on.
local function release(spot: Spot)
	spot.run += 1
	spot.isMoving, spot.isTrapped = false, false
	local player, character = spot.player, spot.character
	spot.player, spot.character = nil, nil
	if player and spotOf[player] == spot then
		spotOf[player] = nil
	end
	if character then
		character:SetAttribute("Hiding", nil)
		local root = getRoot(character)
		if root and character.Parent then
			root.Anchored = false
		end
	end
	if not spot.isBroken then
		spot.door:PivotTo(spot.closed)
		spot.model:SetAttribute("Prompt", PROMPT)
	end
end

-- Every one of them whole and empty again.
function HidingService.startOver()
	for _, spot in spots do
		spot.isBroken = false
		spot.model:SetAttribute("Broken", nil)
		release(spot)
	end
end

-- For something that must have them elsewhere at once.
function HidingService.takeOut(player: Player)
	local spot = spotOf[player]
	if spot then
		release(spot)
	end
end

-- Whoever is inside cannot get out any more. False if they are not in there, or
-- are climbing in or out.
function HidingService.trap(player: Player, spot: Model): boolean
	local held = spotOf[player]
	if not held or held.model ~= spot or held.isMoving then
		return false
	end
	held.isTrapped = true
	return true
end

-- They can get out again after all.
function HidingService.untrap(player: Player)
	local held = spotOf[player]
	if held then
		held.isTrapped = false
	end
end

-- Where a torn off door ends up: flat on the floor, `beside` and in front.
local function getLanding(spot: Spot, beside: Vector3): CFrame
	local box, size = spot.door:GetBoundingBox()
	local outside = spot.model:GetAttribute("Outside") :: CFrame
	local floor = (spot.model.PrimaryPart :: BasePart).Position.Y - (spot.model.PrimaryPart :: BasePart).Size.Y / 2
	-- Its thin side goes up.
	local thickness = math.min(size.X, size.Y, size.Z)
	local lying = if size.Y == thickness then CFrame.identity else CFrame.Angles(-math.pi / 2, 0, 0)
	local at = Vector3.new(outside.Position.X, floor + thickness / 2 + 0.05, outside.Position.Z) + beside
	local landing = CFrame.new(at) * CFrame.Angles(0, math.atan2(-beside.X, -beside.Z) + 0.3, 0) * lying
	return landing * box:ToObjectSpace(spot.door:GetPivot())
end

-- Pulls at the door for `strain` seconds, and then tears it off and leaves it
-- `beside` the place, which nobody can use any more. Something else must hold
-- whoever is inside, and take them out.
function HidingService.tearOpen(player: Player, beside: Vector3, strain: number)
	local spot = spotOf[player]
	local character = spot and spot.character
	if not spot or not character then
		return
	end
	local wasLit = spot.wasLit
	spot.isBroken = true
	release(spot)
	local this = spot.run
	spot.model:SetAttribute("Prompt", nil)
	spot.model:SetAttribute("Broken", true)
	local root = getRoot(character)
	if root then
		root.Anchored = true
	end
	local closed, landing = spot.door:GetPivot(), getLanding(spot, beside)
	local outward = (spot.model:GetAttribute("Outside") :: CFrame).LookVector
	local begun = os.clock()
	while spot.run == this and os.clock() - begun < strain do
		-- It gives a little more each time.
		local part = (os.clock() - begun) / strain
		local pulled = 0.05 + 0.16 * part * math.abs(math.sin(part * 11))
		spot.door:PivotTo((closed + outward * pulled) * CFrame.Angles(0, 0, math.rad(1.6) * part * math.sin(part * 23)))
		RunService.Heartbeat:Wait()
	end
	begun = os.clock()
	while spot.run == this do
		local part = math.min((os.clock() - begun) / FLY_SECONDS, 1)
		-- Out first, then aside, turning all the way.
		spot.door:PivotTo(closed:Lerp(landing, part) + (Vector3.yAxis * 1.6 + outward * 1.3) * math.sin(math.pi * part))
		if part == 1 then
			-- It still offers itself, or a phone would have no button to press, and
			-- then says what happened to it.
			spot.model:SetAttribute("Prompt", PROMPT)
			break
		end
		RunService.Heartbeat:Wait()
	end
	if wasLit then
		-- When they wake up.
		task.delay(4, function()
			if character.Parent then
				character:SetAttribute("Flashlight", true)
			end
		end)
	end
end

local function enter(player: Player, spot: Spot, character: Model, root: BasePart)
	spot.player, spot.character, spot.isMoving = player, character, true
	spotOf[player] = spot
	spot.wasLit = character:GetAttribute("Flashlight") == true
	spot.model:SetAttribute("Prompt", TAKEN)
	character:SetAttribute("Hiding", spot.model.Name)
	report(player, spot, true)
	InteractionService.playSound("DoorCreak", spot.door.PrimaryPart :: BasePart)
	root.Anchored = true
	-- Dead, or their body is gone, which happens whenever they leave.
	local this = spot.run
	local function onLost()
		if spot.run == this and spot.character == character then
			release(spot)
		end
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Once(onLost)
	end
	character.AncestryChanged:Connect(function()
		if not character:IsDescendantOf(workspace) then
			onLost()
		end
	end)
	local from, inside = character:GetPivot(), spot.model:GetAttribute("Inside") :: CFrame
	if not swing(spot, 0, 1) or not carry(spot, character, from, inside) then
		return
	end
	-- They see where they climb, and then it goes dark.
	character:SetAttribute("Flashlight", false)
	if swing(spot, 1, 0) then
		InteractionService.playSound("DoorClose", spot.door.PrimaryPart :: BasePart)
		spot.isMoving = false
	end
end

local function leave(player: Player, spot: Spot)
	local character = spot.character
	if spot.isMoving or not character then
		return
	end
	if spot.isTrapped then
		InteractionService.say(player, TRAPPED)
		return
	end
	spot.isMoving = true
	report(player, spot, false)
	InteractionService.playSound("DoorCreak", spot.door.PrimaryPart :: BasePart)
	local inside, outside = spot.model:GetAttribute("Inside") :: CFrame, spot.model:GetAttribute("Outside") :: CFrame
	if
		not swing(spot, 0, 1)
		or not carry(spot, character, inside, outside)
	then
		return
	end
	-- They are out. The door falls shut behind them.
	local root = getRoot(character)
	if root then
		root.Anchored = false
	end
	character:SetAttribute("Hiding", nil)
	if spot.wasLit then
		character:SetAttribute("Flashlight", true)
	end
	spotOf[player] = nil
	spot.player, spot.character = nil, nil
	if swing(spot, 1, 0) then
		spot.isMoving = false
		spot.model:SetAttribute("Prompt", PROMPT)
	end
end

local function onUse(player: Player, object: Instance)
	local own = spotOf[player]
	if own then
		leave(player, own)
		return
	end
	local spot = spots[object]
	if not spot then
		return
	end
	if spot.isBroken then
		InteractionService.say(player, DESTROYED)
		return
	end
	if spot.player then
		InteractionService.say(player, TAKEN)
		return
	end
	local character = player.Character
	local root = character and getRoot(character)
	-- Anchored means that something already holds them.
	if spot.isMoving or not character or not root or root.Anchored then
		return
	end
	enter(player, spot, character, root)
end

function HidingService.Init()
	for _, model in CollectionService:GetTagged(TAG) do
		if model:IsA("Model") and model:IsDescendantOf(workspace) then
			local door = model:FindFirstChild("Door") :: Model
			spots[model] = { model = model, door = door, closed = door:GetPivot(), isMoving = false, wasLit = false, isTrapped = false, isBroken = false, run = 0 }
			model:SetAttribute("Prompt", PROMPT)
		end
	end
	InteractionService.register("Hide", onUse)
	HotelService.onReset(HidingService.startOver)
	Players.PlayerRemoving:Connect(function(player)
		local spot = spotOf[player]
		if spot then
			release(spot)
		end
	end)
end

return HidingService
