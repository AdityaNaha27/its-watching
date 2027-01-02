--!strict
-- "Jumpscare everyone": someone pays, and a little later the Observer jumps at
-- all of their teammates, each on their own screen (SentScareController). It
-- never comes in the middle of a chase, a scene or another scare, and the Woman
-- in White stands still until everyone can see again. Nobody loses anything by
-- it. Anyone can turn these off for themselves, and that is remembered.
-- Settings are under SentScare in ScareConfig, and the product in ShopConfig.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).SentScare
local EndingService = require(script.Parent:WaitForChild("EndingService"))
local FirstSightService = require(script.Parent:WaitForChild("FirstSightService"))
local FloorThirteenService = require(script.Parent:WaitForChild("FloorThirteenService"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))
local LivesService = require(script.Parent:WaitForChild("LivesService"))
local PurchaseService = require(script.Parent:WaitForChild("PurchaseService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))
local TowelRoomService = require(script.Parent:WaitForChild("TowelRoomService"))
local WallPhoneService = require(script.Parent:WaitForChild("WallPhoneService"))
local WindowScareService = require(script.Parent:WaitForChild("WindowScareService"))
local WomanService = require(script.Parent:WaitForChild("WomanService"))

local SentScareService = {}

local PRODUCT = "Jumpscare"
local NAME = "SentScare"
local STORE_NAME = "SentScarePreferences"
-- On each player, true for those who do not want them.
local OFF = "NoSentScares"
-- Pressing the switch over and over is saved once.
local SETTLE_SECONDS = 3
-- It takes longer for some than for others.
local LENGTH = Config.LongestSeconds

-- When it may happen, by what else is going on.
local CALM_ROOM = { Closed = true, Report = true }
local CALM_FLOOR = { Idle = true, Dead = true, Powered = true }
local CALM_CALL = { Quiet = true, Dead = true }

local random = Random.new()
local event: RemoteEvent
-- Goes up at every reset.
local run = 0
local isOnItsWay = false
local readyAt = 0
local saving: { [Player]: boolean } = {}
-- Who has not seen it to the end yet.
local watching: { [Player]: boolean } = {}

-- Everyone it would reach.
local function getTargets(buyer: Player): { Player }
	local targets = {}
	for _, player in Players:GetPlayers() do
		if player ~= buyer and HotelService.isInside(player) and not LivesService.isOut(player) and not player:GetAttribute(OFF) then
			table.insert(targets, player)
		end
	end
	return targets
end

-- They know him, or have come so far that they must.
local function isOpen(): boolean
	return ScareService.hasMetHim() or FloorThirteenService.getStage() ~= "Idle"
end

local function isCalm(): boolean
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if HotelService.isInside(player) and character and (character:GetAttribute("Caught") or not character:GetAttribute("Placed")) then
			return false
		end
	end
	return ScareService.getActive() == nil
		and CALM_ROOM[TowelRoomService.getStage()] == true
		and CALM_FLOOR[FloorThirteenService.getStage()] == true
		and CALM_CALL[WallPhoneService.getState().call] == true
		and EndingService.getStage() == "Idle"
		and not WindowScareService.isThere()
		and not FirstSightService.isPlaying()
		and not LivesService.isNobodyLeft()
		and not WomanService.isBusy()
end

-- What the menu needs to know.
local function show()
	event:SetAttribute("Open", isOpen() and PurchaseService.isForSale(PRODUCT))
	event:SetAttribute("OnItsWay", isOnItsWay)
	event:SetAttribute("ReadyAt", readyAt)
end

local function mayAsk(player: Player): boolean
	return HotelService.isInside(player)
		and isOpen()
		and PurchaseService.isForSale(PRODUCT)
		and not isOnItsWay
		and Workspace:GetServerTimeNow() >= readyAt
		and #getTargets(player) > 0
end

-- Everyone can see again, so everything else goes on.
local function checkOver()
	if next(watching) == nil then
		WomanService.thaw(Config.WomanStillAfter)
		ScareService.release(NAME)
	end
end

local function start(from: string, targets: { Player })
	table.clear(watching)
	WomanService.freeze(LENGTH + Config.WomanStillAfter)
	ScareService.reserve(NAME, "Jumpscare everyone", LENGTH, Config.QuietAfter)
	for _, player in targets do
		watching[player] = true
		event:FireClient(player, from)
	end
end

-- Waits for a good moment and then uses what they have paid for. Yields.
local function send(buyer: Player)
	if isOnItsWay then
		return
	end
	isOnItsWay = true
	show()
	local this = run
	InteractionService.say(buyer, "It is on its way. Act normal")
	local now = os.clock()
	local earliest = now + random:NextNumber(Config.WaitSeconds.Min, Config.WaitSeconds.Max)
	local latest = now + Config.LongestWait
	local hasSent = false
	while run == this and buyer.Parent and os.clock() < latest and not hasSent do
		task.wait(0.25)
		if run == this and os.clock() >= earliest and isCalm() and #getTargets(buyer) > 0 then
			if not PurchaseService.take(buyer, PRODUCT) then
				break
			end
			-- That took a moment, and something else may have begun.
			local targets = getTargets(buyer)
			if run == this and isCalm() and #targets > 0 then
				hasSent = true
				readyAt = Workspace:GetServerTimeNow() + LENGTH + Config.Between
				start(buyer.DisplayName, targets)
				InteractionService.say(buyer, if #targets == 1 then `You scared {targets[1].DisplayName}` else `You scared {#targets} people`)
			else
				PurchaseService.giveBack(buyer, PRODUCT)
			end
		end
	end
	if run ~= this then
		return
	end
	isOnItsWay = false
	show()
	if not hasSent and buyer.Parent then
		InteractionService.say(buyer, "There was no good moment. Your jumpscare is saved")
	end
end

local function onRequest(player: Player, action: unknown, value: unknown)
	if action == "Send" and mayAsk(player) then
		if PurchaseService.getSaved(player, PRODUCT) > 0 then
			send(player)
		else
			PurchaseService.offer(player, PRODUCT)
		end
	end
end

-- Remembering who does not want them --------------------------------------------

local function keyFor(player: Player): string
	return `User_{player.UserId}`
end

local function load(player: Player)
	if RunService:IsStudio() then
		return
	end
	for attempt = 1, 3 do
		local read, saved = pcall(function()
			return DataStoreService:GetDataStore(STORE_NAME):GetAsync(keyFor(player))
		end)
		if read then
			-- A choice made while this was loading counts for more.
			if type(saved) == "boolean" and player:GetAttribute(OFF) == nil then
				player:SetAttribute(OFF, saved)
			end
			return
		end
		warn(`[SentScares] Load attempt {attempt}: {saved}`)
		task.wait(attempt * 2)
	end
end

local function save(player: Player)
	local isOff = player:GetAttribute(OFF)
	if RunService:IsStudio() or type(isOff) ~= "boolean" then
		return
	end
	local saved, message = pcall(function()
		DataStoreService:GetDataStore(STORE_NAME):SetAsync(keyFor(player), isOff, { player.UserId })
	end)
	if not saved then
		warn(`[SentScares] Save: {message}`)
	end
end

local function setOff(player: Player, isOff: boolean)
	player:SetAttribute(OFF, isOff)
	if saving[player] then
		return
	end
	saving[player] = true
	task.delay(SETTLE_SECONDS, function()
		if saving[player] then
			saving[player] = nil
			save(player)
		end
	end)
end

function SentScareService.Init()
	event = Instance.new("RemoteEvent")
	event.Name = "SentScareEvent"
	event.Parent = ReplicatedStorage
	event.OnServerEvent:Connect(function(player: Player, action: unknown, value: unknown)
		if action == "Off" and type(value) == "boolean" then
			setOff(player, value)
		elseif action == "Done" then
			if watching[player] then
				watching[player] = nil
				checkOver()
			end
		else
			onRequest(player, action, value)
		end
	end)
	PurchaseService.onArrived(PRODUCT, function(player)
		if mayAsk(player) then
			send(player)
		elseif HotelService.isInside(player) then
			InteractionService.say(player, "Your jumpscare is saved. Send it from the menu")
		end
	end)
	HotelService.onReset(function()
		run += 1
		isOnItsWay = false
		readyAt = 0
		table.clear(watching)
		event:FireAllClients(nil)
		show()
	end)
	-- To look at it alone, without paying.
	ScareService.addShortcut("SentScare", "Jumpscare everyone: see it yourself", function(player)
		if isCalm() then
			start(player.DisplayName, { player })
		end
	end)
end

function SentScareService.Start()
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(function(player)
		if watching[player] then
			watching[player] = nil
			checkOver()
		end
		if saving[player] then
			saving[player] = nil
			save(player)
		end
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	while true do
		show()
		task.wait(1)
	end
end

return SentScareService
