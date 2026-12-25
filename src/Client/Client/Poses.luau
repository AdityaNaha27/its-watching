--!strict
-- The pose for each lobby position, and how much everyone moves while idle.
--
-- Joint angles are degrees: x bends forward (+) or back, y turns to the
-- figure's left (+) or right, z tilts to its left (+) or right.
-- A forearm can instead point at a spot on the chest, measured in half-widths
-- of the torso, so that it fits slim and blocky bodies alike:
--   x: 1 is the figure's right edge, y: 1 is the top of the chest,
--   z: how many forearm thicknesses in front of the chest.

export type Reach = {
	target: Vector3,
	wrist: Vector3?,
}

export type Pose = {
	joints: { [string]: Vector3 },
	rightForearm: Reach?,
	leftForearm: Reach?,
	-- How far the head may turn when glancing around, in degrees.
	glance: Vector2,
}

local Poses = {}

Poses.Idle = {
	BreathSeconds = 4,
	BreathDegrees = 2.6,
	SwaySeconds = 8,
	SwayDegrees = 2.4,
	-- Seconds between glances, and how long each one is held.
	GlanceEvery = NumberRange.new(3, 8),
	GlanceHold = NumberRange.new(1, 2.6),
	GlanceSpeed = 5,
}

local Standing: Pose = {
	joints = {
		LeftShoulder = Vector3.new(2, 0, -4),
		RightShoulder = Vector3.new(-2, 0, 4),
		LeftElbow = Vector3.new(9, 0, 0),
		RightElbow = Vector3.new(12, 0, 0),
	},
	glance = Vector2.new(32, 7),
}

local ArmsCrossed: Pose = {
	joints = {
		Waist = Vector3.new(-3, 0, 0),
		Neck = Vector3.new(3, 0, 0),
		RightShoulder = Vector3.new(36, 58, 0),
		LeftShoulder = Vector3.new(44, -58, 0),
		RightHip = Vector3.new(0, -8, 4),
		LeftHip = Vector3.new(0, 8, -4),
	},
	rightForearm = { target = Vector3.new(-1.2, -0.05, 0.55) },
	leftForearm = { target = Vector3.new(1.2, 0.3, 1.2) },
	glance = Vector2.new(28, 7),
}

-- One pose per lobby position. Anything missing stands at ease.
Poses.Default = Standing
Poses.BySlot = {
	[1] = ArmsCrossed,
} :: { [number]: Pose }

return Poses
