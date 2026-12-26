--!strict
-- Puts a team that has started its run into the hotel, and takes it out again.
-- Everyone arrives inside the closed lift. The doors open once the whole team
-- is there.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig"))
local SessionService = require(script.Parent:WaitForChild("SessionService"))

type Team = SessionService.Team

local COLLISION_GROUP = "Guards"
local STANCES = { Stand = true, Sprint = true, Crouch = true }
local STANCES_PER_SECOND = 12

local HotelService = {}

local lift: Instance
local doors: { { part: BasePart, closed: CFrame, side: number } } = {}
local doorsOpen = false
-- Which team the doors are waiting for, so an old wait knows to stop.
local arrival = 0
-- Players in the hotel, or on their way into it.
local inside: { [Player]: boolean } = {}
local stanceCounts: { [Player]: { second: number, count: number } } = {}

local function isOnRun(player: Player): boolean
	local team = SessionService.getTeam(player)
	return team ~= nil and team.phase == "InRun"
end

local resetListeners: { () -> () } = {}

-- Calls the listener when the last player has left, to put things back.
function HotelService.onReset(listener: () -> ())
	table.insert(resetListeners, listener)
end

function HotelService.isInside(player: Player): boolean
	return inside[player] == true
end

local function setDoors(open: boolean, seconds: number)
	doorsOpen = open
	for _, door in doors do
		local goal = door.closed + Vector3.new(if open then door.side * Config.Arrival.DoorTravel else 0, 0, 0)
		if seconds == 0 then
			door.part.CFrame = goal
		else
			local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			TweenService:Create(door.part, info, { CFrame = goal }):Play()
		end
	end
end

-- Every guard has the same height and build, so doorways, hiding places and
-- eye level are the same for everyone.
local function standardise(humanoid: Humanoid)
	for name, value in {
		BodyHeightScale = 1,
		BodyWidthScale = 1,
		BodyDepthScale = 1,
		HeadScale = 1,
		BodyProportionScale = 0,
		BodyTypeScale = 0,
	} do
		local scale = humanoid:FindFirstChild(name)
		if scale and scale:IsA("NumberValue") then
			scale.Value = value
		end
	end
end

local function prepare(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.WalkSpeed = Config.Movement.WalkSpeed
	humanoid.UseJumpPower = false
	humanoid.JumpHeight = 0
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	standardise(humanoid)

	-- Teammates walk through each other, so nobody can block a corridor.
	local function join(part: Instance)
		if part:IsA("BasePart") then
			part.CollisionGroup = COLLISION_GROUP
		end
	end
	character.DescendantAdded:Connect(join)
	for _, part in character:GetDescendants() do
		join(part)
	end
	character:SetAttribute("Stance", "Stand")
end

-- Yields.
local function spawnPlayer(player: Player)
	while player.Parent == Players and player.Presence ~= Enum.PlayerPresence.Connected do
		task.wait(0.2)
	end
	if player.Parent ~= Players or not isOnRun(player) then
		return
	end

	local loaded, message = pcall(function()
		player:LoadCharacterAsync()
	end)
	local character = player.Character
	if not loaded or not character then
		warn(`[Hotel] {player.Name} could not be placed: {message}`)
		return
	end
	if not isOnRun(player) then
		character:Destroy()
		return
	end
	prepare(character)

	local team = SessionService.getTeam(player) :: Team
	local index = table.find(SessionService.getPlayers(team), player) or 1
	local spot = (lift :: any).Spots[`Spot{index}`] :: BasePart
	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	character:PivotTo(spot.CFrame * CFrame.new(0, humanoid.HipHeight + root.Size.Y / 2 + 0.1, 0))

	humanoid.Died:Once(function()
		task.wait(Config.Arrival.RespawnSeconds)
		if player.Character == character and isOnRun(player) then
			spawnPlayer(player)
		end
	end)
	-- The player's screen stays dark until it sees this.
	character:SetAttribute("Placed", true)
end

local function openWhenReady(team: Team)
	arrival += 1
	local this = arrival
	local deadline = os.clock() + Config.Arrival.MaxWaitSeconds
	local function everyoneIsHere(): boolean
		for _, player in SessionService.getPlayers(team) do
			local character = player.Character
			if not character or not character:GetAttribute("Placed") then
				return false
			end
		end
		return true
	end
	while arrival == this and os.clock() < deadline and not everyoneIsHere() do
		task.wait(0.2)
	end
	task.wait(Config.Arrival.PauseSeconds)
	if arrival == this and team.phase == "InRun" and not doorsOpen then
		setDoors(true, Config.Arrival.DoorSeconds)
	end
end

local isUsed = false

local function remove(player: Player)
	inside[player] = nil
	if player.Character then
		player.Character:Destroy()
		player.Character = nil
	end
end

local function onTeamChanged(team: Team)
	if team.phase == "InRun" then
		local isFirst = next(inside) == nil
		for _, player in SessionService.getPlayers(team) do
			if not inside[player] then
				inside[player] = true
				isUsed = true
				task.spawn(spawnPlayer, player)
			end
		end
		if isFirst and #team.members > 0 then
			setDoors(false, 0)
			task.spawn(openWhenReady, team)
		end
	end

	for player in inside do
		-- While a team is leaving, its members stay until they are moved.
		local own = SessionService.getTeam(player)
		if not own or own.phase == "Lobby" then
			remove(player)
		end
	end
	if next(inside) == nil then
		arrival += 1
		setDoors(false, 0)
		if isUsed then
			isUsed = false
			for _, listener in resetListeners do
				listener()
			end
		end
	end
end

local function onStance(player: Player, stance: unknown)
	local current = stanceCounts[player]
	local second = math.floor(os.clock())
	if not current or current.second ~= second then
		current = { second = second, count = 0 }
		stanceCounts[player] = current
	end
	current.count += 1
	local character = player.Character
	if type(stance) == "string" and STANCES[stance] and character and current.count <= STANCES_PER_SECOND then
		character:SetAttribute("Stance", stance)
	end
end

function HotelService.Init()
	PhysicsService:RegisterCollisionGroup(COLLISION_GROUP)
	PhysicsService:CollisionGroupSetCollidable(COLLISION_GROUP, COLLISION_GROUP, false)

	local stanceEvent = Instance.new("RemoteEvent")
	stanceEvent.Name = "StanceEvent"
	stanceEvent.Parent = ReplicatedStorage
	stanceEvent.OnServerEvent:Connect(onStance)

	lift = Workspace:WaitForChild("Hotel"):WaitForChild("Lift")
	for name, side in { DoorLeft = -1, DoorRight = 1 } do
		local part = lift:WaitForChild(name) :: BasePart
		table.insert(doors, { part = part, closed = part.CFrame, side = side })
	end
	local bulb = lift:WaitForChild("Bulb") :: BasePart
	bulb.Material = Enum.Material.Neon
	bulb.Color = Color3.fromRGB(255, 214, 150);
	(bulb:WaitForChild("Light") :: PointLight).Enabled = true

	SessionService.onChanged(onTeamChanged)
	Players.PlayerRemoving:Connect(function(player)
		inside[player] = nil
		stanceCounts[player] = nil
	end)
end

return HotelService
