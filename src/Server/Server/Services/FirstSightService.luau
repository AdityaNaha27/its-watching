--!strict
-- The first time anyone sees the Woman in White, as the lift opens on floor 13.
-- She stands under the far light and takes one of them for her baby. That light
-- fails, a closer one goes dark, and she is under it, seeing that they are not.
-- Everyone's feet are held, but they may look where they like. Nobody can be
-- caught. FirstSightController does the tune, her words and the dust. Settings
-- are under FirstSight in ScareConfig.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ScareConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig"))
local Config = ScareConfig.FirstSight
local FlashlightService = require(script.Parent:WaitForChild("FlashlightService"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))
local WallPhoneService = require(script.Parent:WaitForChild("WallPhoneService"))
local WomanService = require(script.Parent:WaitForChild("WomanService"))

type Lamp = { part: BasePart, light: PointLight, brightness: number, color: Color3, boost: number, isFailing: boolean }

local FirstSightService = {}

-- Anyone above this is on floor 13.
local FLOOR_ABOVE = 172
local FAILING = "FailingLight"
local OUT = Color3.fromRGB(52, 48, 42)
-- She faces the lift.
local TO_LIFT = -Vector3.zAxis

local event: RemoteEvent
local near: Lamp, far: Lamp
-- Goes up when it has to stop, so whatever is waiting knows.
local current = 0
local isPlaying = false
local heldRoots: { BasePart } = {}

local function setLamp(lamp: Lamp, level: number)
	lamp.light.Brightness = lamp.brightness * level * (if isPlaying then lamp.boost else 1)
	lamp.part.Color = OUT:Lerp(lamp.color, level)
	lamp.part.Material = if level > 0.08 then Enum.Material.Neon else Enum.Material.SmoothPlastic
end

-- Failing by itself, a light would undo what happens here.
local function takeLamps()
	for _, lamp in { near, far } do
		if lamp.isFailing then
			CollectionService:RemoveTag(lamp.part, FAILING)
		end
		setLamp(lamp, 1)
	end
end

local function giveLampsBack()
	for _, lamp in { near, far } do
		setLamp(lamp, 1)
		if lamp.isFailing then
			CollectionService:AddTag(lamp.part, FAILING)
		end
	end
end

local function hold()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if HotelService.isInside(player) and root and root:IsA("BasePart") and root.Position.Y > FLOOR_ABOVE then
			root.Anchored = true
			table.insert(heldRoots, root)
		end
	end
end

local function letGo()
	for _, root in heldRoots do
		if root.Parent then
			root.Anchored = false
		end
	end
	table.clear(heldRoots)
end

local function finish()
	isPlaying = false
	WomanService.hide()
	giveLampsBack()
	letGo()
end

-- Waits, then says whether it is still going.
local function pause(this: number, seconds: number): boolean
	task.wait(seconds)
	return current == this
end

-- Each moment is how bright, and for how long.
local function flicker(this: number, lamp: Lamp, moments: { { number } }): boolean
	for _, moment in moments do
		setLamp(lamp, moment[1])
		if not pause(this, moment[2]) then
			return false
		end
	end
	return true
end

-- She takes them for her baby.
local function askThem(this: number): boolean
	WomanService.pose(far.part.Position - TO_LIFT * Config.BehindLight, TO_LIFT, "Meet")
	event:FireAllClients("Begin")
	if not pause(this, Config.SpeaksAfter) then
		return false
	end
	event:FireAllClients("Speak", 1)
	if not pause(this, Config.FirstLineSeconds) or not flicker(this, far, Config.FarDies) then
		return false
	end
	setLamp(far, 0)
	WomanService.hide()
	return pause(this, Config.NothingSeconds)
end

-- She sees that they are not.
local function seeThem(this: number): boolean
	if not flicker(this, near, Config.NearDies) then
		return false
	end
	setLamp(near, 0)
	if not pause(this, Config.DarkSeconds) then
		return false
	end
	WomanService.pose(near.part.Position - TO_LIFT * Config.BehindLight, TO_LIFT, "Tilt")
	setLamp(near, 1)
	event:FireAllClients("Breath")
	if not pause(this, Config.CloseSeconds) then
		return false
	end
	setLamp(near, 0)
	WomanService.hide()
	event:FireAllClients("Speak", 2)
	-- It stood open behind her until now.
	if not pause(this, Config.GateShutsAfter) then
		return false
	end
	WallPhoneService.shutGate()
	if not pause(this, Config.LastLineSeconds - Config.GateShutsAfter) then
		return false
	end
	event:FireAllClients("End")
	return flicker(this, near, Config.NearReturns)
end

-- Yields until it is over. Returns false if it was cut short.
function FirstSightService.play(): boolean
	current += 1
	local this = current
	finish()
	isPlaying = true
	hold()
	takeLamps()
	if askThem(this) and seeThem(this) then
		finish()
		return true
	end
	return false
end

function FirstSightService.isPlaying(): boolean
	return isPlaying
end

function FirstSightService.Init()
	event = Instance.new("RemoteEvent")
	event.Name = "FirstSightEvent"
	event.Parent = ReplicatedStorage

	-- The two lights that work in the first corridor.
	local lamps: { Lamp } = {}
	for _, part in (Workspace:WaitForChild("Hotel") :: any).Floor13.Lights:GetChildren() do
		local light = part:FindFirstChildOfClass("PointLight")
		if part:IsA("BasePart") and light and part.Position.Z < ScareConfig.Woman.MapFrom.Y then
			table.insert(lamps, {
				part = part,
				light = light,
				brightness = light.Brightness,
				boost = 1,
				color = part.Color,
				isFailing = part:HasTag(FAILING),
			})
		end
	end
	table.sort(lamps, function(a, b)
		return a.part.Position.Z < b.part.Position.Z
	end)
	near, far = lamps[1], lamps[#lamps]
	near.boost, far.boost = Config.NearBoost, Config.FarBoost

	HotelService.onReset(function()
		if isPlaying then
			current += 1
			finish()
			event:FireAllClients("Clear")
		end
	end)
	-- Puts everyone in front of the lift, and plays it.
	ScareService.addShortcut("FirstSight", "Woman in White: her first appearance", function()
		if isPlaying then
			return
		end
		for index, player in Players:GetPlayers() do
			local character = player.Character
			if character and HotelService.isInside(player) then
				local spot = ScareConfig.Woman.WakeAt + Vector3.new((index % 3 - 1) * 1.8, 0, 0)
				character:PivotTo(CFrame.lookAt(spot, spot + Vector3.zAxis))
			end
		end
		task.wait(0.6)
		WallPhoneService.openGate()
		FlashlightService.setDead(true)
		FirstSightService.play()
		FlashlightService.setDead(false)
	end)
end

return FirstSightService
