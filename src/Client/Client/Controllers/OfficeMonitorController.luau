--!strict
-- The six screens in the office. Two of them show the real floor 7, with
-- whoever is walking there. Camera B has no picture until its fuse is fitted.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local HotelConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig"))
local LiveFeed = require(Client:WaitForChild("LiveFeed"))
local SecurityFeed = require(Client:WaitForChild("SecurityFeed"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local Config = HotelConfig.Monitors
local DoorConfig = HotelConfig.Door

type Screen = {
	feed: SecurityFeed.Feed,
	live: LiveFeed.LiveFeed?,
	eye: Model?,
	-- The camera has a picture right now.
	hasSignal: boolean,
	nextStatic: number,
	staticUntil: number,
	-- Something else is using the glass.
	isCovered: boolean,
}

local OfficeMonitorController = {}

local random = Random.new()

local function lookDown(x: number, turnDegrees: number): CFrame
	return CFrame.new(x, 7.1, -0.6) * CFrame.Angles(0, math.rad(turnDegrees), 0) * CFrame.Angles(math.rad(-14), 0, 0)
end

-- Floors nobody can reach yet are still models. Keyed by monitor number.
local SCENES: { [number]: SecurityFeed.Scene } = {
	[1] = { label = "FL 02", segments = 7, lights = { 2, 5 }, ending = "Lift", camera = lookDown(-2, -7) },
	[4] = { label = "FL 09", segments = 7, lights = { 1, 6 }, ending = "Lift", camera = lookDown(2, 8) },
	[5] = { label = "FL 11", segments = 7, lights = { 3, 6 }, ending = "Door", camera = lookDown(0, 0), extra = "Chair" },
	[6] = { label = "FL 12", segments = 7, lights = { 2 }, ending = "Window", camera = lookDown(-2, -8) },
}
local LIVE: { [number]: { camera: string, label: string } } = {
	[2] = { camera = "CameraA", label = "FL 07  A" },
	[3] = { camera = "CameraB", label = "FL 07  B" },
}

local screens: { Screen } = {}

local function pick(range: NumberRange): number
	return random:NextNumber(range.Min, range.Max)
end

local function create(office: Instance, floor: Model)
	local parent = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")
	local monitors = office:WaitForChild("Monitors")
	for index = 1, 6 do
		local part = monitors:WaitForChild(`Monitor{index}`) :: BasePart
		local feed = SecurityFeed.new(part, parent, "OfficeFeed")
		feed.gui.Enabled = false
		local screen: Screen = {
			feed = feed,
			live = nil,
			eye = nil,
			hasSignal = true,
			nextStatic = os.clock() + pick(Config.StaticEvery),
			staticUntil = 0,
			isCovered = false,
		}
		local source = LIVE[index]
		if source then
			local eye = floor:WaitForChild("Cameras"):WaitForChild(source.camera) :: Model
			feed.setLabel(source.label)
			screen.eye = eye
			screen.live = LiveFeed.new(feed, floor, eye)
		else
			feed.showScene(SCENES[index])
		end
		table.insert(screens, screen)
	end
end

local function rebuild()
	for _, screen in screens do
		if screen.live then
			screen.live.rebuild()
		end
	end
end

local function step(screen: Screen)
	local now = os.clock()
	if screen.eye then
		-- Camera A never loses its picture, so only B carries the attribute.
		local hasSignal = screen.eye:GetAttribute("CameraLive") ~= false
		if hasSignal and not screen.hasSignal then
			screen.staticUntil = now + 0.8
		end
		screen.hasSignal = hasSignal
	end
	if now > screen.nextStatic then
		screen.nextStatic = now + pick(Config.StaticEvery)
		screen.staticUntil = now + pick(Config.StaticSeconds)
	end
	screen.feed.view.Visible = screen.hasSignal
	screen.feed.setNotice(if screen.hasSignal then "" else "NO SIGNAL")
	screen.feed.setStatic(if not screen.hasSignal then 0.25 elseif now < screen.staticUntil then 0.8 else 0)
	if screen.live and screen.hasSignal then
		screen.live.step()
	end
end

-- A camera on floor 7 that has a picture right now, for things that should
-- not be on it. Nil while this player is too far away to see the screens.
function OfficeMonitorController.getLive(cameraName: string): LiveFeed.LiveFeed?
	for _, screen in screens do
		if screen.eye and screen.eye.Name == cameraName and screen.hasSignal and screen.feed.gui.Enabled then
			return screen.live
		end
	end
	return nil
end

function OfficeMonitorController.getMonitor(cameraName: string): BasePart?
	for _, screen in screens do
		if screen.eye and screen.eye.Name == cameraName then
			return screen.feed.gui.Adornee :: BasePart
		end
	end
	return nil
end

-- A burst of static, which hides a change in the picture.
function OfficeMonitorController.disturb(cameraName: string, seconds: number)
	for _, screen in screens do
		if screen.eye and screen.eye.Name == cameraName then
			screen.staticUntil = os.clock() + seconds
		end
	end
end

-- Takes one of the modelled floors off its screen, or puts it back.
function OfficeMonitorController.setCovered(index: number, isCovered: boolean)
	local screen = screens[index]
	if screen then
		screen.isCovered = isCovered
		screen.feed.gui.Enabled = not isCovered
	end
end

local function run()
	while not HotelController.isInside() do
		task.wait(0.5)
	end
	local hotel = Workspace:WaitForChild("Hotel")
	local office = hotel:WaitForChild("Office")
	local floor = hotel:WaitForChild("Floor7") :: Model
	create(office, floor)

	local isOn = false
	-- What the pictures were last copied from.
	local copied = ""
	local cameraB = floor:WaitForChild("Cameras"):WaitForChild("CameraB")
	local door = floor:WaitForChild("Doors"):WaitForChild("Room704")
	local middle = (office:WaitForChild("Monitors"):WaitForChild("Monitor2") :: BasePart).Position
	local grainAt = 0
	while true do
		local camera = Workspace.CurrentCamera
		local shouldShow = HotelController.isInside()
			and (camera.CFrame.Position - middle).Magnitude < Config.VisibleDistance
			-- Not for people one floor above.
			and math.abs(camera.CFrame.Position.Y - middle.Y) < 10
		if shouldShow ~= isOn then
			isOn = shouldShow
			for _, screen in screens do
				screen.feed.gui.Enabled = isOn and not screen.isCovered
				if screen.live and not isOn then
					screen.live.clear()
				end
			end
		end
		if isOn then
			local now = `{cameraB:GetAttribute("CameraLive")} {door:GetAttribute("Prompt")}`
			if copied ~= now then
				-- Lamps and doors change a moment after this. Let them settle.
				task.wait(if copied == "" then 0 else DoorConfig.Seconds + 0.1)
				copied = now
				rebuild()
			end
			for _, screen in screens do
				step(screen)
			end
			if os.clock() - grainAt > 1 / Config.GrainPerSecond then
				grainAt = os.clock()
				for _, screen in screens do
					screen.feed.stepGrain()
				end
			end
		end
		task.wait(if isOn then 1 / Config.FramesPerSecond else 0.3)
	end
end

function OfficeMonitorController.Start()
	-- The hotel arrives a little at a time, so this waits on its own.
	task.spawn(run)
end

return OfficeMonitorController
