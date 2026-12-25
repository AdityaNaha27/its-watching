--!strict
-- The pose for each lobby position, and how much everyone moves while idle.
--
-- Joint angles are degrees. x lifts limbs forward (+) and tips the head and
-- body back (+). y turns to the figure's left (+), z swings out to its right (+).
-- A forearm can instead point at a spot near the torso, measured in half-widths
-- of the torso, so that it fits slim and blocky bodies alike:
--   x: 1 is the figure's right edge, y: 1 is the top of the chest,
--   z: how many forearm thicknesses in front of the chest, or behind if negative.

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
	-- Extra degrees the head lifts while glancing, for someone looking down.
	glanceLift: number?,
	-- Glances always turn this many degrees instead of a random way.
	glanceTurn: number?,
	-- Studs from the slot to a wall behind the figure. The body slides until
	-- its back rests on it, whatever its depth.
	wallBehind: number?,
	-- Holds a sheet of paper between both hands.
	holdsPaper: boolean?,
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

-- A guard standing easy: feet apart, hands behind the back.
local AtEase: Pose = {
	joints = {
		Waist = Vector3.new(1, 0, 0),
		RightShoulder = Vector3.new(-22, 0, 10),
		LeftShoulder = Vector3.new(-22, 0, -10),
		RightHip = Vector3.new(0, -8, 6),
		LeftHip = Vector3.new(0, 8, -6),
		RightAnkle = Vector3.new(0, 0, -6),
		LeftAnkle = Vector3.new(0, 0, 6),
	},
	rightForearm = { target = Vector3.new(-0.3, -0.75, -0.6) },
	leftForearm = { target = Vector3.new(0.3, -0.75, -0.6) },
	glance = Vector2.new(34, 7),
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

local Reading: Pose = {
	joints = {
		Waist = Vector3.new(-4, 0, 0),
		Neck = Vector3.new(-20, 0, 0),
		RightShoulder = Vector3.new(24, 14, 4),
		LeftShoulder = Vector3.new(24, -14, -4),
		RightHip = Vector3.new(4, -6, 3),
		LeftHip = Vector3.new(-3, 8, -3),
	},
	rightForearm = { target = Vector3.new(0.42, 0.2, 1.9) },
	leftForearm = { target = Vector3.new(-0.42, 0.2, 1.9) },
	glance = Vector2.new(20, 4),
	glanceLift = 20,
	holdsPaper = true,
}

-- Uneasy: faces the room, but keeps checking the corridor over the shoulder.
local WatchingCorridor: Pose = {
	joints = {
		Root = Vector3.new(0, 24, 0),
		Waist = Vector3.new(-2, 8, 0),
		Neck = Vector3.new(2, 14, 0),
		RightShoulder = Vector3.new(6, 0, 5),
		LeftShoulder = Vector3.new(-8, 0, -5),
		RightElbow = Vector3.new(14, 0, 0),
		LeftElbow = Vector3.new(10, 0, 0),
		RightHip = Vector3.new(8, 0, 2),
		LeftHip = Vector3.new(-8, 0, -2),
		RightKnee = Vector3.new(-3, 0, 0),
		LeftKnee = Vector3.new(-3, 0, 0),
	},
	glance = Vector2.new(0, 4),
	glanceTurn = 52,
}

-- Seen from the side: back against the pillar, one foot up on it, and the
-- head turned a little towards the camera.
local Leaning: Pose = {
	joints = {
		Root = Vector3.new(3, -90, 0),
		Neck = Vector3.new(-18, 34, 0),
		RightShoulder = Vector3.new(-14, 0, 6),
		LeftShoulder = Vector3.new(-14, 0, -6),
		RightElbow = Vector3.new(38, 0, -10),
		LeftElbow = Vector3.new(38, 0, 10),
		RightHip = Vector3.new(4, 0, 2),
		RightAnkle = Vector3.new(-9, 0, 0),
		LeftHip = Vector3.new(44, 0, 0),
		LeftKnee = Vector3.new(-118, 0, 0),
		LeftAnkle = Vector3.new(-12, 0, 0),
	},
	glance = Vector2.new(22, 6),
	wallBehind = 1.1,
}

-- One pose per lobby position. Anything missing stands at ease.
Poses.Default = AtEase
Poses.BySlot = {
	[1] = ArmsCrossed,
	[2] = Reading,
	[3] = AtEase,
	[4] = WatchingCorridor,
	[5] = Leaning,
} :: { [number]: Pose }

return Poses
