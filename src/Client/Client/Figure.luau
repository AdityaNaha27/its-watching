--!strict
-- A person nobody can name: tall, still, dark clothes, no face to speak of.
-- Only ever seen from far away or on a bad camera.

local Figure = {}

-- Studs from the floor to the top of the head.
Figure.Height = 6

-- `at` is where the feet are and which way it faces. `light` is how bright it
-- looks, because pictures inside a screen have no lamps of their own.
function Figure.build(at: CFrame, light: number): Model
	local model = Instance.new("Model")
	model.Name = "Figure"
	local function add(name: string, size: Vector3, offset: CFrame, color: Color3, shape: Enum.PartType?): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Shape = shape or Enum.PartType.Block
		part.Size = size
		part.CFrame = at * offset
		part.Color = Color3.new(color.R * light, color.G * light, color.B * light)
		part.Material = Enum.Material.SmoothPlastic
		part.Parent = model
		return part
	end
	local upright = CFrame.Angles(0, 0, math.pi / 2)
	local COAT = Color3.fromRGB(92, 88, 84)
	local SLEEVE = Color3.fromRGB(76, 73, 70)
	local TROUSERS = Color3.fromRGB(48, 46, 45)
	local SKIN = Color3.fromRGB(196, 190, 180)
	local HAIR = Color3.fromRGB(42, 39, 37)

	for side = -1, 1, 2 do
		add("Leg", Vector3.new(2.1, 0.5, 0.5), CFrame.new(side * 0.3, 1.05, 0) * upright, TROUSERS, Enum.PartType.Cylinder)
		-- Narrow, sloping shoulders, and arms that hang a little too long.
		add("Shoulder", Vector3.new(0.62, 0.62, 0.62), CFrame.new(side * 0.56, 4.5, 0), COAT, Enum.PartType.Ball)
		add("Arm", Vector3.new(2.75, 0.36, 0.36), CFrame.new(side * 0.87, 3.2, 0) * CFrame.Angles(0, 0, side * 0.09) * upright, SLEEVE, Enum.PartType.Cylinder)
		add("Hand", Vector3.new(0.36, 0.5, 0.36), CFrame.new(side * 1, 1.66, 0), SKIN, Enum.PartType.Ball)
	end
	add("Chest", Vector3.new(1.12, 1.15, 0.66), CFrame.new(0, 4.1, 0), COAT)
	add("Waist", Vector3.new(0.92, 0.8, 0.6), CFrame.new(0, 3.2, 0), COAT)
	add("Hem", Vector3.new(1.12, 1, 0.72), CFrame.new(0, 2.4, 0), COAT)
	add("Neck", Vector3.new(0.6, 0.34, 0.34), CFrame.new(0, 4.95, -0.04) * upright, SKIN, Enum.PartType.Cylinder)
	-- The head hangs forward, and a little to one side.
	local head = CFrame.new(0.05, 5.42, -0.14) * CFrame.Angles(-0.3, 0, 0.16)
	add("Head", Vector3.new(0.86, 0.86, 0.86), head, SKIN, Enum.PartType.Ball)
	add("Hair", Vector3.new(0.96, 0.96, 0.96), head * CFrame.new(0, 0.1, 0.12), HAIR, Enum.PartType.Ball)
	return model
end

return Figure
