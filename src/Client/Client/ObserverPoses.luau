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

return ObserverPoses
