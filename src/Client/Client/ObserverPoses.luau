--!strict
-- How the Observer holds himself. Each pose is a list of joints and how far
-- each one turns. He faces -Z, so leaning forward is a negative turn about X.

export type Pose = { [string]: CFrame }

local ObserverPoses = {}

local FINGERS = { "Index", "Middle", "Ring", "Pinky", "Thumb" }

-- Degrees. Turns about X first, then Z, then Y.
local function turn(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(0, math.rad(y or 0), 0) * CFrame.Angles(0, 0, math.rad(z or 0)) * CFrame.Angles(math.rad(x), 0, 0)
end

-- Turns about Z first, then X.
local function swing(x: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), 0, 0) * CFrame.Angles(0, 0, math.rad(z))
end

-- Hunched, arms hanging to the knees. `seconds` moves a slow breath. `tilt`
-- (0 to 1, or below 0 for the other way) leans the head over. `stoop` (0 to 1)
-- bends him under a low ceiling. `look` turns only his head, in degrees, to
-- his left if positive.
function ObserverPoses.standing(seconds: number, tilt: number, stoop: number, look: number?): Pose
	local breath = math.sin(seconds * 2 * math.pi / 5)
	local far = math.abs(tilt)
	local pose: Pose = {
		Hips = turn(2 - 4 * stoop),
		Spine1 = turn(-13 - 0.4 * breath - 7 * stoop),
		Spine2 = turn(-19 - 0.5 * breath - 7 * stoop),
		Spine3 = turn(-23 + 0.8 * breath - 6 * stoop),
		Neck1 = turn(-7 + 4 * stoop),
		Neck2 = turn(9 + 6 * stoop, 0, 9 * tilt),
		Neck3 = turn(16 + 6 * stoop, 0, 15 * tilt),
		Head = turn(27 - 3 * far + 8 * stoop, -6 * tilt + (look or 0), 24 * tilt),
	}
	for side = -1, 1, 2 do
		local s = if side > 0 then "R" else "L"
		pose["Clavicle" .. s] = turn(-4, 0, -9 * side)
		pose["UpperArm" .. s] = swing(45 + 0.8 * breath + 20 * stoop, -60 * side)
		pose["LowerArm" .. s] = swing(14, -12 * side)
		pose["Hand" .. s] = swing(-4, -4 * side)
		for _, finger in FINGERS do
			local curl = if finger == "Thumb" then 0.45 else 1
			for joint = 1, 3 do
				pose[finger .. joint .. s] = turn(0, 0, -(if joint == 1 then 5 else 9) * side * curl)
			end
		end
		-- These three cancel out, so his feet stay flat on the floor.
		pose["UpperLeg" .. s] = swing(18 + 18 * stoop, 2 * side)
		pose["LowerLeg" .. s] = turn(-36 - 28 * stoop)
		pose["Foot" .. s] = turn(16 + 14 * stoop)
	end
	return pose
end

-- Running flat out, bent low, arms swinging. `strides` counts steps taken.
function ObserverPoses.sprinting(strides: number): Pose
	local swing1 = math.sin(strides * math.pi)
	local pose: Pose = {
		Hips = turn(-10, 6 * swing1),
		Spine1 = turn(-14, -4 * swing1),
		Spine2 = turn(-18, -5 * swing1),
		Spine3 = turn(-16, -5 * swing1),
		Neck1 = turn(4),
		Neck2 = turn(14),
		Neck3 = turn(18),
		Head = turn(24, 4 * swing1, 5 * swing1),
	}
	for side = -1, 1, 2 do
		local s = if side > 0 then "R" else "L"
		local step = swing1 * side
		pose["Clavicle" .. s] = turn(-4, 0, -6 * side)
		pose["UpperArm" .. s] = swing(38 - 62 * step, -52 * side)
		pose["LowerArm" .. s] = swing(46 - 18 * step, -10 * side)
		for _, finger in FINGERS do
			for joint = 1, 3 do
				pose[finger .. joint .. s] = turn(0, 0, 7 * side)
			end
		end
		pose["UpperLeg" .. s] = swing(30 + 46 * step, 2 * side)
		-- The leg behind him folds up, the one in front reaches out.
		pose["LowerLeg" .. s] = turn(-44 + 26 * step)
		pose["Foot" .. s] = turn(12 - 10 * step)
	end
	return pose
end

-- Opens his mouth and eyes far too wide, on top of any pose. `amount` is 0 to 1.
function ObserverPoses.scream(pose: Pose, amount: number): Pose
	pose.Jaw = CFrame.new(0, -0.114 * amount, -0.026 * amount) * turn(-30 * amount)
	for side = -1, 1, 2 do
		local s = if side > 0 then "R" else "L"
		pose["EyeTop" .. s] = CFrame.new(0, 0.052 * amount, 0)
		pose["EyeBottom" .. s] = CFrame.new(0, -0.023 * amount, 0)
		pose["EyeOut" .. s] = CFrame.new(0.019 * side * amount, 0, 0)
	end
	return pose
end

return ObserverPoses
