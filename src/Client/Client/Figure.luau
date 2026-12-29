--!strict
-- A man nobody can name: tall, still, in a long coat and a hat, with his face
-- in shadow. Only ever seen from far away.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Figure = {}

-- `at` is where the feet are and which way he faces.
function Figure.build(at: CFrame): Model
	local master = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("StreetMan") :: BasePart
	local model = Instance.new("Model")
	model.Name = "Figure"
	local body = master:Clone()
	body.Name = "Body"
	body.CFrame = at * (master:GetAttribute("Home") :: CFrame)
	-- A little of the street lamp, so he can be made out from indoors. It comes
	-- from above and in front, and leaves his face in the shadow of the hat.
	local above = Instance.new("Attachment")
	above.CFrame = body.CFrame:ToObjectSpace(at * CFrame.new(0.8, 6.2, -4.5))
	above.Parent = body
	local lamp = Instance.new("PointLight")
	lamp.Color = Color3.fromRGB(255, 190, 120)
	lamp.Range = 11
	lamp.Brightness = 1.7
	lamp.Shadows = true
	lamp.Parent = above
	body.Parent = model
	return model
end

-- His coat is only fetched when something draws it, and until then he is plain
-- white, like the parked car beside him. So a speck in the corner of the screen
-- draws them both once, long before.
-- `parent` is this player's PlayerGui.
function Figure.preload(parent: Instance)
	local screen = Instance.new("ScreenGui")
	screen.Name = "FigurePreload"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = -100
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromOffset(2, 2)
	view.BackgroundTransparency = 1
	view.ImageTransparency = 0.98
	view.Parent = screen
	Figure.build(CFrame.identity).Parent = view
	local car = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("StreetCar"):Clone() :: BasePart
	car.CFrame = CFrame.new(0, 3, 14)
	car.Parent = view
	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 3.5, -7), Vector3.new(0, 3.2, 0))
	camera.Parent = view
	view.CurrentCamera = camera
	screen.Parent = parent
end

return Figure
