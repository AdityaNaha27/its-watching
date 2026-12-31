--!strict
-- Old batteries hidden on floor 13. Every place in Hotel.Floor13.Hidden can be
-- searched, but only some hold anything, and which ones changes every shift.
-- Everyone carries one at a time, and it goes back if they are caught.
-- A place may have a Cover, which moves to its Opened offset, and an Appliance.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).HiddenAppliances
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))
local WomanService = require(script.Parent:WaitForChild("WomanService"))

type Held = { place: Place, character: Model, connections: { RBXScriptConnection } }
type Place = { model: Model, cover: Model?, closed: CFrame?, appliance: Model, zone: string }

local HiddenApplianceService = {}

local places: { Place } = {}
-- Out of their places: carried, or in the generator.
local found = 0
local carried: { [Player]: Held } = {}
local takenListeners: { () -> () } = {}
-- Goes up at every reset, so a cover still moving knows to stop.
local run = 0
-- Whether to help a team that finds nothing, and since when it has not.
local isHelping = false
local quietSince = 0

local function getPlace(object: Instance): Place?
	for _, place in places do
		if place.cover == object or place.appliance == object then
			return place
		end
	end
	return nil
end

local function moveCover(cover: Model, from: CFrame, to: CFrame)
	local this = run
	local begun = os.clock()
	while run == this do
		local part = math.min((os.clock() - begun) / Config.CoverSeconds, 1)
		cover:PivotTo(from:Lerp(to, TweenService:GetValue(part, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)))
		if part == 1 then
			return
		end
		RunService.Heartbeat:Wait()
	end
end

local function openCover(player: Player, object: Instance)
	local place = getPlace(object)
	local cover = place and place.cover
	if not place or not cover or not place.closed then
		return
	end
	-- Once only.
	CollectionService:RemoveTag(cover, "Interactable")
	for _, piece in cover:GetDescendants() do
		if piece:IsA("BasePart") then
			piece.CanCollide = false
		end
	end
	InteractionService.playSound("DoorCreak", cover.PrimaryPart :: BasePart)
	local this = run
	moveCover(cover, place.closed, place.closed * (cover:GetAttribute("Opened") :: CFrame))
	if run ~= this then
		return
	end
	if place.appliance.Parent then
		CollectionService:AddTag(place.appliance, "Interactable")
	else
		InteractionService.say(player, "Nothing but dust")
	end
end

local function setUsable(object: Instance, isUsable: boolean)
	if isUsable then
		CollectionService:AddTag(object, "Interactable")
	else
		CollectionService:RemoveTag(object, "Interactable")
	end
end

-- Takes it out of their hands. Returns where it came from.
local function letGo(player: Player): Place?
	local held = carried[player]
	if not held then
		return nil
	end
	carried[player] = nil
	for _, connection in held.connections do
		connection:Disconnect()
	end
	held.character:SetAttribute("Carrying", nil)
	return held.place
end

-- Caught, fallen or gone: it is back where it was found.
local function putBack(player: Player)
	local place = letGo(player)
	if not place then
		return
	end
	found -= 1
	place.appliance.Parent = place.model
	setUsable(place.appliance, true)
	InteractionService.announce(`{player.DisplayName} lost the battery. It is back in the old {place.appliance:GetAttribute("Label")}`)
end

local function take(player: Player, object: Instance)
	local place = getPlace(object)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not place or not object.Parent or not character or not humanoid then
		return
	elseif carried[player] then
		InteractionService.say(player, "One battery is all you can carry. Take it to the generator")
		return
	end
	InteractionService.playSound("FuseFit", place.appliance.PrimaryPart :: BasePart)
	object.Parent = nil
	object:SetAttribute("Shows", nil)
	found += 1
	local function lose()
		putBack(player)
	end
	carried[player] = {
		place = place,
		character = character,
		connections = {
			humanoid.Died:Connect(lose),
			character.AncestryChanged:Connect(function()
				if not character:IsDescendantOf(Workspace) then
					lose()
				end
			end),
		},
	}
	character:SetAttribute("Carrying", true)
	InteractionService.announce(`{player.DisplayName} has a battery. It goes to the generator`)
	for _, listener in takenListeners do
		task.spawn(listener)
	end
end

-- Calls the listener whenever someone takes one.
function HiddenApplianceService.onTaken(listener: () -> ())
	table.insert(takenListeners, listener)
end

function HiddenApplianceService.isCarrying(player: Player): boolean
	return carried[player] ~= nil
end

-- Help for a team that finds nothing ---------------------------------------------

-- The one nearest to anybody on the floor.
local function getNearest(): Place?
	local best, nearest = nil :: Place?, math.huge
	for _, place in places do
		if place.appliance.Parent then
			local at = place.appliance:GetPivot().Position
			for _, player in Players:GetPlayers() do
				local character = player.Character
				if character and HotelService.isInside(player) then
					local away = (character:GetPivot().Position - at).Magnitude
					if away < nearest then
						best, nearest = place, away
					end
				end
			end
		end
	end
	return best
end

-- Shows the nearest one through the walls for a while. Yields.
local function help()
	local place = getNearest()
	if not place then
		return
	end
	InteractionService.announce("Something is crackling. Look for the red glow")
	place.appliance:SetAttribute("Shows", true)
	task.wait(Config.HelpSeconds)
	place.appliance:SetAttribute("Shows", nil)
end

-- On from when the generator is found until it has all it needs.
function HiddenApplianceService.setHelping(on: boolean)
	isHelping = on
	quietSince = os.clock()
end

function HiddenApplianceService.getQuietSeconds(): number
	return os.clock() - quietSince
end

local function watchForHelp()
	while true do
		task.wait(0.5)
		if not isHelping or next(carried) then
			quietSince = os.clock()
		elseif os.clock() - quietSince > (if WomanService.getTeamSize() == 1 then Config.HelpAfterAlone else Config.HelpAfter) then
			help()
			quietSince = os.clock()
		end
	end
end

-- For the generator. Returns whether they had one.
function HiddenApplianceService.use(player: Player): boolean
	return letGo(player) ~= nil
end

-- Which places hold something: as evenly as possible over the parts of the
-- floor, so that nobody can stay in one corner and find them all.
local function choose(order: { Place }): { [Place]: boolean }
	local chosen: { [Place]: boolean } = {}
	local perZone: { [string]: number } = {}
	for _ = 1, math.min(Config.Count, #order) do
		local best: Place? = nil
		local fewest = math.huge
		for _, place in order do
			local count = perZone[place.zone] or 0
			if not chosen[place] and count < fewest then
				best, fewest = place, count
			end
		end
		if best then
			chosen[best] = true
			perZone[best.zone] = fewest + 1
		end
	end
	return chosen
end

local function reset()
	run += 1
	for player in carried do
		letGo(player)
	end
	found = 0
	local order = table.clone(places)
	Random.new():Shuffle(order)
	local isChosen = choose(order)
	for _, place in order do
		local isUsed = isChosen[place] == true
		CollectionService:RemoveTag(place.appliance, "Interactable")
		place.appliance:SetAttribute("Shows", nil)
		place.appliance.Parent = if isUsed then place.model else nil
		if place.cover and place.closed then
			place.cover:PivotTo(place.closed)
			CollectionService:AddTag(place.cover, "Interactable")
		elseif isUsed then
			CollectionService:AddTag(place.appliance, "Interactable")
		end
	end
end

-- When the team tries floor 13 again: every battery goes back, in new places.
function HiddenApplianceService.startOver()
	reset()
end

-- For the automatic tests.
function HiddenApplianceService.getPlaces(): { Place }
	return places
end

function HiddenApplianceService.getFound(): number
	return found
end

function HiddenApplianceService.Init()
	for _, model in (Workspace:WaitForChild("Hotel") :: any).Floor13.Hidden:GetChildren() do
		local cover = model:FindFirstChild("Cover")
		table.insert(places, {
			model = model,
			cover = cover,
			closed = if cover then cover:GetPivot() else nil,
			appliance = model.Appliance,
			zone = model:GetAttribute("Zone") or "",
		})
	end
	InteractionService.register("Cover", openCover)
	InteractionService.register("Appliance", take)
	WomanService.onCaught(putBack)
	HotelService.onReset(reset)
	ScareService.addShortcut("ShowBattery", "Floor 13: show the nearest battery", function()
		task.spawn(help)
	end)
end

function HiddenApplianceService.Start()
	reset()
	watchForHelp()
end

return HiddenApplianceService
