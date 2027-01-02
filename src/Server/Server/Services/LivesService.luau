--!strict
-- Three lives each on floor 13. Being caught by the Woman in White costs one.
-- Someone with none left has no body and watches the others. When nobody is
-- left, the host picks: floor 13 again, or the lobby. Lives belong to a user id,
-- so leaving and coming back does not refill them. LivesController shows it all.
-- Someone with none left can buy three more, a few times in one try.
-- Settings are under Lives in ScareConfig.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ScareConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig"))
local Config = ScareConfig.Lives
local Sale = (require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ShopConfig")) :: any).Lives
local FloorThirteenService = require(script.Parent:WaitForChild("FloorThirteenService"))
local GeneratorService = require(script.Parent:WaitForChild("GeneratorService"))
local HiddenApplianceService = require(script.Parent:WaitForChild("HiddenApplianceService"))
local HidingService = require(script.Parent:WaitForChild("HidingService"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))
local PurchaseService = require(script.Parent:WaitForChild("PurchaseService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))
local SessionService = require(script.Parent:WaitForChild("SessionService"))
local WallPhoneService = require(script.Parent:WaitForChild("WallPhoneService"))
local WomanService = require(script.Parent:WaitForChild("WomanService"))

local LivesService = {}

local WATCHES_PER_SECOND = 5
-- Anyone above this is on floor 13.
local FLOOR_ABOVE = 172

local event: RemoteEvent
local lives: { [number]: number } = {}
local hasBegun = false
local isNobodyLeft = false
-- While floor 13 is being put back for another try.
local isStartingAgain = false
-- Goes up whenever everything is put back.
local run = 0
local lastWatch: { [Player]: number } = {}
-- How often each has bought lives in this try, by user id.
local bought: { [number]: number } = {}
local isBuying: { [Player]: boolean } = {}

local function getTeam(): { Player }
	local team = {}
	for _, player in Players:GetPlayers() do
		if HotelService.isInside(player) then
			table.insert(team, player)
		end
	end
	return team
end

function LivesService.getLives(player: Player): number
	return lives[player.UserId] or Config.Count
end

function LivesService.isOut(player: Player): boolean
	return LivesService.getLives(player) <= 0
end

-- Only someone with nothing left, and not for ever.
local function mayBuy(player: Player): boolean
	return hasBegun
		and not isStartingAgain
		and HotelService.isInside(player)
		and LivesService.isOut(player)
		and (bought[player.UserId] or 0) < Sale.PerTry
		and PurchaseService.isForSale("Lives")
end

local function show(player: Player)
	player:SetAttribute("Lives", if hasBegun then LivesService.getLives(player) else nil)
	player:SetAttribute("Out", if LivesService.isOut(player) then true else nil)
	player:SetAttribute("MayBuyLives", if mayBuy(player) then Sale.PerTry - (bought[player.UserId] or 0) else nil)
end

-- What surrounds a teammate has to reach whoever watches them.
local function follow(player: Player, target: Player)
	local root = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		player.ReplicationFocus = root
	end
end

local function checkNobodyLeft()
	if isStartingAgain then
		return
	end
	local team = getTeam()
	local isOver = #team > 0
	for _, player in team do
		if not LivesService.isOut(player) then
			isOver = false
		end
	end
	if isOver ~= isNobodyLeft then
		isNobodyLeft = isOver
		event:SetAttribute("NobodyLeft", isOver)
		if isOver then
			WomanService.hide()
		end
	end
end

-- She is easier on one or two people, also when they are the last of a team.
local function countLiving()
	local living = 0
	for _, player in getTeam() do
		if not LivesService.isOut(player) then
			living += 1
		end
	end
	-- Nobody left: it stays as it was, until they try again.
	if living > 0 and not isStartingAgain then
		WomanService.setTeamSize(living)
	end
end

-- `wasCaught` is false for someone who reset their body.
local function lose(player: Player, wasCaught: boolean)
	if not HotelService.isInside(player) or LivesService.isOut(player) then
		return
	end
	hasBegun = true
	local left = LivesService.getLives(player) - 1
	lives[player.UserId] = left
	show(player)
	for _, other in getTeam() do
		if other ~= player then
			local what = if left <= 0 then `She has taken {player.DisplayName}` elseif wasCaught then `She caught {player.DisplayName}` else `{player.DisplayName} lost a life`
			InteractionService.say(other, what)
		end
	end
	if left > 0 then
		event:FireClient(player, "Lost", left)
		return
	end
	event:FireClient(player, "Out")
	HotelService.takeBody(player)
	countLiving()
	for _, other in getTeam() do
		if not LivesService.isOut(other) then
			follow(player, other)
			break
		end
	end
	checkNobodyLeft()
end

function LivesService.loseLife(player: Player)
	lose(player, true)
end

-- Gives someone all their lives back, and a body by the lift. Yields.
function LivesService.revive(player: Player)
	lives[player.UserId] = nil
	show(player)
	player.ReplicationFocus = nil
	checkNobodyLeft()
	if not player.Character then
		HotelService.bringBack(player)
		-- In front of the lift, where everybody wakes up.
		if player.Character then
			local place = (table.find(getTeam(), player) or 1) - 1
			local spot = ScareConfig.Woman.WakeAt + Vector3.new((place % 3 - 1) * 1.8, 0, place // 3 * 2)
			player.Character:PivotTo(CFrame.lookAt(spot, spot + Vector3.zAxis))
		end
	end
end

-- Puts lives that were paid for to use. Yields.
local function useBought(player: Player)
	if isBuying[player] or not mayBuy(player) then
		return
	end
	isBuying[player] = true
	if PurchaseService.take(player, "Lives") then
		-- Their screen goes black first.
		event:FireClient(player, "Again")
		task.wait(Config.FadeSeconds * 0.6)
		-- Everything may be different by now.
		if player.Parent and mayBuy(player) then
			bought[player.UserId] = (bought[player.UserId] or 0) + 1
			local wasNobodyLeft = isNobodyLeft
			LivesService.revive(player)
			countLiving()
			for _, other in getTeam() do
				if other ~= player then
					InteractionService.say(other, `{player.DisplayName} has come back`)
					if wasNobodyLeft and LivesService.isOut(other) then
						-- There is someone to watch again.
						event:FireClient(other, "Back")
						follow(other, player)
					end
				end
			end
		else
			PurchaseService.giveBack(player, "Lives")
		end
	end
	isBuying[player] = nil
end

-- Somebody has just paid. If it is no use to them now, it is kept.
local function onPaid(player: Player)
	if mayBuy(player) then
		useBought(player)
	elseif HotelService.isInside(player) then
		InteractionService.say(player, "Your 3 extra lives are saved for when you need them")
	end
end

local function startAgain()
	isStartingAgain = true
	table.clear(bought)
	for _, player in getTeam() do
		show(player)
	end
	event:FireAllClients("Again")
	WomanService.hide()
	WomanService.setTeamSize(#getTeam())
	HiddenApplianceService.startOver()
	HidingService.startOver()
	WallPhoneService.openGate()
	GeneratorService.startOver()
	local this = run
	-- Every screen is black by then.
	task.wait(Config.FadeSeconds + 0.2)
	if run ~= this then
		return
	end
	for _, player in getTeam() do
		task.spawn(LivesService.revive, player)
	end
	isStartingAgain = false
	task.wait(3)
	if run == this then
		InteractionService.announce("Floor 13 has you again. Find the generator")
	end
end

local function onRequest(player: Player, action: unknown, target: unknown)
	if not HotelService.isInside(player) or not LivesService.isOut(player) then
		return
	end
	if action == "Watch" then
		local now = os.clock()
		if now - (lastWatch[player] or 0) < 1 / WATCHES_PER_SECOND then
			return
		end
		lastWatch[player] = now
		if typeof(target) == "Instance" and target:IsA("Player") and HotelService.isInside(target) and not LivesService.isOut(target) then
			follow(player, target)
		end
	elseif action == "More" then
		if not mayBuy(player) then
			return
		elseif PurchaseService.getSaved(player, "Lives") > 0 then
			useBought(player)
		else
			PurchaseService.offer(player, "Lives")
		end
	elseif action == "Again" and isNobodyLeft and SessionService.isHost(player) then
		-- Once only.
		isNobodyLeft = false
		event:SetAttribute("NobodyLeft", false)
		startAgain()
	end
end

-- From here on, the journal says how many lives are left.
function LivesService.begin()
	hasBegun = true
	countLiving()
	for _, player in getTeam() do
		show(player)
	end
end

-- The living have got away, and whoever was out goes with them: everybody has a
-- body again, in the lift. Lives no longer count. Yields.
function LivesService.escape()
	local out = {}
	for _, player in getTeam() do
		if LivesService.isOut(player) then
			table.insert(out, player)
		end
	end
	table.clear(lives)
	table.clear(bought)
	hasBegun = false
	for _, player in getTeam() do
		show(player)
	end
	for _, player in out do
		event:FireClient(player, "Again")
	end
	if #out > 0 then
		-- Their screen is black by then.
		task.wait(Config.FadeSeconds * 0.6)
	end
	for _, player in out do
		player.ReplicationFocus = nil
		task.spawn(HotelService.bringBack, player)
	end
end

function LivesService.isNobodyLeft(): boolean
	return isNobodyLeft
end

function LivesService.Init()
	event = Instance.new("RemoteEvent")
	event.Name = "LivesEvent"
	event:SetAttribute("NobodyLeft", false)
	event.Parent = ReplicatedStorage
	event.OnServerEvent:Connect(onRequest)
	HotelService.setAppearCheck(function(player)
		return not LivesService.isOut(player)
	end)
	WomanService.onCaught(LivesService.loseLife)
	PurchaseService.onArrived("Lives", onPaid)
	-- Resetting is no way out of her arms, or out of a chase.
	HotelService.onDied(function(player, character)
		if hasBegun and character:GetPivot().Position.Y > FLOOR_ABOVE and not character:GetAttribute("Caught") then
			lose(player, false)
		end
	end)
	FloorThirteenService.onArrived(LivesService.begin)
	HotelService.onReset(function()
		run += 1
		table.clear(lives)
		table.clear(bought)
		hasBegun, isNobodyLeft, isStartingAgain = false, false, false
		event:SetAttribute("NobodyLeft", false)
		for _, player in Players:GetPlayers() do
			show(player)
			player.ReplicationFocus = nil
		end
	end)
	-- Someone came back, or the last one standing has left.
	SessionService.onChanged(function()
		task.defer(function()
			if hasBegun then
				for _, player in getTeam() do
					show(player)
				end
				checkNobodyLeft()
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastWatch[player] = nil
		isBuying[player] = nil
	end)
	-- Without being caught first.
	ScareService.addShortcut("LoseLife", "Floor 13: lose one life", LivesService.loseLife)
end

-- People come and go in many ways, so this is counted all the time.
function LivesService.Start()
	while true do
		countLiving()
		task.wait(1)
	end
end

return LivesService
