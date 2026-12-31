--!strict
-- A tiny point of light over things worth stopping for, so they are not taken
-- for decoration: white for papers, red for what the team has to take. Each
-- player has their own. It shows only what can be used right now, and a faint
-- one leaks out of a shut hiding place that has a battery in it. Settings are under Beacon in
-- HotelConfig.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Beacon
local HotelController = require(script.Parent:WaitForChild("HotelController"))
local LobbyController = require(script.Parent:WaitForChild("LobbyController"))

local TAG = "Interactable"
local COLORS: { [string]: Color3 } = { Paper = Config.PaperColor, Item = Config.ItemColor, Appliance = Config.ItemColor, Cover = Config.ItemColor }
-- Soft circles inside each other, which together fade out smoothly.
local CIRCLES = 22

type Beacon = {
	object: Instance,
	part: Part,
	gui: BillboardGui,
	group: CanvasGroup,
	light: PointLight,
	reach: number,
	-- How much of the glow it gets.
	strength: number,
	-- 0 is out, 1 is lit.
	amount: number,
	-- So that no two breathe together.
	phase: number,
}

local BeaconController = {}

local localPlayer = Players.LocalPlayer
local random = Random.new()
local beacons: { [Instance]: Beacon } = {}
-- Papers this player has read on this shift.
local isRead: { [string]: boolean } = {}
local folder: Folder

local function addCircle(parent: Instance, size: number, transparency: number, color: Color3)
	local circle = Instance.new("Frame")
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = UDim2.fromScale(0.5, 0.5)
	circle.Size = UDim2.fromScale(size, size)
	circle.BackgroundColor3 = color
	circle.BackgroundTransparency = transparency
	circle.BorderSizePixel = 0
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = circle
	circle.Parent = parent
end

local function add(object: Instance)
	local kind = object:GetAttribute("Kind")
	local color = if type(kind) == "string" then COLORS[kind] else nil
	if not color or beacons[object] or not object:IsDescendantOf(Workspace) then
		return
	end
	local part = Instance.new("Part")
	part.Name = "Beacon"
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.05
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = if kind == "Cover" then Config.CoverLightRange else Config.LightRange
	light.Brightness = 0
	-- Or it would shine through a thin wall.
	light.Shadows = true
	light.Enabled = false
	light.Parent = part
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(Config.Size, Config.Size)
	gui.LightInfluence = 0
	gui.Brightness = 1.8
	gui.Enabled = false
	gui.Parent = part
	local group = Instance.new("CanvasGroup")
	group.BackgroundTransparency = 1
	group.Size = UDim2.fromScale(1, 1)
	group.GroupTransparency = 1
	group.Parent = gui
	for index = 1, CIRCLES do
		local inwards = (index - 1) / CIRCLES
		addCircle(group, (1 - inwards) ^ 2 * 0.85 + 0.13, 0.984 - 0.03 * (index / CIRCLES) ^ 2, color)
	end
	addCircle(group, 0.13, 0.35, color)
	addCircle(group, 0.09, 0, color:Lerp(Color3.new(1, 1, 1), 0.8))
	part.Parent = folder
	-- A battery that lies in the open, or is still shut in, is only shown to
	-- someone close by.
	local isInOpen = kind == "Appliance" and object.Parent ~= nil and object.Parent:FindFirstChild("Cover") == nil
	beacons[object] = {
		object = object,
		part = part,
		gui = gui,
		group = group,
		light = light,
		reach = if kind == "Cover" then Config.CoverDistance elseif isInOpen then Config.OpenBatteryDistance else Config.Distance,
		strength = if kind == "Cover" then Config.CoverGlow else 1,
		amount = 0,
		phase = random:NextNumber(0, math.pi * 2),
	}
end

local function remove(object: Instance)
	local beacon = beacons[object]
	if beacon then
		beacons[object] = nil
		beacon.part:Destroy()
	end
end

-- Just above the object. Nil while it has not arrived from the server yet.
local function getSpot(object: Instance): Vector3?
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, part in object:GetDescendants() do
		if part:IsA("BasePart") then
			local size = part.Size / 2
			local across = part.CFrame.RightVector:Abs() * size.X + part.CFrame.UpVector:Abs() * size.Y + part.CFrame.LookVector:Abs() * size.Z
			low = low:Min(part.Position - across)
			high = high:Max(part.Position + across)
		end
	end
	if low.X == math.huge then
		return nil
	end
	return Vector3.new((low.X + high.X) / 2, high.Y + Config.Height, (low.Z + high.Z) / 2)
end

local function update(deltaTime: number)
	local isShown = HotelController.isInside() and not localPlayer:GetAttribute("InScene")
	local eye = Workspace.CurrentCamera.CFrame.Position
	local isSteady = GuiService.ReducedMotionEnabled
	for object, beacon in beacons do
		local id = object:GetAttribute("Paper")
		local isWanted = isShown and not (type(id) == "string" and isRead[id])
		-- Most hiding places are empty.
		if isWanted and object:GetAttribute("Kind") == "Cover" then
			isWanted = object.Parent ~= nil and object.Parent:FindFirstChild("Appliance") ~= nil
		end
		if isWanted then
			-- Placed again each time it comes on, in case the object has moved.
			if beacon.amount == 0 then
				local spot = getSpot(object)
				if spot then
					beacon.part.Position = spot
				else
					isWanted = false
				end
			end
			isWanted = isWanted and (beacon.part.Position - eye).Magnitude < beacon.reach
		end
		local step = deltaTime / Config.FadeSeconds
		beacon.amount = math.clamp(beacon.amount + (if isWanted then step else -step), 0, 1)
		local isOn = beacon.amount > 0
		if beacon.gui.Enabled ~= isOn then
			beacon.gui.Enabled = isOn
			beacon.light.Enabled = isOn
		end
		if isOn then
			local wave = 0.5 + 0.5 * math.sin(os.clock() / Config.BreathSeconds * math.pi * 2 + beacon.phase)
			local glow = beacon.amount * beacon.strength * (if isSteady then 1 else Config.Dimmest + (1 - Config.Dimmest) * wave)
			beacon.group.GroupTransparency = 1 - glow
			beacon.light.Brightness = (if beacon.object:GetAttribute("Kind") == "Cover" then Config.CoverLightBrightness else Config.LightBrightness) * glow
		end
	end
end

function BeaconController.Start()
	folder = Instance.new("Folder")
	folder.Name = "Beacons"
	folder.Parent = Workspace
	for _, object in CollectionService:GetTagged(TAG) do
		add(object)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	RunService.PreRender:Connect(update);
	(ReplicatedStorage:WaitForChild("JournalEvent") :: RemoteEvent).OnClientEvent:Connect(function(action: string, id: any)
		if action == "Read" then
			isRead[id] = true
		end
	end)
	LobbyController.onChanged(function(snapshot)
		if snapshot.phase == "Lobby" then
			table.clear(isRead)
		end
	end)
end

-- For the automatic tests: what is lit for this player, by the object's name.
function BeaconController.getLit(): { [string]: Color3 }
	local lit = {}
	for object, beacon in beacons do
		if beacon.amount > 0.5 then
			lit[object:GetFullName()] = beacon.light.Color
		end
	end
	return lit
end

return BeaconController
