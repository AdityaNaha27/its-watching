--!strict
-- Everything bought with Robux goes through here. A purchase is first saved with
-- the player, together with its receipt, and only then used. So it is never lost
-- when a server closes, never counted twice, and can wait for a better moment.
-- Products are in ShopConfig. In Studio nothing is saved for real.

local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ShopConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopConfig")) :: any

local STORE_NAME = "Purchases"
local MAX_RECEIPTS = 300

type Record = { receipts: { [string]: number }, saved: { [string]: number } }
type Receipt = { PurchaseId: string, PlayerId: number, ProductId: number }

local PurchaseService = {}

local arrived: { [string]: (player: Player) -> () } = {}
local isTaking: { [Player]: boolean } = {}
-- Stands in for the data store in Studio.
local pretend: { [string]: Record } = {}

local function keyFor(userId: number): string
	return `User_{userId}`
end

local function read(value: any): Record
	local record: Record = { receipts = {}, saved = {} }
	if type(value) == "table" then
		for id, at in value.receipts or {} do
			record.receipts[id] = at
		end
		for name, count in value.saved or {} do
			record.saved[name] = count
		end
	end
	return record
end

-- The oldest go first. Roblox has long forgotten about those.
local function trim(record: Record)
	local ids = {}
	for id in record.receipts do
		table.insert(ids, id)
	end
	if #ids > MAX_RECEIPTS then
		table.sort(ids, function(a, b)
			return record.receipts[a] > record.receipts[b]
		end)
		for index = MAX_RECEIPTS + 1, #ids do
			record.receipts[ids[index]] = nil
		end
	end
end

-- Changes what is saved in one go. `change` may run more than once, and returns
-- false to leave everything as it was. Yields. Nil if saving does not work.
local function update(userId: number, change: (Record) -> boolean): Record?
	local key = keyFor(userId)
	if RunService:IsStudio() then
		local record = read(pretend[key])
		if change(record) then
			pretend[key] = record
		end
		return record
	end
	for attempt = 1, 3 do
		local result: Record? = nil
		local saved, message = pcall(function()
			DataStoreService:GetDataStore(STORE_NAME):UpdateAsync(key, function(value)
				local record = read(value)
				local hasChanged = change(record)
				result = record
				if not hasChanged then
					return nil
				end
				trim(record)
				return record, { userId }
			end)
		end)
		if saved then
			return result
		end
		warn(`[Purchases] Attempt {attempt}: {message}`)
		if attempt < 3 then
			task.wait(attempt)
		end
	end
	return nil
end

local function show(player: Player, record: Record)
	for name, count in record.saved do
		player:SetAttribute("Saved" .. name, if count > 0 then count else nil)
	end
end

local function getName(productId: number): string?
	for name, product in ShopConfig do
		if product.Id == productId and productId ~= 0 then
			return name
		end
	end
	return nil
end

-- True once it is safely saved, or was before.
local function receive(receipt: Receipt): boolean
	local name = getName(receipt.ProductId)
	if not name then
		return false
	end
	local isNew = false
	local record = update(receipt.PlayerId, function(record)
		isNew = record.receipts[receipt.PurchaseId] == nil
		if isNew then
			record.receipts[receipt.PurchaseId] = os.time()
			record.saved[name] = (record.saved[name] or 0) + 1
		end
		return isNew
	end)
	if not record then
		return false
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if player then
		show(player, record)
		if isNew and arrived[name] then
			task.spawn(arrived[name], player)
		end
	end
	return true
end

-- Calls the listener when somebody has just bought one of these.
function PurchaseService.onArrived(name: string, listener: (player: Player) -> ())
	arrived[name] = listener
end

function PurchaseService.isForSale(name: string): boolean
	return ShopConfig[name].Id ~= 0
end

function PurchaseService.getSaved(player: Player, name: string): number
	return (player:GetAttribute("Saved" .. name) :: number?) or 0
end

-- Opens Roblox's own window, which shows the price and asks if they are sure.
function PurchaseService.offer(player: Player, name: string)
	if PurchaseService.isForSale(name) then
		local opened, message = pcall(function()
			MarketplaceService:PromptProductPurchase(player, ShopConfig[name].Id)
		end)
		if not opened then
			warn(`[Purchases] Offer: {message}`)
		end
	end
end

-- Uses up one that was bought. Yields. False if there is none, or if saving does
-- not work, and then it is still theirs.
function PurchaseService.take(player: Player, name: string): boolean
	if isTaking[player] then
		return false
	end
	isTaking[player] = true
	local hasTaken = false
	local record = update(player.UserId, function(record)
		local count = record.saved[name] or 0
		hasTaken = count > 0
		if hasTaken then
			record.saved[name] = count - 1
		end
		return hasTaken
	end)
	isTaking[player] = nil
	if record then
		show(player, record)
	end
	return record ~= nil and hasTaken
end

-- It could not be used after all. Yields.
function PurchaseService.giveBack(player: Player, name: string)
	local record = update(player.UserId, function(record)
		record.saved[name] = (record.saved[name] or 0) + 1
		return true
	end)
	if record then
		show(player, record)
	end
end

-- For the automatic tests: as if Roblox had said that somebody paid.
function PurchaseService.pretendReceipt(player: Player, name: string, purchaseId: string): boolean
	assert(RunService:IsStudio(), "only in Studio")
	return receive({ PurchaseId = purchaseId, PlayerId = player.UserId, ProductId = ShopConfig[name].Id })
end

local function load(player: Player)
	local record = update(player.UserId, function()
		return false
	end)
	if record and player.Parent then
		show(player, record)
	end
end

function PurchaseService.Init()
	MarketplaceService.ProcessReceipt = function(receipt: any): Enum.ProductPurchaseDecision
		local worked, isSafe = pcall(receive, receipt)
		if not worked then
			warn(`[Purchases] Receipt: {isSafe}`)
		end
		return if worked and isSafe then Enum.ProductPurchaseDecision.PurchaseGranted else Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

function PurchaseService.Start()
	Players.PlayerAdded:Connect(load)
	Players.PlayerRemoving:Connect(function(player)
		isTaking[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
end

return PurchaseService
