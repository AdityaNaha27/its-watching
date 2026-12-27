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
-- Each leg pushes back nearly straight, then folds up and swings through.
function ObserverPoses.sprinting(strides: number): Pose
	local turnover = math.sin(strides * math.pi)
	local pose: Pose = {
		Hips = turn(-12, 9 * turnover),
		Spine1 = turn(-12, -6 * turnover),
		Spine2 = turn(-15, -7 * turnover),
		Spine3 = turn(-14, -7 * turnover),
		Neck1 = turn(4),
		Neck2 = turn(14, 4 * turnover),
		Neck3 = turn(18, 4 * turnover),
		Head = turn(24, 3 * turnover, 3 * turnover),
	}
	for side = -1, 1, 2 do
		local s = if side > 0 then "R" else "L"
		-- The two legs are half a cycle apart. `reach` is 1 with the thigh
		-- furthest forward, and `lift` is 1 as the leg comes through.
		local phase = strides * math.pi + (if side > 0 then 0 else math.pi)
		local reach, lift = math.sin(phase), math.max(math.cos(phase), 0)
		pose["Clavicle" .. s] = turn(-4, -8 * reach * side, -6 * side)
		pose["UpperArm" .. s] = swing(18 - 58 * reach, -58 * side)
		pose["LowerArm" .. s] = swing(58 - 22 * reach, -8 * side)
		for _, finger in FINGERS do
			for joint = 1, 3 do
				pose[finger .. joint .. s] = turn(0, 0, 7 * side)
			end
		end
		pose["UpperLeg" .. s] = swing(26 + 46 * reach, 1 * side)
		pose["LowerLeg" .. s] = turn(-20 - 88 * lift ^ 1.3)
		-- Toes point down behind him, and up as the foot comes forward.
		pose["Foot" .. s] = turn(-8 + 20 * reach)
	end
	return pose
end

-- A slow, heavy walk, hunched as when he stands. `strides` counts steps taken.
-- For his hands, use `reach` on the Observer afterwards.
function ObserverPoses.walking(strides: number, tilt: number, stoop: number, look: number): Pose
	local pose = ObserverPoses.standing(strides * 1.4, tilt, stoop, look)
	local turnover = math.sin(strides * math.pi)
	pose.Hips *= turn(0, 7 * turnover, 2.5 * turnover)
	pose.Spine2 *= turn(0, -7 * turnover, -3 * turnover)
	for side = -1, 1, 2 do
		local s = if side > 0 then "R" else "L"
		local phase = strides * math.pi + (if side > 0 then 0 else math.pi)
		local reach, lift = math.sin(phase), math.max(math.cos(phase), 0)
		local thigh = 14 + 14 * stoop + 25 * reach + 8 * lift
		local knee = -20 - 22 * stoop - 38 * lift
		pose["UpperLeg" .. s] = swing(thigh, 2 * side)
		pose["LowerLeg" .. s] = turn(knee)
		-- Nearly flat to the floor, dragging a little behind him.
		pose["Foot" .. s] = turn(-(thigh + knee) * 0.8)
	end
	return pose
end

-- Upright and close against something, head level, fingers spread. For his
-- hands, use `reach` on the Observer afterwards.
function ObserverPoses.pressing(seconds: number, tilt: number, look: number): Pose
	local breath = math.sin(seconds * 2 * math.pi / 5)
	local pose: Pose = {
		Hips = turn(-2),
		Spine1 = turn(-6 - 0.4 * breath),
		Spine2 = turn(-8 - 0.5 * breath),
		Spine3 = turn(-10 + 0.8 * breath),
		Neck1 = turn(-4),
		Neck2 = turn(8, 0, 9 * tilt),
		Neck3 = turn(10, 0, 13 * tilt),
		Head = turn(12, -5 * tilt + look, 20 * tilt),
	}
	for side = -1, 1, 2 do
		local s = if side > 0 then "R" else "L"
		for index, finger in { "Index", "Middle", "Ring", "Pinky" } do
			pose[finger .. 1 .. s] = turn(0, (index - 2.5) * -9 * side, 0)
		end
		pose["UpperLeg" .. s] = swing(8, 2 * side)
		pose["LowerLeg" .. s] = turn(-14)
	end
	return pose
end

-- Clinging to a wall like a spider, knees out to the sides. `foldL` and `foldR`
-- (0 to 1) are how far each leg is drawn up. `look` turns his head to his left
-- if positive, and `down` bends it to look below him. For his hands, use
-- `reach` on the Observer afterwards.
function ObserverPoses.climbing(foldL: number, foldR: number, twist: number, look: number, down: number): Pose
	local pose: Pose = {
		Hips = turn(-4, 0, 7 * twist),
		Spine1 = turn(-3, 0, -5 * twist),
		Spine2 = turn(-4, 0, -6 * twist),
		Spine3 = turn(-5, 0, -6 * twist),
		Neck1 = turn(2 - 0.15 * down),
		Neck2 = turn(8 - 0.25 * down, look * 0.25),
		Neck3 = turn(10 - 0.25 * down, look * 0.25),
		Head = turn(12 - 0.45 * down, look * 0.5, 14 * twist),
	}
	for side = -1, 1, 2 do
		local s = if side > 0 then "R" else "L"
		local fold = if side > 0 then foldR else foldL
		for index, finger in { "Index", "Middle", "Ring", "Pinky" } do
			pose[finger .. 1 .. s] = turn(0, (index - 2.5) * -9 * side, 0)
			pose[finger .. 2 .. s] = turn(0, 0, -14 * side)
		end
		pose["UpperLeg" .. s] = swing(12 + 34 * fold, (6 + 66 * fold) * side)
		pose["LowerLeg" .. s] = turn(-14 - 100 * fold)
		pose["Foot" .. s] = turn(-24 + 30 * fold)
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
