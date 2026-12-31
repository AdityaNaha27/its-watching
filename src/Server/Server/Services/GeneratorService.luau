--!strict
-- The generator on floor 13 and the rack that feeds it. Every battery that is
-- plugged in makes it louder, brings back the lights of one part of the floor
-- and makes the Woman in White a little faster and more alert. The fourth gives
-- the lift power. GeneratorController makes the noise, from the attribute
-- Fitted on the rack. Settings are under Generator in ScareConfig.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Generator
local FloorThirteenService = require(script.Parent:WaitForChild("FloorThirteenService"))
local HiddenApplianceService = require(script.Parent:WaitForChild("HiddenApplianceService"))
local HotelService = require(script.Parent:WaitForChild("HotelService"))
local InteractionService = require(script.Parent:WaitForChild("InteractionService"))
local JournalService = require(script.Parent:WaitForChild("JournalService"))
local ScareService = require(script.Parent:WaitForChild("ScareService"))
local WallPhoneService = require(script.Parent:WaitForChild("WallPhoneService"))
local WomanService = require(script.Parent:WaitForChild("WomanService"))

type Lamp = { part: BasePart, stage: number, color: Color3, material: Enum.Material, isFailing: boolean }

local GeneratorService = {}

local FAILING = "FailingLight"
local LAMP_ON = Color3.fromRGB(255, 176, 72)
local LAMP_OFF = Color3.fromRGB(44, 30, 18)

local random = Random.new()
local rack: Model
local touch: BasePart
local lamps: { Lamp } = {}
local fitted = 0
local isFound = false
-- Goes up whenever it is put back, so lights still coming on know to stop.
local run = 0

local function updateJob()
	local left = Config.Batteries - fitted
	if left == 0 then
		JournalService.setJob("The lift has power. Run back to it. She is after all of you now.")
	elseif isFound then
		JournalService.setJob(`Batteries are hidden in old things all over this floor. Listen for crackling. Carry them to the generator, one at a time. {fitted} of {Config.Batteries} are in. If the humming stops, hide.`)
	else
		JournalService.setJob("The lift has no power. Follow the glow to the generator. If the humming stops, hide.")
	end
end

-- The lights -----------------------------------------------------------------

local function setLamp(lamp: Lamp, level: number)
	local light = lamp.part:FindFirstChild("PowerLight")
	if not light then
		local new = Instance.new("PointLight")
		new.Name = "PowerLight"
		new.Color = Config.LightColor
		new.Range = Config.LightRange
		new.Shadows = false
		new.Parent = lamp.part
		light = new
	end
	(light :: PointLight).Brightness = Config.LightBrightness * level
	lamp.part.Color = lamp.color:Lerp(Config.LightColor, level)
	lamp.part.Material = if level > 0.2 then Enum.Material.Neon else lamp.material
end

local function turnOff(lamp: Lamp)
	CollectionService:RemoveTag(lamp.part, FAILING)
	local light = lamp.part:FindFirstChild("PowerLight")
	if light then
		light:Destroy()
	end
	lamp.part.Color = lamp.color
	lamp.part.Material = lamp.material
end

local function turnOn(this: number, lamp: Lamp)
	task.wait(Config.LightsAfter + random:NextNumber(0, Config.LightsWithin))
	for _, moment in Config.ComesOn do
		if run ~= this then
			return
		end
		setLamp(lamp, moment[1])
		task.wait(moment[2])
	end
	if run ~= this then
		return
	end
	setLamp(lamp, 1)
	if lamp.isFailing then
		CollectionService:AddTag(lamp.part, FAILING)
	end
end

-- Finding it -----------------------------------------------------------------

-- After the call its outline shows through the walls, until somebody has found
-- it. GeneratorController draws that.
local function setGlow(isOn: boolean)
	rack:SetAttribute("Glows", if isOn then true else nil)
end

local function discover(player: Player)
	if isFound then
		return
	end
	isFound = true
	setGlow(false)
	updateJob()
	HiddenApplianceService.setHelping(true)
	local left = Config.Batteries - fitted
	InteractionService.announce(
		if fitted > 0 then `{player.DisplayName} found the generator. It has {fitted} battery already and needs {left} more, hidden in old appliances`
			else `{player.DisplayName} found the generator. It needs {left} batteries, hidden in old appliances`
	)
end

-- Close by, with nothing in between.
local function canSeeIt(character: Model): boolean
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then
		return false
	end
	local away = touch.Position - head.Position
	if away.Magnitude > Config.FoundWithin then
		return false
	end
	local ignored: { Instance } = { rack }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignored, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = ignored
	params.RespectCanCollide = true
	return Workspace:Raycast(head.Position, away, params) == nil
end

-- The rack -------------------------------------------------------------------

local function drawRack()
	for index = 1, Config.Batteries do
		local isIn = index <= fitted;
		(rack:FindFirstChild(`Battery{index}`) :: BasePart).Transparency = if isIn then 0 else 1
		local lamp = rack:FindFirstChild(`Lamp{index}`) :: BasePart
		lamp.Color = if isIn then LAMP_ON else LAMP_OFF
		lamp.Material = if isIn then Enum.Material.Neon else Enum.Material.Glass
	end
	rack:SetAttribute("Fitted", fitted)
end

-- Someone alone finds one in the rack already. She does not hear that.
local function giveHeadStart()
	local already = (Config.HeadStart :: { [number]: number })[WomanService.getTeamSize()] or 0
	if fitted >= already then
		return
	end
	fitted = already
	drawRack()
	WomanService.setAlert(fitted)
	for _, lamp in lamps do
		if lamp.stage <= fitted then
			task.spawn(turnOn, run, lamp)
		end
	end
end

local function showTheWay()
	if isFound then
		return
	end
	local this = run
	giveHeadStart()
	setGlow(true)
	while run == this and not isFound do
		for _, player in Players:GetPlayers() do
			if player.Character and HotelService.isInside(player) and canSeeIt(player.Character) then
				discover(player)
				break
			end
		end
		task.wait(0.25)
	end
end

local function fit(by: string?)
	if fitted >= Config.Batteries then
		return
	end
	local this = run
	isFound = true
	setGlow(false)
	fitted += 1
	drawRack()
	updateJob()
	InteractionService.playSound("FuseFit", touch)
	WomanService.setAlert(fitted)
	local isLast = fitted == Config.Batteries
	HiddenApplianceService.setHelping(not isLast)
	if by then
		InteractionService.announce(
			if isLast then `{by} plugged in the last battery. She's coming for everyone. Run to the lift` else `{by} plugged in a battery ({fitted}/{Config.Batteries}). She heard that`
		)
	end
	for _, lamp in lamps do
		if lamp.stage == fitted then
			task.spawn(turnOn, this, lamp)
		end
	end
	task.delay(Config.TurnsAfter, function()
		if run == this then
			WomanService.makeNoise(touch.Position, Config.Noise)
		end
	end)
	if isLast then
		task.delay(Config.LiftAfter, function()
			if run == this then
				FloorThirteenService.setPowered(true)
			end
		end)
	end
end

local function use(player: Player)
	if fitted >= Config.Batteries then
		InteractionService.say(player, "All four are in. It should hold")
	elseif HiddenApplianceService.use(player) then
		fit(player.DisplayName)
	elseif not isFound then
		discover(player)
	else
		InteractionService.say(player, `It needs {Config.Batteries - fitted} more. They are hidden in old things`)
	end
end

local function clear()
	run += 1
	fitted = 0
	drawRack()
	for _, lamp in lamps do
		turnOff(lamp)
	end
	WomanService.setAlert(0)
	HiddenApplianceService.setHelping(false)
end

-- The team tries floor 13 again. They still know where it is.
function GeneratorService.startOver()
	clear()
	giveHeadStart()
	HiddenApplianceService.setHelping(isFound)
	FloorThirteenService.setPowered(false)
	updateJob()
end

-- For the automatic tests.
function GeneratorService.getFitted(): number
	return fitted
end

function GeneratorService.showTheWay()
	showTheWay()
end

function GeneratorService.fit()
	fit(nil)
end

function GeneratorService.Init()
	rack = (Workspace:WaitForChild("Hotel") :: any).Floor13.BatteryRack
	touch = rack:FindFirstChild("Touch") :: BasePart
	for _, part in CollectionService:GetTagged("PowerLight") do
		if part:IsA("BasePart") and part:IsDescendantOf(Workspace) then
			table.insert(lamps, {
				part = part,
				stage = part:GetAttribute("Stage") :: number,
				color = part.Color,
				material = part.Material,
				isFailing = part:GetAttribute("Failing") == true,
			})
		end
	end
	InteractionService.register("Generator", use)
	HiddenApplianceService.onTaken(function()
		if not isFound then
			JournalService.setJob("Take the battery to the generator. It is somewhere on this floor. If the humming stops, hide.")
		end
	end)
	WallPhoneService.onFinished(showTheWay)
	HotelService.onReset(function()
		isFound = false
		setGlow(false)
		clear()
	end)
	ScareService.addShortcut("PlugIn", "Floor 13: plug in a battery", function()
		fit("Somebody")
	end)
	ScareService.addShortcut("Glow", "Floor 13: show the way to the generator", function()
		task.spawn(showTheWay)
	end)
	-- Straight to floor 13, without the lift ride.
	ScareService.addShortcut("GoToFloor13", "Go to floor 13", function(player)
		WallPhoneService.openGate()
		giveHeadStart()
		if player.Character then
			player.Character:PivotTo(CFrame.lookAt(Vector3.new(0, 183, 1016), Vector3.new(0, 183, 1040)))
		end
	end)
	ScareService.addShortcut("GoToGenerator", "Floor 13: go to the generator", function(player)
		if player.Character then
			player.Character:PivotTo(CFrame.lookAt(Vector3.new(-62, 183, 1114), Vector3.new(-66, 183, 1133)))
		end
	end)
end

GeneratorService.Start = clear

return GeneratorService
