--!strict
-- The faint light around the Woman in White, so that a dark corner turns pale
-- before she comes round it. It is strongest while she moves and sinks while
-- she stands still, so darkness never promises that she is gone. It works for
-- any model tagged WomanInWhite. Settings are under WomanGlow in HotelConfig.
--
-- On low graphics lights have no shadows and shine through walls, which would
-- give her away from the next room. So it also checks, a few directions at a
-- time, whether the light can reach anything this player could see, and is off
-- while it cannot.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HotelConfig")).WomanGlow

local TAG = "WomanInWhite"
-- Studs between the light and a wall in front of her, or it would shine from
-- inside the wall.
local WALL_GAP = 0.8
-- Directions looked in each frame, and how many there are around the player.
local LOOKS_PER_FRAME = 4
local LOOKS_AROUND = 24
-- How far the player can see through the dust, in studs.
local SIGHT = 40
-- How long one sight of the light counts, in seconds.
local REMEMBERED = 0.6

type Glow = {
	attachment: Attachment,
	light: PointLight,
	params: RaycastParams,
	last: Vector3,
	speed: number,
	strength: number,
	ahead: number,
	-- When the light was last found, and how much of it shows, from 0 to 1.
	foundAt: number,
	shown: number,
	nextLook: number,
}

local WomanGlowController = {}

local glows: { [Model]: Glow } = {}

local function add(instance: Instance)
	if not instance:IsA("Model") or not instance:IsDescendantOf(Workspace) or glows[instance] then
		return
	end
	local root = instance.PrimaryPart
	if not root then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "Glow"
	attachment.Parent = root
	local light = Instance.new("PointLight")
	light.Color = Config.Color
	light.Range = Config.Range
	light.Brightness = 0
	light.Shadows = true
	light.Parent = attachment
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	-- Someone hiding should see the room grow lighter, so what they hide in
	-- does not count as being in the way.
	local ignored: { Instance } = CollectionService:GetTagged("HidingSpot")
	table.insert(ignored, instance)
	params.FilterDescendantsInstances = ignored
	params.RespectCanCollide = true
	glows[instance] = {
		attachment = attachment,
		light = light,
		params = params,
		last = instance:GetPivot().Position,
		speed = 0,
		strength = 0,
		ahead = Config.Ahead,
		foundAt = -math.huge,
		shown = 0,
		nextLook = 0,
	}
end

local function remove(instance: Instance)
	local glow = glows[instance :: Model]
	if glow then
		glows[instance :: Model] = nil
		glow.attachment:Destroy()
	end
end

-- The first thing in the way that light does not pass through.
local function cast(from: Vector3, step: Vector3, params: RaycastParams): RaycastResult?
	for _ = 1, 4 do
		local hit = Workspace:Raycast(from, step, params)
		if not hit or hit.Instance.Transparency < 0.3 then
			return hit
		end
		params:AddToFilter(hit.Instance)
	end
	return nil
end

local function canReach(light: Vector3, place: Vector3, params: RaycastParams): boolean
	local step = place - light
	return step.Magnitude < Config.Range and cast(light, step, params) == nil
end

-- Whether the light falls on something the player could see from here.
local function findLight(glow: Glow, eye: Vector3): boolean
	local light = glow.attachment.WorldPosition
	if (light - eye).Magnitude > SIGHT + Config.Range then
		return false
	end
	if canReach(light, eye, glow.params) then
		return true
	end
	for _ = 1, LOOKS_PER_FRAME do
		glow.nextLook = (glow.nextLook + 7) % LOOKS_AROUND
		local angle = glow.nextLook / LOOKS_AROUND * 2 * math.pi
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local hit = cast(eye, direction * SIGHT, glow.params)
		local distance = if hit then math.max(hit.Distance - 0.3, 0) else SIGHT
		for part = 1, 3 do
			if canReach(light, eye + direction * distance * part / 3, glow.params) then
				return true
			end
		end
	end
	return false
end

local function update(woman: Model, glow: Glow, deltaTime: number, eye: Vector3)
	local at = woman:GetPivot()
	local moved = (at.Position - glow.last).Magnitude
	glow.last = at.Position
	-- Being placed somewhere else is not walking.
	local speed = if moved > Config.JumpDistance then 0 else moved / math.max(deltaTime, 1e-3)
	glow.speed += (speed - glow.speed) * (1 - math.exp(-4 * deltaTime))

	local walking = math.clamp(glow.speed / Config.FullSpeed, 0, 1)
	local wanted = Config.Still + (Config.Moving - Config.Still) * walking
	local seconds = if wanted > glow.strength then Config.Rise else Config.Sink
	glow.strength += (wanted - glow.strength) * (1 - math.exp(-3 * deltaTime / seconds))

	local isNear = (at.Position - eye).Magnitude < Config.SeenWithin
	if not isNear then
		glow.light.Enabled = false
		glow.shown = 0
		return
	end

	local start = at.Position + Vector3.new(0, Config.Height, 0)
	local hit = Workspace:Raycast(start, at.LookVector * (Config.Ahead + WALL_GAP), glow.params)
	local free = if hit then math.max(hit.Distance - WALL_GAP, 0) else Config.Ahead
	glow.ahead += (free - glow.ahead) * (1 - math.exp(-12 * deltaTime))
	glow.attachment.WorldPosition = start + at.LookVector * math.min(glow.ahead, free)

	local now = os.clock()
	if findLight(glow, eye) then
		glow.foundAt = now
	end
	local isSeen = now - glow.foundAt < REMEMBERED
	glow.shown += ((if isSeen then 1 else 0) - glow.shown) * (1 - math.exp(-6 * deltaTime))
	glow.light.Brightness = glow.strength * glow.shown
	glow.light.Enabled = glow.shown > 0.02
end

function WomanGlowController.Start()
	for _, woman in CollectionService:GetTagged(TAG) do
		add(woman)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	RunService.PreRender:Connect(function(deltaTime: number)
		local eye = Workspace.CurrentCamera.CFrame.Position
		for woman, glow in glows do
			update(woman, glow, deltaTime, eye)
		end
	end)
end

return WomanGlowController
