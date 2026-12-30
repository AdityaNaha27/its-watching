--!strict
-- The way into a run. When the host starts the shift, every player steps into
-- their own eyes, is drawn down the corridor into the lift, turns to see the
-- lobby far behind, and the doors close on it. The move to the run's server
-- happens in the dark that follows. If the move fails, the doors open again.
--
-- The camera stays level and never shakes or spins, for players who get
-- motion sick.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Arrival = require(Shared:WaitForChild("HotelConfig")).Arrival
local LobbyConfig = require(Shared:WaitForChild("LobbyConfig"))
local SessionTypes = require(Shared:WaitForChild("SessionTypes"))
local Interface = require(script.Parent.Parent:WaitForChild("Interface"))
local LobbySounds = require(script.Parent.Parent:WaitForChild("LobbySounds"))
local Theme = require(script.Parent.Parent:WaitForChild("Theme"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local LobbyAmbienceController = require(script.Parent:WaitForChild("LobbyAmbienceController"))
local LobbyCameraController = require(script.Parent:WaitForChild("LobbyCameraController"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))
local LobbyInterfaceController = require(script.Parent:WaitForChild("LobbyInterfaceController"))

local Ride = LobbyConfig.LiftRide
local DOOR_TRAVEL = 2.07
local BULB_ON = Color3.fromRGB(255, 214, 150)
-- Where the corridor begins, and where the player ends up inside the lift.
local CORRIDOR_Z = -9
local INSIDE_Z = -60.4
-- They step back to here while turning, so both doors fit in view.
local TURNED_Z = -62.3

local LOOK_AHEAD = 20

local LiftRideController = {}

local localPlayer = Players.LocalPlayer
local lobby: Instance
local doors: { { part: BasePart, closed: CFrame, side: number } } = {}
local bulb: BasePart
local bulbLight: PointLight
local bulbOff: Color3
local screen: ScreenGui
local cover: Frame
-- A faint light carried down the corridor, so the walls show the speed.
local lantern: Part
local lanternLight: PointLight

-- Goes up each time a ride starts or ends, so an old one knows to stop.
local current = 0
local isRiding = false
local hiddenFigures: Instance? = nil
local motor: Sound? = nil
local lastPhase: SessionTypes.Phase? = nil

local function smooth(alpha: number): number
	return alpha * alpha * (3 - 2 * alpha)
end

local function setDoors(open: number)
	for _, door in doors do
		door.part.CFrame = door.closed + Vector3.new(door.side * DOOR_TRAVEL * open, 0, 0)
	end
end

local function setBulb(isOn: boolean)
	bulb.Material = if isOn then Enum.Material.Neon else Enum.Material.SmoothPlastic
	bulb.Color = if isOn then BULB_ON else bulbOff
	bulbLight.Enabled = isOn
end

-- Runs `step` with a value from 0 to 1. Returns false if the ride was stopped.
local function animate(ride: number, seconds: number, step: (number) -> ()): boolean
	local startedAt = os.clock()
	while current == ride do
		local alpha = math.min((os.clock() - startedAt) / seconds, 1)
		step(alpha)
		if alpha >= 1 then
			return true
		end
		RunService.PreRender:Wait()
	end
	return false
end

local function moveDoors(ride: number, open: boolean, seconds: number)
	local groan = LobbySounds.PlayRide("Doors", bulb)
	task.spawn(function()
		local finished = animate(ride, seconds, function(alpha)
			-- Old doors: they stick, then give way.
			local eased = alpha ^ 1.7
			setDoors(if open then eased else 1 - eased)
		end)
		LobbySounds.FadeOut(groan, 0.5)
		if finished then
			LobbySounds.PlayRide("Clunk", bulb)
		end
	end)
end

local function hideFigures()
	local avatars = lobby:FindFirstChild("Avatars")
	if avatars then
		hiddenFigures = avatars
		avatars.Parent = nil
	end
end

-- Eye level at this player's place in the lobby.
local function findEyes(snapshot: SessionTypes.Snapshot): Vector3
	for index, member in snapshot.members do
		local slot = lobby:FindFirstChild("Slots") and (lobby :: any).Slots:FindFirstChild(`Slot{index}`)
		if member.userId == localPlayer.UserId and slot then
			return Vector3.new(slot.Position.X, Ride.EyeHeight, slot.Position.Z)
		end
	end
	return Vector3.new(0, Ride.EyeHeight, 0)
end

local function cleanUp()
	LobbyCameraController.setTakeover(nil)
	LobbyAmbienceController.SetOverride(nil)
	setDoors(0)
	setBulb(false)
	lanternLight.Enabled = false
	if hiddenFigures then
		hiddenFigures.Parent = lobby
		hiddenFigures = nil
	end
	if motor then
		LobbySounds.FadeOut(motor, 1)
		motor = nil
	end
	LobbyInterfaceController.setHidden(false)
	isRiding = false
end

local function ride(snapshot: SessionTypes.Snapshot)
	current += 1
	local this = current
	isRiding = true
	LobbyInterfaceController.setHidden(true)

	local eyes = findEyes(snapshot)
	local corner = Vector3.new(0, Ride.EyeHeight, CORRIDOR_Z)
	local inside = Vector3.new(0, Ride.EyeHeight, INSIDE_Z)

	local progress, fieldOfView, turn = 0, Ride.FieldOfView, 0
	local position = eyes
	LobbyCameraController.setTakeover(function(lobbyView, lobbyFieldOfView)
		-- Always towards the middle of the corridor, so players who stand to one
		-- side face the way they are going.
		local ahead = CFrame.lookAt(position, Vector3.new(0, position.Y, position.Z - LOOK_AHEAD))
			* CFrame.Angles(0, turn, 0)
		if progress < 1 then
			return lobbyView:Lerp(ahead, progress), lobbyFieldOfView + (fieldOfView - lobbyFieldOfView) * progress
		end
		return ahead, fieldOfView
	end)

	-- Into their own eyes, as the light goes.
	local isDark = false
	local arrived = animate(this, Ride.StepIn, function(alpha)
		progress = math.min(smooth(alpha), 0.9999)
		if alpha >= Ride.LightFailsAt and not isDark then
			isDark = true
			LobbyAmbienceController.SetOverride(0)
			hideFigures()
			-- The music comes along, as far as the lift.
			LobbySounds.Hush(LobbyConfig.Travel.RideSeconds, 0.2)
		end
	end)
	if not arrived then
		return
	end
	progress = 1
	if not animate(this, Ride.Pause, function() end) then
		return
	end

	-- Drawn down the corridor. The bend from their place into it is rounded.
	local bend = corner + Vector3.new(0, 0, -10)
	local bendLength = (corner - eyes).Magnitude + (bend - corner).Magnitude
	local total = bendLength + (inside - bend).Magnitude
	lanternLight.Enabled = true
	-- Without a place, or the music would bury it. They ride along with it anyway.
	LobbySounds.PlayRide("Rush", SoundService)
	motor = LobbySounds.PlayRide("Motor", bulb)
	setBulb(true)
	task.delay(Ride.Rush - Ride.DoorsLead, function()
		if current == this then
			moveDoors(this, true, Ride.DoorsOpen)
		end
	end)
	arrived = animate(this, Ride.Rush, function(alpha)
		-- Slow, then too fast, then caught just inside.
		local eased = if alpha < 0.8 then 0.84 * (alpha / 0.8) ^ 2.1 else 1 - 0.16 * ((1 - alpha) / 0.2) ^ 2.1
		local travelled = eased * total
		if travelled < bendLength then
			local along = travelled / bendLength
			position = eyes:Lerp(corner, along):Lerp(corner:Lerp(bend, along), along)
		else
			position = bend:Lerp(inside, (travelled - bendLength) / (total - bendLength))
		end
		lantern.Position = position + Vector3.new(0, 0.5, -3)
		-- Fades in and out, so it is never a flash.
		lanternLight.Brightness = Ride.LanternBrightness * math.sin(math.pi * math.min(alpha * 1.1, 1))
		fieldOfView = Ride.FieldOfView
			+ (Ride.RushFieldOfView - Ride.FieldOfView) * math.sin(math.pi * math.clamp(alpha, 0, 1)) ^ 2
	end)
	if not arrived then
		return
	end

	lanternLight.Enabled = false

	-- Behind them, their own light comes back on. Then the doors close on it.
	LobbyAmbienceController.SetOverride(1)
	arrived = animate(this, Ride.Turn, function(alpha)
		turn = math.pi * smooth(alpha)
		position = inside:Lerp(Vector3.new(0, Ride.EyeHeight, TURNED_Z), smooth(alpha))
	end)
	if not arrived then
		return
	end
	moveDoors(this, false, Ride.DoorsClose)
	LobbySounds.LeaveMusic(Ride.MusicFades)
	if not animate(this, Ride.DoorsClose, function() end) then
		return
	end
	LobbySounds.PlayLastNote()
	if not animate(this, 0.15, function() end) then
		return
	end

	-- The bulb stutters once and dies.
	setBulb(false)
	task.wait(0.07)
	if current ~= this then
		return
	end
	setBulb(true)
	if not animate(this, Ride.BulbDies, function() end) then
		return
	end
	setBulb(false)
	cover.BackgroundTransparency = 0
	screen.Enabled = true
end

local function liftCover()
	local tween = TweenService:Create(cover, TweenInfo.new(1.2), { BackgroundTransparency = 1 })
	local this = current
	tween.Completed:Once(function()
		if current == this then
			screen.Enabled = false
		end
	end)
	tween:Play()
end

-- The move failed: the bulb comes back, the doors open, and they are returned.
local function turnBack()
	current += 1
	LobbySounds.BringMusicBack()
	local this = current
	if not screen.Enabled then
		-- Called back before the doors had closed: just go dark and return.
		cover.BackgroundTransparency = 0
		screen.Enabled = true
		cleanUp()
		liftCover()
		return
	end
	setBulb(true)
	screen.Enabled = false
	LobbySounds.PlayRide("Clunk", bulb)
	moveDoors(this, true, Ride.DoorsOpen)
	if not animate(this, Ride.DoorsOpen + 0.6, function() end) then
		return
	end
	cover.BackgroundTransparency = 0
	screen.Enabled = true
	cleanUp()
	liftCover()
end

local function onChanged(snapshot: SessionTypes.Snapshot)
	local previous = lastPhase
	lastPhase = snapshot.phase
	if snapshot.phase == previous then
		return
	end

	if snapshot.phase == "Leaving" then
		-- A team on its way back from a run is already in the dark.
		if previous == "Lobby" then
			ride(snapshot)
		end
	elseif snapshot.phase == "InRun" then
		if isRiding then
			-- Stays dark until the player is standing in the hotel's own lift.
			current += 1
			cover.BackgroundTransparency = 0
			screen.Enabled = true
			cleanUp()
		end
	elseif isRiding then
		turnBack()
	elseif screen.Enabled then
		liftCover()
	end
end

function LiftRideController.Start()
	lobby = Workspace:WaitForChild("Lobby")
	local corridor = lobby:WaitForChild("Corridor")
	for name, side in { ElevatorDoorLeft = -1, ElevatorDoorRight = 1 } do
		local part = corridor:WaitForChild(name) :: BasePart
		table.insert(doors, { part = part, closed = part.CFrame, side = side })
	end
	bulb = lobby:WaitForChild("Lift"):WaitForChild("Bulb") :: BasePart
	bulbLight = bulb:WaitForChild("Light") :: PointLight
	bulbOff = bulb.Color

	lantern = Instance.new("Part")
	lantern.Name = "Lantern"
	lantern.Anchored = true
	lantern.CanCollide = false
	lantern.CanQuery = false
	lantern.CanTouch = false
	lantern.CastShadow = false
	lantern.Transparency = 1
	lantern.Size = Vector3.one * 0.2
	lanternLight = Instance.new("PointLight")
	lanternLight.Color = Color3.fromRGB(196, 150, 122)
	lanternLight.Range = 15
	lanternLight.Enabled = false
	lanternLight.Parent = lantern
	lantern.Parent = Workspace

	-- Under the notices, over everything else.
	screen = Interface.createScreen("LiftScreen", 9)
	screen.ScreenInsets = Enum.ScreenInsets.None
	screen.Enabled = false
	cover = Instance.new("Frame")
	cover.Name = "Cover"
	cover.BackgroundColor3 = Theme.Black
	cover.BorderSizePixel = 0
	cover.Size = UDim2.fromScale(1, 1)
	cover.Parent = screen

	-- Roblox's own loading screen is replaced by the same darkness.
	local loading = screen:Clone()
	loading.Name = "LiftLoading"
	loading.Enabled = true
	if not RunService:IsStudio() then
		pcall(function()
			TeleportService:SetTeleportGui(loading)
		end)
	end

	HotelController.onEntered(function()
		if screen.Enabled then
			task.wait(Arrival.DarkSeconds)
			liftCover()
		end
	end)
	LobbyController.onChanged(onChanged)
end

return LiftRideController
