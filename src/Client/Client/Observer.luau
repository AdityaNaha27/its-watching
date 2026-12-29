--!strict
-- The Observer's body. Makes a copy of the model for this player only, and
-- bends its joints. It knows nothing about what he does or when.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ObserverPoses = require(script.Parent:WaitForChild("ObserverPoses"))

export type Observer = {
	model: Model,
	-- `drop` holds his hips at one height, or his feet are kept on the floor.
	setPose: (pose: ObserverPoses.Pose, drop: number?) -> (),
	-- How far a pose lowers his hips, as a negative number.
	getDrop: (pose: ObserverPoses.Pose) -> number,
	-- Lays a hand flat against something, on top of the last pose. `side` is
	-- "L" or "R", `wrist` and `elbow` are places, `fingers` and `palm` are the
	-- ways they point.
	reach: (side: string, wrist: Vector3, elbow: Vector3, fingers: Vector3, palm: Vector3) -> (),
	-- Where his head is now.
	getHead: () -> CFrame,
	-- Where his feet are, and which way he faces.
	moveTo: (at: CFrame) -> (),
	destroy: () -> (),
}

local Observer = {}

-- Studs from the floor to the top of his head, hunched as he usually stands.
Observer.Height = 8.35

-- Loads his shape and skin ahead of time, and keeps them ready. Skins are only
-- fetched when something draws them, so a speck in the corner of the screen
-- draws both copies once. `parent` is this player's PlayerGui.
function Observer.preload(parent: Instance)
	local wanted: { any } = {}
	local assets = ReplicatedStorage:WaitForChild("Assets")
	for _, name in { "Observer", "ObserverOnScreen" } do
		local template = assets:WaitForChild(name)
		for _, item in template:GetDescendants() do
			if item:IsA("MeshPart") then
				table.insert(wanted, item)
			end
		end
		-- Scripts may not read a skin's pictures, so the model lists them.
		for picture in (template:GetAttribute("Pictures") :: string):gmatch("%S+") do
			table.insert(wanted, picture)
		end
	end
	ContentProvider:PreloadAsync(wanted)

	local screen = Instance.new("ScreenGui")
	screen.Name = "ObserverPreload"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = -100
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromOffset(2, 2)
	view.BackgroundTransparency = 1
	view.ImageTransparency = 0.98
	view.Parent = screen
	local world = Instance.new("WorldModel")
	world.Parent = view
	Observer.build(CFrame.new(-3, 0, 0), false).model.Parent = world
	Observer.build(CFrame.new(3, 0, 0), true).model.Parent = world
	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 6, -9), Vector3.new(0, 6, 0))
	camera.Parent = view
	view.CurrentCamera = camera
	screen.Parent = parent
end

-- `isPale` is a brighter copy for security screens, where his face would
-- otherwise be lost. It has no collision.
function Observer.build(at: CFrame, isPale: boolean, scale: number?): Observer
	local name = if isPale then "ObserverOnScreen" else "Observer"
	local template = ReplicatedStorage:WaitForChild("Assets"):WaitForChild(name) :: Model
	local model = template:Clone()
	-- Before the joints are read, or they would keep their old lengths.
	if scale then
		model:ScaleTo(scale)
	end
	local bones: { [string]: Bone } = {}
	local rest: { [string]: CFrame } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Bone") then
			bones[item.Name] = item
			rest[item.Name] = item.CFrame
		end
	end

	local observer = {} :: Observer
	observer.model = model

	-- How far bent legs lower him, resting on the leg that reaches furthest.
	local function getLegDrop(pose: ObserverPoses.Pose, side: string): number
		local still, bent = CFrame.identity, CFrame.identity
		for _, name in { "Hips", "UpperLeg" .. side, "LowerLeg" .. side, "Foot" .. side } do
			local offset = rest[name].Position
			still *= CFrame.new(offset)
			bent = bent * CFrame.new(offset) * (pose[name] or CFrame.identity)
		end
		return still.Position.Y - bent.Position.Y
	end

	function observer.getDrop(pose: ObserverPoses.Pose): number
		return math.max(getLegDrop(pose, "L"), getLegDrop(pose, "R"))
	end

	function observer.setPose(pose: ObserverPoses.Pose, drop: number?)
		for name, bone in bones do
			if name ~= "Root" then
				-- Moving the joint itself, not its Transform, also works on
				-- security screens.
				bone.CFrame = rest[name] * (pose[name] or CFrame.identity)
			end
		end
		bones.Root.CFrame = rest.Root * CFrame.new(0, drop or observer.getDrop(pose), 0)
	end

	-- Turns a joint so that the next one lies toward a point.
	local function aim(bone: Bone, child: Bone, point: Vector3)
		local from = bone.WorldPosition
		local now, want = (child.WorldPosition - from).Unit, (point - from).Unit
		local axis = now:Cross(want)
		if axis.Magnitude > 1e-4 then
			local angle = math.acos(math.clamp(now:Dot(want), -1, 1))
			bone.WorldCFrame = CFrame.new(from) * CFrame.fromAxisAngle(axis.Unit, angle) * bone.WorldCFrame.Rotation
		end
	end

	function observer.reach(side: string, wrist: Vector3, elbow: Vector3, fingers: Vector3, palm: Vector3)
		local upper, lower, hand = bones["UpperArm" .. side], bones["LowerArm" .. side], bones["Hand" .. side]
		local shoulder = upper.WorldPosition
		local a, b = rest["LowerArm" .. side].Position.Magnitude, rest["Hand" .. side].Position.Magnitude
		local away = wrist - shoulder
		local length = math.clamp(away.Magnitude, math.abs(a - b) + 0.05, a + b - 0.02)
		local toward = away.Unit
		-- The elbow bends toward `elbow`, wherever the two bones allow.
		local along = (a * a - b * b + length * length) / (2 * length)
		local bend = elbow - shoulder
		bend = (bend - toward * bend:Dot(toward)).Unit
		local joint = shoulder + toward * along + bend * math.sqrt(math.max(a * a - along * along, 0))
		aim(upper, lower, joint)
		aim(lower, hand, shoulder + toward * length)
		local middle = bones["Middle1" .. side]
		aim(hand, middle, hand.WorldPosition + fingers)
		-- Then roll the hand until the palm faces the right way.
		local line = (middle.WorldPosition - hand.WorldPosition).Unit
		local across = bones["Index1" .. side].WorldPosition - bones["Pinky1" .. side].WorldPosition
		local facing = if side == "R" then across:Cross(line) else line:Cross(across)
		facing = (facing - line * facing:Dot(line)).Unit
		local want = (palm - line * palm:Dot(line)).Unit
		local angle = math.atan2(facing:Cross(want):Dot(line), facing:Dot(want))
		hand.WorldCFrame = CFrame.new(hand.WorldPosition) * CFrame.fromAxisAngle(line, angle) * hand.WorldCFrame.Rotation
	end

	function observer.getHead(): CFrame
		return bones.Head.WorldCFrame
	end

	function observer.moveTo(to: CFrame)
		model:PivotTo(to)
	end

	function observer.destroy()
		model:Destroy()
	end

	observer.moveTo(at)
	return observer
end

return Observer
