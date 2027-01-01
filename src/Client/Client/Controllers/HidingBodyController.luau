--!strict
-- Keeps a teammate who is hiding inside their wardrobe or crate: arms folded
-- in, ducked under the lid, and nothing wide sticking out through the boards.
-- And has them hang from her hand when the woman in white lifts them out of it.
-- Only how others see them. Their own view is HidingController's.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Hiding.Body

-- This close to where they stand in there, in studs, they are inside.
local NEAR = 0.45
-- For the right arm. The left one is the mirror of it.
local SHOULDER = CFrame.Angles(math.rad(34), 0, 0) * CFrame.Angles(0, math.rad(38), 0)
local ELBOW = CFrame.Angles(math.rad(98), 0, 0)
local WRIST = CFrame.identity
-- Held up by the neck: their hands go to hers, and their legs hang and kick.
local HELD_SHOULDER = CFrame.Angles(math.rad(30), 0, 0) * CFrame.Angles(0, math.rad(20), 0)
local HELD_ELBOW = CFrame.Angles(math.rad(66), 0, 0)

type Joint = Motor6D | AnimationConstraint
type Body = {
	character: Model,
	root: BasePart,
	spot: Model?,
	folded: number,
	drop: number,
	held: number,
	heldSince: number,
	-- Their neck, as seen from the joint everything hangs on.
	hangsFrom: Vector3,
	arms: { { joint: Joint, pose: CFrame, held: CFrame, seed: number } },
	hips: { Joint },
	knees: { Joint },
	waist: Joint?,
	neck: Joint?,
	applied: CFrame?,
	isHidden: boolean,
	hidden: { BasePart },
}

local HidingBodyController = {}

local bodies: { [Player]: Body } = {}

local function mirror(pose: CFrame): CFrame
	local x, y, z = pose:ToEulerAnglesXYZ()
	return CFrame.fromEulerAnglesXYZ(x, -y, -z)
end

local function getJoint(character: Model, name: string): Joint?
	local joint = character:FindFirstChild(name, true)
	return if joint and (joint:IsA("Motor6D") or joint:IsA("AnimationConstraint")) then joint :: any else nil
end

local function getNeck(character: Model, root: BasePart): Vector3
	local head, joint = character:FindFirstChild("Head"), getJoint(character, "Root")
	if not head or not head:IsA("BasePart") or not joint then
		return Vector3.zero
	end
	local from = if joint:IsA("Motor6D") then joint.C0.Position elseif joint.Attachment0 then joint.Attachment0.Position else Vector3.zero
	return Vector3.new(0, head.Position.Y - head.Size.Y / 2 - root.Position.Y - from.Y, 0)
end

local function createBody(character: Model): Body?
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	local arms = {}
	for name, poses in { Shoulder = { SHOULDER, HELD_SHOULDER }, Elbow = { ELBOW, HELD_ELBOW }, Wrist = { WRIST, WRIST } } do
		local pose, held = poses[1], poses[2]
		local right, left = getJoint(character, "Right" .. name), getJoint(character, "Left" .. name)
		if right and left then
			table.insert(arms, { joint = right, pose = pose, held = held, seed = #arms })
			table.insert(arms, { joint = left, pose = mirror(pose), held = mirror(held), seed = #arms })
		end
	end
	local hips, knees = {}, {}
	for _, side in { "Right", "Left" } do
		local hip, knee = getJoint(character, side .. "Hip"), getJoint(character, side .. "Knee")
		if hip and knee then
			table.insert(hips, hip)
			table.insert(knees, knee)
		end
	end
	return {
		character = character,
		root = root,
		spot = nil,
		folded = 0,
		drop = 0,
		held = 0,
		heldSince = 0,
		hangsFrom = getNeck(character, root),
		arms = arms,
		hips = hips,
		knees = knees,
		waist = getJoint(character, "Root"),
		neck = getJoint(character, "Neck"),
		applied = nil,
		isHidden = false,
		hidden = {},
	}
end

local function getSpot(name: string): Model?
	for _, model in CollectionService:GetTagged("HidingSpot") do
		if model.Name == name and model:IsA("Model") and model:IsDescendantOf(workspace) then
			return model
		end
	end
	return nil
end

-- How tall this part is, whichever way it is turned.
local function getHalfHeight(part: BasePart): number
	local frame, size = part.CFrame, part.Size / 2
	return math.abs(frame.RightVector.Y) * size.X + math.abs(frame.UpVector.Y) * size.Y + math.abs(frame.LookVector.Y) * size.Z
end

-- How far they have to duck for the top of their head, hair and hat to fit.
local function getDrop(body: Body, fill: BasePart): number
	local top = -math.huge
	for _, part in body.character:GetDescendants() do
		if part:IsA("BasePart") and (part.Name == "Head" or part.Parent and part.Parent:IsA("Accessory") and part.Position.Y > body.root.Position.Y) then
			top = math.max(top, part.Position.Y + getHalfHeight(part))
		end
	end
	local roof = fill.Position.Y + fill.Size.Y / 2 - Config.Headroom
	return math.clamp(top - roof, 0, Config.MostDrop)
end

-- Wings, swords and wide hats, which no folding of arms can bring inside.
-- Layered clothes follow the arms, so those are left alone.
local function hideWide(body: Body, fill: BasePart)
	for _, part in body.character:GetDescendants() do
		if not part:IsA("BasePart") or not part.Parent or not part.Parent:IsA("Accessory") or part:FindFirstChildWhichIsA("WrapLayer") then
			continue
		end
		local at, half = fill.CFrame:ToObjectSpace(part.CFrame), part.Size / 2
		local room = fill.Size / 2
		local x = math.abs(at.Position.X) + math.abs(at.RightVector.X) * half.X + math.abs(at.UpVector.X) * half.Y + math.abs(at.LookVector.X) * half.Z
		local z = math.abs(at.Position.Z) + math.abs(at.RightVector.Z) * half.X + math.abs(at.UpVector.Z) * half.Y + math.abs(at.LookVector.Z) * half.Z
		if x > room.X + Config.Overhang or z > room.Z + Config.Overhang then
			table.insert(body.hidden, part)
		end
	end
end

local function showAll(body: Body)
	for _, part in body.hidden do
		part.LocalTransparencyModifier = 0
	end
	table.clear(body.hidden)
end

-- Hanging, they choke and kick, hard at first and then weaker. All of them
-- swings from the neck, which stays where her hand is.
local function hang(body: Body)
	local now, held = os.clock(), body.held
	local strength = math.max(1 - (now - body.heldSince) / Config.ChokeSeconds, 0.22)
	-- A gag is a short jerk, and then nothing for a moment.
	local gag = math.max(math.sin(now * 7.4), 0) ^ 4 * (0.4 + 0.6 * strength)
	for _, arm in body.arms do
		local pull = math.noise(now * 5, arm.seed) * 16 * strength + 7 * gag
		arm.joint.Transform = arm.joint.Transform:Lerp(CFrame.Angles(math.rad(pull), 0, 0) * arm.held, held)
	end
	if body.neck then
		body.neck.Transform = body.neck.Transform:Lerp(CFrame.Angles(math.rad(10 + 13 * gag), math.rad(7 * math.noise(now * 2.6, 3) * 2), 0), held)
	end
	-- Over a crate their legs are drawn up, or they would stand on its edge.
	local drawn = if body.spot and body.spot:GetAttribute("Stance") == "Crouch" then 1 else 0
	for index, hip in body.hips do
		local kick = math.sin(now * 9.5 + index * math.pi) + 0.4 * math.sin(now * 15 + index)
		hip.Transform = hip.Transform:Lerp(CFrame.Angles(math.rad(6 + 26 * drawn + 19 * kick * strength + 8 * gag), 0, 0), held)
		body.knees[index].Transform = body.knees[index].Transform:Lerp(CFrame.Angles(math.rad(-20 - 48 * drawn + 15 * kick * strength - 10 * gag), 0, 0), held)
	end
	local waist = body.waist
	if waist then
		local swing = CFrame.Angles(math.rad(5 * math.sin(now * 4.1) * strength + 6 * gag), math.rad(11 * math.sin(now * 3.3 + 1) * strength), math.rad(6 * math.sin(now * 5.2) * strength))
		waist.Transform = waist.Transform:Lerp(CFrame.new(body.hangsFrom) * swing * CFrame.new(-body.hangsFrom), held)
	end
end

local function update(player: Player, body: Body, deltaTime: number)
	local name = body.character:GetAttribute("Hiding")
	if type(name) == "string" and (not body.spot or body.spot.Name ~= name) then
		body.spot = getSpot(name)
	end
	local spot = body.spot
	local inside = spot and spot:GetAttribute("Inside")
	-- Still in there when the door is being torn off, which ends "Hiding".
	local isInside = typeof(inside) == "CFrame" and (body.root.Position - inside.Position).Magnitude < NEAR
	local fill = spot and spot.PrimaryPart
	if isInside and not body.isHidden and fill then
		body.drop = getDrop(body, fill)
		hideWide(body, fill)
	elseif not isInside and body.isHidden then
		showAll(body)
	end
	body.isHidden = isInside
	for _, part in body.hidden do
		part.LocalTransparencyModifier = 1
	end

	local goal = if isInside then 1 else 0
	body.folded += (goal - body.folded) * (1 - math.exp(-Config.FoldSpeed * deltaTime))
	local isHeld = body.character:GetAttribute("Held") == true
	if isHeld and body.held < 0.01 then
		body.heldSince = os.clock()
	end
	body.held += ((if isHeld then 1 else 0) - body.held) * (1 - math.exp(-9 * deltaTime))
	if body.folded < 0.01 and body.held < 0.01 then
		if name == nil then
			body.spot = nil
		end
		return
	end
	local humanoid = body.character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if animator and animator.EvaluationThrottled then
		return
	end
	if body.held > 0.01 then
		hang(body)
	end
	if body.folded < 0.01 then
		return
	end
	for _, arm in body.arms do
		arm.joint.Transform = arm.joint.Transform:Lerp(arm.pose, body.folded)
	end
	-- If the animation has not moved it since, our own drop is still in it.
	local waist = body.waist
	if waist and (body.applied == nil or waist.Transform ~= body.applied) then
		waist.Transform = CFrame.new(0, -body.drop * body.folded, 0) * waist.Transform
		body.applied = waist.Transform
	end
end

function HidingBodyController.Start()
	Players.PlayerRemoving:Connect(function(player)
		bodies[player] = nil
	end)
	RunService.PreSimulation:Connect(function(deltaTime)
		for _, player in Players:GetPlayers() do
			if player == Players.LocalPlayer then
				continue
			end
			local character = player.Character
			local body = bodies[player]
			if body and body.character ~= character then
				bodies[player], body = nil, nil
			end
			if not body then
				if not character or character:GetAttribute("Hiding") == nil then
					continue
				end
				body = createBody(character)
				if not body then
					continue
				end
				bodies[player] = body
			end
			if body.character:IsDescendantOf(workspace) then
				update(player, body, deltaTime)
			end
		end
	end)
end

return HidingBodyController
