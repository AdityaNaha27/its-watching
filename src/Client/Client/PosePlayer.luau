--!strict
-- Holds one figure in a pose and keeps it gently alive: breathing, shifting
-- weight and glancing around. Writes each joint's Transform on this client
-- only, so it needs no uploaded animations and no network traffic.

local Poses = require(script.Parent:WaitForChild("Poses"))

local Idle = Poses.Idle
local FOLLOW_SPEED = 10
local PAPER_SIZE = Vector3.new(1.05, 1.4, 0.03)
local PAPER_COLOR = Color3.fromRGB(196, 187, 164)

type Joint = {
	constraint: AnimationConstraint,
	from: CFrame,
	to: CFrame,
}

export type PosePlayer = {
	step: (deltaTime: number) -> (),
	setPose: (pose: Poses.Pose) -> (),
	destroy: () -> (),
}

local PosePlayer = {}

local function rotation(degrees: Vector3): CFrame
	return CFrame.fromEulerAnglesYXZ(math.rad(degrees.X), math.rad(degrees.Y), math.rad(degrees.Z))
end

local function findJoints(model: Model): { [string]: Joint }
	local joints: { [string]: Joint } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("AnimationConstraint") and descendant.Attachment0 and descendant.Attachment1 then
			joints[descendant.Name] = {
				constraint = descendant,
				from = descendant.Attachment0.CFrame,
				to = descendant.Attachment1.CFrame,
			}
		end
	end
	return joints
end

-- Turns the forearm so that it points from the elbow at a spot near the torso.
-- Also returns where the wrist ends up, measured from the upper torso.
local function solveReach(
	reach: Poses.Reach,
	shoulder: Joint,
	elbow: Joint,
	wrist: Joint,
	shoulderTransform: CFrame,
	torsoSize: Vector3,
	forearmSize: Vector3
): (CFrame, Vector3)
	local target = Vector3.new(
		reach.target.X * torsoSize.X / 2,
		reach.target.Y * torsoSize.Y / 2,
		-math.sign(reach.target.Z) * torsoSize.Z / 2 - reach.target.Z * forearmSize.Z
	)

	-- Everything below is measured from the upper torso.
	local elbowFrame = shoulder.from * shoulderTransform * shoulder.to:Inverse() * elbow.from
	local wanted = target - elbowFrame.Position
	local upperArm = elbowFrame.Position - shoulder.from.Position
	if wanted.Magnitude < 0.01 or upperArm.Magnitude < 0.01 then
		return CFrame.identity, elbowFrame.Position
	end
	wanted = wanted.Unit

	local hinge = upperArm.Unit:Cross(wanted)
	hinge = if hinge.Magnitude < 0.05 then elbowFrame.RightVector else hinge.Unit
	local goal = CFrame.fromMatrix(Vector3.zero, hinge, -wanted)

	local restAim = (wrist.from.Position - elbow.to.Position).Unit
	local restRight = (Vector3.xAxis - restAim * restAim.X).Unit
	local rest = CFrame.fromMatrix(Vector3.zero, restRight, -restAim)

	local forearmRotation = goal * rest:Inverse()
	local wristPosition = elbowFrame.Position + forearmRotation * (wrist.from.Position - elbow.to.Position)
	return elbowFrame.Rotation:Inverse() * forearmRotation * elbow.to.Rotation, wristPosition
end

-- How far the body must slide to its left for the shoulder to rest on a wall.
local function solveLean(wallDistance: number, tilt: number, joints: { [string]: Joint }, armWidth: number): number
	local shoulder, waist, root = joints.LeftShoulder, joints.Waist, joints.Root
	if not shoulder or not waist or not root then
		return 0
	end
	local outward = math.abs(shoulder.from.X) + armWidth / 2 + math.abs(shoulder.to.X)
	local height = (waist.from.Y - root.to.Y) + (shoulder.from.Y - waist.to.Y)
	return wallDistance - (outward * math.cos(tilt) + height * math.sin(tilt))
end

local function createPaper(torso: BasePart): (Part, Weld)
	local paper = Instance.new("Part")
	paper.Name = "Paper"
	paper.Size = PAPER_SIZE
	paper.Color = PAPER_COLOR
	paper.Material = Enum.Material.SmoothPlastic
	paper.Massless = true
	paper.CanCollide = false
	paper.CanTouch = false
	paper.CanQuery = false
	local weld = Instance.new("Weld")
	weld.Part0 = torso
	weld.Part1 = paper
	weld.Parent = paper
	paper.Parent = torso
	return paper, weld
end

function PosePlayer.new(model: Model, startPose: Poses.Pose): PosePlayer?
	local joints = findJoints(model)
	local upperTorso = model:FindFirstChild("UpperTorso")
	if not upperTorso or not upperTorso:IsA("BasePart") or not joints.Waist then
		return nil
	end

	local random = Random.new()
	local pose = startPose
	-- A random start keeps the team from moving in step.
	local clock = random:NextNumber(0, 60)
	local breathSeconds = Idle.BreathSeconds * random:NextNumber(0.9, 1.1)
	local swaySeconds = Idle.SwaySeconds * random:NextNumber(0.9, 1.1)

	local head = Vector2.zero
	local headGoal = Vector2.zero
	local glancing = false
	local lift = 0
	local nextGlanceAt = clock + random:NextNumber(Idle.GlanceEvery.Min, Idle.GlanceEvery.Max)
	local current: { [string]: CFrame } = {}
	local paper: Part? = nil
	local paperWeld: Weld? = nil

	local function updateGlance(deltaTime: number)
		if clock >= nextGlanceAt then
			glancing = not glancing
			local wait = if glancing then Idle.GlanceHold else Idle.GlanceEvery
			nextGlanceAt = clock + random:NextNumber(wait.Min, wait.Max)
			headGoal = if glancing
				then Vector2.new(
					random:NextNumber(0.5, 1) * pose.glance.X * (if random:NextNumber() < 0.5 then -1 else 1),
					random:NextNumber(-1, 0.5) * pose.glance.Y
				)
				else Vector2.zero
		end
		local ease = 1 - math.exp(-Idle.GlanceSpeed * deltaTime)
		head = head:Lerp(headGoal, ease)
		lift += ((if glancing then 1 else 0) - lift) * ease
	end

	local function buildGoals(): { [string]: CFrame }
		local breath = math.sin(clock / breathSeconds * 2 * math.pi) * Idle.BreathDegrees
		local sway = math.sin(clock / swaySeconds * 2 * math.pi) * Idle.SwayDegrees

		-- Small movements added on top of the pose. The hips undo the sway so
		-- that the feet stay planted.
		local idle: { [string]: Vector3 } = {
			Root = Vector3.new(0, 0, sway),
			LeftHip = Vector3.new(0, 0, -sway),
			RightHip = Vector3.new(0, 0, -sway),
			Waist = Vector3.new(-breath, 0, -sway * 0.6),
			Neck = Vector3.new(breath * 0.7 + head.Y + lift * (pose.glanceLift or 0), head.X, 0),
			LeftShoulder = Vector3.new(0, 0, -breath * 0.7),
			RightShoulder = Vector3.new(0, 0, breath * 0.7),
		}

		local goals: { [string]: CFrame } = {}
		for name in joints do
			goals[name] = rotation((pose.joints[name] or Vector3.zero) + (idle[name] or Vector3.zero))
		end

		if pose.wallOnLeft then
			local arm = model:FindFirstChild("LeftUpperArm")
			local tilt = math.rad(math.abs((pose.joints.Root or Vector3.zero).Z))
			local slide = solveLean(pose.wallOnLeft, tilt, joints, if arm and arm:IsA("BasePart") then arm.Size.X else 1)
			goals.Root = CFrame.new(-slide, 0, 0) * goals.Root
		end

		local wrists: { Vector3 } = {}
		for side, reach in { Left = pose.leftForearm, Right = pose.rightForearm } do
			local shoulder, elbow, wrist = joints[side .. "Shoulder"], joints[side .. "Elbow"], joints[side .. "Wrist"]
			local forearm = model:FindFirstChild(side .. "LowerArm")
			if reach and shoulder and elbow and wrist and forearm and forearm:IsA("BasePart") then
				local transform, wristPosition = solveReach(
					reach,
					shoulder,
					elbow,
					wrist,
					goals[side .. "Shoulder"],
					upperTorso.Size,
					forearm.Size
				)
				goals[side .. "Elbow"] = transform
				table.insert(wrists, wristPosition)
				if reach.wrist then
					goals[side .. "Wrist"] = rotation(reach.wrist)
				end
			end
		end

		if paperWeld and #wrists == 2 then
			local middle = (wrists[1] + wrists[2]) / 2
			paperWeld.C0 = CFrame.new(middle + Vector3.new(0, 0.45, -0.3)) * CFrame.Angles(math.rad(-28), 0, 0)
		end
		return goals
	end

	local function updateProps()
		if pose.holdsPaper and not paper then
			paper, paperWeld = createPaper(upperTorso)
		elseif not pose.holdsPaper and paper then
			paper:Destroy()
			paper, paperWeld = nil, nil
		end
	end
	updateProps()

	return {
		step = function(deltaTime: number)
			clock += deltaTime
			updateGlance(deltaTime)
			local follow = 1 - math.exp(-FOLLOW_SPEED * deltaTime)
			for name, goal in buildGoals() do
				local last = current[name]
				local transform = if last then last:Lerp(goal, follow) else goal
				current[name] = transform
				joints[name].constraint.Transform = transform
			end
		end,
		setPose = function(newPose: Poses.Pose)
			pose = newPose
			updateProps()
		end,
		destroy = function()
			if paper then
				paper:Destroy()
			end
		end,
	}
end

return PosePlayer
