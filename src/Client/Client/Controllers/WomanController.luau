--!strict
-- Draws the Woman in White where WomanService says she is: her walk, her bare
-- steps, her humming, and ducking under doorways. WomanGlowController adds the
-- light around her.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ScareConfig")).Woman
local Woman = require(Client:WaitForChild("Woman"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local WomanController = {}

local FLAT = Vector3.new(1, 0, 1)
-- Further than this nobody can see her through the dust, so she only moves.
local DRAWN_WITHIN = 75
-- Moving further than this at once is being placed.
local JUMP = 12
local HUMS = { Walk = true, Rock = true, Stand = true, Door = true }
-- Where to look for something low over her head: studs ahead of her.
local OVERHEAD = { 2.6, 1.3, 0, -0.9 }

local random = Random.new()
local event: RemoteEvent
local woman: Woman.Woman? = nil
local hum: Sound? = nil
local steps: Sound? = nil

local at = CFrame.identity
local strides, lastStep = 0, 0
local walk, rock, duck, turn, tilt = 0, 0, 0, 0, 0
-- When she began what she is doing now.
local mode = ""
local since = 0

local function ease(now: number, goal: number, rate: number, passed: number): number
	return now + (goal - now) * (1 - math.exp(-rate * passed))
end

local function makeSound(id: number, near: number, far: number, parent: Instance): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = `rbxassetid://{id}`
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = near
	sound.RollOffMaxDistance = far
	sound.Volume = 0
	sound.Parent = parent
	return sound
end

local function remove()
	if woman then
		woman.destroy()
		woman, hum, steps = nil, nil, nil
	end
end

local function create(where: CFrame): Woman.Woman
	local body = Woman.build()
	at = where
	walk, rock, duck, turn, tilt = 0, 0, 0, 0, 0
	body.moveTo(at)
	body.model.Parent = Workspace
	local mouth = Instance.new("Attachment")
	mouth.Name = "Mouth"
	mouth.Parent = body.model.PrimaryPart
	mouth.WorldPosition = at.Position + Vector3.yAxis * 7.2
	local feet = Instance.new("Attachment")
	feet.Name = "Feet"
	feet.Parent = body.model.PrimaryPart
	local voice = makeSound(Config.HumId, Config.HumNear, Config.HumFar, mouth)
	voice.Looped = true
	voice:Play()
	hum = voice
	steps = makeSound(Config.StepId, 5, Config.StepFar, feet)
	woman = body
	return body
end

-- Whether something over her head is lower than she is tall.
local function isLowAhead(params: RaycastParams): boolean
	for _, ahead in OVERHEAD do
		local from = at * Vector3.new(0, 5, -ahead)
		if Workspace:Raycast(from, Vector3.yAxis * (Woman.Height + 0.25 - 5), params) then
			return true
		end
	end
	return false
end

local function update(passed: number, params: RaycastParams)
	local wanted = event:GetAttribute("At")
	if typeof(wanted) ~= "CFrame" or not HotelController.isInside() then
		remove()
		return
	end
	local body = woman or create(wanted)
	local before = at.Position
	at = if (wanted.Position - before).Magnitude > JUMP then wanted else at:Lerp(wanted, 1 - math.exp(-11 * passed))
	local moved = ((at.Position - before) * FLAT).Magnitude
	if moved > JUMP then
		moved = 0
	end

	local now = event:GetAttribute("Mode") or "Stand"
	if now ~= mode then
		mode, since = now, os.clock()
	end
	local doing = os.clock() - since
	local pace = moved / math.max(passed, 1e-3)
	walk = ease(walk, math.clamp(pace / (Config.SearchSpeed * 0.8), 0, 1), 7, passed)
	strides += moved / Woman.StepLength

	-- Listening, her head tips over. Looking, it goes slowly from side to side.
	local wantTurn, wantTilt = 0, 0
	if mode == "Look" then
		wantTurn = 62 * math.sin(doing * 1.9)
		wantTilt = 6 * math.sin(doing * 1.2)
	elseif mode == "Listen" then
		wantTilt = 19
	elseif mode == "Stand" then
		wantTurn = 14 * math.sin(doing * 0.7)
	end
	turn = ease(turn, wantTurn, 5, passed)
	tilt = ease(tilt, wantTilt, 5, passed)
	rock = ease(rock, if mode == "Rock" then 1 else 0, 2.4, passed)

	local voice = hum
	if voice then
		-- She falls silent when she is listening. That is the thing to notice.
		local goal = if HUMS[mode] then Config.HumVolume else 0
		local change = Config.HumVolume / Config.HumFadeSeconds * passed
		voice.Volume += math.clamp(goal - voice.Volume, -change, change)
	end
	local foot = steps
	if math.floor(strides) > lastStep then
		lastStep = math.floor(strides)
		if foot and walk > 0.2 then
			foot.Volume = Config.StepVolume * random:NextNumber(0.8, 1.1)
			foot.PlaybackSpeed = Config.StepSpeed * random:NextNumber(0.92, 1.08)
			foot:Play()
		end
	end

	body.moveTo(at)
	if (at.Position - Workspace.CurrentCamera.CFrame.Position).Magnitude < DRAWN_WITHIN then
		duck = ease(duck, if isLowAhead(params) then 1 else 0, 8, passed)
		body.setMotion({
			steps = strides,
			walk = walk,
			rock = rock,
			duck = duck,
			turn = turn,
			tilt = tilt,
			seconds = os.clock() % 1000,
		})
	end
end

function WomanController.Start()
	event = ReplicatedStorage:WaitForChild("WomanEvent") :: RemoteEvent
	-- Until her pictures arrive she is plain white, so they are fetched long
	-- before anyone can meet her.
	task.spawn(function()
		while not HotelController.isInside() do
			task.wait(1)
		end
		Woman.preload(Players.LocalPlayer:WaitForChild("PlayerGui"))
	end)
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	params.FilterType = Enum.RaycastFilterType.Include
	local floor = Workspace:WaitForChild("Hotel"):WaitForChild("Floor13")
	params.FilterDescendantsInstances = { floor:WaitForChild("Walls"), floor:WaitForChild("Wreckage") }
	RunService.PreRender:Connect(function(passed: number)
		update(math.min(passed, 0.1), params)
	end)
end

return WomanController
