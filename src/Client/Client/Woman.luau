--!strict
-- The Woman in White's body, for this player only: makes a copy of the model,
-- and bends its joints to walk, stand, look about, duck and rock her arms. It
-- knows nothing about where she goes or why.
-- Every joint points the same way: X is across her, Y is up, and she faces -Z.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WomanPoses = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("WomanPoses"))

-- What she is doing at one moment.
export type Motion = {
	-- Steps taken so far, counting up as she walks, and how fully she walks,
	-- from 0 to 1.
	steps: number,
	walk: number,
	-- How far she rocks her empty arms, is bent under something low, from 0 to 1.
	rock: number,
	duck: number,
	-- How far she runs instead of walking, and holds out her arms, from 0 to 1.
	run: number,
	open: number,
	-- How far she reaches out to seize someone right in front of her, from 0 to 1.
	grab: number?,
	-- How far both hands hold on to something in front of her, like a door, and the
	-- same for something low, like a lid.
	grip: number?,
	gripLow: number?,
	-- How far she holds someone up in front of her face, from 0 to 1.
	lift: number?,
	-- Her face in rage, with her hair lifting away, from 0 to 1.
	scream: number,
	-- How far her head is turned, and tilted to one side, in degrees.
	turn: number,
	tilt: number,
	seconds: number,
}

export type Woman = {
	model: Model,
	setMotion: (motion: Motion) -> (),
	-- The picture for the scream has no closed mouth painted on it.
	setFace: (isScreaming: boolean) -> (),
	getHead: () -> CFrame,
	-- Where her feet are, and which way she faces.
	moveTo: (at: CFrame) -> (),
	destroy: () -> (),
}

local Woman = {}

-- Studs from the floor to the top of her head, as she usually stands.
Woman.Height = 8.05
-- How far one step carries her. A little further than her legs reach, so she
-- seems to glide.
Woman.StepLength = 5

Woman.RunLength = 6.4

local THIGH, KNEE = 24, 34
-- What running adds.
local RUN_THIGH, RUN_KNEE = 5, 12

type Pose = { [string]: CFrame }

local function read(name: string): Pose
	local pose = {}
	for joint, value in WomanPoses[name] do
		pose[joint] = CFrame.new(value[5] or 0, value[6] or 0, value[7] or 0, value[1], value[2], value[3], value[4])
	end
	return pose
end
local STAND, CRADLE, SCREAM = read("stand"), read("cradle"), read("scream")

-- Turns in degrees. Forward swings what hangs down toward where she faces, and
-- bends what stands up backward.
local function forward(degrees: number): CFrame
	return CFrame.Angles(math.rad(degrees), 0, 0)
end
local function sideways(degrees: number): CFrame
	return CFrame.Angles(0, 0, math.rad(degrees))
end
local function around(degrees: number): CFrame
	return CFrame.Angles(0, math.rad(degrees), 0)
end

-- Both arms held out in front, as if to a child. The model was built with its
-- arms straight out to the sides.
local OPEN: Pose = {}
for letter, side in { L = 1, R = -1 } do
	OPEN["Clavicle" .. letter] = around(-6 * side)
	OPEN["UpperArm" .. letter] = around(-52 * side) * sideways(13 * side) * CFrame.Angles(math.rad(-50), 0, 0)
	OPEN["LowerArm" .. letter] = around(-20 * side)
	OPEN["Hand" .. letter] = sideways(-16 * side)
	for _, finger in { "Index", "Middle", "Ring", "Pinky" } do
		OPEN[finger .. "1" .. letter] = sideways(-7 * side)
		OPEN[finger .. "2" .. letter] = sideways(17 * side)
		OPEN[finger .. "3" .. letter] = sideways(20 * side)
	end
end

-- One arm thrown forward, its hand at their face with the fingers spread. The
-- other one stays where it is.
local GRAB: Pose = {
	ClavicleR = around(16),
	UpperArmR = around(90) * sideways(-5) * CFrame.Angles(math.rad(-50), 0, 0),
	LowerArmR = around(-5),
	HandR = sideways(-34),
}
for place, finger in { "Index", "Middle", "Ring", "Pinky" } do
	GRAB[finger .. "1R"] = around((place - 2.5) * -13) * sideways(12)
	GRAB[finger .. "2R"] = sideways(20)
	GRAB[finger .. "3R"] = sideways(26)
end

-- Both hands on a door in front of her, fingers through the gaps, or low down on
-- the edge of a lid.
local function makeGrip(turned: number, raised: number, bent: number, wrist: number): Pose
	local pose: Pose = {}
	for letter, side in { L = 1, R = -1 } do
		pose["Clavicle" .. letter] = around(-14 * side)
		pose["UpperArm" .. letter] = around(turned * side) * sideways(raised * side) * CFrame.Angles(math.rad(-50), 0, 0)
		pose["LowerArm" .. letter] = around(bent * side)
		pose["Hand" .. letter] = sideways(wrist * side)
		for place, finger in { "Index", "Middle", "Ring", "Pinky" } do
			pose[finger .. "1" .. letter] = around((place - 2.5) * 9 * side)
			pose[finger .. "2" .. letter] = sideways(-14 * side)
			pose[finger .. "3" .. letter] = sideways(-38 * side)
		end
	end
	return pose
end
local GRIP = makeGrip(-80, 15, 5, 14)
local GRIP_LOW = makeGrip(-80, 5, 5, 0)
-- Somebody held up by the neck at the end of one arm, palm at their throat and
-- the thumb on the other side of it, while the other arm just hangs there
-- (Aditya, 1 January 2027). In degrees, for her right arm.
local LIFT: Pose = {}
for name, turned in
	{
		ClavicleR = { 0, 14, 0 },
		UpperArmR = { -51, 62, 43 },
		LowerArmR = { 9, 43, 52 },
		HandR = { 56, -27, 71 },
		Thumb1R = { -1, 18, -28 },
		Thumb2R = { -5, 2, -12 },
		Thumb3R = { 42, -80, 108 },
		Index1R = { 2, 10, -2 },
		Index2R = { 3, -1, -16 },
		Index3R = { 4, -2, -21 },
		Middle1R = { 0, 0, -2 },
		Middle2R = { 1, 0, -16 },
		Middle3R = { 1, 0, -22 },
		Ring1R = { -2, -10, -2 },
		Ring2R = { -2, 1, -16 },
		Ring3R = { -3, 1, -22 },
		Pinky1R = { -4, -20, -3 },
		Pinky2R = { -5, 2, -15 },
		Pinky3R = { -6, 2, -21 },
	}
do
	LIFT[name] = CFrame.Angles(math.rad(turned[1]), math.rad(turned[2]), math.rad(turned[3]))
end

-- How far a leg is forward at some point of the walk, from -1 to 1.
local function swing(steps: number, side: number): number
	return math.sin(steps * math.pi + (if side > 0 then 0 else math.pi))
end

function Woman.build(): Woman
	local template = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("WomanInWhite") :: Model
	local model = template:Clone()
	local bones: { [string]: Bone } = {}
	local rest: { [string]: CFrame } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Bone") then
			bones[item.Name] = item
			rest[item.Name] = item.CFrame
		end
	end
	-- Where each strip of the dress hangs: 1 in front and -1 behind, and 1 on
	-- her left and -1 on her right.
	local strips: { { name: string, front: number, side: number } } = {}
	for index = 1, 8 do
		local offset = rest[`Skirt{index}A`].Position
		local flat = Vector2.new(offset.X, offset.Z).Unit
		table.insert(strips, { name = `Skirt{index}`, front = -flat.Y, side = -flat.X })
	end

	local woman = {} :: Woman
	woman.model = model

	-- How far bent legs lower her, resting on the leg that reaches furthest.
	local function getDrop(pose: Pose): number
		local drop = math.huge
		for _, side in { "L", "R" } do
			local still, bent = CFrame.identity, CFrame.identity
			for _, name in { "Hips", "UpperLeg" .. side, "LowerLeg" .. side, "Foot" .. side } do
				local offset = rest[name].Position
				still *= CFrame.new(offset)
				bent = bent * CFrame.new(offset) * (pose[name] or CFrame.identity)
			end
			drop = math.min(drop, bent.Position.Y - still.Position.Y)
		end
		return -drop
	end

	-- How far one strip of the dress is pushed by the legs under it.
	local function getPush(strip: { front: number, side: number }, steps: number, reach: number): number
		local push = 0
		for side = -1, 1, 2 do
			local share = math.clamp(0.5 + strip.side * side * 0.7, 0, 1)
			local leg = swing(steps, side) * reach
			-- Cloth is pushed by a leg behind it, and only drawn along by one
			-- that moves away.
			local isPushed = leg * strip.front > 0
			push += share * leg * (if isPushed then 0.35 + 0.6 * math.abs(strip.front) else 0.3)
		end
		return push
	end

	function woman.setMotion(motion: Motion)
		local steps, walk, seconds = motion.steps, motion.walk, motion.seconds
		local pose: Pose = {}
		for name in bones do
			local still = STAND[name] or CFrame.identity
			if motion.rock > 0.001 then
				still = still:Lerp(CRADLE[name] or CFrame.identity, motion.rock)
			end
			if motion.open > 0.001 and OPEN[name] then
				still = still:Lerp(OPEN[name], motion.open)
			end
			if motion.grab and motion.grab > 0.001 and GRAB[name] then
				still = still:Lerp(GRAB[name], motion.grab)
			end
			if motion.grip and motion.grip > 0.001 and GRIP[name] then
				still = still:Lerp(GRIP[name], motion.grip)
			end
			if motion.gripLow and motion.gripLow > 0.001 and GRIP_LOW[name] then
				still = still:Lerp(GRIP_LOW[name], motion.gripLow)
			end
			if motion.lift and motion.lift > 0.001 and LIFT[name] then
				still = still:Lerp(LIFT[name], motion.lift)
			end
			if motion.scream > 0.001 and (name:sub(1, 4) == "Face" or name:sub(1, 4) == "Hair") then
				still = still:Lerp(SCREAM[name] or CFrame.identity, motion.scream)
			end
			pose[name] = still
		end
		local run = motion.run
		local thighMost, kneeMost = (THIGH + RUN_THIGH * run) * walk, (KNEE + RUN_KNEE * run) * walk
		local held = (1 - motion.rock) * (1 - motion.open) * (1 - math.max(motion.grab or 0, motion.grip or 0, motion.gripLow or 0, motion.lift or 0))
		-- Turned as seen from the joint it hangs on.
		local function add(name: string, turned: CFrame)
			pose[name] = turned * pose[name]
		end

		-- Legs, and the dress over them.
		for side, letter in { [1] = "L", [-1] = "R" } do
			local leg = swing(steps, side)
			local isComing = math.max(math.cos(steps * math.pi + (if side > 0 then 0 else math.pi)), 0)
			local thigh = leg * thighMost + 3 * isComing * walk
			local knee = 5 * walk + kneeMost * isComing ^ 1.5
			add("UpperLeg" .. letter, forward(thigh))
			add("LowerLeg" .. letter, forward(-knee))
			-- The foot stays nearly flat, and its toes trail as it lifts.
			add("Foot" .. letter, forward((knee - thigh) * 0.8 - 16 * isComing * walk))
			add("UpperArm" .. letter, forward(-leg * 7 * walk * held))
			add("LowerArm" .. letter, forward((2 + 3 * -leg) * walk * held))
		end
		for _, strip in strips do
			local push = getPush(strip, steps, thighMost)
			local late = getPush(strip, steps - 0.22, thighMost)
			-- Air catches the back of it.
			local trail = -(5 + 8 * run) * walk * math.max(-strip.front, 0)
			local breeze = 0.8 * math.sin(seconds * 0.9 + strip.side * 2 + strip.front)
			-- A running leg fills the dress.
			add(strip.name .. "A", forward(push * (0.85 + 0.4 * run) + trail * 0.4))
			add(strip.name .. "B", forward((late - push) * 0.5 + trail + breeze))
			add(strip.name .. "C", forward((late - push) * 0.8 + trail + breeze))
		end

		-- Her weight goes from side to side, and she breathes.
		local lean = swing(steps, 1) * walk
		local breath = math.sin(seconds * 1.3) * 0.7
		local rocking = math.sin(seconds * 1.55) * motion.rock
		-- She leans into it when she runs.
		local bend = 34 * motion.duck + 13 * run * walk
		add("Hips", around(-lean * 4) * sideways(rocking * 2.5))
		add("Spine1", forward(-bend * 0.3) * sideways(rocking * 2.5))
		add("Spine2", around(lean * 5) * forward(-bend * 0.35 - breath * 0.5 - 1.5 * walk) * sideways(rocking * 2.5))
		add("Spine3", around(motion.turn * 0.22) * forward(-bend * 0.35 + breath * 0.3))
		add("Neck1", around(motion.turn * 0.28) * forward(bend * 0.1))
		add("Neck2", around(motion.turn * 0.2) * sideways(motion.tilt * 0.4))
		add("Head", around(motion.turn * 0.3) * forward(bend * 0.4 + math.sin(steps * 2 * math.pi) * 0.8 * walk) * sideways(motion.tilt * 0.6 - rocking * 3))

		-- Her hair keeps hanging down when she bends, and trails when she walks.
		for _, letter in { "L", "R" } do
			local drift = 1.1 * math.sin(seconds * 1.1 + (if letter == "L" then 0 else 1.7)) - rocking * 4
			-- Streaming behind her as she runs, and never still when she screams.
			drift += 5 * motion.scream * math.sin(seconds * 13 + (if letter == "L" then 0 else 2.1))
			local stream = 1 + 3 * run
			add("Hair1B" .. letter, forward(bend * 0.62) * sideways(drift * 0.6 - motion.tilt * 0.7))
			add("Hair1C" .. letter, forward(1.5 * lean) * sideways(drift))
			for _, lock in { "Hair2", "Hair3" } do
				add(lock .. "B" .. letter, forward(-2.5 * walk * stream) * sideways(drift * 0.4))
				add(lock .. "C" .. letter, forward(-3.5 * walk * stream) * sideways(drift * 0.7))
				add(lock .. "D" .. letter, forward(-3 * walk + bend * 0.2) * sideways(drift))
			end
		end

		for name, bone in bones do
			if name ~= "Root" then
				bone.CFrame = rest[name] * pose[name]
			end
		end
		bones.Root.CFrame = rest.Root * CFrame.new(0, getDrop(pose), 0)
	end

	local head = model:FindFirstChild("HeadSkin") :: Instance
	local resting, screaming = head:FindFirstChild("Resting") :: Instance, model:FindFirstChild("Scream") :: Instance
	local isScreaming = false
	function woman.setFace(on: boolean)
		if on ~= isScreaming then
			isScreaming = on
			resting.Parent = if on then model else head
			screaming.Parent = if on then head else model
		end
	end

	function woman.getHead(): CFrame
		return bones.Head.WorldCFrame
	end

	function woman.moveTo(at: CFrame)
		model:PivotTo(at)
	end

	function woman.destroy()
		model:Destroy()
	end

	return woman
end

-- Loads her shape and both faces ahead of time and keeps them ready. Skins are
-- only fetched when something draws them, and until then she is plain white, so
-- a speck in the corner of the screen draws both. `parent` is this player's
-- PlayerGui.
function Woman.preload(parent: Instance)
	local template = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("WomanInWhite")
	local wanted: { any } = {}
	for _, item in template:GetDescendants() do
		if item:IsA("MeshPart") then
			table.insert(wanted, item)
		end
	end
	for picture in (template:GetAttribute("Pictures") :: string):gmatch("%S+") do
		table.insert(wanted, picture)
	end
	ContentProvider:PreloadAsync(wanted)

	local screen = Instance.new("ScreenGui")
	screen.Name = "WomanPreload"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = -100
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromOffset(2, 2)
	view.BackgroundTransparency = 1
	view.ImageTransparency = 0.98
	view.Parent = screen
	local world = Instance.new("WorldModel")
	world.Parent = view
	for index, face in { "Resting", "Scream" } do
		local copy = template:Clone() :: Model
		if face == "Scream" then
			local head = copy:FindFirstChild("HeadSkin") :: MeshPart
			local resting, scream = head:FindFirstChild("Resting"), copy:FindFirstChild("Scream")
			if resting and scream then
				resting:Destroy()
				scream.Parent = head
			end
		end
		copy:PivotTo(CFrame.new(index * 6 - 9, 0, 0))
		copy.Parent = world
	end
	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 5, -13), Vector3.new(0, 5, 0))
	camera.Parent = view
	view.CurrentCamera = camera
	screen.Parent = parent
end

return Woman
