--!strict
-- The old lady at the front desk. She stoops over the desk, breathes, and her
-- head slowly turns to follow whoever is nearest. She does nothing else.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).Receptionist

local TAG = "Receptionist"

-- How each joint is turned, in degrees: forwards, sideways, inwards.
local POSE: { [string]: Vector3 } = {
	Waist = Vector3.new(-14, 0, 0),
	LeftShoulder = Vector3.new(38, 0, 8),
	RightShoulder = Vector3.new(38, 0, -8),
	LeftElbow = Vector3.new(46, 0, 0),
	RightElbow = Vector3.new(46, 0, 0),
}

type Person = {
	model: Model,
	head: BasePart,
	torso: BasePart,
	neck: any,
	waist: any,
	yaw: number,
	pitch: number,
}

local ReceptionistController = {}

local people: { [Instance]: Person } = {}

local function add(model: Instance)
	if not model:IsA("Model") or not model:IsDescendantOf(Workspace) then
		return
	end
	local neck = model:FindFirstChild("Neck", true)
	local waist = model:FindFirstChild("Waist", true)
	local head, torso = model:FindFirstChild("Head"), model:FindFirstChild("UpperTorso")
	if not neck or not waist or not head or not torso or not head:IsA("BasePart") or not torso:IsA("BasePart") then
		return
	end
	people[model] = { model = model, head = head, torso = torso, neck = neck, waist = waist, yaw = 0, pitch = 0 }
end

local function findNearest(from: Vector3): Vector3?
	local nearest: Vector3?, distance = nil, Config.NoticeDistance
	for _, player in Players:GetPlayers() do
		local head = player.Character and player.Character:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			local away = (head.Position - from).Magnitude
			if away < distance then
				nearest, distance = head.Position, away
			end
		end
	end
	return nearest
end

local function update(person: Person, deltaTime: number)
	local breath = math.sin(os.clock() * 1.1) * 1.1
	for name, turn in POSE do
		local joint = person.model:FindFirstChild(name, true) :: any
		if joint then
			local extra = if name == "Waist" then breath else 0
			joint.Transform = CFrame.Angles(math.rad(turn.X + extra), math.rad(turn.Y), math.rad(turn.Z))
		end
	end

	-- With nobody near, she looks down at the desk.
	local yaw, pitch = 0, math.rad(-18)
	local target = findNearest(person.head.Position)
	if target then
		local offset = person.torso.CFrame:VectorToObjectSpace(target - person.head.Position)
		local limit = math.rad(Config.MaxTurnDegrees)
		yaw = math.clamp(math.atan2(-offset.X, -offset.Z), -limit, limit)
		pitch = math.clamp(math.atan2(offset.Y, math.sqrt(offset.X ^ 2 + offset.Z ^ 2)), -0.6, 0.6)
	end
	local step = math.rad(Config.TurnDegreesPerSecond) * deltaTime
	person.yaw += math.clamp(yaw - person.yaw, -step, step)
	person.pitch += math.clamp(pitch - person.pitch, -step, step)
	person.neck.Transform = CFrame.Angles(0, person.yaw, 0) * CFrame.Angles(person.pitch, 0, 0)
end

function ReceptionistController.Start()
	-- She is streamed in with the hotel.
	for _, model in CollectionService:GetTagged(TAG) do
		add(model)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
		people[model] = nil
	end)
	RunService.PreSimulation:Connect(function(deltaTime)
		for _, person in people do
			update(person, deltaTime)
		end
	end)
end

return ReceptionistController
