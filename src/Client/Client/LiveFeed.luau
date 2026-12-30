--!strict
-- Turns a security screen into a view of a real corridor. The corridor is
-- copied once, with its lamps painted onto the walls, because pictures inside
-- a screen have no lamps of their own. The people in it are copied too, and
-- moved to where the real ones are a few times each second.

local Players = game:GetService("Players")

local Observer = require(script.Parent:WaitForChild("Observer"))
local ObserverPoses = require(script.Parent:WaitForChild("ObserverPoses"))
local SecurityFeed = require(script.Parent:WaitForChild("SecurityFeed"))

export type LiveFeed = {
	-- Copies the corridor again, after its lamps or doors have changed.
	rebuild: () -> (),
	-- Moves the people in the picture. Call this a few times each second.
	step: () -> (),
	clear: () -> (),
	-- The Observer, breathing. Returns how to take him away, and him, for a
	-- scare that moves him itself.
	addObserver: (at: CFrame, stance: Stance) -> (() -> (), Observer.Observer),
	-- A copy of a real person. Follows them at `offset`, or stands at `at`.
	addTwin: (player: Player, offset: Vector3?, at: CFrame?) -> (() -> ())?,
}

-- `stoop` (0 to 1) bends him under a low ceiling, and `look` turns his head by
-- some degrees. He is a black shape, or `isPale` where his face matters.
-- With `isHeld`, somebody else is moving him. `shade` (0 to 1) darkens his
-- body but not his face.
export type Stance = { stoop: number, look: number, isPale: boolean, isHeld: boolean?, shade: number? }

type Twin = { double: Double, offset: Vector3?, at: CFrame? }

-- A space lit evenly, in the picture only, so someone dark stands out there.
-- `ending` is the color where the space leaves the picture.
export type Glow = { from: Vector3, to: Vector3, light: number, ending: Color3 }

type Double = { character: Model, model: Model, parts: { [BasePart]: BasePart } }
type Lamp = { position: Vector3, range: number, strength: number }

-- Smaller things are lost in the grain anyway.
local SMALLEST = 0.4
local DARK = 0.1
local BRIGHTEST = 0.95
local VIEW = Color3.fromRGB(150, 150, 150)

local LiveFeed = {}

local function findLamps(source: Instance): { Lamp }
	local lamps = {}
	for _, light in source:GetDescendants() do
		if light:IsA("PointLight") and light.Enabled and light.Parent and light.Parent:IsA("BasePart") then
			table.insert(lamps, { position = light.Parent.Position, range = light.Range, strength = light.Brightness })
		end
	end
	return lamps
end

local function brightnessAt(lamps: { Lamp }, point: Vector3, darkest: number): number
	local total = darkest
	for _, lamp in lamps do
		local near = 1 - math.min((lamp.position - point).Magnitude / lamp.range, 1)
		total += near * near * lamp.strength * 1.1
	end
	return math.min(total, BRIGHTEST)
end

local function isInside(point: Vector3, from: Vector3, to: Vector3): boolean
	return point:Min(from:Min(to)) == from:Min(to) and point:Max(from:Max(to)) == from:Max(to)
end

local function paint(part: BasePart, light: number)
	local color = part.Color
	-- Old cameras barely see color.
	local grey = color.R * 0.35 + color.G * 0.5 + color.B * 0.15
	local faded = color:Lerp(Color3.new(grey, grey, grey), 0.8)
	-- The hotel's walls are very dark up close, so the camera opens up.
	local scale = light * 2.6
	part.Color = Color3.new(math.min(faded.R * scale, 1), math.min(faded.G * scale, 1), math.min(faded.B * scale, 1))
	part.Material = Enum.Material.SmoothPlastic
end

local function addCopy(part: BasePart, lamps: { Lamp }, darkest: number, parent: Instance, glow: Glow?)
	local size = part.Size
	-- A door is drawn as its plain, unseen Leaf, and not as the carved one on it.
	local isHidden = part.Transparency >= 1 and part.Name ~= "Leaf"
	if isHidden or part.Name == "CarvedDoor" or math.max(size.X, size.Y, size.Z) < SMALLEST then
		return
	end
	local isLamp = part.Material == Enum.Material.Neon
	-- Long walls are cut up, so light can fall off along them.
	local pieces = if isLamp then 1 else math.max(1, math.ceil(size.Z / 5))
	for index = 1, pieces do
		local copy = Instance.new("Part")
		copy.Anchored = true
		if part:IsA("Part") then
			copy.Shape = part.Shape
		end
		copy.Size = Vector3.new(size.X, size.Y, size.Z / pieces)
		copy.CFrame = part.CFrame * CFrame.new(0, 0, ((index - 0.5) / pieces - 0.5) * size.Z)
		copy.Color = part.Color
		if isLamp then
			copy.Color = Color3.new(1, 1, 1)
			copy.Material = Enum.Material.Neon
		else
			local light = brightnessAt(lamps, copy.Position, darkest)
			if glow and isInside(copy.Position, glow.from, glow.to) then
				light = math.max(light, glow.light)
			end
			paint(copy, light)
		end
		copy.Parent = parent
	end
end

-- Old cameras barely see color, so people are shades of grey.
local function fadePerson(model: Model)
	for _, item in model:GetDescendants() do
		if item:IsA("Clothing") or item:IsA("ShirtGraphic") or item:IsA("BodyColors") or item:IsA("SurfaceAppearance") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			local isWorn = item.Parent ~= nil and item.Parent:IsA("Accoutrement")
			local shade = 150
			if isWorn then
				shade = 45
			elseif item.Name:find("Torso") then
				shade = 88
			elseif item.Name:find("Leg") or item.Name:find("Foot") then
				shade = 62
			end
			item.Color = Color3.fromRGB(shade, shade, shade)
			item.Material = Enum.Material.SmoothPlastic
			if item:IsA("MeshPart") and item.Name ~= "Head" then
				item.TextureID = ""
			end
		elseif item:IsA("SpecialMesh") then
			item.TextureId = ""
		end
	end
end

local function createDouble(character: Model, parent: Instance): Double?
	local wasArchivable = character.Archivable
	character.Archivable = true
	local model = character:Clone()
	character.Archivable = wasArchivable
	if not model then
		return nil
	end
	-- Copies keep their order, which pairs each part with its original.
	local parts: { [BasePart]: BasePart } = {}
	local function pair(original: Instance, copy: Instance)
		local taken: { [string]: number } = {}
		for _, child in original:GetChildren() do
			local skip = taken[child.Name] or 0
			for _, other in copy:GetChildren() do
				if other.Name == child.Name and other.ClassName == child.ClassName then
					if skip == 0 then
						if child:IsA("BasePart") and other:IsA("BasePart") then
							parts[child] = other
						end
						pair(child, other)
						break
					end
					skip -= 1
				end
			end
			taken[child.Name] = (taken[child.Name] or 0) + 1
		end
	end
	pair(character, model)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.LocalTransparencyModifier = 0
		elseif
			item:IsA("JointInstance")
			or item:IsA("Constraint")
			or item:IsA("LuaSourceContainer")
			or item:IsA("Light")
			or item:IsA("Sound")
			or item:IsA("GuiBase")
			or item:IsA("Animator")
		then
			item:Destroy()
		elseif item:IsA("Humanoid") then
			item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			item.EvaluateStateMachine = false
		end
	end
	fadePerson(model)
	model.Parent = parent
	return { character = character, model = model, parts = parts }
end

-- `source` is the floor, and `eye` is the camera on its wall.
-- `darkest` is how bright the picture is where no lamp reaches. `glow` lights
-- one part of the picture.
function LiveFeed.new(feed: SecurityFeed.Feed, source: Model, eye: Model, darkest: number?, glow: Glow?): LiveFeed
	local view = feed.view
	view.Ambient = VIEW
	view.LightColor = Color3.fromRGB(90, 90, 90)
	feed.camera.FieldOfView = 74
	if glow then
		view.BackgroundColor3 = glow.ending
		view.BackgroundTransparency = 0
	end

	local world = Instance.new("WorldModel")
	world.Parent = view
	local scenery: Folder? = nil
	local doubles: { [Player]: Double } = {}
	local twins: { Twin } = {}
	local watchers: { [Observer.Observer]: Stance } = {}

	local live = {}

	local function remove(player: Player)
		local double = doubles[player]
		if double then
			double.model:Destroy()
			doubles[player] = nil
		end
	end

	function live.rebuild()
		if scenery then
			scenery:Destroy()
		end
		local folder = Instance.new("Folder")
		local lamps = findLamps(source)
		for _, item in source:GetDescendants() do
			if item:IsA("BasePart") and not item:IsDescendantOf(eye) then
				addCopy(item, lamps, darkest or DARK, folder, glow)
			end
		end
		folder.Parent = world
		scenery = folder
		feed.camera.CFrame = eye:GetAttribute("View") :: CFrame
	end

	function live.step()
		for watcher, stance in watchers do
			if not stance.isHeld then
				watcher.setPose(ObserverPoses.standing(os.clock(), 0, stance.stoop, stance.look))
			end
		end
		local frame, size = source:GetBoundingBox()
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local isSeen = false
			if character and root and root:IsA("BasePart") and character:GetAttribute("Placed") then
				local offset = frame:PointToObjectSpace(root.Position)
				isSeen = math.abs(offset.X) < size.X / 2 and math.abs(offset.Y) < size.Y / 2 and math.abs(offset.Z) < size.Z / 2
			end
			local double = doubles[player]
			if double and (not isSeen or double.character ~= character) then
				remove(player)
				double = nil :: any
			end
			if isSeen and character then
				if not double then
					local created = createDouble(character, world)
					if created then
						doubles[player] = created
						double = created
					end
				end
				if double then
					for original, copy in double.parts do
						copy.CFrame = original.CFrame
					end
				end
			end
		end
		for _, twin in twins do
			local root = twin.double.character:FindFirstChild("HumanoidRootPart")
			local move = CFrame.new(twin.offset or Vector3.zero)
			if twin.at and root and root:IsA("BasePart") then
				move = twin.at * root.CFrame:Inverse()
			end
			for original, copy in twin.double.parts do
				copy.CFrame = move * original.CFrame
			end
		end
		for player in doubles do
			if player.Parent ~= Players then
				remove(player)
			end
		end
	end

	function live.addObserver(at: CFrame, stance: Stance): (() -> (), Observer.Observer)
		local watcher = Observer.build(at, stance.isPale)
		watcher.setPose(ObserverPoses.standing(os.clock(), 0, stance.stoop, stance.look))
		for _, skin in watcher.model:GetChildren() do
			if stance.shade and skin:IsA("MeshPart") and skin.Name ~= "HeadSkin" then
				skin.Color = Color3.new():Lerp(skin.Color, stance.shade)
			end
		end
		watcher.model.Parent = world
		watchers[watcher] = stance
		return function()
			watchers[watcher] = nil
			watcher.destroy()
		end, watcher
	end

	function live.addTwin(player: Player, offset: Vector3?, at: CFrame?): (() -> ())?
		local character = player.Character
		local double = character and createDouble(character, world)
		if not double then
			return nil
		end
		local twin: Twin = { double = double, offset = offset, at = at }
		table.insert(twins, twin)
		return function()
			local index = table.find(twins, twin)
			if index then
				table.remove(twins, index)
			end
			double.model:Destroy()
		end
	end

	function live.clear()
		for player in doubles do
			remove(player)
		end
	end

	return live
end

return LiveFeed
