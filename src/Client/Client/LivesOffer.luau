--!strict
-- The button that buys three more lives, for someone who has none left. It hides
-- itself when that is not possible. PurchaseService and LivesService decide, and
-- Roblox's own window asks if they are sure before anything is paid.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interface = require(script.Parent:WaitForChild("Interface"))
local ShopConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopConfig"))

local LivesOffer = {}

-- So that two quick presses do not ask twice.
local WAIT_SECONDS = 1.5

local player = Players.LocalPlayer
local price: number = ShopConfig.Lives.Price
local hasAsked = false
local lastPress = 0
local listeners: { () -> () } = {}

local function changed()
	for _, listener in listeners do
		listener()
	end
end

-- The real price, which can differ from one place to another.
local function findPrice()
	if hasAsked or ShopConfig.Lives.Id == 0 then
		return
	end
	hasAsked = true
	local worked, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(ShopConfig.Lives.Id, Enum.InfoType.Product)
	end)
	if worked and type(info) == "table" and type(info.PriceInRobux) == "number" then
		price = info.PriceInRobux
		changed()
	else
		hasAsked = false
	end
end

function LivesOffer.isOpen(): boolean
	return player:GetAttribute("MayBuyLives") ~= nil
end

function LivesOffer.press()
	if LivesOffer.isOpen() and os.clock() - lastPress > WAIT_SECONDS then
		lastPress = os.clock()
		local event = ReplicatedStorage:WaitForChild("LivesEvent") :: RemoteEvent
		event:FireServer("More")
	end
end

function LivesOffer.onChanged(listener: () -> ())
	table.insert(listeners, listener)
end

-- `getKey` is what to press on a controller, if the button cannot be chosen.
-- Without it, the button is next to the free way to go on, so it says what is
-- different about this one.
function LivesOffer.createButton(parent: Instance, getKey: (() -> string?)?): Interface.PaperButton
	local offer = Interface.createButton("MoreLives", UDim2.fromOffset(340, 80), 27, parent, LivesOffer.press)
	local function draw()
		local hasSaved = ((player:GetAttribute("SavedLives") :: number?) or 0) > 0
		local key = if getKey then getKey() else nil
		offer.setVisible(LivesOffer.isOpen())
		offer.setText((if hasSaved then "Use your 3 saved lives" else "3 more lives") .. if key then ` ({key})` else "")
		offer.setNote(if hasSaved then "Already paid for" elseif getKey then `{price} Robux` else `{price} Robux, batteries stay in`)
	end
	table.insert(listeners, draw)
	draw()
	return offer
end

function LivesOffer.start()
	for _, name in { "MayBuyLives", "SavedLives" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			changed()
			if LivesOffer.isOpen() then
				task.spawn(findPrice)
			end
		end)
	end
	Interface.onPreferredInputChanged(changed)
end

return LivesOffer
